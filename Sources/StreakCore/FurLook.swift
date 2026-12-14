import Foundation

/// An 8-bit colour.
public struct RGB: Codable, Equatable, Hashable, Sendable {
    public var r: UInt8, g: UInt8, b: UInt8
    public init(_ r: UInt8, _ g: UInt8, _ b: UInt8) { self.r = r; self.g = g; self.b = b }
    public init(hex: UInt32) { self.init(UInt8(hex >> 16 & 0xFF), UInt8(hex >> 8 & 0xFF), UInt8(hex & 0xFF)) }

    /// Perceived brightness, 0...1.
    public var luminance: Double { (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255 }
    /// HSV saturation, 0...1.
    public var saturation: Double {
        let hi = Double(max(r, g, b)), lo = Double(min(r, g, b))
        return hi == 0 ? 0 : (hi - lo) / hi
    }
    /// Hue in degrees, 0..<360.
    public var hue: Double {
        let r = Double(r), g = Double(g), b = Double(b)
        let hi = max(r, g, b), lo = min(r, g, b), d = hi - lo
        guard d > 0 else { return 0 }
        var h: Double
        if hi == r { h = (g - b) / d } else if hi == g { h = 2 + (b - r) / d } else { h = 4 + (r - g) / d }
        h *= 60
        return h < 0 ? h + 360 : h
    }
    /// White fur, allowing for shade and a colour cast from the room.
    var isWhitish: Bool { luminance > 0.6 && saturation < 0.14 }
    /// Pale and greyish: in a photo with white fur, usually white blurred into the coat.
    var isPale: Bool { luminance > 0.55 && saturation < 0.3 }
    var isOrangeish: Bool { (12...50).contains(hue) && saturation > 0.3 && luminance > 0.25 }

    /// Mixes toward `other` by `t` (0 keeps self).
    public func mixed(with other: RGB, _ t: Double) -> RGB {
        func m(_ a: UInt8, _ b: UInt8) -> UInt8 { UInt8(max(0, min(255, (Double(a) + (Double(b) - Double(a)) * t).rounded()))) }
        return RGB(m(r, other.r), m(g, other.g), m(b, other.b))
    }
    public func darker(_ t: Double) -> RGB { mixed(with: RGB(0, 0, 0), t) }
    public func lighter(_ t: Double) -> RGB { mixed(with: RGB(255, 255, 255), t) }

    func distance2(_ o: RGB) -> Double {
        let dr = Double(r) - Double(o.r), dg = Double(g) - Double(o.g), db = Double(b) - Double(o.b)
        return 0.3 * dr * dr + 0.59 * dg * dg + 0.11 * db * db
    }
}

/// How a photo pet's coat is laid out.
public enum FurPattern: String, Codable, CaseIterable, Sendable {
    /// One colour all over.
    case solid
    /// A colour with a white chest, muzzle and paws (tuxedo cats, many dogs).
    case bicolor
    /// Darker stripes over the main colour.
    case tabby
    /// White with patches of one or two colours (calico, cow-spotted).
    case patched
}

/// The colours and pattern of a photo pet, worked out from its photo. Only this is kept.
public struct FurLook: Codable, Equatable, Sendable {
    public var pattern: FurPattern
    /// The main coat colour.
    public var main: RGB
    /// Stripes for tabby, the first patch colour for patched; unused otherwise.
    public var accent: RGB
    /// The second patch colour for patched (calico); equal to `accent` when there is one.
    public var accent2: RGB
    /// White chest, muzzle and paws under the main colour or stripes.
    public var whiteChest: Bool

    public init(pattern: FurPattern, main: RGB, accent: RGB? = nil, accent2: RGB? = nil, whiteChest: Bool? = nil) {
        self.pattern = pattern
        self.main = main
        self.accent = accent ?? main.darker(0.35)
        self.accent2 = accent2 ?? self.accent
        self.whiteChest = whiteChest ?? (pattern == .bicolor || pattern == .patched)
    }

    static let white = RGB(hex: 0xFAF8F4)

