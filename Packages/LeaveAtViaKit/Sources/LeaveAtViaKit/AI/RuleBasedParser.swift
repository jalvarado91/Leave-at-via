import Foundation

/// Attempts to extract destination, date, and time from raw OCR text using
/// regex patterns and NSDataDetector. Fast, offline, covers ~70% of common formats.
public struct RuleBasedParser: Sendable {
    public init() {}

    public struct ParsedCandidate: Sendable {
        public var destination: String?
        public var eventDate: Date?
        public var confidence: Float   // 0.0 – 1.0
    }

    public func parse(ocrText: String) -> ParsedCandidate {
        var candidate = ParsedCandidate()
        var score: Float = 0.0

        // ── Date/time extraction via NSDataDetector ─────────────────────────
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            let range = NSRange(ocrText.startIndex..., in: ocrText)
            let matches = detector.matches(in: ocrText, options: [], range: range)
            if let best = matches.first, let date = best.date {
                candidate.eventDate = date
                score += 0.4
            }
        }

        // ── Destination extraction ───────────────────────────────────────────
        // Strategy: try patterns in priority order

        // 1. "@" venue pattern: "Concert @ Madison Square Garden"
        if let venueMatch = ocrText.firstMatch(of: /@\s*(.+?)(?:\n|$)/) {
            candidate.destination = String(venueMatch.1).trimmingCharacters(in: .whitespaces)
            score += 0.3
        }
        // 2. "at <Venue>" pattern: "at The Bowery Hotel"
        else if let atMatch = ocrText.firstMatch(of: /(?i)\bat\s+([A-Z][A-Za-z\s\-']+(?:Hotel|Theater|Theatre|Hall|Garden|Park|Museum|Bar|Club|Lounge|Center|Centre|Arena|Stadium))/) {
            candidate.destination = String(atMatch.1).trimmingCharacters(in: .whitespaces)
            score += 0.25
        }
        // 3. Street address pattern: "123 Main Street" or "1 E 61st St"
        else if let addressMatch = ocrText.firstMatch(of: /\b(\d+\s+[NSEW]?\s*[A-Za-z0-9\s,\.]+(?:St|Ave|Blvd|Dr|Rd|Way|Ln|Pl|Ct|Pkwy|Hwy|Street|Avenue|Boulevard|Drive|Road|Lane|Place|Court)\.?)/) {
            candidate.destination = String(addressMatch.1).trimmingCharacters(in: .whitespaces)
            score += 0.2
        }
        // 4. First capitalized multi-word phrase (heuristic for event/venue name)
        else if let titleMatch = ocrText.firstMatch(of: /^([A-Z][A-Za-z\s\-']{3,50})/) {
            candidate.destination = String(titleMatch.1).trimmingCharacters(in: .whitespaces)
            score += 0.1
        }

        candidate.confidence = min(score, 1.0)
        return candidate
    }
}
