import Foundation
import Testing
@testable import StreakCore

@Suite("Saved pets")
struct PetLibraryTests {
    let tabby = PhotoPetLook(kind: .cat, fur: FurLook(pattern: .tabby, main: RGB(hex: 0xC8843A)))
    let pup = PhotoPetLook(kind: .dog, fur: FurLook(pattern: .solid, main: RGB(hex: 0x3A2A1E)))

    func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("petlib-\(UUID().uuidString)")
    }

    @Test func addingPicksTheNewPetAndNamesItWhenBlank() {
        var lib = PetLibrary()
        let a = lib.add(tabby, name: "  Nabi ")
        #expect(lib.active?.name == "Nabi")
        let b = lib.add(tabby, name: "")
        let c = lib.add(tabby, name: " ")
        #expect(lib.pets.map(\.name) == ["Nabi", "Cat", "Cat 2"])
        #expect(lib.activeID == c)
        lib.select(a)
        #expect(lib.active?.look == tabby)
        lib.select(UUID())
        #expect(lib.activeID == a)
        _ = b
    }

    @Test func editsRenamesAndRemoves() {
        var lib = PetLibrary()
        let a = lib.add(tabby, name: "Nabi")
        let b = lib.add(pup, name: "Bori")
        #expect(lib.update(a) { $0.build.ears = .folded })
        #expect(lib.pets[0].look.build.ears == .folded)
        #expect(lib.pets[1].look.build == .standard)
        lib.rename(b, to: "")
        #expect(lib.pets[1].name == "Bori")
        lib.rename(b, to: "Bori the Brave")
        #expect(lib.pets[1].name == "Bori the Brave")
        lib.remove(a)
        #expect(lib.activeID == b)
        lib.remove(b)
        #expect(lib.activeID == nil && lib.pets.isEmpty)
        #expect(!lib.update(a) { _ in })
    }

    @Test func savesAndLoadsFromTheStateFolder() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        var lib = PetLibrary()
        lib.add(tabby, name: "Nabi")
        let b = lib.add(pup, name: "Bori")
        try lib.save(to: dir)
        let loaded = PetLibrary.load(from: dir)
        #expect(loaded.pets.map(\.name) == ["Nabi", "Bori"])
        #expect(loaded.activeID == b)
        #expect(loaded.active?.look == pup)
    }

    @Test func anOlderSavedLookBecomesTheFirstPet() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try JSONEncoder().encode(tabby).write(to: dir.appendingPathComponent("pet-look.json"))
        let lib = PetLibrary.load(from: dir)
        #expect(lib.pets.count == 1)
        #expect(lib.active?.name == "My pet")
        #expect(lib.active?.look == tabby)
        // Nothing saved at all: an empty library.
        #expect(PetLibrary.load(from: tempDir()).pets.isEmpty)
    }
}
