import Foundation

public struct DailyItem: Equatable, Sendable {
    public var text: String
    public var done: Bool

    public init(text: String, done: Bool) {
        self.text = text
        self.done = done
    }
}

public enum GoalsError: Error, Equatable, CustomStringConvertible {
    case missingDailyBlock
    case itemIndexOutOfRange(Int)
    case emptyItemText

    public var description: String {
        switch self {
        case .missingDailyBlock:
            return "This file has no daily list yet."
        case .itemIndexOutOfRange(let i):
            return "That item is no longer in the list (number \(i + 1))."
        case .emptyItemText:
            return "Type something for the new item first."
        }
    }
}

/// A GOALS.md file seen as lines. Only the daily block's checkbox lines, its date
/// attribute and the `current: N · best: M` streak line are ever rewritten;
/// every other line is kept byte for byte.
public struct GoalsDocument: Equatable, Sendable {
    public private(set) var lines: [String]

    private static var startPattern: Regex<(Substring, date: Substring?)> { #/^\s*<!--\s*daily:start(?:\s+date=(?<date>\d{4}-\d{2}-\d{2}))?\s*-->\s*$/# }
    private static var endPattern: Regex<Substring> { #/^\s*<!--\s*daily:end\s*-->\s*$/# }
    private static var itemPattern: Regex<(Substring, indent: Substring, bullet: Substring, mark: Substring, text: Substring)> { #/^(?<indent>\s*)(?<bullet>[-*]) \[(?<mark>[ xX])\] (?<text>.*)$/# }
    private static var streakPattern: Regex<(Substring, current: Substring, best: Substring)> { #/^current:\s*(?<current>\d+)\s*·\s*best:\s*(?<best>\d+)\s*$/# }

    /// `## 이번 주` or `## This week` (any heading level) starts the weekly list.
    private static var weeklyHeadingPattern: Regex<Substring> { #/^#{1,6}\s+(?:이번 주|This week)\s*$/# }
    private static var headingPattern: Regex<Substring> { #/^#{1,6}\s.*$/# }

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

    public var items: [DailyItem] {
        itemLineIndices.compactMap { i in
            guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { return nil }
            return DailyItem(text: String(m.output.text), done: m.output.mark != " ")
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

    public mutating func addItem(_ text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw GoalsError.emptyItemText }
        let r = try blockRange()
        let insertAt = (itemLineIndices.last.map { $0 + 1 }) ?? r.end
        lines.insert("- [ ] \(trimmed)", at: insertAt)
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

        Check items off in the ani-plan widget or edit them here. The list between the
        two `daily` markers is your daily checklist: it unchecks itself every morning.

        <!-- daily:start -->
        - [ ] Drink a glass of water
        - [ ] Move for 10 minutes
        - [ ] One small step on something that matters
        <!-- daily:end -->

        ## This week
        - [ ] Something to get done by Sunday

        ## Streak
        current: 0 · best: 0

        """

    /// `text` with an empty daily list added at the end, for a file that has none.
    public static func addingDailyBlock(to text: String) -> String {
        var out = text
        if !out.isEmpty && !out.hasSuffix("\n") { out += "\n" }
        if !out.isEmpty { out += "\n" }
        return out + "<!-- daily:start -->\n- [ ] My first daily item\n<!-- daily:end -->\n"
    }
}
