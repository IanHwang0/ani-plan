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
