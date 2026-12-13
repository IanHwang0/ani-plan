import Foundation

/// Where a holiday or weather prop sits on one frame of the pet, in art pixels from the frame's
/// top left. The same rule `scripts/props/gen.js` previews:
///
/// - The crown is the first row whose longest opaque run is at least `crownRun` art pixels, so
///   ear tips do not count as the top of the head.
/// - Hats (overlap >= 0) sit on the crown and sink `overlap` pixels into it.
/// - Floating props (overlap < 0) hang |overlap| pixels above the frame's topmost opaque row.
/// - Both centre on the crown run.
public enum PropAnchor {
    public static let crownRun = 10

    public struct Head: Equatable, Sendable {
        /// First row of the crown run, in art pixels.
        public var crownY: Double
        /// Middle of the crown run, in art pixels.
        public var midX: Double
        /// Topmost opaque row (ear tips included), in art pixels.
        public var topY: Double

        public init(crownY: Double, midX: Double, topY: Double) {
            self.crownY = crownY
            self.midX = midX
            self.topY = topY
        }
    }

    /// Finds the head in a frame's alpha channel (row-major, `width` x `height`). `scale` is frame
    /// pixels per art pixel: 1 for the 48px pixel art, 3 for the 144px soft art. Nil when the frame
    /// is empty.
    public static func head(alpha: [UInt8], width: Int, height: Int, scale: Int = 1) -> Head? {
        guard width > 0, height > 0, alpha.count >= width * height else { return nil }
        let s = Double(max(1, scale))
        let minRun = crownRun * max(1, scale)
        var top: (y: Int, midX: Double)?
        for y in 0..<height {
            var best = 0, bestEnd = -1, run = 0
            var minX = -1, maxX = -1
            for x in 0..<width where alpha[y * width + x] > 0 {
                if minX < 0 { minX = x }
                if x == maxX + 1, maxX >= 0 { run += 1 } else { run = 1 }
                maxX = x
                if run > best { best = run; bestEnd = x }
            }
            guard minX >= 0 else { continue }
            if top == nil { top = (y, Double(minX + maxX + 1) / 2) }
            if best >= minRun {
                let midX = Double(bestEnd + 1) - Double(best) / 2
                return Head(crownY: Double(y) / s, midX: midX / s, topY: Double(top!.y) / s)
            }
        }
        guard let top else { return nil }
        // No row is wide enough (a curled-up pose): centre on the topmost row instead.
        return Head(crownY: Double(top.y) / s, midX: top.midX / s, topY: Double(top.y) / s)
    }

    /// The prop's top-left corner, in art pixels from the frame's top left. Can be negative:
    /// props reach above the frame.
    public static func origin(head: Head, propWidth: Int, propHeight: Int, overlap: Int) -> (x: Double, y: Double) {
        let x = (head.midX - Double(propWidth) / 2).rounded()
        let base = overlap >= 0 ? head.crownY : head.topY
        return (x, base + Double(overlap) - Double(propHeight))
    }
}
