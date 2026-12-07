import SwiftUI

// MARK: - Intro: three steps shown on first launch, with real clothes (Screens v4)

struct IntroView: View {
    var onDone: () -> Void
    @State private var step = 0

    private let pages: [(title: String, body: String)] = [
        ("Snap a piece", "A top, trousers or shoes. We cut it out and read its type and color in a second."),
        ("Pick what matches", "We suggest bottoms and shoes by color, weather and the day ahead. Missing something? Our basics fill in."),
        ("Save your looks", "Name them and tag the day: Study, Walk, Date or Sport. Your wardrobe fills up as you go."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button("Skip", action: onDone)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.graphite)
                    .opacity(step == 2 ? 0 : 1)
            }
            .frame(height: 44)
            .padding(.horizontal, 22)

            ZStack {
                Circle().fill(Theme.stone).frame(width: 330, height: 330)
                switch step {
                case 0: SnapStage()
                case 1: MatchStage()
                default: SaveStage()
                }
            }
            .id(step)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .frame(width: 390, height: 430)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 20).onEnded { v in
                if v.translation.width < -50, step < 2 { withAnimation { step += 1 } }
                if v.translation.width > 50, step > 0 { withAnimation { step -= 1 } }
            })

            VStack(alignment: .leading, spacing: 10) {
                Text(pages[step].title)
                    .font(.system(size: 32, weight: .heavy)).kerning(-0.5)
                    .foregroundStyle(Theme.ink)
                Text(pages[step].body)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.graphite)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id(step)
            .transition(.opacity)
            .padding(.horizontal, 28)
            .padding(.top, 18)
            .animation(.easeOut(duration: 0.3), value: step)

            Spacer(minLength: 0)

            VStack(spacing: 22) {
                PageDots(count: 3, current: $step)
                Button(step == 2 ? "Get started" : "Next") {
                    if step == 2 { onDone() } else { withAnimation { step += 1 } }
                }
                .buttonStyle(WidePillStyle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
    }
}

// MARK: Stages (the picture above the text on each step)

/// A real cut-out from the asset catalog with a soft shadow under it.
private struct Cutout: View {
    let name: String
    let width: CGFloat

    var body: some View {
        Image("intro-\(name)").resizable().scaledToFit()
            .frame(width: width)
            .shadow(color: Theme.shadowInk.opacity(0.18), radius: 7, y: 10)
            .accessibilityHidden(true)
    }
}

/// Gentle up-and-down float; off when Reduce Motion is on.
private struct Bob: ViewModifier {
    var period: Double = 4.2
    var delay: Double = 0
    @State private var up = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(y: up ? -7 : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: period / 2).repeatForever(autoreverses: true).delay(delay)) { up = true }
            }
    }
}

private extension View {
    func bob(_ period: Double = 4.2, delay: Double = 0) -> some View { modifier(Bob(period: period, delay: delay)) }
}

/// Step 1: a polaroid of the sweater, then the same sweater cut out, with the chip it was read as.
private struct SnapStage: View {
    @State private var scan = false
    @State private var cut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The photo, in a white polaroid frame.
            VStack(spacing: 0) {
                Image("intro-grey-sweater-photo").resizable().scaledToFill()
                    .frame(width: 142, height: 186).clipped()
                    .overlay(alignment: .top) {
                        Capsule().fill(.white).frame(height: 3).padding(.horizontal, 8)
                            .shadow(color: .white.opacity(0.8), radius: 7)
                            .offset(y: scan ? 170 : 14)
                            .opacity(reduceMotion ? 0 : 1)
                    }
                    .overlay(ViewfinderCorners().stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round)).padding(10))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                Text("your photo").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.graphite)
                    .frame(height: 34)
            }
            .padding([.top, .horizontal], 10)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
            .shadow(color: Theme.shadowInk.opacity(0.18), radius: 17, y: 18)
            .rotationEffect(.degrees(-7))
            .offset(x: 34, y: 50)
            .accessibilityLabel("Photo of a grey sweater")

            ZStack {
                DashedArrow(head: false).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, dash: [4, 6]))
                DashedArrow(head: true).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
            }
            .frame(width: 74, height: 60)
            .offset(x: 150, y: 270)
            .accessibilityHidden(true)

            Cutout(name: "grey-sweater", width: 162)
                .bob()
                .rotationEffect(.degrees(5))
                .offset(x: 202, y: 112)
                .scaleEffect(cut ? 1 : 0.7)
                .opacity(cut ? 1 : 0)

            ReadChip(dot: Color(hex: "#9C9EA1"), text: "Sweater · Grey")
                .frame(width: 334, alignment: .trailing)
                .offset(y: 356)
                .scaleEffect(cut ? 1 : 0.6)
                .opacity(cut ? 1 : 0)
        }
        .frame(width: 390, height: 430, alignment: .topLeading)
        .task {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { scan = true }
            }
            try? await Task.sleep(for: .milliseconds(500))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { cut = true }
        }
    }
}

/// White pill with a color dot, the item type and a green check.
private struct ReadChip: View {
    let dot: Color
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(dot).frame(width: 14, height: 14)
                .overlay(Circle().stroke(.black.opacity(0.12), lineWidth: 1))
            Text(text).font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
            Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color(hex: "#2F7D4B"))
        }
        .padding(.horizontal, 16).frame(height: 40)
        .background(Theme.card, in: Capsule())
        .shadow(color: Theme.shadowInk.opacity(0.18), radius: 13, y: 12)
        .fixedSize()
    }
}

