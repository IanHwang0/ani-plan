import Foundation
import Testing
@testable import StreakCore

@Suite("Pet art style")
struct PetArtStyleTests {
    static let assets = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Assets")

    /// Width and height from a PNG's IHDR chunk.
    static func size(_ url: URL) throws -> (w: Int, h: Int) {
        let d = try Data(contentsOf: url)
        let be = { (o: Int) in d[o..<o + 4].reduce(0) { $0 << 8 | Int($1) } }
        return (be(16), be(20))
    }

    @Test func unknownOrMissingValuesFallBackToPixel() {
        #expect(PetArtStyle(stored: nil) == .pixel)
        #expect(PetArtStyle(stored: "watercolor") == .pixel)
        #expect(PetArtStyle(stored: "soft") == .soft)
    }

    @Test func onlySoftIsSmoothAndEachHasItsOwnFolder() {
        #expect(PetArtStyle.allCases.filter(\.isSmooth) == [.soft])
        #expect(Set(PetArtStyle.allCases.map(\.spriteFolder)).count == PetArtStyle.allCases.count)
    }

    /// Every soft strip exists, uses 144px square frames, and has as many frames as the pixel one,
    /// so the pet's timing is the same in both styles.
    @Test(arguments: PetKind.allCases)
    func softStripsMatchPixelFrameCounts(kind: PetKind) throws {
        for action in SpriteAssetTests.actions {
            let rel = "\(kind.rawValue)/\(action).png"
            let px = try Self.size(Self.assets.appendingPathComponent("Sprites/\(rel)"))
            let soft = try Self.size(Self.assets.appendingPathComponent("SpritesSoft/\(rel)"))
            #expect(px.h == 48 && soft.h == 144, "\(rel)")
            #expect(soft.w / 144 == px.w / 48 && soft.w % 144 == 0, "\(rel) frames")
        }
    }
}
