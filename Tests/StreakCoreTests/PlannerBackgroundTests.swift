import Testing
@testable import StreakCore

@Suite("Planner backgrounds")
struct PlannerBackgroundTests {
    @Test func oldStoredValuesCarryOver() {
        #expect(PlannerBackground(stored: "paper") == .paper)
        #expect(PlannerBackground(stored: "glass") == .glass)
        #expect(PlannerBackground(stored: nil) == .paper)
        #expect(PlannerBackground(stored: "aquarium-from-the-future") == .paper)
    }

    @Test func onlyGlassIsSeeThrough() {
        for bg in PlannerBackground.allCases {
            #expect((bg.colors == nil) == bg.isGlass, "\(bg)")
        }
    }

    /// Body and quiet text pass WCAG AA on every sheet and inset, in both modes; the faint
    /// text (dates, hints) stays at 3:1 or more.
    @Test(arguments: PlannerBackground.allCases.filter { !$0.isGlass })
    func textStaysReadable(_ bg: PlannerBackground) throws {
        let c = try #require(bg.colors)
        for surface in [c.sheet, c.deep] {
            for (ink, minimum) in [(PlannerInk.ink, 4.5), (PlannerInk.ink2, 4.5), (PlannerInk.ink3, 3.0)] {
                let light = Contrast.ratio(ink.light, surface.light)
                let dark = Contrast.ratio(ink.dark, surface.dark)
                #expect(light >= minimum, "\(bg) light: \(light)")
                #expect(dark >= minimum, "\(bg) dark: \(dark)")
            }
        }
    }

    @Test func everyAnimalHasItsOwnBackground() {
        let made = PlannerBackground.allCases.compactMap(\.madeFor)
        #expect(Set(made) == Set(PetKind.allCases))
        #expect(made.count == PetKind.allCases.count)
        #expect(PlannerBackground.allCases.filter(\.hasScene).allSatisfy { !$0.isGlass })
    }

    @Test func contrastMatchesKnownValues() {
        #expect(abs(Contrast.ratio(0x000000, 0xFFFFFF) - 21) < 0.01)
        #expect(abs(Contrast.ratio(0x777777, 0xFFFFFF) - 4.48) < 0.01)
    }
}
