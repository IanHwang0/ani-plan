#!/usr/bin/env swift

import AppKit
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

// White Munchkin cat: pure fluffy white with soft lavender-cream shading & sakura pink accents
let catPalette: [Character: RGBA] = [
    "K": RGBA(hex: 0x2B2B2B), // 1px dark outline & eyes
    "W": RGBA(hex: 0xFFFFFF), // eye highlight
    "O": RGBA(hex: 0xFAF8F6), // fluffy snow-white Munchkin fur
    "D": RGBA(hex: 0xE2DCE8), // soft cool-lavender fur shading (no brown)
    "C": RGBA(hex: 0xFFFFFF), // brightest white chest, muzzle, paws
    "P": RGBA(hex: 0xF7A4B8), // soft pink inner ears, tiny nose, tongue
    "B": RGBA(hex: 0xFBC6D0), // pastel pink cheek blush
]

// Cream/white Shiba-like dog
let dogPalette: [Character: RGBA] = [
    "K": RGBA(hex: 0x2B2B2B), // 1px dark outline, eyes, nose
    "W": RGBA(hex: 0xFFFFFF), // eye highlight
    "O": RGBA(hex: 0xF2D8B3), // soft cream/shiba fur
    "D": RGBA(hex: 0xD7B382), // warm tan ear/back shading
    "C": RGBA(hex: 0xFFFBF2), // white cheeks, belly, muzzle, paws
    "P": RGBA(hex: 0xF2849B), // pink tongue & inner ears
    "B": RGBA(hex: 0xF7C2C7), // soft cheek blush
]

typealias Grid = [[Character]]

func parseGrid(_ lines: [String], name: String) -> Grid {
    precondition(lines.count == 32, "\(name): expected 32 rows, got \(lines.count)")
    var grid: Grid = []
    for (idx, line) in lines.enumerated() {
        let chars = Array(line)
        precondition(chars.count == 32, "\(name) row \(idx): expected 32 cols, got \(chars.count)")
        grid.append(chars)
    }
    return grid
}

func makeEmptyGrid() -> Grid {
    Array(repeating: Array(repeating: ".", count: 32), count: 32)
}

func stamp(_ base: inout Grid, x: Int, y: Int, _ pattern: [String]) {
    for (dy, row) in pattern.enumerated() {
        let py = y + dy
        guard py >= 0 && py < 32 else { continue }
        for (dx, ch) in row.enumerated() {
            let px = x + dx
            guard px >= 0 && px < 32 else { continue }
            if ch != " " {
                base[py][px] = ch
            }
        }
    }
}

func renderStrip(frames: [Grid], palette: [Character: RGBA], to url: URL) throws {
    let frameSize = 32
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
                // Flip Y so y=0 is top and y=31 is bottom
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
// WHITE MUNCHKIN CAT SPRITES (Fluffy white, short stubby legs, #2B2B2B outline)
// ============================================================================

func catPeekFrames() -> [Grid] {
    // Lying flat on belly, head UPRIGHT (eyes level, ears up), BOTH front paws stretched left.
    // Head & both paws sit inside x = 0..19 (visible area); body trails off x = 20..31.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "........KK......KK..............", // 8
        ".......KOPK....KPOK.............", // 9
        "......KOOPPKKKKPPOOK............", // 10
        "......KOOOOOOOOOOOOK............", // 11
        ".....KOOOOOOOOOOOOOOK...........", // 12
        ".....KOOOWKOOOOOWKOOK...........", // 13
        ".....KOOOKKOOOOOKKOOK...........", // 14
        ".....KOBBOOOPKOOOBBOK...........", // 15
        "......KOOOCCCCCDOOOOKKKKKKKK....", // 16
        ".......KKOOOOOODDOOOOOOOOOOOKKK.", // 17
        "....KKKK.KOOOOOODDOOOOOOOOOOOOKK", // 18
        "...KCCCCKKOOOOOODDOOOOOOOOOOOOKK", // 19
        "..KCCCCCKKOOOOOODDOOOOOOOOOOOOKK", // 20
        "..KCCCKKKCCKOOOODDOOOOOOOOOOOOKK", // 21
        "...KKKKCCCCKOOODDDDDDDDDDDDDDDKK", // 22
        "......KCCCCKOOODDDDDDDDDDDDDDDKK", // 23
        ".......KKKKKKKKKKKKKKKKKKKKKKKKK", // 24
        "................................", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_peek_1")

    var f2 = f1
    // Frame 2: blink + front paw tiny wiggle
    stamp(&f2, x: 9, y: 13, [
        "OO",
        "KK",
    ])
    stamp(&f2, x: 16, y: 13, [
        "OO",
        "KK",
    ])
    stamp(&f2, x: 1, y: 17, [
        "...KKKK.",
        "..KCCCCK",
        ".KCCCCCK",
        ".KCCCKKK",
        "..KKKKCC",
        ".....KCC",
    ])
    return [f1, f2]
}

func catIdleFrames() -> [Grid] {
    // Fluffy white Munchkin sitting facing viewer, short stubby paws on y=31, plush tail on right
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "........KK..........KK..........", // 7
        ".......KOPK........KPOK.........", // 8
        "......KOOPPK......KPPOOK........", // 9
        "......KOOOPOKKKKKKOPOOOK........", // 10
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 11
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 12
        "....KOOOOOWKOOOOOOOWKOOOOK......", // 13
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 14
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 15
        "...KOOBBOOOOCPKCOOOOBBOOOOK.....", // 16
        "....KOOOOOOCCCCCOOOOOOOOOK......", // 17
        ".....KDOOOOCCCCCOOOOOOODK.......", // 18
        "......KKDDOOOOOOOOOOODKK........", // 19
        ".......KOOCCCCCCCCCCCOOK........", // 20
        "......KOOOCCCCCCCCCCCOOOK...KKK.", // 21
        ".....KOOOOCCCCCCCCCCCOOOOK.KOOOK", // 22
        ".....KOOOOCCCCCCCCCCCOOOOKKOOOOK", // 23
        ".....KOOOOCCCCCCCCCCCOOOOKKDOOOK", // 24
        ".....KOOOOCCCCCCCCCCCOOOOKKDOOK.", // 25
        ".....KDOOOCCCCCCCCCCCOODKKDOOK..", // 26
        ".....KDOOOCCCCCCCCCCCOODKDOOK...", // 27
        "......KDDKCCKCCCCKCCKDDKKOOK....", // 28
        "......KCCKCCKCCCCKCCKCCKOOK.....", // 29
        "......KCCKCCKCCCCKCCKCCKK.......", // 30
        ".......KK.KK.KKKK.KK.KK.........", // 31
    ], name: "cat_idle_1")

    var f2 = f1
    // Frame 2: gentle blink
    stamp(&f2, x: 10, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f2, x: 19, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    return [f1, f2]
}

func catDrowsyFrames() -> [Grid] {
    // Sitting facing viewer, half-closed eyes; frame 2 head nods down 2px (no zZz)
    var f1 = catIdleFrames()[0]
    stamp(&f1, x: 10, y: 13, [
        "DD",
        "KK",
        "OO",
    ])
    stamp(&f1, x: 19, y: 13, [
        "DD",
        "KK",
        "OO",
    ])

    var f2 = makeEmptyGrid()
    for y in 20..<32 {
        f2[y] = f1[y]
    }
    for y in 7...19 {
        for x in 0..<32 {
            let ch = f1[y][x]
            if ch != "." {
                f2[y + 2][x] = ch
            }
        }
    }
    stamp(&f2, x: 10, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f2, x: 19, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    return [f1, f2]
}

func catOldStandingFrame() -> Grid {
    // Preserved original standing frame for catStretchFrames() so stretch.png stays unchanged.
    var g = makeEmptyGrid()
    let body: [String] = [
        "     KK     KK                  ",
        "    KOPK   KPOK                 ",
        "   KOOPPK KPOOK                 ",
        "   KOOOPOKKOOOK                 ",
        "  KOOOOOOOOOOOOK                ",
        " KOOOOOOOOOOOOOOK               ",
        " KOOOWKOOOOOWKOOK               ",
        " KOOOKKOOOOOKKOOK               ",
        " KOBBCPKOOOBBOOOK               ",
        "  KOOCCCOOOOOOOOK               ",
        "   KKDDDOOOOOOOOKKKKKKK         ",
        "     KOOOOOOOOOOOOOOOOOOKK      ",
        "    KOOOOOOOOOOOOOOOOOOOOOK     ",
        "    KOOCCCCCCCCOOOOOOOOOOOOK    ",
        "    KOOCCCCCCCCOOOOOOODDDDDOK   ",
        "     KKCCCCCCCCDDDDDDDDDDDOK    ",
    ]
    stamp(&g, x: 1, y: 11, body)
    stamp(&g, x: 25, y: 14, [
        "   KKK",
        "  KOOOK",
        "  KOOOK",
        " KDOOK",
        " KDOOK",
        "KDOOK ",
        "KKOK  ",
        "KKK   ",
    ])
    let passA: [String] = [
        "  KCCCK     KCCCK  ",
        "  KCCCK     KCCCK  ",
        "  KCCK      KCCK   ",
        "   KK        KK    ",
    ]
    stamp(&g, x: 6, y: 27, [passA[0]])
    stamp(&g, x: 6, y: 28, passA)
    return g
}

func catWalkBodyPattern() -> [String] {
    [
        "     KK     KK                  ", // 0
        "    KOPK   KPOK                 ", // 1
        "   KOOPPK KPOOK                 ", // 2
        "   KOOOPOKKOOOK                 ", // 3
        "  KOOOOOOOOOOOOK                ", // 4
        " KOOOOOOOOOOOOOOK               ", // 5
        " KOOOWKOOOOOWKOOK               ", // 6
        " KOOOKKOOOOOKKOOK               ", // 7
        " KOBBCPKOOOBBOOOK               ", // 8
        "  KOOCCCOOOOOOOOK               ", // 9
        "   KKDDDOOOOOOOOKKKKKKK         ", // 10
        "     KOOOOOOOOOOOOOOOOOOKK      ", // 11
        "    KOOOOOOOOOOOOOOOOOOOOOK     ", // 12
        "    KOOCCCCCCCCOOOOOOOOOOOOK    ", // 13
        "    KOOCCCCCCCCOOOOOOODDDDDOK   ", // 14
        "     KKCCCCCCCCDDDDDDDDDDDOK    ", // 15
        "       KKKKKKKKKKKKKKKKKKKK     ", // 16
    ]
}

func catTailPattern(sway: Int) -> [String] {
    // 5 gentle sway angles (-2..+2), loops smoothly across 8 frames, base firmly attached to rump at x=25..27
    switch sway {
    case -2:
        return [
            " KKK   ",
            "KOOOK  ",
            "KOOOK  ",
            "KDOOK  ",
            "KDOOK  ",
            " KDOOK ",
            " KKOK  ",
            " KKK   ",
        ]
    case -1:
        return [
            "  KKK  ",
            " KOOOK ",
            " KOOOK ",
            " KDOOK ",
            " KDOOK ",
            " KDOOK ",
            " KKOK  ",
            " KKK   ",
        ]
    case 1:
        return [
            "    KKK",
            "   KOOOK",
            "   KOOOK",
            "  KDOOK",
            "  KDOOK",
            " KDOOK ",
            " KKOK  ",
            " KKK   ",
        ]
    case 2:
        return [
            "    KKK",
            "    KOOK",
            "   KOOOK",
            "   KDOOK",
            "  KDOOK",
            "  KDOOK",
            " KKOK  ",
            " KKK   ",
        ]
    default: // 0
        return [
            "   KKK ",
            "  KOOOK",
            "  KOOOK",
            "  KDOOK",
            " KDOOK ",
            " KDOOK ",
            " KKOK  ",
            " KKK   ",
        ]
    }
}

func stampCatLeg(_ g: inout Grid, anchorX: Int, bob: Int, phase: Int, isFar: Bool) {
    // 8-phase trot leg for Munchkin cat.
    // Stance (phases 0..3): planted on y=31, foot moves +1 px right per frame to cancel -1 px sprite motion.
    // Swing (phases 4..7): lifted off ground (y=30 -> y=29 -> y=29 -> y=30) swinging back to contact.
    let raw: [String]
    switch phase {
    case 0: // contact (bob=0, y=26..31), sole at [anchor-1, anchor]
        raw = [
            "   OO   ",
            " KCOOK  ",
            "KCCCK   ",
            "KCCK    ",
            "KCCK    ",
            " KK     ",
        ]
    case 1: // early pass (bob=-1, y=25..31), sole at [anchor, anchor+1]
        raw = [
            "   OO   ",
            "  KOOK  ",
            " KCOOK  ",
            " KCCK   ",
            " KCCK   ",
            " KCCK   ",
            "  KK    ",
        ]
    case 2: // late pass (bob=-1, y=25..31), sole at [anchor+1, anchor+2]
        raw = [
            "   OO   ",
            "  KOOK  ",
            "  KOOK  ",
            "  KCCK  ",
            "  KCCK  ",
            "  KCCK  ",
            "   KK   ",
        ]
    case 3: // push-off (bob=0, y=26..31), sole at [anchor+2, anchor+3]
        raw = [
            "   OO   ",
            "  KOOCK ",
            "   KCCCK",
            "   KCCK ",
            "   KCCK ",
            "    KK  ",
        ]
    case 4: // lift (bob=0, y=26..30), sole at [anchor+3, anchor+4]
        raw = [
            "   OO   ",
            "  KOOCK ",
            "   KCCCK",
            "    KCCK",
            "     KK ",
        ]
    case 5: // mid-swing (bob=-1, y=25..29), sole at [anchor+2, anchor+3]
        raw = [
            "   OO   ",
            "  KOOK  ",
            "  KCOOK ",
            "   KCCK ",
            "    KK  ",
        ]
    case 6: // swing forward (bob=-1, y=25..29), sole at [anchor, anchor+1]
        raw = [
            "   OO   ",
            "  KOOK  ",
            " KCOOK  ",
            " KCCK   ",
            "  KK    ",
        ]
    default: // phase 7: reach forward (bob=0, y=26..30), sole at [anchor-1, anchor]
        raw = [
            "   OO   ",
            " KCOOK  ",
            "KCCCK   ",
            "KCCK    ",
            " KK     ",
        ]
    }
    let pattern: [String] = isFar
        ? raw.map { $0.replacingOccurrences(of: "O", with: "D").replacingOccurrences(of: "C", with: "D") }
        : raw
    stamp(&g, x: anchorX - 2, y: 26 + bob, pattern)
}

func catWalkFrames() -> [Grid] {
    // 8-frame 4-legged diagonal trot facing LEFT.
    // Diagonal Pair A: front-near (FN) + back-far (BF) at phase f.
    // Diagonal Pair B: front-far (FF) + back-near (BN) at phase (f + 4) % 8.
    let bobs     = [0, -1, -1, 0, 0, -1, -1, 0]
    let tailSway = [0,  1,  2, 1, 0, -1, -2, -1]
    let body = catWalkBodyPattern()

    return (0..<8).map { f in
        let bob = bobs[f]
        let pairA = f
        let pairB = (f + 4) % 8
        var g = makeEmptyGrid()

        // 1. Tail behind rump
        stamp(&g, x: 24, y: 14 + bob, catTailPattern(sway: tailSway[f]))
        // 2. Far legs (shaded D, offset 1px left, behind belly outline)
        stampCatLeg(&g, anchorX: 8,  bob: bob, phase: pairB, isFar: true)  // front-far
        stampCatLeg(&g, anchorX: 20, bob: bob, phase: pairA, isFar: true)  // back-far
        // 3. Body & head (steady <=1px bob)
        stamp(&g, x: 1, y: 11 + bob, body)
        // 4. Near legs (O/C fill, in front of belly outline)
        stampCatLeg(&g, anchorX: 9,  bob: bob, phase: pairA, isFar: false) // front-near
        stampCatLeg(&g, anchorX: 21, bob: bob, phase: pairB, isFar: false) // back-near
        return g
    }
}

func catTurnFrames() -> [Grid] {
    // 3 frames: 0) standing side view facing left, 1) 3/4 view turning toward viewer, 2) standing front view
    var f0 = makeEmptyGrid()
    let farStand: [String] = [
        "KDDK",
        "KDDK",
        "KDDK",
        "KDDK",
        " KK ",
    ]
    let nearStand: [String] = [
        " OO ",
        "KOOK",
        "KCCK",
        "KCCK",
        "KCCK",
        " KK ",
    ]
    stamp(&f0, x: 24, y: 14, catTailPattern(sway: 0))
    stamp(&f0, x: 7,  y: 27, farStand)
    stamp(&f0, x: 19, y: 27, farStand)
    stamp(&f0, x: 1,  y: 11, catWalkBodyPattern())
    stamp(&f0, x: 10, y: 26, nearStand)
    stamp(&f0, x: 22, y: 26, nearStand)

    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        ".......KK........KK.............", // 9
        "......KOPK......KPOK............", // 10
        ".....KOOPPK....KPPOOK...........", // 11
        ".....KOOOPOKKKKOPOOOK...........", // 12
        "....KOOOOOOOOOOOOOOOOOK.........", // 13
        "...KOOOOOOOOOOOOOOOOOOOK........", // 14
        "...KOOOOWKOOOOOOWKOOOOOK........", // 15
        "...KOOOOKKOOOOOOKKOOOOOK........", // 16
        "...KOBBOOOOCPKCOOOBBOOOK........", // 17
        "....KOOOOOCCCCCOOOOOOOOK........", // 18
        ".....KDOOOCCCCCOOOOOODKK....KKK.", // 19
        "......KKDDOOOOOOOOOOODKKK..KOOOK", // 20
        "......KOOOCCCCCCCCCCOOOOOKKOOOOK", // 21
        ".....KOOOOCCCCCCCCCCOOODOKKDOOOK", // 22
        ".....KOOOOCCCCCCCCCCOOODOKKDOOK.", // 23
        "......KOOOCCCCCCCCCCODDDDKDOOK..", // 24
        ".......KOOCCCCCCCCCCODDDDKOOK...", // 25
        ".......KOOKKKOOKKKKKKKOOKKK.....", // 26
        ".......KCCK..KCCK.KDDKCCK.......", // 27
        ".......KCCK..KCCK.KDDKCCK.......", // 28
        ".......KCCK..KCCK.KDDKCCK.......", // 29
        ".......KCCK..KCCK.KDDKCCK.......", // 30
        "........KK....KK...KK.KK........", // 31
    ], name: "cat_turn_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "........KK..........KK..........", // 7
        ".......KOPK........KPOK.........", // 8
        "......KOOPPK......KPPOOK........", // 9
        "......KOOOPOKKKKKKOPOOOK........", // 10
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 11
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 12
        "....KOOOOOWKOOOOOOOWKOOOOK......", // 13
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 14
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 15
        "...KOOBBOOOOCPKCOOOOBBOOOOK.....", // 16
        "....KOOOOOOCCCCCOOOOOOOOOK......", // 17
        ".....KDOOOOCCCCCOOOOOOODK.......", // 18
        "......KKDDOOOOOOOOOOODKK........", // 19
        ".......KOOCCCCCCCCCCCOOK........", // 20
        "......KOOOCCCCCCCCCCCOOOK...KKK.", // 21
        ".....KOOOOCCCCCCCCCCCOOOOK.KOOOK", // 22
        ".....KOOOOCCCCCCCCCCCOOOOKKOOOOK", // 23
        ".....KDOOOCCCCCCCCCCCOODOKKDOOOK", // 24
        "......KDOOCCCCCCCCCCCOODKKDOOK..", // 25
        "......KKKKCCKKKKKKCCKKKKKOOK....", // 26
        "......KDDKCCK....KCCKDDKKK......", // 27
        "......KDDKCCK....KCCKDDK........", // 28
        "......KDDKCCK....KCCKDDK........", // 29
        ".......KKKCCK....KCCKKK.........", // 30
        "..........KK......KK............", // 31
    ], name: "cat_turn_2")

    return [f0, f1, f2]
}

