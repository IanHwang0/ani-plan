#!/usr/bin/env swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct RGBA {
    let r: CGFloat
    let g: CGFloat
    let b: CGFloat
    let a: CGFloat

    init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.r = CGFloat((hex >> 16) & 0xFF) / 255.0
        self.g = CGFloat((hex >> 8) & 0xFF) / 255.0
        self.b = CGFloat(hex & 0xFF) / 255.0
        self.a = alpha
    }
}

// White Munchkin cat 48x48 palette (matches make-placeholder-sprites.swift style with subtle 48px depth)
let catPalette: [Character: RGBA] = [
    "K": RGBA(hex: 0x2B2B2B), // 1px dark outline & eyes
    "E": RGBA(hex: 0x4E4460), // subtle dark violet lower-eye tint
    "W": RGBA(hex: 0xFFFFFF), // crisp eye highlight
    "O": RGBA(hex: 0xFAF8F6), // snow-white Munchkin fur
    "D": RGBA(hex: 0xE2DCE8), // soft cool-lavender shading & far legs
    "S": RGBA(hex: 0xC8BED6), // deeper cool-lavender accent (two-tone tail & deep shadow)
    "C": RGBA(hex: 0xFFFFFF), // brightest white chest tufts, muzzle, paws, tail tip
    "P": RGBA(hex: 0xF7A4B8), // soft pink inner ears, nose, paw pads
    "B": RGBA(hex: 0xFBC6D0), // pastel pink cheek blush
    "L": RGBA(hex: 0x3A3A3A), // ledge bar in hang.png
]

let frameSize = 48
typealias Grid = [[Character]]

func makeEmptyGrid() -> Grid {
    Array(repeating: Array(repeating: ".", count: frameSize), count: frameSize)
}

func parseGrid(_ lines: [String], name: String) -> Grid {
    precondition(lines.count == frameSize, "\(name): expected \(frameSize) rows, got \(lines.count)")
    var grid: Grid = []
    for (idx, line) in lines.enumerated() {
        let chars = Array(line)
        precondition(chars.count == frameSize, "\(name) row \(idx): expected \(frameSize) cols, got \(chars.count)")
        grid.append(chars)
    }
    return grid
}

func stamp(_ base: inout Grid, x: Int, y: Int, _ pattern: [String]) {
    for (dy, row) in pattern.enumerated() {
        let py = y + dy
        guard py >= 0 && py < frameSize else { continue }
        for (dx, ch) in row.enumerated() {
            let px = x + dx
            guard px >= 0 && px < frameSize else { continue }
            if ch != " " {
                base[py][px] = ch
            }
        }
    }
}

func renderStrip(frames: [Grid], palette: [Character: RGBA], to url: URL) throws {
    let width = frameSize * frames.count
    let height = frameSize

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else {
        fatalError("Failed to create CGContext for \(url.path)")
    }

    ctx.setShouldAntialias(false)
    ctx.interpolationQuality = .none
    ctx.clear(CGRect(x: 0, y: 0, width: width, height: height))

    for (frameIndex, grid) in frames.enumerated() {
        let offsetX = frameIndex * frameSize
        for y in 0..<frameSize {
            for x in 0..<frameSize {
                let ch = grid[y][x]
                guard ch != ".", let color = palette[ch] else { continue }
                ctx.setFillColor(red: color.r, green: color.g, blue: color.b, alpha: color.a)
                // Flip Y so y=0 is top and y=47 is bottom
                ctx.fill(CGRect(x: offsetX + x, y: (height - 1) - y, width: 1, height: 1))
            }
        }
    }

    guard let cgImage = ctx.makeImage() else {
        fatalError("Failed to create CGImage for \(url.path)")
    }

    try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(),
        withIntermediateDirectories: true
    )

    guard let dest = CGImageDestinationCreateWithURL(
        url as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        fatalError("Failed to create PNG destination for \(url.path)")
    }

    CGImageDestinationAddImage(dest, cgImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        fatalError("Failed to write PNG to \(url.path)")
    }
}

// ============================================================================
// 1. SIT (48x48) - Sitting facing left, cheek & chest tufts, two-tone tail curled around feet
// ============================================================================

