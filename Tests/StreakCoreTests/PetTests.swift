import Testing
@testable import StreakCore

@Suite struct PetTests {
    let brain = PetBrain()

    @Test func moodFollowsDeadline() {
        #expect(PetMood.from(risk: .safe, itemCount: 3) == .asleep)
        #expect(PetMood.from(risk: .safe, itemCount: 0) == .awake)
        #expect(PetMood.from(risk: .open(remaining: 9000), itemCount: 3) == .awake)
        #expect(PetMood.from(risk: .warning(remaining: 7000), itemCount: 3) == .awake)
        #expect(PetMood.from(risk: .urgent(remaining: 1800), itemCount: 3) == .drowsy)
    }

    @Test func edgePoseShowsFaceOrSleepingBack() {
        #expect(brain.edgePose(mood: .awake).action == .peek)
        #expect(brain.edgePose(mood: .drowsy).action == .drowsy)
        #expect(brain.edgePose(mood: .asleep).action == .sleep)
    }

    @Test func drowsyPetStaysPutAndNods() {
        let (pose, target) = brain.step(pose: PetPose(action: .walk, position: 0.3), target: 0.9,
                                        mood: .drowsy, dt: 1, roll: 0.1, behaviorEnded: true)
        #expect(pose.action == .drowsy)
        #expect(pose.position == 0.3)
        #expect(target == nil)
    }

    @Test func donePetWalksToTheMiddleThenRestsOnTheEdge() {
        var pose = PetPose(action: .idle, position: 0.2)
        var target: Double?
        for _ in 0..<100 {
            (pose, target) = brain.step(pose: pose, target: target, mood: .asleep, dt: 0.5,
                                        roll: 0.5, behaviorEnded: false)
            if pose.action == .done { break }
            #expect(pose.action == .walk)
            #expect(pose.facingRight)
        }
        #expect(pose.action == .done)
        #expect(pose.position == 0.5)
        // It stays there.
        let (still, _) = brain.step(pose: pose, target: nil, mood: .asleep, dt: 1, roll: 0.1,
                                    behaviorEnded: true)
        #expect(still == pose)
    }