    enum CodingKeys: String, CodingKey { case pattern, main, accent, accent2, whiteChest }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(pattern: try c.decode(FurPattern.self, forKey: .pattern), main: try c.decode(RGB.self, forKey: .main),
                  accent: try c.decodeIfPresent(RGB.self, forKey: .accent),
                  accent2: try c.decodeIfPresent(RGB.self, forKey: .accent2),
                  whiteChest: try c.decodeIfPresent(Bool.self, forKey: .whiteChest))
    }

    /// Reads the coat from the cut-out pet's pixels. `pixels` are the opaque pixels of a small
    /// copy of the cut-out (a few thousand is plenty), row by row, `width` to a row; `width`
    /// is used only to measure stripes, so pass 0 if the pixels are not in rows.
    public static func detect(pixels: [RGB], width: Int = 0) -> FurLook {
        detect(pixels: pixels, stripes: stripiness(pixels, width: width))
    }

    /// Reads the coat from a cut-out picture: RGBA bytes (not premultiplied matters little,
    /// since only nearly opaque pixels are used), `width` x `height`, top row first.
    public static func detect(rgba: [UInt8], width: Int, height: Int) -> FurLook {
        var pixels: [RGB] = []
        var total = 0.0, n = 0
        var rows: [Int] = []
        func opaque(_ i: Int) -> Bool { rgba[i * 4 + 3] >= 230 }
        func color(_ i: Int) -> RGB { RGB(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2]) }
        guard rgba.count >= width * height * 4 else { return detect(pixels: []) }
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                guard opaque(i) else { continue }
                pixels.append(color(i))
                rows.append(y)
                if x > 0, opaque(i - 1) { total += abs(color(i).luminance - color(i - 1).luminance); n += 1 }
            }
        }
        // How white the head and back are (the top third of the pet).
        var topWhite: Double?
        if let first = rows.first, let last = rows.last, last > first {
            let cut = first + (last - first) / 3
            let top = pixels.indices.filter { rows[$0] <= cut }
            if !top.isEmpty { topWhite = Double(top.filter { pixels[$0].isWhitish }.count) / Double(top.count) }
        }
        return detect(pixels: pixels, stripes: n == 0 ? 0 : total / Double(n), topWhite: topWhite)
    }

    /// Photos taken in shade or under daylight lamps turn white fur blue. If the brightest
    /// pixels are pale and bluish, scale the channels so they come out neutral. Warm casts
    /// are left alone: they look the same as a cream or ginger coat.
    static func removingCoolCast(_ pixels: [RGB]) -> [RGB] {
        let bright = pixels.sorted { $0.luminance > $1.luminance }.prefix(max(1, pixels.count / 20))
        guard !bright.isEmpty else { return pixels }
        let n = Double(bright.count)
        let r = bright.reduce(0.0) { $0 + Double($1.r) } / n
        let g = bright.reduce(0.0) { $0 + Double($1.g) } / n
        let b = bright.reduce(0.0) { $0 + Double($1.b) } / n
        let avg = RGB(UInt8(r), UInt8(g), UInt8(b))
        guard avg.luminance > 0.55, avg.saturation < 0.35, (170...270).contains(avg.hue) else { return pixels }
        let top = max(r, g, b)
        func scale(_ v: UInt8, _ c: Double) -> UInt8 { UInt8(min(255, Double(v) * top / max(c, 1))) }
        return pixels.map { RGB(scale($0.r, r), scale($0.g, g), scale($0.b, b)) }
    }

    /// `topWhite` is the share of white in the top third, when the pixels came in rows.
    static func detect(pixels: [RGB], stripes: Double, topWhite: Double? = nil) -> FurLook {
        guard !pixels.isEmpty else { return FurLook(pattern: .solid, main: RGB(hex: 0xB0A89E)) }
        let pixels = removingCoolCast(pixels)
        let clusters = kMeans(pixels, k: 4).filter { $0.share >= 0.06 }
        let whites = clusters.filter { $0.color.isWhitish }
        // Bright, saturated colour is the coat; grey-brown blends of coat and white are not.
        let nonWhite = clusters.filter { !$0.color.isWhitish }
        let unblended = whites.isEmpty ? nonWhite : nonWhite.filter { !$0.color.isPale }
        let colored = (unblended.isEmpty ? nonWhite : unblended)
            .sorted { $0.share * (0.5 + $0.color.saturation) > $1.share * (0.5 + $1.color.saturation) }
        let whiteShare = whites.reduce(0) { $0 + $1.share }
        if ProcessInfo.processInfo.environment["ANIPLAN_FURDEBUG"] != nil {
            for c in clusters { FileHandle.standardError.write("cluster \(c.color.r),\(c.color.g),\(c.color.b) share \(c.share) lum \(c.color.luminance) sat \(c.color.saturation) hue \(c.color.hue)\n".data(using: .utf8)!) }
            FileHandle.standardError.write("stripes \(stripes) topWhite \(topWhite ?? -1)\n".data(using: .utf8)!)
        }
        let white = whites.max { $0.share < $1.share }?.color.mixed(with: white, 0.3) ?? white

        if colored.isEmpty { return FurLook(pattern: .solid, main: white) }
        // Calico: white plus an orange and a dark patch colour.
        if whiteShare >= 0.18,
           let orange = colored.first(where: { $0.color.isOrangeish }),
           let dark = colored.first(where: { $0.color.luminance < 0.3 && !$0.color.isOrangeish && $0.share >= 0.1 }) {
            return FurLook(pattern: .patched, main: white, accent: tone(orange.color), accent2: tone(dark.color))
        }
        // Mostly white with one other colour in patches, unless the white is all underneath
        // (a coloured head and back over a white chest: a close-up of a bicolor pet).
        let colouredTop = (topWhite ?? 1) < 0.35
        if whiteShare >= 0.5, !colouredTop {
            return FurLook(pattern: .patched, main: white, accent: tone(colored[0].color))
        }
        let whiteChest = whiteShare >= 0.1
        // Tabby: two shades of the same colour, finely mixed.
        if colored.count >= 2 {
            let a = colored[0].color
            let partner = colored.dropFirst().first(where: { cluster in
                let b = cluster.color
                let sameHue = min(abs(a.hue - b.hue), 360 - abs(a.hue - b.hue)) < 35
                    || (a.saturation < 0.25 && b.saturation < 0.25)
                return sameHue && abs(a.luminance - b.luminance) > 0.12 && cluster.share >= 0.12
            })
            if let b = partner?.color, stripes > 0.05 {
                let (light, dark) = a.luminance > b.luminance ? (a, b) : (b, a)
                return FurLook(pattern: .tabby, main: tone(light), accent: tone(dark).darker(0.1), whiteChest: whiteChest)
            }
        }
        return FurLook(pattern: whiteChest ? .bicolor : .solid, main: tone(colored[0].color))
    }

    /// Photos are darker and greyer than pixel art; brighten a little so the sprite reads.
    static func tone(_ c: RGB) -> RGB {
        if c.luminance < 0.3 {
            // Black fur picks up blue or brown from the light; keep it near neutral.
            let grey = UInt8(min(255, c.luminance * 255))
            return c.mixed(with: RGB(grey, grey, grey), 0.6).lighter(c.luminance < 0.12 ? 0.12 : 0.04)
        }
        if c.isOrangeish {
            // Ginger fur photographs dull and brown; the pixel pet reads better a little brighter.
            let grey = UInt8(min(255, c.luminance * 255))
            return c.mixed(with: RGB(grey, grey, grey), -0.6).lighter(0.08)
        }
        return c.mixed(with: RGB(255, 255, 255), 0.06)
    }

    /// Average brightness change between horizontal neighbours: high for striped fur.
    static func stripiness(_ pixels: [RGB], width: Int) -> Double {
        guard width > 1, pixels.count > width else { return 0 }
        var total = 0.0, n = 0
        for i in 1..<pixels.count where i % width != 0 {
            total += abs(pixels[i].luminance - pixels[i - 1].luminance); n += 1
        }
        return n == 0 ? 0 : total / Double(n)
    }

    struct Cluster { var color: RGB; var share: Double }

    /// Plain k-means with farthest-point seeding, so the same photo always gives the same answer.
    static func kMeans(_ pixels: [RGB], k: Int, rounds: Int = 12) -> [Cluster] {
        let step = max(1, pixels.count / 4000)
        let sample = stride(from: 0, to: pixels.count, by: step).map { pixels[$0] }
        var centers = [sample[sample.count / 2]]
        while centers.count < k {
            guard let far = sample.max(by: { a, b in
                centers.map { a.distance2($0) }.min()! < centers.map { b.distance2($0) }.min()!
            }), centers.map({ far.distance2($0) }).min()! > 100 else { break }
            centers.append(far)
        }
        var counts = [Int](repeating: 0, count: centers.count)
        for _ in 0..<rounds {
            var sums = [(Double, Double, Double)](repeating: (0, 0, 0), count: centers.count)
            counts = [Int](repeating: 0, count: centers.count)
            for p in sample {
                let i = centers.indices.min { p.distance2(centers[$0]) < p.distance2(centers[$1]) }!
                sums[i].0 += Double(p.r); sums[i].1 += Double(p.g); sums[i].2 += Double(p.b); counts[i] += 1
            }
            for i in centers.indices where counts[i] > 0 {
                let n = Double(counts[i])
                centers[i] = RGB(UInt8((sums[i].0 / n).rounded()), UInt8((sums[i].1 / n).rounded()),
                                 UInt8((sums[i].2 / n).rounded()))
            }
        }
        return centers.indices.map { Cluster(color: centers[$0], share: Double(counts[$0]) / Double(sample.count)) }
    }
}

