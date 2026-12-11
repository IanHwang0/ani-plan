import Foundation

/// The planner's inner background, picked like a chat wallpaper. Every sheet comes in a light and
/// a dark shade so the shared ink (see `PlannerInk`) stays readable on it. Glass is see-through
/// and keeps the system's own colours.
///
/// The raw values are stored under the user-defaults key "theme", which used to hold only
/// "paper" or "glass", so old choices carry over.
public enum PlannerBackground: String, CaseIterable, Sendable {
    case paper, plain, mint, glass

    public static let `default` = PlannerBackground.paper

    public init(stored: String?) {
        self = stored.flatMap(PlannerBackground.init(rawValue:)) ?? .default
    }

    public var label: String {
        switch self {
        case .paper: "Paper"
        case .plain: "Plain"
        case .mint: "Mint"
        case .glass: "Glass"
        }
    }

    public var isGlass: Bool { self == .glass }

    /// Paper gets a faint fibre grain; the other sheets are flat.
    public var hasGrain: Bool { self == .paper }

    /// The sheet, the deeper inset (week strip, sill), and the hairline. Nil for glass.
    public var colors: Sheet? {
        switch self {
        case .paper:
            Sheet(sheet: .init(light: 0xF7F5EC, dark: 0x15202D),
                  deep: .init(light: 0xEFEBDF, dark: 0x1B2735),
                  rule: .init(light: 0xDAD8CD, dark: 0x333E4D))
        case .plain:
            Sheet(sheet: .init(light: 0xFFFFFF, dark: 0x1C1C1E),
                  deep: .init(light: 0xF2F2F4, dark: 0x26262A),
                  rule: .init(light: 0xDEDEE2, dark: 0x38383D))
        case .mint:
            // Pale sage mint, after soft wallpaper illustrations; a deep teal at night.
            Sheet(sheet: .init(light: 0xE3EDE9, dark: 0x13262A),
                  deep: .init(light: 0xD9E6E1, dark: 0x1A3136),
                  rule: .init(light: 0xC3D4CE, dark: 0x2D464B))
        case .glass:
            nil
        }
    }

    public struct Sheet: Sendable, Equatable {
        public let sheet: Shade
        public let deep: Shade
        public let rule: Shade
    }
}

/// One colour in light and dark mode, as 0xRRGGBB.
public struct Shade: Sendable, Equatable {
    public let light: UInt32
    public let dark: UInt32
    public init(light: UInt32, dark: UInt32) { self.light = light; self.dark = dark }
}

/// The planner's text colours, shared by every opaque background.
public enum PlannerInk {
    public static let ink = Shade(light: 0x12161C, dark: 0xF1EFE6)
    public static let ink2 = Shade(light: 0x484E55, dark: 0xBAB7AE)
    public static let ink3 = Shade(light: 0x7B8187, dark: 0x81878F)
}

/// WCAG contrast between two sRGB colours (1 to 21).
public enum Contrast {
    public static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    static func luminance(_ hex: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let c = Double((hex >> shift) & 0xFF) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
}
