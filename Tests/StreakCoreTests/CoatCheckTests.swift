import Testing
@testable import StreakCore

@Suite("Claude coat check")
struct CoatCheckTests {
    @Test func readsTheJSONLineEvenWithTextAround() {
        let check = CoatCheck.parse("Sure.\n{\"species\":\"dog\",\"pattern\":\"bicolor\",\"whiteChest\":true}\n")
        #expect(check == CoatCheck(kind: .dog, pattern: .bicolor, whiteChest: true))
    }

    @Test func calicoBecomesPatchedWithTwoColours() {
        #expect(CoatCheck.parse("{\"species\":\"cat\",\"pattern\":\"calico\"}") == CoatCheck(kind: .cat, pattern: .patched, calico: true))
    }

    @Test func refusesRepliesWithoutAnswers() {
        #expect(CoatCheck.parse("I can't see an image.") == nil)
        #expect(CoatCheck.parse("{\"species\":\"bird\",\"pattern\":\"feathers\"}") == nil)
        #expect(CoatCheck.parse("{not json}") == nil)
    }

    @Test func mostlyWhiteReadingTurnedIntoBicolorKeepsTheCoatColour() {
        let orange = RGB(hex: 0xC8783A)
        let local = PhotoPetLook(kind: .cat, fur: FurLook(pattern: .patched, main: FurLook.white, accent: orange))
        let fixed = local.applying(CoatCheck(kind: .dog, pattern: .bicolor))
        #expect(fixed.kind == .dog)
        #expect(fixed.fur.pattern == .bicolor)
        #expect(fixed.fur.main == orange)
        #expect(fixed.fur.whiteChest)
    }

    @Test func bicolorTurnedIntoCalicoAddsADarkPatch() {
        let orange = RGB(hex: 0xC8783A)
        let fixed = FurLook(pattern: .bicolor, main: orange).applying(CoatCheck(pattern: .patched, calico: true))
        #expect(fixed.pattern == .patched)
        #expect(fixed.main.isWhitish)
        #expect(fixed.accent == orange)
        #expect(fixed.accent2.luminance < 0.3)
    }

    @Test func tabbyKeepsItsOwnStripesAndSolidDropsTheChest() {
        let tabby = FurLook(pattern: .tabby, main: RGB(hex: 0x98795B), accent: RGB(hex: 0x4F3F30), whiteChest: true)
        #expect(tabby.applying(CoatCheck(pattern: .tabby)) == tabby)
        let solid = tabby.applying(CoatCheck(pattern: .solid))
        #expect(solid.pattern == .solid && !solid.whiteChest && solid.main == tabby.main)
    }

    @Test func promptNamesTheFileAndAsksForJSON() {
        let p = CoatCheck.prompt(imagePath: "pet.png")
        #expect(p.contains("pet.png") && p.contains("\"pattern\""))
    }
}
