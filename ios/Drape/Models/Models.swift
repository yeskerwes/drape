import Foundation

enum Slot: String, Codable, CaseIterable {
    case top, bottom, shoes
}

struct Item: Codable, Identifiable, Hashable {
    let id: Int
    var slot: Slot
    var category: String
    var colorName: String
    var colorHex: String
    var source: String
    var imagePath: String?

    var title: String { "\(colorName.capitalized) \(category)" }
    var isBasic: Bool { source == "basic" }
}

struct Recognition: Codable {
    let item: Item
    let confidence: Double
}

struct Look: Codable, Identifiable, Hashable {
    let id: Int
    var name: String
    var occasion: String
    var top: Item
    var bottom: Item
    var shoes: Item
    /// Why the look works, from the outfit rules on the server.
    var why: [LookPoint]?
}

/// One point about a look: what it's about (color, style, occasion), the sentence, and whether it's a strength.
struct LookPoint: Codable, Hashable {
    let kind: String
    let text: String
    let good: Bool
}

struct LookInput: Codable {
    var name: String
    var occasion: String
    var topId: Int
    var bottomId: Int
    var shoesId: Int
}

struct Suggestion: Codable, Hashable {
    let item: Item
    let score: Double
    let reason: String
}

struct Recommendation: Codable {
    let bottoms: [Suggestion]
    let shoes: [Suggestion]
}

struct Weather: Codable {
    let temperatureC: Double
    let description: String
}

struct Today: Codable {
    let weather: Weather
    let top: Suggestion?
    let bottom: Suggestion?
    let shoes: Suggestion?
    let explanation: String
}

enum Catalog {
    /// Tops the app can recognize (photos are tops only).
    static let categories: [String] = ["sweater", "hoodie", "shirt", "t-shirt"]
    static let colors: [(name: String, hex: String)] = [
        ("black", "#1F2329"), ("navy", "#22344F"), ("grey", "#8C949E"),
        ("white", "#F3F3F0"), ("beige", "#C9AE84"), ("light blue", "#BFD6EE"),
    ]
    static let occasions = ["study", "work", "walk", "date", "sport"]

    /// Which pieces suit which occasion: the same table as the backend's OCCASION_FIT (outfit/rules.py).
    static let occasionFit: [String: Set<String>] = [
        "study": ["sweater", "hoodie", "t-shirt", "shirt", "jeans", "chinos", "sneakers", "boots"],
        "work": ["shirt", "sweater", "jacket", "trousers", "chinos", "loafers", "boots"],
        "walk": ["t-shirt", "hoodie", "sweater", "jeans", "chinos", "shorts", "sneakers", "boots"],
        "date": ["shirt", "sweater", "jacket", "t-shirt", "jeans", "trousers", "chinos", "skirt", "loafers", "boots"],
        "sport": ["hoodie", "t-shirt", "shorts", "joggers", "sneakers"],
    ]
}