func makeSitFrame() -> Grid {
    parseGrid([
        "................................................", // 0
        "................................................", // 1
        "................................................", // 2
        "................................................", // 3
        "................................................", // 4
        "...........KK.............KK....................", // 5
        "..........KOPK...........KPOK...................", // 6
        ".........KOOPPK.........KPPOOK..................", // 7
        "........KOOOPPPK.......KPPPOOOK.................", // 8
        "........KOOOPPPK.......KPPPOOOK.................", // 9
        ".......KOOOOOPOKKKKKKKKOPOOOOOK.................", // 10
        ".......KOOOOOOOOOOOOOOOOOOOOOOOK................", // 11
        "......KOOOOOOOOOOOOOOOOOOOOOOOOOK...............", // 12
        ".....KOOOOOOOOOOOOOOOOOOOOOOOOOOOK..............", // 13
        ".....KOOOOOOOOOOOOOOOOOOOOOOOOOOOK..............", // 14
        "....KOOOOOOWKKOOOOOOOOOWKKOOOOOOOOK.............", // 15
        "....KOOOOOOKKKOOOOOOOOOKKKOOOOOOOOK.............", // 16
        "....KOOOOOOKKKOOOOOOOOOKKKOOOOOOOOK.............", // 17
        "...KOOOOOOOKEKOOOOOOOOOKEKOOOOOOOOOK............", // 18
        "..KOOOOOOOOOOOOOPPCOOOOOOOOOOOOOOOOOK...........", // 19
        ".KOOOBBBOOOOOOOCCCCOOOOOOBBBOOOOOOOOK...........", // 20
        "..KOOOBBBOOOOOKCCCKOOOOOOBBBOOOOOOOK............", // 21
        ".KOOOOOOOOOOOOOKKKOOOOOOOOOOOOOOOOOK............", // 22
        "..KKOOOOOOOOOOOCCCCOOOOOOOOOOOOOODK.............", // 23
        "....KDOOOOOOOOOOOOOOOOOOOOOOOOODDK..............", // 24
        ".....KKDDOOOOOOOOOOOOOOOOOOOODDDKK..............", // 25
        ".......KKDDDOOOCCCCCCCCOOOOOODDDKK..............", // 26
        "........KOOOOOCCCCCCCCCCOOOOOOOOOOK.............", // 27
        ".......KOOOOOCCCCCCCCCCCCOOOOOOOOOOK............", // 28
        "......KOOOOOOCCCCCCCCCCCCOOOOOOOOOOOK...........", // 29
        ".......KOOOOCCCCCCCCCCCCCCOOOOOOOOOOOK..........", // 30
        "......KOOOOOCCCCCCCCCCCCCCOOOOOOOOOOOOK.........", // 31
        ".......KKOOOCCCCCCCCCCCCCCOOOOOOOOOOOOOK........", // 32
        "........KOOOCCCCCCCCCCCCCCOOOOOOOODDOOOK........", // 33
        "........KOOOCCCCCCCCCCCCCOOOOOOOODDDDOOK........", // 34
        ".........KOOCCCCCCCCCCCCOOOOOOOODDDDDDOOK.......", // 35
        ".........KDOOCCCCCCCCCCOOOOOOOOODDDDDDOOK.......", // 36
        ".........KDOOCCCCCCCCCOOOOOOOOOODDDDDDOOK.......", // 37
        "..........KDOOCCCCCCCOOOOOOOOOOODDDDDDOOKK......", // 38
        "..........KDDKCCCKCCCOOOOOOODDDDDDDDDOOKOK......", // 39
        ".........KDDDKCCCKCCCKOOOOODDDDDDDDDDOKOOOK.....", // 40
        ".........KDDDKCCCKCCCKOOOODDDDDDDDOKKOOOOOOK....", // 41
        ".........KDDDKCCCKCCCKKKOODDDDDDKKOOOOOOOOOK....", // 42
        ".........KDDDKCCCKCCCCCKKKKKKKKOOOCCCOODDDK.....", // 43
        ".........KDDDKCCCKCCCCCKOCCCCCCCCCCCOODDSDK.....", // 44
        "..........KDDKCCCKCCCCCKCCCCCCCCCCOOODDSDK......", // 45
        "..........KKK.KCCKCCCCCKDDDDDDDDDDDDDSSKK.......", // 46
        "..............KKKKKKKKKKKKKKKKKKKKKKKKK.........", // 47
    ], name: "pixel48_sit")
}

