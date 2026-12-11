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

let catPalette: [Character: RGBA] = [
    "K": RGBA(hex: 0x2B2B2B), // 1px dark outline & eyes
    "W": RGBA(hex: 0xFFFFFF), // eye highlight
    "O": RGBA(hex: 0xF4A259), // soft orange tabby fur
    "D": RGBA(hex: 0xD47A34), // tabby stripes / shading
    "C": RGBA(hex: 0xFFF1DC), // cream muzzle, belly, paws
    "P": RGBA(hex: 0xF49FB3), // pink nose & inner ears
    "B": RGBA(hex: 0xF7C2C7), // soft cheek blush
]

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

func shiftGrid(_ src: Grid, dx: Int, dy: Int) -> Grid {
    var out = makeEmptyGrid()
    for y in 0..<32 {
        for x in 0..<32 {
            let nx = x + dx
            let ny = y + dy
            if nx >= 0 && nx < 32 && ny >= 0 && ny < 32 {
                out[ny][nx] = src[y][x]
            }
        }
    }
    return out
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
// CAT SPRITES (Orange Tabby, Chibi, 1px dark outline #2B2B2B)
// ============================================================================

func catPeekFrames() -> [Grid] {
    // Only the head, facing LEFT, peeking from right edge (sits on left/center-left of frame)
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        ".........KK.........KK..........", // 6
        "........KPKK.......KPKK.........", // 7
        ".......KPPOKK.....KPPORK........".replacingOccurrences(of: "R", with: "O"), // 8
        ".......KPOOOOKKKKKOOOPOK........", // 9
        "......KOOOOODODODODOOOOOK.......", // 10
        ".....KOOOOOODODODODOOOOOOK......", // 11
        "....KOOOOOOOODODODOOOOOOOOK.....", // 12
        "....KOOOOOOOOOOOOOOOOOOOOOKK....", // 13
        "...KOOOOOOOOOOOOOOOOOOOOOOOKK...", // 14
        "...KOOOWKOOOOOOOWKOOOOOOOOOOKK..", // 15
        "...KOOOKKOOOOOOOKKOOOOOOOOOOOKK.", // 16
        "...KOOOKKOOOOOOOKKOOOOOOOOOOOOKK", // 17
        "...KOBBCOOOCPKOOBBOOOOOOOOOOOOKK", // 18
        "....KOOCCCCCCCOOOOOOOOOOOOOOOOKK", // 19
        "....KOOOCCCCCOOOOOOOOOOOOOOOOOKK", // 20
        ".....KOOOOOOOOOOOOOOOOOOOOOOOOKK", // 21
        "......KOOOOOOOOOOOOOOOOOOOOOOKK.", // 22
        ".......KKOOOOOOOOOOOOOOOOOOOKK..", // 23
        ".........KKKKKKKKKKKKKKKKKKKK...", // 24
        "................................", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "cat_peek_1")

    var f2 = f1
    // Frame 2: clean 2px blink on both eyes (x=7..8 and x=16..17, y=15..17)
    stamp(&f2, x: 7, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f2, x: 16, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    return [f1, f2]
}

func catIdleFrames() -> [Grid] {
    // Sitting facing viewer, paws on bottom row y=31, tail curled to right
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "........KK..........KK..........", // 5
        ".......KOPK........KPOK.........", // 6
        "......KOOPPK......KPPOOK........", // 7
        "......KOOOPOKKKKKKOPOOOK........", // 8
        ".....KOOOOOODODODODOOOOOK.......", // 9
        "....KOOOOOOODODODODOOOOOOK......", // 10
        "....KOOOOOOOODODODOOOOOOOK......", // 11
        "...KOOOOOOOOOOOOOOOOOOOOOOK.....", // 12
        "...KOOOOOWKOOOOOOOOOWKOOOOK.....", // 13
        "...KOOOOOKKOOOOOOOOOKKOOOOK.....", // 14
        "...KOOOOOKKOOOOOOOOOKKOOOOK.....", // 15
        "...KOOBBOOOOCPKCOOOOBBOOOOK.....", // 16
        "....KOOOOOOCCCCCOOOOOOOOOK......", // 17
        ".....KOOOOOCCCCCOOOOOOOOK.......", // 18
        "......KKOOOOOOOOOOOOOOKK........", // 19
        ".......KOOOCCCCCCOOOOOK.........", // 20
        "......KOOOOCCCCCCOOOOOOK....KK..", // 21
        "......KDOOOCCCCCCOOOODOK...KCCK.", // 22
        "......KOOOOCCCCCCOOOOOOK...KCOK.", // 23
        "......KDOOOCCCCCCOOOODOK...KOOK.", // 24
        "......KOOOOCCCCCCOOOOOOK..KOOK..", // 25
        "......KOOOOCCCCCCOOOOOOK..KOOK..", // 26
        "......KOOOOKCCCCKOOOOOOK.KOOK...", // 27
        "......KOOOKCOCKCCKOOOOOKKOOK....", // 28
        "......KCCCKCCCKCCKCCCCKKOOK.....", // 29
        "......KCCCKCCCKCCKCCCCKOOK......", // 30
        ".......KKK.KKK.KK.KKKK.KK.......", // 31
    ], name: "cat_idle_1")

    var f2 = f1
    // Frame 2: blink
    stamp(&f2, x: 9, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f2, x: 20, y: 13, [
        "OO",
        "KK",
        "OO",
    ])
    return [f1, f2]
}

