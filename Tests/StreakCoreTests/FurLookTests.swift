import Testing
@testable import StreakCore

@Suite("Photo pet fur")
struct FurLookTests {
    /// A 40-wide picture made of colour bands, `rows` of each.
    func picture(_ parts: [(RGB, Int)], width: Int = 40) -> [RGB] {
        parts.flatMap { c, rows in [RGB](repeating: c, count: rows * width) }
    }

    @Test func oneColourIsSolid() {
        let ginger = RGB(hex: 0xD98A3D)
        let look = FurLook.detect(pixels: picture([(ginger, 30), (ginger.darker(0.05), 10)]), width: 40)
        #expect(look.pattern == .solid)
        #expect(look.main.isOrangeish)
    }

    @Test func blackWithWhiteChestIsBicolor() {
        let look = FurLook.detect(pixels: picture([(RGB(hex: 0x1C1C1E), 28), (RGB(hex: 0xF2F2F0), 10)]), width: 40)
        #expect(look.pattern == .bicolor)
        #expect(look.main.luminance < 0.3)
    }

    @Test func finelyMixedShadesAreTabby() {
        // Alternating light and dark grey-brown columns.
        let light = RGB(hex: 0xA89B88), dark = RGB(hex: 0x5A4E40)
        let pixels = (0..<1600).map { ($0 % 40) / 3 % 2 == 0 ? light : dark }
        let look = FurLook.detect(pixels: pixels, width: 40)
        #expect(look.pattern == .tabby)
        #expect(look.accent.luminance < look.main.luminance)
    }

    @Test func sameShadesInBigBlocksAreNotTabby() {
        let look = FurLook.detect(pixels: picture([(RGB(hex: 0xA89B88), 20), (RGB(hex: 0x5A4E40), 20)]), width: 40)
        #expect(look.pattern != .tabby)
    }

    @Test func whiteOrangeAndBlackIsCalico() {
        let look = FurLook.detect(pixels: picture([(RGB(hex: 0xF4F1EC), 18), (RGB(hex: 0xD9822B), 11),
                                                   (RGB(hex: 0x222222), 11)]), width: 40)
        #expect(look.pattern == .patched)
        #expect(look.accent.isOrangeish)
        #expect(look.accent2.luminance < 0.3)
    }

    @Test func mostlyWhiteWithBrownIsPatched() {
        let look = FurLook.detect(pixels: picture([(RGB(hex: 0xF4F1EC), 28), (RGB(hex: 0x6B4A2E), 12)]), width: 40)
        #expect(look.pattern == .patched)
        #expect(look.accent == look.accent2)
    }

    @Test func emptyPhotoFallsBackToSolid() {
        #expect(FurLook.detect(pixels: []).pattern == .solid)
    }

    @Test func paintingKeepsShapeAndShowsEyesOnDarkFur() {
        let grid: [[Character]] = ["..KKK..", ".KOOOK.", ".KOKOK.", ".KCCCK.", "..KKK.."].map(Array.init)
        let dark = SpritePainter.paint(grid, look: FurLook(pattern: .solid, main: RGB(hex: 0x202022)), dog: false)
        #expect(dark.count == 7 * 5 * 4)
        #expect(dark[3] == 0)                          // empty corner stays clear
        let eye = (2 * 7 + 3) * 4                       // the K inside the face
        #expect(RGB(dark[eye], dark[eye + 1], dark[eye + 2]).luminance > 0.5)
        let edge = (0 * 7 + 2) * 4                      // outline
        #expect(RGB(dark[edge], dark[edge + 1], dark[edge + 2]).luminance < 0.1)
        let light = SpritePainter.paint(grid, look: FurLook(pattern: .solid, main: RGB(hex: 0xE0C090)), dog: false)
        #expect(RGB(light[eye], light[eye + 1], light[eye + 2]).luminance < 0.2)
    }

    @Test func tabbyStripesAndPatchesUseTheAccent() {
        let grid = [[Character]](repeating: [Character](repeating: "O", count: 32), count: 32)
        for look in [FurLook(pattern: .tabby, main: RGB(hex: 0xA89B88), accent: RGB(hex: 0x4A3E30)),
                     FurLook(pattern: .patched, main: FurLook.white, accent: RGB(hex: 0xD9822B))] {
            let px = SpritePainter.paint(grid, look: look, dog: false)
            let colors = Set(stride(from: 0, to: px.count, by: 4).map { RGB(px[$0], px[$0 + 1], px[$0 + 2]) })
            #expect(colors.contains(look.main))
            #expect(colors.contains(look.accent))
        }
    }

    @Test func blueTintedTuxedoIsStillBlackAndWhite() {
        // Shade turns the white chest blue; it must not be read as a pale blue coat.
        let black = RGB(10, 16, 41), white = RGB(185, 216, 238), mid = RGB(45, 59, 92)
        let pixels = (0..<1000).map { $0 < 500 ? black : $0 < 650 ? white : mid }
        let look = FurLook.detect(pixels: pixels, width: 40)
        #expect(look.pattern == .bicolor)
        #expect(look.whiteChest)
        #expect(look.main.luminance < 0.3)
    }

    @Test func paleBlendOfWhiteAndGingerIsNotAPatchedCoat() {
        // Orange cat with a white chest: the cutout also has many pale orange-white pixels.
        let orange = RGB(173, 132, 92), white = RGB(232, 231, 229), blend = RGB(194, 175, 153), dark = RGB(121, 87, 62)
        let pixels = (0..<1000).map { $0 < 280 ? orange : $0 < 540 ? white : $0 < 870 ? blend : dark }
        let look = FurLook.detect(pixels: pixels, width: 40)
        #expect(look.pattern != .patched)
        #expect(look.whiteChest)
        #expect(look.main.isOrangeish)
    }

    @Test func aFewDarkPixelsDoNotMakeACalico() {
        // Shiba: orange coat, white chest, a little dark around the nose and eyes.
        let orange = RGB(142, 104, 76), white = RGB(201, 198, 194), nose = RGB(65, 46, 41)
        let pixels = (0..<1000).map { $0 < 600 ? orange : $0 < 930 ? white : nose }
        let look = FurLook.detect(pixels: pixels, width: 40)
        #expect(look.pattern == .bicolor)
        #expect(look.main.isOrangeish)
    }
}
