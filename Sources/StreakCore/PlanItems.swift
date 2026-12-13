import Foundation

/// An item and the line it was read from. Edits pass both, so an edit made after the file
/// changed underneath fails instead of hitting the wrong line.
public struct Located<Item: Equatable & Sendable>: Equatable, Sendable {
    public let line: Int
    public let item: Item

    public init(line: Int, item: Item) {
        self.line = line
        self.item = item
    }
}

/// A one-off item for a given day: `- [ ] 2026-12-20 Buy a gift` between the dated markers.
public struct DatedItem: Equatable, Sendable {
    public var text: String
    public var done: Bool
    public var date: Day
    /// The day it was first planned for, once it has moved on unfinished.
    public var since: Day?

    public init(text: String, done: Bool, date: Day, since: Day? = nil) {
        self.text = text
        self.done = done
        self.date = date
        self.since = since
    }
}

/// A month or year goal with optional sub-steps (nested checkboxes under it).
public struct BigPlan: Equatable, Sendable {
    public var line: Int
    public var text: String
    public var done: Bool
    public var steps: [Located<DailyItem>]

    public init(line: Int, text: String, done: Bool, steps: [Located<DailyItem>] = []) {
        self.line = line
        self.text = text
        self.done = done
        self.steps = steps
    }
}

public enum PlanScope: String, CaseIterable, Sendable {
    case month, year

    /// The heading written for a new section.
    public var heading: String {
        switch self {
        case .month: "This month"
        case .year: "This year"
        }
    }

    fileprivate var headingPattern: Regex<Substring> {
        switch self {
        case .month: #/^#{1,6}\s+(?:이번 달|This month)\s*$/#
        case .year: #/^#{1,6}\s+(?:올해|This year)\s*$/#
        }
    }
}

