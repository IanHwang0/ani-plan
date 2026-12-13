import Foundation

public struct DailyItem: Equatable, Sendable {
    public var text: String
    public var done: Bool
    /// The weekdays a routine is due (1 = Sunday ... 7 = Saturday); nil means every day.
    public var weekdays: Set<Int>?

    public init(text: String, done: Bool, weekdays: Set<Int>? = nil) {
        self.text = text
        self.done = done
        self.weekdays = weekdays
    }

    public func isDue(on day: Day) -> Bool {
        weekdays?.contains(day.weekday) ?? true
    }
}

/// Weekday names as written in the list file: `<!-- days: mon wed fri -->`.
public enum Weekdays {
    public static let names = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]

    /// Parses "mon wed fri" (commas, case and longer names like "monday" are fine). Nil if none match.
    public static func parse(_ text: String) -> Set<Int>? {
        let words = text.lowercased().split(whereSeparator: { $0 == " " || $0 == "," })
        let found = Set(words.compactMap { w in names.firstIndex { w.hasPrefix($0) }.map { $0 + 1 } })
        return found.isEmpty ? nil : found
    }

    /// "mon wed fri", Sunday first.
    public static func format(_ days: Set<Int>) -> String {
        days.sorted().compactMap { (1...7).contains($0) ? names[$0 - 1] : nil }.joined(separator: " ")
    }

    /// For people: "Weekdays", "Weekends", or "Mon, Wed, Fri" with Monday first.
    public static func short(_ days: Set<Int>) -> String {
        let valid = days.filter { (1...7).contains($0) }
        if valid == [2, 3, 4, 5, 6] { return "Weekdays" }
        if valid == [1, 7] { return "Weekends" }
        if valid.count == 7 { return "Every day" }
        return valid.sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }
            .map { names[$0 - 1].prefix(1).uppercased() + names[$0 - 1].dropFirst() }
            .joined(separator: ", ")
    }
}

public enum GoalsError: Error, Equatable, CustomStringConvertible {
    case missingDailyBlock
    case itemIndexOutOfRange(Int)
    case emptyItemText
    /// The line no longer holds the item the widget showed (the file changed underneath).
    case itemChanged

    public var description: String {
        switch self {
        case .missingDailyBlock:
            return "This file has no daily list yet."
        case .itemIndexOutOfRange(let i):
            return "That item is no longer in the list (number \(i + 1))."
        case .emptyItemText:
            return "Type something for the new item first."
        case .itemChanged:
            return "The list changed a moment ago. Try again."
        }
    }
}

/// A GOALS.md file seen as lines. Only the daily block's checkbox lines, its date
/// attribute and the `current: N · best: M` streak line are ever rewritten;
/// every other line is kept byte for byte.
public struct GoalsDocument: Equatable, Sendable {
    public internal(set) var lines: [String]

