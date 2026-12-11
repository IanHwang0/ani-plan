import Foundation

/// Which animal lives on the edge of the screen.
public enum PetKind: String, CaseIterable, Sendable {
    case cat, dog

    public var emoji: String { self == .cat ? "🐱" : "🐶" }
    public var label: String { self == .cat ? "Cat" : "Dog" }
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

    /// Hanging happens on the planner's top edge; everything else on its bottom edge.
    public var onTopEdge: Bool { self == .hang }

    /// Actions that hold still for a while before the next one is chosen.
    public var isStill: Bool { self == .idle || self == .groom || self == .stretch || self == .hang }
}

/// How big a reaction a change in the checklist deserves.
public enum Cheer: Equatable, Sendable {
    /// One or more items were checked off.
    case item
    /// The last open item was checked off: everything is done.
    case all

    /// Seconds the cheer plays.
    public var duration: Double { self == .all ? 2.5 : 1.0 }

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
    /// Fraction of the line covered per second of walking.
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
            if roll < 0.45 {
                // Pick a spot far enough away that the walk is visible.
                var next = roll / 0.45
                if abs(next - pose.position) < 0.25 { next = pose.position > 0.5 ? next * 0.4 : 0.6 + next * 0.4 }
                return (PetPose(action: .walk, position: pose.position, facingRight: next > pose.position), next)
            }
            if roll >= 0.84 {
                // Climb up and hang from the top edge somewhere along it.
                let spot = min(1, (roll - 0.84) / 0.16)
                return (PetPose(action: .hang, position: spot, facingRight: pose.facingRight), nil)
            }
            let action: PetAction = roll < 0.6 ? .idle : (roll < 0.72 ? .groom : .stretch)
            return (PetPose(action: action, position: pose.position, facingRight: pose.facingRight), nil)
        }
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
        case .cheer:
            let f = frame % 4
            m.offsetY = [0, -8, -12, -3][f]
            m.scaleY = [0.9, 1.06, 1.04, 0.94][f]
            m.scaleX = 2 - m.scaleY
        }
        return m
    }
}
