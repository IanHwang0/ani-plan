import AppKit
import Foundation
import ServiceManagement

// `--login-item on|off|status` adds this copy to the login items or takes it out, prints the
// state and exits (for checking "Open at Login" without the panel).
if let i = CommandLine.arguments.firstIndex(of: "--login-item"), i + 1 < CommandLine.arguments.count {
    do {
        switch CommandLine.arguments[i + 1] {
        case "on": try SMAppService.mainApp.register()
        case "off": try SMAppService.mainApp.unregister()
        default: break
        }
        print(LoginItem.describe(SMAppService.mainApp.status))
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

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

/// Quits any older copy of this app that is still running, so only one pet is ever on screen.
/// Two copies happen when an update is opened while the old one runs, or when a copy in
/// Downloads and one in Applications are both opened. The newest launch wins, which is what an
/// update needs. A test copy bundled with `BUNDLE_ID=io.github.streakwidget.dev` has its own id,
/// so it never quits the installed app.
@MainActor func retireOlderCopies() {
    guard let id = Bundle.main.bundleIdentifier else { return } // `swift run`: no bundle
    let me = ProcessInfo.processInfo.processIdentifier
    let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
        .filter { $0.processIdentifier != me }
    guard !others.isEmpty else { return }
    others.forEach { $0.terminate() } // a normal quit, so the old copy saves as usual
    let deadline = Date().addingTimeInterval(3)
    while others.contains(where: { !$0.isTerminated }), Date() < deadline {
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
    }
    for other in others where !other.isTerminated {
        NSLog("StreakWidget: older copy (pid %d) did not quit", other.processIdentifier)
    }
}
MainActor.assumeIsolated { retireOlderCopies() }

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // no Dock icon, no menu bar takeover
app.run()
