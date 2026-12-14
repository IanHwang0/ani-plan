import Foundation
import Testing
@testable import StreakCore

/// Checks the shipped 48px letter grids in Assets/Sprites against SpriteShaper.
@Suite("Shipped sprite grids")
struct SpriteAssetTests {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Assets/Sprites")

    static func frames(_ kind: String, _ action: String) throws -> [[[Character]]] {
        let text = try String(contentsOf: root.appendingPathComponent("\(kind)/\(action).txt"), encoding: .utf8)
        return text.components(separatedBy: "\n\n")
            .map { $0.split(separator: "\n").map(Array.init) }
            .filter { !$0.isEmpty }
    }

    static let actions = ["idle", "walk", "run", "sleep", "drowsy", "done", "cheer", "groom",
                          "stretch", "hang", "peek", "jump", "turn", "pounce", "roll"]

    @Test(arguments: ["cat", "dog", "redpanda", "rabbit"])
    func everyGridIs48Square(kind: String) throws {
        for action in Self.actions {
            let fs = try Self.frames(kind, action)
            #expect(!fs.isEmpty, "\(kind)/\(action)")
            for f in fs {
                #expect(f.count == 48, "\(kind)/\(action) rows")
                #expect(f.allSatisfy { $0.count == 48 }, "\(kind)/\(action) cols")
                #expect(Set(f.joined()).isSubset(of: Set(".KWODCPB")), "\(kind)/\(action) letters")
            }
        }
    }

    @Test(arguments: PetKind.allCases)
    func everyKindShipsEveryStrip(kind: PetKind) {
        for action in Self.actions {
            let png = Self.root.appendingPathComponent("\(kind.rawValue)/\(action).png").path
            #expect(FileManager.default.fileExists(atPath: png), "\(kind.rawValue)/\(action).png")
        }
    }

    /// The rain-day raincoat strips: one per action, the same frame count as the plain strip, in
    /// both art styles, and their grids paint (Y and R are the coat).
    @Test(arguments: ["cat", "dog", "redpanda", "rabbit"])
    func everyStripHasARaincoat(kind: String) throws {
        let soft = Self.root.deletingLastPathComponent().appendingPathComponent("SpritesSoft")
        for action in Self.actions {
            let plain = try Self.frames(kind, action), coat = try Self.frames(kind, "\(action)-coat")
            #expect(coat.count == plain.count, "\(kind)/\(action)-coat frames")
            for f in coat {
                #expect(f.count == 48 && f.allSatisfy { $0.count == 48 }, "\(kind)/\(action)-coat size")
                #expect(Set(f.joined()).isSubset(of: Set(".KWODCPBYR")), "\(kind)/\(action)-coat letters")
                #expect(f.joined().contains("Y"), "\(kind)/\(action)-coat has a coat")
            }
            for folder in [Self.root, soft] {
                let png = folder.appendingPathComponent("\(kind)/\(action)-coat.png").path
                #expect(FileManager.default.fileExists(atPath: png), "\(png)")
            }
        }
    }

    @Test func coatLettersPaintYellow() {
        let grid: [[Character]] = [Array("YR")]
        let bytes = SpritePainter.paint(grid, look: FurLook(pattern: .solid, main: RGB(hex: 0x333333)), dog: false)
        #expect(Array(bytes[0..<3]) == [SpritePainter.coatYellow.r, SpritePainter.coatYellow.g, SpritePainter.coatYellow.b])
        #expect(Array(bytes[4..<7]) == [SpritePainter.coatShade.r, SpritePainter.coatShade.g, SpritePainter.coatShade.b])
    }

    @Test func photoPetsOnlyWearCatOrDogSprites() {
        #expect(PetKind.allCases.filter(\.takesPhotoFur) == [.cat, .dog])
    }

    @Test(arguments: ["idle", "walk"])
    func catEarsAreFound(action: String) throws {
        for f in try Self.frames("cat", action) {
            #expect(SpriteShaper.findEars(f) != nil, "cat/\(action)")
        }
    }

    @Test(arguments: ["cat", "dog"])
    func buildsReshapeWithoutBreakingSize(kind: String) throws {
        let builds = [PetBuild(ears: .folded), PetBuild(ears: .floppy), PetBuild(coat: .long),
                      PetBuild(ears: .floppy, coat: .long)]
        for action in Self.actions {
            for f in try Self.frames(kind, action) {
                for b in builds {
                    let g = SpriteShaper.reshape(f, build: b)
                    #expect(g.count == 48 && g.allSatisfy { $0.count == 48 }, "\(kind)/\(action) \(b)")
                }
            }
        }
    }

    @Test func foldedCatEarsChangeTheIdleFrame() throws {
        let f = try #require(Self.frames("cat", "idle").first)
        #expect(SpriteShaper.reshape(f, build: PetBuild(ears: .folded)) != f)
        #expect(SpriteShaper.reshape(f, build: PetBuild(ears: .floppy)) != f)
    }
}
