import Foundation

/// Which animal lives on the edge of the screen.
public enum PetKind: String, CaseIterable, Codable, Sendable {
    case cat, dog
    case redPanda = "redpanda"
    case rabbit

    /// SF Symbol for menus and cards (line icons, not emoji). No red panda symbol exists.
    public var symbol: String {
        switch self {
        case .cat: "cat"
        case .dog: "dog"
        case .redPanda: "pawprint"
        case .rabbit: "hare"
        }
    }
    public var label: String {
        switch self {
        case .cat: "Cat"
        case .dog: "Dog"
        case .redPanda: "Red panda"
        case .rabbit: "Rabbit"
        }
    }
    /// Kinds whose sprites a photo pet can be painted onto. Photos are read as a cat or a
    /// dog; the red panda's dark legs and mask and the rabbit's ears are their own.
    public var takesPhotoFur: Bool { self == .cat || self == .dog }
}

/// How the pet feels, from the state of today's checklist.
public enum PetMood: Equatable, Sendable {
    /// Items are open and the reset is far away: it wanders around.
    case awake
    /// Items are open and the reset is within the last hour: it nods off but can't sleep.
    case drowsy
    /// Every item is done: it curls up and sleeps until the next reset.
    case asleep

    public static func from(risk: DeadlineRisk, itemCount: Int) -> PetMood {
        switch risk {
        case .safe: itemCount > 0 ? .asleep : .awake
        case .urgent: .drowsy
        case .open, .warning: .awake
        }
    }
}

/// One animation the pet can play. Raw values are the sprite file names.
public enum PetAction: String, CaseIterable, Sendable {
    case peek, walk, idle, drowsy, sleep
    /// Hanging from the planner's top edge by its front paws.
    case hang
    /// Sitting and licking a paw.
    case groom
    /// A long front stretch.
    case stretch
    /// Everything is done: only its head and paws show over the planner's bottom edge.
    case done
    /// A short happy jump right after an item is checked off.
    case cheer
    /// Turning around before walking the other way.
    case turn
    /// Leaping up to hang from the planner's top edge.
    case jump
    /// A fast gallop: the zoomies after everything is done.
    case run
    /// Crouch, wiggle and spring forward at something (the pointer, or nothing at all).
    case pounce
    /// Flopping over onto its back and rolling.
    case roll

    /// Hanging happens on the planner's top edge; everything else on its bottom edge.
    public var onTopEdge: Bool { self == .hang }

    /// Actions that hold still for a while before the next one is chosen.
    public var isStill: Bool {
        self == .idle || self == .groom || self == .stretch || self == .hang || self == .pounce || self == .roll
    }

    /// Seconds a still action holds before the next one is chosen.
    public var holdRange: ClosedRange<Double> {
        switch self {
        case .hang: 3...6
        case .pounce: 0.75...0.75
        case .roll: 1.5...1.5
        default: 2...5
        }
    }

    /// Slow, sleepy animations play at a quarter of the normal frame rate.
    public var isSlow: Bool { self == .sleep || self == .drowsy || self == .done }
}

/// How big a reaction a change in the checklist deserves.
public enum Cheer: Equatable, Sendable {
    /// One or more items were checked off.
    case item
    /// The last open item was checked off: everything is done.
    case all

    /// Seconds the cheer plays.
    public var duration: Double { self == .all ? Self.zoomies + 1.6 : 1.0 }
    /// Seconds of running back and forth before the big jump, when everything is done.
    public static let zoomies = 2.4

    /// The words in the little bubble over the pet.
    public static func bubble(_ cheer: Cheer, done: Int, total: Int, streak: Int) -> String {
        switch cheer {
        case .item: return "\(done) of \(total)"
        case .all: return streak > 1 ? "Day \(streak)" : "All done"
        }
    }

    /// Compares two checklist snapshots (done count, total). Unchecking, adding or
    /// removing items, the first load and the daily reset never cheer.
    public static func between(before: (done: Int, total: Int)?, after: (done: Int, total: Int)) -> Cheer? {
        guard let before, after.total == before.total, after.done > before.done else { return nil }
        return after.done == after.total ? .all : .item
    }
}

/// What the pet is doing right now and where, along the planner's bottom edge (or top edge while hanging).
public struct PetPose: Equatable, Sendable {
    public var action: PetAction
    /// 0 = left end of the line, 1 = right end.
    public var position: Double
    /// True when facing right (sprites face left by default).
    public var facingRight: Bool

    public init(action: PetAction, position: Double, facingRight: Bool = false) {
        self.action = action
        self.position = position
        self.facingRight = facingRight
    }
}

