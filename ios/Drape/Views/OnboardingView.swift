import SwiftUI

// MARK: - Intro: three swipeable steps shown on first launch (style C)

struct IntroView: View {
    var onDone: () -> Void
    @State private var step = 0

    private let pages: [(title: String, body: String)] = [
        ("Snap one top", "Take a photo of a sweater, hoodie, shirt or tee. We’ll find its type and color."),
        ("Try it on the mannequin", "We match bottoms and shoes to your top. Tap an item — the mannequin wears it right away."),
        ("Save your looks", "Name it and tag it: Study, Walk, Date or Sport. Change it anytime in Wardrobe."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button("Skip", action: onDone)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.soft)
                    .opacity(step == 2 ? 0 : 1)
            }
            .frame(height: 44)
            .padding(.horizontal, 24)

            // Custom pager: a page-style TabView clips the card shadows.
            ZStack {
                switch step {
                case 0: SnapCard()
                case 1: TryOnCard()
                default: SaveCard()
                }
            }
            .id(step)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .frame(height: 400)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 40))
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color(hex: "#EEF4FB"), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 40))
            .shadow(color: Theme.blue.opacity(0.14), radius: 25, y: 20)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 20).onEnded { v in
                if v.translation.width < -50, step < 2 { withAnimation { step += 1 } }
                if v.translation.width > 50, step > 0 { withAnimation { step -= 1 } }
            })
            .padding(.horizontal, 24)
            .padding(.top, 6)

            VStack(alignment: .leading, spacing: 10) {
                Text(pages[step].title)
                    .font(.system(size: 30, weight: .heavy)).kerning(-0.3)
                    .foregroundStyle(Theme.ink)
                Text(pages[step].body)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.soft)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id(step)
            .transition(.opacity)
            .padding(.horizontal, 28)
            .padding(.top, 30)
            .animation(.easeOut(duration: 0.3), value: step)

            Spacer()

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
        .padding(.top, 8)
        .background(Theme.appBackground.ignoresSafeArea())
    }
}

// MARK: Step cards

/// Step 1: a "photo" of a navy sweater with camera frame corners and the recognized result.
private struct SnapCard: View {
    @State private var found = false

    var body: some View {
        ZStack {
            SweaterPhoto(color: Color(hex: "#2C4266"))
                .frame(width: 270, height: 300)
                .overlay(FrameCorners().padding(14))

            VStack {
                HStack {
                    Spacer()
                    Image(systemName: "camera.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Theme.brandGradient, in: Circle())
                        .shadow(color: Theme.deep.opacity(0.35), radius: 10, y: 8)
                }
                Spacer()
                HStack(spacing: 8) {
                    Circle().fill(Color(hex: "#2C4266")).frame(width: 14, height: 14)
                    Text("Sweater · Navy").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.blue)
                }
                .padding(.horizontal, 16).frame(height: 40)
                .background(.white, in: Capsule())
                .shadow(color: Theme.blue.opacity(0.2), radius: 14, y: 12)
                .scaleEffect(found ? 1 : 0.6)
                .opacity(found ? 1 : 0)
            }
            .padding(22)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { found = true }
        }
    }
}

/// Step 2: mannequin wearing the best match, with item chips.
private struct TryOnCard: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            MannequinView(gender: .male,
                          top: .sample(.top, "sweater", "navy", "#2C4266"),
                          bottom: .sample(.bottom, "chinos", "beige", "#C8B08A"),
                          shoes: .sample(.shoes, "sneakers", "white", "#F4F4F2"))
                .frame(height: 350)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 18)

            Text("Best match")
                .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.blue)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Color(hex: "#E4F1FE"), in: Capsule())
                .padding(22)

            ItemChip(color: "#C8B08A", name: "Beige chinos")
                .offset(x: 14, y: 250)
            ItemChip(color: "#F4F4F2", name: "White sneakers")
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 14)
                .offset(y: 336)
        }
    }
}

/// Step 3: three saved looks fanned out like cards.
private struct SaveCard: View {
    private struct Mini: Identifiable {
        let id: Int; let name: String; let occasion: String; let top: String; let bottom: String; let shoes: String
        let angle: Double; let x: CGFloat; let y: CGFloat
    }
    private let looks = [
        Mini(id: 0, name: "Coffee walk", occasion: "walk", top: "#EFE6D6", bottom: "#7FA3C8", shoes: "#A7AFBA", angle: -8, x: -76, y: 16),
        Mini(id: 1, name: "First date", occasion: "date", top: "#B5582E", bottom: "#2A2D33", shoes: "#33363C", angle: 7, x: 76, y: 16),
        Mini(id: 2, name: "Library day", occasion: "study", top: "#2C4266", bottom: "#C8B08A", shoes: "#F4F4F2", angle: 0, x: 0, y: 0),
    ]

