import Foundation

/// Calls the Claude API to semantically extract destination and event time from OCR text.
/// Only invoked when rule-based parsing confidence is below threshold.
public struct ClaudeExtractionService: Sendable {
    private static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private static let model = "claude-haiku-4-5-20251001"

    public init() {}

    public struct ClaudeResult: Sendable {
        public var destination: String?
        public var eventDateString: String?   // ISO 8601
    }

    public func extract(from ocrText: String, apiKey: String) async throws -> ClaudeResult {
        let prompt = """
        Extract the destination and event time from the following text. \
        Return ONLY a JSON object with these exact keys: \
        {"destination": "<venue or address or null>", "eventDate": "<ISO8601 datetime or null>"}. \
        Do not include any explanation. If a field is unknown, use null.

        Text:
        \(ocrText.prefix(2000))
        """

        let body: [String: Any] = [
            "model": Self.model,
            "max_tokens": 200,
            "messages": [
                ["role": "user", "content": prompt]
            ],
        ]

        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ClaudeExtractionError.apiError
        }

        return try parseResponse(data)
    }

    private func parseResponse(_ data: Data) throws -> ClaudeResult {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = (json["content"] as? [[String: Any]])?.first,
              let text = content["text"] as? String else {
            throw ClaudeExtractionError.parseError
        }

        // Extract JSON from Claude's response (it might have minor surrounding whitespace)
        guard let jsonStart = text.range(of: "{"),
              let jsonEnd = text.range(of: "}", options: .backwards) else {
            throw ClaudeExtractionError.parseError
        }
        let jsonString = String(text[jsonStart.lowerBound...jsonEnd.upperBound])
        guard let resultData = jsonString.data(using: .utf8),
              let result = try JSONSerialization.jsonObject(with: resultData) as? [String: Any] else {
            throw ClaudeExtractionError.parseError
        }

        return ClaudeResult(
            destination: result["destination"] as? String,
            eventDateString: result["eventDate"] as? String
        )
    }
}

public enum ClaudeExtractionError: Error, LocalizedError {
    case apiError, parseError
    public var errorDescription: String? {
        switch self {
        case .apiError: return "Claude API request failed."
        case .parseError: return "Could not parse Claude's response."
        }
    }
}
