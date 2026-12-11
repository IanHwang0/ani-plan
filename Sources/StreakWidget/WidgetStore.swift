import AppKit
import Foundation
import UniformTypeIdentifiers
import StreakCore

@MainActor
final class WidgetStore: ObservableObject {
    @Published private(set) var items: [DailyItem] = []
    /// Items under `## 이번 주` in GOALS.md. Not part of the streak.
    @Published private(set) var weekly: [DailyItem] = []
    @Published private(set) var current = 0
    @Published private(set) var best = 0
    /// Saved rest days: a missed day uses one instead of breaking the streak.
    @Published private(set) var restDays = 0
    @Published private(set) var day: Day?
    @Published private(set) var error: String?
    /// The list file exists but has no daily block; the view offers to add one.
    @Published private(set) var needsDailyBlock = false
    /// How close today is to ending with open items. Updated every tick.
    @Published private(set) var risk: DeadlineRisk = .safe
    /// The last 7 days, oldest first, for the dots row.
    @Published private(set) var recent: [DayMark] = []
    private let deadline = Deadline()

    private let state: StateStore
    private var config: WidgetConfig
    private let reminder: ReminderNotifier
    @Published private(set) var history: [Day: Bool]
    private var file: GoalsFile
    private var lastSeenModification: Date?
    private var lastDay: Day?
    private var timer: Timer?

    var goalsPath: String { file.url.path }

    init(options: LaunchOptions) {
        state = StateStore(directory: options.stateDirectory ?? StateStore.defaultDirectory)
        var config = (try? state.loadConfig()) ?? .defaultConfig
        if let path = options.goalsPath { config.goalsPath = path }
        self.config = config
        reminder = ReminderNotifier(reminder: Reminder.from(config: config.reminder))
        history = state.loadHistory()
        file = GoalsFile(url: URL(fileURLWithPath: config.goalsPath))
        // First launch (or the file was moved away): start a list with a few examples.
        _ = try? file.createIfMissing()
    }

    private var clock: DayClock {
        DayClock(resetHour: config.resetHour, resetMinute: config.resetMinute)
    }

    func start() {
        refresh()
        // Poll: cheap, and survives editors that replace the file on save.
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let modified = file.modificationDate
        let today = clock.day(for: Date())
        if modified != lastSeenModification || today != lastDay {
            refresh()
        } else {
            updateRisk()
        }
    }

    private func updateRisk() {
        reminder.check(now: Date(), clock: clock, items: items)
        let next = deadline.risk(now: Date(), clock: clock,
                                 allDone: !items.isEmpty && items.allSatisfy(\.done),
                                 itemCount: items.count)
        // Publish only when the shown text or color would change (minute resolution).
        if next != risk, next.remaining.map({ Int($0 / 60) }) != risk.remaining.map({ Int($0 / 60) })
            || Self.level(next) != Self.level(risk) {
            risk = next
        }
    }

    private static func level(_ r: DeadlineRisk) -> Int {
        switch r {
        case .safe: 0
        case .open: 1
        case .warning: 2
        case .urgent: 3
        }
    }

    /// Reads GOALS.md, rolls the day over if needed, writes back only if something changed.
    func refresh() {
        perform { _ in }
    }

    func toggle(_ index: Int) {
        guard items.indices.contains(index) else { return }
        let done = !items[index].done
        perform { try $0.setDone(done, at: index) }
    }

    func toggleWeekly(_ index: Int) {
        guard weekly.indices.contains(index) else { return }
        let done = !weekly[index].done
        perform { try $0.setWeeklyDone(done, at: index) }
    }

    func add(_ text: String) {
        perform { try $0.addItem(text) }
    }

    /// Replaces today's items with `texts` (the first-run list).
    func replaceDaily(with texts: [String]) {
        perform { try $0.replaceItems(with: texts) }
    }

    func remove(_ index: Int) {
        perform { try $0.removeItem(at: index) }
    }

