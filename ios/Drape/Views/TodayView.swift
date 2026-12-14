import SwiftUI

struct TodayView: View {
    var onSnap: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var index = 0
    @State private var weather: Weather?
    @State private var fits: [Int: LookFit] = [:]
    @State private var order: [Int] = []

    private var looks: [Look] {
        let rank = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1, $0) })
        return store.visibleLooks.sorted { (rank[$0.id] ?? .max) < (rank[$1.id] ?? .max) }
    }

    private var look: Look? {
        looks.isEmpty ? nil : looks[index % looks.count]
    }

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.graphite)
                Spacer()
                if let look, let bad = misfit(look) {
                    Image(systemName: bad.hot ? "sun.max.fill" : "snowflake")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Color(hex: "#E5484D"), in: Circle())
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityLabel("This look is \(bad.label)")
                }
                if let weather { weatherChip(weather) }
            }
            .padding(.horizontal, 16)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: look.map { misfit($0) != nil })

            if let look { lookCard(look) } else { empty }
        }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.always)
        .background(Theme.appBackground.ignoresSafeArea())
        .navigationTitle("Your look today")
        .toolbarTitleDisplayMode(.inlineLarge)
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
        .task(id: "\(store.profile.rawValue)-\(store.looks.count)") { await loadWeather() }
    }

    private func loadWeather() async {
        let at = await LocationProvider.shared.coordinate()
        guard let result = try? await APIClient.shared.todayLooks(lat: at.latitude, lon: at.longitude, profile: store.profile) else { return }
        weather = result.weather
        fits = Dictionary(result.looks.map { ($0.lookId, $0) }, uniquingKeysWith: { a, _ in a })
        order = result.looks.map(\.lookId)
        index = 0
    }

    private func weatherChip(_ weather: Weather) -> some View {
        HStack(spacing: 6) {
            Image(systemName: weather.icon)
                .symbolRenderingMode(weather.icon.hasPrefix("sun") ? .multicolor : .hierarchical)
                .foregroundStyle(weather.icon.hasPrefix("sun") ? Theme.ink : Theme.graphite)
            Text("\(Int(weather.temperatureC.rounded()))°").monospacedDigit()
        }
        .font(.system(size: 17, weight: .heavy)).foregroundStyle(Theme.ink)
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Theme.card, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int(weather.temperatureC.rounded())) degrees, \(weather.description)")
    }

    private func piecesLine(_ look: Look) -> Text {
        let bad = misfit(look)
        let parts = [("top", look.top), ("bottom", look.bottom), ("shoes", look.shoes)].map { slot, item in
            let off = bad?.badSlots?.contains(slot) == true
            return Text(item.title).foregroundStyle(off ? Color(hex: "#A3A3A0") : Theme.graphite)
        }
        return parts.dropFirst().reduce(parts[0]) { $0 + Text(" · ").foregroundStyle(Theme.graphite) + $1 }
    }

    private func misfit(_ look: Look) -> LookFit? {
        guard let fit = fits[look.id], fit.issue != nil else { return nil }
        return fit
    }

    private func lookCard(_ look: Look) -> some View {
        let count = looks.count
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: look) { FlatLay(look: look, misfit: misfit(look)) }
                .buttonStyle(.plain)
                .aspectRatio(390 / 410, contentMode: .fit)
                .padding(.top, 6)
                .accessibilityLabel("\(look.name): \([look.top, look.bottom, look.shoes].map(\.title).joined(separator: ", "))\(misfit(look).map { ". Some pieces are \($0.label)" } ?? "")")
                .accessibilityHint("Opens the look")
                .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in
                    guard abs(v.translation.width) > abs(v.translation.height) else { return }
                    if v.translation.width < -50 { step(1) }
                    if v.translation.width > 50 { step(-1) }
                })

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(look.name).font(.system(size: 26, weight: .heavy)).kerning(-0.3)
                        .foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.8)
                    OccasionTag(occasion: look.occasion, size: 12)
                }
                piecesLine(look)
                    .font(.system(size: 14, weight: .medium)).lineLimit(1)
            }
            .padding(.horizontal, 26)
            .id(look.id)
            .transition(.opacity)

            if count > 1 {
                HStack(spacing: 12) {
                    pagerButton("chevron.left", "Previous look") { step(-1) }
                    Text("\(index % count + 1) of \(count)")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.graphite)
                        .monospacedDigit()
                        .frame(maxWidth: .infinity)
                    pagerButton("chevron.right", "Next look") { step(1) }
                }
                .padding(.horizontal, 26)
                .padding(.top, 20)
            }
        }
        .padding(.bottom, 14)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: index)
    }

    private func pagerButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: Circle())
                .overlay(Circle().strokeBorder(Color(hex: "#D3D3D0"), lineWidth: 1))
        }
        .accessibilityLabel(label)
    }

    private func step(_ by: Int) {
        guard looks.count > 1 else { return }
        index = (index + by + looks.count) % looks.count
    }

    private var empty: some View {
        VStack(spacing: 0) {
            ZStack {
                ghost(.wide, x: -70, y: 20, height: 180)
                ghost(.sweater, x: 70, y: -40, height: 150)
                ghost(.sneakers, x: 70, y: 100, height: 80)
                Text("No looks yet")
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.soft)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Theme.card, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 22)
            }
            .frame(maxWidth: .infinity).frame(height: 340)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 40))
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color(hex: "#C4C4C1"), style: StrokeStyle(lineWidth: 2, dash: [6, 6])))
            .padding(.horizontal, 20).padding(.top, 16)

            Text("Snap your first top").font(.system(size: 22, weight: .heavy)).foregroundStyle(Theme.ink).padding(.top, 20)
            Text("Take a photo of a sweater or tee — we’ll match the rest for you.")
                .font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.soft)
                .multilineTextAlignment(.center).padding(.horizontal, 28).padding(.top, 6)
            Button(action: onSnap) { Label("Snap a top", systemImage: "camera.fill") }
                .buttonStyle(WidePillStyle())
                .padding(.horizontal, 24).padding(.top, 18)
        }
    }

    private func ghost(_ kind: GarmentKind, x: CGFloat, y: CGFloat, height: CGFloat) -> some View {
        StickerView(kind: kind, color: Color(hex: "#DCE4EE"))
            .frame(height: height).opacity(0.35).grayscale(1)
            .offset(x: x, y: y)
            .accessibilityHidden(true)
    }
}

