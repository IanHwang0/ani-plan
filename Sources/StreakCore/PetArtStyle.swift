import Foundation

/// How the pet is drawn. Pixel is the original 48px art and always stays; soft is the same
/// animal and poses drawn smooth (pastel, no outline), at 144px per frame for a 72pt pet.
/// Photo pets are painted from the pixel letter grids, so they always use pixel.
public enum PetArtStyle: String, CaseIterable, Sendable {
    case pixel, soft

    public static let `default` = PetArtStyle.pixel
    /// User-defaults key.
    public static let key = "petStyle"

    public init(stored: String?) {
        self = stored.flatMap(PetArtStyle.init(rawValue:)) ?? .default
    }

    public var label: String {
        switch self {
        case .pixel: "Pixel"
        case .soft: "Soft"
        }
    }

    /// Folder under the app's resources that holds <kind>/<action>.png strips.
    public var spriteFolder: String {
        switch self {
        case .pixel: "Sprites"
        case .soft: "SpritesSoft"
        }
    }

    /// Pixel frames scale up with hard edges; soft frames are drawn at 2x and smoothed.
    public var isSmooth: Bool { self == .soft }
}
