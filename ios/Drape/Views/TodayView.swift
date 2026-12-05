import SwiftUI

/// Home: one of your saved looks as a big collage, with "Another" to flip through them.
struct TodayView: View {
    var onSnap: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var index = 0

    private var look: Look? {
        store.looks.isEmpty ? nil : store.looks[index % store.looks.count]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.soft)
                Text("Your look today")
                    .font(.system(size: 30, weight: .heavy)).kerning(-0.3).foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)

            if let look { lookCard(look) } else { empty }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
        .onAppear { if store.looks.count > 1 { index = Int.random(in: 0..<store.looks.count) } }
    }

    private func lookCard(_ look: Look) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink(value: look) {
                CollageView(look)
                    .padding(.horizontal, 30)
                    .frame(maxHeight: .infinity)
                    .collageCard()
                    .overlay(alignment: .topLeading) { OccasionTag(occasion: look.occasion, size: 12).padding(18) }
                    .id(look.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.top, 16)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(look.name).font(.system(size: 22, weight: .heavy)).foregroundStyle(Theme.ink).lineLimit(1)
                    Text([look.top, look.bottom, look.shoes].map(\.title).joined(separator: " · "))
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.soft).lineLimit(1)
                }
                Spacer(minLength: 0)
                Button {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { index += 1 }
                } label: {
                    Label("Another", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(SoftPillStyle())
                .disabled(store.looks.count < 2)
                .accessibilityLabel("Show another look")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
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
                    .background(.white, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 22)
            }
            .frame(maxWidth: .infinity).frame(height: 340)
            .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 40))
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color(hex: "#C9D8EA"), style: StrokeStyle(lineWidth: 2, dash: [6, 6])))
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
