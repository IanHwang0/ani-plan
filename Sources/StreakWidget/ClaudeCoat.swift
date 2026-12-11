import CoreGraphics
import Foundation
import ImageIO
import StreakCore
import UniformTypeIdentifiers

/// Asks Claude Code (the `claude` command, with the user's own login) to name the species and
/// coat pattern in a small cut-out of the pet. Off unless the user ticks the box when choosing
/// a photo. Only a cut-out of the pet, at most 256 pixels across, is sent, from a temporary folder that is removed after.
enum ClaudeCoat {
    /// Whether the box was ticked last time, so the choice is remembered.
    static let askKey = "askClaudeAboutCoat"
    /// Give up after this long; the local reading stays in place.
    static let timeout: TimeInterval = 90

    /// The `claude` command, if it is installed in one of the usual places. Apps opened from
    /// Finder do not get the shell's PATH, so the common install folders are checked by name.
    static var executable: URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        var folders = ["\(home)/.local/bin", "\(home)/.claude/local", "/opt/homebrew/bin", "/usr/local/bin"]
        folders += (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
        return folders.lazy.map { URL(fileURLWithPath: $0).appendingPathComponent("claude") }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    enum Failure: LocalizedError {
        case notInstalled, timedOut, failed(String), unclear
        var errorDescription: String? {
            switch self {
            case .notInstalled: "Claude Code (the claude command) was not found on this Mac."
            case .timedOut: "Claude did not answer in time."
            case .failed(let detail): "Claude could not check the photo. \(detail)"
            case .unclear: "Claude's answer could not be read."
            }
        }
    }

    /// Sends `cutout` to Claude and returns its reading. Blocks; call it off the main thread.
    static func ask(about cutout: CGImage) throws -> CoatCheck {
        guard let claude = executable else { throw Failure.notInstalled }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("aniplan-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let image = folder.appendingPathComponent("pet.png")
        guard let dest = CGImageDestinationCreateWithURL(image as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw Failure.failed("The cut-out could not be written.") }
        CGImageDestinationAddImage(dest, cutout, nil)
        guard CGImageDestinationFinalize(dest) else { throw Failure.failed("The cut-out could not be written.") }

        let process = Process()
        process.executableURL = claude
        process.currentDirectoryURL = folder
        // Only the file-reading tool, no MCP servers, no saved session.
        process.arguments = ["-p", CoatCheck.prompt(imagePath: image.path),
                             "--tools", "Read", "--allowedTools", "Read",
                             "--strict-mcp-config", "--disable-slash-commands",
                             "--no-session-persistence", "--output-format", "text"]
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = claude.deletingLastPathComponent().path + ":" + (env["PATH"] ?? "/usr/bin:/bin")
        process.environment = env
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        process.standardInput = FileHandle.nullDevice
        let done = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in done.signal() }
        try process.run()
        // Read while waiting so a full pipe cannot stall the command.
        var reply = Data()
        let reader = DispatchQueue(label: "claude-coat-reader")
        reader.async { reply = out.fileHandleForReading.readDataToEndOfFile() }
        if done.wait(timeout: .now() + timeout) == .timedOut {
            process.terminate()
            throw Failure.timedOut
        }
        reader.sync {}
        guard process.terminationStatus == 0 else {
            let message = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            throw Failure.failed(String(message.prefix(200)))
        }
        guard let check = CoatCheck.parse(String(decoding: reply, as: UTF8.self)) else { throw Failure.unclear }
        return check
    }
}
