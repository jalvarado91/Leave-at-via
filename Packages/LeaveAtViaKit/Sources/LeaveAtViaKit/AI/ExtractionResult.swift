import Foundation
import CoreLocation

public struct ExtractionResult: Sendable {
    public var destinationLabel: String
    public var destinationRaw: String
    public var eventDate: Date?
    public var coordinate: CLLocationCoordinate2D?
    public var confidence: ExtractionConfidence
    public var source: ExtractionSource

    public enum ExtractionConfidence: Sendable {
        case high, medium, low
    }

    public enum ExtractionSource: String, Sendable {
        case ruleBased = "Rule-based"
        case claudeAPI = "Claude API"
        case manual = "Manual"
    }

    public var isUsable: Bool {
        !destinationLabel.isEmpty && eventDate != nil
    }
}