func catJumpFrames() -> [Grid] {
    // 4 frames: 0) crouch facing left (2px lower), 1) diagonal launch up-left,
    // 2) airborne vertical reaching up, 3) ledge grab at y=0..3 matching hang.png frame 1.
    var f0 = makeEmptyGrid()
    let farCrouch: [String] = [
        "KDDK",
        "KDDK",
        " KK ",
    ]
    let nearCrouch: [String] = [
        " OO ",
        "KCCK",
        "KCCK",
        " KK ",
    ]
    stamp(&f0, x: 24, y: 17, catTailPattern(sway: 1))
    stamp(&f0, x: 7,  y: 29, farCrouch)
    stamp(&f0, x: 20, y: 29, farCrouch)
    stamp(&f0, x: 1,  y: 13, catWalkBodyPattern())
    stamp(&f0, x: 9,  y: 28, nearCrouch)
    stamp(&f0, x: 22, y: 28, nearCrouch)

    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        ".......KK.....KK................", // 4
        "......KOPK...KPOK...............", // 5
        ".....KOOPPK.KPOOK...............", // 6
        ".....KOOOPOKKOOOK...............", // 7
        "....KOOOOOOOOOOOOK..............", // 8
        "...KOOOOOOOOOOOOOOK.............", // 9
        "...KOOOWKOOOOOWKOOK.............", // 10
        "...KOOOKKOOOOOKKOOK.............", // 11
        "...KOBBCPKOOOBBOOOK.............", // 12
        ".KK.KOOCCCOOOOOOOOK.............", // 13
        "KDDKKKDDDOOOOOOOOOOKK...........", // 14
        "KDDKCCKOOOOOOOOOOOOOOKK.........", // 15
        ".KKCCCKOOCCCCCCCCOOOOOK.........", // 16
        "..KCCKOOCCCCCCCCOOOOOOOK........", // 17
        "...KKK.KOOCCCCCCCCOOOOOK...KKK..", // 18
        "........KOOCCCCCCCCOOOOOK.KOOOK.", // 19
        ".........KOOCCCCCCCOODOKKKOOOOK.", // 20
        "..........KKCCCCCCCDDDDKOKDOOK..", // 21
        "............KKKKKKKDDDDKKDOOK...", // 22
        ".................KDDKOOOKKK.....", // 23
        "..................KDDKOOK.......", // 24
        "...................KDDKCCK......", // 25
        "....................KDDKCCK.....", // 26
        ".....................KKKCCK.....", // 27
        "........................KCCK....", // 28
        ".........................KCCK...", // 29
        "..........................KK....", // 30
        "................................", // 31
    ], name: "cat_jump_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "........KKK..........KKK........", // 3
        ".......KCCCK........KCCCK.......", // 4
        ".......KCCCK........KCCCK.......", // 5
        ".......KCOKK........KKOCK.......", // 6
        ".......KOPK..KKKKKK..KPOK.......", // 7
        "......KOOPPKOOOOOOOOOKPOOK......", // 8
        "......KOOOOOOOOOOOOOOOOOOK......", // 9
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 10
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 11
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 12
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 13
        ".....KOOBBOOOOCPKCOOOBBOOOK.....", // 14
        "......KOOOOOOCCCCCOOOOOOOK......", // 15
        ".......KKDDOOOOOOOOOOODKK.......", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KOOCCCCCCCCCCCOOK.......", // 19
        "........KOOCCCCCCCCCCCOOK.......", // 20
        "........KOOCCCCCCCCCCCOOK.......", // 21
        "........KDOCCCCCCCCCCCODK.......", // 22
        "........KDOCCCCCCCCCCCODK.......", // 23
        ".........KDOOOOOOOOOOODK..KK....", // 24
        ".........KCCCKKKKKKKCCCK.KOOK...", // 25
        ".........KCCCK.....KCCCK.KDOK...", // 26
        ".........KCCCK.....KCCCK.KDOK...", // 27
        ".........KCCCK.....KCCCKKOOK....", // 28
        "..........KKK.......KKK.KOOK....", // 29
        ".........................KK.....", // 30
        "................................", // 31
    ], name: "cat_jump_2")

    // Frame 3: preserved original ledge-grab frame so jump.png stays unchanged.
    let f3 = parseGrid([
        "........KKK..........KKK........", // 0
        ".......KCCCK........KCCCK.......", // 1
        ".......KCCCK........KCCCK.......", // 2
        ".......KCOKK........KKOCK.......", // 3
        ".......KOPK..KKKKKK..KPOK.......", // 4
        "......KOOPPKOOOOOOOOOKPOOK......", // 5
        "......KOOOOOOOOOOOOOOOOOOK......", // 6
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 7
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 8
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 9
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 10
        ".....KOOBBOOOOCPKCOOOBBOOOK.....", // 11
        "......KOOOOOOCCCCCOOOOOOOK......", // 12
        ".......KKDDOOOOOOOOOOODKK.......", // 13
        "........KOOCCCCCCCCCCCOOK.......", // 14
        "........KOOCCCCCCCCCCCOOK.......", // 15
        "........KOOCCCCCCCCCCCOOK.......", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KDOCCCCCCCCCCCODK.......", // 19
        "........KDOCCCCCCCCCCCODK.......", // 20
        ".........KDOOOOOOOOOOODK..KK....", // 21
        ".........KCCCKKKKKKKCCCK.KOOK...", // 22
        ".........KCCCK.....KCCCK.KDOK...", // 23
        ".........KCCCK.....KCCCK.KDOK...", // 24
        "..........KKK.......KKK.KOOK....", // 25
        "........................KOOK....", // 26
        ".........................KK.....", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_jump_3")
    return [f0, f1, f2, f3]
}

func catSleepFrames() -> [Grid] {
    // Curled up white fluffy marshmallow/donut loaf, eyes closed, tail wrapped, y=31
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "..........KKKKKKKKKK............", // 16
        "........KKOOOOOOOOOOKK..........", // 17
        "......KKOOOOOOOOOOOOOOKK........", // 18
        ".....KOOOKKOOOOOOOOOOOOOK.......", // 19
        "....KOOOKPOKOOOOOOOOOOOOOK......", // 20
        "...KOOOOKOOOKOOOOOODDDDOOOK.....", // 21
        "...KOOOOOOOOOOOOOOODDDDOOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOOBBCPKOBBOOOOOOOOKKKOK....", // 24
        "..KOOOOOCCCCCOOOOOOOOKCCCOK.....", // 25
        "..KOOOOOOOOOOOOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KDOOOOOKKKKKKKKKCCCCDDK......", // 28
        "....KDDDDDCCCCCCCCCCCCDDK.......", // 29
        ".....KKDDDDDDDDDDDDDDDKK........", // 30
        ".......KKKKKKKKKKKKKKKK.........", // 31
    ], name: "cat_sleep_1")

    // Frame 2: gentle breathing (upper back 1px taller)
    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "..........KKKKKKKKKK............", // 15
        "........KKOOOOOOOOOOKK..........", // 16
        "......KKOOOOOOOOOOOOOOKK........", // 17
        ".....KOOOOOOOOOOOOOOOOOOOK......", // 18
        "....KOOOKKOOOOOOOOOOOOOOOK......", // 19
        "...KOOOKPOKOOOOOOOOOOOOOOOK.....", // 20
        "...KOOOOKOOOKOOOOOODDDDOOOK.....", // 21
        "..KOOOOOOOOOOOOOOOODDDDOOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOOBBCPKOBBOOOOOOOOKKKOK....", // 24
        "..KOOOOOCCCCCOOOOOOOOKCCCOK.....", // 25
        "..KOOOOOOOOOOOOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KDOOOOOKKKKKKKKKCCCCDDK......", // 28
        "....KDDDDDCCCCCCCCCCCCDDK.......", // 29
        ".....KKDDDDDDDDDDDDDDDKK........", // 30
        ".......KKKKKKKKKKKKKKKK.........", // 31
    ], name: "cat_sleep_2")

    return [f1, f2]
}

func catHangFrames() -> [Grid] {
    // Hanging from a ledge by two front paws at y=0..3, body dangles straight down facing viewer.
    // Frame 2: hind legs & tail swing slightly.
    let f1 = parseGrid([
        "........KKK..........KKK........", // 0
        ".......KCCCK........KCCCK.......", // 1
        ".......KCCCK........KCCCK.......", // 2
        ".......KCOKK........KKOCK.......", // 3
        ".......KOPK..KKKKKK..KPOK.......", // 4
        "......KOOPPKOOOOOOOOOKPOOK......", // 5
        "......KOOOOOOOOOOOOOOOOOOK......", // 6
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 7
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 8
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 9
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 10
        ".....KOOBBOOOOCPKCOOOBBOOOK.....", // 11
        "......KOOOOOOCCCCCOOOOOOOK......", // 12
        ".......KKDDOOOOOOOOOOODKK.......", // 13
        "........KOOCCCCCCCCCCCOOK.......", // 14
        "........KOOCCCCCCCCCCCOOK.......", // 15
        "........KOOCCCCCCCCCCCOOK.......", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KDOCCCCCCCCCCCODK.......", // 19
        "........KDOCCCCCCCCCCCODK.......", // 20
        ".........KDOOOOOOOOOOODKKK......", // 21
        ".........KCCCKKKKKKKCCCKOOK.....", // 22
        ".........KCCCK.....KCCCKDOK.....", // 23
        ".........KCCCK.....KCCCKDOOK....", // 24
        "..........KKK.......KKK.KOOK....", // 25
        "........................KOOK....", // 26
        ".........................KK.....", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_hang_1")

    // Frame 2: little legs kick/swing slightly right & tail hangs from rump swaying between legs
    var f2 = makeEmptyGrid()
    for y in 0..<21 {
        f2[y] = f1[y]
    }
    stamp(&f2, x: 0, y: 21, [
        ".........KDOOOOOOOOOOODK........", // 21
        "..........KCCCKKKKKKKCCCK.......", // 22
        "...........KCCCK.KDK.KCCCK......", // 23
        "...........KCCCKKDOK.KCCCK......", // 24
        "............KKK.KOOK..KKK.......", // 25
        "................KOOK............", // 26
        ".................KK.............", // 27
    ])
    return [f1, f2]
}

func catDoneFrames() -> [Grid] {
    // Everything done! Resting chin on ledge. ONLY head + two front paws (no body below).
    // Paws flat on bottom rows y=27..31, happy ^ ^ eyes & smile.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "........KK..........KK..........", // 14
        ".......KOPK........KPOK.........", // 15
        "......KOOPPK......KPPOOK........", // 16
        "......KOOOPOKKKKKKOPOOOK........", // 17
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 18
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 19
        "....KOOOOOKKOOOOOOKKOOOOOK......", // 20
        "...KOOOOOKOKOOOOOOKOKOOOOOK.....", // 21
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 22
        "...KOOBBOOOOCPKCOOOOBBOOOOK.....", // 23
        "....KOOOOOOKCCCKCOOOOOOOOK......", // 24
        "....KOOOOOOOKCKOOOOOOOOOOK......", // 25
        ".....KKDDDDDDDDDDDDDDDDKK.......", // 26
        "....KKK.KKKKKKKKKKKKKKKK.KKK....", // 27
        "...KCCCK................KCCCK...", // 28
        "..KCCCCCK..............KCCCCCK..", // 29
        "..KCCCCCK..............KCCCCCK..", // 30
        "...KKKKK................KKKKK...", // 31
    ], name: "cat_done_1")

    // Frame 2: right ear twitches slightly down-right
    var f2 = f1
    stamp(&f2, x: 18, y: 14, [
        "........",
        "...KK...",
        "..KPOK..",
        "KKPPOOK.",
        "OOOOOOOK",
    ])
    return [f1, f2]
}

func catGroomFrames() -> [Grid] {
    // 4 frames: sitting (feet on y=31), raising left front paw and licking it
    let base = catIdleFrames()[0]

    // Frame 0: raising left paw partway up
    var f0 = base
    stamp(&f0, x: 10, y: 20, [
        "....",
        "KCCK",
        "KCCK",
        "KKKK",
    ])

    // Frame 1: paw up near mouth, eyes closed happy, pink tongue out licking paw
    var f1 = base
    stamp(&f1, x: 10, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f1, x: 19, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f1, x: 11, y: 16, [
        ".KK.PP",
        "KCCKPP",
        "KCCKK.",
        ".KKK..",
    ])

    // Frame 2: paw 1px higher wiping cheek, eyes closed happy, tongue in
    var f2 = base
    stamp(&f2, x: 10, y: 13, [
        "KK",
        "OO",
        "OO",
    ])
    stamp(&f2, x: 19, y: 13, [
        "KK",
        "OO",
        "OO",
    ])
    stamp(&f2, x: 10, y: 15, [
        ".KK.",
        "KCCK",
        "KCCK",
        ".KK.",
    ])

    // Frame 3: paw lowering with satisfied blink
    var f3 = base
    stamp(&f3, x: 10, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f3, x: 19, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f3, x: 10, y: 19, [
        ".KK.",
        "KCCK",
        "KCCK",
        ".KK.",
    ])

    return [f0, f1, f2, f3]
}

