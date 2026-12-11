import Testing
@testable import StreakCore

@Suite("Photo pet motion")
struct PhotoMotionTests {
    @Test func everyActionStaysSmallAndVisible() {
        for action in PetAction.allCases {
            for frame in 0..<8 {
                let m = PhotoMotion.of(action, frame: frame)
                // Only the cheer jumps higher, and only upward.
                #expect(action == .cheer ? (m.offsetY <= 0 && m.offsetY >= -12) : abs(m.offsetY) <= 4)
                #expect(abs(m.rotation) <= 10)
                #expect(m.scaleX > 0.8 && m.scaleX < 1.2)
                #expect(m.scaleY > 0.8 && m.scaleY < 1.2)
                #expect(m.visibleTop > 0.4 && m.visibleTop <= 1)
            }
        }
    }

    @Test func walkingBobsAndRocks() {
        let a = PhotoMotion.of(.walk, frame: 0), b = PhotoMotion.of(.walk, frame: 1)
        #expect(a != b)
        #expect(b.offsetY < a.offsetY)
        #expect(a.rotation == -b.rotation)
    }

    @Test func stretchGetsLongAndLow() {
        let m = PhotoMotion.of(.stretch, frame: 2)
        #expect(m.scaleX > 1)
        #expect(m.scaleY < 1)
    }

    @Test func hangingSwingsFromTheTopAndDoneShowsOnlyTheHead() {
        #expect(PhotoMotion.of(.hang, frame: 0).anchorTop)
        #expect(PhotoMotion.of(.hang, frame: 0).rotation == -PhotoMotion.of(.hang, frame: 1).rotation)
        #expect(PhotoMotion.of(.done, frame: 0).visibleTop < 1)
        #expect(PhotoMotion.of(.walk, frame: 0).visibleTop == 1)
    }
}
