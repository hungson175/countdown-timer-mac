import Foundation

/// Protocol for parsing time input
protocol TimeInputParser {
    func parse(_ input: String) -> TimeInterval?
}

/// Google-style smart input parser
/// Examples:
/// - "5" -> 5 seconds -> Display: 00:05
/// - "50" -> 50 seconds -> Display: 00:50
/// - "500" -> 5 minutes 0 seconds -> Display: 05:00
/// - "330" -> 3 minutes 30 seconds -> Display: 03:30
/// - "10030" -> 1 hour 0 minutes 30 seconds -> Display: 01:00:30
class GoogleStyleParser: TimeInputParser {
    func parse(_ input: String) -> TimeInterval? {
        // Remove any non-digit characters
        let digits = input.filter { $0.isNumber }

        guard !digits.isEmpty else { return nil }
        guard let value = Int(digits) else { return nil }

        // Google-style parsing: parse from right to left
        // Last 2 digits = seconds
        // Next 2 digits = minutes
        // Remaining = hours

        let digitCount = digits.count

        var hours = 0
        var minutes = 0
        var seconds = 0

        if digitCount <= 2 {
            // 1-2 digits: all seconds
            seconds = value
        } else if digitCount <= 4 {
            // 3-4 digits: last 2 are seconds, rest are minutes
            seconds = value % 100
            minutes = value / 100
        } else {
            // 5+ digits: last 2 are seconds, next 2 are minutes, rest are hours
            seconds = value % 100
            minutes = (value / 100) % 100
            hours = value / 10000
        }

        // Validate ranges — maximum accepted timer is 23:59:59.
        guard seconds < 60, minutes < 60, hours <= 23 else { return nil }

        return TimeInterval(hours * 3600 + minutes * 60 + seconds)
    }
}

/// Factory for auto-detecting input format
class TimeInputParserFactory {
    static func createParser(for input: String) -> TimeInputParser {
        // For now, always use Google-style parser
        // Can extend to support multiple formats in the future
        return GoogleStyleParser()
    }
}