func catStretchFrames() -> [Grid] {
    // 4 frames: play-bow stretch facing LEFT (front paws reach left, rear end up, then back to standing)
    let standing = catOldStandingFrame()

    // Frame 1 & 3: mid play-bow transition
    let midBow = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        ".........................KKK....", // 12
        "........................KOOOK...", // 13
        "........................KDOOK...", // 14
        ".....KK....KK.........KKDOOK....", // 15
        "....KOPK..KPOK......KKOOOOOK....", // 16
        "...KOOPPKKPOOK.....KOOOOOOOK....", // 17
        "..KOOOOOOOOOOOK...KOOOOOOOOOK...", // 18
        "..KOOOWKOOOWKOK..KOOOOOOOOOOOK..", // 19
        "..KOOOKKOOOKKOKKKOOOOOOOOOOOOK..", // 20
        "..KOBBCPKOBBOOOKOOOOOOOOOOOOOK..", // 21
        "...KOOCCCOOOOOOOOOOOOOOOOOOOOK..", // 22
        "....KKDDDOOOOOOCCCCCCCCOOOOODK..", // 23
        "......KOOOOOOOOCCCCCCCCDDDDOK...", // 24
        ".....KCCCCKOOOOCCCCCCCCKDDDK....", // 25
        "....KCCCCK..KKKCCCCCCCCKCCCK....", // 26
        "...KCCCCK......KKKKKKKKKCCCK....", // 27
        "..KCCCCK...............KCCCK....", // 28
        "..KCCCK................KCCCK....", // 29
        "..KCCK.................KCCK.....", // 30
        "...KK...................KK......", // 31
    ], name: "cat_stretch_mid")

    // Frame 2: full deep play-bow stretch! Front paws extended far left, chest low, butt high, happy eyes
    let deepBow = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "..........................KKK...", // 10
        ".........................KOOOK..", // 11
        ".........................KDOOK..", // 12
        "........................KDOOK...", // 13
        "......................KKDOOK....", // 14
        "....................KKOOOOOK....", // 15
        "...................KOOOOOOOOOK..", // 16
        "......KK....KK....KOOOOOOOOOOK..", // 17
        ".....KOPK..KPOK..KOOOOOOOOOOOK..", // 18
        "....KOOPPKKPOOK.KOOOOOOOOOOOOK..", // 19
        "...KOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 20
        "...KOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 21
        "...KOOOKKOOOKKOKOOOOOOOOOOOOOK..", // 22
        "...KOBBCPKOBBOOOKOOOOOOOOOODDK..", // 23
        "....KOOCCCOOOOOOOCCCCCCCCDDDK...", // 24
        ".....KKDDDOOOOOOOCCCCCCCCKCCK...", // 25
        "....KCCCCCKOOOOOOCCCCCCCCKCCK...", // 26
        "..KKCCCCCCK.KKKKKCCCCCCCCKCCK...", // 27
        ".KCCCCCCCCK......KKKKKKKKKCCK...", // 28
        ".KCCCCCKKK...............KCCK...", // 29
        ".KCCCCK..................KCCK...", // 30
        "..KKKK....................KK....", // 31
    ], name: "cat_stretch_deep")

    return [standing, midBow, deepBow, midBow]
}

func catCheerFrames() -> [Grid] {
    // 4 frames (8 fps, loops twice):
    // 1. Crouch (2px lower than idle, feet on y=31, eyes open)
    // 2. Jump up (4px higher than idle, both front paws raised up, happy ^ ^ eyes, open smile)
    // 3. Top of jump (6px higher than idle, paws up high, tail up high, happy ^ ^ eyes, open smile)
    // 4. Landing (like frame 1 with happy ^ ^ eyes, feet on y=31)
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "........KK..........KK..........", // 9
        ".......KOPK........KPOK.........", // 10
        "......KOOPPK......KPPOOK........", // 11
        "......KOOOPOKKKKKKOPOOOK........", // 12
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 13
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 14
        "....KOOOOOWKOOOOOOOWKOOOOK......", // 15
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 16
        "...KOOOOOOKKOOOOOOOKKOOOOOK.....", // 17
        "...KOOBBOOOOCPKCOOOOBBOOOOK.....", // 18
        "....KOOOOOOCCCCCOOOOOOOOOK......", // 19
        ".....KDOOOOCCCCCOOOOOOODK.......", // 20
        "......KKDDOOOOOOOOOOODKK........", // 21
        ".....KOOOOCCCCCCCCCCCOOOK.......", // 22
        "....KOOOOOCCCCCCCCCCCOOOOK..KKK.", // 23
        "....KOOOOOCCCCCCCCCCCOOOOK.KOOOK", // 24
        "....KOOOOOCCCCCCCCCCCOOOOKKOOOOK", // 25
        "....KDOOOOCCCCCCCCCCCOODKKKDOOK.", // 26
        "....KDOOOOCCCCCCCCCCCOODKKDOOK..", // 27
        ".....KDDKCCKCCCCCCKCCKDDKKOOK...", // 28
        ".....KCCKCCKCCCCCCKCCKCCKOOK....", // 29
        ".....KCCKCCKCCCCCCKCCKCCKK......", // 30
        "......KK.KK.KKKKKK.KK.KK........", // 31
    ], name: "cat_cheer_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "........KK..........KK..........", // 3
        ".......KOPK........KPOK.........", // 4
        "......KOOPPK......KPPOOK........", // 5
        "......KOOOPOKKKKKKOPOOOK........", // 6
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 7
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 8
        ".KK.KOOOOOKKOOOOOOKKOOOOOK.KK...", // 9
        "KCCKOOOOOKOOKOOOOKOOKOOOOOKCCK..", // 10
        "KCCKOOOOOOOOOOOOOOOOOOOOOOKCCK..", // 11
        "KCCKOOBBOOOOKKKKOOOOBBOOOOKCCK..", // 12
        ".KCCKOOOOOOOKPPKOOOOOOOOOKCCK...", // 13
        "..KCOKDOOOOOOKKOOOOOOOODKOCK....", // 14
        "...KOOKKDDOOOOOOOOOODDKKOOK.....", // 15
        "....KOOOOOCCCCCCCCCCOOOOOK......", // 16
        ".....KOOOOCCCCCCCCCCOOOOK..KKK..", // 17
        "......KOOOCCCCCCCCCCOOOK..KOOOK.", // 18
        "......KOOOCCCCCCCCCCOOOK.KOOOOK.", // 19
        "......KOOOCCCCCCCCCCOOOK.KDOOOK.", // 20
        "......KDOOCCCCCCCCCCOODKKDOOK...", // 21
        "......KDOOCCCCCCCCCCOODKDOOK....", // 22
        ".......KDDKCCCCCCCCKDDKKOOK.....", // 23
        ".......KCCK.KKKKKK.KCCKOOK......", // 24
        ".......KCCK........KCCKK........", // 25
        ".......KCCK........KCCK.........", // 26
        "........KK..........KK..........", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_cheer_2")

    let f3 = parseGrid([
        "................................", // 0
        "........KK..........KK..........", // 1
        ".......KOPK........KPOK.........", // 2
        "......KOOPPK......KPPOOK........", // 3
        "......KOOOPOKKKKKKOPOOOK........", // 4
        ".KK..KOOOOOOOOOOOOOOOOOOK..KK...", // 5
        "KCCKKOOOOOOOOOOOOOOOOOOOOKKCCK..", // 6
        "KCCKKOOOOOKKOOOOOOKKOOOOOKKCCK..", // 7
        "KCCKOOOOOKOOKOOOOKOOKOOOOOKCCK..", // 8
        "KCCKOOOOOOOOOOOOOOOOOOOOOOKCCK..", // 9
        "KCOKOOBBOOOOKKKKOOOOBBOOOOKOCK..", // 10
        ".KCOKOOOOOOOKPPKOOOOOOOOOKOCK...", // 11
        "..KOOKDOOOOOOKKOOOOOOOODKOOK.KKK", // 12
        "...KOOKKDDOOOOOOOOOODDKKOOK.KOOK", // 13
        "....KOOOOOCCCCCCCCCCOOOOOK.KOOOK", // 14
        ".....KOOOOCCCCCCCCCCOOOOK..KOOOK", // 15
        "......KOOOCCCCCCCCCCOOOK..KDOOOK", // 16
        "......KOOOCCCCCCCCCCOOOK..KDOOK.", // 17
        "......KOOOCCCCCCCCCCOOOK.KDOOK..", // 18
        "......KDOOCCCCCCCCCCOODKKDOOK...", // 19
        "......KDOOCCCCCCCCCCOODKDOOK....", // 20
        ".......KDDKCCCCCCCCKDDKKOOK.....", // 21
        ".......KCCK.KKKKKK.KCCKOOK......", // 22
        ".......KCCK........KCCKK........", // 23
        "........KCCK......KCCK..........", // 24
        ".........KK........KK...........", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_cheer_3")

    var f4 = f1
    stamp(&f4, x: 9, y: 15, [
        "OKKO",
        "KOOK",
        "OOOO",
    ])
    stamp(&f4, x: 17, y: 15, [
        "OKKO",
        "KOOK",
        "OOOO",
    ])

    return [f1, f2, f3, f4]
}

func catRunFrames() -> [Grid] {
    // 6-frame zoomies gallop facing LEFT, 4 legs, ears laid back, streaming tail, bob <= 2px.
    // F1: gathered hind contact (bob 0) -> F2: hind drive (bob -1) -> F3: extended airborne (bob -2)
    // -> F4: front strike (bob -1) -> F5: front support (bob 0) -> F6: gathered tuck (bob -1) -> loops to F1.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        ".......KK.....KK................", // 13
        ".....KKOPK..KKPOK...............", // 14
        "....KOOOPPKKKPOOK...............", // 15
        "...KOOOOOOOOOOOOK...............", // 16
        "..KOOOOOOOOOOOOOOK..............", // 17
        "..KOOOWKOOOOOWKOOK..............", // 18
        "..KOOOKKOOOOOKKOOK..............", // 19
        "..KOBBCPKOOOBBOOOK..............", // 20
        "...KOOCCCOOOOOOOOKKKKK..........", // 21
        "....KKDDDOOOOOOOOOOOOOKK..KKKK..", // 22
        ".....KOOOOOOOOOOOOOOOOOOKKOOOOK.", // 23
        ".....KOOCCCCCCCCOOOOOOODKKDOOOK.", // 24
        ".....KOOCCCCCCCCOOOOOODDKDOOK...", // 25
        "......KKCCCCCCCCDDDDDDDDKKKK....", // 26
        ".......KDDKKCCK.KCCKKDDK........", // 27
        "........KDDKKCCKKCCK.KDDK.......", // 28
        ".........KK..KCCKKCK..KDDK......", // 29
        "..............KKKCCK...KDK......", // 30
        ".................KK.....KK......", // 31
    ], name: "cat_run_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "......KK.....KK.................", // 12
        "....KKOPK..KKPOK................", // 13
        "...KOOOPPKKKPOOK................", // 14
        "..KOOOOOOOOOOOOK................", // 15
        ".KOOOOOOOOOOOOOOK...............", // 16
        ".KOOOWKOOOOOWKOOK...............", // 17
        ".KOOOKKOOOOOKKOOK...............", // 18
        ".KOBBCPKOOOBBOOOK...............", // 19
        "..KOOCCCOOOOOOOOKKKKKKK.........", // 20
        "...KKDDDOOOOOOOOOOOOOOOKK..KKKK.", // 21
        "....KOOOOOOOOOOOOOOOOOOOOKKOOOOK", // 22
        "....KOOCCCCCCCCOOOOOOOOODKKDOOOK", // 23
        "....KOOCCCCCCCCOOOOOOODDDKDOOK..", // 24
        ".....KKCCCCCCCCDDDDDDDDDDKKKK...", // 25
        "....KDDKCCCK.......KDDKCCK......", // 26
        "...KDDKCCCK.........KDDKCCK.....", // 27
        "..KDDKCCCK...........KDDKCCK....", // 28
        "...KK.KCCK............KDDKCCK...", // 29
        ".......KK..............KDK.KCK..", // 30
        "........................KK..KK..", // 31
    ], name: "cat_run_2")

    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        ".....KK.....KK..................", // 11
        "...KKOPK..KKPOK.................", // 12
        "..KOOOPPKKKPOOK.................", // 13
        ".KOOOOOOOOOOOOK.................", // 14
        "KOOOOOOOOOOOOOOK................", // 15
        "KOOOWKOOOOOWKOOK................", // 16
        "KOOOKKOOOOOKKOOK................", // 17
        "KOBBCPKOOOBBOOOK................", // 18
        ".KOOCCCOOOOOOOOKKKKKKKKK........", // 19
        "..KKDDDOOOOOOOOOOOOOOOOOOKKKKK..", // 20
        "...KOOOOOOOOOOOOOOOOOOOOOOKOOOK.", // 21
        "...KOOCCCCCCCCOOOOOOOOOODKKDOOOK", // 22
        "...KOOCCCCCCCCOOOOOOOODDDKKDOOK.", // 23
        ".KK.KKCCCCCCCCDDDDDDDDDDDKKKKK..", // 24
        "KDDKKCCCK...............KDDKKCK.", // 25
        "KDDKCCCK.................KDDKCCK", // 26
        ".KKKCCK...................KDDKCK", // 27
        "...KCCK....................KK.KK", // 28
        "....KK..........................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_run_3")

    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "......KK.....KK.................", // 12
        "....KKOPK..KKPOK................", // 13
        "...KOOOPPKKKPOOK................", // 14
        "..KOOOOOOOOOOOOK................", // 15
        ".KOOOOOOOOOOOOOOK...............", // 16
        ".KOOOWKOOOOOWKOOK...............", // 17
        ".KOOOKKOOOOOKKOOK...............", // 18
        ".KOBBCPKOOOBBOOOK...........KKK.", // 19
        "..KOOCCCOOOOOOOOKKKKKKK....KOOOK", // 20
        "...KKDDDOOOOOOOOOOOOOOOKK.KOOOOK", // 21
        "....KOOOOOOOOOOOOOOOOOOOOKKDOOK.", // 22
        "....KOOCCCCCCCCOOOOOOOOODKKDOK..", // 23
        "....KOOCCCCCCCCOOOOOOODDDKKKK...", // 24
        ".....KKCCCCCCCCDDDDDDDDDDKK.....", // 25
        "....KDDKCCCK........KCCKKDDK....", // 26
        "...KDDK.KCCK........KCCK.KDDK...", // 27
        "...KDDK.KCCK.........KCCK.KDDK..", // 28
        "...KDDK..KCCK.........KK...KK...", // 29
        "...KDK...KCCK...................", // 30
        "....KK....KK....................", // 31
    ], name: "cat_run_4")

    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        ".......KK.....KK................", // 13
        ".....KKOPK..KKPOK...............", // 14
        "....KOOOPPKKKPOOK...............", // 15
        "...KOOOOOOOOOOOOK...............", // 16
        "..KOOOOOOOOOOOOOOK..............", // 17
        "..KOOOWKOOOOOWKOOK..............", // 18
        "..KOOOKKOOOOOKKOOK..............", // 19
        "..KOBBCPKOOOBBOOOK..........KKK.", // 20
        "...KOOCCCOOOOOOOOKKKKK.....KOOOK", // 21
        "....KKDDDOOOOOOOOOOOOOKK..KOOOOK", // 22
        ".....KOOOOOOOOOOOOOOOOOOKKKDOOK.", // 23
        ".....KOOCCCCCCCCOOOOOOODKKDOOK..", // 24
        ".....KOOCCCCCCCCOOOOOODDKDOK....", // 25
        "......KKCCCCCCCCDDDDDDDDKKKK....", // 26
        "......KDDKKCCK...KDDKKCCK.......", // 27
        "......KDDK.KCCK.KDDK.KCCK.......", // 28
        "......KDDK.KCCK.KDDK.KCCK.......", // 29
        "......KDK..KCCK..KK...KK........", // 30
        ".......KK...KK..................", // 31
    ], name: "cat_run_5")

    let f6 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        ".......KK.....KK................", // 12
        ".....KKOPK..KKPOK...............", // 13
        "....KOOOPPKKKPOOK...............", // 14
        "...KOOOOOOOOOOOOK...............", // 15
        "..KOOOOOOOOOOOOOOK..............", // 16
        "..KOOOWKOOOOOWKOOK..............", // 17
        "..KOOOKKOOOOOKKOOK..............", // 18
        "..KOBBCPKOOOBBOOOK..............", // 19
        "...KOOCCCOOOOOOOOKKKKK..........", // 20
        "....KKDDDOOOOOOOOOOOOOKK........", // 21
        ".....KOOOOOOOOOOOOOOOOOOKKKKK...", // 22
        ".....KOOCCCCCCCCOOOOOOODKKOOOK..", // 23
        ".....KOOCCCCCCCCOOOOOODDKDOOOK..", // 24
        "......KKCCCCCCCCDDDDDDDDKKDOOK..", // 25
        "........KDDKKCCKKCCKKDDK..KKK...", // 26
        ".........KDDKCCKKCCKKDDK........", // 27
        "..........KKKCCKKCCK.KK.........", // 28
        ".............KK..KK.............", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_run_6")

    return [f1, f2, f3, f4, f5, f6]
}