// ============================================================================
// 2. HANG (48x48) - Both front paws gripping ON TOP of 2px #3A3A3A ledge at y=6..7
// ============================================================================

func makeHangFrame() -> Grid {
    parseGrid([
        "................................................", // 0
        "................................................", // 1
        "..........KKKKK..................KKKKK..........", // 2
        ".........KCCCCCK................KCCCCCK.........", // 3
        "........KCCCCCCCK..............KCCCCCCCK........", // 4
        "........KCCKCKCCK..............KCCKCKCCK........", // 5
        "LLLLLLLLKCCKCKCCKLLLLLLLLLLLLLLKCCKCKCCKLLLLLLLL", // 6
        "LLLLLLLLKOOKCKOOKLLLLLLLLLLLLLLKOOKCKOOKLLLLLLLL", // 7
        ".........KKOOOKK................KKOOOKK.........", // 8
        "..........KOOOKKK..............KKKOOOK..........", // 9
        "..........KOOKOPK..............KPOKOOK..........", // 10
        "..........KOKOOPPK..KKKKKKKK..KPPOOKOK..........", // 11
        ".........KOOOOOOOKKOOOOOOOOOOKKOOOOOOOK.........", // 12
        "........KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK........", // 13
        ".......KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK.......", // 14
        ".......KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK.......", // 15
        "......KOOOOOOWKKOOOOOOOOOOOOOOWKKOOOOOOOOK......", // 16
        "......KOOOOOOKKKOOOOOOOOOOOOOOKKKOOOOOOOOK......", // 17
        "......KOOOOOOKKKOOOOOOOOOOOOOOKKKOOOOOOOOK......", // 18
        ".....KOOOOOOOKEKOOOOOOOOOOOOOOKEKOOOOOOOOOK.....", // 19
        "....KOOOOOOOOOOOOOOOOOPPCOOOOOOOOOOOOOOOOOOK....", // 20
        "...KOOOBBBOOOOOOOOOOOCCCCOOOOOOOOOOBBBOOOOOK....", // 21
        "....KOOOBBBOOOOOOOOOKCCCKOOOOOOOOOBBBOOOOOOK....", // 22
        "...KOOOOOOOOOOOOOOOOOKKKOOOOOOOOOOOOOOOOOOOK....", // 23
        "....KKOOOOOOOOOOOOOOCCCCCCOOOOOOOOOOOOOOOOK.....", // 24
        "......KDOOOOOOOOOOOOOCCCCOOOOOOOOOOOOOOODK......", // 25
        ".......KKDDOOOOOOOOOOOOOOOOOOOOOOOOOOOODDKK.....", // 26
        ".........KKDDOOOOCCCCCCCCCCCCCCOOOODDKK.........", // 27
        "..........KOOOOOOCCCCCCCCCCCCCCOOOOOOK..........", // 28
        ".........KOOOOOOCCCCCCCCCCCCCCCCOOOOOOK.........", // 29
        "..........KOOOOOCCCCCCCCCCCCCCCCOOOOOK..........", // 30
        "..........KOOOOOCCCCCCCCCCCCCCCCOOOOOK..........", // 31
        "..........KOOOOOCCCCCCCCCCCCCCCCOOOOOK..........", // 32
        "..........KDOOOOCCCCCCCCCCCCCCCCOOOODK..........", // 33
        "..........KDOOOOCCCCCCCCCCCCCCCCOOOODK..........", // 34
        "...........KDOOOCCCCCCCCCCCCCCCCOOODKKK.........", // 35
        "...........KDDDOOCCCCCCCCCCCCCCOOODKOOOK........", // 36
        "............KDDDOOOOOOOOOOOOOOOODDKDOOOK........", // 37
        "............KOOOKKKKKKKKKKKKKKKOOOKDOOOK........", // 38
        "............KCCCK.............KCCCKDSOOK........", // 39
        "............KCPCK.............KCPCKDSOOK........", // 40
        "............KCCCK.............KCCCKDOOOK........", // 41
        "............KCCCK.............KCCCKKOOOK........", // 42
        ".............KKK...............KKK.KCCOK........", // 43
        "...................................KCCK.........", // 44
        "....................................KK..........", // 45
        "................................................", // 46
        "................................................", // 47
    ], name: "pixel48_hang")
}

