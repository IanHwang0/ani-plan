import AppKit
import Combine
import StreakCore
import SwiftUI

/// What the pet view draws. Updated by `PetController` on every tick.
@MainActor
final class PetState: ObservableObject {
    @Published var pose = PetPose(action: .peek, position: 1)
    @Published var frame = 0
    @Published var mood: PetMood = .awake
    /// The reaction playing right now, if any.
    @Published var cheer: Cheer?
}

/// Sprite strips loaded from the app bundle: Resources/Sprites/<kind>/<action>.png,
/// 32x32 frames laid left to right. Missing files fall back to an emoji.
@MainActor
enum SpriteSheets {
    private static var cache: [String: [CGImage]] = [:]

    /// Frames for `action`, or the idle frames while that sprite hasn't been drawn yet.
    static func frames(kind: PetKind, action: PetAction) -> [CGImage] {
        let own = load(kind: kind, action: action)
        return own.isEmpty && action != .idle ? load(kind: kind, action: .idle) : own
    }

    private static func load(kind: PetKind, action: PetAction) -> [CGImage] {
        let key = "\(kind.rawValue)/\(action.rawValue)"
        if let hit = cache[key] { return hit }
        var frames: [CGImage] = []
        if let url = Bundle.main.resourceURL?.appendingPathComponent("Sprites/\(key).png"),
           let image = NSImage(contentsOf: url),
           let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let side = cg.height
            let count = max(1, cg.width / max(1, side))
            for i in 0..<count {
                if let frame = cg.cropping(to: CGRect(x: i * side, y: 0, width: side, height: side)) {
                    frames.append(frame)
                }
            }
        }
        cache[key] = frames
        return frames
    }
}

struct PetView: View {
    @ObservedObject var state: PetState
    @AppStorage(PetController.kindKey) private var kindRaw = PetKind.cat.rawValue
    @AppStorage(PetPhoto.enabledKey) private var photoOn = false
    @AppStorage(PetPhoto.versionKey) private var photoVersion = 0
    var onTap: () -> Void

    private var kind: PetKind { PetKind(rawValue: kindRaw) ?? .cat }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            sprite
                .frame(width: PetController.spriteSide, height: PetController.spriteSide)
                .scaleEffect(x: state.pose.facingRight ? -1 : 1, y: 1)
                // macOS lets clicks fall through fully transparent pixels, so give the
                // whole sprite square a barely-there fill to keep it clickable.
                .background(Color.black.opacity(0.01))
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)
                .contextMenu { PetMenuItems() }
            if state.pose.action == .drowsy || state.pose.action == .sleep {
                zzz.offset(x: PetController.spriteSide - 16, y: -PetController.spriteSide + 14)
            }
            if state.pose.action == .cheer, let cheer = state.cheer {
                hearts(big: cheer == .all)
            }
        }
        .frame(width: PetController.windowSize.width, height: PetController.windowSize.height,
               alignment: .bottomLeading)
    }

    @ViewBuilder private var sprite: some View {
        if photoOn, let photo = PetPhoto.image(version: photoVersion) {
            photoSprite(photo)
        } else {
            pixelSprite
        }
    }

    /// The user's own pet: one cut-out picture, squashed, bobbed and tilted per action.
    private func photoSprite(_ photo: CGImage) -> some View {
        let side = PetController.spriteSide
        let m = PhotoMotion.of(state.pose.action, frame: state.frame)
        let anchor: UnitPoint = m.anchorTop ? .top : .bottom
        // Height the picture takes up once fitted into the square.
        let shownHeight = side * min(1, CGFloat(photo.height) / CGFloat(max(1, photo.width)))
        return Image(decorative: photo, scale: 1)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: side, height: side, alignment: m.anchorTop ? .top : .bottom)
            // Only the top part shows, pushed down so it rests on the bottom edge.
            .offset(y: shownHeight * (1 - m.visibleTop))
            .frame(width: side, height: side)
            .clipped()
            .scaleEffect(x: m.scaleX, y: m.scaleY, anchor: anchor)
            .rotationEffect(.degrees(m.rotation), anchor: anchor)
            .offset(y: m.offsetY)
            .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
    }

    @ViewBuilder private var pixelSprite: some View {
        let frames = SpriteSheets.frames(kind: kind, action: state.pose.action)
        if frames.isEmpty {
            Text(kind.emoji)
                .font(.system(size: 40))
                .rotationEffect(.degrees(state.pose.action == .sleep ? 90 : 0))
                .offset(y: state.pose.action == .walk && state.frame % 2 == 1 ? -3 : 0)
        } else {
            Image(decorative: frames[state.frame % frames.count], scale: 1)
                .resizable()
                .interpolation(.none)
        }
    }

    /// Hearts (and sparkles when everything is done) rising above the pet.
    private func hearts(big: Bool) -> some View {
        let t = CGFloat(state.frame % 8)
        let symbols = big ? ["❤️", "✨", "💖", "✨"] : ["❤️"]
        return ZStack {
            ForEach(symbols.indices, id: \.self) { i in
                let rise = (t + CGFloat(i * 2)).truncatingRemainder(dividingBy: 8)
                Text(symbols[i])
                    .font(.system(size: big ? 13 : 12))
                    .offset(x: CGFloat([0, -16, 14, -4][i % 4]), y: -rise * 2.5)
                    .opacity(1 - Double(rise) / 9)
            }
        }
        .offset(x: PetController.spriteSide / 2 - 8, y: -PetController.spriteSide - 4)
    }

    /// "z Z Z" floating up; it never settles while the pet is drowsy.
    private var zzz: some View {
        let phase = state.frame % 8
        let sleeping = state.pose.action == .sleep
        return HStack(alignment: .bottom, spacing: 1) {
            Text("z").font(.system(size: 9, weight: .bold, design: .rounded))
            Text("Z").font(.system(size: 12, weight: .bold, design: .rounded)).opacity(phase >= 2 ? 1 : 0)
            Text("Z").font(.system(size: 15, weight: .bold, design: .rounded)).opacity(phase >= 4 ? 1 : 0)
        }
        .foregroundStyle(sleeping ? Color.indigo.opacity(0.8) : Color.white)
        .shadow(color: .black.opacity(0.6), radius: 1)
        .offset(y: -CGFloat(phase))
    }
}