func catPounceFrames() -> [Grid] {
    // 6-frame playful pounce facing LEFT:
    // 1-2: crouch low, rump up, wide eyes (W highlights), tail tip up.
    // 3: butt wiggle (rump shifted 1px).
    // 4: leap forward-left, airborne, stretched, front paws reaching.
    // 5: land with front paws together on ground at left, body still low.
    // 6: sit up proud (like idle, facing left/three-quarter).
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        ".........................KKK....", // 10
        "........................KOOOK...", // 11
        "........................KOOOK...", // 12
        "........................KDOOK...", // 13
        ".......................KDOOK....", // 14
        "......KK....KK.......KKDOOK.....", // 15
        ".....KOPK..KPOK....KKOOOOOK.....", // 16
        "....KOOPPKKPOOK...KOOOOOOOOK....", // 17
        "....KOOOPOKOOOK..KOOOOOOOOOOK...", // 18
        "...KOOOOOOOOOOOKKOOOOOOOOOOOK...", // 19
        "..KOOOOOOOOOOOOOKOOOOOOOOOOOOK..", // 20
        "..KOOOWKOOOOWKOOKOOOOOOOOOOOOK..", // 21
        "..KOOOKKOOOOKKOOKOOOOOOOOOOOOK..", // 22
        "..KOOOKKOOOOKKOOKOOOOOOOOOODDK..", // 23
        "..KOBBCPKOOOBBOOOCCCCCCCCDDDK...", // 24
        "...KOOCCCOOOOOOOOCCCCCCCCDDOK...", // 25
        "....KKDDDOOOOOOOOCCCCCCCCKCCK...", // 26
        "...KCCCCCKOOOOOOOKKKKKKKKCCCK...", // 27
        "..KCCCCCCK..KKKKK....KDDKCCCK...", // 28
        "..KCCCCKK............KDDKCCK....", // 29
        "..KCCCK...............KDKCCK....", // 30
        "...KKK.................KKKK.....", // 31
    ], name: "cat_pounce_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "........................KKK.....", // 10
        ".......................KOOOK....", // 11
        ".......................KOOOK....", // 12
        ".......................KDOOK....", // 13
        ".......................KDOOK....", // 14
        ".....................KKDOOK.....", // 15
        ".....KK....KK......KKOOOOOK.....", // 16
        "....KOPK..KPOK....KOOOOOOOOK....", // 17
        "...KOOPPKKPOOK...KOOOOOOOOOOK...", // 18
        "...KOOOPOKOOOK..KOOOOOOOOOOOOK..", // 19
        "..KOOOOOOOOOOOKKOOOOOOOOOOOOOK..", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOOOOK..", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOODDK..", // 23
        ".KOOOKKOOOOKKOOKOOOOOOOOODDDK...", // 24
        ".KOBBCPKOOOBBOOOCCCCCCCCCDDOK...", // 25
        "..KOOCCCOOOOOOOOCCCCCCCCCKCCK...", // 26
        "...KKDDDOOOOOOOOOKKKKKKKKCCCK...", // 27
        "..KCCCCCK..KKKKKK....KDDKCCCK...", // 28
        ".KCCCCCCK............KDDKCCK....", // 29
        ".KCCCCKK..............KDKCCK....", // 30
        "..KKKK.................KKKK.....", // 31
    ], name: "cat_pounce_2")

    // Frame 3: butt wiggle — head locked steady on bug, rump + hind legs + tail shifted 1px right/up
    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "..........................KKK...", // 9
        ".........................KOOOK..", // 10
        ".........................KOOOK..", // 11
        ".........................KDOOK..", // 12
        "........................KDOOK...", // 13
        "......................KKDOOK....", // 14
        "....................KKOOOOOK....", // 15
        ".....KK....KK......KOOOOOOOOOK..", // 16
        "....KOPK..KPOK....KOOOOOOOOOOK..", // 17
        "...KOOPPKKPOOK...KOOOOOOOOOOOOK.", // 18
        "...KOOOPOKOOOK..KOOOOOOOOOOOOOK.", // 19
        "..KOOOOOOOOOOOKKOOOOOOOOOOOOOOK.", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOOOOOOOK.", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOOODDK.", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOODDDK..", // 23
        ".KOOOKKOOOOKKOOKOOOOOOOOODDDK...", // 24
        ".KOBBCPKOOOBBOOOCCCCCCCCCDDOK...", // 25
        "..KOOCCCOOOOOOOOCCCCCCCCCKCCCK..", // 26
        "...KKDDDOOOOOOOOOKKKKKKKK.KCCK..", // 27
        "..KCCCCCK..KKKKKK.....KDDKKCCK..", // 28
        ".KCCCCCCK.............KDDK.KCCK.", // 29
        ".KCCCCKK...............KDK.KCCK.", // 30
        "..KKKK..................KK..KK..", // 31
    ], name: "cat_pounce_3")

    // Frame 4: leap forward-left! Airborne, stretched, both front paws reaching forward-left
    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "......KK....KK..................", // 9
        ".....KOPK..KPOK.................", // 10
        "....KOOPPKKPOOK.................", // 11
        "....KOOOPOKOOOK.................", // 12
        "...KOOOOOOOOOOOK................", // 13
        "..KOOOOOOOOOOOOOK...............", // 14
        "..KOOOWKOOOOWKOOK...............", // 15
        "..KOOOKKOOOOKKOOK...............", // 16
        "..KOOOKKOOOOKKOOK...............", // 17
        "..KOBBCPKOOOBBOOOOKKKKK.........", // 18
        ".KKKKOCCCOOOOOOOOOOOOOOKK..KKKK.", // 19
        "KDDKKKDDDOOOOOOOOOOOOOOOOKKOOOOK", // 20
        "KDDKCCKOOCCCCCCCCOOOOOOODKKDOOOK", // 21
        ".KKCCCKOOCCCCCCCCOOOOOODDKDOOK..", // 22
        ".KCCCCKOOCCCCCCCCDDDDDDDDKKKK...", // 23
        "..KKKK..KKKKKKKKKK.....KDDKKCCK.", // 24
        "........................KDDKCCCK", // 25
        ".........................KDDKCCK", // 26
        "..........................KKKCCK", // 27
        ".............................KK.", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_pounce_4")

    // Frame 5: land with front paws together on the ground at left, body still low
    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "..........................KKK...", // 13
        ".........................KOOOK..", // 14
        ".........................KOOOK..", // 15
        "........................KDOOK...", // 16
        ".....KK....KK..........KDOOK....", // 17
        "....KOPK..KPOK........KDOOK.....", // 18
        "...KOOPPKKPOOK.......KDOOK......", // 19
        "...KOOOPOKOOOKKKKKKKKOOOK.......", // 20
        "..KOOOOOOOOOOOOKOOOOOOOOK.......", // 21
        ".KOOOOOOOOOOOOOOKOOOOOOOOK......", // 22
        ".KOOOWKOOOOWKOOKOOOOOOOOOOK.....", // 23
        ".KOOOKKOOOOKKOOKOOOOOOOOOOK.....", // 24
        ".KOBBCPKOOOBBOOOCCCCCCCCODK.....", // 25
        "..KOOCCCOOOOOOOOCCCCCCCCDDK.....", // 26
        "...KKDDDOOOOOOOOCCCCCCCCDDK.....", // 27
        "..KKKKCCKOOOOOOOKKKKKKKKCCK.....", // 28
        ".KCCCCKCCK.KKKKK....KDDKCCK.....", // 29
        ".KCCCCKCCK..........KDDKCCK.....", // 30
        "..KKKK.KK............KK.KK......", // 31
    ], name: "cat_pounce_5")

    // Frame 6: sit up proud (like idle, facing left/three-quarter)
    let f6 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "......KK........KK..............", // 8
        ".....KOPK......KPOK.............", // 9
        "....KOOPPK....KPPOOK............", // 10
        "....KOOOPOKKKKOPOOOK............", // 11
        "...KOOOOOOOOOOOOOOOOOK..........", // 12
        "..KOOOOOOOOOOOOOOOOOOOK.........", // 13
        "..KOOOWKOOOOOOOWKOOOOOK.........", // 14
        "..KOOOKKOOOOOOOKKOOOOOK.........", // 15
        "..KOOOKKOOOOOOOKKOOOOOK.........", // 16
        "..KOBBOOOOCPKCOOOBBOOOK.........", // 17
        "...KOOOOOCCCCCOOOOOOOOK.........", // 18
        "....KDOOOCCCCCOOOOOODKK....KKK..", // 19
        ".....KKDDOOOOOOOOOOODKKK..KOOOK.", // 20
        ".....KOOOCCCCCCCCCCOOOOOKKOOOOK.", // 21
        "....KOOOOCCCCCCCCCCOOOOOKKDOOOK.", // 22
        "....KOOOOCCCCCCCCCCOOODOKKDOOK..", // 23
        "....KOOOOCCCCCCCCCCOOODOKDOOK...", // 24
        ".....KOOOCCCCCCCCCCODDDDKOOK....", // 25
        ".....KDOOCCCCCCCCCCODDDDKOK.....", // 26
        ".....KDDKCCKCCKCCCCODDDDK.......", // 27
        "......KCCKCCKCCKCCCOOOOK........", // 28
        "......KCCKCCKCCKCCCKOOK.........", // 29
        "......KCCKCCKCCKCCCKKK..........", // 30
        ".......KK.KK.KK.KKKK............", // 31
    ], name: "cat_pounce_6")

    return [f1, f2, f3, f4, f5, f6]
}

func catRollFrames() -> [Grid] {
    // 6-frame happy roll onto the back:
    // 1: lying down on its side facing left.
    // 2: half-rolled, belly (C) showing.
    // 3-4: on its back, all four paws up and bent, wiggling 1px between 3 and 4, closed happy eyes.
    // 5: rolling back.
    // 6: lying on its side again (same as frame 1).
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        ".....KK....KK...................", // 16
        "....KOPK..KPOK..................", // 17
        "...KOOPPKKPOOK..................", // 18
        "...KOOOPOKOOOK..................", // 19
        "..KOOOOOOOOOOOK.................", // 20
        ".KOOOOOOOOOOOOOKKKKKKKKK........", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOKK......", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOK..KK.", // 23
        ".KOBBCPKOOOBBOOOOOOOOOOOOOOKKOOK", // 24
        "..KOOCCCOOOOOOCCCCCCCCOOOOOKKDOK", // 25
        "...KKDDDOOOOOOCCCCCCCCOOOODKKDOK", // 26
        "..KKKCCCOOOOOOCCCCCCCCOOODDKOOK.", // 27
        ".KCCCCKCKOOOOOCCCCCCCCOODDDKOK..", // 28
        ".KCCCCKCCKOOOOCCCCCCCCKCCKDDK...", // 29
        "..KKKKKCCKDDDDCCCCCCCCKCCKKK....", // 30
        ".......KKKKKKKKKKKKKKKKKK.......", // 31
    ], name: "cat_roll_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "................................", // 16
        "....KK....KK....................", // 17
        "...KOPK..KPOK.....KK......KK....", // 18
        "..KOOPPKKPOOK....KCCK....KCCK...", // 19
        "..KOOOPOKOOOK...KCCCK...KCCCK...", // 20
        ".KOOOOOOOOOOOKKKKCCCKKKKKCCCK...", // 21
        ".KOOOKKOOOKKOOKOOCCCCCCCCCCOK...", // 22
        ".KOBBCPKOBBOOOKOOCCCCCCCCCCOK...", // 23
        "..KOOCCCOOOOOOOKCCCCCCCCCCCCOK..", // 24
        "...KKDDDOOOOOOOCCCCCCCCCCCCOOK..", // 25
        "...KCCCKOOOOOOOCCCCCCCCCCCCOOK..", // 26
        "..KCCCCKOOOOOOOCCCCCCCCCCCOODKK.", // 27
        "..KCCCCKOOOOOOOCCCCCODDDDDDDOOOK", // 28
        "...KKKK.KOOOOOODDDDDDKCCKDDDOOK.", // 29
        ".........KDDDDDDDDDDDKCCKDDDDK..", // 30
        "..........KKKKKKKKKKKKKKKKKKK...", // 31
    ], name: "cat_roll_2")

    // Frame 3: on its back! Back resting on y=31, belly (C) up, all 4 paws up & bent, happy closed eyes
    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "............KK........KK........", // 15
        "...........KDDK..KK..KDDK..KK...", // 16
        "...........KDDK.KCCK.KDDK.KCCK..", // 17
        "............KDDKKCCK..KDDKKCCK..", // 18
        ".....KKKKKK..KCKCCCK...KCKCCCK..", // 19
        "...KKOOOOOOKKKCCCCCCCCCCCCCOCK..", // 20
        "..KOOOBBCPKOBBCCCCCCCCCCCCCOK...", // 21
        ".KOOOOOKKOOOKKCCCCCCCCCCCCCOK...", // 22
        ".KOOOOOOOOOOOOCCCCCCCCCCCCCOKK..", // 23
        "KKOOOOOOOOOOOOOCCCCCCCCCCCOODKK.", // 24
        "KOPKOOOOOOOOOOOCCCCCCCCCCOODKOOK", // 25
        "KOOPKOOOOOOOOOOOCCCCCCCCOOODKDOK", // 26
        ".KOPKOOOOOOOOOOOOCCCCCCOOODKKOK.", // 27
        "..KKKPOOKOOOOOOOOOODDDDDDKK.KK..", // 28
        "....KOPKDOOOOOOOOOOOOOOOOK......", // 29
        ".....KK.KDDDDDDDDDDDDDDDK.......", // 30
        ".........KKKKKKKKKKKKKKK........", // 31
    ], name: "cat_roll_3")

    // Frame 4: on its back, wiggling! All 4 paws moved 1px (air-paddle wiggle) + tail tip wag
    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................KK........KK....", // 15
        "...........KK..KCCK..KK..KCCK...", // 16
        "..........KDDK.KCCK.KDDK.KCCK...", // 17
        "...........KDDKKCCK..KDDKKCCK...", // 18
        ".....KKKKKK.KCKCCCK...KCKCCCK...", // 19
        "...KKOOOOOOKKKCCCCCCCCCCCCCOCK..", // 20
        "..KOOOBBCPKOBBCCCCCCCCCCCCCOK...", // 21
        ".KOOOOOKKOOOKKCCCCCCCCCCCCCOK...", // 22
        ".KOOOOOOOOOOOOCCCCCCCCCCCCCOKKK.", // 23
        "KKOOOOOOOOOOOOOCCCCCCCCCCCOOKOOK", // 24
        "KOPKOOOOOOOOOOOCCCCCCCCCCOODKDOK", // 25
        "KOOPKOOOOOOOOOOOCCCCCCCCOOODKKK.", // 26
        ".KOPKOOOOOOOOOOOOCCCCCCOOODK....", // 27
        "..KKKPOOKOOOOOOOOOODDDDDDKK.....", // 28
        "....KOPKDOOOOOOOOOOOOOOOOK......", // 29
        ".....KK.KDDDDDDDDDDDDDDDK.......", // 30
        ".........KKKKKKKKKKKKKKK........", // 31
    ], name: "cat_roll_4")

    // Frame 5: rolling back toward side-lying
    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "................................", // 16
        ".....KK....KK...................", // 17
        "....KOPK..KPOK.....KK......KK...", // 18
        "...KOOPPKKPOOK....KCCK....KCCK..", // 19
        "...KOOOPOKOOOK....KCCCK...KCCCK.", // 20
        "..KOOOOOOOOOOOKKKKCCCKKKKKCCCK..", // 21
        "..KOOOKKOOOKKOOKOOCCCCCCCCCCOK..", // 22
        "..KOBBCPKOBBOOOKOOCCCCCCCCCCOK..", // 23
        "...KOOCCCOOOOOOOKCCCCCCCCCCCCOK.", // 24
        "....KKDDDOOOOOOOCCCCCCCCCCCCOOK.", // 25
        "...KCCCKOOOOOOOOCCCCCCCCCCCCOOK.", // 26
        "..KCCCCKOOOOOOOOCCCCCCCCCCCOODKK", // 27
        "..KCCCCKOOOOOOOCCCCCODDDDDDDOOOK", // 28
        "...KKKK.KOOOOOODDDDDDKCCKDDDOOK.", // 29
        ".........KDDDDDDDDDDDKCCKDDDDK..", // 30
        "..........KKKKKKKKKKKKKKKKKKK...", // 31
    ], name: "cat_roll_5")

    return [f1, f2, f3, f4, f5, f1]
}

// ============================================================================
// CREAM/WHITE SHIBA DOG SPRITES (Chibi, rounded shiba ears, #2B2B2B outline)
// ============================================================================

func dogPeekFrames() -> [Grid] {
    // Lying flat on belly, head UPRIGHT (eyes level, ears up), BOTH front paws stretched left.
    // Head & both paws sit inside x = 0..19 (visible area); body trails off x = 20..31.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        ".......KKK......KKK.............", // 8
        "......KDDDK....KDDDK............", // 9
        "......KDOPOKKKKOPODK............", // 10
        ".....KOOOOOOOOOOOOOOK...........", // 11
        ".....KOOCCOOOOOOCCOOK...........", // 12
        ".....KOOOWKOOOOOWKOOK...........", // 13
        ".....KOOOKKOOOOOKKOOK...........", // 14
        ".....KCBCCCCKKCCCCBCK...........", // 15
        "......KCCCCCCCCCCCCOKKKKKKKK....", // 16
        ".......KKCCCCCCCCOOOOOOOOOOOKKK.", // 17
        "....KKKK.KCCCCCCOOOOOOOOOOOOOOKK", // 18
        "...KCCCCKKCCCCCCOOOOOOOOOOOOOOKK", // 19
        "..KCCCCCKKCCCCCCOOOOOOOOOOOOOOKK", // 20
        "..KCCCKKKCCKCCCCOOOOOOOOOOOOOOKK", // 21
        "...KKKKCCCCKCCCDDDDDDDDDDDDDDDKK", // 22
        "......KCCCCKCCCDDDDDDDDDDDDDDDKK", // 23
        ".......KKKKKKKKKKKKKKKKKKKKKKKKK", // 24
        "................................", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_peek_1")

    var f2 = f1
    // Frame 2: blink + tiny front paw wiggle
    stamp(&f2, x: 9, y: 13, [
        "OO",
        "KK",
    ])
    stamp(&f2, x: 16, y: 13, [
        "OO",
        "KK",
    ])
    stamp(&f2, x: 1, y: 17, [
        "...KKKK.",
        "..KCCCCK",
        ".KCCCCCK",
        ".KCCCKKK",
        "..KKKKCC",
        ".....KCC",
    ])
    return [f1, f2]
}

