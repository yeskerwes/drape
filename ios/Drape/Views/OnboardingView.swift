import SwiftUI

// MARK: - Intro: three swipeable steps shown on first launch (style C)

struct IntroView: View {
    var onDone: () -> Void
    @State private var step = 0

    private let pages: [(title: String, body: String)] = [
        ("Snap one top", "Take a photo of a sweater, hoodie, shirt or tee. We cut it out and find its type and color."),
        ("Pick what matches", "Our model suggests 3–4 bottoms and shoes that go with your top. Pick the ones you own."),
        ("Save your looks", "Name it and tag it: Study, Work, Walk, Date or Sport. Change it anytime in Wardrobe."),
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
                case 1: MatchCard()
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

private enum Sample {
    static let sweater = Item.sample(.top, "sweater", "navy", "#2C4266")
    static let beige = Item.sample(.bottom, "trousers", "beige", "#C8B08A")
    static let lightJeans = Item.sample(.bottom, "jeans", "light blue", "#8EAFD3")
    static let skirt = Item.sample(.bottom, "skirt", "black", "#2A2D33")
    static let sneakers = Item.sample(.shoes, "sneakers", "white", "#F4F4F2")
}

/// Step 1: a photo of a sweater turns into a cut-out sticker.
private struct SnapCard: View {
    @State private var cut = false

    var body: some View {
        ZStack {
            SweaterPhoto(color: Color(hex: "#2C4266"))
                .frame(width: 150, height: 180)
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white, lineWidth: 5))
                .rotationEffect(.degrees(-7))
                .shadow(color: Color(hex: "#3C2814").opacity(0.2), radius: 13, y: 12)
                .offset(x: -80, y: -60)

            Image(systemName: "arrow.turn.right.down")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.blue)
                .offset(x: 10, y: 30)

            ItemSticker(item: Sample.sweater)
                .frame(width: 190, height: 190)
                .offset(x: 60, y: 50)
                .scaleEffect(cut ? 1 : 0.7)
                .opacity(cut ? 1 : 0)

            HStack(spacing: 8) {
                Circle().fill(Color(hex: "#2C4266")).frame(width: 14, height: 14)
                Text("Sweater · Navy").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.blue)
            }
            .padding(.horizontal, 16).frame(height: 40)
            .background(.white, in: Capsule())
            .shadow(color: Theme.blue.opacity(0.2), radius: 14, y: 12)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 22)
            .opacity(cut ? 1 : 0)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { cut = true }
        }
    }
}

/// Step 2: the top, and three suggested bottoms — the best one highlighted.
private struct MatchCard: View {
    var body: some View {
        VStack(spacing: 4) {
            ItemSticker(item: Sample.sweater).frame(height: 150)
            Text("Your top").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.soft)
                .padding(.bottom, 12)
            HStack(spacing: 10) {
                option(Sample.beige, "Beige trousers", best: true)
                option(Sample.lightJeans, "Light jeans", best: false)
                option(Sample.skirt, "Black skirt", best: false)
            }
        }
        .padding(.horizontal, 16)
    }

    private func option(_ item: Item, _ name: String, best: Bool) -> some View {
        VStack(spacing: 4) {
            ItemSticker(item: item).frame(height: 104)
            Text(name).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.ink).lineLimit(1)
        }
        .frame(maxWidth: .infinity).frame(height: 168, alignment: .bottom).padding(.bottom, 10)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(best ? Theme.blue : .white, lineWidth: 2))
        .shadow(color: Theme.blue.opacity(0.12), radius: 11, y: 10)
        .overlay(alignment: .top) {
            if best {
                Text("Best match").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Theme.brandGradient, in: Capsule())
                    .offset(y: -10)
            }
        }
    }
}

/// Step 3: three saved looks fanned out like cards.
private struct SaveCard: View {
    private struct Mini: Identifiable {
        let id: Int; let name: String; let occasion: String; let top: Item; let bottom: Item; let shoes: Item
        let angle: Double; let x: CGFloat; let y: CGFloat
    }
    private let looks = [
        Mini(id: 0, name: "Coffee walk", occasion: "walk", top: .sample(.top, "hoodie", "cream", "#EFE6D6"),
             bottom: Sample.lightJeans, shoes: Sample.sneakers, angle: -8, x: -76, y: 16),
        Mini(id: 1, name: "First date", occasion: "date", top: .sample(.top, "shirt", "pink", "#F3D6DE"),
             bottom: Sample.skirt, shoes: .sample(.shoes, "loafers", "brown", "#7A5236"), angle: 7, x: 76, y: 16),
        Mini(id: 2, name: "Library day", occasion: "study", top: Sample.sweater, bottom: Sample.beige, shoes: Sample.sneakers, angle: 0, x: 0, y: 0),
    ]

    var body: some View {
        ZStack {
            ForEach(looks) { l in
                VStack(spacing: 6) {
                    CollageView(top: l.top, bottom: l.bottom, shoes: l.shoes).frame(width: 130)
                    Spacer(minLength: 0)
                    Text(l.name).font(.system(size: 14, weight: .heavy)).foregroundStyle(Theme.ink)
                    OccasionTag(occasion: l.occasion)
                }
                .padding(.top, 16).padding(.bottom, 14)
                .frame(width: 150, height: 300)
                .background(.white, in: RoundedRectangle(cornerRadius: 28))
                .shadow(color: Theme.blue.opacity(0.18), radius: 18, y: 16)
                .rotationEffect(.degrees(l.angle))
                .offset(x: l.x, y: l.y)
            }
        }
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
                    .aspectRatio(200 / 208, contentMode: .fit)
                    .padding(18)
                    .shadow(color: Color(hex: "#3C2814").opacity(0.25), radius: 10, y: 10)
            }
    }
}

#Preview("Intro") { IntroView {} }