/// A small window that holds the pet. While the planner is hidden it peeks from the right
/// screen edge, and clicking it opens the planner. While the planner is open it lives inside
/// it: walking along the bottom edge, hanging from the top edge, grooming or stretching.
/// Clicks then pass through it to the planner.
@MainActor
final class PetController {
    static let kindKey = "petKind"
    static let spriteSide: CGFloat = 64
    static let windowSize = CGSize(width: 84, height: 96)
    /// How much of the pet shows past the right edge while the planner is hidden.
    static let peekWidth: CGFloat = 40
    /// How far the paws reach above the planner's top edge while hanging.
    static let hangOverlap: CGFloat = 6
    /// Gap between the sprite's feet and the planner's bottom edge.
    static let floorInset: CGFloat = 4

    private let window: PinnedPanel
    private let planner: NSWindow
    private let panelState: PanelState
    private let store: WidgetStore
    private let edge: EdgePanelController
    private let forcedMood: PetMood?
    let state = PetState()
    private let brain = PetBrain()
    private var target: Double?
    private var behaviorUntil = Date.distantPast
    private var timer: Timer?
    private var tickCount = 0
    private var cheerUntil = Date.distantPast
    /// Done and total counts at the last tick, daily and weekly; nil before the first load.
    private var lastDaily: (done: Int, total: Int)?
    private var lastWeekly: (done: Int, total: Int)?