func dogIdleFrames() -> [Grid] {
    // Sitting facing viewer, cream/white shiba with eyebrow dots, paws on y=31, curled tail on right
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        ".......KKK..........KKK.........", // 6
        "......KDDDK........KDDDK........", // 7
        ".....KDOPODK......KDOPODK.......", // 8
        ".....KDOOOODKKKKKKDOOOODK.......", // 9
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 10
        "....KOOOOOCCOOOOOOCCOOOOOK......", // 11
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 12
        "...KOOOOOWKOOOOOOOOOWKOOOOK.....", // 13
        "...KOOOOOKKOOOOOOOOOKKOOOOK.....", // 14
        "...KOOCCCKKCCCCCCCCCKKCCOOK.....", // 15
        "...KCBCCCCCCCKKCCCCCCCCBCK......", // 16
        "....KCCCCCCCCCKCCCCCCCCCK.......", // 17
        ".....KCCCCCCCCCCCCCCCCCK........", // 18
        "......KKCCCCCCCCCCCCCKK.........", // 19
        ".......KOOCCCCCCCCCOOK..........", // 20
        "......KOOOCCCCCCCCCOOOK....KK...", // 21
        "......KOOOCCCCCCCCCOOOK...KCCK..", // 22
        "......KOOOCCCCCCCCCOOOK..KCOOK..", // 23
        "......KOOOCCCCCCCCCOOOK..KOOOK..", // 24
        "......KOOOCCCCCCCCCOOOK..KDOOK..", // 25
        "......KOOOCCCCCCCCCOOOK..KOOK...", // 26
        "......KOOOKCCCCCCKOOOOK.KOOK....", // 27
        "......KOOOKCOCKCCKOOOOKKOOK.....", // 28
        "......KCCCKCCCKCCKCCCCKOOK......", // 29
        "......KCCCKCCCKCCKCCCCKK........", // 30
        ".......KKK.KKK.KK.KKKK..........", // 31
    ], name: "dog_idle_1")

    var f2 = f1
    // Frame 2: happy tongue out!
    stamp(&f2, x: 14, y: 17, [
        "KPPK",
        "KPPK",
        " KK ",
    ])
    return [f1, f2]
}

func dogDrowsyFrames() -> [Grid] {
    // Sitting facing viewer, half-closed eyes; frame 2 head nods down 2px (no zZz)
    var f1 = dogIdleFrames()[0]
    stamp(&f1, x: 9, y: 13, [
        "DD",
        "KK",
        "CC",
    ])
    stamp(&f1, x: 20, y: 13, [
        "DD",
        "KK",
        "CC",
    ])

    var f2 = makeEmptyGrid()
    for y in 20..<32 {
        f2[y] = f1[y]
    }
    for y in 6...19 {
        for x in 0..<32 {
            let ch = f1[y][x]
            if ch != "." {
                f2[y + 2][x] = ch
            }
        }
    }
    stamp(&f2, x: 9, y: 15, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f2, x: 20, y: 15, [
        "OO",
        "KK",
        "CC",
    ])
    return [f1, f2]
}

func dogOldStandingFrame() -> Grid {
    // Preserved original standing frame for dogStretchFrames() so stretch.png stays unchanged.
    var g = makeEmptyGrid()
    let body: [String] = [
        "    KKK    KKK                  ",
        "   KDDDK  KDDDK                 ",
        "  KDOPODKKDOPODK                ",
        "  KDOOOODDOOOODK                ",
        " KOOOOOOOOOOOOOOK               ",
        " KOOCCOOOOOOCCOOK               ",
        " KOOOOOOOOOOOOOOK               ",
        " KOOOWKOOOOOWKOOK               ",
        " KOOOKKOOOOOKKOOK               ",
        " KCBKKCCCCCCCBOOK               ",
        "  KCCCCCCCCCCCCOK               ",
        "   KKCCCCCCCCOOOKKKKKKK         ",
        "     KOOOOOOOOOOOOOOOODKK       ",
        "     KOOOOOOOOOOOOOOOOOOOK      ",
        "     KOOCCCCCCCCOOOOOOOOOOK     ",
        "     KOOCCCCCCCCOOOOOOOOOOK     ",
        "      KKCCCCCCCCOOOOOOOOOK      ",
    ]
    stamp(&g, x: 1, y: 7, body)
    stamp(&g, x: 24, y: 14, [
        " KKK ",
        "KCCOK",
        "KCOOK",
        "KDOOK",
        " KOK ",
        " KK  ",
    ])
    let passA: [String] = [
        "   KOOOK     KOOOK  ",
        "   KOOOK     KOOOK  ",
        "   KOOOK     KOOOK  ",
        "   KCCCK     KCCCK  ",
        "   KCCK      KCCK   ",
        "   KCCK      KCCK   ",
        "    KK        KK    ",
    ]
    stamp(&g, x: 6, y: 24, [passA[0]])
    stamp(&g, x: 6, y: 25, passA)
    return g
}

func dogWalkBodyPattern() -> [String] {
    [
        "    KKK    KKK                  ", // 0
        "   KDDDK  KDDDK                 ", // 1
        "  KDOPODKKDOPODK                ", // 2
        "  KDOOOODDOOOODK                ", // 3
        " KOOOOOOOOOOOOOOK               ", // 4
        " KOOCCOOOOOOCCOOK               ", // 5
        " KOOOOOOOOOOOOOOK               ", // 6
        " KOOOWKOOOOOWKOOK               ", // 7
        " KOOOKKOOOOOKKOOK               ", // 8
        " KCBKKCCCCCCCBOOK               ", // 9
        "  KCCCCCCCCCCCCOK               ", // 10
        "   KKCCCCCCCCOOOKKKKKKK         ", // 11
        "     KOOOOOOOOOOOOOOOODKK       ", // 12
        "     KOOOOOOOOOOOOOOOOOOOK      ", // 13
        "     KOOCCCCCCCCOOOOOOOOOOK     ", // 14
        "     KOOCCCCCCCCOOOOOOOOOOK     ", // 15
        "      KKCCCCCCCCOOOOOOOOOK      ", // 16
        "        KKKKKKKKKKKKKKKKK       ", // 17
    ]
}

func dogTailPattern(sway: Int) -> [String] {
    // 5 gentle sway poses (-2..+2) for curled Shiba tail, base anchored to rump at x=25..26
    switch sway {
    case -2:
        return [
            "KKK   ",
            "KCCOK ",
            "KCOOK ",
            "KDOOK ",
            " KOK  ",
            " KK   ",
        ]
    case -1:
        return [
            " KKK  ",
            "KCCOK ",
            "KCOOK ",
            "KDOOK ",
            " KOK  ",
            " KK   ",
        ]
    case 1:
        return [
            "  KKK ",
            " KCCOK",
            " KCOOK",
            "KDOOK ",
            " KOK  ",
            " KK   ",
        ]
    case 2:
        return [
            "   KKK",
            "  KCCOK",
            " KCOOK",
            "KDOOK ",
            " KOK  ",
            " KK   ",
        ]
    default: // 0
        return [
            "  KKK ",
            " KCCOK",
            " KCOOK",
            "KDOOK ",
            " KOK  ",
            " KK   ",
        ]
    }
}

func stampDogLeg(_ g: inout Grid, anchorX: Int, bob: Int, phase: Int, isFar: Bool) {
    // 8-phase trot leg for Shiba dog.
    // Stance (phases 0..3): planted on y=31, foot moves +1 px right per frame to cancel -1 px sprite motion.
    // Swing (phases 4..7): lifted off ground (y=30 -> y=29 -> y=29 -> y=30) swinging back to contact.
    let raw: [String]
    switch phase {
    case 0: // contact (bob=0, y=25..31), sole at [anchor-1, anchor]
        raw = [
            "  KOOK  ",
            " KOOOK  ",
            "KOOOK   ",
            "KCCK    ",
            "KCCK    ",
            "KCCK    ",
            " KK     ",
        ]
    case 1: // early pass (bob=-1, y=24..31), sole at [anchor, anchor+1]
        raw = [
            "  KOOK  ",
            "  KOOK  ",
            " KOOOK  ",
            " KOOK   ",
            " KCCK   ",
            " KCCK   ",
            " KCCK   ",
            "  KK    ",
        ]
    case 2: // late pass (bob=-1, y=24..31), sole at [anchor+1, anchor+2]
        raw = [
            "  KOOK  ",
            "  KOOK  ",
            "  KOOK  ",
            "  KOOK  ",
            "  KCCK  ",
            "  KCCK  ",
            "  KCCK  ",
            "   KK   ",
        ]
    case 3: // push-off (bob=0, y=25..31), sole at [anchor+2, anchor+3]
        raw = [
            "  KOOK  ",
            "  KOOOK ",
            "   KOOOK",
            "   KCCK ",
            "   KCCK ",
            "   KCCK ",
            "    KK  ",
        ]
    case 4: // lift (bob=0, y=25..30), sole at [anchor+3, anchor+4]
        raw = [
            "  KOOK  ",
            "  KOOOK ",
            "   KOOOK",
            "    KCCK",
            "    KCCK",
            "     KK ",
        ]
    case 5: // mid-swing (bob=-1, y=24..29), sole at [anchor+2, anchor+3]
        raw = [
            "  KOOK  ",
            "  KOOK  ",
            "  KOOOK ",
            "   KOOK ",
            "   KCCK ",
            "    KK  ",
        ]
    case 6: // swing forward (bob=-1, y=24..29), sole at [anchor, anchor+1]
        raw = [
            "  KOOK  ",
            "  KOOK  ",
            " KOOOK  ",
            " KOOK   ",
            " KCCK   ",
            "  KK    ",
        ]
    default: // phase 7: reach forward (bob=0, y=25..30), sole at [anchor-1, anchor]
        raw = [
            "  KOOK  ",
            " KOOOK  ",
            "KOOOK   ",
            "KCCK    ",
            "KCCK    ",
            " KK     ",
        ]
    }
    let pattern: [String] = isFar
        ? raw.map { $0.replacingOccurrences(of: "O", with: "D").replacingOccurrences(of: "C", with: "D") }
        : raw
    stamp(&g, x: anchorX - 2, y: 25 + bob, pattern)
}

func dogWalkFrames() -> [Grid] {
    // 8-frame 4-legged diagonal trot facing LEFT.
    // Diagonal Pair A: front-near (FN) + back-far (BF) at phase f.
    // Diagonal Pair B: front-far (FF) + back-near (BN) at phase (f + 4) % 8.
    let bobs     = [0, -1, -1, 0, 0, -1, -1, 0]
    let tailSway = [0,  1,  2, 1, 0, -1, -2, -1]
    let body = dogWalkBodyPattern()

    return (0..<8).map { f in
        let bob = bobs[f]
        let pairA = f
        let pairB = (f + 4) % 8
        var g = makeEmptyGrid()

        // 1. Tail behind rump
        stamp(&g, x: 24, y: 15 + bob, dogTailPattern(sway: tailSway[f]))
        // 2. Far legs (shaded D, offset 1px left, behind belly outline)
        stampDogLeg(&g, anchorX: 8,  bob: bob, phase: pairB, isFar: true)  // front-far
        stampDogLeg(&g, anchorX: 20, bob: bob, phase: pairA, isFar: true)  // back-far
        // 3. Body & head (steady <=1px bob)
        stamp(&g, x: 1, y: 8 + bob, body)
        // 4. Near legs (O/C fill, in front of belly outline)
        stampDogLeg(&g, anchorX: 9,  bob: bob, phase: pairA, isFar: false) // front-near
        stampDogLeg(&g, anchorX: 21, bob: bob, phase: pairB, isFar: false) // back-near
        return g
    }
}

func dogTurnFrames() -> [Grid] {
    // 3 frames: 0) standing side view facing left, 1) 3/4 view turning toward viewer, 2) standing front view
    var f0 = makeEmptyGrid()
    let farStand: [String] = [
        "KDDK",
        "KDDK",
        "KDDK",
        "KDDK",
        "KDDK",
        "KDDK",
        " KK ",
    ]
    let nearStand: [String] = [
        "KOOK",
        "KOOK",
        "KOOK",
        "KCCK",
        "KCCK",
        "KCCK",
        " KK ",
    ]
    stamp(&f0, x: 24, y: 15, dogTailPattern(sway: 0))
    stamp(&f0, x: 7,  y: 25, farStand)
    stamp(&f0, x: 19, y: 25, farStand)
    stamp(&f0, x: 1,  y: 8,  dogWalkBodyPattern())
    stamp(&f0, x: 10, y: 25, nearStand)
    stamp(&f0, x: 22, y: 25, nearStand)

    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "......KKK........KKK............", // 7
        ".....KDDDK......KDDDK...........", // 8
        "....KDOPODK....KDOPODK..........", // 9
        "....KDOOOODKKKKDOOOODK..........", // 10
        "...KOOOOOOOOOOOOOOOOOOK.........", // 11
        "...KOOOCCOOOOOOCCOOOOOK.........", // 12
        "...KOOOOOOOOOOOOOOOOOOK.........", // 13
        "...KOOOWKOOOOOOOWKOOOOK.........", // 14
        "...KOOOKKOOOOOOOKKOOOOK.........", // 15
        "...KCBCCCCCCKKCCCCCCBCK.........", // 16
        "....KCCCCCCCCKCCCCCCCK..........", // 17
        ".....KKCCCCCCCCCCCCCKK..........", // 18
        "......KOOCCCCCCCCCCOOOKKK...KK..", // 19
        "......KOOCCCCCCCCCCOOOOOOK.KCCK.", // 20
        "......KOOCCCCCCCCCCOOOOOOKKCOOK.", // 21
        "......KOOCCCCCCCCCCOOOOOOKKDOOK.", // 22
        "......KOOCCCCCCCCCCOOOOOOKKOOK..", // 23
        ".......KOOKKKKKKKKKOOOOOKKOOK...", // 24
        ".......KOOK..KOOK.KDDKOOKKK.....", // 25
        ".......KOOK..KOOK.KDDKOOK.......", // 26
        ".......KOOK..KOOK.KDDKOOK.......", // 27
        ".......KCCK..KCCK.KDDKCCK.......", // 28
        ".......KCCK..KCCK.KDDKCCK.......", // 29
        ".......KCCK..KCCK.KDDKCCK.......", // 30
        "........KK....KK...KK.KK........", // 31
    ], name: "dog_turn_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        ".......KKK..........KKK.........", // 6
        "......KDDDK........KDDDK........", // 7
        ".....KDOPODK......KDOPODK.......", // 8
        ".....KDOOOODKKKKKKDOOOODK.......", // 9
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 10
        "....KOOOOOCCOOOOOOCCOOOOOK......", // 11
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 12
        "...KOOOOOWKOOOOOOOOOWKOOOOK.....", // 13
        "...KOOOOOKKOOOOOOOOOKKOOOOK.....", // 14
        "...KOOCCCKKCCCCCCCCCKKCCOOK.....", // 15
        "...KCBCCCCCCCKKCCCCCCCCBCK......", // 16
        "....KCCCCCCCCCKCCCCCCCCCK.......", // 17
        ".....KCCCCCCCCCCCCCCCCCK........", // 18
        "......KKCCCCCCCCCCCCCKK.........", // 19
        ".......KOOCCCCCCCCCOOK..........", // 20
        "......KOOOCCCCCCCCCOOOK....KK...", // 21
        "......KOOOCCCCCCCCCOOOK...KCCK..", // 22
        "......KOOOCCCCCCCCCOOOK..KCOOK..", // 23
        "......KOOOCCCCCCCCCOOOK..KDOOK..", // 24
        "......KKKKOOKKKKKKOOKKKK.KOOK...", // 25
        "......KDDKOOK....KOOKDDKKOOK....", // 26
        "......KDDKOOK....KOOKDDKKK......", // 27
        "......KDDKCCK....KCCKDDK........", // 28
        "......KDDKCCK....KCCKDDK........", // 29
        ".......KKKCCK....KCCKKK.........", // 30
        "..........KK......KK............", // 31
    ], name: "dog_turn_2")

    return [f0, f1, f2]
}