/// Decides the pet's next move. Pure and deterministic given its random numbers,
/// so it can be tested.
public struct PetBrain: Sendable {
    /// Fraction of the line covered per second of walking. The app sets it from the
    /// line's length so the pet walks at the same speed in points on any planner size.
    public var walkSpeed: Double = 0.12

    public init() {}

    /// The pose while the planner is hidden: only its face (or its curled back) at the edge.
    public func edgePose(mood: PetMood) -> PetPose {
        PetPose(action: mood == .asleep ? .sleep : (mood == .drowsy ? .drowsy : .peek), position: 1)
    }

    /// Advances the pose by `dt` seconds while the planner is open.
    /// - Parameters:
    ///   - target: where the current walk is heading, if walking.
    ///   - roll: a random number in 0..<1, used when a new behavior is chosen.
    ///   - behaviorEnded: true when the current idle behavior has run its time.
    /// - Returns: the new pose and the new walk target (nil when not walking).
    /// Where along the top edge the pet may hang: the empty middle of the planner's header.
    public static let hangSpots: ClosedRange<Double> = 0.4...0.6

    public func step(pose: PetPose, target: Double?, mood: PetMood, dt: Double,
                     roll: Double, behaviorEnded: Bool) -> (PetPose, Double?) {
        switch mood {
        case .drowsy:
            return (PetPose(action: .drowsy, position: pose.position, facingRight: pose.facingRight), nil)
        case .asleep:
            // Walk to the middle of the bottom edge, then rest its head over it.
            if pose.action == .done { return (pose, nil) }
            return walk(pose: pose, to: 0.5, dt: dt, arrived: .done)
        case .awake:
            if pose.action == .walk, let target {
                return walk(pose: pose, to: target, dt: dt, arrived: .idle)
            }
            guard behaviorEnded || !pose.action.isStill else {
                return (pose, nil)
            }
            if roll < 0.40 {
                // Pick a spot far enough away that the walk is visible.
                var next = roll / 0.40
                if abs(next - pose.position) < 0.25 { next = pose.position > 0.5 ? next * 0.4 : 0.6 + next * 0.4 }
                return (PetPose(action: .walk, position: pose.position, facingRight: next > pose.position), next)
            }
            if roll >= 0.84 {
                // Climb straight up and hang from the top edge, but only from the middle,
                // where the header has no text; from elsewhere, walk there first.
                if Self.hangSpots.contains(pose.position) {
                    return (PetPose(action: .hang, position: pose.position, facingRight: pose.facingRight), nil)
                }
                let spot = Self.hangSpots.lowerBound
                    + (Self.hangSpots.upperBound - Self.hangSpots.lowerBound) * min(1, (roll - 0.84) / 0.16)
                return (PetPose(action: .walk, position: pose.position, facingRight: spot > pose.position), spot)
            }
            let action: PetAction
            switch roll {
            case ..<0.52: action = .idle
            case ..<0.62: action = .groom
            case ..<0.70: action = .stretch
            case ..<0.77: action = .pounce
            default: action = .roll
            }
            return (PetPose(action: action, position: pose.position, facingRight: pose.facingRight), nil)
        }
    }

    /// Where the pet is while doing the zoomies `t` seconds in: back and forth across the
    /// line, three times as fast as walking.
    public func zoomies(from start: Double, t: Double) -> PetPose {
        let speed = walkSpeed * 3
        // Bounce between 0.05 and 0.95: a triangle wave over the run distance.
        let lo = 0.05, hi = 0.95, span = hi - lo
        let travelled = (min(max(start, lo), hi) - lo) + speed * max(0, t)
        let phase = travelled.truncatingRemainder(dividingBy: 2 * span)
        let goingRight = phase < span
        let position = lo + (goingRight ? phase : 2 * span - phase)
        return PetPose(action: .run, position: position, facingRight: goingRight)
    }

    /// Reacts to the pointer resting near the pet: it turns toward it and pounces.
    /// - Parameter offset: the pointer's horizontal distance from the pet's middle, in
    ///   points (positive is to the right), or nil when the pointer isn't close.
    public func reactToPointer(pose: PetPose, offset: Double?, mood: PetMood) -> PetPose? {
        guard mood == .awake, let offset, !pose.action.onTopEdge,
              pose.action == .idle || pose.action == .groom || pose.action == .stretch else { return nil }
        return PetPose(action: .pounce, position: pose.position, facingRight: offset > 0)
    }

    private func walk(pose: PetPose, to target: Double, dt: Double, arrived: PetAction) -> (PetPose, Double?) {
        let distance = target - pose.position
        let stepSize = walkSpeed * dt
        if abs(distance) <= stepSize {
            return (PetPose(action: arrived, position: target, facingRight: pose.facingRight), nil)
        }
        let position = pose.position + (distance > 0 ? stepSize : -stepSize)
        return (PetPose(action: .walk, position: position, facingRight: distance > 0), target)
    }
}

