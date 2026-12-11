import AppKit
import StreakCore
import SwiftUI

/// A panel that floats above normal windows on every Space, can take keyboard
/// focus for the "add item" field, but never activates the app or steals focus on click.
final class PinnedPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: PinnedPanel!
    private var store: WidgetStore!
    static let margin: CGFloat = 12

    func applicationDidFinishLaunching(_ notification: Notification) {
        let options = LaunchOptions.parse(CommandLine.arguments)
        store = WidgetStore(options: options)

        panel = PinnedPanel(
            contentRect: NSRect(x: 0, y: 0, width: 280, height: 200),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isMovable = false
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.title = "StreakWidget"

        let hosting = NSHostingView(rootView: WidgetView(store: store))
        hosting.sizingOptions = [.preferredContentSize]
        panel.contentView = hosting

        NotificationCenter.default.addObserver(
            self, selector: #selector(pin), name: NSWindow.didResizeNotification, object: panel)
        NotificationCenter.default.addObserver(
            self, selector: #selector(pin), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        store.start()
        pin()
        panel.orderFrontRegardless()
    }

    /// Keeps the panel's top-right corner at the top-right of the main screen's visible area.
    @objc private func pin() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let origin = NSPoint(
            x: visible.maxX - size.width - Self.margin,
            y: visible.maxY - size.height - Self.margin)
        if panel.frame.origin != origin {
            panel.setFrameOrigin(origin)
        }
    }
}

struct LaunchOptions {
    var goalsPath: String?
    var stateDirectory: URL?

    /// `--goals <path>` overrides the GOALS.md path from config.json.
    /// `--state-dir <dir>` keeps config and history somewhere else (handy for trying it out).
    static func parse(_ args: [String]) -> LaunchOptions {
        var o = LaunchOptions()
        var i = 1
        while i < args.count {
            switch args[i] {
            case "--goals" where i + 1 < args.count:
                o.goalsPath = NSString(string: args[i + 1]).expandingTildeInPath
                i += 1
            case "--state-dir" where i + 1 < args.count:
                o.stateDirectory = URL(fileURLWithPath: NSString(string: args[i + 1]).expandingTildeInPath)
                i += 1
            default:
                break
            }
            i += 1
        }
        return o
    }
}
