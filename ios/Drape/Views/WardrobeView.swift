import SwiftUI

/// Wardrobe: saved looks in a 2-column grid, filtered by occasion.
struct WardrobeView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var filter: String? = nil // nil = All

    private var looks: [Look] {
        guard let filter else { return store.looks }
        return store.looks.filter { $0.occasion.lowercased() == filter }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                filters
                if store.looks.isEmpty {
                    emptyState
                } else if looks.isEmpty {
                    Text("No \(filter?.capitalized ?? "") looks yet.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.soft)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                        ForEach(looks) { look in
                            NavigationLink(value: look) { LookCard(look: look, gender: store.gender) }
                                .buttonStyle(CardPressStyle())
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: filter)
    }

    private var header: some View {
        HStack(alignment: .lastTextBaseline) {
            Text("Wardrobe")
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(looks.count == 1 ? "1 look" : "\(looks.count) looks")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.soft)
        }
        .padding(.horizontal, 24)
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", value: nil)
                ForEach(Catalog.occasions, id: \.self) { chip($0.capitalized, value: $0) }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
        }
        .scrollClipDisabled() // let chip shadows spill out instead of being cut into a hard line
    }

    private func chip(_ title: String, value: String?) -> some View {
        let on = filter == value
        return Button { filter = value } label: {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(on ? .white : Theme.soft)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(on ? Theme.blue : .white, in: Capsule())
                .shadow(color: Theme.blue.opacity(on ? 0.3 : 0.08), radius: on ? 9 : 7, y: on ? 8 : 6)
        }
        .buttonStyle(CardPressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "hanger")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(Theme.blue)
                .frame(width: 88, height: 88)
                .background(.white, in: Circle())
                .shadow(color: Theme.blue.opacity(0.12), radius: 14, y: 8)
            Text("No looks yet")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.top, 6)
            Text("Snap a top with the camera —\nwe’ll build your first look.")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.soft)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }
}

/// White card: mannequin on a soft panel, then the look's name and occasion tag.
private struct LookCard: View {
    let look: Look
    let gender: Gender

    var body: some View {
        VStack(spacing: 8) {
            MannequinView(gender: gender, top: look.top, bottom: look.bottom, shoes: look.shoes)
                .frame(height: 168)
                .padding(.top, 10)
                .padding(.bottom, 4)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(colors: [Color(hex: "#F2F7FD"), .white], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 20)
                )
            HStack(spacing: 6) {
                Text(look.name)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
                OccasionTag(occasion: look.occasion)
            }
            .padding(.horizontal, 2)
        }
        .padding(10)
        .padding(.bottom, 2)
        .background(.white, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: Theme.blue.opacity(0.12), radius: 14, y: 12)
    }
}

/// Small colored pill with the occasion name (Study, Walk, Date, Sport).
struct OccasionTag: View {
    let occasion: String

    var body: some View {
        let c = Theme.occasionColors(occasion)
        Text(occasion.capitalized)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(c.fg)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(c.bg, in: Capsule())
            .fixedSize()
    }
}

private struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