/// Paints the pixel pet's frames (palette letters) in a photo pet's colours.
public enum SpritePainter {
    /// Pixel art palette letters: K outline and eyes, W eye shine, O fur, D fur shading,
    /// C chest/muzzle/paws, P pink (nose, ears, tongue), B blush, Y raincoat, R raincoat shade,
    /// "." empty.
    /// Returns RGBA bytes, `grid[0].count` wide, top row first; empty cells are transparent.
    public static func paint(_ grid: [[Character]], look: FurLook, dog: Bool) -> [UInt8] {
        let h = grid.count, w = grid.first?.count ?? 0
        var out = [UInt8](repeating: 0, count: w * h * 4)
        let dark = look.main.luminance < 0.3
        let outline = dark ? RGB(hex: 0x111114) : RGB(hex: 0x2B2B2B)
        let eye = dog ? RGB(hex: 0xC8955A) : RGB(hex: 0xE6CF52)
        let chest = look.whiteChest ? FurLook.white : look.main.lighter(dark ? 0.12 : 0.3)
        func at(_ x: Int, _ y: Int) -> Character {
            x >= 0 && y >= 0 && x < w && y < h ? grid[y][x] : "."
        }
        // The figure's top and bottom rows; eyes sit in the upper part.
        let rows = grid.indices.filter { grid[$0].contains { $0 != "." } }
        let top = rows.first ?? 0, bottom = rows.last ?? h - 1
        /// Eyes and nose: dark pixels in the head, inside the fur, not part of a long line
        /// (outlines between legs and around the tail are lines).
        func isFeature(_ x: Int, _ y: Int) -> Bool {
            guard Double(y - top) < Double(bottom - top) * 0.55 else { return false }
            var lineNeighbours = 0
            for dy in -1...1 {
                for dx in -1...1 where dx != 0 || dy != 0 {
                    let c = at(x + dx, y + dy)
                    if c == "." { return false }
                    if c == "K", dx == 0 || dy == 0 { lineNeighbours += 1 }
                }
            }
            return lineNeighbours <= 1
        }
        for y in 0..<h {
            for x in 0..<w {
                let c: RGB
                switch grid[y][x] {
                case ".": continue
                case "K":
                    // Outline pixels touch the outside; the rest are eyes, nose and mouth,
                    // which would vanish into dark fur.
                    c = dark && isFeature(x, y) ? eye : outline
                case "W": c = RGB(255, 255, 255)
                case "O": c = fur(x, y, look)
                case "D": c = shade(x, y, look)
                case "C": c = chest
                case "P": c = RGB(hex: dog ? 0xF2849B : 0xF7A4B8)
                case "B": c = (dark ? look.main.lighter(0.25) : RGB(hex: 0xFBC6D0))
                case "Y": c = coatYellow
                case "R": c = coatShade
                default: c = look.main
                }
                let i = (y * w + x) * 4
                out[i] = c.r; out[i + 1] = c.g; out[i + 2] = c.b; out[i + 3] = 255
            }
        }
        return out
    }

