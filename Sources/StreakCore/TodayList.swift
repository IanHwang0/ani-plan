import Foundation

/// One row of the panel's list: a routine due today or a one-off item for today.
public struct TodayEntry: Equatable, Sendable, Identifiable {
    public enum Kind: Equatable, Sendable {
        /// Repeats; `weekdays` is nil when it repeats every day.
        case routine(weekdays: Set<Int>?)
        /// Once; `since` is the first day it was planned for when it was moved to today.
        case once(since: Day?)
    }

    /// The file line, for edits that must hit the same item.
    public let line: Int
    public let text: String
    public let done: Bool
    public let kind: Kind

    public init(line: Int, text: String, done: Bool, kind: Kind) {
        self.line = line
        self.text = text
        self.done = done
        self.kind = kind
    }

    public var id: String { "\(line):\(text)" }

    public var isRoutine: Bool {
        if case .routine = kind { true } else { false }
    }
}

extension GoalsDocument {
    /// The panel's list for `day`: routines due that day in file order, then the one-off items
    /// dated that day.
    public func today(on day: Day) -> [TodayEntry] {
        let routines = routineEntries
            .filter { $0.item.isDue(on: day) }
            .map { TodayEntry(line: $0.line, text: $0.item.text, done: $0.item.done,
                              kind: .routine(weekdays: $0.item.weekdays)) }
        let once = datedItems
            .filter { $0.item.date == day }
            .map { TodayEntry(line: $0.line, text: $0.item.text, done: $0.item.done,
                              kind: .once(since: $0.item.since)) }
        return routines + once
    }

    /// One-off items planned after `day`, soonest first.
    public func upcoming(after day: Day) -> [Located<DatedItem>] {
        datedItems.filter { $0.item.date > day }
            .sorted { ($0.item.date, $0.line) < ($1.item.date, $1.line) }
    }
}