private struct FlatLay: View {
    let look: Look
    var misfit: LookFit?

    var body: some View {
        GeometryReader { geo in
            let k = min(geo.size.width / 390, geo.size.height / 410)
            ZStack(alignment: .topLeading) {
                piece(look.bottom, slot: "bottom", x: 224, y: 30, w: 124, h: 250, angle: 4, k: k)
                piece(look.top, slot: "top", x: 20, y: 12, w: 196, h: 220, angle: -5, k: k)
                piece(look.shoes, slot: "shoes", x: 92, y: 282, w: 196, h: 112, angle: -3, k: k)
            }
            .frame(width: 390 * k, height: 410 * k, alignment: .topLeading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .id(look.id)
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
        .contentShape(Rectangle())
    }

    private func piece(_ item: Item, slot: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, angle: Double, k: CGFloat) -> some View {
        let bad = misfit?.badSlots?.contains(slot) == true
        return ItemSticker(item: item)
            .frame(width: w * k, height: h * k)
            .shadow(color: Theme.shadowInk.opacity(0.12), radius: 6, y: 8)
            .grayscale(bad ? 1 : 0)
            .opacity(bad ? 0.45 : 1)
            .rotationEffect(.degrees(angle))
            .offset(x: x * k, y: y * k)
    }
}

