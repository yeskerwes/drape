import SwiftUI

// MARK: - Intro: three swipeable steps shown on first launch

struct IntroView: View {
    var onDone: () -> Void
    @State private var step = 0

    private let titles = ["Snap it. We’ll tag it.", "Try it on. Tap a color.", "Snowing? Already dressed."]
    private let subtitles = [
        "One photo of a top — DRAPE knows its type and color.",
        "Your mannequin changes in a second. Go on — tap the circles.",
        "Every morning DRAPE picks a look from your wardrobe for the weather.",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                BrandMark()
                Spacer()
                Button("Skip", action: onDone)
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.soft)
            }
            .padding(.horizontal, 24)

            // Custom pager: a page-style TabView clips the shadows and can open on the wrong page.
            ZStack {
                switch step {
                case 0: SnapStep()
                case 1: TryOnStep()
                default: WeatherStep()
                }
            }
            .id(step)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .frame(height: 470)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 20).onEnded { v in
                if v.translation.width < -50, step < 2 { withAnimation { step += 1 } }
                if v.translation.width > 50, step > 0 { withAnimation { step -= 1 } }
            })
            .padding(.top, 18)

            VStack(alignment: .leading, spacing: 10) {
                Text(titles[step])
                    .font(.system(size: 32, weight: .heavy)).kerning(-0.6)
                    .foregroundStyle(Theme.ink)
                    .id(step)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                Text(subtitles[step]).font(.body).foregroundStyle(Theme.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24).padding(.top, 22)
            .animation(.easeOut(duration: 0.3), value: step)

            Spacer()

            HStack {
                PageDots(count: 3, current: $step)
                Spacer()
                Button(step == 2 ? "Get dressed" : "Next") {
                    if step == 2 { onDone() } else { withAnimation { step += 1 } }
                }
                .buttonStyle(GradientPillStyle())
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
        }
        .padding(.top, 8)
        .background(Theme.paper.ignoresSafeArea())
    }
}

private struct SnapStep: View {
    @State private var scan = false

