import SwiftUI

/// Home: one of your saved looks laid flat right on the page (flat lay), with ‹ 2 of 5 › to flip through them.
struct TodayView: View {
    var onSnap: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var index = 0
    @State private var picked = false // random look once, not again on coming back from a look

    private var look: Look? {
        store.visibleLooks.isEmpty ? nil : store.visibleLooks[index % store.visibleLooks.count]
    }

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 0) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.graphite)
                .padding(.horizontal, 16)

            if let look { lookCard(look) } else { empty }
        }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.always)
        .background(Theme.appBackground.ignoresSafeArea())
        // Native large title: big at the top, shrinks into the bar as you scroll.
        .navigationTitle("Your look today")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { ProfileToggle() } }
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
        .onChange(of: store.profile) { index = 0 }
        .onAppear {
            guard !picked, store.visibleLooks.count > 1 else { return }
            picked = true
            index = Int.random(in: 0..<store.visibleLooks.count)
        }
    }

    private func lookCard(_ look: Look) -> some View {
        let count = store.visibleLooks.count
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: look) { FlatLay(look: look) }
                .buttonStyle(.plain)
                .aspectRatio(390 / 410, contentMode: .fit)
                .padding(.top, 6)
                .accessibilityLabel("\(look.name): \([look.top, look.bottom, look.shoes].map(\.title).joined(separator: ", "))")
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
                Text([look.top, look.bottom, look.shoes].map(\.title).joined(separator: " · "))
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.graphite).lineLimit(1)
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
        guard store.visibleLooks.count > 1 else { return }
        index = (index + by + store.visibleLooks.count) % store.visibleLooks.count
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

/// The look laid flat: top upper left, bottom upper right, shoes below; each piece slightly turned.
/// Positions come from the 390 pt wide design and scale with the screen.
private struct FlatLay: View {
    let look: Look

    var body: some View {
        GeometryReader { geo in
            let k = min(geo.size.width / 390, geo.size.height / 410)
            ZStack(alignment: .topLeading) {
                piece(look.bottom, x: 224, y: 30, w: 124, h: 250, angle: 4, k: k)
                piece(look.top, x: 20, y: 12, w: 196, h: 220, angle: -5, k: k)
                piece(look.shoes, x: 92, y: 282, w: 196, h: 112, angle: -3, k: k)
            }
            .frame(width: 390 * k, height: 410 * k, alignment: .topLeading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .id(look.id)
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
        .contentShape(Rectangle())
    }

    /// Fits the piece inside a w × h box (design points) placed at x, y.
    private func piece(_ item: Item, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, angle: Double, k: CGFloat) -> some View {
        ItemSticker(item: item)
            .frame(width: w * k, height: h * k)
            .shadow(color: Theme.shadowInk.opacity(0.12), radius: 6, y: 8)
            .rotationEffect(.degrees(angle))
            .offset(x: x * k, y: y * k)
    }
}
