import Foundation
import UIKit
import CoreLocation

/// Orchestrates the full extraction pipeline:
/// OCR → rule-based parsing → (optional) Claude API → geocoding
public struct ExtractionPipeline: Sendable {
    private let ocr = OCRService()
    private let ruleParser = RuleBasedParser()
    private let claude = ClaudeExtractionService()

    /// Confidence threshold below which we escalate to Claude API
    private let claudeThreshold: Float = 0.5

    public init() {}

    public func extract(from image: UIImage) async -> ExtractionResult {
        // Stage 1: OCR
        guard let ocrOutput = try? await ocr.extractText(from: image),
              !ocrOutput.rawText.isEmpty else {
            return ExtractionResult(
                destinationLabel: "",
                destinationRaw: "",
                eventDate: nil,
                confidence: .low,
                source: .ruleBased
            )
        }

        return await extract(fromText: ocrOutput.rawText)
    }

    public func extract(fromText rawText: String) async -> ExtractionResult {
        // Stage 2: Rule-based parsing
        let candidate = ruleParser.parse(ocrText: rawText)

        if candidate.confidence >= claudeThreshold {
            return ExtractionResult(
                destinationLabel: candidate.destination ?? "",
                destinationRaw: rawText,
                eventDate: candidate.eventDate,
                confidence: candidate.confidence >= 0.7 ? .high : .medium,
                source: .ruleBased
            )
        }

        // Stage 3: Claude API (if key available)
        if let apiKey = KeychainService.load(key: KeychainService.claudeAPIKeyName),
           !apiKey.isEmpty,
           let claudeResult = try? await claude.extract(from: rawText, apiKey: apiKey) {

            let destination = claudeResult.destination ?? candidate.destination ?? ""
            let date: Date?
            if let dateStr = claudeResult.eventDateString {
                date = DateParsingHelpers.parseDate(from: dateStr) ?? candidate.eventDate
            } else {
                date = candidate.eventDate
            }

            return ExtractionResult(
                destinationLabel: destination,
                destinationRaw: rawText,
                eventDate: date,
                confidence: destination.isEmpty ? .low : .medium,
                source: .claudeAPI
            )
        }

        // Fallback: return best-effort rule-based result
        return ExtractionResult(
            destinationLabel: candidate.destination ?? "",
            destinationRaw: rawText,
            eventDate: candidate.eventDate,
            confidence: .low,
            source: .ruleBased
        )
    }

    /// Geocodes a destination string to coordinates using CLGeocoder.
    public func geocode(destination: String) async -> CLLocationCoordinate2D? {
        guard !destination.isEmpty else { return nil }
        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.geocodeAddressString(destination)
        return placemarks?.first?.location?.coordinate
    }

    /// Estimates travel time (seconds) from origin to destination.
    /// MVP: uses straight-line distance at 25 km/h average transit speed.
    public func estimateTravelSeconds(from origin: CLLocationCoordinate2D,
                                       to destination: CLLocationCoordinate2D) -> TimeInterval {
        let R = 6_371_000.0
        let φ1 = origin.latitude * .pi / 180
        let φ2 = destination.latitude * .pi / 180
        let Δφ = (destination.latitude - origin.latitude) * .pi / 180
        let Δλ = (destination.longitude - origin.longitude) * .pi / 180
        let a = sin(Δφ/2) * sin(Δφ/2) + cos(φ1) * cos(φ2) * sin(Δλ/2) * sin(Δλ/2)
        let distanceMeters = R * 2 * atan2(sqrt(a), sqrt(1 - a))
        // 25 km/h = 6.94 m/s average transit speed
        return distanceMeters / 6.94
    }
}