    var body: some View {
        ZStack {
            ArchShape().fill(Theme.archGradient)
                .frame(width: 300, height: 410)
                .shadow(color: Theme.deep.opacity(0.25), radius: 14, y: 10)
                .overlay(alignment: .topLeading) { Twinkle(size: 20).offset(x: 64, y: 70) }
                .overlay(alignment: .topTrailing) { Twinkle(size: 13, color: Color(hex: "#BFE8FF"), delay: 0.6).offset(x: -70, y: 56) }

            // Polaroid of the snapped sweater with a moving scan line.
            VStack(spacing: 8) {
                ZStack(alignment: .top) {
                    RadialGradient(colors: [.white, Color(hex: "#DCE7F2")], center: .init(x: 0.5, y: 0.4), startRadius: 4, endRadius: 120)
                    SweaterShape().fill(Color(hex: "#1F2329")).frame(width: 132, height: 138).padding(.top, 20)
                    LinearGradient(colors: [.clear, Theme.blue, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(height: 3)
                        .shadow(color: Theme.sky, radius: 8)
                        .offset(y: scan ? 160 : 10)
                }
                .frame(width: 164, height: 176)
                .clipShape(RoundedRectangle(cornerRadius: 3))
                Text("my new sweater").font(.footnote.weight(.bold)).foregroundStyle(Theme.soft)
            }
            .padding(10).padding(.bottom, 14)
            .background(.white, in: RoundedRectangle(cornerRadius: 6))
            .rotationEffect(.degrees(-4))
            .shadow(color: Theme.ink.opacity(0.35), radius: 16, y: 14)
            .offset(y: -10)

            HangTag(label: "Found", value: "Sweater", swatch: Color(hex: "#1F2329"), detail: "Black", tilt: 8)
                .offset(x: 104, y: 150)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { scan = true } }
        .accessibilityElement(children: .contain)
    }
}

private struct TryOnStep: View {
    private let bottoms: [(name: String, hex: String)] = [
        ("Jeans", "#3D5A80"), ("Beige chinos", "#C8B08A"), ("Black pants", "#262A31"), ("Grey pants", "#8C949E"),
    ]
    @State private var picked = 0

    var body: some View {
        let b = bottoms[picked]
        VStack(spacing: 14) {
            ZStack(alignment: .bottom) {
                ArchShape().fill(Theme.archGradient)
                    .shadow(color: Theme.deep.opacity(0.25), radius: 14, y: 10)
                Ellipse().fill(.white.opacity(0.22)).frame(width: 190, height: 34).padding(.bottom, 20)
                MannequinView(
                    gender: .male,
                    top: .sample(.top, "sweater", "black", "#1F2329"),
                    bottom: .sample(.bottom, "pants", b.name, b.hex),
                    shoes: .sample(.shoes, "sneakers", "white", "#F4F4F2")
                )
                .frame(height: 320).padding(.bottom, 30)
                .animation(.spring(response: 0.35), value: picked)
            }
            .frame(width: 300, height: 360)
            .overlay(alignment: .topLeading) {
                HangTag(label: "Trying on", value: b.name, swatch: Color(hex: b.hex), tilt: -8)
                    .offset(x: -24, y: 110)
            }

            HStack(spacing: 12) {
                ForEach(bottoms.indices, id: \.self) { i in
                    let on = i == picked
                    Button { picked = i } label: {
                        Circle().fill(Color(hex: bottoms[i].hex))
                            .frame(width: 48, height: 48)
                            .overlay(Circle().stroke(.white, lineWidth: 3))
                            .overlay(Circle().stroke(on ? Theme.blue : .clear, lineWidth: 3).padding(-3))
                            .shadow(color: Theme.deep.opacity(on ? 0.25 : 0.15), radius: on ? 10 : 6, y: 6)
                            .scaleEffect(on ? 1.08 : 1).offset(y: on ? -4 : 0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(bottoms[i].name)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .animation(.spring(response: 0.3), value: picked)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct WeatherStep: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                LinearGradient(colors: [Theme.deep, Color(hex: "#2E6DB8"), Theme.sky], startPoint: .top, endPoint: .bottom)
                Precipitation(kind: .snow, count: 26)
                // Window frame
                Rectangle().fill(.white.opacity(0.5)).frame(width: 5)
                Rectangle().fill(.white.opacity(0.5)).frame(height: 5).offset(y: 5)
                VStack { Spacer(); LinearGradient(colors: [.white.opacity(0.4), .white], startPoint: .top, endPoint: .bottom).frame(height: 56) }
            }
            .frame(width: 300, height: 410)
            .clipShape(ArchShape())
            .shadow(color: Theme.deep.opacity(0.25), radius: 14, y: 10)
            .frame(maxHeight: .infinity, alignment: .top)

            MannequinView(
                gender: .female,
                top: .sample(.top, "sweater", "grey", "#8C949E"),
                bottom: .sample(.bottom, "pants", "black", "#262A31"),
                shoes: .sample(.shoes, "boots", "brown", "#6A4832")
            )
            .frame(height: 320).padding(.bottom, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            HangTag(label: "Outside", value: "−4°", detail: "light snow", valueSize: 26, tilt: -7).padding(.leading, 22).padding(.top, 110)
        }
        .overlay(alignment: .topTrailing) {
            HangTag(label: "Picked", value: "Warm knit", tilt: 7).padding(.trailing, 22).padding(.top, 240)
        }
    }
}

struct PageDots: View {
    let count: Int
    @Binding var current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i == current ? Theme.blue : Color(hex: "#C9D8E8"))
                    .frame(width: i == current ? 26 : 8, height: 8)
                    .onTapGesture { withAnimation { current = i } }
            }
        }
        .animation(.spring(response: 0.3), value: current)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(count)")
    }
}

/// Logo mark + wordmark.
struct BrandMark: View {
    var body: some View {
        HStack(spacing: 9) {
            DMark().frame(width: 22, height: 24)
            Text("DRAPE").font(.system(size: 15, weight: .bold)).kerning(3.6).foregroundStyle(Theme.ink)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Welcome: choose the mannequin

struct WelcomeView: View {
    var onPick: (Gender) -> Void
    @State private var picked: Gender = .male

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BrandMark()
            Text("Who are we dressing?")
                .font(.system(size: 32, weight: .heavy)).kerning(-0.6)
                .foregroundStyle(Theme.ink).padding(.top, 28)
            Text("Pick your mannequin. Every look you build will appear on it.")
                .foregroundStyle(Theme.soft).padding(.top, 10)

            HStack(spacing: 14) {
                ForEach(Gender.allCases) { g in card(g) }
            }
            .padding(.top, 30)

            Label("Soon: a body by your height and weight", systemImage: "sparkle")
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.soft)
                .frame(maxWidth: .infinity).padding(.top, 22)

            Spacer()
            Button("Continue") { onPick(picked) }
                .buttonStyle(GradientPillStyle())
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .background(Theme.paper.ignoresSafeArea())
    }

    private func card(_ g: Gender) -> some View {
        let on = picked == g
        let look: (String, String, String) = g == .male ? ("#1F2329", "#3D5A80", "#F4F4F2") : ("#8C949E", "#262A31", "#6A4832")
        return Button { withAnimation(.spring(response: 0.3)) { picked = g } } label: {
            VStack(spacing: 12) {
                ZStack(alignment: .bottom) {
                    ArchShape(bottomRadius: 22)
                        .fill(on ? AnyShapeStyle(Theme.archGradient) : AnyShapeStyle(Color(hex: "#E3ECF6")))
                        .shadow(color: Theme.deep.opacity(on ? 0.28 : 0), radius: 20, y: 14)
                    Ellipse().fill(on ? .white.opacity(0.25) : Theme.deep.opacity(0.1)).frame(width: 120, height: 22).padding(.bottom, 8)
                    MannequinView(
                        gender: g,
                        top: .sample(.top, "sweater", "", look.0),
                        bottom: .sample(.bottom, "pants", "", look.1),
                        shoes: .sample(.shoes, "shoes", "", look.2)
                    )
                    .frame(height: 250).padding(.bottom, 14)
                }
                .frame(height: 300)
                .overlay(alignment: .topTrailing) {
                    if on {
                        HangTag(label: "", value: "it’s me!", valueSize: 12, tilt: -6)
                            .offset(x: -6, y: -20)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                Text(g.title).font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(on ? Theme.ink : Theme.soft)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(g.title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