    @Test func awakePetChoosesWalkOrIdle() {
        let start = PetPose(action: .idle, position: 0.5)
        let (walking, target) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                           roll: 0.1, behaviorEnded: true)
        #expect(walking.action == .walk)
        #expect(abs((target ?? 0.5) - 0.5) >= 0.25)
        let (idle, none) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                      roll: 0.5, behaviorEnded: true)
        #expect(idle.action == .idle)
        #expect(none == nil)
        // Mid-behavior, nothing changes.
        let (same, _) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                   roll: 0.1, behaviorEnded: false)
        #expect(same == start)
    }

    @Test func awakePetMixesInCuteBehaviors() {
        let start = PetPose(action: .idle, position: 0.5)
        func pick(_ roll: Double) -> PetPose {
            brain.step(pose: start, target: nil, mood: .awake, dt: 0.1, roll: roll, behaviorEnded: true).0
        }
        #expect(pick(0.57).action == .groom)
        #expect(pick(0.65).action == .stretch)
        #expect(pick(0.73).action == .pounce)
        #expect(pick(0.80).action == .roll)
        #expect(PetAction.pounce.isStill && PetAction.roll.isStill)
        let hang = pick(0.92)
        #expect(hang.action == .hang)
        #expect(hang.action.onTopEdge)
        #expect(hang.position >= 0 && hang.position <= 1)
        // Every behavior is reachable across the roll range.
        let seen = Set((0..<100).map { pick(Double($0) / 100).action })
        #expect(seen == [.walk, .idle, .groom, .stretch, .pounce, .roll, .hang])
    }

    @Test func zoomiesBounceBackAndForthInsideTheLine() {
        var b = PetBrain()
        b.walkSpeed = 0.1
        var turns = 0
        var last = b.zoomies(from: 0.5, t: 0)
        #expect(last.action == .run && last.facingRight)
        for i in 1...400 {
            let p = b.zoomies(from: 0.5, t: Double(i) * 0.01)
            #expect(p.position >= 0.05 - 1e-9 && p.position <= 0.95 + 1e-9)
            if p.facingRight != last.facingRight { turns += 1 }
            last = p
        }
        // 4 s at 0.3 of the line per second: 1.2 lines from the middle, so it turns once.
        #expect(turns == 1)
        // Three times walking speed.
        let a = b.zoomies(from: 0.2, t: 0), c = b.zoomies(from: 0.2, t: 1)
        #expect(abs((c.position - a.position) - 0.3) < 1e-9)
    }

    @Test func pouncesAtANearbyPointerOnlyWhenSettled() {
        let idle = PetPose(action: .idle, position: 0.3)
        let p = brain.reactToPointer(pose: idle, offset: 30, mood: .awake)
        #expect(p?.action == .pounce && p?.facingRight == true && p?.position == 0.3)
        #expect(brain.reactToPointer(pose: idle, offset: -30, mood: .awake)?.facingRight == false)
        #expect(brain.reactToPointer(pose: idle, offset: nil, mood: .awake) == nil)
        #expect(brain.reactToPointer(pose: idle, offset: 30, mood: .drowsy) == nil)
        #expect(brain.reactToPointer(pose: PetPose(action: .walk, position: 0.3), offset: 30, mood: .awake) == nil)
        #expect(brain.reactToPointer(pose: PetPose(action: .hang, position: 0.5), offset: 30, mood: .awake) == nil)
    }

    @Test func cheerBubbleCountsDoneItemsAndTheStreak() {
        #expect(Cheer.bubble(.item, done: 2, total: 3, streak: 4) == "2/3")
        #expect(Cheer.bubble(.all, done: 3, total: 3, streak: 5) == "All done! 🔥 5")
        #expect(Cheer.bubble(.all, done: 3, total: 3, streak: 0) == "All done!")
        #expect(Cheer.all.duration > Cheer.zoomies)
    }

    @Test func hangsOnlyFromTheMiddleOfTheHeader() {
        // From the side, it walks into the middle first instead of hanging over the title.
        let (walk, target) = brain.step(pose: PetPose(action: .idle, position: 0.1), target: nil, mood: .awake,
                                        dt: 0.1, roll: 0.9, behaviorEnded: true)
        #expect(walk.action == .walk && walk.facingRight)
        #expect(target.map { PetBrain.hangSpots.contains($0) } == true)
        let (hang, _) = brain.step(pose: PetPose(action: .idle, position: 0.45), target: nil, mood: .awake,
                                   dt: 0.1, roll: 0.9, behaviorEnded: true)
        #expect(hang.action == .hang && hang.position == 0.45)
    }

    @Test func wakingUpLeavesThePeekOrSleepPose() {
        let (pose, _) = brain.step(pose: PetPose(action: .sleep, position: 1), target: nil, mood: .awake,
                                   dt: 0.1, roll: 0.5, behaviorEnded: false)
        #expect(pose.action == .idle)
        let (fromDone, _) = brain.step(pose: PetPose(action: .done, position: 0.5), target: nil, mood: .awake,
                                       dt: 0.1, roll: 0.5, behaviorEnded: false)
        #expect(fromDone.action == .idle)
    }

    @Test func walkStaysInsideTheLine() {
        for i in 0..<60 {
            let roll = Double(i) / 100
            for position in [0.0, 0.3, 0.5, 0.8, 1.0] {
                let (_, target) = brain.step(pose: PetPose(action: .idle, position: position), target: nil,
                                             mood: .awake, dt: 0.1, roll: roll, behaviorEnded: true)
                if let target { #expect(target >= 0 && target <= 1) }
            }
        }
    }

    @Test func cheersOnlyWhenSomethingGetsChecked() {
        #expect(Cheer.between(before: (1, 3), after: (2, 3)) == .item)
        #expect(Cheer.between(before: (2, 3), after: (3, 3)) == .all)
        #expect(Cheer.between(before: (0, 3), after: (3, 3)) == .all)
        // First load, unchecking, the daily reset and adding or removing items stay quiet.
        #expect(Cheer.between(before: nil, after: (3, 3)) == nil)
        #expect(Cheer.between(before: (2, 3), after: (1, 3)) == nil)
        #expect(Cheer.between(before: (3, 3), after: (0, 3)) == nil)
        #expect(Cheer.between(before: (1, 3), after: (2, 4)) == nil)
        #expect(Cheer.between(before: (2, 3), after: (2, 2)) == nil)
        #expect(Cheer.all.duration > Cheer.item.duration)
    }
}