    private static var startPattern: Regex<(Substring, date: Substring?)> { #/^\s*<!--\s*daily:start(?:\s+date=(?<date>\d{4}-\d{2}-\d{2}))?\s*-->\s*$/# }
    private static var endPattern: Regex<Substring> { #/^\s*<!--\s*daily:end\s*-->\s*$/# }
    static var itemPattern: Regex<(Substring, indent: Substring, bullet: Substring, mark: Substring, text: Substring)> { #/^(?<indent>\s*)(?<bullet>[-*]) \[(?<mark>[ xX])\] (?<text>.*)$/# }
    private static var streakPattern: Regex<(Substring, current: Substring, best: Substring)> { #/^current:\s*(?<current>\d+)\s*·\s*best:\s*(?<best>\d+)\s*$/# }

    /// `## 이번 주` or `## This week` (any heading level) starts the weekly list.
    private static var weeklyHeadingPattern: Regex<Substring> { #/^#{1,6}\s+(?:이번 주|This week)\s*$/# }
    static var headingPattern: Regex<Substring> { #/^#{1,6}\s.*$/# }

    public init(text: String) throws {
        lines = text.components(separatedBy: "\n")
        _ = try blockRange()
    }

    public var text: String { lines.joined(separator: "\n") }

    // MARK: - Reading

    private func blockRange() throws -> (start: Int, end: Int) {
        guard let start = lines.firstIndex(where: { $0.wholeMatch(of: Self.startPattern) != nil }),
              let end = lines[(start + 1)...].firstIndex(where: { $0.wholeMatch(of: Self.endPattern) != nil })
        else { throw GoalsError.missingDailyBlock }
        return (start, end)
    }

    private var itemLineIndices: [Int] {
        guard let r = try? blockRange() else { return [] }
        return ((r.start + 1)..<r.end).filter { lines[$0].wholeMatch(of: Self.itemPattern) != nil }
    }

    public var blockDate: Day? {
        guard let r = try? blockRange(),
              let m = lines[r.start].wholeMatch(of: Self.startPattern),
              let d = m.output.date else { return nil }
        return Day(String(d))
    }

    /// `<!-- days: mon wed fri -->` at the end of a routine's line.
    private static var daysPattern: Regex<(Substring, days: Substring)> { #/\s*<!--\s*days:\s*(?<days>[^>]*?)\s*-->\s*$/# }

    /// The routines: every checkbox line in the daily block.
    public var items: [DailyItem] {
        routineEntries.map(\.item)
    }

    /// The routines with the line each sits on, for edits that must hit the same line.
    public var routineEntries: [Located<DailyItem>] {
        itemLineIndices.compactMap { i in
            guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { return nil }
            var text = String(m.output.text)
            var weekdays: Set<Int>?
            if let d = text.firstMatch(of: Self.daysPattern) {
                weekdays = Weekdays.parse(String(d.output.days))
                text.removeSubrange(d.range)
            }
            return Located(line: i, item: DailyItem(text: text, done: m.output.mark != " ", weekdays: weekdays))
        }
    }

    /// Top-level checkbox lines in the weekly section (up to the next heading). Nested lines are left alone.
    private var weeklyLineIndices: [Int] {
        guard let h = lines.firstIndex(where: { $0.wholeMatch(of: Self.weeklyHeadingPattern) != nil }) else { return [] }
        var result: [Int] = []
        var i = h + 1
        while i < lines.count, lines[i].wholeMatch(of: Self.headingPattern) == nil {
            if let m = lines[i].wholeMatch(of: Self.itemPattern), m.output.indent.isEmpty { result.append(i) }
            i += 1
        }
        return result
    }

    /// Whether the file has a weekly heading at all.
    public var hasWeeklySection: Bool {
        lines.contains { $0.wholeMatch(of: Self.weeklyHeadingPattern) != nil }
    }

    /// This week's items. They don't affect the streak and are never reset automatically.
    public var weeklyItems: [DailyItem] {
        weeklyLineIndices.compactMap { i in
            guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { return nil }
            return DailyItem(text: String(m.output.text), done: m.output.mark != " ")
        }
    }

    /// True only when there is at least one item and every item is checked.
    public var allDone: Bool {
        let all = items
        return !all.isEmpty && all.allSatisfy(\.done)
    }

    /// Whether `day` counts for the streak: every routine due that day is checked. A day with
    /// routines but none due (a day off) counts as done; a list with no routines never does.
    public func allDone(on day: Day) -> Bool {
        let all = items
        return !all.isEmpty && all.filter { $0.isDue(on: day) }.allSatisfy(\.done)
    }

    public var streak: (current: Int, best: Int)? {
        for line in lines {
            if let m = line.wholeMatch(of: Self.streakPattern),
               let c = Int(m.output.current), let b = Int(m.output.best) {
                return (c, b)
            }
        }
        return nil
    }

    // MARK: - Writing

    public mutating func setDone(_ done: Bool, at index: Int) throws {
        let indices = itemLineIndices
        guard indices.indices.contains(index) else { throw GoalsError.itemIndexOutOfRange(index) }
        let i = indices[index]
        guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { return }
        lines[i] = "\(m.output.indent)\(m.output.bullet) [\(done ? "x" : " ")] \(m.output.text)"
    }

    public mutating func setWeeklyDone(_ done: Bool, at index: Int) throws {
        let indices = weeklyLineIndices
        guard indices.indices.contains(index) else { throw GoalsError.itemIndexOutOfRange(index) }
        let i = indices[index]
        guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { return }
        lines[i] = "\(m.output.indent)\(m.output.bullet) [\(done ? "x" : " ")] \(m.output.text)"
    }

    public mutating func uncheckAll() {
        for (n, item) in items.enumerated() where item.done {
            try? setDone(false, at: n)
        }
    }

    public mutating func setBlockDate(_ day: Day) {
        guard let r = try? blockRange() else { return }
        let indent = lines[r.start].prefix(while: { $0 == " " || $0 == "\t" })
        lines[r.start] = "\(indent)<!-- daily:start date=\(day) -->"
    }

    /// Adds a routine. `weekdays` limits it to those days; nil or all seven means every day.
    public mutating func addItem(_ text: String, weekdays: Set<Int>? = nil) throws {
        let trimmed = Self.oneLine(text)
        guard !trimmed.isEmpty else { throw GoalsError.emptyItemText }
        let r = try blockRange()
        let insertAt = (itemLineIndices.last.map { $0 + 1 }) ?? r.end
        var line = "- [ ] \(trimmed)"
        if let days = weekdays, !days.isEmpty, days.count < 7 {
            line += " <!-- days: \(Weekdays.format(days)) -->"
        }
        lines.insert(line, at: insertAt)
    }

    /// Text from a field or dictation as one list line.
    static func oneLine(_ text: String) -> String {
        text.components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    public mutating func removeItem(at index: Int) throws {
        let indices = itemLineIndices
        guard indices.indices.contains(index) else { throw GoalsError.itemIndexOutOfRange(index) }
        lines.remove(at: indices[index])
    }

    /// Rewrites the first `current: N · best: M` line. Does nothing if there is none.
    public mutating func setStreak(current: Int, best: Int) {
        guard let i = lines.firstIndex(where: { $0.wholeMatch(of: Self.streakPattern) != nil }) else { return }
        lines[i] = "current: \(current) · best: \(best)"
    }
}

extension GoalsDocument {
    /// What a new list file starts with: a few example daily items to edit or remove.
    /// The daily items in `starterText`, so the first-run tour can tell an untouched list.
    public static let starterItems = ["Drink a glass of water", "Move for 10 minutes",
                                      "One small step on something that matters"]

    /// Replaces every daily item with `texts`, all unchecked (the first-run list).
    public mutating func replaceItems(with texts: [String]) throws {
        while !items.isEmpty { try removeItem(at: 0) }
        for text in texts { try addItem(text) }
    }

    public static let starterText = """
        # My goals

        ani-plan keeps your list in this file. Routines go between the two `daily` markers and
        uncheck themselves every morning; end a line with `<!-- days: mon wed fri -->` to keep it
        to those days. One-off items with a date go between the `dated` markers.

        <!-- daily:start -->
        - [ ] Drink a glass of water
        - [ ] Move for 10 minutes
        - [ ] One small step on something that matters
        <!-- daily:end -->
        <!-- dated:start -->
        <!-- dated:end -->

        ## This week
        - [ ] Something to get done by Sunday

        ## Streak
        current: 0 · best: 0

        """

    /// `text` with empty routine and one-off lists added at the end, for a file that has none.
    /// The widget does this on its own when a synced file has no lists yet.
    public static func addingDailyBlock(to text: String) -> String {
        var out = text
        if !out.isEmpty && !out.hasSuffix("\n") { out += "\n" }
        if !out.isEmpty { out += "\n" }
        return out + "<!-- daily:start -->\n<!-- daily:end -->\n<!-- dated:start -->\n<!-- dated:end -->\n"
    }
}
