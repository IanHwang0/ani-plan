import Foundation
import Testing
@testable import StreakCore

/// A cat head facing the viewer: two pink-lined ears on a wide head, paws at the bottom.
private let catHead: [[Character]] = """
................................
........KK..........KK..........
.......KOPK........KPOK.........
......KOOPPK......KPPOOK........
......KOOOPOKKKKKKOPOOOK........
.....KOOOOOOOOOOOOOOOOOOK.......
....KOOOOOWKOOOOOOOWKOOOOK......
....KOOOOOOOOOOOOOOOOOOOOK......
.....KOOOOOOOOOOOOOOOOOOK.......
......KOOCCCCCCCCCCCOOOK........
......KOOCCCCCCCCCCCOOOK........
......KCCKCCKCCCCKCCKCCK........
.......KK.KK.KKKK.KK.KK.........
""".split(separator: "\n").map(Array.init)

/// Front paws raised above the head, pink pads on top: not ears.
private let pawsUp: [[Character]] = """
................................
.......KKK..........KKK.........
......KCPCK........KCPCK........
......KCCCK........KCCCK........
......KCOKK........KKOCK........
......KOPK..KKKKKK..KPOK........
.....KOOPPKOOOOOOOOOKPOOK.......
.....KOOOOOOOOOOOOOOOOOOK.......
....KOOOOOWKOOOOOOWKOOOOOK......
....KOOOOOOOOOOOOOOOOOOOOK......
.....KOOOOOOOOOOOOOOOOOOK.......
.......KK.KK.KKKK.KK.KK.........
""".split(separator: "\n").map(Array.init)

@Suite("Photo pet build")
struct PetBuildTests {
    func text(_ g: [[Character]]) -> String { g.map { String($0) }.joined(separator: "\n") }
    func filled(_ g: [[Character]], row: Int) -> Bool { g[row].contains { $0 != "." } }

    @Test func findsUprightEars() throws {
        let ears = try #require(SpriteShaper.findEars(catHead))
        #expect(ears.top == 1)
        #expect(ears.head == 4)
        #expect(ears.left == 6...11)
        #expect(ears.right == 18...23)
    }

    @Test func pawsAboveTheHeadAreNotEars() {
        #expect(SpriteShaper.findEars(pawsUp) == nil)
        #expect(SpriteShaper.reshape(pawsUp, build: PetBuild(ears: .folded)) == pawsUp)
        #expect(SpriteShaper.reshape(pawsUp, build: PetBuild(ears: .floppy)) == pawsUp)
    }

    @Test func standardBuildChangesNothing() {
        #expect(SpriteShaper.reshape(catHead, build: .standard) == catHead)
    }

    @Test func foldedEarsLeaveOnlyALowBump() {
        let folded = SpriteShaper.reshape(catHead, build: PetBuild(ears: .folded))
        #expect(!filled(folded, row: 1))
        #expect(!filled(folded, row: 2))
        #expect(filled(folded, row: 3))
        #expect(!folded[4].contains("P"))
        // Below the ears nothing moves.
        #expect(Array(folded[5...]) == Array(catHead[5...]))
    }

    @Test func floppyEarsHangBesideTheHead() {
        let floppy = SpriteShaper.reshape(catHead, build: PetBuild(ears: .floppy))
        for y in 0..<4 { #expect(!filled(floppy, row: y), "row \(y): \(String(floppy[y]))") }
        // Flaps in shaded fur on both sides, reaching below the top of the head.
        #expect(floppy[8].prefix(8).contains("D"))
        #expect(floppy[8].dropFirst(18).contains("D"))
        #expect(floppy.count == catHead.count && floppy.allSatisfy { $0.count == 32 })
    }

    @Test func longFurGrowsTheOutlineButKeepsTheFeet() {
        let long = SpriteShaper.reshape(catHead, build: PetBuild(coat: .long))
        func count(_ g: [[Character]]) -> Int { g.joined().filter { $0 != "." }.count }
        #expect(count(long) > count(catHead))
        // Ears and the two bottom rows (feet) stay as drawn.
        #expect(Array(long[0...4]) == Array(catHead[0...4]))
        #expect(Array(long[11...]) == Array(catHead[11...]))
        // Only the outline letter is added; no new colours appear outside the figure.
        #expect(Set(long.joined()).isSubset(of: Set(catHead.joined())))
    }

    @Test func oldSavedLooksReadAsStandard() throws {
        let old = #"{"kind":"cat","fur":{"pattern":"solid","main":{"r":200,"g":120,"b":60},"accent":{"r":200,"g":120,"b":60},"accent2":{"r":200,"g":120,"b":60},"whiteChest":false}}"#
        let look = try JSONDecoder().decode(PhotoPetLook.self, from: Data(old.utf8))
        #expect(look.build == .standard)
        var changed = look
        changed.build = PetBuild(ears: .folded, coat: .long)
        let again = try JSONDecoder().decode(PhotoPetLook.self, from: JSONEncoder().encode(changed))
        #expect(again == changed)
    }

    @Test func claudeNamesEarsAndCoat() throws {
        let check = try #require(CoatCheck.parse(#"{"species":"cat","pattern":"solid","whiteChest":false,"ears":"folded","coat":"long"}"#))
        #expect(check.ears == .folded)
        #expect(check.coat == .long)
        let look = PhotoPetLook(kind: .cat, fur: FurLook(pattern: .solid, main: RGB(hex: 0x888888))).applying(check)
        #expect(look.build == PetBuild(ears: .folded, coat: .long))
        // Without them the build stays.
        let plain = try #require(CoatCheck.parse(#"{"species":"cat","pattern":"tabby"}"#))
        #expect(look.applying(plain).build == look.build)
    }
}
