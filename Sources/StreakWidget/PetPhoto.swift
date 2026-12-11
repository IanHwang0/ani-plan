import AppKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import StreakCore
import SwiftUI
import Vision

/// The user's own pets, read from photos on this Mac with Apple's Vision framework: whether
/// each is a cat or a dog, and its coat colours and pattern. The pixel pet is then painted in
/// those colours. The photo never leaves the computer unless the user opts into Claude's check.
/// Each pet is kept in a library (pets.json in the state folder, with a small cut-out per pet
/// for menus), so a pet made once can be picked again later. The photo itself is not kept.
@MainActor
enum PetPhoto {
    /// Turns the photo pet on or off. Saved pets stay on disk either way.
    static let enabledKey = "petPhotoOn"
    /// Bumped on every change to the library so views reload it.
    static let versionKey = "petPhotoVersion"
    /// Set at launch to the app's state folder.
    static var directory: URL = StateStore.defaultDirectory

    /// A cut-out saved by older versions, still shown if no pet has been saved since.
    static var fileURL: URL { directory.appendingPathComponent("pet-photo.png") }

    private static var cached: (version: Int, image: CGImage?)?
    private static var cachedLibrary: (version: Int, library: PetLibrary)?
    private static var cachedPictures: [UUID: CGImage] = [:]

    static var currentVersion: Int { UserDefaults.standard.integer(forKey: versionKey) }

    /// The saved pets, reloaded whenever the version changes.
    static func library(version: Int = currentVersion) -> PetLibrary {
        if let cachedLibrary, cachedLibrary.version == version { return cachedLibrary.library }
        let library = PetLibrary.load(from: directory)
        cachedLibrary = (version, library)
        return library
    }

    /// The look of the pet shown now, or nil if none is picked.
    static func look(version: Int) -> PhotoPetLook? { library(version: version).active?.look }

    /// The small cut-out kept for a saved pet.
    static func picture(for id: UUID) -> CGImage? {
        if let image = cachedPictures[id] { return image }
        let image = NSImage(contentsOf: PetLibrary.pictureURL(for: id, in: directory))?
            .cgImage(forProposedRect: nil, context: nil, hints: nil)
        cachedPictures[id] = image
        return image
    }

    /// Changes the library, saves it and tells the views.
    @discardableResult
    static func edit(_ change: (inout PetLibrary) -> Void) -> Int? {
        var library = library()
        change(&library)
        do {
            try library.save(to: directory)
        } catch {
            warn("Could not save your pets", error)
            return nil
        }
        let version = currentVersion + 1
        cachedLibrary = (version, library)
        UserDefaults.standard.set(version, forKey: versionKey)
        return version
    }

    /// Changes the shown pet's ears or fur length, which the photo cannot show reliably.
    static func reshape(_ change: @escaping (inout PetBuild) -> Void) {
        guard let id = library().activeID else { return }
        edit { $0.update(id) { change(&$0.build) } }
    }

    /// Shows a saved pet.
    static func pick(_ id: UUID) {
        edit { $0.select(id) }
        UserDefaults.standard.set(true, forKey: enabledKey)
    }

    /// Asks for a new name for a saved pet.
    static func rename(_ id: UUID) {
        guard let pet = library().pets.first(where: { $0.id == id }),
              let name = askName(title: "Rename \(pet.name)", suggestion: pet.name) else { return }
        edit { $0.rename(id, to: name) }
    }

    /// Forgets a saved pet after asking.
    static func remove(_ id: UUID) {
        guard let pet = library().pets.first(where: { $0.id == id }) else { return }
        let alert = NSAlert()
        alert.messageText = "Remove \(pet.name)?"
        alert.informativeText = "You can add it again later from a photo."
        alert.addButton(withTitle: "Remove")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let wasShown = library().activeID == id
        edit { $0.remove(id) }
        try? FileManager.default.removeItem(at: PetLibrary.pictureURL(for: id, in: directory))
        cachedPictures[id] = nil
        if wasShown { UserDefaults.standard.set(false, forKey: enabledKey) }
    }

    /// A text field in an alert; nil when cancelled.
    static func askName(title: String, suggestion: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = "This name shows in the pet menu."
        let field = NSTextField(string: suggestion)
        field.frame = NSRect(x: 0, y: 0, width: 220, height: 24)
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
    }

    /// The saved cut-out, or nil if there is none yet.
    static func image(version: Int) -> CGImage? {
        if let cached, cached.version == version { return cached.image }
        let image = NSImage(contentsOf: fileURL)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        cached = (version, image)
        return image
    }

