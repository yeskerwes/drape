import SwiftUI

// Visual building blocks shared by onboarding, welcome and Today:
// the fitting-room arch, swinging hang tags, falling weather and garment shapes.

/// Fitting-room arch: fully round top, softly rounded bottom corners.
struct ArchShape: Shape {
    var bottomRadius: CGFloat = 28

    func path(in rect: CGRect) -> Path {
        let r = rect.width / 2
        let b = min(bottomRadius, r)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.midX, y: rect.minY + r), radius: r,
                 startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - b))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - b, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + b, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - b), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// Price-tag outline: top corners cut diagonally.
struct TagShape: Shape {
    var cut: CGFloat = 13

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + cut, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - cut, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + cut))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cut))
        p.closeSubpath()
        return p
    }
}

/// A clothing hang tag on a string that gently sways.
struct HangTag: View {
    var label: String
    var value: String
    var swatch: Color? = nil
    var detail: String? = nil
    var valueSize: CGFloat = 15
    var tilt: Double = -6

    @State private var swing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Theme.ink.opacity(0.45)).frame(width: 1.5, height: 22)
            VStack(alignment: .leading, spacing: 2) {
                if !label.isEmpty {
                    Text(label.uppercased())
                        .font(.system(size: 9.5, weight: .semibold)).kerning(1.4)
                        .foregroundStyle(Theme.accent)
                }
                HStack(spacing: 6) {
                    if let swatch {
                        Circle().fill(swatch).frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Theme.ink.opacity(0.15), lineWidth: 1.5))
                    }
                    Text(value).font(.system(size: valueSize, weight: .heavy)).foregroundStyle(Theme.ink)
                        .lineLimit(1).fixedSize()
                }
                if let detail {
                    Text(detail).font(.caption.weight(.medium)).foregroundStyle(Theme.soft)
                }
            }
            .padding(.horizontal, 12).padding(.top, 18).padding(.bottom, 9)
            .background(Theme.card, in: TagShape())
            .overlay(alignment: .top) {
                Circle().fill(Color(hex: "#C9D8E8")).frame(width: 7, height: 7).padding(.top, 6)
            }
            .shadow(color: Theme.ink.opacity(0.2), radius: 8, y: 6)
        }
        .rotationEffect(.degrees(tilt + (swing ? 4 : 0)), anchor: .top)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { swing = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)\(detail.map { ", \($0)" } ?? "")")
    }
}

/// Falling snow or rain drawn on a canvas.
struct Precipitation: View {
    enum Kind { case snow, rain }
    var kind: Kind = .snow
    var count = 34

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<count {
                    let seed = Double(i) * 12.9898
                    let x0 = (sin(seed) * 0.5 + 0.5) * size.width
                    let speed = kind == .snow ? 28 + Double(i % 5) * 9 : 260 + Double(i % 4) * 60
                    let y = (t * speed + Double(i) * 47).truncatingRemainder(dividingBy: size.height + 20) - 10
                    let opacity = 0.45 + Double(i % 5) / 10
                    switch kind {
                    case .snow:
                        let r = 1.5 + Double(i % 4)
                        let x = x0 + sin(t * 0.8 + seed) * 8
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(opacity)))
                    case .rain:
                        var p = Path()
                        p.move(to: CGPoint(x: x0, y: y))
                        p.addLine(to: CGPoint(x: x0 - 3, y: y + 12))
                        ctx.stroke(p, with: .color(.white.opacity(opacity * 0.7)), lineWidth: 1.4)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// DRAPE logo mark: a "D" whose curve falls like folds of fabric (240×260 design units).
struct DMark: View {
    var body: some View {
        Canvas { ctx, size in
            let sx = size.width / 240, sy = size.height / 260
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [Theme.sky, Color(hex: "#2C2E33")]),
                startPoint: pt(0, 260), endPoint: pt(240, 0))
            func fold(_ c1: CGPoint, _ c2: CGPoint, _ mid: CGPoint, _ c3: CGPoint, _ c4: CGPoint, _ w: CGFloat) {
                var p = Path()
                p.move(to: pt(24, 12))
                p.addCurve(to: mid, control1: c1, control2: c2)
                p.addCurve(to: pt(24, 248), control1: c3, control2: c4)
                ctx.stroke(p, with: shading, style: StrokeStyle(lineWidth: w * sx, lineCap: .round))
            }
            var spine = Path(); spine.move(to: pt(24, 12)); spine.addLine(to: pt(24, 248))
            ctx.stroke(spine, with: shading, style: StrokeStyle(lineWidth: 20 * sx, lineCap: .round))
            fold(pt(150, 12), pt(226, 70), pt(226, 130), pt(226, 190), pt(150, 248), 18)
            fold(pt(120, 34), pt(172, 84), pt(170, 130), pt(168, 178), pt(118, 226), 9)
            fold(pt(84, 56), pt(112, 96), pt(110, 130), pt(108, 166), pt(82, 206), 5)
        }
        .aspectRatio(240 / 260, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Four-point sparkle.
struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), w = r.width / 2, k = w * 0.17
        p.move(to: CGPoint(x: c.x, y: r.minY))
        p.addLine(to: CGPoint(x: c.x + k, y: c.y - k))
        p.addLine(to: CGPoint(x: r.maxX, y: c.y))
        p.addLine(to: CGPoint(x: c.x + k, y: c.y + k))
        p.addLine(to: CGPoint(x: c.x, y: r.maxY))
        p.addLine(to: CGPoint(x: c.x - k, y: c.y + k))
        p.addLine(to: CGPoint(x: r.minX, y: c.y))
        p.addLine(to: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }
}

