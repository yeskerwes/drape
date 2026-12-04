import Foundation

enum Slot: String, Codable, CaseIterable {
    case top, bottom, shoes
}

enum Gender: String, CaseIterable, Identifiable {
    case male, female
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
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
    static let categories: [String] = ["sweater", "hoodie", "shirt", "t-shirt", "jacket"]
    static let colors: [(name: String, hex: String)] = [
        ("black", "#1F2329"), ("navy", "#22344F"), ("grey", "#8C949E"),
        ("white", "#F3F3F0"), ("beige", "#C9AE84"), ("light blue", "#BFD6EE"),
    ]
    static let occasions = ["everyday", "study", "work", "evening"]
}
