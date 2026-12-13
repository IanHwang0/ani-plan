import Foundation

public struct SyncResult: Sendable {
    public var document: GoalsDocument
    public var history: [Day: Bool]
    public var day: Day
    public var current: Int
    public var best: Int
    /// The text to write back if it differs from what was read.
    public var text: String { document.text }
}

/// Pure logic shared by the app and the tests: no file access, no clock.
public enum SyncEngine {
    /// Brings a GOALS.md text up to date for `today`:
    /// 1. If the daily block is from an earlier day, records that day's result in history,
    ///    unchecks every routine and moves the block to today.
    /// 2. Moves unfinished one-off items from earlier days to today.
    /// 3. Records today's live result (only routines due today count).
    /// 4. Recomputes the streak and writes it into the `current: N · best: M` line.
    public static func sync(text: String, history: [Day: Bool], today: Day) throws -> SyncResult {
        try sync(document: GoalsDocument(text: text), history: history, today: today)
    }

    public static func sync(document input: GoalsDocument, history input2: [Day: Bool], today: Day) -> SyncResult {
        var doc = input
        var history = input2

        if let blockDay = doc.blockDate {
            if blockDay < today {
                history[blockDay] = doc.allDone(on: blockDay)
                doc.uncheckAll()
                doc.setBlockDate(today)
            }
        } else {
            doc.setBlockDate(today)
        }

        // If the clock went backwards the block keeps its later date; treat that as "today".
        let day = max(doc.blockDate ?? today, today)
        doc.rollOver(to: day)
        history[day] = doc.allDone(on: day)

        let current = Streak.current(history: history, today: day)
        let best = max(Streak.longest(history: history), doc.streak?.best ?? 0, current)
        doc.setStreak(current: current, best: best)
        return SyncResult(document: doc, history: history, day: day, current: current, best: best)
    }

    /// Syncs, applies an edit made in the widget, then syncs again so the streak reflects it.
    public static func apply(
        text: String,
        history: [Day: Bool],
        today: Day,
        edit: (inout GoalsDocument) throws -> Void
    ) throws -> SyncResult {
        let first = try sync(text: text, history: history, today: today)
        var doc = first.document
        try edit(&doc)
        return sync(document: doc, history: first.history, today: today)
    }
}

public enum BackfillError: Error, Equatable, CustomStringConvertible {
    /// Only the day right before today can be changed.
    case notYesterday(Day)
    public var description: String {
        switch self {
        case .notYesterday(let d): "Only yesterday can be back-filled (asked for \(d))"
        }
    }
}

extension SyncEngine {
    /// Marks yesterday as done or missed after the fact, then recomputes the streak.
    /// Rolls the day over first, so a stale block can't overwrite the back-filled value.
    public static func backfill(
        text: String,
        history: [Day: Bool],
        today: Day,
        day: Day,
        done: Bool
    ) throws -> SyncResult {
        let first = try sync(text: text, history: history, today: today)
        guard day == first.day.adding(days: -1) else { throw BackfillError.notYesterday(day) }
        var updated = first.history
        updated[day] = done
        // "best" is never lowered: it also keeps a record older than history.json.
        return sync(document: first.document, history: updated, today: today)
    }
}
