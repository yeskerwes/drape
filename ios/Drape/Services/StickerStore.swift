import UIKit
import Vision
import CoreImage

/// Cut-out photos of items, saved on the phone by item id.
/// The background is removed on the device (Vision, iOS 17); the server only keeps the original photo.
/// Items whose photo is only on the server (the basic set, or items added from another phone)
/// are downloaded and cut out once, see `fetchMissing`.
final class StickerStore: ObservableObject {
    static let shared = StickerStore()

    /// Goes up when downloaded stickers arrive, so views showing stickers redraw.
    @MainActor @Published private(set) var version = 0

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

    /// The item's sticker: the cut-out made on this phone, the cut-out of its server photo,
    /// or for a starter-set item a photo sticker shipped with the app (Assets: "basic-<category>-<color>").
    func image(for item: Item) -> UIImage? {
        // Own cut-outs exist only for photos taken on this phone. A basic item can get the id of a
        // deleted photo item (SQLite reuses the top id), so it never looks at those files.
        if !item.isBasic, let own = image(for: item.id) { return own }
        if let remote = remoteImage(for: item) { return remote }
        guard item.isBasic else { return nil }
        let name = "basic-\(item.category)-\(item.colorName)".lowercased().replacingOccurrences(of: " ", with: "-")
        return UIImage(named: name)
    }

    // MARK: Server photos

    /// One file per item and photo: a replaced photo on the server gets a new name, so it is fetched again.
    private func remoteFile(for item: Item) -> URL? {
        guard let path = item.imagePath, !path.isEmpty else { return nil }
        let photo = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        return folder.appending(path: "remote-\(item.id)-\(photo).png")
    }

    private func remoteImage(for item: Item) -> UIImage? {
        guard let url = remoteFile(for: item) else { return nil }
        let key = url.lastPathComponent as NSString
        if let img = remoteCache.object(forKey: key) { return img }
        guard let data = try? Data(contentsOf: url), let img = UIImage(data: data) else { return nil }
        remoteCache.setObject(img, forKey: key)
        return img
    }

    private let remoteCache = NSCache<NSString, UIImage>()
    @MainActor private var fetching = Set<String>()

    /// Downloads and cuts out the server photos this phone has no sticker for yet, one at a time.
    /// Items whose photo can't be cut out keep their drawn sticker.
    @MainActor func fetchMissing(_ items: [Item]) async {
        // A basic item never has a cut-out of its own (see image(for:)), even if an old file shares its id.
        for item in items where item.isBasic || image(for: item.id) == nil {
            guard let url = remoteFile(for: item), remoteImage(for: item) == nil,
                  fetching.insert(url.lastPathComponent).inserted else { continue }
            defer { fetching.remove(url.lastPathComponent) }
            guard let data = try? await APIClient.shared.photo(itemId: item.id),
                  let photo = UIImage(data: data) else { continue }
            // A PNG whose background is already transparent is a finished sticker: used as it is.
            let cut = photo.hasTransparentCorner ? photo : await Self.cutOut(photo)
            guard let sticker = cut else { continue }
            // Drop the sticker of a photo that was replaced.
            let old = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for file in old where file.lastPathComponent.hasPrefix("remote-\(item.id)-") { try? FileManager.default.removeItem(at: file) }
            try? sticker.pngData()?.write(to: url)
            remoteCache.setObject(sticker, forKey: url.lastPathComponent as NSString)
            version += 1
        }
    }

    /// Forgets the cut-out of a deleted item, so a later item with the same id does not show it.
    func remove(for id: Int) {
        cache.removeObject(forKey: id as NSNumber)
        try? FileManager.default.removeItem(at: file(id))
    }

    func save(_ image: UIImage, for id: Int) {
        cache.setObject(image, forKey: id as NSNumber)
        try? image.pngData()?.write(to: file(id))
    }