// ============================================================================
// 3. SLEEP (48x48) - Curled up asleep in loaf/donut shape, eyes closed, wrapped tail
// ============================================================================

func makeSleepFrame() -> Grid {
    parseGrid([
        "................................................", // 0
        "................................................", // 1
        "................................................", // 2
        "................................................", // 3
        "................................................", // 4
        "................................................", // 5
        "................................................", // 6
        "................................................", // 7
        "................................................", // 8
        "................................................", // 9
        "................................................", // 10
        "................................................", // 11
        "................................................", // 12
        "................................................", // 13
        "................................................", // 14
        "................................................", // 15
        "................................................", // 16
        "................................................", // 17
        "................................................", // 18
        "..........KK.........KK.........................", // 19
        ".........KOPK.......KPOK........................", // 20
        "........KOOPPKKKKKKKPPOOKKKKKKKK................", // 21
        ".......KOOOOOOOOOOOOOOOOOOOOOOOOOKK.............", // 22
        "......KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOKK..........", // 23
        ".....KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK........", // 24
        "....KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK.......", // 25
        "....KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK......", // 26
        "...KOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOK.....", // 27
        "...KOOOOOOOOOOOOOOOOOOOOOODDOOOOOOOOOOOOOOK.....", // 28
        "..KOOOOOKOOOKOOOKOOOKOOOOODDDDOOOOOOOOOOOOOK....", // 29
        ".KOOOOOOOKKKOOOOOKKKOOOOOOODDDDOOOOOOOOOOOOK....", // 30
        "..KOOOBBBOOOOPPCOOBBBOOOOOOODDDDOOOOOOOOOOOOK...", // 31
        ".KOOOOBBBOOOCCCCOOBBBOOOOOOOODDDDDOOODDOOOOOOK..", // 32
        "..KKOOOOOOOOCCCCOOOOOOOOOOOOOODDDDDDODDDOOOOOK..", // 33
        "...KOOOOOOOOOOOOOODDOOOOOOOOOOODDDDDDDDDOOOOOK..", // 34
        "...KDOOOOOOCCCCCCDDDOOOOOOOOOOOODDDKKKOOOOOOOK..", // 35
        "....KDOOOOKCCCCCCCCKOOOOOOOOOOOOODKKCCCKOOOOOK..", // 36
        "....KDOOOKCCCCCCCCCKOOOOOOOOOOOODKKCCCCCKOOOOK..", // 37
        ".....KDOOKCCCCCCCCCKOOOOOOOOOOOKKCCCCCCCKOOODK..", // 38
        ".....KDDKCCCCCCCCCCKOOOOOOOOOOKCCCCCCCCCKOODDK..", // 39
        "......KDDKCCCCCCCCCCKKKKKKKKKKCCCCCCCCCCKOODK...", // 40
        "......KDDDKCCCCCCCCCCCCCCCCCCCCCCCCCCCOOODDSK...", // 41
        ".......KDDDKKCCCCCCCCCCCCCCCCCCCCCCCCOOODDSK....", // 42
        "........KDDDDKKCCCCCCCCCCCCCCCCCCCOOOODDDSSK....", // 43
        ".........KDDDDDDKKKKKKKKKKKKKKKDDDDDDDDDSSK.....", // 44
        "..........KKDDDDDDDDDDDDDDDDDDDDDDDDDDDSSK......", // 45
        "............KKDDDDDDDDDDDDDDDDDDDDDDDDKKK.......", // 46
        "..............KKKKKKKKKKKKKKKKKKKKKKKK..........", // 47
    ], name: "pixel48_sleep")
}

// ============================================================================
// 4. WALK (384x48 = 8 frames) - Real 4-legged lateral-sequence walk facing LEFT
//    Sequence: LH (near hind) -> LF (near fore) -> RH (far hind) -> RF (far fore)
// ============================================================================

