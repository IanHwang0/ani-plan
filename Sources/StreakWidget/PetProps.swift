import AppKit
import StreakCore
import SwiftUI

/// Holiday and weather props (Resources/Props/<name>.png, one art pixel per pixel) and where
/// they sit on each frame of the pet (see `PropAnchor`).
@MainActor
enum PetProps {
    /// Poses where the head is not on top (hanging by the paws, rolling over): no prop then.
    static let hiddenIn: Set<PetAction> = [.hang, .roll]

    private static var images: [PetProp: CGImage] = [:]
    private static var overlaps: [String: Int]?
    /// Keyed by the frame's identity; the frame is kept so the identity is not reused.
    private static var heads: [ObjectIdentifier: (frame: CGImage, head: PropAnchor.Head?)] = [:]

    static func image(_ prop: PetProp) -> CGImage? {
        if let hit = images[prop] { return hit }
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("Props/\(prop.rawValue).png"),
              let image = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { return nil }
        images[prop] = image
        return image
    }

    static func overlap(_ prop: PetProp) -> Int {
        if overlaps == nil {
            overlaps = [:]
            if let url = Bundle.main.resourceURL?.appendingPathComponent("Props/props.json"),
               let data = try? Data(contentsOf: url),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String: Int]] {
                overlaps = json.compactMapValues { $0["overlap"] }
            }
        }
        return overlaps?[prop.rawValue] ?? 0
    }

    /// The prop's top-left corner in art pixels from the frame's top left.
    static func origin(_ prop: PetProp, image: CGImage, on frame: CGImage) -> (x: Double, y: Double)? {
        guard let head = head(of: frame) else { return nil }
        return PropAnchor.origin(head: head, propWidth: image.width, propHeight: image.height,
                                 overlap: overlap(prop))
    }

    private static func head(of frame: CGImage) -> PropAnchor.Head? {
        let key = ObjectIdentifier(frame)
        if let hit = heads[key] { return hit.head }
        let w = frame.width, h = frame.height
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(frame, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        let alpha = drawn ? stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] } : []
        let head = PropAnchor.head(alpha: alpha, width: w, height: h, scale: max(1, w / 48))
        if heads.count > 512 { heads.removeAll() }
        heads[key] = (frame, head)
        return head
    }
}

/// A prop drawn over a pet frame shown at `side` points square. Put it in an overlay aligned
/// top-leading on the sprite, before any mirroring, so it turns with the pet. `ceiling` is how
/// far above the sprite there is room (the pet window's top), so a tall prop is not cut off.
struct PropOverlay: View {
    var prop: PetProp?
    var frame: CGImage?
    var side: CGFloat
    var ceiling: CGFloat = .infinity

    var body: some View {
        if let prop, let frame, let image = PetProps.image(prop),
           let origin = PetProps.origin(prop, image: image, on: frame) {
            let unit = side / 48
            Image(decorative: image, scale: 1)
                .resizable()
                .interpolation(.none)
                .frame(width: CGFloat(image.width) * unit, height: CGFloat(image.height) * unit)
                .offset(x: origin.x * unit, y: max(origin.y * unit, -ceiling))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