    /// The rain-day raincoat (the `-coat` strips), the same yellow whatever the fur.
    public static let coatYellow = RGB(hex: 0xF6CE4E)
    public static let coatShade = RGB(hex: 0xD49A26)

    /// Main fur, with the pattern laid over it. Patterns are fixed to the frame, so they
    /// stay put on the body as the legs move.
    static func fur(_ x: Int, _ y: Int, _ look: FurLook) -> RGB {
        switch look.pattern {
        case .solid, .bicolor: return look.main
        case .tabby:
            // Slanted stripes, two pixels apart.
            return (x + y / 3) % 3 == 0 ? look.accent : look.main
        case .patched:
            switch patch(x, y) {
            case 0: return look.accent
            case 1 where look.accent2 != look.accent: return look.accent2
            default: return look.main
            }
        }
    }

    static func shade(_ x: Int, _ y: Int, _ look: FurLook) -> RGB {
        switch look.pattern {
        case .patched:
            let base = fur(x, y, look)
            return base == look.main ? look.main.darker(0.12) : base.darker(0.15)
        case .tabby: return look.accent.darker(0.1)
        default: return look.main.darker(look.main.luminance < 0.3 ? 0.25 : 0.18)
        }
    }

    /// Rounded blotches several pixels across: 0 and 1 are the two patch colours, 2 the base.
    static func patch(_ x: Int, _ y: Int) -> Int {
        let n = noise(Double(x) / 7, Double(y) / 6)
        return n < 0.33 ? 0 : n > 0.72 ? 1 : 2
    }

