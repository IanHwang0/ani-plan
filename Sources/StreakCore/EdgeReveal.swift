import CoreGraphics
import Foundation

/// Geometry and timing for a panel that hides past the right edge of the screen
/// and slides in when the pointer touches that edge.
///
/// Coordinates are AppKit screen coordinates (origin bottom-left, y grows upward).
public struct EdgeReveal: Sendable, Equatable {
    /// Gap between the revealed panel and the screen's right and top edges.
    public var margin: CGFloat = 12
    /// How close to the right edge (in points) the pointer must be to reveal the panel.
    public var edgeWidth: CGFloat = 2
    /// Extra room around the panel that still counts as "on the panel" while it is open.
    public var hoverSlack: CGFloat = 16
    /// How long the pointer may be off the panel before it hides again.
    public var hideDelay: TimeInterval = 0.35

    public init() {}

    /// Where the panel sits when it is open.
    public func revealedOrigin(panelSize: CGSize, visibleFrame: CGRect) -> CGPoint {
        CGPoint(
            x: visibleFrame.maxX - panelSize.width - margin,
            y: visibleFrame.maxY - panelSize.height - margin)
    }

    /// Where the panel sits when hidden: same height, just past the screen's right edge.
    public func hiddenOrigin(panelSize: CGSize, visibleFrame: CGRect, screenFrame: CGRect) -> CGPoint {
        CGPoint(
            x: screenFrame.maxX + 1,
            y: visibleFrame.maxY - panelSize.height - margin)
    }

    /// The strip along the right edge that opens the panel: as tall as the open panel,
    /// plus a little extra above and below so it is easy to hit.
    public func hotZone(panelSize: CGSize, visibleFrame: CGRect, screenFrame: CGRect) -> CGRect {
        let origin = revealedOrigin(panelSize: panelSize, visibleFrame: visibleFrame)
        let extra: CGFloat = 40
        return CGRect(
            x: screenFrame.maxX - edgeWidth,
            y: origin.y - extra,
            width: edgeWidth + 1,
            height: panelSize.height + extra + margin)
    }

    public func isInHotZone(_ point: CGPoint, panelSize: CGSize, visibleFrame: CGRect, screenFrame: CGRect) -> Bool {
        hotZone(panelSize: panelSize, visibleFrame: visibleFrame, screenFrame: screenFrame).contains(point)
    }

    /// True while the pointer is on the open panel (with slack) or still on the edge strip.
    public func isHovering(_ point: CGPoint, panelFrame: CGRect, visibleFrame: CGRect, screenFrame: CGRect) -> Bool {
        if panelFrame.insetBy(dx: -hoverSlack, dy: -hoverSlack).contains(point) { return true }
        return isInHotZone(point, panelSize: panelFrame.size, visibleFrame: visibleFrame, screenFrame: screenFrame)
    }

    /// Decides whether an open panel should hide now.
    /// - Parameters:
    ///   - lastHover: the last time the pointer was on the panel.
    ///   - pinned: a pinned panel never hides.
    ///   - editing: the panel stays open while a text field is being typed in.
    public func shouldHide(now: Date, lastHover: Date, pinned: Bool, editing: Bool) -> Bool {
        if pinned || editing { return false }
        return now.timeIntervalSince(lastHover) > hideDelay
    }
}
