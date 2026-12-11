import Testing
@testable import StreakCore

@Suite struct FrameClockTests {
    @Test func walkFramesFollowDistance() {
        var c = FrameClock()
        // Standing still while "walking" never advances the feet.
        let changed = c.advance(action: .walk, dt: 1, moved: 0)
        #expect(!changed)
        #expect(c.frame == 0)
        // One frame per stride, carrying the remainder over.
        c.advance(action: .walk, dt: 1.0 / 60, moved: FrameClock.walkStride * 0.6)
        #expect(c.frame == 0)
        c.advance(action: .walk, dt: 1.0 / 60, moved: -FrameClock.walkStride * 0.6)
        #expect(c.frame == 1)
        c.advance(action: .walk, dt: 1.0 / 60, moved: FrameClock.walkStride * 3)
        #expect(c.frame == 4)
    }

    @Test func otherActionsFollowTime() {
        var c = FrameClock()
        for _ in 0..<60 { c.advance(action: .idle, dt: 1.0 / 60, moved: 0) }
        #expect(abs(c.frame - Int(FrameClock.fps)) <= 1)
    }

    @Test func slowActionsRunAtQuarterSpeed() {
        var c = FrameClock()
        for _ in 0..<120 { c.advance(action: .sleep, dt: 1.0 / 60, moved: 0) }
        #expect(abs(c.frame - Int(FrameClock.fps / 2)) <= 1)
    }

    @Test func resetStartsOver() {
        var c = FrameClock()
        c.advance(action: .idle, dt: 1, moved: 0)
        #expect(c.frame > 0)
        c.reset()
        #expect(c.frame == 0)
        let again = c.advance(action: .idle, dt: 0.01, moved: 0)
        #expect(!again)
    }

    @Test func runningFramesFollowLongerStrides() {
        var c = FrameClock()
        c.advance(action: .run, dt: 1.0 / 60, moved: FrameClock.walkStride * 2)
        #expect(c.frame == 0)
        c.advance(action: .run, dt: 1.0 / 60, moved: FrameClock.runStride * 2)
        #expect(c.frame == 2)
    }
}
