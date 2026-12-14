import SwiftUI
import UIKit

/// Outfit is the app's only typeface. Files live in Resources/Fonts (OFL licence).
enum Outfit {
    static func name(_ weight: Font.Weight) -> String {
        switch weight {
        case .black: return "Outfit-Black"
        case .heavy: return "Outfit-ExtraBold"
        case .bold: return "Outfit-Bold"
        case .semibold: return "Outfit-SemiBold"
        case .medium: return "Outfit-Medium"
        default: return "Outfit-Regular"
        }
    }

    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> UIFont {
        UIFont(name: name(weight), size: size) ?? .systemFont(ofSize: size)
    }
}

extension Font {
    static func outfit(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom(Outfit.name(weight), fixedSize: size)
    }
}
