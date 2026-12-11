import Foundation

/// A once-a-day nudge at a set time (default 20:00) while today's items are still open.
public struct Reminder: Equatable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int = 20, minute: Int = 0) {
        self.hour = hour
        self.minute = minute
    }

    /// Parses config text: "20:00" → 20:00, "off" → nil (disabled), nil or junk → the 20:00 default.
    public static func from(config value: String?) -> Reminder? {
        guard let value else { return Reminder() }
        if value.lowercased() == "off" { return nil }
        let parts = value.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return Reminder() }
        return Reminder(hour: parts[0], minute: parts[1])
    }

    /// The reminder moment inside the logical day that contains `date`.
    /// With a 4:00 reset, 20:00 is the same evening; 01:00 would be after midnight.
    public func moment(in date: Date, clock: DayClock) -> Date {
        let end = clock.nextReset(after: date)
        let start = end.addingTimeInterval(-24 * 3600)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = clock.timeZone
        var at = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: start)!
        if at < start { at = calendar.date(byAdding: .day, value: 1, to: at)! }
        return at
    }

    /// True once per logical day: after the reminder time, before the reset, with items still open.
    public func shouldFire(now: Date, clock: DayClock, allDone: Bool, itemCount: Int, lastFired: Day?) -> Bool {
        guard !allDone, itemCount > 0 else { return false }
        if lastFired == clock.day(for: now) { return false }
        return now >= moment(in: now, clock: clock)
    }
}