    var body: some View {
        ZStack {
            ForEach(looks) { l in
                VStack(spacing: 6) {
                    MannequinView(gender: .male,
                                  top: .sample(.top, "sweater", "", l.top),
                                  bottom: .sample(.bottom, "pants", "", l.bottom),
                                  shoes: .sample(.shoes, "shoes", "", l.shoes))
                        .frame(height: 196)
                    Text(l.name).font(.system(size: 14, weight: .heavy)).foregroundStyle(Theme.ink)
                    OccasionTag(occasion: l.occasion)
                }
                .padding(.vertical, 14)
                .frame(width: 150, height: 300)
                .background(.white, in: RoundedRectangle(cornerRadius: 28))
                .shadow(color: Theme.blue.opacity(0.18), radius: 18, y: 16)
                .rotationEffect(.degrees(l.angle))
                .offset(x: l.x, y: l.y)
            }
        }
    }
}

// MARK: - Choose the mannequin

struct WelcomeView: View {
    var onPick: (Gender) -> Void
    @State private var picked: Gender = .male

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Who’s wearing it?")
                .font(.system(size: 30, weight: .heavy)).kerning(-0.3)
                .foregroundStyle(Theme.ink)
            Text("Pick a mannequin. You can change it later.")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.soft)
                .padding(.top, 10)

            HStack(spacing: 14) {
                ForEach(Gender.allCases) { card($0) }
            }
            .padding(.top, 26)
            .padding(.horizontal, -8)

            Spacer()
            Button("Continue") { onPick(picked) }
                .buttonStyle(WidePillStyle())
        }
        .padding(.horizontal, 28)
        .padding(.top, 26)
        .padding(.bottom, 12)
        .background(Theme.appBackground.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: picked)
    }

    private func card(_ g: Gender) -> some View {
        let on = picked == g
        return Button { withAnimation(.spring(response: 0.3)) { picked = g } } label: {
            VStack(spacing: 14) {
                MannequinView(gender: g,
                              top: .sample(.top, "polo", "white", "#F6F7F9"),
                              bottom: .sample(.bottom, "jeans", "light blue", "#7FA3C8"),
                              shoes: .sample(.shoes, "sneakers", "white", "#F4F4F2"))
                    .frame(height: 330)
                Text(g.title)
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.top, 24).padding(.bottom, 18)
            .frame(maxWidth: .infinity)
            .background(.white, in: RoundedRectangle(cornerRadius: 34))
            .overlay(RoundedRectangle(cornerRadius: 34).stroke(on ? Theme.blue : .clear, lineWidth: 3))
            .overlay(alignment: .topTrailing) {
                if on {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Theme.brandGradient, in: Circle())
                        .padding(12)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .shadow(color: Theme.blue.opacity(0.14), radius: 18, y: 16)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(g.title)
        .accessibilityAddTraits(on ? .isSelected : [])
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
                    .fill(i == current ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Color(hex: "#C9D8EA")))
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
            .background(Theme.brandGradient, in: Capsule())
            .shadow(color: Theme.deep.opacity(0.3), radius: 12, y: 12)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// White chip with a color dot and the item name.
private struct ItemChip: View {
    let color: String
    let name: String

    var body: some View {
        HStack(spacing: 7) {
            Circle().fill(Color(hex: color))
                .overlay(Circle().stroke(Color.black.opacity(0.12), lineWidth: 1.5))
                .frame(width: 13, height: 13)
            Text(name).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.deep)
        }
        .padding(.horizontal, 12).frame(height: 30)
        .background(.white, in: Capsule())
        .shadow(color: Theme.blue.opacity(0.12), radius: 10, y: 8)
        .fixedSize()
    }
}

/// A sweater lying on a beige blanket — stands in for a real photo.
private struct SweaterPhoto: View {
    let color: Color

    var body: some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(RadialGradient(colors: [Color(hex: "#EFE4D4"), Color(hex: "#D7C6AE")],
                                 center: UnitPoint(x: 0.3, y: 0.2), startRadius: 10, endRadius: 320))
            .overlay {
                SweaterShape()
                    .fill(color)
                    .overlay(SweaterShape().fill(LinearGradient(colors: [.white.opacity(0.22), .clear, .black.opacity(0.2)],
                                                                startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .frame(width: 200, height: 208)
                    .shadow(color: Color(hex: "#3C2814").opacity(0.25), radius: 10, y: 10)
            }
    }
}

/// Four white camera-frame corners.
private struct FrameCorners: View {
    var body: some View {
        ZStack {
            ForEach(0..<4) { i in
                CornerShape()
                    .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 34, height: 34)
                    .rotationEffect(.degrees(Double(i) * 90))
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: [Alignment.topLeading, .topTrailing, .bottomTrailing, .bottomLeading][i])
            }
        }
    }
}

private struct CornerShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + 14))
        p.addQuadCurve(to: CGPoint(x: r.minX + 14, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        return p
    }
}

#Preview("Intro") { IntroView {} }
#Preview("Choose mannequin") { WelcomeView { _ in } }
