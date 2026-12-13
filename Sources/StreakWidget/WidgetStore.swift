import AppKit
import Foundation
import UniformTypeIdentifiers
import StreakCore

@MainActor
final class WidgetStore: ObservableObject {
    /// Today's list as the panel shows it: routines due today, then one-off items for today.
    @Published private(set) var entries: [TodayEntry] = []
    /// Every routine, also the ones off today (for the Plans window and the first-run tour).
    @Published private(set) var routines: [Located<DailyItem>] = []
    /// One-off items planned after today, soonest first.
    @Published private(set) var upcoming: [Located<DatedItem>] = []
    @Published private(set) var monthPlans: [BigPlan] = []
    @Published private(set) var yearPlans: [BigPlan] = []
    /// Items under `## This week`. Not part of the streak.
    @Published private(set) var weekly: [DailyItem] = []
    @Published private(set) var current = 0
    @Published private(set) var best = 0
    /// Saved rest days: a missed day uses one instead of breaking the streak.
    @Published private(set) var restDays = 0
    @Published private(set) var day: Day?
    @Published private(set) var error: String?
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

    /// The panel's rows as plain items (the pet, the Appearance preview).
    var items: [DailyItem] { entries.map { DailyItem(text: $0.text, done: $0.done) } }

    /// The routines due today: only these decide the streak, the warning ring and the reminder.
    private var dueRoutines: [DailyItem] {
        entries.filter(\.isRoutine).map { DailyItem(text: $0.text, done: $0.done) }
    }

    /// Where the list lives when the user has not chosen a Markdown file.
    var builtInPath: String { state.directory.appendingPathComponent("plan.md").path }
    var usesBuiltInList: Bool { file.url.standardizedFileURL.path == URL(fileURLWithPath: builtInPath).standardizedFileURL.path }

    init(options: LaunchOptions) {
        state = StateStore(directory: options.stateDirectory ?? StateStore.defaultDirectory)
        var config = (try? state.loadConfig()) ?? .firstConfig(stateDirectory: state.directory)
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
        let due = dueRoutines
        reminder.check(now: Date(), clock: clock, items: due)
        let next = deadline.risk(now: Date(), clock: clock,
                                 allDone: !due.isEmpty && due.allSatisfy(\.done),
                                 itemCount: due.count)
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

    /// Checks or unchecks a row of today's list.
    func toggle(_ entry: TodayEntry) {
        setDone(!entry.done, line: entry.line, text: entry.text)
    }

    /// Checks or unchecks the item on `line` (a routine, one-off item, plan or step), if it
    /// still reads `text`; the file may have changed since the row was drawn.
    func setDone(_ done: Bool, line: Int, text: String) {
        perform { try $0.setDone(done, line: line, expecting: text) }
    }

    /// Removes the item on `line` and anything nested under it, if it still reads `text`.
    func remove(line: Int, text: String) {
        perform { try $0.removeLine(line, expecting: text) }
    }

    func toggleWeekly(_ index: Int) {
        guard weekly.indices.contains(index) else { return }
        let done = !weekly[index].done
        perform { try $0.setWeeklyDone(done, at: index) }
    }

    /// Adds a routine; `weekdays` limits it to those days (nil: every day).
    func addRoutine(_ text: String, weekdays: Set<Int>? = nil) {
        perform { try $0.addItem(text, weekdays: weekdays) }
    }

    /// Adds a one-off item for `date` (today or later).
    func addOnce(_ text: String, on date: Day) {
        perform { try $0.addDated(text, on: date) }
    }

    func addPlan(_ text: String, scope: PlanScope) {
        perform { try $0.addPlan(text, scope: scope) }
    }

    func addStep(_ text: String, to plan: BigPlan) {
        perform { try $0.addStep(text, toPlanAt: plan.line, expecting: plan.text) }
    }

    /// Replaces today's items with `texts` (the first-run list).
    func replaceDaily(with texts: [String]) {
        perform { try $0.replaceItems(with: texts) }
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

    func revealGoals() {
        NSWorkspace.shared.activateFileViewerSelecting([file.url])
    }

    /// Goes back to the list kept with the app's state.
    func useBuiltInList() {
        useGoalsFile(URL(fileURLWithPath: builtInPath))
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
        open.title = "Sync with a Markdown file"
        open.message = "ani-plan keeps its list in this file instead, so you can edit it in any text editor. If the file has no list yet, ani-plan adds one at the end."
        open.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText, .plainText]
        open.directoryURL = file.url.deletingLastPathComponent()
        NSApp.activate()
        guard open.runModal() == .OK, let url = open.url else { return }
        useGoalsFile(url)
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
                return "ani-plan is not allowed to open \(file.lastPathComponent). Choose another file under Appearance, Advanced."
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
            var original = try file.read()
            if (try? GoalsDocument(text: original)) == nil {
                // A synced file without lists yet: add empty ones at the end and go on.
                let fixed = GoalsDocument.addingDailyBlock(to: original)
                try file.writeIfChanged(fixed, original: original)
                original = fixed
            }
            let result = try SyncEngine.apply(text: original, history: history, today: today, edit: edit)
            try file.writeIfChanged(result.text, original: original)
            if result.history != history {
                history = result.history
                try state.saveHistory(history)
            }
            let doc = result.document
            entries = doc.today(on: result.day)
            routines = doc.routineEntries
            upcoming = doc.upcoming(after: result.day)
            monthPlans = doc.plans(.month)
            yearPlans = doc.plans(.year)
            weekly = doc.weeklyItems
            current = result.current
            best = result.best
            day = result.day
            recent = Streak.recent(history: history, today: result.day)
            restDays = Streak.restDays(history: history, today: result.day)
            error = nil
            updateRisk()
        } catch GoalsError.itemChanged {
            // The file changed under the row that was clicked: show the new list, then say so.
            lastSeenModification = nil
            perform { _ in }
            self.error = GoalsError.itemChanged.description
            return
        } catch {
            self.error = Self.describe(error, file: file.url)
        }
        lastSeenModification = file.modificationDate
        lastDay = today
    }
}
