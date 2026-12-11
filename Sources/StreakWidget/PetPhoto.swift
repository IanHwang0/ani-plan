import AppKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import StreakCore
import SwiftUI
import Vision

/// The user's own pet, read from a photo on this Mac with Apple's Vision framework: whether
/// it is a cat or a dog, and its coat colours and pattern. The pixel pet is then painted in
/// those colours. The photo never leaves the computer, and only the colours are kept
/// (pet-look.json in the state folder), not the photo or a cut-out of it.
@MainActor
enum PetPhoto {
    /// Turns the photo pet on or off. The cut-out stays on disk either way.
    static let enabledKey = "petPhotoOn"
    /// Bumped on every new cut-out so views reload it.
    static let versionKey = "petPhotoVersion"
    /// Set at launch to the app's state folder.
    static var directory: URL = StateStore.defaultDirectory

    /// A cut-out saved by older versions, still shown if no look has been made since.
    static var fileURL: URL { directory.appendingPathComponent("pet-photo.png") }
    static var lookURL: URL { directory.appendingPathComponent("pet-look.json") }

    private static var cached: (version: Int, image: CGImage?)?
    private static var cachedLook: (version: Int, look: PhotoPetLook?)?

    /// The saved look, or nil if there is none yet.
    static func look(version: Int) -> PhotoPetLook? {
        if let cachedLook, cachedLook.version == version { return cachedLook.look }
        let look = (try? Data(contentsOf: lookURL)).flatMap { try? JSONDecoder().decode(PhotoPetLook.self, from: $0) }
        cachedLook = (version, look)
        return look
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
        open.message = "Your pet's colours are read on this Mac. The photo is not uploaded or kept."
        open.allowedContentTypes = [.image]
        open.allowsMultipleSelection = false
        NSApp.activate()
        guard open.runModal() == .OK, let url = open.url else { return }
        use(url)
    }

    /// Reads the pet in the photo at `url`, saves its look and turns the photo pet on.
    static func use(_ url: URL) {
        do {
            let look = try analyze(url)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(look).write(to: lookURL, options: .atomic)
            let defaults = UserDefaults.standard
            defaults.set(defaults.integer(forKey: versionKey) + 1, forKey: versionKey)
            defaults.set(true, forKey: enabledKey)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Could not use that photo"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    /// Works out the species and coat of the pet in the photo at `url`.
    static func analyze(_ url: URL) throws -> PhotoPetLook {
        let photo = try load(url)
        let cutout = try makeCutout(of: photo, maxSide: 64)
        let w = cutout.width, h = cutout.height
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &rgba, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw Failure.unreadable }
        ctx.draw(cutout, in: CGRect(x: 0, y: 0, width: w, height: h))
        let fur = FurLook.detect(rgba: rgba, width: w, height: h)
        let saved = PetKind(rawValue: UserDefaults.standard.string(forKey: PetController.kindKey) ?? "") ?? .cat
        return PhotoPetLook(kind: species(in: photo) ?? saved, fur: fur)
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

    private static func shrink(_ image: CGImage, maxSide: Int) -> CGImage {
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

    var body: some View {
        ForEach(PetKind.allCases, id: \.self) { k in
            Button { kindRaw = k.rawValue; photoOn = false } label: {
                Text(!photoOn && k.rawValue == kindRaw ? "✓ \(k.emoji) \(k.label)" : "\(k.emoji) \(k.label)")
            }
        }
        Divider()
        Button { PetPhoto.choose() } label: {
            Text(photoOn ? "✓ 📷 My pet's photo (choose another…)" : "📷 Use a photo of my pet…")
        }
    }
}
