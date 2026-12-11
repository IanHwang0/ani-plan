import AppKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import StreakCore
import SwiftUI
import Vision

/// The user's own pet, cut out of a photo on this Mac with Apple's Vision framework.
/// The photo never leaves the computer: only the cut-out PNG is kept, in the state folder.
@MainActor
enum PetPhoto {
    /// Turns the photo pet on or off. The cut-out stays on disk either way.
    static let enabledKey = "petPhotoOn"
    /// Bumped on every new cut-out so views reload it.
    static let versionKey = "petPhotoVersion"
    /// Set at launch to the app's state folder.
    static var directory: URL = StateStore.defaultDirectory

    static var fileURL: URL { directory.appendingPathComponent("pet-photo.png") }

    private static var cached: (version: Int, image: CGImage?)?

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
        open.message = "Your pet is cut out on this Mac. The photo is not uploaded anywhere."
        open.allowedContentTypes = [.image]
        open.allowsMultipleSelection = false
        NSApp.activate()
        guard open.runModal() == .OK, let url = open.url else { return }
        use(url)
    }

    /// Cuts the pet out of the photo at `url`, saves it and turns the photo pet on.
    static func use(_ url: URL) {
        do {
            let cutout = try makeCutout(from: url)
            try save(cutout)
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

    /// Removes the background around every subject Vision finds, crops to them and shrinks
    /// the result so the longest side is at most `maxSide` pixels.
    static func makeCutout(from url: URL, maxSide: Int = 256) throws -> CGImage {
        // The thumbnail call applies the EXIF orientation that phone photos carry.
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let photo = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: 1600,
              ] as CFDictionary)
        else { throw Failure.unreadable }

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