    enum Failure: LocalizedError {
        case unreadable, noSubject, unsaved
        var errorDescription: String? {
            switch self {
            case .unreadable: "That file could not be opened as a picture."
            case .noSubject: "No pet was found in that photo. Try one where your pet stands out from the background."
            case .unsaved: "The cut-out could not be saved."
            }
        }
    }

    /// Asks for a photo, cuts the pet out and turns the photo pet on.
    static func choose() {
        let open = NSOpenPanel()
        open.title = "Choose a photo of your pet"
        open.message = "Your pet's colours are read on this Mac. The photo is not uploaded or kept; your pet is saved so you can pick it again later."
        open.allowedContentTypes = [.image]
        open.allowsMultipleSelection = false
        // Asking Claude is offered only when Claude Code is installed, and is off by default.
        var box: NSButton?
        if ClaudeCoat.executable != nil {
            let button = NSButton(checkboxWithTitle: "Also ask Claude to check the coat pattern (sends a small cut-out of your pet to Anthropic with your Claude Code login)", target: nil, action: nil)
            button.state = UserDefaults.standard.bool(forKey: ClaudeCoat.askKey) ? .on : .off
            button.sizeToFit()
            let holder = NSView(frame: NSRect(x: 0, y: 0, width: button.frame.width + 24, height: button.frame.height + 16))
            button.setFrameOrigin(NSPoint(x: 12, y: 8))
            holder.addSubview(button)
            open.accessoryView = holder
            open.isAccessoryViewDisclosed = true
            box = button
        }
        NSApp.activate()
        guard open.runModal() == .OK, let url = open.url else { return }
        let ask = box?.state == .on
        if box != nil { UserDefaults.standard.set(ask, forKey: ClaudeCoat.askKey) }
        use(url, askClaude: ask, askName: true)
    }

    /// Reads the pet in the photo at `url`, adds it to the saved pets and shows it.
    /// With `askName`, the user names it first (cancelling adds nothing).
    /// With `askClaude`, the pet appears at once from the local reading and is repainted when
    /// Claude's answer arrives.
    static func use(_ url: URL, askClaude: Bool = false, askName: Bool = false) {
        do {
            let (look, cutout) = try read(url)
            let suggestion = PetLibrary.defaultName(for: look.kind, among: library().pets)
            var name = suggestion
            if askName {
                guard let typed = Self.askName(title: "Name your \(look.kind.label.lowercased())", suggestion: suggestion)
                else { return }
                name = typed
            }
            var id: UUID?
            guard edit({ id = $0.add(look, name: name) }) != nil, let id else { return }
            try? save(shrink(cutout, maxSide: 128), to: PetLibrary.pictureURL(for: id, in: directory))
            UserDefaults.standard.set(true, forKey: enabledKey)
            // A photo answers the first-run question too, so the welcome dialog is not shown.
            if UserDefaults.standard.string(forKey: PetController.kindKey) == nil {
                UserDefaults.standard.set(look.kind.rawValue, forKey: PetController.kindKey)
            }
            guard askClaude else { return }
            let image = UncheckedImage(cutout)
            Task.detached(priority: .userInitiated) {
                let result = Result { try ClaudeCoat.ask(about: image.value) }
                await MainActor.run {
                    switch result {
                    case .success(let check): edit { $0.update(id) { $0 = $0.applying(check) } }
                    case .failure(let error): warn("Claude did not check the coat", error)
                    }
                }
            }
        } catch {
            warn("Could not use that photo", error)
        }
    }

    private static func warn(_ title: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        alert.runModal()
    }

    /// Works out the species and coat of the pet in the photo at `url`.
    static func analyze(_ url: URL) throws -> PhotoPetLook { try read(url).look }