func catDrowsyFrames() -> [Grid] {
    // Sitting facing viewer, half-closed eyes; frame 2 head nods down 1-2px
    var f1 = catIdleFrames()[0]
    // Half-closed sleepy eyes (eyelids on top)
    stamp(&f1, x: 9, y: 13, [
        "DD",
        "KK",
        "OO",
    ])
    stamp(&f1, x: 20, y: 13, [
        "DD",
        "KK",
        "OO",
    ])

    // Frame 2: head lowered by 2px (nodding off) while body stays anchored at y=31
    var f2 = makeEmptyGrid()
    // Copy lower body (y=20..31) from f1
    for y in 20..<32 {
        f2[y] = f1[y]
    }
    // Copy head (y=5..19) shifted down by 2px
    for y in 5...19 {
        for x in 0..<32 {
            let ch = f1[y][x]
            if ch != "." {
                f2[y + 2][x] = ch
            }
        }
    }
    // Make eyes nearly closed in nod-off frame
    stamp(&f2, x: 9, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    stamp(&f2, x: 20, y: 15, [
        "OO",
        "KK",
        "OO",
    ])
    return [f1, f2]
}

func catWalkFrames() -> [Grid] {
    // Side view facing LEFT, 4-frame leg cycle with small body bob, feet on y=31
    func buildWalkFrame(bob: Int, legs: [String], tailWag: Int) -> Grid {
        var g = makeEmptyGrid()
        // Head (facing left) + body
        let body: [String] = [
            "     KK     KK                  ", // 0
            "    KOPK   KPOK                 ", // 1
            "   KOOPPK KPOOK                 ", // 2
            "   KOOOPOKKOOOK                 ", // 3
            "  KOOOODODODOOOK                ", // 4
            " KOOOOODODODOOOOK               ", // 5
            " KOOOOOOOOOOOOOOK               ", // 6
            " KOOOWKOOOOOWKOOK               ", // 7
            " KOOOKKOOOOOKKOOK               ", // 8
            " KOBBCPKOOOBBOOOK               ", // 9
            "  KOOCCCOOOOOOOOK               ", // 10
            "   KKOOOOOOOOOOOKKKKKKK         ", // 11
            "     KOOOOOOOOOODODODOOKK       ", // 12
            "     KOOOOOOOOOODODODOOOOK      ", // 13
            "     KOOOOOOOOOOOOOOOOOOOOK     ", // 14
            "     KOOCCCCCCOOOOOOOOOOOOK     ", // 15
            "      KKCCCCCCOOOOOOOOOOOK      ", // 16
        ]
        let baseY = 8 + bob
        stamp(&g, x: 1, y: baseY, body)

        // Tail attached to rump on the right (wag shifts upper tip only)
        let tailY = 13 + bob
        let tailPattern: [String] = tailWag == 0 ? [
            "  KK ",
            " KCCK",
            " KCOK",
            " KOOK",
            "KOOK ",
            "KOOK ",
            "KOOK ",
            "KKK  ",
        ] : (tailWag > 0 ? [
            "   KK",
            "  KCCK",
            "  KCOK",
            " KOOK",
            " KOOK",
            "KOOK ",
            "KOOK ",
            "KKK  ",
        ] : [
            " KK  ",
            "KCCK ",
            "KCOK ",
            "KOOK ",
            "KOOK ",
            "KOOK ",
            "KOOK ",
            "KKK  ",
        ])
        stamp(&g, x: 25, y: tailY, tailPattern)

        // Legs anchored to y=24..31 (connects cleanly even when bob = -1)
        if bob == -1 {
            stamp(&g, x: 6, y: 24, [legs[0]])
        }
        stamp(&g, x: 6, y: 25, legs)
        return g
    }

    let strideA: [String] = [
        "  KOOOK       KOOOK ", // 25
        " KOOOK         KOOOK", // 26
        " KOOOK         KOOOK", // 27
        "KCCCK           KCCK", // 28
        "KCCK            KCCK", // 29
        "KCCK            KCCK", // 30
        " KKK             KK ", // 31
    ]
    let passA: [String] = [
        "   KOOOK     KOOOK  ", // 25
        "   KOOOK     KOOOK  ", // 26
        "   KOOOK     KOOOK  ", // 27
        "   KCCCK     KCCCK  ", // 28
        "   KCCK      KCCK   ", // 29
        "   KCCK      KCCK   ", // 30
        "    KK        KK    ", // 31
    ]
    let strideB: [String] = [
        "    KOOOK   KOOOK   ", // 25
        "     KOOOK KOOOK    ", // 26
        "     KOOOK KOOOK    ", // 27
        "      KCCK KCCK     ", // 28
        "      KCCK KCCK     ", // 29
        "      KCCK KCCK     ", // 30
        "       KK   KK      ", // 31
    ]
    let passB: [String] = [
        "   KOOOK     KOOOK  ", // 25
        "   KOOOK     KOOOK  ", // 26
        "   KOOOK     KOOOK  ", // 27
        "   KCCCK     KCCCK  ", // 28
        "    KCCK     KCCK   ", // 29
        "    KCCK     KCCK   ", // 30
        "     KK       KK    ", // 31
    ]

    return [
        buildWalkFrame(bob: 0, legs: strideA, tailWag: 0),
        buildWalkFrame(bob: -1, legs: passA, tailWag: 1),
        buildWalkFrame(bob: 0, legs: strideB, tailWag: 0),
        buildWalkFrame(bob: -1, legs: passB, tailWag: -1),
    ]
}

func catSleepFrames() -> [Grid] {
    // Curled up in a round loaf/donut shape, eyes closed, tail wrapped, bottom row y=31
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
        "........KKOOODODODOOKK..........", // 17
        "......KKOOOOODODODOOOOKK........", // 18
        ".....KOOOKKOOODODODOOOOOK.......", // 19
        "....KOOOKPOKOOOOOOOOOOOOOK......", // 20
        "...KOOOOKOOOKOOOOOODODODOOK.....", // 21
        "...KOOOOOOOOOOOOOOODODODOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOOBBCPKOBBOOOOOOOOKKKOK....", // 24
        "..KOOOOOCCCCCOOOOOOOOKCCCOK.....", // 25
        "..KOOOOOOOOOOOOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KOOOOOOKKKKKKKKKCCCCOOK......", // 28
        "....KOOOOOCCCCCCCCCCCCOOK.......", // 29
        ".....KKOOOOOOOOOOOOOOOKK........", // 30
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
        "........KKOOODODODOOKK..........", // 16
        "......KKOOOOODODODOOOOKK........", // 17
        ".....KOOOOOOODODODOOOOOOK.......", // 18
        "....KOOOKKOOOODODODOOOOOOK......", // 19
        "...KOOOKPOKOOOOOOOOOOOOOOOK.....", // 20
        "...KOOOOKOOOKOOOOOODODODOOK.....", // 21
        "..KOOOOOOOOOOOOOOOODODODOOK.....", // 22
        "..KOOOOOKKOOOKKOOOOOOOOOOOOK....", // 23
        "..KOOOOBBCPKOBBOOOOOOOOKKKOK....", // 24
        "..KOOOOOCCCCCOOOOOOOOKCCCOK.....", // 25
        "..KOOOOOOOOOOOOOOOOOKCCCCOK.....", // 26
        "...KOOOOOOOOOOOOOOOKCCCCOOK.....", // 27
        "...KOOOOOOKKKKKKKKKCCCCOOK......", // 28
        "....KOOOOOCCCCCCCCCCCCOOK.......", // 29
        ".....KKOOOOOOOOOOOOOOOKK........", // 30
        ".......KKKKKKKKKKKKKKKK.........", // 31
    ], name: "cat_sleep_2")

    return [f1, f2]
}

