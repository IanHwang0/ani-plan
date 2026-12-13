import Foundation

public struct WidgetConfig: Codable, Equatable, Sendable {
    public var goalsPath: String
    public var resetHour: Int
    public var resetMinute: Int
    /// "HH:MM" for the daily reminder, "off" to disable. Missing means 20:00.
    public var reminder: String?

    public init(goalsPath: String, resetHour: Int = 4, resetMinute: Int = 0, reminder: String? = nil) {
        self.goalsPath = goalsPath
        self.resetHour = resetHour
        self.resetMinute = resetMinute
        self.reminder = reminder
    }

    public static var defaultConfig: WidgetConfig {
        firstConfig(stateDirectory: StateStore.defaultDirectory)
    }

    /// Where versions up to 0.3 kept the list when no file was chosen.
    public static let legacyGoalsPath = NSString(string: "~/Documents/ani-plan/GOALS.md").expandingTildeInPath

    /// The settings for a Mac without a saved config: the list lives next to the app's other
    /// state as `plan.md`, unless an older version already started one in Documents.
    public static func firstConfig(
        stateDirectory: URL,
        fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> WidgetConfig {
        if fileExists(legacyGoalsPath) { return WidgetConfig(goalsPath: legacyGoalsPath) }
        return WidgetConfig(goalsPath: stateDirectory.appendingPathComponent("plan.md").path)
    }
}

/// Small JSON files in a state directory (default: ~/Library/Application Support/StreakWidget).
public struct StateStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("StreakWidget", isDirectory: true)
    }

    private var configURL: URL { directory.appendingPathComponent("config.json") }
    private var historyURL: URL { directory.appendingPathComponent("history.json") }

    /// Loads config.json, creating it with defaults on first run.
    public func loadConfig() throws -> WidgetConfig {
        if let data = try? Data(contentsOf: configURL) {
            return try JSONDecoder().decode(WidgetConfig.self, from: data)
        }
        let config = WidgetConfig.firstConfig(stateDirectory: directory)
        try write(config, to: configURL)
        return config
    }

    public func saveConfig(_ config: WidgetConfig) throws {
        try write(config, to: configURL)
    }

    public func loadHistory() -> [Day: Bool] {
        guard let data = try? Data(contentsOf: historyURL),
              let raw = try? JSONDecoder().decode([String: Bool].self, from: data) else { return [:] }
        var out: [Day: Bool] = [:]
        for (k, v) in raw { if let d = Day(k) { out[d] = v } }
        return out
    }

    public func saveHistory(_ history: [Day: Bool]) throws {
        let raw = Dictionary(uniqueKeysWithValues: history.map { ($0.key.description, $0.value) })
        try write(raw, to: historyURL)
    }

    private func write<T: Encodable>(_ value: T, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(value).write(to: url, options: .atomic)
    }
}

/// Reads and writes GOALS.md. Writes only when the text actually changed,
/// so the widget and an editor don't bounce changes back and forth.
public struct GoalsFile: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func read() throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    public var modificationDate: Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    /// Writes the starter list if there is no file yet, creating its folder too.
    /// - Returns: true if the file was created.
    @discardableResult
    public func createIfMissing() throws -> Bool {
        guard !FileManager.default.fileExists(atPath: url.path) else { return false }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try GoalsDocument.starterText.write(to: url, atomically: true, encoding: .utf8)
        return true
    }

    /// Returns true if the file was written.
    @discardableResult
    public func writeIfChanged(_ text: String, original: String) throws -> Bool {
        guard text != original else { return false }
        try text.write(to: url, atomically: true, encoding: .utf8)
        return true
    }
}
