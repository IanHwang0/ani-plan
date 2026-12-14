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
    /// A few words over the pet's head while it cheers ("2 of 3", "Day 5").
    @Published var bubble: String?
    /// What the pet wears: a holiday hat, or a knit hat for the weather.
    @Published var prop: PetProp?
    /// In the raincoat (rain): frames come from the `-coat` strips.
    @Published var coat = false
}

/// Sprite strips loaded from the app bundle: Resources/<style folder>/<kind>/<action>.png,
/// square frames laid left to right (48px pixel, 144px soft). Missing files fall back to an emoji.
@MainActor
enum SpriteSheets {
    private static var cache: [String: [CGImage]] = [:]

    /// Frames for `action`, or the idle frames while that sprite hasn't been drawn yet.
    static func frames(kind: PetKind, style: PetArtStyle = .pixel, action: PetAction, coat: Bool = false) -> [CGImage] {
        if coat {
            let dressed = load(kind: kind, style: style, action: action, coat: true)
            if !dressed.isEmpty { return dressed }
        }
        let own = load(kind: kind, style: style, action: action)
        if !own.isEmpty { return own }
        if action != .idle {
            let idle = load(kind: kind, style: style, action: .idle)
            if !idle.isEmpty { return idle }
        }
        // A style without this kind falls back to the pixel art.
        return style == .pixel ? [] : frames(kind: kind, style: .pixel, action: action)
    }

    private static var painted: [String: [CGImage]] = [:]

    /// Frames for `action` painted in a photo pet's colours, from the palette-letter copy of
    /// each strip (Sprites/<kind>/<action>.txt). Falls back like `frames`.
    static func frames(look: PhotoPetLook, action: PetAction, coat: Bool = false) -> [CGImage] {
        if coat {
            let dressed = paint(look: look, action: action, coat: true)
            if !dressed.isEmpty { return dressed }
        }
        let own = paint(look: look, action: action)
        return own.isEmpty && action != .idle ? paint(look: look, action: .idle) : own
    }

    private static func paint(look: PhotoPetLook, action: PetAction, coat: Bool = false) -> [CGImage] {
        let key = "\(look.kind.rawValue)/\(action.rawValue)\(coat ? "-coat" : "")"
        let cacheKey = "\(key) \(look.fur) \(look.build)"
        if let hit = painted[cacheKey] { return hit }
        var frames: [CGImage] = []
        if let url = Bundle.main.resourceURL?.appendingPathComponent("Sprites/\(key).txt"),
           let text = try? String(contentsOf: url, encoding: .utf8) {
            for block in text.components(separatedBy: "\n\n") {
                let grid = block.split(separator: "\n").map(Array.init)
                guard let w = grid.first?.count, w > 0 else { continue }
                let shaped = SpriteShaper.reshape(grid, build: look.build)
                let bytes = SpritePainter.paint(shaped, look: look.fur, dog: look.kind == .dog)
                if let image = makeImage(bytes, width: w, height: grid.count) { frames.append(image) }
            }
        }
        if painted.count > 64 { painted.removeAll() }
        painted[cacheKey] = frames
        return frames
    }

