import CoreGraphics
import Foundation
import Testing
@testable import StreakCore

@Suite struct EdgeRevealTests {
    let screen = CGRect(x: 0, y: 0, width: 1710, height: 1107)
    let visible = CGRect(x: 0, y: 0, width: 1710, height: 1070)  // menu bar on top
    let size = CGSize(width: 280, height: 220)
    let r = EdgeReveal()

    @Test func revealedSitsTopRightWithMargin() {
        let o = r.revealedOrigin(panelSize: size, visibleFrame: visible)
        #expect(o.x == CGFloat(1418))
        #expect(o.y == CGFloat(838))
    }

    @Test func hiddenIsFullyOffscreenAtSameHeight() {
        let o = r.hiddenOrigin(panelSize: size, visibleFrame: visible, screenFrame: screen)
        #expect(o.x > screen.maxX)
        #expect(o.y == r.revealedOrigin(panelSize: size, visibleFrame: visible).y)
    }

    @Test func rightEdgeNearPanelHeightRevealsOthersDoNot() {
        let y = r.revealedOrigin(panelSize: size, visibleFrame: visible).y + 100
        #expect(r.isInHotZone(CGPoint(x: 1709.5, y: y), panelSize: size, visibleFrame: visible, screenFrame: screen))
        #expect(!r.isInHotZone(CGPoint(x: 1700, y: y), panelSize: size, visibleFrame: visible, screenFrame: screen))
        #expect(!r.isInHotZone(CGPoint(x: 1709.5, y: 100), panelSize: size, visibleFrame: visible, screenFrame: screen))
    }

    @Test func hoveringCountsSlackAroundPanel() {
        let o = r.revealedOrigin(panelSize: size, visibleFrame: visible)
        let frame = CGRect(origin: o, size: size)
        #expect(r.isHovering(CGPoint(x: frame.midX, y: frame.midY), panelFrame: frame, visibleFrame: visible, screenFrame: screen))
        #expect(r.isHovering(CGPoint(x: frame.minX - 10, y: frame.midY), panelFrame: frame, visibleFrame: visible, screenFrame: screen))
        #expect(!r.isHovering(CGPoint(x: frame.minX - 60, y: frame.midY), panelFrame: frame, visibleFrame: visible, screenFrame: screen))
    }

    @Test func hidesOnlyAfterDelayUnlessPinnedOrEditing() {
        let t0 = Date(timeIntervalSince1970: 1000)
        #expect(!r.shouldHide(now: t0.addingTimeInterval(0.2), lastHover: t0, pinned: false, editing: false))
        #expect(r.shouldHide(now: t0.addingTimeInterval(1), lastHover: t0, pinned: false, editing: false))
        #expect(!r.shouldHide(now: t0.addingTimeInterval(60), lastHover: t0, pinned: true, editing: false))
        #expect(!r.shouldHide(now: t0.addingTimeInterval(60), lastHover: t0, pinned: false, editing: true))
    }
}