/// Step 2: your sweater on top, three bottoms under it; the best one is ringed.
private struct MatchStage: View {
    var body: some View {
        VStack(spacing: 0) {
            Cutout(name: "grey-sweater", width: 150).bob()
            Text("Your sweater")
                .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.ink)
                .padding(.horizontal, 12).frame(height: 26)
                .background(Theme.card, in: Capsule())
                .padding(.top, 6)
            HStack(alignment: .bottom, spacing: 12) {
                option("black-jeans", "Black jeans", width: 50).rotationEffect(.degrees(-4)).offset(y: 6)
                option("beige-chinos", "Beige chinos", width: 54, best: true)
                option("grey-trousers", "Grey trousers", width: 58).rotationEffect(.degrees(4)).offset(y: 6)
            }
            .padding(.top, 18)
            Text("Grey and beige are calm neutrals")
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.graphite)
                .padding(.top, 14)
        }
        .padding(.top, 18)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func option(_ name: String, _ label: String, width: CGFloat, best: Bool = false) -> some View {
        VStack(spacing: 0) {
            Cutout(name: name, width: width).frame(maxHeight: .infinity)
            Text(label).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.ink).lineLimit(1)
        }
        .padding(.top, 14).padding(.bottom, 10)
        .frame(width: 104, height: 150)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(best ? Theme.ink : .clear, lineWidth: 2.5))
        .shadow(color: Theme.shadowInk.opacity(best ? 0.16 : 0.10), radius: best ? 15 : 12, y: best ? 16 : 10)
        .overlay(alignment: .top) {
            if best {
                Text("Best match").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).frame(height: 24)
                    .background(Theme.ink, in: Capsule())
                    .offset(y: -12)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(best ? "\(label), best match" : label)
    }
}

/// Step 3: three saved looks fanned out, the middle one in front, and a "Saved" chip.
private struct SaveStage: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            card("blue-shirt", "beige-chinos", "brown-boots", "Coffee walk", "walk")
                .scaleEffect(0.86, anchor: .bottom).rotationEffect(.degrees(-8), anchor: .bottom)
                .offset(x: 22, y: 118)
            card("grey-hoodie", "black-joggers", "run-shoes", "Morning run", "sport")
                .scaleEffect(0.86, anchor: .bottom).rotationEffect(.degrees(8), anchor: .bottom)
                .offset(x: 200, y: 118)
            card("grey-sweater", "black-jeans", "white-sneakers", "Library day", "study")
                .bob(5)
                .offset(x: 111, y: 52)
            Label("Saved to Wardrobe", systemImage: "bookmark.fill")
                .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                .padding(.horizontal, 16).frame(height: 40)
                .background(Theme.card, in: Capsule())
                .shadow(color: Theme.shadowInk.opacity(0.18), radius: 13, y: 12)
                .frame(width: 390)
                .offset(y: 384)
        }
        .frame(width: 390, height: 430, alignment: .topLeading)
    }

    private func card(_ top: String, _ bottom: String, _ shoes: String, _ name: String, _ occasion: String) -> some View {
        ZStack(alignment: .topLeading) {
            Cutout(name: top, width: 104).frame(width: 168).offset(y: 14)
            Cutout(name: bottom, width: 58).rotationEffect(.degrees(-3)).offset(x: 18, y: 92)
            Cutout(name: shoes, width: 84).rotationEffect(.degrees(4)).offset(x: 74, y: 150)
            HStack(spacing: 4) {
                Text(name).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                OccasionTag(occasion: occasion, size: 10)
            }
            .padding(.horizontal, 12)
            .frame(width: 168, height: 262, alignment: .bottom)
            .padding(.bottom, 12)
        }
        .frame(width: 168, height: 262, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 26))
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .shadow(color: Theme.shadowInk.opacity(0.16), radius: 18, y: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(occasion)")
    }
}

/// Four rounded corners of a camera viewfinder.
private struct ViewfinderCorners: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let l: CGFloat = 20
        p.move(to: CGPoint(x: r.minX, y: r.minY + l)); p.addLine(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX + l, y: r.minY))
        p.move(to: CGPoint(x: r.maxX - l, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY + l))
        p.move(to: CGPoint(x: r.minX, y: r.maxY - l)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX + l, y: r.maxY))
        p.move(to: CGPoint(x: r.maxX - l, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - l))
        return p
    }
}

/// Dashed curve from the photo to the cut-out, with an arrow head.
private struct DashedArrow: Shape {
    let head: Bool

    func path(in r: CGRect) -> Path {
        let sx = r.width / 74, sy = r.height / 60
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var p = Path()
        if head {
            p.move(to: pt(51, 36)); p.addLine(to: pt(61, 43)); p.addLine(to: pt(64, 31))
        } else {
            p.move(to: pt(6, 8)); p.addQuadCurve(to: pt(60, 40), control: pt(44, 0))
        }
        return p
    }
}

// MARK: - Shared pieces

/// Dots under the intro; the active one is a wider gradient pill.
struct PageDots: View {
    let count: Int
    @Binding var current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? Theme.ink : Color(hex: "#C4C4C1"))
                    .frame(width: i == current ? 22 : 8, height: 8)
                    .onTapGesture { withAnimation { current = i } }
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(response: 0.3), value: current)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(count)")
    }
}

/// Full-width gradient pill, 54 pt high — the main button in style C.
struct WidePillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .glossy(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview("Intro") { IntroView {} }
