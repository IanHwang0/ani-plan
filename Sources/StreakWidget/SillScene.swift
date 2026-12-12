import StreakCore
import SwiftUI

/// A faint scene on the sill for the per-animal backgrounds: grass for the rabbit, bamboo for the
/// red panda, window light for the cat, a gingham blanket for the dog. It stays on the sill, under
/// the pet, so it never sits behind text. Everything is placed by fixed numbers, not at random,
/// so the scene does not change between redraws.
struct SillScene: View {
    let background: PlannerBackground
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { ctx, size in
            switch background {
            case .meadow: meadow(ctx, size)
            case .bamboo: bamboo(ctx, size)
            case .window: window(ctx, size)
            case .picnic: picnic(ctx, size)
            default: break
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var dark: Bool { scheme == .dark }
    /// Scene strength: the dark sheets show light marks much more, so they get less.
    private func a(_ light: Double, _ dark: Double) -> Double { self.dark ? dark : light }

    // MARK: Meadow: grass tufts along the bottom and a few small flowers.

    private func meadow(_ ctx: GraphicsContext, _ size: CGSize) {
        let green = Color(red: 0.42, green: 0.62, blue: 0.30)
        var x: CGFloat = 6, i = 0
        while x < size.width {
            let h: CGFloat = [11, 16, 9, 14, 12, 18, 10][i % 7]
            for (dx, lean, scale) in [(-3.0, -4.0, 0.7), (0.0, 1.5, 1.0), (3.0, 4.0, 0.8)] as [(CGFloat, CGFloat, CGFloat)] {
                ctx.fill(blade(at: x + dx, base: size.height, height: h * scale, lean: lean), with: .color(green.opacity(a(0.32, 0.30))))
            }
            x += [23, 31, 19, 27][i % 4]
            i += 1
        }
        for (fx, fy) in [(0.18, 0.62), (0.57, 0.72), (0.86, 0.58)] as [(CGFloat, CGFloat)] {
            let p = CGPoint(x: size.width * fx, y: size.height * fy)
            for k in 0..<5 {
                let ang = Double(k) / 5 * 2 * .pi
                let petal = CGRect(x: p.x + cos(ang) * 2.2 - 1.6, y: p.y + sin(ang) * 2.2 - 1.6, width: 3.2, height: 3.2)
                ctx.fill(Path(ellipseIn: petal), with: .color(.white.opacity(a(0.85, 0.35))))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1.3, y: p.y - 1.3, width: 2.6, height: 2.6)),
                     with: .color(Color(red: 0.98, green: 0.78, blue: 0.25).opacity(a(0.9, 0.5))))
        }
    }

    private func blade(at x: CGFloat, base: CGFloat, height: CGFloat, lean: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: x - 1.6, y: base))
        p.addQuadCurve(to: CGPoint(x: x + lean, y: base - height), control: CGPoint(x: x - 1, y: base - height * 0.6))
        p.addQuadCurve(to: CGPoint(x: x + 1.6, y: base), control: CGPoint(x: x + 1, y: base - height * 0.5))
        p.closeSubpath()
        return p
    }

    // MARK: Bamboo: stalks with nodes at both ends of the sill, a few leaves.

    private func bamboo(_ ctx: GraphicsContext, _ size: CGSize) {
        let jade = Color(red: 0.36, green: 0.58, blue: 0.40)
        let stalks: [(x: CGFloat, w: CGFloat, top: CGFloat)] = [
            (14, 6, 0), (25, 4.5, 10), (size.width - 30, 6, 2), (size.width - 17, 4.5, 14),
        ]
        for s in stalks {
            let r = CGRect(x: s.x, y: s.top, width: s.w, height: size.height - s.top)
            ctx.fill(Path(roundedRect: r, cornerRadius: s.w / 2), with: .color(jade.opacity(a(0.30, 0.32))))
            var y = s.top + 12
            while y < size.height - 4 {
                ctx.fill(Path(CGRect(x: s.x - 0.8, y: y, width: s.w + 1.6, height: 1.4)), with: .color(jade.opacity(a(0.45, 0.45))))
                y += 15
            }
        }
        let leaves: [(x: CGFloat, y: CGFloat, ang: Double, dir: CGFloat)] = [
            (31, 16, -0.35, 1), (20, 30, 0.3, -1), (size.width - 24, 20, 0.35, -1), (size.width - 11, 33, -0.3, 1),
        ]
        for l in leaves {
            var leaf = Path()
            leaf.move(to: .zero)
            leaf.addQuadCurve(to: CGPoint(x: 15 * l.dir, y: 0), control: CGPoint(x: 7 * l.dir, y: -4.5))
            leaf.addQuadCurve(to: .zero, control: CGPoint(x: 7 * l.dir, y: 3.5))
            var c = ctx
            c.translateBy(x: l.x, y: l.y)
            c.rotate(by: .radians(l.ang))
            c.fill(leaf, with: .color(jade.opacity(a(0.34, 0.34))))
        }
    }

    // MARK: Sunny window: two slanted patches of light with the frame's cross in them.

    private func window(_ ctx: GraphicsContext, _ size: CGSize) {
        let light = dark ? Color(red: 1, green: 0.9, blue: 0.6).opacity(0.07) : Color.white.opacity(0.62)
        let w: CGFloat = 54, gap: CGFloat = 5, x0 = size.width * 0.5 - w - gap / 2, slant: CGFloat = 18
        for k in 0..<2 {
            let x = x0 + CGFloat(k) * (w + gap)
            var p = Path()
            p.move(to: CGPoint(x: x + slant, y: 8))
            p.addLine(to: CGPoint(x: x + w + slant, y: 8))
            p.addLine(to: CGPoint(x: x + w, y: size.height - 4))
            p.addLine(to: CGPoint(x: x, y: size.height - 4))
            p.closeSubpath()
            ctx.fill(p, with: .color(light))
        }
        // the frame's crossbar, a darker band across both panes
        let mid = (8 + size.height - 4) / 2
        var bar = Path()
        bar.move(to: CGPoint(x: x0 + slant / 2, y: mid - 1.5))
        bar.addLine(to: CGPoint(x: x0 + 2 * w + gap + slant / 2, y: mid - 1.5))
        bar.addLine(to: CGPoint(x: x0 + 2 * w + gap + slant / 2, y: mid + 1.5))
        bar.addLine(to: CGPoint(x: x0 + slant / 2, y: mid + 1.5))
        ctx.fill(bar, with: .color(Color(red: 0.88, green: 0.8, blue: 0.62).opacity(a(0.55, 0.0))))
    }

    // MARK: Picnic: a gingham blanket in the lower part of the sill.

    private func picnic(_ ctx: GraphicsContext, _ size: CGSize) {
        let red = Color(red: 0.85, green: 0.36, blue: 0.36)
        let top: CGFloat = 20, cell: CGFloat = 9
        let band = CGRect(x: 0, y: top, width: size.width, height: size.height - top)
        var c = ctx
        c.clip(to: Path(band))
        var x: CGFloat = 0
        while x < size.width {
            c.fill(Path(CGRect(x: x, y: top, width: cell, height: band.height)), with: .color(red.opacity(a(0.10, 0.11))))
            x += cell * 2
        }
        var y = top
        while y < size.height {
            c.fill(Path(CGRect(x: 0, y: y, width: size.width, height: cell)), with: .color(red.opacity(a(0.10, 0.11))))
            y += cell * 2
        }
        c.fill(Path(CGRect(x: 0, y: top, width: size.width, height: 1.5)), with: .color(red.opacity(a(0.3, 0.3))))
    }
}
