import AppKit
import Foundation

// `--analyze-photo <path> [--ask-claude]` prints the look read from a pet photo as JSON and exits.
if let i = CommandLine.arguments.firstIndex(of: "--analyze-photo"), i + 1 < CommandLine.arguments.count {
    let url = URL(fileURLWithPath: NSString(string: CommandLine.arguments[i + 1]).expandingTildeInPath)
    do {
        let (local, cutout) = try MainActor.assumeIsolated { try PetPhoto.read(url) }
        // `--ask-claude` also asks Claude Code and prints the corrected look.
        let look = CommandLine.arguments.contains("--ask-claude") ? local.applying(try ClaudeCoat.ask(about: cutout)) : local
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        print(String(decoding: try encoder.encode(look), as: UTF8.self))
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // no Dock icon, no menu bar takeover
app.run()