/// Twinkling sparkle.
struct Twinkle: View {
    var size: CGFloat = 18
    var color: Color = .white
    var delay: Double = 0
    @State private var on = false

    var body: some View {
        Sparkle().fill(color)
            .frame(width: size, height: size)
            .scaleEffect(on ? 1 : 0.7).opacity(on ? 1 : 0.3)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.2).repeatForever().delay(delay)) { on = true }
            }
            .accessibilityHidden(true)
    }
}

/// Flat sweater silhouette (100×104 design units).
struct SweaterShape: Shape {
    func path(in r: CGRect) -> Path {
        let sx = r.width / 100, sy = r.height / 104
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var p = Path()
        p.move(to: pt(38, 20))
        p.addQuadCurve(to: pt(62, 20), control: pt(50, 28))
        p.addLine(to: pt(80, 26))
        p.addQuadCurve(to: pt(87, 36), control: pt(86, 29))
        p.addLine(to: pt(97, 72)); p.addLine(to: pt(85, 77)); p.addLine(to: pt(76, 50))
        p.addLine(to: pt(77, 100)); p.addLine(to: pt(23, 100)); p.addLine(to: pt(24, 50))
        p.addLine(to: pt(15, 77)); p.addLine(to: pt(3, 72)); p.addLine(to: pt(13, 36))
        p.addQuadCurve(to: pt(20, 26), control: pt(14, 29))
        p.closeSubpath()
        return p
    }
}

/// Soft wave used as the bottom edge of the weather backdrop.
struct WaveEdge: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.48))
        p.addCurve(to: CGPoint(x: r.width * 0.51, y: r.minY + r.height * 0.43),
                   control1: CGPoint(x: r.width * 0.18, y: r.minY),
                   control2: CGPoint(x: r.width * 0.33, y: r.minY + r.height * 0.74))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.3),
                   control1: CGPoint(x: r.width * 0.69, y: r.minY + r.height * 0.13),
                   control2: CGPoint(x: r.width * 0.85, y: r.minY + r.height * 0.56))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Full-width pill button with the brand gradient and an arrow.
struct GradientPillStyle: ButtonStyle {
    var arrow = true

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 10) {
            configuration.label
            if arrow { Image(systemName: "arrow.right").font(.system(size: 16, weight: .bold)) }
        }
        .font(.system(size: 17, weight: .heavy))
        .foregroundStyle(.white)
        .padding(.horizontal, 26)
        .frame(minHeight: 58)
        .glossy(Capsule())
        .scaleEffect(configuration.isPressed ? 0.96 : 1)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension Theme {
    static let archGradient = LinearGradient(
        colors: [Color(hex: "#2C2E33"), Color(hex: "#0B0C0E"), deep],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

extension Item {
    /// Local item for illustrations (onboarding, previews) — never sent to the API.
    static func sample(_ slot: Slot, _ category: String, _ colorName: String, _ hex: String) -> Item {
        Item(id: -abs(hex.hashValue % 100_000), slot: slot, category: category,
             colorName: colorName, colorHex: hex, source: "basic", imagePath: nil)
    }
}

// MARK: - Status bar fade

/// A strip of the page background behind the status bar, fading out just below it,
/// so content scrolled up doesn't run into the clock and battery.
struct StatusBarFade: ViewModifier {
    /// Height of the status bar area, from the key window.
    private var top: CGFloat {
        let scene = UIApplication.shared.connectedScenes.first { $0 is UIWindowScene } as? UIWindowScene
        return scene?.windows.first { $0.isKeyWindow }?.safeAreaInsets.top ?? scene?.windows.first?.safeAreaInsets.top ?? 54
    }

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            GeometryReader { geo in
                // How far the top of this view sits below the screen top (0 if it already reaches it).
                let fromTop = geo.frame(in: .global).minY
                LinearGradient(stops: [.init(color: Color(hex: "#E8E8E6"), location: 0),
                                       .init(color: Color(hex: "#E8E8E6"), location: 0.75),
                                       .init(color: Color(hex: "#E8E8E6").opacity(0), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(width: geo.size.width, height: top + 16)
                    .offset(y: -fromTop)
                    .opacity(fromTop < top + 1 ? 1 : 0) // only on screens that reach up to the status bar
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func statusBarFade() -> some View { modifier(StatusBarFade()) }
}


/// Switches the wardrobe between men's and women's clothes. Unisex pieces (sweaters, tees, sneakers) stay in both.
struct ProfileToggle: View {
    @EnvironmentObject private var store: WardrobeStore

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { store.profile = store.profile.other }
        } label: {
            // An HStack, not a Label: in the toolbar a Label shows its icon only.
            HStack(spacing: 5) {
                Image(systemName: store.profile.icon).contentTransition(.symbolEffect(.replace))
                // Always as wide as "Women", so the bar (and the title next to it) doesn't shift for "Men".
                ZStack(alignment: .leading) {
                    Text(Profile.women.title).hidden()
                    Text(store.profile.title)
                }
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 4)
            .fixedSize()
        }
        .sensoryFeedback(.selection, trigger: store.profile)
        .accessibilityLabel("Wardrobe: \(store.profile.title)")
        .accessibilityHint("Switches to \(store.profile.other.title.lowercased())'s clothes")
    }
}
