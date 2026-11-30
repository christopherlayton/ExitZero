import Foundation

/// Local calendar days as `yyyy-MM-dd` strings, and day numbers for counting gaps.
enum DayKey {
    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(_ key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }

    static func dayNumber(_ key: String, calendar: Calendar = .current) -> Int? {
        date(key, calendar: calendar).map { dayNumber(for: $0, calendar: calendar) }
    }

    /// Whole days since a fixed reference, in the given calendar.
    static func dayNumber(for date: Date, calendar: Calendar = .current) -> Int {
        let reference = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: 12))!
        let start = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: reference), to: start).day ?? 0
    }
}