extension GoalsDocument {
    private static var datedStartPattern: Regex<Substring> { #/^\s*<!--\s*dated:start\s*-->\s*$/# }
    private static var datedEndPattern: Regex<Substring> { #/^\s*<!--\s*dated:end\s*-->\s*$/# }
    private static var datedPattern: Regex<(Substring, mark: Substring, date: Substring, text: Substring)> {
        #/^\s*[-*] \[(?<mark>[ xX])\] (?<date>\d{4}-\d{2}-\d{2}) (?<text>.*)$/#
    }
    private static var sincePattern: Regex<(Substring, since: Substring)> {
        #/\s*<!--\s*since\s+(?<since>\d{4}-\d{2}-\d{2})\s*-->\s*$/#
    }
    private static var dailyEndPattern: Regex<Substring> { #/^\s*<!--\s*daily:end\s*-->\s*$/# }

    // MARK: - Dated items

    private var datedRange: (start: Int, end: Int)? {
        guard let start = lines.firstIndex(where: { $0.wholeMatch(of: Self.datedStartPattern) != nil }),
              let end = lines[(start + 1)...].firstIndex(where: { $0.wholeMatch(of: Self.datedEndPattern) != nil })
        else { return nil }
        return (start, end)
    }

    /// Every dated item, in file order.
    public var datedItems: [Located<DatedItem>] {
        guard let r = datedRange else { return [] }
        return ((r.start + 1)..<r.end).compactMap { i in
            Self.parseDated(lines[i]).map { Located(line: i, item: $0) }
        }
    }

    private static func parseDated(_ line: String) -> DatedItem? {
        guard let m = line.wholeMatch(of: datedPattern), let date = Day(String(m.output.date)) else { return nil }
        var text = String(m.output.text)
        var since: Day?
        if let s = text.firstMatch(of: sincePattern) {
            since = Day(String(s.output.since))
            text.removeSubrange(s.range)
        }
        return DatedItem(text: text, done: m.output.mark != " ", date: date, since: since)
    }

    private static func line(for item: DatedItem) -> String {
        var out = "- [\(item.done ? "x" : " ")] \(item.date) \(item.text)"
        if let since = item.since, since != item.date { out += " <!-- since \(since) -->" }
        return out
    }

    /// Adds a one-off item for `date`, keeping the block in date order. Creates the block
    /// right after the daily list if the file has none.
    public mutating func addDated(_ text: String, on date: Day) throws {
        let trimmed = Self.oneLine(text)
        guard !trimmed.isEmpty else { throw GoalsError.emptyItemText }
        let newLine = Self.line(for: DatedItem(text: trimmed, done: false, date: date))
        guard let r = datedRange else {
            let at = (lines.firstIndex { $0.wholeMatch(of: Self.dailyEndPattern) != nil }).map { $0 + 1 } ?? lines.count
            lines.insert(contentsOf: ["<!-- dated:start -->", newLine, "<!-- dated:end -->"], at: at)
            return
        }
        let later = datedItems.first { $0.item.date > date }
        lines.insert(newLine, at: later?.line ?? r.end)
    }

    /// Moves every unfinished item from before `today` to `today`, remembering its first day.
    public mutating func rollOver(to today: Day) {
        for entry in datedItems where !entry.item.done && entry.item.date < today {
            var item = entry.item
            item.since = item.since ?? item.date
            item.date = today
            lines[entry.line] = Self.line(for: item)
        }
    }

    // MARK: - Edits by line

    /// The text a checkbox line shows: without its date and without trailing markers.
    private func shownText(at line: Int) -> String? {
        guard lines.indices.contains(line) else { return nil }
        if let r = datedRange, line > r.start, line < r.end, let dated = Self.parseDated(lines[line]) {
            return dated.text
        }
        if let r = routineEntries.first(where: { $0.line == line }) { return r.item.text }
        guard let m = lines[line].wholeMatch(of: Self.itemPattern) else { return nil }
        return String(m.output.text)
    }

    /// Checks or unchecks the checkbox on `line`, if it still shows `expecting`.
    public mutating func setDone(_ done: Bool, line: Int, expecting: String) throws {
        guard shownText(at: line) == expecting,
              let m = lines[line].wholeMatch(of: Self.itemPattern) else { throw GoalsError.itemChanged }
        lines[line] = "\(m.output.indent)\(m.output.bullet) [\(done ? "x" : " ")] \(m.output.text)"
    }

    /// Removes the item on `line` together with any lines nested under it.
    public mutating func removeLine(_ line: Int, expecting: String) throws {
        guard shownText(at: line) == expecting else { throw GoalsError.itemChanged }
        let indent = lines[line].prefix { $0 == " " || $0 == "\t" }.count
        var end = line + 1
        while end < lines.count, !lines[end].trimmingCharacters(in: .whitespaces).isEmpty,
              lines[end].prefix(while: { $0 == " " || $0 == "\t" }).count > indent {
            end += 1
        }
        lines.removeSubrange(line..<end)
    }

    // MARK: - Big plans

    private func sectionRange(_ scope: PlanScope) -> Range<Int>? {
        guard let h = lines.firstIndex(where: { $0.wholeMatch(of: scope.headingPattern) != nil }) else { return nil }
        var end = h + 1
        while end < lines.count, lines[end].wholeMatch(of: Self.headingPattern) == nil { end += 1 }
        return (h + 1)..<end
    }

    /// The plans under `## This month` or `## This year`: top-level checkboxes, each with the
    /// checkboxes indented under it as steps.
    public func plans(_ scope: PlanScope) -> [BigPlan] {
        guard let range = sectionRange(scope) else { return [] }
        var out: [BigPlan] = []
        for i in range {
            guard let m = lines[i].wholeMatch(of: Self.itemPattern) else { continue }
            let item = DailyItem(text: String(m.output.text), done: m.output.mark != " ")
            if m.output.indent.isEmpty {
                out.append(BigPlan(line: i, text: item.text, done: item.done))
            } else if !out.isEmpty {
                out[out.count - 1].steps.append(Located(line: i, item: item))
            }
        }
        return out
    }

    /// Adds a plan at the end of its section, starting the section at the end of the file if needed.
    public mutating func addPlan(_ text: String, scope: PlanScope) throws {
        let trimmed = Self.oneLine(text)
        guard !trimmed.isEmpty else { throw GoalsError.emptyItemText }
        let newLine = "- [ ] \(trimmed)"
        if let range = sectionRange(scope) {
            // After the last non-blank line of the section.
            var at = range.upperBound
            while at > range.lowerBound, lines[at - 1].trimmingCharacters(in: .whitespaces).isEmpty { at -= 1 }
            lines.insert(newLine, at: at)
            return
        }
        while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty { lines.removeLast() }
        lines.append(contentsOf: ["", "## \(scope.heading)", newLine, ""])
    }

    /// Adds a step under the plan on `planLine`, after its last step.
    public mutating func addStep(_ text: String, toPlanAt planLine: Int, expecting: String) throws {
        let trimmed = Self.oneLine(text)
        guard !trimmed.isEmpty else { throw GoalsError.emptyItemText }
        guard shownText(at: planLine) == expecting else { throw GoalsError.itemChanged }
        var at = planLine + 1
        while at < lines.count, lines[at].hasPrefix(" ") || lines[at].hasPrefix("\t"),
              !lines[at].trimmingCharacters(in: .whitespaces).isEmpty {
            at += 1
        }
        lines.insert("  - [ ] \(trimmed)", at: at)
    }
}
