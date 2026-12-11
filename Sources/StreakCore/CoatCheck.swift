import Foundation

/// A second opinion on a photo pet's coat, from Claude, used only when the user asks for it.
/// The colours always come from the photo on the Mac; Claude only names the species and the
/// pattern, which is the part the local reading gets wrong most often.
public struct CoatCheck: Equatable, Sendable {
    public var kind: PetKind?
    public var pattern: FurPattern?
    /// Calico: white with orange and black patches.
    public var calico: Bool
    public var whiteChest: Bool?
    public var ears: EarShape?
    public var coat: CoatLength?

    public init(kind: PetKind? = nil, pattern: FurPattern? = nil, calico: Bool = false, whiteChest: Bool? = nil,
                ears: EarShape? = nil, coat: CoatLength? = nil) {
        self.kind = kind
        self.pattern = pattern
        self.calico = calico
        self.whiteChest = whiteChest
        self.ears = ears
        self.coat = coat
    }

    /// The instruction sent with the picture. It asks for one line of JSON and nothing else.
    public static func prompt(imagePath: String) -> String {
        """
        Read the image file \(imagePath). It is a small cut-out of someone's pet. \
        Reply with one line of JSON and nothing else, in this form: \
        {"species":"cat|dog|other","pattern":"solid|bicolor|tabby|patched|calico","whiteChest":true|false,\
        "ears":"upright|folded|floppy","coat":"short|long"}. \
        solid = one colour all over; bicolor = one colour with white chest, muzzle or paws; \
        tabby = stripes or spots of two shades; patched = mostly white with patches of one colour; \
        calico = white with orange and black patches. \
        ears: upright = standing up; folded = small, folded flat (Scottish Fold); floppy = hanging down. \
        coat: long = clearly long or fluffy fur (Persian, Maine Coon, Pomeranian, long-haired breeds).
        """
    }

    /// Reads Claude's reply. Returns nil when it holds no usable JSON object.
    public static func parse(_ reply: String) -> CoatCheck? {
        guard let start = reply.firstIndex(of: "{"), let end = reply.lastIndex(of: "}"), start < end,
              let object = try? JSONSerialization.jsonObject(with: Data(reply[start...end].utf8)) as? [String: Any]
        else { return nil }
        var check = CoatCheck()
        switch (object["species"] as? String)?.lowercased() {
        case "cat": check.kind = .cat
        case "dog": check.kind = .dog
        default: break
        }
        let pattern = (object["pattern"] as? String)?.lowercased() ?? ""
        if pattern == "calico" || pattern == "tortoiseshell" {
            check.pattern = .patched
            check.calico = true
        } else {
            check.pattern = FurPattern(rawValue: pattern)
        }
        check.whiteChest = object["whiteChest"] as? Bool
        check.ears = (object["ears"] as? String).flatMap { EarShape(rawValue: $0.lowercased()) }
        check.coat = (object["coat"] as? String).flatMap { CoatLength(rawValue: $0.lowercased()) }
        guard check.kind != nil || check.pattern != nil else { return nil }
        return check
    }
}

extension PhotoPetLook {
    /// This look with Claude's species and pattern, keeping the colours read from the photo.
    public func applying(_ check: CoatCheck) -> PhotoPetLook {
        PhotoPetLook(kind: check.kind ?? kind, fur: fur.applying(check),
                     build: PetBuild(ears: check.ears ?? build.ears, coat: check.coat ?? build.coat))
    }
}

extension FurLook {
    /// The coat colour, whichever slot it sits in: patched looks keep white in `main`.
    var coat: RGB { pattern == .patched && main.isWhitish ? accent : main }

    public func applying(_ check: CoatCheck) -> FurLook {
        guard let pattern = check.pattern else {
            var look = self
            if let chest = check.whiteChest { look.whiteChest = chest }
            return look
        }
        let coat = coat
        let chest = check.whiteChest
        switch pattern {
        case .solid:
            return FurLook(pattern: .solid, main: coat, whiteChest: chest ?? false)
        case .bicolor:
            return FurLook(pattern: .bicolor, main: coat, whiteChest: chest ?? true)
        case .tabby:
            let stripes = self.pattern == .tabby ? accent : coat.darker(0.35)
            return FurLook(pattern: .tabby, main: coat, accent: stripes, whiteChest: chest ?? whiteChest)
        case .patched:
            let base = self.pattern == .patched && main.isWhitish ? main : FurLook.white
            if check.calico {
                let orange = [coat, accent, accent2].first { $0.isOrangeish } ?? RGB(hex: 0xE08A3A)
                let dark = [coat, accent, accent2].first { $0.luminance < 0.3 } ?? RGB(hex: 0x2E2C2B)
                return FurLook(pattern: .patched, main: base, accent: orange, accent2: dark, whiteChest: true)
            }
            return FurLook(pattern: .patched, main: base, accent: coat, whiteChest: true)
        }
    }
}