func walkBodyPattern() -> [String] {
    // 41 cols wide x 29 rows tall, stamped at x = 1, y = 11 + bob (belly bottom at y = 39 + bob)
    [
        "      KK      KK                         ", // 0  (y=11)
        "     KOPK    KPOK                        ", // 1  (y=12)
        "    KOOPPK  KPPOOK                       ", // 2  (y=13)
        "    KOOOPPKKPPOOOK                       ", // 3  (y=14)
        "   KOOOOOOKKOOOOOOK                      ", // 4  (y=15)
        "  KOOOOOOOOOOOOOOOOOK                    ", // 5  (y=16)
        "  KOOOOOOOOOOOOOOOOOOK                   ", // 6  (y=17)
        " KOOOOWKKOOOOOWKKOOOOOK                  ", // 7  (y=18)
        " KOOOOKKKOOOOOKKKOOOOOK                  ", // 8  (y=19)
        " KOOOOKKKOOOOOKKKOOOOOK                  ", // 9  (y=20)
        " KOOOOKEKOOOOOKEKOOOOOOK                 ", // 10 (y=21)
        "KOOOOOOOOPPCOOOOOOOOOOOOK                ", // 11 (y=22)
        "KOBBBOOOCCCCOOBBBOOOOOOOOK               ", // 12 (y=23)
        " KOBBBOOCKCCCOBBBOOOOOOOK                ", // 13 (y=24)
        "KOOOOOOOCCKCCOOOOOOOOOOOOK               ", // 14 (y=25)
        " KKOOOOOOCCCOOOOOOOOOOODK                ", // 15 (y=26)
        "   KDOOOOOOOOOOOOOOOOOODKKKKKKKKKKKK     ", // 16 (y=27)
        "    KKDDOOOOOOOOOOOOOOODKOOOOOOOOOOOKK   ", // 17 (y=28)
        "      KOOOOCCCCCCCCOOOOOKOOOOOOOOOOOOOK  ", // 18 (y=29)
        "     KOOOOCCCCCCCCCCOOOOOOOOOOOOOOOOOOOK ", // 19 (y=30)
        "      KOOOCCCCCCCCCCOOOOOOOOOOOOOOOOOOOOK", // 20 (y=31)
        "     KOOOOCCCCCCCCCCOOOOOOOOOOOOOOOOOOOOK", // 21 (y=32)
        "      KKOOCCCCCCCCCCOOOOOOOOOOOOOODDOOOOK", // 22 (y=33)
        "       KOOCCCCCCCCCCOOOOOOOOOOOOODDDDOOOK", // 23 (y=34)
        "       KOOCCCCCCCCCCOOOOOOOOOOOODDDDDDOOK", // 24 (y=35)
        "        KOOCCCCCCCCCOOOOOOOOOOODDDDDDDOOK", // 25 (y=36)
        "        KDOOCCCCCCCOOOOOOOOOOODDDDDDDDOK ", // 26 (y=37)
        "         KDDCCCCCCCCDDDDDDDDDDDDDDDDDDK  ", // 27 (y=38)
        "          KKKKKKKKKKKKKKKKKKKKKKKKKKKK   ", // 28 (y=39)
    ]
}

func walkTailPattern(sway: Int) -> [String] {
    // Plush two-tone tail (bright white C tip, snow-white O top, soft lavender D/S underside)
    // Stamped at x = 34, y = 16 + bob; base firmly joins rump at x = 37..40, y = 28..32
    switch sway {
    case -2:
        return [
            "  KKKK       ",
            " KCCCCK      ",
            "KCCCCOOK     ",
            "KCCOOOOK     ",
            "KOOOOOOK     ",
            " KOOODOK     ",
            " KDOODOK     ",
            "  KDSDOOK    ",
            "  KDSDOOK    ",
            "   KDSDOOK   ",
            "   KDSOOOK   ",
            "    KDOOOK   ",
            "     KOOOK   ",
            "      KKK    ",
        ]
    case -1:
        return [
            "    KKKK     ",
            "   KCCCCK    ",
            "  KCCCCOOK   ",
            "  KCCOOOOK   ",
            "  KOOOOOOK   ",
            "  KOOODOK    ",
            "  KDOODOK    ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSOOOK   ",
            "    KDOOOK   ",
            "     KOOOK   ",
            "      KKK    ",
        ]
    case 1:
        return [
            "       KKKK  ",
            "      KCCCCK ",
            "     KCCCCOOK",
            "     KCCOOOOK",
            "    KOOOOOOK ",
            "    KOOODOK  ",
            "    KDOODOK  ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSOOOK   ",
            "    KDOOOK   ",
            "     KOOOK   ",
            "      KKK    ",
        ]
    case 2:
        return [
            "        KKKK ",
            "       KCCCCK",
            "      KCCCCOK",
            "     KCCOOOOK",
            "     KOOOOOK ",
            "    KOOODOK  ",
            "    KDOODOK  ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSOOOK   ",
            "    KDOOOK   ",
            "     KOOOK   ",
            "      KKK    ",
        ]
    default: // 0
        return [
            "     KKKK    ",
            "    KCCCCK   ",
            "    KCCCOOK  ",
            "   KCCOOOOK  ",
            "   KOOOOOOK  ",
            "   KOOODOK   ",
            "   KDOODOK   ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSDOOK   ",
            "   KDSOOOK   ",
            "    KDOOOK   ",
            "     KOOOK   ",
            "      KKK    ",
        ]
    }
}