    /// Removes the background and crops to the garment. Returns nil if nothing was found
    /// (or Vision is not available, e.g. on some simulators) — the app then shows a drawn sticker.
    static func cutOut(_ image: UIImage) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            (visionCutOut(image) ?? plainBackgroundCutOut(image)).map(outlined)
        }.value
    }

    /// Vision's subject lift. Needs the Neural Engine, so it returns nothing on the simulator.
    private static func visionCutOut(_ image: UIImage) -> UIImage? {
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
    }

    /// Fallback for photos on a plain background (product shots, a top on a bed or a wall):
    /// flood-fill from the edges over pixels close to the background color, then crop.
    /// Returns nil when the background is not plain enough.
    static func plainBackgroundCutOut(_ image: UIImage) -> UIImage? {
        guard let cg = image.normalized().downscaled(maxSide: 900).cgImage else { return nil }
        let w = cg.width, h = cg.height
        guard w > 8, h > 8 else { return nil }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        // Background color = median of the border pixels.
        var border: [Int] = []
        for x in 0..<w { border.append(x); border.append((h - 1) * w + x) }
        for y in 0..<h { border.append(y * w); border.append(y * w + w - 1) }
        func channel(_ c: Int) -> Int {
            let v = border.map { Int(px[$0 * 4 + c]) }.sorted()
            return v[v.count / 2]
        }
        let bg = (channel(0), channel(1), channel(2))
        func dist(_ i: Int) -> Int {
            let r = Int(px[i * 4]) - bg.0, g = Int(px[i * 4 + 1]) - bg.1, b = Int(px[i * 4 + 2]) - bg.2
            return r * r + g * g + b * b
        }
        let tolerance = 32 * 32 * 3
        // Most of the border must match, otherwise the background is not plain.
        guard border.filter({ dist($0) < tolerance }).count > border.count * 7 / 10 else { return nil }

        var isBackground = [Bool](repeating: false, count: w * h)
        var stack = border.filter { dist($0) < tolerance }
        for i in stack { isBackground[i] = true }
        while let i = stack.popLast() {
            let x = i % w, y = i / w
            for n in [x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, y > 0 ? i - w : -1, y < h - 1 ? i + w : -1]
            where n >= 0 && !isBackground[n] && dist(n) < tolerance {
                isBackground[n] = true
                stack.append(n)
            }
        }

        // Keep only the biggest piece: drops specks, shadows' edges and thin lines at the borders.
        var label = [Int32](repeating: -1, count: w * h)
        var best: Int32 = -1, bestSize = 0, next: Int32 = 0
        for start in 0..<(w * h) where !isBackground[start] && label[start] < 0 {
            var size = 0
            var queue = [start]
            label[start] = next
            while let i = queue.popLast() {
                size += 1
                let x = i % w, y = i / w
                for n in [x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, y > 0 ? i - w : -1, y < h - 1 ? i + w : -1]
                where n >= 0 && !isBackground[n] && label[n] < 0 {
                    label[n] = next
                    queue.append(n)
                }
            }
            if size > bestSize { bestSize = size; best = next }
            next += 1
        }

        var minX = w, minY = h, maxX = -1, maxY = -1, kept = 0
        for y in 0..<h {
            for x in 0..<w {
                let i = y * w + x
                if isBackground[i] || label[i] != best {
                    px[i * 4] = 0; px[i * 4 + 1] = 0; px[i * 4 + 2] = 0; px[i * 4 + 3] = 0
                } else {
                    kept += 1
                    minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
                }
            }
        }
        // Nothing left, or almost nothing removed: not a usable cut-out.
        guard kept > w * h / 50, kept < w * h * 95 / 100 else { return nil }

        guard let full = ctx.makeImage(),
              let cropped = full.cropping(to: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1))
        else { return nil }
        return UIImage(cgImage: cropped)
    }
}

extension StickerStore {
    /// Adds the sticker edge: a white border with a thin grey rim around the cut-out, like the drawn stickers.
    static func outlined(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let side = CGFloat(max(cg.width, cg.height))
        let r = max(4, (side * 0.035).rounded())
        let pad = r + 3
        let src = CIImage(cgImage: cg).transformed(by: CGAffineTransform(translationX: pad, y: pad))
        let canvas = CGRect(x: 0, y: 0, width: CGFloat(cg.width) + pad * 2, height: CGFloat(cg.height) + pad * 2)

        func silhouette(radius: CGFloat, r: CGFloat, g: CGFloat, b: CGFloat) -> CIImage {
            let grown = src.composited(over: CIImage(color: .clear).cropped(to: canvas))
                .applyingFilter("CIMorphologyMaximum", parameters: [kCIInputRadiusKey: radius])
            return grown.applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                "inputBiasVector": CIVector(x: r, y: g, z: b, w: 0),
            ])
            .applyingFilter("CIPremultiply")
            .cropped(to: canvas)
        }

        let rim = silhouette(radius: r + 1.5, r: 0.80, g: 0.83, b: 0.87)
        let white = silhouette(radius: r, r: 1, g: 1, b: 1)
        let out = src.composited(over: white.composited(over: rim)).cropped(to: canvas)
        guard let result = CIContext().createCGImage(out, from: canvas) else { return image }
        return UIImage(cgImage: result)
    }
}

private extension UIImage {
    /// True when the top-left pixel is see-through: the photo was already cut out.
    var hasTransparentCorner: Bool {
        guard let cg = cgImage, ![.none, .noneSkipFirst, .noneSkipLast].contains(cg.alphaInfo) else { return false }
        var px = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        // Draw the image so that its top-left pixel lands on the 1×1 canvas.
        ctx.draw(cg, in: CGRect(x: 0, y: 1 - cg.height, width: cg.width, height: cg.height))
        return px[3] < 10
    }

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