    /// Smooth value noise in 0...1, the same for the same point every time.
    static func noise(_ x: Double, _ y: Double) -> Double {
        func lattice(_ i: Int, _ j: Int) -> Double {
            var v = UInt32(truncatingIfNeeded: i &* 73_856_093 ^ j &* 19_349_663 ^ 0x2545F491)
            v ^= v >> 13; v = v &* 0x5bd1e995; v ^= v >> 15
            return Double(v % 1000) / 999
        }
        let i = Int(x.rounded(.down)), j = Int(y.rounded(.down))
        func smooth(_ t: Double) -> Double { t * t * (3 - 2 * t) }
        let fx = smooth(x - Double(i)), fy = smooth(y - Double(j))
        let top = lattice(i, j) + (lattice(i + 1, j) - lattice(i, j)) * fx
        let bottom = lattice(i, j + 1) + (lattice(i + 1, j + 1) - lattice(i, j + 1)) * fx
        return top + (bottom - top) * fy
    }
}

/// What is kept of a photo pet: which pixel pet to draw and its coat.
public struct PhotoPetLook: Codable, Equatable, Sendable {
    public var kind: PetKind
    public var fur: FurLook
    /// Ears and fur length. Looks saved before this existed read as the standard build.
    public var build: PetBuild

    public init(kind: PetKind, fur: FurLook, build: PetBuild = .standard) {
        self.kind = kind
        self.fur = fur
        self.build = build
    }

    enum CodingKeys: String, CodingKey { case kind, fur, build }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(PetKind.self, forKey: .kind)
        fur = try c.decode(FurLook.self, forKey: .fur)
        build = try c.decodeIfPresent(PetBuild.self, forKey: .build) ?? .standard
    }
}
