import Foundation

public enum DateParsingHelpers {

    /// Parses a wide variety of natural-language date strings into a Date.
    /// Returns nil if parsing fails.
    public static func parseDate(from string: String, relativeTo reference: Date = .now) -> Date? {
        let s = string.trimmingCharacters(in: .whitespacesAndNewlines)

        // ISO 8601 first
        if let d = ISO8601DateFormatter().date(from: s) { return d }

        // NSDataDetector handles "Saturday, June 14", "June 14 at 7pm", "tomorrow at 7pm", etc.
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else {
            return nil
        }
        let range = NSRange(s.startIndex..., in: s)
        let matches = detector.matches(in: s, options: [], range: range)
        if let match = matches.first, let date = match.date {
            return date
        }

        return nil
    }

    /// Formats a Date as a natural "Leave by" string, e.g. "6:45 PM" or "Tomorrow at 6:45 PM".
    public static func leaveByLabel(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return timeFormatter.string(from: date)
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow at \(timeFormatter.string(from: date))"
        } else {
            return dateTimeFormatter.string(from: date)
        }
    }

    /// Formats a countdown like "Leave in 4 min" or "Leave now".
    public static func countdownLabel(until date: Date) -> String {
        let minutes = Int(date.timeIntervalSinceNow / 60)
        if minutes <= 0 { return "Leave now" }
        if minutes == 1 { return "Leave in 1 min" }
        return "Leave in \(minutes) min"
    }

    // MARK: - Private

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short
        return f
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()
}