func dogJumpFrames() -> [Grid] {
    // 4 frames: 0) crouch facing left (2px lower), 1) diagonal launch up-left,
    // 2) airborne vertical reaching up, 3) ledge grab at y=0..3 matching hang.png frame 1.
    var f0 = makeEmptyGrid()
    let farCrouch: [String] = [
        "KDDK",
        "KDDK",
        "KDDK",
        "KDDK",
        " KK ",
    ]
    let nearCrouch: [String] = [
        "KOOK",
        "KOOK",
        "KCCK",
        "KCCK",
        " KK ",
    ]
    stamp(&f0, x: 24, y: 17, dogTailPattern(sway: 1))
    stamp(&f0, x: 7,  y: 27, farCrouch)
    stamp(&f0, x: 20, y: 27, farCrouch)
    stamp(&f0, x: 1,  y: 10, dogWalkBodyPattern())
    stamp(&f0, x: 9,  y: 27, nearCrouch)
    stamp(&f0, x: 22, y: 27, nearCrouch)

    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "......KKK....KKK................", // 2
        ".....KDDDK..KDDDK...............", // 3
        "....KDOPODKKDOPODK..............", // 4
        "....KDOOOODDOOOODK..............", // 5
        "...KOOOOOOOOOOOOOOK.............", // 6
        "...KOOCCOOOOOOCCOOK.............", // 7
        "...KOOOOOOOOOOOOOOK.............", // 8
        "...KOOOWKOOOOOWKOOK.............", // 9
        "...KOOOKKOOOOOKKOOK.............", // 10
        "...KCBKKCCCCCCCBOOK.............", // 11
        "....KCCCCCCCCCCCCOK.............", // 12
        ".KK..KKCCCCCCCCOOOKK............", // 13
        "KDDKKKOOOOOOOOOOOOOOKK..........", // 14
        "KDDKCCKOOCCCCCCCCOOOOOK.........", // 15
        ".KKCCCKOOCCCCCCCCOOOOOOK........", // 16
        "..KCCKOOCCCCCCCCOOOOOOOK...KK...", // 17
        "...KOOKOOCCCCCCCCOOOOOOOK.KCCK..", // 18
        "....KK.KOOCCCCCCCCOOOOOOKKCOOK..", // 19
        "........KOOCCCCCCCCOOOOOKKDOOK..", // 20
        ".........KKCCCCCCCCOOOOOKKOOK...", // 21
        "...........KKKKKKKKOOOOOKKK.....", // 22
        ".................KDDKOOK........", // 23
        "..................KDDKOOK.......", // 24
        "...................KDDKOOK......", // 25
        "....................KDDKCCK.....", // 26
        ".....................KKKCCK.....", // 27
        "........................KCCK....", // 28
        ".........................KCCK...", // 29
        "..........................KK....", // 30
        "................................", // 31
    ], name: "dog_jump_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "........KKK..........KKK........", // 3
        ".......KCCCK........KCCCK.......", // 4
        ".......KCCCK........KCCCK.......", // 5
        ".......KCOKK........KKOCK.......", // 6
        "......KDDDK..KKKKKK..KDDDK......", // 7
        "......KDOPOKOOOOOOOOOKOPDK......", // 8
        "......KOOCCOOOOOOOOOOCCOOK......", // 9
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 10
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 11
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 12
        ".....KOOCCCKKCCCCCCKKCCOOOK.....", // 13
        ".....KCBCCCCCCKKCCCCCCCBCK......", // 14
        "......KCCCCCCCCCCCCCCCCCK.......", // 15
        ".......KKCCCCCCCCCCCCCKK........", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KOOCCCCCCCCCCCOOK.......", // 19
        "........KOOCCCCCCCCCCCOOK.......", // 20
        "........KOOCCCCCCCCCCCOOK.......", // 21
        "........KOOCCCCCCCCCCCOOK.......", // 22
        "........KOOCCCCCCCCCCCOOK.......", // 23
        ".........KOOOOOOOOOOOOOK..KK....", // 24
        ".........KOOOKKKKKKKOOOK.KCCK...", // 25
        ".........KCCCK.....KCCCK.KDOK...", // 26
        ".........KCCCK.....KCCCK.KOOK...", // 27
        ".........KCCCK.....KCCCK..KK....", // 28
        "..........KKK.......KKK.........", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_jump_2")

    // Frame 3: preserved original ledge-grab frame so jump.png stays unchanged.
    let f3 = parseGrid([
        "........KKK..........KKK........", // 0
        ".......KCCCK........KCCCK.......", // 1
        ".......KCCCK........KCCCK.......", // 2
        ".......KCOKK........KKOCK.......", // 3
        "......KDDDK..KKKKKK..KDDDK......", // 4
        "......KDOPOKOOOOOOOOOKOPDK......", // 5
        "......KOOCCOOOOOOOOOOCCOOK......", // 6
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 7
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 8
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 9
        ".....KOOCCCKKCCCCCCKKCCOOOK.....", // 10
        ".....KCBCCCCCCKKCCCCCCCBCK......", // 11
        "......KCCCCCCCCCCCCCCCCCK.......", // 12
        ".......KKCCCCCCCCCCCCCKK........", // 13
        "........KOOCCCCCCCCCCCOOK.......", // 14
        "........KOOCCCCCCCCCCCOOK.......", // 15
        "........KOOCCCCCCCCCCCOOK.......", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KOOCCCCCCCCCCCOOK.......", // 19
        "........KOOCCCCCCCCCCCOOK.......", // 20
        ".........KOOOOOOOOOOOOOK..KK....", // 21
        ".........KOOOKKKKKKKOOOK.KCCK...", // 22
        ".........KCCCK.....KCCCK.KDOK...", // 23
        ".........KCCCK.....KCCCK.KOOK...", // 24
        "..........KKK.......KKK...KK....", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_jump_3")
    return [f0, f1, f2, f3]
}

func dogSleepFrames() -> [Grid] {
    // Curled up in a round donut/loaf shape, eyes closed, fluffy tail wrapped, bottom row y=31
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "..........KKKKKKKKKK............", // 16
        "........KKOOOOOOOOOOKK..........", // 17
        "......KKOOOOOOOOOOOOOOKK........", // 18
        ".....KOOOKKKOOOOOOOOOOOOK.......", // 19
        "....KOOOKDDKOOOOOOOOOOOOOK......", // 20
        "...KOOOOKOOOKOOOOOOOOOOOOOK.....", // 21
        "...KOOOOOCCOOOOCCOOOOOOOOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOCBBKKCCCBBOOOOOOOKKKOK....", // 24
        "..KOOOOCCCCCCCCOOOOOOKCCCOK.....", // 25
        "..KOOOOOCCCCCCOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KOOOOOOKKKKKKKKKCCCCOOK......", // 28
        "....KOOOOOCCCCCCCCCCCCOOK.......", // 29
        ".....KKOOOOOOOOOOOOOOOKK........", // 30
        ".......KKKKKKKKKKKKKKKK.........", // 31
    ], name: "dog_sleep_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "..........KKKKKKKKKK............", // 15
        "........KKOOOOOOOOOOKK..........", // 16
        "......KKOOOOOOOOOOOOOOKK........", // 17
        ".....KOOOOOOOOOOOOOOOOOOOK......", // 18
        "....KOOOKKKOOOOOOOOOOOOOOK......", // 19
        "...KOOOKDDKOOOOOOOOOOOOOOOK.....", // 20
        "...KOOOOKOOOKOOOOOOOOOOOOOK.....", // 21
        "..KOOOOOOCCOOOOCCOOOOOOOOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOCBBKKCCCBBOOOOOOOKKKOK....", // 24
        "..KOOOOCCCCCCCCOOOOOOKCCCOK.....", // 25
        "..KOOOOOCCCCCCOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KOOOOOOKKKKKKKKKCCCCOOK......", // 28
        "....KOOOOOCCCCCCCCCCCCOOK.......", // 29
        ".....KKOOOOOOOOOOOOOOOKK........", // 30
        ".......KKKKKKKKKKKKKKKK.........", // 31
    ], name: "dog_sleep_2")

    return [f1, f2]
}

func dogHangFrames() -> [Grid] {
    // Hanging from a ledge by two front paws at y=0..3, body dangles straight down facing viewer.
    let f1 = parseGrid([
        "........KKK..........KKK........", // 0
        ".......KCCCK........KCCCK.......", // 1
        ".......KCCCK........KCCCK.......", // 2
        ".......KCOKK........KKOCK.......", // 3
        "......KDDDK..KKKKKK..KDDDK......", // 4
        "......KDOPOKOOOOOOOOOKOPDK......", // 5
        "......KOOCCOOOOOOOOOOCCOOK......", // 6
        ".....KOOOOOOOOOOOOOOOOOOOOK.....", // 7
        ".....KOOOOOWKOOOOOOWKOOOOOK.....", // 8
        ".....KOOOOOKKOOOOOOKKOOOOOK.....", // 9
        ".....KOOCCCKKCCCCCCKKCCOOOK.....", // 10
        ".....KCBCCCCCCKKCCCCCCCBCK......", // 11
        "......KCCCCCCCCCCCCCCCCCK.......", // 12
        ".......KKCCCCCCCCCCCCCKK........", // 13
        "........KOOCCCCCCCCCCCOOK.......", // 14
        "........KOOCCCCCCCCCCCOOK.......", // 15
        "........KOOCCCCCCCCCCCOOK.......", // 16
        "........KOOCCCCCCCCCCCOOK.......", // 17
        "........KOOCCCCCCCCCCCOOK.......", // 18
        "........KOOCCCCCCCCCCCOOK.......", // 19
        "........KOOCCCCCCCCCCCOOK.......", // 20
        ".........KOOOOOOOOOOOOOKKK......", // 21
        ".........KOOOKKKKKKKOOOKCCK.....", // 22
        ".........KCCCK.....KCCCKDOK.....", // 23
        ".........KCCCK.....KCCCKOOK.....", // 24
        "..........KKK.......KKK.KK......", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_hang_1")

    // Frame 2: hind legs swing right & tail hangs from rump swaying between legs
    var f2 = makeEmptyGrid()
    for y in 0..<21 {
        f2[y] = f1[y]
    }
    stamp(&f2, x: 0, y: 21, [
        ".........KOOOOOOOOOOOOOK........", // 21
        "..........KOOOKKKKKKKOOOK.......", // 22
        "...........KCCCK.KOK.KCCCK......", // 23
        "...........KCCCKKDOK.KCCCK......", // 24
        "............KKK.KCCK..KKK.......", // 25
        ".................KK.............", // 26
    ])
    return [f1, f2]
}

func dogDoneFrames() -> [Grid] {
    // Everything done! Resting chin on ledge. ONLY head + two front paws (no body below).
    // Paws flat on bottom rows y=27..31, happy ^ ^ eyes & smile.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        ".......KKK..........KKK.........", // 14
        "......KDDDK........KDDDK........", // 15
        ".....KDOPODK......KDOPODK.......", // 16
        ".....KDOOOODKKKKKKDOOOODK.......", // 17
        "....KOOOOOCCOOOOOOCCOOOOOK......", // 18
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 19
        "...KOOOOOOKKOOOOOOKKOOOOOOK.....", // 20
        "...KOOOOOKOKOOOOOOKOKOOOOOK.....", // 21
        "...KOOCCCCCCCCCCCCCCCCCCOOK.....", // 22
        "...KCBCCCCCCCKKCCCCCCCCBCK......", // 23
        "....KCCCCCCCKCCKCCCCCCCCK.......", // 24
        "....KCCCCCCCCKKCCCCCCCCCK.......", // 25
        ".....KKCCCCCCCCCCCCCCCCKK.......", // 26
        "....KKK.KKKKKKKKKKKKKKKK.KKK....", // 27
        "...KCCCK................KCCCK...", // 28
        "..KCCCCCK..............KCCCCCK..", // 29
        "..KCCCCCK..............KCCCCCK..", // 30
        "...KKKKK................KKKKK...", // 31
    ], name: "dog_done_1")

    // Frame 2: right ear twitches slightly down-right + tiny smile shift
    var f2 = f1
    stamp(&f2, x: 18, y: 14, [
        ".........",
        "..KKK....",
        ".KDDDK...",
        "KKDOPODK.",
        "OOOOOOODK",
    ])
    return [f1, f2]
}

func dogGroomFrames() -> [Grid] {
    // 4 frames: sitting (feet on y=31), licking raised front paw
    let base = dogIdleFrames()[0]

    var f0 = base
    stamp(&f0, x: 10, y: 20, [
        "....",
        "KCCK",
        "KCCK",
        "KKKK",
    ])

    var f1 = base
    stamp(&f1, x: 9, y: 13, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f1, x: 20, y: 13, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f1, x: 11, y: 16, [
        ".KK.PP",
        "KCCKPP",
        "KCCKK.",
        ".KKK..",
    ])

    var f2 = base
    stamp(&f2, x: 9, y: 13, [
        "KK",
        "OO",
        "CC",
    ])
    stamp(&f2, x: 20, y: 13, [
        "KK",
        "OO",
        "CC",
    ])
    stamp(&f2, x: 10, y: 15, [
        ".KK.",
        "KCCK",
        "KCCK",
        ".KK.",
    ])

    var f3 = base
    stamp(&f3, x: 9, y: 13, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f3, x: 20, y: 13, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f3, x: 10, y: 19, [
        ".KK.",
        "KCCK",
        "KCCK",
        ".KK.",
    ])

    return [f0, f1, f2, f3]
}

func dogStretchFrames() -> [Grid] {
    // 4 frames: play-bow stretch facing LEFT (front paws reach left, rear end up, then back to standing)
    let standing = dogOldStandingFrame()

    let midBow = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "........................KKK.....", // 12
        ".......................KCCOK....", // 13
        ".......................KDOOK....", // 14
        "....KKK...KKK........KKOOOK.....", // 15
        "...KDDDK.KDDDK.....KKOOOOOOK....", // 16
        "..KDOPODKDOPODK...KOOOOOOOOOK...", // 17
        "..KOOOOOOOOOOOOK.KOOOOOOOOOOOK..", // 18
        "..KOOOWKOOOWKOOKKOOOOOOOOOOOOK..", // 19
        "..KOOOKKOOOKKOOKOOOOOOOOOOOOOK..", // 20
        "..KCBKKCCCCCCBOKOOOOOOOOOOOOOK..", // 21
        "...KCCCCCCCCCCOOOOOOOOOOOOOOOK..", // 22
        "....KKCCCCCCCCOCCCCCCCCOOOOOK...", // 23
        "......KOOOOOOOOCCCCCCCCOOOOK....", // 24
        ".....KOOOKOOOOOCCCCCCCCKOOOK....", // 25
        "....KCCCK..KKKKCCCCCCCCKOOOK....", // 26
        "...KCCCK.......KKKKKKKKKCCCK....", // 27
        "..KCCCK................KCCCK....", // 28
        "..KCCK.................KCCCK....", // 29
        "..KCCK.................KCCK.....", // 30
        "...KK...................KK......", // 31
    ], name: "dog_stretch_mid")

    let deepBow = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        ".........................KKK....", // 10
        "........................KCCOK...", // 11
        "........................KDOOK...", // 12
        ".......................KOOOK....", // 13
        ".....................KKOOOOK....", // 14
        "...................KKOOOOOOOK...", // 15
        "..................KOOOOOOOOOOK..", // 16
        ".....KKK...KKK...KOOOOOOOOOOOK..", // 17
        "....KDDDK.KDDDK.KOOOOOOOOOOOOK..", // 18
        "...KDOPODKDOPODKOOOOOOOOOOOOOK..", // 19
        "...KOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 20
        "...KOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 21
        "...KOOOKKOOOKKOKOOOOOOOOOOOOOK..", // 22
        "...KCBKKCCCCCCBOKOOOOOOOOOOOK...", // 23
        "....KCCCCCCCCCCOOCCCCCCCCOOK....", // 24
        ".....KKCCCCCCCCOOCCCCCCCCKOOOK..", // 25
        "....KCCCCKOOOOOOOCCCCCOCKKOOOK..", // 26
        "..KKCCCCCK.KKKKKKCCCCCCCCKCCCK..", // 27
        ".KCCCCCCCK.......KKKKKKKKKCCCK..", // 28
        ".KCCCCKKK................KCCCK..", // 29
        ".KCCCK...................KCCK...", // 30
        "..KKK.....................KK....", // 31
    ], name: "dog_stretch_deep")

    return [standing, midBow, deepBow, midBow]
}