func stampWalkLeg(_ g: inout Grid, anchorX: Int, bob: Int, phase: Int, isFar: Bool) {
    // 8-phase lateral-sequence Munchkin leg.
    // Anchor is at the shoulder/hip joint; top of pattern sits at y = 37 + bob.
    // Stance (phases 0..4): foot stays planted on baseline y = 47 (lengthens by 1px when bob = -1).
    // Swing  (phases 5..7): foot lifts clearly off baseline (y = 45, 44, 45).
    let raw: [String]
    switch phase {
    case 0: // Contact: reaching far forward, planted on y=47
        if bob == -1 {
            raw = [
                "     OOOO    ",
                "    KOOOK    ",
                "   KOOOK     ",
                "  KOOOK      ",
                " KCCCK       ",
                " KCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                " KKKK        ",
            ]
        } else {
            raw = [
                "     OOOO    ",
                "    KOOOK    ",
                "   KOOOK     ",
                "  KCCCK      ",
                " KCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                "KCCCCK       ",
                " KKKK        ",
            ]
        }
    case 1: // Early stance: slightly forward, planted on y=47
        if bob == -1 {
            raw = [
                "     OOOO    ",
                "    KOOOK    ",
                "    KOOOK    ",
                "   KOOOK     ",
                "   KCCCK     ",
                "  KCCCK      ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "   KKKK      ",
            ]
        } else {
            raw = [
                "     OOOO    ",
                "    KOOOK    ",
                "   KOOOK     ",
                "   KCCCK     ",
                "  KCCCK      ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "  KCCCCK     ",
                "   KKKK      ",
            ]
        }
    case 2: // Mid-stance / Passing: straight vertical under hip/shoulder, planted on y=47
        if bob == -1 {
            raw = [
                "     OOOO    ",
                "    KOOOOK   ",
                "    KOOOOK   ",
                "    KOOOK    ",
                "    KCCCK    ",
                "    KCCCK    ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "     KKKK    ",
            ]
        } else {
            raw = [
                "     OOOO    ",
                "    KOOOOK   ",
                "    KOOOK    ",
                "    KCCCK    ",
                "    KCCCK    ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "    KCCCCK   ",
                "     KKKK    ",
            ]
        }
    case 3: // Late stance: angled slightly back, planted on y=47
        if bob == -1 {
            raw = [
                "     OOOO    ",
                "     KOOOK   ",
                "     KOOOK   ",
                "      KOOOK  ",
                "      KCCCK  ",
                "      KCCCK  ",
                "      KCCCCK ",
                "      KCCCCK ",
                "      KCCCCK ",
                "      KCCCCK ",
                "       KKKK  ",
            ]
        } else {
            raw = [
                "     OOOO    ",
                "     KOOOK   ",
                "      KOOOK  ",
                "      KCCCK  ",
                "      KCCCK  ",
                "      KCCCCK ",
                "      KCCCCK ",
                "      KCCCCK ",
                "      KCCCCK ",
                "       KKKK  ",
            ]
        }
    case 4: // Push-off: stretched back, toe still planted on y=47
        if bob == -1 {
            raw = [
                "     OOOO    ",
                "     KOOOK   ",
                "      KOOOK  ",
                "       KOOOK ",
                "       KCCCK ",
                "       KCCCK ",
                "        KCCCK",
                "        KCCCK",
                "        KCCCK",
                "        KCCCK",
                "         KKKK",
            ]
        } else {
            raw = [
                "     OOOO    ",
                "     KOOOK   ",
                "      KOOOK  ",
                "       KCCCK ",
                "       KCCCK ",
                "        KCCCK",
                "        KCCCK",
                "        KCCCK",
                "        KCCCK",
                "         KKKK",
            ]
        }
    case 5: // Lift: off ground behind (bottom y=45)
        raw = [
            "     OOOO    ",
            "     KOOOK   ",
            "      KOOOK  ",
            "       KCCCK ",
            "       KCCCCK",
            "       KCCCCK",
            "        KCCK ",
            "         KK  ",
        ]
    case 6: // Mid-swing: bent forward & tucked high (bottom y=44)
        raw = [
            "     OOOO    ",
            "    KOOOK    ",
            "   KOOOK     ",
            "   KCCCK     ",
            "   KCCCCK    ",
            "   KCCCCK    ",
            "    KKKK     ",
        ]
    default: // Phase 7: Reach forward, lifted just above ground (bottom y=45)
        raw = [
            "     OOOO    ",
            "    KOOOK    ",
            "   KOOOK     ",
            "  KCCCK      ",
            " KCCCCK      ",
            "KCCCCK       ",
            "KCCCCK       ",
            " KKKK        ",
        ]
    }

    // Far legs are shaded lavender D (with subtle S lower shadow), drawn behind the belly outline.
    // Near legs keep snow-white O and bright white C paws in front of the belly outline.
    let pattern: [String] = isFar
        ? raw.enumerated().map { idx, row in
            row
                .replacingOccurrences(of: "O", with: "D")
                .replacingOccurrences(of: "C", with: idx >= raw.count - 3 ? "S" : "D")
        }
        : raw

    // Center of column 6 in pattern aligns with anchorX
    stamp(&g, x: anchorX - 6, y: 37 + bob, pattern)
}