// ============================================================================
// DOG SPRITES (Cream/White Shiba-like, Chibi, 1px dark outline #2B2B2B)
// ============================================================================

func dogPeekFrames() -> [Grid] {
    // Only the head, facing LEFT, peeking from right edge, rounded cute shiba ears
    let f1 = parseGrid([
        "................................", // 0
        "................................", // 1
        "................................", // 2
        "................................", // 3
        "................................", // 4
        "................................", // 5
        "................................", // 6
        "........KKK........KKK..........", // 7
        ".......KDDDK......KDDDK.........", // 8
        "......KDOPODK....KDOPODK........", // 9
        "......KDOOOODKKKKDOOOODK........", // 10
        ".....KOOOOOOOOOOOOOOOOOOK.......", // 11
        "....KOOOOCCOOOOOOOOCCOOOOK......", // 12
        "....KOOOOOOOOOOOOOOOOOOOOOKK....", // 13
        "...KOOOOOOOOOOOOOOOOOOOOOOOKK...", // 14
        "...KOOOWKOOOOOOOWKOOOOOOOOOOKK..", // 15
        "...KOOOKKOOOOOOOKKOOOOOOOOOOOKK.", // 16
        "...KOCCKKCCCCCCCKKOOOOOOOOOOOOKK", // 17
        "...KCBCCCCCCCCCCCBBOOOOOOOOOOOKK", // 18
        "....KCCCKKCCCCCCCCOOOOOOOOOOOOKK", // 19
        "....KCCCCCCCCCCCCOOOOOOOOOOOOOKK", // 20
        ".....KCCCCCCCCCCOOOOOOOOOOOOOOKK", // 21
        "......KCCCCCCCCOOOOOOOOOOOOOOKK.", // 22
        ".......KKCCCCCOOOOOOOOOOOOOOKK..", // 23
        ".........KKKKKKKKKKKKKKKKKKKK...", // 24
        "................................", // 25
        "................................", // 26
        "................................", // 27
        "................................", // 28
        "................................", // 29
        "................................", // 30
        "................................", // 31
    ], name: "dog_peek_1")

    var f2 = f1
    // Frame 2: blink
    stamp(&f2, x: 7, y: 15, [
        "OO",
        "KK",
        "CC",
    ])
    stamp(&f2, x: 16, y: 15, [
        "OO",
        "KK",
        "CC",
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
        "...KCBCCCCCCC KCCCCCCCCBCK......".replacingOccurrences(of: " ", with: "K"), // 16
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
    // Sitting facing viewer, half-closed eyes; frame 2 head lowered (nodding off)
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

func dogWalkFrames() -> [Grid] {
    // Side view facing LEFT, 4-frame leg cycle, small body bob, curled shiba tail, feet on y=31
    func buildWalkFrame(bob: Int, legs: [String], tailWag: Int) -> Grid {
        var g = makeEmptyGrid()
        let body: [String] = [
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
        ]
        let baseY = 8 + bob
        stamp(&g, x: 1, y: baseY, body)

        // Curled shiba tail attached to the back-right
        let tailY = 15 + bob
        let tailPattern: [String] = tailWag >= 0 ? [
            " KKK ",
            "KCCOK",
            "KCOOK",
            "KDOOK",
            " KOK ",
            " KK  ",
        ] : [
            "KKK  ",
            "KCCOK",
            "KCOOK",
            "KDOOK",
            "KOK  ",
            "KK   ",
        ]
        stamp(&g, x: 24, y: tailY, tailPattern)

        if bob == -1 {
            stamp(&g, x: 6, y: 24, [legs[0]])
        }
        stamp(&g, x: 6, y: 25, legs)
        return g
    }

    let strideA: [String] = [
        "  KOOOK       KOOOK ", // 25
        " KOOOK         KOOOK", // 26
        " KOOOK         KOOOK", // 27
        "KCCCK           KCCK", // 28
        "KCCK            KCCK", // 29
        "KCCK            KCCK", // 30
        " KKK             KK ", // 31
    ]
    let passA: [String] = [
        "   KOOOK     KOOOK  ", // 25
        "   KOOOK     KOOOK  ", // 26
        "   KOOOK     KOOOK  ", // 27
        "   KCCCK     KCCCK  ", // 28
        "   KCCK      KCCK   ", // 29
        "   KCCK      KCCK   ", // 30
        "    KK        KK    ", // 31
    ]
    let strideB: [String] = [
        "    KOOOK   KOOOK   ", // 25
        "     KOOOK KOOOK    ", // 26
        "     KOOOK KOOOK    ", // 27
        "      KCCK KCCK     ", // 28
        "      KCCK KCCK     ", // 29
        "      KCCK KCCK     ", // 30
        "       KK   KK      ", // 31
    ]
    let passB: [String] = [
        "   KOOOK     KOOOK  ", // 25
        "   KOOOK     KOOOK  ", // 26
        "   KOOOK     KOOOK  ", // 27
        "   KCCCK     KCCCK  ", // 28
        "    KCCK     KCCK   ", // 29
        "    KCCK     KCCK   ", // 30
        "     KK       KK    ", // 31
    ]

    return [
        buildWalkFrame(bob: 0, legs: strideA, tailWag: 0),
        buildWalkFrame(bob: -1, legs: passA, tailWag: 1),
        buildWalkFrame(bob: 0, legs: strideB, tailWag: 0),
        buildWalkFrame(bob: -1, legs: passB, tailWag: -1),
    ]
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

    // Frame 2: gentle breathing (back 1px taller)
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

// ============================================================================
// MAIN
// ============================================================================

let repoRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let spritesRoot = repoRoot.appendingPathComponent("Assets/Sprites", isDirectory: true)

let specs: [(pet: String, action: String, frames: [Grid], palette: [Character: RGBA])] = [
    ("cat", "peek",   catPeekFrames(),   catPalette),
    ("cat", "walk",   catWalkFrames(),   catPalette),
    ("cat", "idle",   catIdleFrames(),   catPalette),
    ("cat", "drowsy", catDrowsyFrames(), catPalette),
    ("cat", "sleep",  catSleepFrames(),  catPalette),
    ("dog", "peek",   dogPeekFrames(),   dogPalette),
    ("dog", "walk",   dogWalkFrames(),   dogPalette),
    ("dog", "idle",   dogIdleFrames(),   dogPalette),
    ("dog", "drowsy", dogDrowsyFrames(), dogPalette),
    ("dog", "sleep",  dogSleepFrames(),  dogPalette),
]

for spec in specs {
    let outURL = spritesRoot
        .appendingPathComponent(spec.pet, isDirectory: true)
        .appendingPathComponent("\(spec.action).png")
    try renderStrip(frames: spec.frames, palette: spec.palette, to: outURL)
    print("Wrote \(spec.pet)/\(spec.action).png (\(spec.frames.count * 32)x32, \(spec.frames.count) frames)")
}
