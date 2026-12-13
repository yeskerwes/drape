import Foundation
import UIKit

enum APIError: LocalizedError {
    case badStatus(Int, String)
    /// The model scored the photo under the server's confidence bar: probably not a top.
    case notRecognized(String)
    var errorDescription: String? {
        switch self {
        case let .badStatus(code, body): return "Server error \(code): \(body)"
        case let .notRecognized(message): return message
        }
    }
}

/// `{"detail": {"code": "not_recognized", "message": "..."}}`, sent by POST /items for an unrecognized photo.
private struct ErrorBody: Decodable {
    struct Detail: Decodable { let code: String?; let message: String? }
    let detail: Detail
}

/// Talks to the FastAPI backend on the Mac. The simulator reaches it at localhost;
/// a real phone (on the same Wi-Fi) uses the Mac's network name from `API_HOST` in project.yml.
final class APIClient {
    static let shared = APIClient()

    var baseURL: URL = {
        #if targetEnvironment(simulator)
        let host = "localhost"
        #else
        let host = Bundle.main.object(forInfoDictionaryKey: "APIHost") as? String ?? "localhost"
        #endif
        return URL(string: "http://\(host):8000")!
    }()
    private let session = URLSession.shared

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    // MARK: Items

    func uploadPhoto(_ image: UIImage, hint: String? = nil) async throws -> Recognition {
        guard let jpeg = image.uploadReady().jpegData(compressionQuality: 0.85) else { throw URLError(.cannotDecodeContentData) }
        let boundary = "drape-\(UUID().uuidString)"
        var body = Data()
        func field(_ s: String) { body.append(Data(s.utf8)) }
        if let hint {
            field("--\(boundary)\r\nContent-Disposition: form-data; name=\"hint\"\r\n\r\n\(hint)\r\n")
        }
        field("--\(boundary)\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"item.jpg\"\r\n")
        field("Content-Type: image/jpeg\r\n\r\n")
        body.append(jpeg)
        field("\r\n--\(boundary)--\r\n")

        var req = URLRequest(url: baseURL.appending(path: "items"))
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        return try await send(req)
    }

    func items(slot: Slot? = nil) async throws -> [Item] {
        var url = baseURL.appending(path: "items")
        if let slot { url.append(queryItems: [URLQueryItem(name: "slot", value: slot.rawValue)]) }
        return try await send(URLRequest(url: url))
    }

    func fixItem(id: Int, category: String?, colorName: String?) async throws -> Item {
        struct Patch: Encodable { let category: String?; let colorName: String? }
        return try await sendJSON("items/\(id)", method: "PATCH", body: Patch(category: category, colorName: colorName))
    }

    /// The item's original photo, as it was uploaded (background not removed).
    func photo(itemId: Int) async throws -> Data {
        let (data, response) = try await session.data(from: baseURL.appending(path: "items/\(itemId)/photo"))
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw APIError.badStatus(code, "") }
        return data
    }

    func deleteItem(id: Int) async throws {
        var req = URLRequest(url: baseURL.appending(path: "items/\(id)"))
        req.httpMethod = "DELETE"
        let (_, response) = try await session.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw URLError(.badServerResponse) }
    }

    // MARK: Looks

    func looks() async throws -> [Look] {
        try await send(URLRequest(url: baseURL.appending(path: "looks")))
    }

    func saveLook(_ input: LookInput) async throws -> Look {
        try await sendJSON("looks", method: "POST", body: input)
    }

    func updateLook(id: Int, _ input: LookInput) async throws -> Look {
        try await sendJSON("looks/\(id)", method: "PUT", body: input)
    }

    // MARK: Outfits

    func recommend(topId: Int, occasion: String = "everyday", profile: Profile, lat: Double?, lon: Double?) async throws -> Recommendation {
        var url = baseURL.appending(path: "recommend")
        var q = [URLQueryItem(name: "top_id", value: String(topId)), URLQueryItem(name: "occasion", value: occasion),
                 URLQueryItem(name: "gender", value: profile.rawValue)]
        if let lat, let lon {
            q += [URLQueryItem(name: "lat", value: String(lat)), URLQueryItem(name: "lon", value: String(lon))]
        }
        url.append(queryItems: q)
        return try await send(URLRequest(url: url))
    }

    func today(lat: Double, lon: Double) async throws -> Today {
        var url = baseURL.appending(path: "today")
        url.append(queryItems: [URLQueryItem(name: "lat", value: String(lat)), URLQueryItem(name: "lon", value: String(lon))])
        return try await send(URLRequest(url: url))
    }

    // MARK: Plumbing

    private func sendJSON<B: Encodable, T: Decodable>(_ path: String, method: String, body: B) async throws -> T {
        var req = URLRequest(url: baseURL.appending(path: path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try encoder.encode(body)
        return try await send(req)
    }

    private func send<T: Decodable>(_ req: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            if code == 422, let body = try? decoder.decode(ErrorBody.self, from: data),
               body.detail.code == "not_recognized" {
                throw APIError.notRecognized(body.detail.message ?? "We couldn't recognize clothing in this photo.")
            }
            throw APIError.badStatus(code, String(decoding: data, as: UTF8.self))
        }
        return try decoder.decode(T.self, from: data)
    }
}

private extension UIImage {
    /// Redrawn upright (no EXIF rotation left for the server to miss) and at most 1600 px on the long side:
    /// enough for recognition, and a fraction of a 12 MP original.
    func uploadReady(maxSide: CGFloat = 1600) -> UIImage {
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