func makeWalkFrames() -> [Grid] {
    // 8-frame lateral-sequence walk: LH -> LF -> RH -> RF
    // Passing frames at f=0 and f=4 get a 1px upward body bob (-1).
    // Contact frames at f=2 (LF contact) and f=6 (RF contact) sit at bob=0.
    let bobs     = [-1, 0, 0, 0, -1, 0, 0, 0]
    let tailSway = [0, 1, 2, 1, 0, -1, -2, -1]
    let body = walkBodyPattern()

    return (0..<8).map { f in
        let bob = bobs[f]
        let lhPhase = (f + 0) % 8 // Near Hind
        let lfPhase = (f + 6) % 8 // Near Fore (plants 2 frames after LH)
        let rhPhase = (f + 4) % 8 // Far Hind  (plants 2 frames after LF)
        let rfPhase = (f + 2) % 8 // Far Fore  (plants 2 frames after RH)

        var g = makeEmptyGrid()

        // 1. Plush two-tone tail behind rump
        stamp(&g, x: 34, y: 16 + bob, walkTailPattern(sway: tailSway[f]))

        // 2. Far legs (shaded D/S, behind body outline)
        stampWalkLeg(&g, anchorX: 13, bob: bob, phase: rfPhase, isFar: true)  // Far Fore (RF)
        stampWalkLeg(&g, anchorX: 30, bob: bob, phase: rhPhase, isFar: true)  // Far Hind (RH)

        // 3. Body & head (1px bob on passing frames)
        stamp(&g, x: 1, y: 11 + bob, body)

        // 4. Near legs (bright O/C, crisp outline in front of belly)
        stampWalkLeg(&g, anchorX: 16, bob: bob, phase: lfPhase, isFar: false) // Near Fore (LF)
        stampWalkLeg(&g, anchorX: 33, bob: bob, phase: lhPhase, isFar: false) // Near Hind (LH)

        return g
    }
}

// ============================================================================
// MAIN
// ============================================================================

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let outDir = root.appendingPathComponent("docs/concepts/pixel48")

do {
    try renderStrip(frames: [makeSitFrame()], palette: catPalette, to: outDir.appendingPathComponent("sit.png"))
    try renderStrip(frames: [makeHangFrame()], palette: catPalette, to: outDir.appendingPathComponent("hang.png"))
    try renderStrip(frames: [makeSleepFrame()], palette: catPalette, to: outDir.appendingPathComponent("sleep.png"))
    try renderStrip(frames: makeWalkFrames(), palette: catPalette, to: outDir.appendingPathComponent("walk.png"))
    print("Generated pixel48 concept sprites in \(outDir.path)")
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
