import AppKit
import StreakCore
import SwiftUI

/// The planner's background (paper, plain, mint, glass, or one of the per-animal scenes) lives in StreakCore as
/// `PlannerBackground`; this is the app-side name and the user-defaults plumbing.
typealias AppTheme = PlannerBackground

extension PlannerBackground {
    static let key = "theme"
    static var current: PlannerBackground {
        PlannerBackground(stored: UserDefaults.standard.string(forKey: key))
    }
}

/// Paper tokens, after Hallmark's "Hum" theme (paper and card stock on a desk by a window).
/// One accent (pear); ink in three strengths for text; everything follows light and dark mode.
enum Hum {
    /// The sheet the planner is printed on.
    static let paper = dynamic(light: 0xF7F5EC, dark: 0x15202D)
    /// A slightly deeper sheet: selected cards, tip badges, the onboarding gradient's foot.
    static let paperDeep = dynamic(light: 0xEFEBDF, dark: 0x1B2735)
    /// Raised card stock that sits on the paper.
    static let card = dynamic(light: 0xFFFEF9, dark: 0x212C3A)
    /// Hairline between sheets.
    static let rule = dynamic(light: 0xDAD8CD, dark: 0x333E4D)
    /// Body text, quiet text, faint text.
    static let ink = dynamic(PlannerInk.ink)
    static let ink2 = dynamic(PlannerInk.ink2)
    static let ink3 = dynamic(PlannerInk.ink3)
    /// The single accent. Used as a fill under ink, never as text on paper.
    static let pear = dynamic(light: 0xF7D21A, dark: 0xF7D21A)
    /// The pressed-down lip under a pear button.
    static let pearLip = dynamic(light: 0xC9A800, dark: 0xA88C00)
    /// Only for "time is running out": the deadline line in its last hour.
    static let alarm = dynamic(light: 0xD33944, dark: 0xFF7A7E)

    /// Hum's spring: a small overshoot, like a card settling.
    static let spring = Animation.timingCurve(0.34, 1.56, 0.64, 1, duration: 0.32)

    static func dynamic(_ shade: Shade) -> Color { dynamic(light: shade.light, dark: shade.dark) }

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// The planner's backdrop for every opaque background: a sheet with a hairline edge. Paper also
/// gets a faint fibre grain, so it reads as paper rather than a flat fill.
final class PaperBackdrop: NSView {
    private let cornerRadius: CGFloat
    private let colors: PlannerBackground.Sheet
    private let hasGrain: Bool

    init(cornerRadius: CGFloat, background: PlannerBackground) {
        self.cornerRadius = cornerRadius
        self.colors = background.colors ?? PlannerBackground.paper.colors!
        self.hasGrain = background.hasGrain
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = cornerRadius
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        updateColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColors()
    }

    private func updateColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor(Hum.dynamic(colors.sheet)).cgColor
            layer?.borderColor = NSColor(Hum.dynamic(colors.rule)).cgColor
        }
        guard hasGrain else { return }
        grain.contents = PaperGrain.image(dark: effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
    }

    private lazy var grain: CALayer = {
        let g = CALayer()
        g.contentsGravity = .resize
        g.magnificationFilter = .linear
        g.opacity = 1
        layer?.addSublayer(g)
        return g
    }()

    override func layout() {
        super.layout()
        guard hasGrain else { return }
        grain.frame = bounds
        // The grain sits under the content, which is added as a subview later.
        grain.zPosition = -1
    }
}

/// A tile of soft fibre noise, made once per appearance. Low contrast on purpose: it should be
/// felt, not seen.
@MainActor
enum PaperGrain {
    private static var cache: [Bool: CGImage] = [:]

    static func image(dark: Bool) -> CGImage? {
        if let hit = cache[dark] { return hit }
        let w = 280, h = 420
        var px = [UInt8](repeating: 0, count: w * h * 4)
        var seed: UInt32 = 0x9E3779B9
        func rnd() -> Float { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5; return Float(seed % 10_000) / 10_000 }
        // Short horizontal fibres plus a few specks, light from the top left.
        for _ in 0..<(w * h / 90) {
            let x = Int(rnd() * Float(w)), y = Int(rnd() * Float(h)), len = 2 + Int(rnd() * 5)
            // Dark paper shows light fibres far more than light paper shows dark ones: halve them.
            let a = UInt8((6 + rnd() * 10) * (dark ? 0.45 : 1))
            for i in 0..<len where x + i < w {
                let o = (y * w + x + i) * 4
                // Premultiplied: white fibres store alpha in every channel, black ones store 0.
                let v: UInt8 = dark ? a : 0
                px[o] = v; px[o + 1] = v; px[o + 2] = v; px[o + 3] = a
            }
        }
        guard let provider = CGDataProvider(data: Data(px) as CFData),
              let image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return nil }
        cache[dark] = image
        return image
    }
}
