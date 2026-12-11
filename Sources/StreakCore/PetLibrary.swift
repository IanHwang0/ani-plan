import Foundation

/// One of the user's own pets, made from a photo once and kept so it can be picked again.
public struct SavedPet: Codable, Equatable, Sendable, Identifiable {
    public var id: UUID
    public var name: String
    public var look: PhotoPetLook
    public var added: Date

    public init(id: UUID = UUID(), name: String, look: PhotoPetLook, added: Date = Date()) {
        self.id = id
        self.name = name
        self.look = look
        self.added = added
    }
}

/// The user's saved pets and which one is shown. Stored as pets.json in the state folder,
/// with a small cut-out per pet in pets/<id>.png for menus. The photo itself is never kept.
public struct PetLibrary: Codable, Equatable, Sendable {
    public private(set) var pets: [SavedPet] = []
    /// The pet shown on screen, if one of the saved pets is picked.
    public private(set) var activeID: UUID?

    public init() {}

    public var active: SavedPet? { pets.first { $0.id == activeID } }

    /// Adds a pet and picks it. Returns its id.
    @discardableResult
    public mutating func add(_ look: PhotoPetLook, name: String, at date: Date = Date()) -> UUID {
        let pet = SavedPet(name: Self.clean(name, fallback: Self.defaultName(for: look.kind, among: pets)),
                           look: look, added: date)
        pets.append(pet)
        activeID = pet.id
        return pet.id
    }

    /// Picks a saved pet. Unknown ids are ignored.
    public mutating func select(_ id: UUID) {
        if pets.contains(where: { $0.id == id }) { activeID = id }
    }

    /// Changes a saved pet's look (ears, fur, or Claude's reading). Returns false if it is gone.
    @discardableResult
    public mutating func update(_ id: UUID, _ change: (inout PhotoPetLook) -> Void) -> Bool {
        guard let i = pets.firstIndex(where: { $0.id == id }) else { return false }
        change(&pets[i].look)
        return true
    }

    public mutating func rename(_ id: UUID, to name: String) {
        guard let i = pets.firstIndex(where: { $0.id == id }) else { return }
        pets[i].name = Self.clean(name, fallback: pets[i].name)
    }

    /// Forgets a pet. If it was shown, no saved pet is picked any more.
    public mutating func remove(_ id: UUID) {
        pets.removeAll { $0.id == id }
        if activeID == id { activeID = nil }
    }

    /// "Cat", then "Cat 2", "Cat 3"... for unnamed pets.
    public static func defaultName(for kind: PetKind, among pets: [SavedPet]) -> String {
        let names = Set(pets.map(\.name))
        if !names.contains(kind.label) { return kind.label }
        var n = 2
        while names.contains("\(kind.label) \(n)") { n += 1 }
        return "\(kind.label) \(n)"
    }

    private static func clean(_ name: String, fallback: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : String(trimmed.prefix(30))
    }

    // MARK: Files

    public static func url(in directory: URL) -> URL { directory.appendingPathComponent("pets.json") }

    /// The small cut-out kept for a pet, shown in menus.
    public static func pictureURL(for id: UUID, in directory: URL) -> URL {
        directory.appendingPathComponent("pets").appendingPathComponent("\(id.uuidString).png")
    }

    /// Reads the library. A look saved by an older version (pet-look.json) becomes the
    /// first saved pet, so nobody loses the pet they already made.
    public static func load(from directory: URL) -> PetLibrary {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: url(in: directory)),
           let library = try? decoder.decode(PetLibrary.self, from: data) {
            return library
        }
        var library = PetLibrary()
        let old = directory.appendingPathComponent("pet-look.json")
        if let data = try? Data(contentsOf: old), let look = try? decoder.decode(PhotoPetLook.self, from: data) {
            library.add(look, name: "My pet")
        }
        return library
    }

    public func save(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: Self.url(in: directory), options: .atomic)
    }
}
