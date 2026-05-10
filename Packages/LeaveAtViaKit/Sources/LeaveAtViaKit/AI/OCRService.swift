import Foundation
import Vision
import UIKit

/// Extracts text from an image using Apple's on-device Vision framework.
public struct OCRService: Sendable {
    public init() {}

    public struct OCROutput: Sendable {
        public let rawText: String
        public let blocks: [TextBlock]

        public struct TextBlock: Sendable {
            public let text: String
            public let confidence: Float
            public let normalizedRect: CGRect   // 0–1 coordinate space, origin bottom-left
        }
    }

    public func extractText(from image: UIImage) async throws -> OCROutput {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: OCROutput(rawText: "", blocks: []))
                    return
                }

                var blocks: [OCROutput.TextBlock] = []
                var lines: [String] = []

                for observation in observations {
                    guard let top = observation.topCandidates(1).first else { continue }
                    blocks.append(OCROutput.TextBlock(
                        text: top.string,
                        confidence: top.confidence,
                        normalizedRect: observation.boundingBox
                    ))
                    lines.append(top.string)
                }

                continuation.resume(returning: OCROutput(
                    rawText: lines.joined(separator: "\n"),
                    blocks: blocks
                ))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

public enum OCRError: Error, LocalizedError {
    case invalidImage
    public var errorDescription: String? { "Could not read image data." }
}
