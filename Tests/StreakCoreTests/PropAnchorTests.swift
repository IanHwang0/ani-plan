import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import StreakCore

@Suite struct PropAnchorTests {
    /// A 20x10 frame: two 2px ear tips on row 1, a 12px crown from row 3 down.
    private func earsAndHead() -> [UInt8] {
        var a = [UInt8](repeating: 0, count: 20 * 10)
        for x in [4, 5, 14, 15] { a[1 * 20 + x] = 255 }
        for y in 3..<10 { for x in 4..<16 { a[y * 20 + x] = 255 } }
        return a
    }

    @Test func crownSkipsEarTips() throws {
        let head = try #require(PropAnchor.head(alpha: earsAndHead(), width: 20, height: 10))
        #expect(head == PropAnchor.Head(crownY: 3, midX: 10, topY: 1))
    }

    @Test func hatsSinkFloatingPropsHover() throws {
        let head = PropAnchor.Head(crownY: 12, midX: 23.5, topY: 9)
        // Knit hat 17x12 sinks 3px into the crown.
        let hat = PropAnchor.origin(head: head, propWidth: 17, propHeight: 12, overlap: 3)
        #expect(hat.x == 15 && hat.y == 3)
        // Umbrella 29x22 hangs 2px above the ear tips.
        let umbrella = PropAnchor.origin(head: head, propWidth: 29, propHeight: 22, overlap: -2)
        #expect(umbrella.x == 9 && umbrella.y == -15)
    }

    @Test func softArtCountsInArtPixels() throws {
        // The same frame at 3 frame pixels per art pixel.
        let small = earsAndHead()
        var big = [UInt8](repeating: 0, count: 60 * 30)
        for y in 0..<30 { for x in 0..<60 { big[y * 60 + x] = small[(y / 3) * 20 + x / 3] } }
        let head = try #require(PropAnchor.head(alpha: big, width: 60, height: 30, scale: 3))
        #expect(head == PropAnchor.Head(crownY: 3, midX: 10, topY: 1))
    }

    @Test func emptyFrameHasNoHead() {
        #expect(PropAnchor.head(alpha: [UInt8](repeating: 0, count: 16), width: 4, height: 4) == nil)
    }

    /// The cat's first idle frame gives the numbers scripts/props/gen.js logs for it.
    @Test func matchesThePreviewScript() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Assets/Sprites/cat/idle.png")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let strip = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let side = strip.height
        let frame = try #require(strip.cropping(to: CGRect(x: 0, y: 0, width: side, height: side)))
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                      bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(frame, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        #expect(drawn)
        let alpha = stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }
        let head = try #require(PropAnchor.head(alpha: alpha, width: side, height: side))
        #expect(head == PropAnchor.Head(crownY: 12, midX: 23.5, topY: 9))
    }
}