    private static func makeImage(_ bytes: [UInt8], width: Int, height: Int) -> CGImage? {
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    private static func load(kind: PetKind, style: PetArtStyle, action: PetAction, coat: Bool = false) -> [CGImage] {
        let key = "\(style.spriteFolder)/\(kind.rawValue)/\(action.rawValue)\(coat ? "-coat" : "")"
        if let hit = cache[key] { return hit }
        var frames: [CGImage] = []
        if let url = Bundle.main.resourceURL?.appendingPathComponent("\(key).png"),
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
    @AppStorage(PetArtStyle.key) private var styleRaw = PetArtStyle.default.rawValue
    var onTap: () -> Void

    private var kind: PetKind { PetKind(rawValue: kindRaw) ?? .cat }
    private var style: PetArtStyle { PetArtStyle(stored: styleRaw) }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            sprite
                .frame(width: PetController.spriteSide, height: PetController.spriteSide)
                .overlay(alignment: .topLeading) {
                    if !PetProps.hiddenIn.contains(state.pose.action) {
                        PropOverlay(prop: state.prop, frame: currentFrame, side: PetController.spriteSide,
                                    ceiling: PetController.windowSize.height - PetController.spriteSide)
                    }
                }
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
            if let bubble = state.bubble {
                Text(bubble)
                    .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Hum.ink)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Hum.card))
                    .overlay(Capsule().strokeBorder(Hum.ink.opacity(0.55), lineWidth: 1))
                    .fixedSize()
                    .frame(width: PetController.windowSize.width)
                    .offset(y: -PetController.spriteSide + 2)
            }
        }
        .frame(width: PetController.windowSize.width, height: PetController.windowSize.height,
               alignment: .bottomLeading)
    }

    /// The frame on screen now, for placing the prop. Nil for a photo pet's single picture.
    private var currentFrame: CGImage? {
        let frames: [CGImage]
        if photoOn, let look = PetPhoto.look(version: photoVersion) {
            frames = SpriteSheets.frames(look: look, action: state.pose.action, coat: state.coat)
        } else if photoOn, PetPhoto.image(version: photoVersion) != nil {
            return nil
        } else {
            frames = SpriteSheets.frames(kind: kind, style: style, action: state.pose.action, coat: state.coat)
        }
        return frames.isEmpty ? nil : frames[state.frame % frames.count]
    }

    @ViewBuilder private var sprite: some View {
        if photoOn, let look = PetPhoto.look(version: photoVersion) {
            spriteFrames(SpriteSheets.frames(look: look, action: state.pose.action, coat: state.coat))
        } else if photoOn, let photo = PetPhoto.image(version: photoVersion) {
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

    private var pixelSprite: some View {
        spriteFrames(SpriteSheets.frames(kind: kind, style: style, action: state.pose.action, coat: state.coat))
    }

    @ViewBuilder private func spriteFrames(_ frames: [CGImage]) -> some View {
        if frames.isEmpty {
            Image(systemName: kind.symbol)
                .font(.system(size: 34))
                .rotationEffect(.degrees(state.pose.action == .sleep ? 90 : 0))
                .offset(y: state.pose.action == .walk && state.frame % 2 == 1 ? -3 : 0)
        } else {
            let frame = frames[state.frame % frames.count]
            // Soft frames are 2x art (144px for 72pt); pixel frames keep hard edges.
            Image(decorative: frame, scale: 1)
                .resizable()
                .interpolation(frame.width > 48 ? .high : .none)
        }
    }

    /// Paw prints (the app's mark) rising above the pet: one for an item, four when the list is done.
    private func hearts(big: Bool) -> some View {
        let t = CGFloat(state.frame % 8)
        let count = big ? 4 : 1
        return ZStack {
            ForEach(0..<count, id: \.self) { i in
                let rise = (t + CGFloat(i * 2)).truncatingRemainder(dividingBy: 8)
                Image(systemName: "pawprint.fill")
                    .font(.system(size: [11, 9, 10, 8][i % 4]))
                    .foregroundStyle(Hum.pear)
                    .shadow(color: Hum.ink.opacity(0.7), radius: 0, x: 0.5, y: 0.8)
                    .rotationEffect(.degrees([-12, 14, -4, 20][i % 4]))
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
            Text("z").font(.system(size: 9, weight: .semibold, design: .rounded))
            Text("Z").font(.system(size: 12, weight: .semibold, design: .rounded)).opacity(phase >= 2 ? 1 : 0)
            Text("Z").font(.system(size: 15, weight: .semibold, design: .rounded)).opacity(phase >= 4 ? 1 : 0)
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
    /// 48px pixel art at 1.5pt per pixel (3 device pixels per art pixel on retina);
    /// 144px soft art at 2 device pixels per art pixel.
    static let spriteSide: CGFloat = 72
    static let windowSize = CGSize(width: 84, height: 96)
    /// How much of the pet shows past the right edge while the planner is hidden.
    static let peekWidth: CGFloat = 40
    /// How far the paws reach above the planner's top edge while hanging.
    static let hangOverlap: CGFloat = 10
    /// Gap between the sprite's feet and the planner's bottom edge.
    static let floorInset: CGFloat = 0
    /// Height of the strip under the planner's footer that the pet walks on (see WidgetView.sill).
    static let sillHeight: CGFloat = 54

    private let window: PinnedPanel
    private let planner: NSWindow
    private let panelState: PanelState
    private let store: WidgetStore
    private let edge: EdgePanelController
    private let forcedMood: PetMood?
    private let forcedAction: PetAction?
    let state = PetState()
    private var brain = PetBrain()
    private var target: Double?
    private var behaviorUntil = Date.distantPast
    private var timer: Timer?
    private var clock = FrameClock()
    private var lastTick: Date?
    private var cheerUntil = Date.distantPast
    /// When the current cheer began and where the pet stood, for the zoomies.
    private var cheerStart = (time: Date.distantPast, position: 0.5)
    /// No pouncing at the pointer again before this time.
    private var pointerCooldown = Date.distantPast
    /// A short in-between animation (turning around, jumping up) and what follows it.
    private var transition: (pose: PetPose, start: Date, end: Date, next: PetPose, target: Double?)?
    /// A jump up to the top edge or a drop down from it, at a spot along the planner.
    /// The ends are worked out every update, since the planner can change height mid-air.
    private var leap: (up: Bool, position: Double)?
    /// Walking speed along the planner's bottom edge, in points per second.
    static let walkPointsPerSecond = 26.0
    /// Seconds per frame of the in-between animations.
    static let transitionFrame = 1.0 / FrameClock.fps
    /// Set ANIPLAN_TRACE=1 to print the pet's position every update (for checking smoothness).
    static let trace = ProcessInfo.processInfo.environment["ANIPLAN_TRACE"] != nil
    /// Done and total counts at the last tick, daily and weekly; nil before the first load.
    private var lastDaily: (done: Int, total: Int)?
    private var lastWeekly: (done: Int, total: Int)?

    init(planner: NSWindow, panelState: PanelState, store: WidgetStore, edge: EdgePanelController,
         forcedMood: PetMood?, forcedAction: PetAction? = nil) {
        self.planner = planner
        self.panelState = panelState
        self.store = store
        self.edge = edge
        self.forcedMood = forcedMood
        self.forcedAction = forcedAction
        window = PinnedPanel(contentRect: NSRect(origin: .zero, size: Self.windowSize),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // One step above the planner, so the pet is drawn over it while inside it.
        window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isMovable = false
        window.keepsOnScreen = false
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
        // 60 updates a second so movement is smooth. Common modes keep it running while a
        // menu is open or something is being scrolled.
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.002
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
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
            state.bubble = Cheer.bubble(cheer, done: daily.done, total: daily.total, streak: store.current)
            cheerUntil = now.addingTimeInterval(cheer.duration)
            cheerStart = (now, state.pose.position)
            transition = nil
            leap = nil
            clock.reset()
            state.frame = 0
        }
    }

    private func tick() {
        let now = Date()
        let dt = min(0.1, lastTick.map { now.timeIntervalSince($0) } ?? 1.0 / 60.0)
        lastTick = now
        watchChecklist(now: now)
        let mood = self.mood
        if state.mood != mood { state.mood = mood }
        let span = max(1, planner.frame.width - Self.spriteSide)
        brain.walkSpeed = Self.walkPointsPerSecond / span
        let old = state.pose
        var pose = old
        if now < cheerUntil {
            target = nil
            transition = nil
            let elapsed = now.timeIntervalSince(cheerStart.time)
            if state.cheer == .all, panelState.revealed, elapsed < Cheer.zoomies {
                // The zoomies: dash back and forth along the bottom edge first.
                pose = brain.zoomies(from: cheerStart.position, t: elapsed)
            } else {
                pose = PetPose(action: .cheer, position: panelState.revealed ? pose.position : 1,
                               facingRight: panelState.revealed && pose.facingRight)
            }
        } else if panelState.revealed {
            if let t = transition {
                if now < t.end {
                    pose = t.pose
                } else {
                    pose = t.next
                    target = t.target
                    transition = nil
                    leap = nil
                }
            } else {
                let ended = now >= behaviorUntil
                let wasWalking = pose.action == .walk
                var next: PetPose
                (next, target) = brain.step(pose: pose, target: target, mood: mood, dt: dt,
                                            roll: Double.random(in: 0..<1), behaviorEnded: ended)
                if let forced = forcedAction, ended || pose.action == .peek {
                    next = PetPose(action: forced, position: pose.position, facingRight: pose.facingRight)
                    target = nil
                }
                if now >= pointerCooldown,
                   let pounce = brain.reactToPointer(pose: next, offset: pointerOffset(), mood: mood) {
                    next = pounce
                    behaviorUntil = .distantPast
                    pointerCooldown = now.addingTimeInterval(8)
                }
                if next.action.isStill, wasWalking || ended || next.action != pose.action {
                    behaviorUntil = now.addingTimeInterval(Double.random(in: next.action.holdRange))
                }
                next = beginTransition(from: pose, to: next, now: now)
                pose = next
            }
        } else {
            target = nil
            transition = nil
            leap = nil
            pose = brain.edgePose(mood: mood)
            pose.facingRight = false
        }
        if now >= cheerUntil, state.cheer != nil || state.bubble != nil {
            state.cheer = nil
            state.bubble = nil
        }
        if pose.action != old.action { clock.reset(); state.frame = 0 }
        let moved = (pose.position - old.position) * span
        if pose != state.pose { state.pose = pose }
        if let leap, !leap.up, let t = transition {
            // Dropping: the airborne frame, then the crouch from the start of the jump.
            let landing = now.timeIntervalSince(t.start) > t.end.timeIntervalSince(t.start) * 0.67
            let frame = landing ? 0 : 2
            if state.frame != frame { state.frame = frame }
        } else if clock.advance(action: pose.action, dt: dt, moved: moved) {
            state.frame = clock.frame
        }
        place(animated: true, dt: dt, now: now)
    }

    /// How far right (positive) or left of the pet's middle the pointer is, when it rests
    /// close to the pet; nil when it is farther away.
    private func pointerOffset() -> Double? {
        let mouse = NSEvent.mouseLocation
        let f = window.frame
        let mid = f.minX + Self.spriteSide / 2
        let dx = mouse.x - mid
        guard abs(dx) < 70, abs(dx) > 8, mouse.y > f.minY - 20, mouse.y < f.minY + Self.spriteSide + 20 else {
            return nil
        }
        return Double(dx)
    }

    /// Puts a turn before a walk the other way, and a jump before hanging from the top edge.
    /// Returns the pose to show now.
    private func beginTransition(from old: PetPose, to next: PetPose, now: Date) -> PetPose {
        if next.action == .walk, old.action != .walk, next.facingRight != old.facingRight,
           !old.action.onTopEdge {
            let pose = PetPose(action: .turn, position: old.position, facingRight: old.facingRight)
            let end = now.addingTimeInterval(3 * Self.transitionFrame)
            transition = (pose, now, end, next, target)
            target = nil
            return pose
        }
        if next.action == .hang, !old.action.onTopEdge {
            // Straight up from where it stands.
            var hang = next
            hang.position = old.position
            let pose = PetPose(action: .jump, position: old.position, facingRight: old.facingRight)
            let end = now.addingTimeInterval(4 * Self.transitionFrame)
            transition = (pose, now, end, hang, nil)
            leap = (true, old.position)
            return pose
        }
        if old.action.onTopEdge, !next.action.onTopEdge {
            // Let go of the ledge and drop to the floor below, then carry on.
            let pose = PetPose(action: .jump, position: old.position, facingRight: old.facingRight)
            let end = now.addingTimeInterval(3 * Self.transitionFrame)
            var landed = next
            landed.position = old.position
            transition = (pose, now, end, landed, target)
            target = nil
            leap = (false, old.position)
            return pose
        }
        return next
    }

    /// Window origin for standing on the planner's bottom edge at `position`.
    private func floorOrigin(position: Double) -> CGPoint {
        let p = planner.frame
        let x = p.minX + max(0, p.width - Self.spriteSide) * position
        return CGPoint(x: x, y: p.minY + Self.floorInset)
    }

    /// Window origin for hanging from the planner's top edge at `position`.
    private func topOrigin(position: Double) -> CGPoint {
        let p = planner.frame
        let x = p.minX + max(0, p.width - Self.spriteSide) * position
        return CGPoint(x: x, y: p.maxY + Self.hangOverlap - Self.spriteSide)
    }

    private func place(animated: Bool, dt: Double = 1.0 / 60.0, now: Date = Date()) {
        guard let screen = planner.screen ?? NSScreen.main else { return }
        let p = planner.frame
        let size = Self.windowSize
        var origin: CGPoint
        // Inside the open planner the pet is scenery: clicks go to the planner under it.
        if window.ignoresMouseEvents != panelState.revealed { window.ignoresMouseEvents = panelState.revealed }
        if panelState.revealed {
            // Inside the planner, from its left edge to its right edge. The sprite sits at the
            // bottom-left of the window, so the window's bottom is the sprite's bottom.
            if let leap, let t = transition {
                let floor = floorOrigin(position: leap.position)
                let top = topOrigin(position: leap.position)
                let progress = min(1, max(0, now.timeIntervalSince(t.start) / t.end.timeIntervalSince(t.start)))
                let k: Double
                if leap.up {
                    // Crouch on the floor, fly up over the middle two frames, grab the ledge.
                    let raw = min(1, max(0, (progress - 0.25) / 0.5))
                    k = 1 - (1 - raw) * (1 - raw)
                } else {
                    // Fall, speeding up, and land on the last frame.
                    let raw = min(1, progress / 0.67)
                    k = 1 - raw * raw
                }
                origin = CGPoint(x: floor.x, y: floor.y + (top.y - floor.y) * k)
            } else if state.pose.action.onTopEdge {
                origin = topOrigin(position: state.pose.position)
            } else {
                origin = floorOrigin(position: state.pose.position)
            }
        } else {
            // Peeking from the right edge, level with the middle of the planner. A cheer
            // pops the whole pet out so the jump is visible.
            let shown = state.pose.action == .cheer ? Self.spriteSide + 8 : Self.peekWidth
            origin = CGPoint(x: screen.frame.maxX - shown, y: p.midY - 36)
        }
        let scale = screen.backingScaleFactor
        var target = NSRect(origin: origin, size: size)
        let f = window.frame
        // Walking and jumping are placed exactly; bigger moves (sliding in and out with the
        // planner, dropping from the ledge) ease toward the target.
        let far = abs(f.minX - origin.x) > 12 || abs(f.minY - origin.y) > 12
        if animated, far, leap == nil {
            let k = CGFloat(1 - pow(0.55, dt * 8))
            target.origin.x = f.minX + (origin.x - f.minX) * k
            target.origin.y = f.minY + (origin.y - f.minY) * k
        }
        // Whole device pixels, so the pixel art doesn't shimmer.
        target.origin.x = (target.origin.x * scale).rounded() / scale
        target.origin.y = (target.origin.y * scale).rounded() / scale
        if window.frame != target { window.setFrame(target, display: false) }
        if Self.trace {
            let line = String(format: "trace %.4f %@ %d %.2f %.2f %.1f %.1f\n", now.timeIntervalSinceReferenceDate,
                              state.pose.action.rawValue, state.frame, target.minX, target.minY, origin.y, f.minY)
            FileHandle.standardError.write(Data(line.utf8))
        }
    }
}
