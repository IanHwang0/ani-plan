import Foundation
import Testing
@testable import StreakCore

@Suite struct FirstRunTests {
    @Test func starterListParses() throws {
        let doc = try GoalsDocument(text: GoalsDocument.starterText)
        #expect(doc.items.count == 3)
        #expect(doc.items.allSatisfy { !$0.done })
        #expect(doc.weeklyItems.count == 1)
    }

    @Test func createsStarterFileAndFolderOnce() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("aniplan-\(UUID().uuidString)/nested")
        defer { try? FileManager.default.removeItem(at: dir.deletingLastPathComponent()) }
        let file = GoalsFile(url: dir.appendingPathComponent("GOALS.md"))
        #expect(try file.createIfMissing())
        #expect(try file.read() == GoalsDocument.starterText)
        try "- mine".write(to: file.url, atomically: true, encoding: .utf8)
        #expect(try !file.createIfMissing())
        #expect(try file.read() == "- mine")
    }

    @Test func missingDailyBlockCanBeAdded() throws {
        let notes = "# Notes\n\nSome text."
        #expect(throws: GoalsError.missingDailyBlock) { try GoalsDocument(text: notes) }
        let fixed = GoalsDocument.addingDailyBlock(to: notes)
        #expect(fixed.hasPrefix(notes))
        var doc = try GoalsDocument(text: fixed)
        #expect(doc.items.isEmpty)
        try doc.addItem("Stretch")
        try doc.addDated("Call the bank", on: Day(year: 2026, month: 12, day: 14))
        #expect(doc.items.map(\.text) == ["Stretch"])
        #expect(doc.datedItems.count == 1)
        // Adding to a file without a trailing newline keeps the original last line intact.
        #expect(fixed.contains("Some text.\n"))
    }

    @Test func newInstallsKeepTheListWithTheAppState() {
        let state = URL(fileURLWithPath: "/tmp/state")
        let fresh = WidgetConfig.firstConfig(stateDirectory: state, fileExists: { _ in false })
        #expect(fresh.goalsPath == "/tmp/state/plan.md")
        // A list an older version started in Documents stays where it is.
        let older = WidgetConfig.firstConfig(stateDirectory: state,
                                             fileExists: { $0 == WidgetConfig.legacyGoalsPath })
        #expect(older.goalsPath == WidgetConfig.legacyGoalsPath)
    }

    @Test func firstListReplacesTheStarterItems() throws {
        var doc = try GoalsDocument(text: GoalsDocument.starterText)
        #expect(doc.items.map(\.text) == GoalsDocument.starterItems)
        try doc.replaceItems(with: ["Read 10 pages", "Stretch"])
        #expect(doc.items.map(\.text) == ["Read 10 pages", "Stretch"])
        #expect(doc.items.allSatisfy { !$0.done })
        // The weekly list and the rest of the file stay.
        #expect(doc.weeklyItems.count == 1)
        let again = try GoalsDocument(text: doc.text)
        #expect(again.items.count == 2)
    }
}