    /// The look, and a cut-out at most 256 pixels across for Claude.
    static func read(_ url: URL) throws -> (look: PhotoPetLook, cutout: CGImage) {
        let photo = try load(url)
        // The colours are read from 64 pixels; Claude gets 256 so it can see stripes.
        let large = try makeCutout(of: photo, maxSide: 256)
        let cutout = shrink(large, maxSide: 64)
        let w = cutout.width, h = cutout.height
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &rgba, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw Failure.unreadable }
        ctx.draw(cutout, in: CGRect(x: 0, y: 0, width: w, height: h))
        let fur = FurLook.detect(rgba: rgba, width: w, height: h)
        let saved = PetKind(rawValue: UserDefaults.standard.string(forKey: PetController.kindKey) ?? "") ?? .cat
        return (PhotoPetLook(kind: species(in: photo) ?? (saved.takesPhotoFur ? saved : .cat), fur: fur), large)
    }

    /// Cat or dog, if Vision recognises either.
    static func species(in photo: CGImage) -> PetKind? {
        let request = VNRecognizeAnimalsRequest()
        try? VNImageRequestHandler(cgImage: photo).perform([request])
        let labels = (request.results ?? []).flatMap { $0.labels }.sorted { $0.confidence > $1.confidence }
        switch labels.first?.identifier {
        case VNAnimalIdentifier.cat.rawValue: return .cat
        case VNAnimalIdentifier.dog.rawValue: return .dog
        default: return nil
        }
    }

    /// Removes the background around every subject Vision finds, crops to them and shrinks
    /// the result so the longest side is at most `maxSide` pixels.
    static func makeCutout(from url: URL, maxSide: Int = 256) throws -> CGImage {
        try makeCutout(of: load(url), maxSide: maxSide)
    }

    /// The photo, upright and at most 1600 pixels across.
    static func load(_ url: URL) throws -> CGImage {
        // The thumbnail call applies the EXIF orientation that phone photos carry.
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let photo = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: 1600,
              ] as CFDictionary)
        else { throw Failure.unreadable }
        return photo
    }

    static func makeCutout(of photo: CGImage, maxSide: Int) throws -> CGImage {
        let handler = VNImageRequestHandler(cgImage: photo)
        let request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        guard let result = request.results?.first, !result.allInstances.isEmpty else { throw Failure.noSubject }
        let masked = try result.generateMaskedImage(ofInstances: result.allInstances, from: handler,
                                                    croppedToInstancesExtent: true)
        let ci = CIImage(cvPixelBuffer: masked)
        guard let full = CIContext().createCGImage(ci, from: ci.extent) else { throw Failure.noSubject }
        return shrink(full, maxSide: maxSide)
    }

    static func shrink(_ image: CGImage, maxSide: Int) -> CGImage {
        let scale = min(1, Double(maxSide) / Double(max(image.width, image.height)))
        let w = max(1, Int(Double(image.width) * scale)), h = max(1, Int(Double(image.height) * scale))
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage() ?? image
    }

    static func save(_ image: CGImage, to url: URL? = nil) throws {
        let url = url ?? fileURL
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw Failure.unsaved }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { throw Failure.unsaved }
    }
}

/// Menu entries to pick the pet: the pixel cat, the pixel dog, or a photo of your own pet.
struct PetMenuItems: View {
    @AppStorage(PetController.kindKey) private var kindRaw = PetKind.cat.rawValue
    @AppStorage(PetPhoto.enabledKey) private var photoOn = false
    @AppStorage(PetPhoto.versionKey) private var version = 0

    var body: some View {
        // Toggles give the menu its own checkmarks; labels carry line icons instead of emoji.
        ForEach(PetKind.allCases, id: \.self) { k in
            Toggle(isOn: Binding(get: { !photoOn && k.rawValue == kindRaw },
                                 set: { _ in kindRaw = k.rawValue; photoOn = false })) {
                Label(k.label, systemImage: k.symbol)
            }
        }
        Divider()
        let library = PetPhoto.library(version: version)
        ForEach(library.pets) { pet in
            let shown = photoOn && pet.id == library.activeID
            if shown {
                Menu {
                    Button("Rename…") { PetPhoto.rename(pet.id) }
                    Button("Remove…") { PetPhoto.remove(pet.id) }
                } label: {
                    Label(pet.name, systemImage: "checkmark")
                }
            } else {
                Button { PetPhoto.pick(pet.id) } label: { Label(pet.name, systemImage: "photo") }
            }
        }
        Button { PetPhoto.choose() } label: {
            Label(library.pets.isEmpty ? "Use a photo of my pet…" : "Add another pet from a photo…",
                  systemImage: library.pets.isEmpty ? "camera" : "plus")
        }
        if photoOn, let build = PetPhoto.look(version: version)?.build {
            Menu("Ears") {
                ForEach(EarShape.allCases, id: \.self) { ears in
                    Toggle(ears.label, isOn: Binding(get: { ears == build.ears },
                                                     set: { _ in PetPhoto.reshape { $0.ears = ears } }))
                }
            }
            Menu("Fur") {
                ForEach(CoatLength.allCases, id: \.self) { coat in
                    Toggle(coat.label, isOn: Binding(get: { coat == build.coat },
                                                     set: { _ in PetPhoto.reshape { $0.coat = coat } }))
                }
            }
        }
    }
}

/// CGImage is immutable and safe to hand to another thread; this wrapper says so.
struct UncheckedImage: @unchecked Sendable {
    let value: CGImage
    init(_ value: CGImage) { self.value = value }
}

extension EarShape {
    var label: String {
        switch self {
        case .upright: "Standing up"
        case .folded: "Folded (like a Scottish Fold)"
        case .floppy: "Floppy (hanging down)"
        }
    }
}

extension CoatLength {
    var label: String {
        switch self {
        case .short: "Short"
        case .long: "Long and fluffy"
        }
    }
}
