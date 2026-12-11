import AppKit
import StreakCore
import SwiftUI

/// A panel that floats above normal windows on every Space and never activates the app.
///
/// It becomes the key window only while the "add item" field is open. macOS draws a key
/// window's Liquid Glass much clearer than a non-key one (in the window server, not in our
/// layers), so a panel that turned key on every click visibly changed its glass.
final class PinnedPanel: NSPanel {
    var allowsKey = false
    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }
    /// When false, the window goes exactly where it is put, even up against the menu bar
    /// (the pet hanging from the top edge of a planner that sits just below it).
    var keepsOnScreen = true
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        keepsOnScreen ? super.constrainFrameRect(frameRect, to: screen) : frameRect
    }
}

/// Delivers the very first click to the controls, even though the panel is not the key window.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: PinnedPanel!
    private var store: WidgetStore!
    private var historyWindow: HistoryWindow?
    private var edge: EdgePanelController!
    private var pet: PetController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let options = LaunchOptions.parse(CommandLine.arguments)
        store = WidgetStore(options: options)
        PetPhoto.directory = options.stateDirectory ?? StateStore.defaultDirectory
        if let photo = options.petPhoto { PetPhoto.use(photo) }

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
        panel.title = "AniPlan"

        let panelState = PanelState()
        let history = HistoryWindow(store: store)
        historyWindow = history
        let hosting = FirstClickHostingView(rootView: WidgetView(store: store, panel: panelState,
                                                                 showHistory: { history.show() }))
        hosting.sizingOptions = []
        panel.contentView = Self.glassContainer(around: hosting, cornerRadius: 18)

        NotificationCenter.default.addObserver(
            self, selector: #selector(relayout), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        store.start()
        edge = EdgePanelController(panel: panel, state: panelState)
        edge.start()
        if UserDefaults.standard.string(forKey: PetController.kindKey) == nil { askForPet() }
        pet = PetController(planner: panel, panelState: panelState, store: store, edge: edge,
                            forcedMood: options.petMood)
        edge.companionFrame = { [weak self] in self?.pet?.frame }
        pet.start()
        if options.showHistory { history.show() }
    }

    /// Wraps the SwiftUI content in a see-through backdrop that blurs whatever is behind
    /// the panel: Liquid Glass on macOS 26+, a translucent HUD material before that.
    /// Auto Layout pins the content to the backdrop, so the panel grows and shrinks with it.
    private static func glassContainer(around content: NSView, cornerRadius: CGFloat) -> NSView {
        content.translatesAutoresizingMaskIntoConstraints = false
        let container: NSView
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = cornerRadius
            // Clear glass shows more of what's behind; a faint white tint keeps it bright and the text readable.
            glass.style = .clear
            glass.tintColor = NSColor.white.withAlphaComponent(0.10)
            glass.contentView = content
            container = glass
        } else {
            let blur = NSVisualEffectView()
            blur.material = .hudWindow
            blur.blendingMode = .behindWindow
            blur.state = .active
            blur.wantsLayer = true
            blur.layer?.cornerRadius = cornerRadius
            blur.layer?.masksToBounds = true
            blur.addSubview(content)
            container = blur
        }
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            content.topAnchor.constraint(equalTo: container.topAnchor),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        return container
    }

    /// First launch: say what the app does and let the user pick who lives on the screen edge.
    private func askForPet() {
        let alert = NSAlert()
        alert.messageText = "Welcome to ani-plan"
        alert.informativeText = """
            Your daily list lives in \((store.goalsPath as NSString).abbreviatingWithTildeInPath). \
            Edit it here or in any text editor; both stay in sync.

            Click the pet peeking from the right edge, or push the pointer against that edge, \
            to open the planner. The pet only falls asleep once today's list is done.

            Who should live on your screen? You can change this later with the gear button.
            """
        alert.addButton(withTitle: "🐱 Cat")
        alert.addButton(withTitle: "🐶 Dog")
        alert.addButton(withTitle: "My pet's photo…")
        NSApp.activate()
        switch alert.runModal() {
        case .alertSecondButtonReturn:
            UserDefaults.standard.set(PetKind.dog.rawValue, forKey: PetController.kindKey)
        case .alertThirdButtonReturn:
            PetPhoto.choose()
            // Cancelled, or the photo could not be read: fall back to the cat.
            if UserDefaults.standard.string(forKey: PetController.kindKey) == nil {
                UserDefaults.standard.set(PetKind.cat.rawValue, forKey: PetController.kindKey)
            }
        default:
            UserDefaults.standard.set(PetKind.cat.rawValue, forKey: PetController.kindKey)
        }
    }

    /// Keeps the panel against the right edge (open or hidden) when its size or the screen changes.
    @objc private func relayout() {
        edge?.relayout()
    }
}

struct LaunchOptions {
    var goalsPath: String?
    var stateDirectory: URL?
    var showHistory = false
    var petMood: PetMood?
    var petPhoto: URL?

    /// `--goals <path>` overrides the GOALS.md path from config.json.
    /// `--state-dir <dir>` keeps config and history somewhere else (handy for trying it out).
    /// `--show-history` opens the month history window at launch.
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
            case "--pet-mood" where i + 1 < args.count:
                // For checking the pet's looks: awake, drowsy or asleep.
                switch args[i + 1] {
                case "awake": o.petMood = .awake
                case "drowsy": o.petMood = .drowsy
                case "asleep": o.petMood = .asleep
                default: break
                }
                i += 1
            case "--pet-photo" where i + 1 < args.count:
                // Reads the pet in this photo at launch, as if picked from the menu.
                o.petPhoto = URL(fileURLWithPath: NSString(string: args[i + 1]).expandingTildeInPath)
                i += 1
            case "--show-history":
                o.showHistory = true
            default:
                break
            }
            i += 1
        }
        return o
    }
}
