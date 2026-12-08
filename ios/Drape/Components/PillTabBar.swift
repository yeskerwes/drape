import SwiftUI

/// Floating glass tab bar: a rounded pill above the home indicator.
/// Home and Wardrobe are icon-only tabs (the active one sits in a light inset pill);
/// the camera is a glossy black circle in the middle.
struct PillTabBar: View {
    @Binding var tab: Tab
    var onCamera: () -> Void
    @Namespace private var pill

    static let barHeight: CGFloat = 66
    /// Bottom inset for screen content so nothing hides behind the bar.
    static let contentInset: CGFloat = barHeight + 20

    var body: some View {
        HStack(spacing: 0) {
            item("Home", glyph: .home, size: 25, value: .today)
            Spacer(minLength: 8)
            cameraButton
            Spacer(minLength: 8)
            item("Wardrobe", glyph: .hanger, size: 26, value: .wardrobe)
        }
        .padding(.horizontal, 7)
        .frame(height: Self.barHeight)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(.white.opacity(0.45)))
                .overlay(Capsule().strokeBorder(.white.opacity(0.95), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 15, y: 14)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 4)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab)
        .sensoryFeedback(.selection, trigger: tab)
    }

    private var cameraButton: some View {
        Button(action: onCamera) {
            TabGlyph(kind: .camera)
                .stroke(.white, style: TabGlyph.line(22))
                .frame(width: 22, height: 22)
                .frame(width: 52, height: 52)
                .glossy(Circle())
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel("Snap a top")
    }

    private func item(_ title: String, glyph: TabGlyph.Kind, size: CGFloat, value: Tab) -> some View {
        let on = tab == value
        let color = on ? Theme.ink : TabGlyph.idle
        return Button { tab = value } label: {
            ZStack {
                // The active house is filled, like on the canvas; the hanger stays a line.
                if on && glyph == .home { TabGlyph(kind: glyph).fill(color) }
                TabGlyph(kind: glyph).stroke(color, style: TabGlyph.line(size))
            }
                .frame(width: size, height: size)
                .frame(width: 104, height: 52)
                .background {
                    if on {
                        // Light inset pill under the active tab; slides between tabs.
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.ink.opacity(0.05), Theme.ink.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                            .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 1))
                            .matchedGeometryEffect(id: "pill", in: pill)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Tab bar icons from the canvas (nav_v04): drawn on a 24 × 24 grid with a 2-unit round line.
struct TabGlyph: Shape {
    enum Kind { case home, camera, hanger }
    let kind: Kind

    static let idle = Color(hex: "#8A8E96")
    static func line(_ size: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: 2 * size / 24, lineCap: .round, lineJoin: .round)
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        switch kind {
        case .home:
            p.move(to: pt(4, 10.6))
            p.addLine(to: pt(12, 4))
            p.addLine(to: pt(20, 10.6))
            p.addLine(to: pt(20, 19))
            p.addQuadCurve(to: pt(18.8, 20.2), control: pt(20, 20.2))
            p.addLine(to: pt(5.2, 20.2))
            p.addQuadCurve(to: pt(4, 19), control: pt(4, 20.2))
            p.closeSubpath()
        case .camera:
            p.move(to: pt(4, 8))
            p.addLine(to: pt(7, 8))
            p.addLine(to: pt(8.6, 5.6))
            p.addLine(to: pt(15.4, 5.6))
            p.addLine(to: pt(17, 8))
            p.addLine(to: pt(20, 8))
            p.addLine(to: pt(20, 19))
            p.addLine(to: pt(4, 19))
            p.closeSubpath()
            p.addEllipse(in: CGRect(x: 12 - 3.2, y: 13.5 - 3.2, width: 6.4, height: 6.4))
        case .hanger:
            // The hook's head: a circle of radius 2 around (12, 6.46), from its left side over the top to the lower right.
            let c = pt(12, 6.46)
            p.move(to: pt(10, 6.5))
            for i in 1...24 {
                let a = (179 + 241 * Double(i) / 24) * .pi / 180
                p.addLine(to: pt(c.x + 2 * cos(a), c.y + 2 * sin(a)))
            }
            p.addCurve(to: pt(12, 9.8), control1: pt(12.4, 8.6), control2: pt(12, 9.1))
            p.addLine(to: pt(12, 10.5))
            p.addLine(to: pt(3, 16.5))
            p.addCurve(to: pt(3.6, 18.5), control1: pt(2.1, 17.1), control2: pt(2.5, 18.5))
            p.addLine(to: pt(20.4, 18.5))
            p.addCurve(to: pt(21, 16.5), control1: pt(21.5, 18.5), control2: pt(21.9, 17.1))
            p.addLine(to: pt(12, 10.5))
        }
        let k = r.width / 24
        return p.applying(CGAffineTransform(scaleX: k, y: k).translatedBy(x: r.minX / k, y: r.minY / k))
    }
}

private struct TabPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    struct Demo: View {
        @State var tab: Tab = .today
        var body: some View {
            ZStack(alignment: .bottom) {
                Theme.appBackground.ignoresSafeArea()
                PillTabBar(tab: $tab, onCamera: {})
            }
        }
    }
    return Demo()
}
