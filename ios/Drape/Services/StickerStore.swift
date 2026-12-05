import UIKit
import Vision
import CoreImage

/// Cut-out photos of the user's tops, saved on the phone by item id.
/// The background is removed on the device (Vision, iOS 17); the server only gets the original photo.
final class StickerStore {
    static let shared = StickerStore()

    private let cache = NSCache<NSNumber, UIImage>()
    private let folder: URL = {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appending(path: "stickers")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    private func file(_ id: Int) -> URL { folder.appending(path: "\(id).png") }

    func image(for id: Int) -> UIImage? {
        if let img = cache.object(forKey: id as NSNumber) { return img }
        guard let data = try? Data(contentsOf: file(id)), let img = UIImage(data: data) else { return nil }
        cache.setObject(img, forKey: id as NSNumber)
        return img
    }

    func save(_ image: UIImage, for id: Int) {
        cache.setObject(image, forKey: id as NSNumber)
        try? image.pngData()?.write(to: file(id))
    }

    /// Removes the background and crops to the garment. Returns nil if nothing was found
    /// (or Vision is not available, e.g. on some simulators) — the app then shows a drawn sticker.
    static func cutOut(_ image: UIImage) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            guard let cg = image.normalized().cgImage else { return nil }
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cg)
            do {
                try handler.perform([request])
                guard let result = request.results?.first, !result.allInstances.isEmpty else { return nil }
                let buffer = try result.generateMaskedImage(ofInstances: result.allInstances, from: handler, croppedToInstancesExtent: true)
                let ci = CIImage(cvPixelBuffer: buffer)
                guard let out = CIContext().createCGImage(ci, from: ci.extent) else { return nil }
                return UIImage(cgImage: out).downscaled(maxSide: 900)
            } catch {
                return nil
            }
        }.value
    }
}

private extension UIImage {
    /// Camera photos carry an orientation flag; Vision wants upright pixels.
    func normalized() -> UIImage {
        guard imageOrientation != .up else { return self }
        return UIGraphicsImageRenderer(size: size).image { _ in draw(in: CGRect(origin: .zero, size: size)) }
    }

    func downscaled(maxSide: CGFloat) -> UIImage {
        let s = min(1, maxSide / max(size.width, size.height))
        guard s < 1 else { return self }
        let target = CGSize(width: size.width * s, height: size.height * s)
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in draw(in: CGRect(origin: .zero, size: target)) }
    }
}