/// How a cut-out photo of the user's own pet is moved for each action. A photo has no
/// frames of its own, so every action is a small squash, bob or tilt of the same picture.
public struct PhotoMotion: Equatable, Sendable {
    /// Points to move up (negative) or down.
    public var offsetY: Double = 0
    /// Degrees, clockwise.
    public var rotation: Double = 0
    public var scaleX: Double = 1
    public var scaleY: Double = 1
    /// Rotate and scale around the top edge (hanging) instead of the feet.
    public var anchorTop = false
    /// How much of the photo shows, from the top: 1 is all of it.
    public var visibleTop: Double = 1

    public init() {}

    public static func of(_ action: PetAction, frame: Int) -> PhotoMotion {
        var m = PhotoMotion()
        let odd = frame % 2 == 1
        switch action {
        case .peek:
            m.offsetY = odd ? -1 : 0
        case .walk:
            m.offsetY = odd ? -3 : 0
            m.rotation = odd ? 4 : -4
        case .idle:
            m.scaleY = odd ? 1.03 : 1
        case .groom:
            m.rotation = odd ? -8 : 0
            m.scaleY = odd ? 0.97 : 1
        case .stretch:
            let x = [1.0, 1.12, 1.16, 1.06][frame % 4]
            m.scaleX = x
            m.scaleY = 2 - x
        case .hang:
            m.anchorTop = true
            m.rotation = odd ? 5 : -5
        case .done:
            m.visibleTop = 0.55
            m.scaleY = odd ? 1.02 : 1
        case .drowsy:
            m.rotation = odd ? 6 : 0
        case .sleep:
            m.scaleY = odd ? 0.95 : 0.92
        case .turn:
            m.scaleX = [1, 0.92, 0.85][frame % 3]
        case .jump:
            let f = frame % 4
            m.anchorTop = f == 3
            m.offsetY = [0, -2, -4, 0][f]
            m.scaleY = [0.9, 1.08, 1.1, 1][f]
        case .run:
            m.offsetY = [0, -3, -4, -2][frame % 4]
            m.rotation = [6, 0, -6, 0][frame % 4]
        case .pounce:
            let f = min(frame, 5)
            m.scaleY = [0.9, 0.86, 0.9, 1.08, 1.02, 1][f]
            m.scaleX = 2 - m.scaleY
            m.offsetY = [0, 0, 0, -4, -2, 0][f]
        case .roll:
            // A photo can't show its back, so it rocks and squashes as if wriggling on it.
            m.rotation = [0, -10, -6, 6, 10, 0][frame % 6]
            m.scaleY = [1, 0.9, 0.86, 0.86, 0.9, 1][frame % 6]
            m.scaleX = 2 - m.scaleY
        case .cheer:
            let f = frame % 4
            m.offsetY = [0, -8, -12, -3][f]
            m.scaleY = [0.9, 1.06, 1.04, 0.94][f]
            m.scaleX = 2 - m.scaleY
        }
        return m
    }
}

/// Turns elapsed time and distance walked into sprite frame numbers. Walking frames
/// follow the distance covered, so planted feet stay put on the ground instead of
/// sliding; every other animation follows the clock.
public struct FrameClock: Sendable {
    /// Frames per second for animations that aren't walking.
    public static let fps = 8.0
    /// Points walked per walk frame: the 48px walk cycle moves its feet 15 art pixels
    /// over 8 frames, shown at 1.5pt per pixel.
    public static let walkStride = 2.8125
    /// Points per running frame: a gallop covers more ground per stride.
    public static let runStride = 6.0

    public private(set) var frame = 0
    private var time = 0.0
    private var distance = 0.0

    public init() {}

    /// Starts an animation from its first frame.
    public mutating func reset() {
        frame = 0
        time = 0
        distance = 0
    }

    /// Advances by `dt` seconds, during which the pet moved `moved` points.
    /// - Returns: true when the frame number changed.
    @discardableResult
    public mutating func advance(action: PetAction, dt: Double, moved: Double) -> Bool {
        let before = frame
        if action == .walk || action == .run {
            let stride = action == .run ? Self.runStride : Self.walkStride
            distance += abs(moved)
            let steps = Int(distance / stride)
            distance -= Double(steps) * stride
            frame &+= steps
        } else {
            let period = 1 / (action.isSlow ? Self.fps / 4 : Self.fps)
            time += max(0, dt)
            while time >= period {
                time -= period
                frame &+= 1
            }
        }
        return frame != before
    }
}
