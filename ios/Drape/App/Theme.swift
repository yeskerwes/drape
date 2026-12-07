import SwiftUI

enum Theme {
    static let ink = Color(hex: "#111214")
    /// Main accent: near-black (text buttons, selected chips, icons).
    static let accent = Color(hex: "#111214")
    static let sky = Color(hex: "#8A8E96")
    static let deep = Color(hex: "#000000")
    static let soft = Color(hex: "#4B4E55")
    static let paper = Color(hex: "#F1F2F4")
    static let line = Color(hex: "#D6D8DC")
    static let muted = Color(hex: "#9A9DA4")
    /// Light grey fill for secondary pills and icon buttons.
    static let tint = Color(hex: "#E8E9EC")

    /// Main color: deep black with a little graphite in the top-left corner.
    static let brandGradient = LinearGradient(
        stops: [
            .init(color: Color(hex: "#2C2E33"), location: 0),
            .init(color: Color(hex: "#0B0C0E"), location: 0.4),
            .init(color: .black, location: 1)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    /// Gloss on top of the black: a soft white band over the upper half.
    static let sheen = LinearGradient(
        stops: [
            .init(color: .white.opacity(0.20), location: 0),
            .init(color: .white.opacity(0.04), location: 0.44),
            .init(color: .clear, location: 0.5)
        ],
        startPoint: .top, endPoint: .bottom
    )
    /// Background behind every screen: neutral "concrete" grey, a touch darker at the bottom.
    static let appBackground = LinearGradient(
        colors: [Color(hex: "#E8E8E6"), Color(hex: "#E3E3E1")],
        startPoint: .top, endPoint: .bottom
    )
    /// Cards, chips and tiles on the concrete background.
    static let card = Color(hex: "#F4F4F2")
    /// A step darker than the background: the circle the intro clothes sit on, inactive dots.
    static let stone = Color(hex: "#DADAD7")
    /// Neutral dark grey for secondary text on concrete.
    static let graphite = Color(hex: "#5F5F5C")
    /// Neutral shadow under clothes and cards.
    static let shadowInk = Color.black

    /// Occasion tag colors from the style guide: (background, text).
    static func occasionColors(_ occasion: String) -> (bg: Color, fg: Color) {
        switch occasion.lowercased() {
        case "walk": (Color(hex: "#E3F6E8"), Color(hex: "#2F7D4B"))
        case "date": (Color(hex: "#FDE4EE"), Color(hex: "#B03A6A"))
        case "sport": (Color(hex: "#FFE3CC"), Color(hex: "#A8571F"))
        case "work": (Color(hex: "#ECE8FB"), Color(hex: "#5B44B0"))
        default: (Color(hex: "#E4F1FE"), Color(hex: "#2A74C9")) // study and anything else
        }
    }

    static let stageGradient = LinearGradient(
        colors: [Color(hex: "#E6F0FA"), Color(hex: "#F8FBFE")],
        startPoint: .top, endPoint: .bottom
    )
}

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt64(s, radix: 16) ?? 0x888888
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .glossy(RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

extension View {
    /// Glossy black fill: brand gradient, a sheen on top, a thin light edge and a soft shadow.
    func glossy<S: InsettableShape>(_ shape: S) -> some View {
        background {
            ZStack {
                shape.fill(Theme.brandGradient)
                shape.fill(Theme.sheen)
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.28), radius: 12, y: 10)
        }
    }
}