func dogCheerFrames() -> [Grid] {
    // 4 frames (8 fps, loops twice):
    // 1. Crouch (2px lower than idle, feet on y=31, eyes open)
    // 2. Jump up (4px higher than idle, both front paws raised up, happy ^ ^ eyes, open smile)
    // 3. Top of jump (6px higher than idle, paws up high, tail up high, happy ^ ^ eyes, open smile)
    // 4. Landing (like frame 1 with happy ^ ^ eyes, feet on y=31)
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        ".......KKK..........KKK.........", // 8
        "......KDDDK........KDDDK........", // 9
        ".....KDOPODK......KDOPODK.......", // 10
        ".....KDOOOODKKKKKKDOOOODK.......", // 11
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 12
        "....KOOOOOCCOOOOOOCCOOOOOK......", // 13
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 14
        "...KOOOOOWKOOOOOOOOOWKOOOOK.....", // 15
        "...KOOOOOKKOOOOOOOOOKKOOOOK.....", // 16
        "...KOOCCCKKCCCCCCCCCKKCCOOK.....", // 17
        "...KCBCCCCCCCKKCCCCCCCCBCK......", // 18
        "....KCCCCCCCCCKCCCCCCCCCK.......", // 19
        ".....KCCCCCCCCCCCCCCCCCK........", // 20
        "......KKCCCCCCCCCCCCCKK.........", // 21
        "......KOOOCCCCCCCCCOOOK.........", // 22
        ".....KOOOOCCCCCCCCCOOOOK...KK...", // 23
        ".....KOOOOCCCCCCCCCOOOOK..KCCK..", // 24
        ".....KOOOOCCCCCCCCCOOOOK.KCOOK..", // 25
        ".....KOOOOCCCCCCCCCOOOOK.KOOOK..", // 26
        ".....KOOOKCCCCCCCCKOOOOK.KDOOK..", // 27
        ".....KOOOKCCKCCKCCKOOOOKKOOK....", // 28
        ".....KCCCKCCKCCKCCKCCCCKOOK.....", // 29
        ".....KCCCKCCKCCKCCKCCCCKK.......", // 30
        "......KKK.KK.KK.KK.KKKK.........", // 31
    ], name: "dog_cheer_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        ".......KKK..........KKK.........", // 2
        "......KDDDK........KDDDK........", // 3
        ".....KDOPODK......KDOPODK.......", // 4
        ".....KDOOOODKKKKKKDOOOODK.......", // 5
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 6
        "....KOOOOOCCOOOOOOCCOOOOOK......", // 7
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 8
        ".KKKOOOOOOKKOOOOOOKKOOOOOOKKK...", // 9
        "KCCKOOOOOKOOKOOOOKOOKOOOOOKCCK..", // 10
        "KCCKOOCCCCCCCCCCCCCCCCCCOOKCCK..", // 11
        "KOOKCBCCCCCCCKKKKCCCCCCCBCKOOK..", // 12
        ".KOOKCCCCCCCCKPPKCCCCCCCCKOOK...", // 13
        "..KOOKCCCCCCCCKKCCCCCCCCKOOK....", // 14
        "...KOOKKCCCCCCCCCCCCCCKKOOK.....", // 15
        "....KOOOOOCCCCCCCCCCOOOOOK......", // 16
        ".....KOOOOCCCCCCCCCCOOOOK...KK..", // 17
        "......KOOOCCCCCCCCCCOOOK...KCCK.", // 18
        "......KOOOCCCCCCCCCCOOOK..KCOOK.", // 19
        "......KOOOCCCCCCCCCCOOOK..KOOOK.", // 20
        "......KOOOCCCCCCCCCCOOOK..KDOOK.", // 21
        "......KOOOCCCCCCCCCCOOOK.KOOK...", // 22
        ".......KOOOKKKKKKKKOOOKKOOK.....", // 23
        ".......KOOOK......KOOOKKOOK.....", // 24
        ".......KCCCK......KCCCKOOK......", // 25
        "........KCCK......KCCKK.........", // 26
        ".........KK........KK...........", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_cheer_2")

    let f3 = parseGrid([
        ".......KKK..........KKK.........", // 0
        "......KDDDK........KDDDK........", // 1
        ".....KDOPODK......KDOPODK.......", // 2
        ".....KDOOOODKKKKKKDOOOODK.......", // 3
        "....KOOOOOOOOOOOOOOOOOOOOK......", // 4
        ".KK.KOOOOOCCOOOOOOCCOOOOOK.KK...", // 5
        "KCCKKOOOOOOOOOOOOOOOOOOOOKKCCK..", // 6
        "KCCKKOOOOOKKOOOOOOKKOOOOOKKCCK..", // 7
        "KOOKOOOOOKOOKOOOOKOOKOOOOOKOOK..", // 8
        "KOOKOOCCCCCCCCCCCCCCCCCCOOKOOK..", // 9
        "KOOKCBCCCCCCCKKKKCCCCCCCBCKOOK..", // 10
        ".KOOKCCCCCCCCKPPKCCCCCCCCKOOK...", // 11
        "..KOOKCCCCCCCCKKCCCCCCCCKOOK.KK.", // 12
        "...KOOKKCCCCCCCCCCCCCCKKOOK.KCCK", // 13
        "....KOOOOOCCCCCCCCCCOOOOOK.KCOOK", // 14
        ".....KOOOOCCCCCCCCCCOOOOK..KOOOK", // 15
        "......KOOOCCCCCCCCCCOOOK..KDOOK.", // 16
        "......KOOOCCCCCCCCCCOOOK.KDOOK..", // 17
        "......KOOOCCCCCCCCCCOOOK.KOOK...", // 18
        "......KOOOCCCCCCCCCCOOOKKOOK....", // 19
        "......KOOOCCCCCCCCCCOOOKKOOK....", // 20
        ".......KOOOKKKKKKKKOOOKKOOK.....", // 21
        ".......KOOOK......KOOOK.KK......", // 22
        ".......KCCCK......KCCCK.........", // 23
        "........KCCK......KCCK..........", // 24
        ".........KK........KK...........", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_cheer_3")

    var f4 = f1
    stamp(&f4, x: 9, y: 15, [
        "OKKO",
        "KOOK",
        "CCCC",
    ])
    stamp(&f4, x: 17, y: 15, [
        "OKKO",
        "KOOK",
        "CCCC",
    ])

    return [f1, f2, f3, f4]
}

func dogRunFrames() -> [Grid] {
    // 6-frame zoomies gallop facing LEFT, 4 legs, ears laid back, streaming Shiba tail, bob <= 2px.
    // F1: gathered hind contact (bob 0) -> F2: hind drive (bob -1) -> F3: extended airborne (bob -2)
    // -> F4: front strike (bob -1) -> F5: front support (bob 0) -> F6: gathered tuck (bob -1) -> loops to F1.
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        ".......KKK....KKK...............", // 11
        ".....KKDDDK.KKDDDK..............", // 12
        "....KDDOPODKKDOPODK.............", // 13
        "...KOOOOOOOOOOOOOOK.............", // 14
        "..KOOOCCOOOOOOCCOOK.............", // 15
        "..KOOOOOOOOOOOOOOOK.............", // 16
        "..KOOOWKOOOOOWKOOOK.............", // 17
        "..KOOOKKOOOOOKKOOOK.............", // 18
        "..KCBKKCCCCCCCBOOOK.............", // 19
        "...KCCCCCCCCCCCCOOKKKKK.........", // 20
        "....KKCCCCCCCCOOOOOOOODKK..KKK..", // 21
        ".....KOOOOOOOOOOOOOOOOOOOKKCCCK.", // 22
        ".....KOOCCCCCCCCOOOOOOOOOKKCOOK.", // 23
        ".....KOOCCCCCCCCOOOOOOOODKKDOOK.", // 24
        "......KKCCCCCCCCOOOOOOOOOKKKKK..", // 25
        ".......KDDKKOOK.KOOKKDDK........", // 26
        "........KDDKKCCKKOOK.KDDK.......", // 27
        ".........KK..KCCKCCK..KDDK......", // 28
        "..............KKKCCK...KDDK.....", // 29
        "................KCCK....KDK.....", // 30
        ".................KK......KK.....", // 31
    ], name: "dog_run_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "......KKK....KKK................", // 10
        "....KKDDDK.KKDDDK...............", // 11
        "...KDDOPODKKDOPODK..............", // 12
        "..KOOOOOOOOOOOOOOK..............", // 13
        ".KOOOCCOOOOOOCCOOK..............", // 14
        ".KOOOOOOOOOOOOOOOK..............", // 15
        ".KOOOWKOOOOOWKOOOK..............", // 16
        ".KOOOKKOOOOOKKOOOK..............", // 17
        ".KCBKKCCCCCCCBOOOK..............", // 18
        "..KCCCCKPPKCCCCOOKKKKKKK........", // 19
        "...KKCCCKKCCCCOOOOOOOOODKK..KKK.", // 20
        "....KOOOOOOOOOOOOOOOOOOOOOKKCCCK", // 21
        "....KOOCCCCCCCCOOOOOOOOOOOKKCOOK", // 22
        "....KOOCCCCCCCCOOOOOOOOOODKKDOK.", // 23
        ".....KKCCCCCCCCOOOOOOOOOOOKKKK..", // 24
        "....KDDKOOOK.......KDDKOOK......", // 25
        "...KDDKOOOK.........KDDKOOK.....", // 26
        "..KDDKCCCK...........KDDKCCK....", // 27
        "...KK.KCCK............KDDKCCK...", // 28
        ".......KK..............KDDKCCK..", // 29
        "........................KDK.KCK.", // 30
        ".........................KK..KK.", // 31
    ], name: "dog_run_2")

    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        ".....KKK....KKK.................", // 9
        "...KKDDDK.KKDDDK................", // 10
        "..KDDOPODKKDOPODK...............", // 11
        ".KOOOOOOOOOOOOOOK...............", // 12
        "KOOOCCOOOOOOCCOOK...............", // 13
        "KOOOOOOOOOOOOOOOK...............", // 14
        "KOOOWKOOOOOWKOOOK...............", // 15
        "KOOOKKOOOOOKKOOOK...............", // 16
        "KCBKKCCCCCCCBOOOK...............", // 17
        ".KCCCCKPPKCCCCOOKKKKKKKKK.......", // 18
        "..KKCCCKKCCCCOOOOOOOOOOODKKKKK..", // 19
        "...KOOOOOOOOOOOOOOOOOOOOOOKCCCK.", // 20
        "...KOOCCCCCCCCOOOOOOOOOOOOKKCOOK", // 21
        "...KOOCCCCCCCCOOOOOOOOOODKKDOOK.", // 22
        ".KK.KKCCCCCCCCOOOOOOOOOOOKKKKK..", // 23
        "KDDKKOOOK...............KDDKKOK.", // 24
        "KDDKCCCK.................KDDKOOK", // 25
        ".KKKCCK...................KDDKCK", // 26
        "...KCCK....................KDKCK", // 27
        "....KK......................KKKK", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_run_3")

    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "......KKK....KKK................", // 10
        "....KKDDDK.KKDDDK...............", // 11
        "...KDDOPODKKDOPODK..............", // 12
        "..KOOOOOOOOOOOOOOK..............", // 13
        ".KOOOCCOOOOOOCCOOK..............", // 14
        ".KOOOOOOOOOOOOOOOK..............", // 15
        ".KOOOWKOOOOOWKOOOK..............", // 16
        ".KOOOKKOOOOOKKOOOK..............", // 17
        ".KCBKKCCCCCCCBOOOK..........KKK.", // 18
        "..KCCCCKPPKCCCCOOKKKKKKK...KCCCK", // 19
        "...KKCCCKKCCCCOOOOOOOOODKK.KCOOK", // 20
        "....KOOOOOOOOOOOOOOOOOOOOOKKDOK.", // 21
        "....KOOCCCCCCCCOOOOOOOOOOOKKDOK.", // 22
        "....KOOCCCCCCCCOOOOOOOOOODKKKK..", // 23
        ".....KKCCCCCCCCOOOOOOOOOOOKK....", // 24
        "....KDDKOOOK........KOOKKDDK....", // 25
        "...KDDK.KOOK........KOOK.KDDK...", // 26
        "...KDDK.KCCK.........KCCK.KDDK..", // 27
        "...KDDK..KCCK.........KCCK.KDDK.", // 28
        "...KDDK..KCCK..........KK...KK..", // 29
        "...KDK...KCCK...................", // 30
        "....KK....KK....................", // 31
    ], name: "dog_run_4")

    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        ".......KKK....KKK...............", // 11
        ".....KKDDDK.KKDDDK..............", // 12
        "....KDDOPODKKDOPODK.............", // 13
        "...KOOOOOOOOOOOOOOK.............", // 14
        "..KOOOCCOOOOOOCCOOK.............", // 15
        "..KOOOOOOOOOOOOOOOK.............", // 16
        "..KOOOWKOOOOOWKOOOK.............", // 17
        "..KOOOKKOOOOOKKOOOK.............", // 18
        "..KCBKKCCCCCCCBOOOK.........KKK.", // 19
        "...KCCCCCCCCCCCCOOKKKKK....KCCCK", // 20
        "....KKCCCCCCCCOOOOOOOODKK.KCOOK.", // 21
        ".....KOOOOOOOOOOOOOOOOOOOKKDOOK.", // 22
        ".....KOOCCCCCCCCOOOOOOOOOKKDOK..", // 23
        ".....KOOCCCCCCCCOOOOOOOODKKOK...", // 24
        "......KKCCCCCCCCOOOOOOOOOKKK....", // 25
        "......KDDKKOOK...KDDKKOOK.......", // 26
        "......KDDK.KOOK.KDDK.KOOK.......", // 27
        "......KDDK.KCCK.KDDK.KCCK.......", // 28
        "......KDDK.KCCK.KDDK.KCCK.......", // 29
        "......KDK..KCCK..KK...KK........", // 30
        ".......KK...KK..................", // 31
    ], name: "dog_run_5")

    let f6 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        ".......KKK....KKK...............", // 10
        ".....KKDDDK.KKDDDK..............", // 11
        "....KDDOPODKKDOPODK.............", // 12
        "...KOOOOOOOOOOOOOOK.............", // 13
        "..KOOOCCOOOOOOCCOOK.............", // 14
        "..KOOOOOOOOOOOOOOOK.............", // 15
        "..KOOOWKOOOOOWKOOOK.............", // 16
        "..KOOOKKOOOOOKKOOOK.............", // 17
        "..KCBKKCCCCCCCBOOOK.............", // 18
        "...KCCCCCCCCCCCCOOKKKKK.........", // 19
        "....KKCCCCCCCCOOOOOOOODKK.......", // 20
        ".....KOOOOOOOOOOOOOOOOOOOKKKK...", // 21
        ".....KOOCCCCCCCCOOOOOOOOOKCCCK..", // 22
        ".....KOOCCCCCCCCOOOOOOOODKCOOK..", // 23
        "......KKCCCCCCCCOOOOOOOOOKKDOK..", // 24
        "........KDDKKOOKKOOKKDDK...KK...", // 25
        ".........KDDKOOKKOOKKDDK........", // 26
        ".........KDDKCCKKCCKKDDK........", // 27
        "..........KKKCCKKCCK.KK.........", // 28
        ".............KK..KK.............", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_run_6")

    return [f1, f2, f3, f4, f5, f6]
}