    /// Flips yesterday between done and missed (for a day finished but not checked off in time).
    func toggleYesterday() {
        guard let today = day else { return }
        let yesterday = today.adding(days: -1)
        let done = history[yesterday] != true
        let now = clock.day(for: Date())
        do {
            let original = try file.read()
            let result = try SyncEngine.backfill(text: original, history: history, today: now,
                                                 day: yesterday, done: done)
            try file.writeIfChanged(result.text, original: original)
            history = result.history
            try state.saveHistory(history)
        } catch {
            self.error = "\(error)"
            return
        }
        refresh()
    }

    /// Asks where to save, then writes every recorded day as CSV.
    func exportCSV() {
        let panel = NSSavePanel()
        panel.title = "Export streak history"
        panel.nameFieldStringValue = "streak-history-\(day.map(\.description) ?? "export").csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try HistoryCSV.make(history: history).write(to: url, atomically: true, encoding: .utf8)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch {
            self.error = "Export failed: \(error.localizedDescription)"
        }
    }

    func openGoals() {
        NSWorkspace.shared.open(file.url)
    }

    func revealGoals() {
        NSWorkspace.shared.activateFileViewerSelecting([file.url])
    }

    /// Switches to another Markdown file for the list, and remembers it.
    func useGoalsFile(_ url: URL) {
        config.goalsPath = url.path
        try? state.saveConfig(config)
        file = GoalsFile(url: url)
        _ = try? file.createIfMissing()
        lastSeenModification = nil
        refresh()
    }

    /// Asks for a Markdown file to keep the list in.
    func chooseGoalsFile() {
        let open = NSOpenPanel()
        open.title = "Choose the Markdown file for your list"
        open.message = "ani-plan reads and checks off the items between the daily markers. If there are none, it offers to add them."
        open.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText, .plainText]
        open.directoryURL = file.url.deletingLastPathComponent()
        NSApp.activate()
        guard open.runModal() == .OK, let url = open.url else { return }
        useGoalsFile(url)
    }

    /// Adds an empty daily list to the end of a file that has none.
    func addDailyBlock() {
        do {
            let original = try file.read()
            try file.writeIfChanged(GoalsDocument.addingDailyBlock(to: original), original: original)
            refresh()
        } catch {
            self.error = Self.describe(error, file: file.url)
        }
    }

    /// Plain words for what went wrong, without Cocoa error codes.
    static func describe(_ error: Error, file: URL) -> String {
        if let goals = error as? GoalsError { return goals.description }
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain {
            switch ns.code {
            case NSFileReadNoSuchFileError, NSFileNoSuchFileError:
                return "\(file.lastPathComponent) was not found at \(file.deletingLastPathComponent().path)."
            case NSFileReadNoPermissionError, NSFileWriteNoPermissionError:
                return "ani-plan is not allowed to open \(file.lastPathComponent). Choose another file from the gear menu."
            case NSFileReadInapplicableStringEncodingError:
                return "\(file.lastPathComponent) is not a plain text file."
            default: break
            }
        }
        return "Could not use \(file.lastPathComponent): \(ns.localizedDescription)"
    }

    private func perform(_ edit: (inout GoalsDocument) throws -> Void) {
        let today = clock.day(for: Date())
        do {
            let original = try file.read()
            let result = try SyncEngine.apply(text: original, history: history, today: today, edit: edit)
            try file.writeIfChanged(result.text, original: original)
            if result.history != history {
                history = result.history
                try state.saveHistory(history)
            }
            items = result.document.items
            weekly = result.document.weeklyItems
            current = result.current
            best = result.best
            day = result.day
            recent = Streak.recent(history: history, today: result.day)
            restDays = Streak.restDays(history: history, today: result.day)
            error = nil
            needsDailyBlock = false
            updateRisk()
        } catch GoalsError.missingDailyBlock {
            error = nil
            needsDailyBlock = true
            items = []
            weekly = []
        } catch {
            self.error = Self.describe(error, file: file.url)
        }
        lastSeenModification = file.modificationDate
        lastDay = today
    }
}
