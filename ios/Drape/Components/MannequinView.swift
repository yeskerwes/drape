import SwiftUI

/// 2D mannequin with three clothing layers.
///
/// MVP draws simple shapes. Final version: PNG layers rendered in Blender
/// (body per gender + grey garment templates), tinted with `.colorMultiply`.
struct MannequinView: View {
    var gender: Gender = .male
    var top: Item?
    var bottom: Item?
    var shoes: Item?

    private let skin = Color(hex: "#ECC3A3")
    private let base = Color(hex: "#D9E0E9")

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.height / 520
            let shoulder: CGFloat = gender == .male ? 80 : 68
            ZStack(alignment: .top) {
                // Body
                Ellipse().fill(Color.black.opacity(0.12)).frame(width: 120 * s, height: 14 * s).offset(y: 492 * s)
                legs(s, color: skin)
                arms(s, shoulder: shoulder, color: skin)
                RoundedRectangle(cornerRadius: 24 * s).fill(base)
                    .frame(width: shoulder * s, height: 160 * s).offset(y: 136 * s)
                head(s)

                // Clothes (bottom, then top, then shoes)
                if let bottom { legs(s, color: Color(hex: bottom.colorHex), widen: 4) }
                if let top {
                    let c = Color(hex: top.colorHex)
                    arms(s, shoulder: shoulder, color: c, widen: 4)
                    RoundedRectangle(cornerRadius: 24 * s).fill(c)
                        .frame(width: (shoulder + 6) * s, height: 150 * s).offset(y: 130 * s)
                        .overlay(alignment: .top) { volume(s).frame(width: (shoulder + 6) * s, height: 150 * s).offset(y: 130 * s) }
                }
                if let shoes {
                    HStack(spacing: 6 * s) {
                        Capsule().fill(Color(hex: shoes.colorHex))
                        Capsule().fill(Color(hex: shoes.colorHex))
                    }
                    .frame(width: 80 * s, height: 22 * s).offset(y: 470 * s)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .aspectRatio(200 / 520, contentMode: .fit)
        .accessibilityLabel("Mannequin wearing \([top, bottom, shoes].compactMap { $0?.title }.joined(separator: ", "))")
    }

    private func head(_ s: CGFloat) -> some View {
        ZStack {
            Ellipse().fill(skin).frame(width: 82 * s, height: 96 * s)
            HStack(spacing: 14 * s) {
                eye(s)
                eye(s)
            }
            .offset(y: 6 * s)
            Capsule().fill(Color(hex: "#5A3A24")).frame(width: 84 * s, height: 30 * s).offset(y: -36 * s)
        }
        .offset(y: 24 * s)
    }

    private func eye(_ s: CGFloat) -> some View {
        ZStack {
            Ellipse().fill(.white).frame(width: 16 * s, height: 19 * s)
            Circle().fill(Color(hex: "#5A3A22")).frame(width: 11 * s)
            Circle().fill(.white).frame(width: 4 * s).offset(x: -2 * s, y: -3 * s)
        }
    }

    private func arms(_ s: CGFloat, shoulder: CGFloat, color: Color, widen: CGFloat = 0) -> some View {
        HStack(spacing: shoulder * s) {
            Capsule().fill(color).frame(width: (16 + widen) * s, height: 140 * s).rotationEffect(.degrees(4))
            Capsule().fill(color).frame(width: (16 + widen) * s, height: 140 * s).rotationEffect(.degrees(-4))
        }
        .offset(y: 140 * s)
    }

    private func legs(_ s: CGFloat, color: Color, widen: CGFloat = 0) -> some View {
        HStack(spacing: 4 * s) {
            Capsule().fill(color).frame(width: (24 + widen) * s, height: 190 * s)
            Capsule().fill(color).frame(width: (24 + widen) * s, height: 190 * s)
        }
        .offset(y: 286 * s)
    }

    private func volume(_ s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 24 * s)
            .fill(LinearGradient(colors: [.white.opacity(0.18), .clear, .black.opacity(0.18)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}