func dogPounceFrames() -> [Grid] {
    // 6-frame playful pounce facing LEFT:
    // 1-2: crouch low, rump up, wide eyes (W highlights), tail tip up.
    // 3: butt wiggle (rump shifted 1px).
    // 4: leap forward-left, airborne, stretched, front paws reaching.
    // 5: land with front paws together on ground at left, body still low.
    // 6: sit up proud (like idle, facing left/three-quarter).
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        ".........................KKK....", // 10
        "........................KCCCK...", // 11
        "........................KCOOK...", // 12
        "........................KDOOK...", // 13
        ".....KKK...KKK.........KOOOK....", // 14
        "....KDDDK.KDDDK......KKOOOOK....", // 15
        "...KDOPODKDOPODK...KKOOOOOOK....", // 16
        "...KDOOOODDOOODK..KOOOOOOOOOK...", // 17
        "..KOOOOOOOOOOOOOKKOOOOOOOOOOK...", // 18
        "..KOOCCOOOOOCCOOKOOOOOOOOOOOOK..", // 19
        "..KOOOOOOOOOOOOOKOOOOOOOOOOOOK..", // 20
        "..KOOOWKOOOOWKOOKOOOOOOOOOOOOK..", // 21
        "..KOOOKKOOOOKKOOKOOOOOOOOOOOOK..", // 22
        "..KCBKKCCCCCCBOOKOOOOOOOOOOODK..", // 23
        "...KCCCCCCCCCCCOOCCCCCCCCOOOK...", // 24
        "....KKCCCCCCCCOOOCCCCCCCCKOOOK..", // 25
        "...KOOOKOOOOOOOOOCCCCCCCCKOOOK..", // 26
        "..KCCCCCKOOOOOOOOKKKKKKKKOOOK...", // 27
        "..KCCCCCCK..KKKKK....KDDKCCCK...", // 28
        "..KCCCCKK............KDDKCCK....", // 29
        "..KCCCK...............KDKCCK....", // 30
        "...KKK.................KKKK.....", // 31
    ], name: "dog_pounce_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "........................KKK.....", // 10
        ".......................KCCCK....", // 11
        ".......................KCOOK....", // 12
        ".......................KDOOK....", // 13
        ".......................KOOOK....", // 14
        "....KKK...KKK........KKOOOOK....", // 15
        "...KDDDK.KDDDK.....KKOOOOOOK....", // 16
        "..KDOPODKDOPODK...KOOOOOOOOOK...", // 17
        "..KDOOOODDOOODK..KOOOOOOOOOOOK..", // 18
        ".KOOOOOOOOOOOOOKKOOOOOOOOOOOOK..", // 19
        ".KOOCCOOOOOCCOOKOOOOOOOOOOOOOK..", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOOOOOOK..", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOOOOK..", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOOODK..", // 23
        ".KCBKKCCCCCCBOOKOOOOOOOOOOODK...", // 24
        "..KCCCCCCCCCCCOOOCCCCCCCCOOOK...", // 25
        "...KKCCCCCCCCOOOOCCCCCCCCKOOOK..", // 26
        "..KOOOKOOOOOOOOOOKKKKKKKKOOOK...", // 27
        "..KCCCCCK..KKKKKK....KDDKCCCK...", // 28
        ".KCCCCCCK............KDDKCCK....", // 29
        ".KCCCCKK..............KDKCCK....", // 30
        "..KKKK.................KKKK.....", // 31
    ], name: "dog_pounce_2")

    // Frame 3: butt wiggle — head locked steady on bug, rump + hind legs + tail shifted 1px right/up
    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "..........................KKK...", // 9
        ".........................KCCCK..", // 10
        ".........................KCOOK..", // 11
        ".........................KDOOK..", // 12
        "........................KOOOK...", // 13
        "......................KKOOOOK...", // 14
        "....KKK...KKK.......KKOOOOOOK...", // 15
        "...KDDDK.KDDDK.....KOOOOOOOOOK..", // 16
        "..KDOPODKDOPODK...KOOOOOOOOOOK..", // 17
        "..KDOOOODDOOODK..KOOOOOOOOOOOOK.", // 18
        ".KOOOOOOOOOOOOOKKOOOOOOOOOOOOOK.", // 19
        ".KOOCCOOOOOCCOOKOOOOOOOOOOOOOOK.", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOOOOOOOK.", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOOODDK.", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOODDK..", // 23
        ".KCBKKCCCCCCBOOKOOOOOOOOOOODK...", // 24
        "..KCCCCCCCCCCCOOOCCCCCCCCOOOK...", // 25
        "...KKCCCCCCCCOOOOCCCCCCCCKOOOK..", // 26
        "..KOOOKOOOOOOOOOOKKKKKKKK.KOOK..", // 27
        "..KCCCCCK..KKKKKK.....KDDKKCCK..", // 28
        ".KCCCCCCK.............KDDK.KCCK.", // 29
        ".KCCCCKK...............KDK.KCCK.", // 30
        "..KKKK..................KK..KK..", // 31
    ], name: "dog_pounce_3")

    // Frame 4: leap forward-left! Airborne, stretched, both front paws reaching forward-left
    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        ".....KKK...KKK..................", // 7
        "....KDDDK.KDDDK.................", // 8
        "...KDOPODKDOPODK................", // 9
        "...KDOOOODDOOODK................", // 10
        "..KOOOOOOOOOOOOOK...............", // 11
        "..KOOCCOOOOOCCOOK...............", // 12
        "..KOOOOOOOOOOOOOK...............", // 13
        "..KOOOWKOOOOWKOOK...............", // 14
        "..KOOOKKOOOOKKOOK...............", // 15
        "..KCBKKCCCCCCBOOK...............", // 16
        "...KCCCCCCCCCCCOOOKKKKK.........", // 17
        ".KK.KKCCCCCCCCOOOOOOOOODKK..KKK.", // 18
        "KDDKKKOOOOOOOOOOOOOOOOOOOOKKCCCK", // 19
        "KDDKCCKOOCCCCCCCCOOOOOOOOOKKCOOK", // 20
        ".KKCCCKOOCCCCCCCCOOOOOOOODKKDOK.", // 21
        ".KCCCCKOOCCCCCCCCOOOOOOOOOKKKK..", // 22
        "..KKKK..KKKKKKKKK......KDDKKOOK.", // 23
        "........................KDDKOOOK", // 24
        ".........................KDDKCCK", // 25
        "..........................KKKCCK", // 26
        ".............................KK.", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_pounce_4")

    // Frame 5: land with front paws together on the ground at left, body still low
    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "..........................KKK...", // 12
        ".........................KCCCK..", // 13
        ".........................KCOOK..", // 14
        "....KKK...KKK...........KDOOK...", // 15
        "...KDDDK.KDDDK.........KOOOK....", // 16
        "..KDOPODKDOPODK.......KOOOK.....", // 17
        "..KDOOOODDOOODK......KOOOK......", // 18
        ".KOOOOOOOOOOOOOKKKKKKOOOOK......", // 19
        ".KOOCCOOOOOCCOOKOOOOOOOOOK......", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOOOK.....", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOK.....", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOK.....", // 23
        ".KCBKKCCCCCCBOOKOOOOOOOOODK.....", // 24
        "..KCCCCCCCCCCCOOOCCCCCCCCOK.....", // 25
        "...KKCCCCCCCCOOOOCCCCCCCCOK.....", // 26
        "..KKKKOOKOOOOOOOOKKKKKKKOOK.....", // 27
        ".KCCCCKOOK.KKKKKK....KDDKOOK....", // 28
        ".KCCCCKCCK...........KDDKCCK....", // 29
        ".KCCCCKCCK...........KDDKCCK....", // 30
        "..KKKK.KK.............KK.KK.....", // 31
    ], name: "dog_pounce_5")

    // Frame 6: sit up proud (like idle, facing left/three-quarter)
    let f6 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        ".....KKK........KKK.............", // 7
        "....KDDDK......KDDDK............", // 8
        "...KDOPODK....KDOPODK...........", // 9
        "...KDOOOODKKKKDOOOODK...........", // 10
        "..KOOOOOOOOOOOOOOOOOOK..........", // 11
        "..KOOOCCOOOOOOCCOOOOOK..........", // 12
        "..KOOOOOOOOOOOOOOOOOOK..........", // 13
        "..KOOOWKOOOOOOOWKOOOOK..........", // 14
        "..KOOOKKOOOOOOOKKOOOOK..........", // 15
        "..KCBCCCCCCKKCCCCCCBCK..........", // 16
        "...KCCCCCCCCKCCCCCCCK...........", // 17
        "....KKCCCCCCCCCCCCCKK...........", // 18
        ".....KOOCCCCCCCCCCOOOKKK...KK...", // 19
        ".....KOOCCCCCCCCCCOOOOOOK.KCCK..", // 20
        ".....KOOCCCCCCCCCCOOOOOOKKCOOK..", // 21
        ".....KOOCCCCCCCCCCOOOOOOKKDOOK..", // 22
        ".....KOOCCCCCCCCCCOOOOOOKKOOK...", // 23
        ".....KOOCCCCCCCCCCOOOOOOKKOOK...", // 24
        ".....KOOOKCCCCCCCCOOOOOKKOOK....", // 25
        ".....KOOOKCCKCCKCCOOOOOKKK......", // 26
        ".....KOOOKCCKCCKCCOOOOOK........", // 27
        ".....KCCCKCCKCCKCCOOOOK.........", // 28
        ".....KCCCKCCKCCKCCCKOK..........", // 29
        ".....KCCCKCCKCCKCCCKK...........", // 30
        "......KKK.KK.KK.KKKK............", // 31
    ], name: "dog_pounce_6")

    return [f1, f2, f3, f4, f5, f6]
}

func dogRollFrames() -> [Grid] {
    // 6-frame happy roll onto the back:
    // 1: lying down on its side facing left.
    // 2: half-rolled, belly (C) showing.
    // 3-4: on its back, all four paws up and bent, wiggling 1px between 3 and 4, closed happy eyes.
    // 5: rolling back.
    // 6: lying on its side again (same as frame 1).
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "....KKK...KKK...................", // 15
        "...KDDDK.KDDDK..................", // 16
        "..KDOPODKDOPODK.................", // 17
        "..KDOOOODDOOODK.................", // 18
        ".KOOOOOOOOOOOOOK................", // 19
        ".KOOCCOOOOOCCOOKKKKKKKKK........", // 20
        ".KOOOOOOOOOOOOOKOOOOOOOOKK......", // 21
        ".KOOOWKOOOOWKOOKOOOOOOOOOOK..KK.", // 22
        ".KOOOKKOOOOKKOOKOOOOOOOOOOOKKCCK", // 23
        ".KCBKKCCCCCCBOOOOOOOOOOOOOOKKCOK", // 24
        "..KCCCCCCCCCCOOCCCCCCCCOOOOKKDOK", // 25
        "...KKCCCCCCCCOOCCCCCCCCOOODKOOK.", // 26
        "..KKKOOOOOOOOOOCCCCCCCCOODDKOK..", // 27
        ".KCCCCKOKOOOOOOCCCCCCCCOODDKOK..", // 28
        ".KCCCCKCCKOOOOOCCCCCCCCKCCKODK..", // 29
        "..KKKKKCCKOOOOOCCCCCCCCKCCKKK...", // 30
        ".......KKKKKKKKKKKKKKKKKKK......", // 31
    ], name: "dog_roll_1")

    let f2 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "...KKK...KKK....................", // 16
        "..KDDDK.KDDDK.....KK......KK....", // 17
        ".KDOPODKDOPODK...KCCK....KCCK...", // 18
        ".KDOOOODDOOODK..KCCCK...KCCCK...", // 19
        ".KOOCCOOOOCCOOKKKOOCKKKKKOOCK...", // 20
        ".KOOOKKOOOKKOOKOOCCCCCCCCCCOK...", // 21
        ".KCBKKCCCCCCBOKOOCCCCCCCCCCOK...", // 22
        "..KCCCCCCCCCCCOKCCCCCCCCCCCCOK..", // 23
        "...KKCCCCCCCCOOCCCCCCCCCCCCOOK..", // 24
        "...KOOOKOOOOOOOCCCCCCCCCCCCOOK..", // 25
        "..KCCCCKOOOOOOOCCCCCCCCCCCOODKK.", // 26
        "..KCCCCKOOOOOOOCCCCCODDDDDDOCCCK", // 27
        "...KKKK.KOOOOOODDDDDDKCCKDDCOOK.", // 28
        ".........KOOOOOOOOOOOKCCKDDDOK..", // 29
        "..........KDDDDDDDDDDKCCKDDDK...", // 30
        "...........KKKKKKKKKKKKKKKKK....", // 31
    ], name: "dog_roll_2")

    // Frame 3: on its back! Back resting on y=31, belly (C) up, all 4 paws up & bent, happy closed eyes
    let f3 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "............KK........KK........", // 15
        "...........KDDK..KK..KDDK..KK...", // 16
        "...........KDDK.KCCK.KDDK.KCCK..", // 17
        "............KDDKKCCK..KDDKKCCK..", // 18
        ".....KKKKKK..KOKOOCK...KOKOOCK..", // 19
        "...KKCCCCCCKKKCCCCCCCCCCCCCOOK..", // 20
        "..KCCCBKKCCCBCCCCCCCCCCCCCCOK...", // 21
        ".KOOOOOKKOOOKKCCCCCCCCCCCCCOK...", // 22
        ".KOOOCCOOOOOCCOCCCCCCCCCCCCOKK..", // 23
        "KKOOOOOOOOOOOOOCCCCCCCCCCCOODKK.", // 24
        "KDDKOOOOOOOOOOOCCCCCCCCCCOODKCCK", // 25
        "KDOPKOOOOOOOOOOOCCCCCCCCOOODKCOK", // 26
        ".KDDKOOOOOOOOOOOOCCCCCCOOODKKOK.", // 27
        "..KKKDDKOOOOOOOOOOODDDDDDKK.KK..", // 28
        "....KDDKOOOOOOOOOOOOOOOOOK......", // 29
        ".....KK.KDDDDDDDDDDDDDDDK.......", // 30
        ".........KKKKKKKKKKKKKKK........", // 31
    ], name: "dog_roll_3")

    // Frame 4: on its back, wiggling! All 4 paws moved 1px (air-paddle wiggle) + tail tip wag
    let f4 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................KK........KK....", // 15
        "...........KK..KCCK..KK..KCCK...", // 16
        "..........KDDK.KCCK.KDDK.KCCK...", // 17
        "...........KDDKKOOK..KDDKKOOK...", // 18
        ".....KKKKKK.KOKOOCK...KOKOOCK...", // 19
        "...KKCCCCCCKKKCCCCCCCCCCCCCOOK..", // 20
        "..KCCCBKKCCCBCCCCCCCCCCCCCCOK...", // 21
        ".KOOOOOKKOOOKKCCCCCCCCCCCCCOK...", // 22
        ".KOOOCCOOOOOCCOCCCCCCCCCCCCOKKK.", // 23
        "KKOOOOOOOOOOOOOCCCCCCCCCCCOOKCCK", // 24
        "KDDKOOOOOOOOOOOCCCCCCCCCCOODKCOK", // 25
        "KDOPKOOOOOOOOOOOCCCCCCCCOOODKKK.", // 26
        ".KDDKOOOOOOOOOOOOCCCCCCOOODK....", // 27
        "..KKKDDKOOOOOOOOOOODDDDDDKK.....", // 28
        "....KDDKOOOOOOOOOOOOOOOOOK......", // 29
        ".....KK.KDDDDDDDDDDDDDDDK.......", // 30
        ".........KKKKKKKKKKKKKKK........", // 31
    ], name: "dog_roll_4")

    // Frame 5: rolling back toward side-lying
    let f5 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "................................", // 7
        "................................", // 8
        "................................", // 9
        "................................", // 10
        "................................", // 11
        "................................", // 12
        "................................", // 13
        "................................", // 14
        "................................", // 15
        "....KKK...KKK...................", // 16
        "...KDDDK.KDDDK.....KK......KK...", // 17
        "..KDOPODKDOPODK...KCCK....KCCK..", // 18
        "..KDOOOODDOOODK...KCCCK...KCCCK.", // 19
        "..KOOCCOOOOCCOOKKKOOCKKKKKOOCK..", // 20
        "..KOOOKKOOOKKOOKOOCCCCCCCCCCOK..", // 21
        "..KCBKKCCCCCCBOKOOCCCCCCCCCCOK..", // 22
        "...KCCCCCCCCCCCOKCCCCCCCCCCCCOK.", // 23
        "....KKCCCCCCCCOOCCCCCCCCCCCCOOK.", // 24
        "...KOOOKOOOOOOOOCCCCCCCCCCCCOOK.", // 25
        "..KCCCCKOOOOOOOOCCCCCCCCCCCOODKK", // 26
        "..KCCCCKOOOOOOOCCCCCODDDDDDOCCCK", // 27
        "...KKKK.KOOOOOODDDDDDKCCKDDCOOK.", // 28
        ".........KOOOOOOOOOOOKCCKDDDOK..", // 29
        "..........KDDDDDDDDDDKCCKDDDK...", // 30
        "...........KKKKKKKKKKKKKKKKK....", // 31
    ], name: "dog_roll_5")

    return [f1, f2, f3, f4, f5, f1]
}

// ============================================================================
// MAIN
// ============================================================================

let repoRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let spritesRoot = repoRoot.appendingPathComponent("Assets/Sprites", isDirectory: true)

let specs: [(pet: String, action: String, frames: [Grid], palette: [Character: RGBA])] = [
    ("cat", "peek",    catPeekFrames(),    catPalette),
    ("cat", "walk",    catWalkFrames(),    catPalette),
    ("cat", "turn",    catTurnFrames(),    catPalette),
    ("cat", "jump",    catJumpFrames(),    catPalette),
    ("cat", "idle",    catIdleFrames(),    catPalette),
    ("cat", "drowsy",  catDrowsyFrames(),  catPalette),
    ("cat", "sleep",   catSleepFrames(),   catPalette),
    ("cat", "hang",    catHangFrames(),    catPalette),
    ("cat", "done",    catDoneFrames(),    catPalette),
    ("cat", "groom",   catGroomFrames(),   catPalette),
    ("cat", "stretch", catStretchFrames(), catPalette),
    ("cat", "cheer",   catCheerFrames(),   catPalette),
    ("cat", "run",     catRunFrames(),     catPalette),
    ("cat", "pounce",  catPounceFrames(),  catPalette),
    ("cat", "roll",    catRollFrames(),    catPalette),
    ("dog", "peek",    dogPeekFrames(),    dogPalette),
    ("dog", "walk",    dogWalkFrames(),    dogPalette),
    ("dog", "turn",    dogTurnFrames(),    dogPalette),
    ("dog", "jump",    dogJumpFrames(),    dogPalette),
    ("dog", "idle",    dogIdleFrames(),    dogPalette),
    ("dog", "drowsy",  dogDrowsyFrames(),  dogPalette),
    ("dog", "sleep",   dogSleepFrames(),   dogPalette),
    ("dog", "hang",    dogHangFrames(),    dogPalette),
    ("dog", "done",    dogDoneFrames(),    dogPalette),
    ("dog", "groom",   dogGroomFrames(),   dogPalette),
    ("dog", "stretch", dogStretchFrames(), dogPalette),
    ("dog", "cheer",   dogCheerFrames(),   dogPalette),
    ("dog", "run",     dogRunFrames(),     dogPalette),
    ("dog", "pounce",  dogPounceFrames(),  dogPalette),
    ("dog", "roll",    dogRollFrames(),    dogPalette),
]

for spec in specs {
    let outURL = spritesRoot
        .appendingPathComponent(spec.pet, isDirectory: true)
        .appendingPathComponent("\(spec.action).png")
    try renderStrip(frames: spec.frames, palette: spec.palette, to: outURL)
    // The same frames as palette letters, so the app can repaint them in a photo pet's colors.
    let text = spec.frames.map { $0.map { String($0) }.joined(separator: "\n") }.joined(separator: "\n\n") + "\n"
    try text.write(to: outURL.deletingPathExtension().appendingPathExtension("txt"), atomically: true, encoding: .utf8)
    print("Wrote \(spec.pet)/\(spec.action).png (\(spec.frames.count * 32)x32, \(spec.frames.count) frames)")
}
