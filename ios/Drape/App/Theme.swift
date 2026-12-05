import SwiftUI

enum Theme {
    static let ink = Color(hex: "#0E1B2D")
    static let blue = Color(hex: "#2A74C9")
    static let sky = Color(hex: "#5BC0F8")
    static let deep = Color(hex: "#1B3E78")
    static let soft = Color(hex: "#4A5A70")
    static let paper = Color(hex: "#F4F8FC")
    static let line = Color(hex: "#D3DFEC")
    static let muted = Color(hex: "#9AA9BE")

    static let brandGradient = LinearGradient(
        colors: [Color(hex: "#4AA8EE"), Color(hex: "#2E6DB8"), deep],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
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
            .background(Theme.brandGradient, in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: Theme.blue.opacity(0.3), radius: 12, y: 8)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
