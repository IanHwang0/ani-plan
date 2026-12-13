import AppKit
import Combine
import StreakCore

/// Shared state between the panel controller and the SwiftUI view.
@MainActor
final class PanelState: ObservableObject {
    private static let pinnedKey = "pinned"

    /// A pinned panel stays open; otherwise it hides past the right edge.
    @Published var pinned: Bool {
        didSet { UserDefaults.standard.set(pinned, forKey: Self.pinnedKey) }
    }
    /// Open for this run only, not saved (`--keep-open`, for checking the panel).
    var keepOpen = false
    var staysOpen: Bool { pinned || keepOpen }
    /// True while the "add item" field is open, so the panel does not slide away mid-typing.
    @Published var editing = false
    @Published private(set) var revealed = false
    /// True while another window covers the panel (or it is on another Space); animations rest.
    @Published var occluded = false
    /// The size the SwiftUI content wants; the panel is resized to match.
    @Published var contentSize: CGSize = .zero

    init() {
        pinned = UserDefaults.standard.bool(forKey: Self.pinnedKey)
    }

    fileprivate func setRevealed(_ value: Bool) { revealed = value }
}

/// Slides the panel in when the pointer touches the right screen edge and out again
/// when the pointer leaves it. Polls the pointer position, so it needs no
/// Accessibility or Input Monitoring permission.
@MainActor
final class EdgePanelController {
    private let panel: PinnedPanel
    let state: PanelState
    private let reveal = EdgeReveal()
    private var lastHover = Date.distantPast
    private var timer: Timer?
    private var animating = false
    private var sizeObserver: AnyCancellable?
    private var editObserver: AnyCancellable?
    private let glass = GlassTuner()
    /// Another window (the pet) that counts as "on the panel" for hover purposes.
    var companionFrame: () -> NSRect? = { nil }

    init(panel: PinnedPanel, state: PanelState) {
        self.panel = panel
        self.state = state
    }

    func start() {
        // Start open if pinned, hidden otherwise.
        place(revealed: state.staysOpen, animated: false)
        panel.orderFrontRegardless()
        sizeObserver = state.$contentSize
            .removeDuplicates()
            .filter { $0.width > 0 && $0.height > 0 }
            // Resize after SwiftUI finishes its layout pass, not inside it; resizing the
            // window mid-pass left the content laid out at a stale offset.
            .receive(on: RunLoop.main)
            .sink { [weak self] size in
                MainActor.assumeIsolated { self?.resize(to: size) }
            }
        editObserver = state.$editing
            .removeDuplicates()
            .sink { [weak self] editing in
                MainActor.assumeIsolated { self?.setKeyboardFocus(editing) }
            }
        // Clicking into another app ends typing, so the panel can hide again.
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel,
                                               queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.state.editing == true { self?.state.editing = false }
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    /// Takes keyboard focus only for typing a new item, and gives it back afterwards.
    private func setKeyboardFocus(_ editing: Bool) {
        if editing {
            panel.allowsKey = true
            panel.makeKey()
        } else {
            panel.allowsKey = false
            if panel.isKeyWindow { panel.resignKey() }
        }
    }

    /// Opens the panel, e.g. when the pet is clicked.
    func open() {
        lastHover = Date()
        guard !state.revealed, !animating else { return }
        place(revealed: true, animated: true)
    }

    /// Re-places the panel after its size or the screen changes.
    func relayout() {
        place(revealed: state.revealed, animated: false)
    }

    /// Keeps the top edge where it is and grows or shrinks downward.
    private func resize(to size: CGSize) {
        let size = CGSize(width: ceil(size.width), height: ceil(size.height))
        guard panel.frame.size != size else { return }
        place(revealed: state.revealed, animated: false, size: size)
    }

    private var screen: NSScreen? { NSScreen.main ?? NSScreen.screens.first }

    private func tick() {
        // AppKit flips the glass's vibrant layer on key changes; pin it back every frame.
        glass.apply(to: panel.contentView)
        guard let screen, !animating else { return }
        let point = NSEvent.mouseLocation
        let now = Date()

        if state.revealed {
            if reveal.isHovering(point, panelFrame: panel.frame,
                                 visibleFrame: screen.visibleFrame, screenFrame: screen.frame)
                || companionFrame()?.insetBy(dx: -8, dy: -8).contains(point) == true {
                lastHover = now
            }
            if reveal.shouldHide(now: now, lastHover: lastHover, pinned: state.staysOpen, editing: state.editing) {
                place(revealed: false, animated: true)
            }
        } else if state.staysOpen || reveal.isInHotZone(point, panelSize: panel.frame.size,
                                                     visibleFrame: screen.visibleFrame,
                                                     screenFrame: screen.frame) {
            lastHover = now
            place(revealed: true, animated: true)
        }
    }

    private func place(revealed: Bool, animated: Bool, size: CGSize? = nil) {
        guard let screen else { return }
        let size = size ?? panel.frame.size
        let origin = revealed
            ? reveal.revealedOrigin(panelSize: size, visibleFrame: screen.visibleFrame)
            : reveal.hiddenOrigin(panelSize: size, visibleFrame: screen.visibleFrame, screenFrame: screen.frame)
        state.setRevealed(revealed)
        let target = NSRect(origin: origin, size: size)
        guard panel.frame != target else { return }
        guard animated else {
            panel.setFrame(target, display: false)
            // Lay the content out at the new size right away; otherwise it keeps the old
            // height for a frame and shows shifted (header or footer cut off).
            if let content = panel.contentView {
                content.frame = NSRect(origin: .zero, size: size)
                content.needsLayout = true
                content.layoutSubtreeIfNeeded()
            }
            panel.display()
            panel.alphaValue = revealed ? 1 : 0
            return
        }
        animating = true
        if revealed {
            // Start slightly in from the edge and fade in, so it glides rather than snaps.
            panel.alphaValue = 0
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.allowsImplicitAnimation = true
            if revealed {
                // Long ease-out: quick start, very gentle landing.
                ctx.duration = 0.42
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1)
            } else {
                ctx.duration = 0.28
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
            }
            panel.animator().setFrame(target, display: true)
            panel.animator().alphaValue = revealed ? 1 : 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated { self?.animating = false }
        })
    }
}
