import AppKit
import Foundation
import StreakCore

@MainActor
final class WidgetStore: ObservableObject {
    @Published private(set) var items: [DailyItem] = []
    @Published private(set) var current = 0
    @Published private(set) var best = 0
    @Published private(set) var day: Day?
    @Published private(set) var error: String?

    private let state: StateStore
    private var config: WidgetConfig
    private var history: [Day: Bool]
    private let file: GoalsFile
    private var lastSeenModification: Date?
    private var lastDay: Day?
    private var timer: Timer?

    var goalsPath: String { file.url.path }

    init(options: LaunchOptions) {
        state = StateStore(directory: options.stateDirectory ?? StateStore.defaultDirectory)
        var config = (try? state.loadConfig()) ?? .defaultConfig
        if let path = options.goalsPath { config.goalsPath = path }
        self.config = config
        history = state.loadHistory()
        file = GoalsFile(url: URL(fileURLWithPath: config.goalsPath))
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

    func add(_ text: String) {
        perform { try $0.addItem(text) }
    }

    func remove(_ index: Int) {
        perform { try $0.removeItem(at: index) }
    }

    func openGoals() {
        NSWorkspace.shared.open(file.url)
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
            current = result.current
            best = result.best
            day = result.day
            error = nil
        } catch {
            self.error = "\(error)"
        }
        lastSeenModification = file.modificationDate
        lastDay = today
    }
}
