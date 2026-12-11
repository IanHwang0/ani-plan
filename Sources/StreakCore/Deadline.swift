import Foundation

extension DayClock {
    /// The first reset moment strictly after `date`: when the current logical day ends.
    public func nextReset(after date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let today = day(for: date)
        let next = today.adding(days: 1)
        let comps = DateComponents(year: next.year, month: next.month, day: next.day,
                                   hour: resetHour, minute: resetMinute)
        return calendar.date(from: comps)!
    }
}

/// How close the day is to ending with unfinished items.
public enum DeadlineRisk: Equatable, Sendable {
    /// Everything is done, or there is nothing to do.
    case safe
    /// Items are open but the reset is still far away.
    case open(remaining: TimeInterval)
    /// Items are open and the reset is within the warning window.
    case warning(remaining: TimeInterval)
    /// Items are open and the reset is within the urgent window.
    case urgent(remaining: TimeInterval)

    public var remaining: TimeInterval? {
        switch self {
        case .safe: nil
        case .open(let r), .warning(let r), .urgent(let r): r
        }
    }
}

public struct Deadline: Sendable {
    public var warningWindow: TimeInterval = 4 * 3600
    public var urgentWindow: TimeInterval = 1 * 3600

    public init() {}

    public func risk(now: Date, clock: DayClock, allDone: Bool, itemCount: Int) -> DeadlineRisk {
        if allDone || itemCount == 0 { return .safe }
        let remaining = clock.nextReset(after: now).timeIntervalSince(now)
        if remaining <= urgentWindow { return .urgent(remaining: remaining) }
        if remaining <= warningWindow { return .warning(remaining: remaining) }
        return .open(remaining: remaining)
    }

    /// "3h 20m" / "45m".
    public static func format(_ interval: TimeInterval) -> String {
        let minutes = max(0, Int(interval / 60))
        let h = minutes / 60, m = minutes % 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

/// One dot in the recent-days row.
public struct DayMark: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case done
        case missed
        case noRecord
        /// Today, still in progress (done == every item checked so far).
        case today(done: Bool)
    }
    public var day: Day
    public var state: State
}

extension Streak {
    /// The last `count` days ending with `today`, oldest first.
    public static func recent(history: [Day: Bool], today: Day, count: Int = 7) -> [DayMark] {
        (0..<count).reversed().map { offset in
            let day = today.adding(days: -offset)
            if offset == 0 { return DayMark(day: day, state: .today(done: history[day] == true)) }
            switch history[day] {
            case true?: return DayMark(day: day, state: .done)
            case false?: return DayMark(day: day, state: .missed)
            case nil: return DayMark(day: day, state: .noRecord)
            }
        }
    }
}