    init(planner: NSWindow, panelState: PanelState, store: WidgetStore, edge: EdgePanelController,
         forcedMood: PetMood?) {
        self.planner = planner
        self.panelState = panelState
        self.store = store
        self.edge = edge
        self.forcedMood = forcedMood
        window = PinnedPanel(contentRect: NSRect(origin: .zero, size: Self.windowSize),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // One step above the planner, so the pet is drawn over it while inside it.
        window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isMovable = false
        window.hidesOnDeactivate = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.title = "AniPlan Pet"
        let hosting = FirstClickHostingView(rootView: PetView(state: state) { [weak edge] in edge?.open() })
        hosting.sizingOptions = []
        window.contentView = hosting
    }

    /// The pet's window frame, so hovering the pet keeps the planner open.
    var frame: NSRect { window.frame }

    func start() {
        place(animated: false)
        window.orderFrontRegardless()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 8.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private var mood: PetMood {
        forcedMood ?? PetMood.from(risk: store.risk, itemCount: store.items.count)
    }

    /// Starts a cheer when items were just checked off, in the widget or in GOALS.md.
    private func watchChecklist(now: Date) {
        let daily = (done: store.items.filter(\.done).count, total: store.items.count)
        let weekly = (done: store.weekly.filter(\.done).count, total: store.weekly.count)
        // Before the first load there is nothing to compare against.
        let loaded = store.day != nil
        let cheer = loaded ? (Cheer.between(before: lastDaily, after: daily)
            ?? Cheer.between(before: lastWeekly, after: weekly).map { _ in Cheer.item }) : nil
        if loaded { lastDaily = daily; lastWeekly = weekly }
        if let cheer, forcedMood == nil {
            state.cheer = cheer
            cheerUntil = now.addingTimeInterval(cheer.duration)
            state.frame = 0
        }
    }

    private func tick() {
        tickCount += 1
        let now = Date()
        watchChecklist(now: now)
        let mood = self.mood
        if state.mood != mood { state.mood = mood }
        var pose = state.pose
        if now < cheerUntil {
            target = nil
            pose = PetPose(action: .cheer, position: panelState.revealed ? pose.position : 1,
                           facingRight: panelState.revealed && pose.facingRight)
        } else if panelState.revealed {
            let ended = now >= behaviorUntil
            let wasWalking = pose.action == .walk
            (pose, target) = brain.step(pose: pose, target: target, mood: mood, dt: 1.0 / 8.0,
                                        roll: Double.random(in: 0..<1), behaviorEnded: ended)
            if pose.action.isStill, wasWalking || ended {
                let hold: ClosedRange<Double> = pose.action == .hang ? 3...6 : 2...5
                behaviorUntil = now.addingTimeInterval(Double.random(in: hold))
            }
        } else {
            target = nil
            pose = brain.edgePose(mood: mood)
            pose.facingRight = false
        }
        if pose.action != .cheer, state.cheer != nil { state.cheer = nil }
        if pose != state.pose { state.pose = pose }
        // Sleeping animates slowly; everything else at 8 fps.
        let slow = pose.action == .sleep || pose.action == .drowsy || pose.action == .done
        if !slow || tickCount % 4 == 0 { state.frame &+= 1 }
        place(animated: true)
    }

    private func place(animated: Bool) {
        guard let screen = planner.screen ?? NSScreen.main else { return }
        let p = planner.frame
        let size = Self.windowSize
        let origin: CGPoint
        // Inside the open planner the pet is scenery: clicks go to the planner under it.
        if window.ignoresMouseEvents != panelState.revealed { window.ignoresMouseEvents = panelState.revealed }
        if panelState.revealed {
            // Inside the planner, from its left edge to its right edge. The sprite sits at the
            // bottom-left of the window, so the window's bottom is the sprite's bottom.
            let span = max(0, p.width - Self.spriteSide)
            let x = p.minX + span * state.pose.position
            if state.pose.action.onTopEdge {
                origin = CGPoint(x: x, y: p.maxY + Self.hangOverlap - Self.spriteSide)
            } else {
                origin = CGPoint(x: x, y: p.minY + Self.floorInset)
            }
        } else {
            // Peeking from the right edge, level with the middle of the planner. A cheer
            // pops the whole pet out so the jump is visible.
            let shown = state.pose.action == .cheer ? Self.spriteSide + 8 : Self.peekWidth
            origin = CGPoint(x: screen.frame.maxX - shown, y: p.midY - 36)
        }
        var target = NSRect(origin: origin, size: size)
        if animated {
            // Ease toward the target so slides in and out look smooth.
            let f = window.frame
            let k: CGFloat = 0.45
            target.origin.x = f.minX + (target.minX - f.minX) * k
            target.origin.y = f.minY + (target.minY - f.minY) * k
            if abs(target.minX - origin.x) < 0.5 { target.origin.x = origin.x }
            if abs(target.minY - origin.y) < 0.5 { target.origin.y = origin.y }
        }
        if window.frame != target { window.setFrame(target, display: false) }
    }
}
