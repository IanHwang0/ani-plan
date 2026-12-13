import Foundation

/// A calendar day with no time component, written as `yyyy-MM-dd`.
public struct Day: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public init?(_ string: String) {
        let parts = string.split(separator: "-").map { Int($0) }
        guard parts.count == 3, let y = parts[0], let m = parts[1], let d = parts[2],
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(year: y, month: m, day: d)
    }

    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// Returns the day `count` days later (negative for earlier).
    public func adding(days count: Int) -> Day {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let noon = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        let moved = calendar.date(byAdding: .day, value: count, to: noon)!
        let c = calendar.dateComponents([.year, .month, .day], from: moved)
        return Day(year: c.year!, month: c.month!, day: c.day!)
    }

    /// Whole days from this day to `other` (negative when `other` is earlier).
    public func days(until other: Day) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let a = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        let b = calendar.date(from: DateComponents(year: other.year, month: other.month, day: other.day, hour: 12))!
        return calendar.dateComponents([.day], from: a, to: b).day ?? 0
    }

    /// 1 = Sunday ... 7 = Saturday, as in `Calendar.component(.weekday, ...)`.
    public var weekday: Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let noon = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        return calendar.component(.weekday, from: noon)
    }

    // Codable as a plain "yyyy-MM-dd" string.
    public init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        guard let d = Day(s) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Bad day: \(s)"))
        }
        self = d
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(description)
    }
}

/// Maps a moment to the "logical" day, which starts at the reset time instead of midnight.
/// With a 04:00 reset, 2026-12-12 03:59 still belongs to 2026-12-11.
public struct DayClock: Sendable {
    public var resetHour: Int
    public var resetMinute: Int
    public var timeZone: TimeZone

    public init(resetHour: Int = 4, resetMinute: Int = 0, timeZone: TimeZone = .current) {
        self.resetHour = min(max(resetHour, 0), 23)
        self.resetMinute = min(max(resetMinute, 0), 59)
        self.timeZone = timeZone
    }

    public func day(for date: Date) -> Day {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let shifted = date.addingTimeInterval(-Double(resetHour * 3600 + resetMinute * 60))
        let c = calendar.dateComponents([.year, .month, .day], from: shifted)
        return Day(year: c.year!, month: c.month!, day: c.day!)
    }
}
