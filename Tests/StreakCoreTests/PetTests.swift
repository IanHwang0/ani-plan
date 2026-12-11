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

    @Test func donePetWalksToTheEndThenSleeps() {
        var pose = PetPose(action: .idle, position: 0.2)
        var target: Double?
        for _ in 0..<100 {
            (pose, target) = brain.step(pose: pose, target: target, mood: .asleep, dt: 0.5,
                                        roll: 0.5, behaviorEnded: false)
            if pose.action == .sleep { break }
            #expect(pose.action == .walk)
            #expect(pose.facingRight)
        }
        #expect(pose.action == .sleep)
        #expect(pose.position == 1)
    }

    @Test func awakePetChoosesWalkOrIdle() {
        let start = PetPose(action: .idle, position: 0.5)
        let (walking, target) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                           roll: 0.1, behaviorEnded: true)
        #expect(walking.action == .walk)
        #expect(abs((target ?? 0.5) - 0.5) >= 0.25)
        let (idle, none) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                      roll: 0.9, behaviorEnded: true)
        #expect(idle.action == .idle)
        #expect(none == nil)
        // Mid-behavior, nothing changes.
        let (same, _) = brain.step(pose: start, target: nil, mood: .awake, dt: 0.1,
                                   roll: 0.1, behaviorEnded: false)
        #expect(same == start)
    }

    @Test func wakingUpLeavesThePeekOrSleepPose() {
        let (pose, _) = brain.step(pose: PetPose(action: .sleep, position: 1), target: nil, mood: .awake,
                                   dt: 0.1, roll: 0.9, behaviorEnded: false)
        #expect(pose.action == .idle)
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
}
