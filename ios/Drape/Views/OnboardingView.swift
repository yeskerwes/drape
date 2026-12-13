import SwiftUI

// MARK: - Intro: two still screens on first launch (Onboarding v9, versions B and D)
// 1. "One photo. A whole outfit." — your photo next to the outfit DRAPE builds from it.
// 2. "Who are we dressing?" — pick men or women; sets the wardrobe profile.
// No animation: the screens just switch.

struct IntroView: View {
    var onDone: () -> Void
    @State private var step = 0

    var body: some View {
        Group {
            if step == 0 {
                IntroOutfitPage { step = 1 }
            } else {
                IntroProfilePage(onDone: onDone)
            }
        }
        .background(Theme.appBackground.ignoresSafeArea())
    }
}

/// Version B: one photo on the left, the whole outfit on the right.
private struct IntroOutfitPage: View {
    var onNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                card("Your photo") {
                    Spacer(minLength: 0)
                    sticker("tee-navy", height: 120)
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                card("Full outfit") {
                    sticker("tee-navy", height: 80).padding(.top, 6)
                    sticker("chinos", height: 132)
                    sticker("sneakers", height: 50)
                }
            }
            .frame(height: 340)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("A photo of a navy T-shirt becomes an outfit: the T-shirt, khaki chinos and beige sneakers")

            Text("One photo.\nA whole outfit.")
                .font(.system(size: 32, weight: .heavy)).kerning(-0.3)
                .foregroundStyle(Theme.ink)
                .padding(.top, 32)
            Text("Snap any top you own. DRAPE finds bottoms and shoes that match it and today's weather.")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.graphite)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)

            Spacer(minLength: 16)

            Button("Get started", action: onNext)
                .buttonStyle(WidePillStyle())
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    private func card<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 12, weight: .bold)).kerning(0.7)
                .foregroundStyle(Theme.graphite)
            content()
        }
        .padding(.vertical, 16).padding(.horizontal, 12)
        .frame(width: 145, height: 340, alignment: .top)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
    }
}

/// Version D: choose whose clothes the wardrobe shows. Unisex pieces show in both.
private struct IntroProfilePage: View {
    var onDone: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var choice: Profile = .men

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Who are we\ndressing?")
                .font(.system(size: 32, weight: .heavy)).kerning(-0.3)
                .foregroundStyle(Theme.ink)
            Text("We'll show clothes and looks for you. You can switch anytime in your Wardrobe.")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.graphite)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)

            HStack(spacing: 14) {
                tile(.men, ["shirt-white", "chinos", "loafers"])
                tile(.women, ["shirt-blue", "skirt-brown", "heels-beige"])
            }
            .padding(.top, 28)

            Text("Sweaters, hoodies, T-shirts and sneakers show in both.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.graphite)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 16)

            Spacer(minLength: 16)

            Button("Continue") {
                store.profile = choice
                onDone()
            }
            .buttonStyle(WidePillStyle())
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .onAppear { choice = store.profile }
    }

    private func tile(_ profile: Profile, _ pieces: [String]) -> some View {
        let selected = choice == profile
        return Button { choice = profile } label: {
            VStack(spacing: 4) {
                sticker(pieces[0], height: 96).padding(.top, 8)
                sticker(pieces[1], height: 120)
                sticker(pieces[2], height: 40)
                Spacer(minLength: 0)
                Text(profile.title)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.vertical, 18).padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: 340)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28)
                .stroke(selected ? Theme.ink : Color(hex: "#E1E2E6"), lineWidth: 2))
            .overlay(alignment: .topTrailing) {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Theme.ink, in: Circle())
                        .padding(12)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(profile.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A cut-out garment from the asset catalog ("ob-…"), fitted into a fixed-height box.
private func sticker(_ name: String, height: CGFloat) -> some View {
    Image("ob-\(name)").resizable().scaledToFit()
        .frame(maxWidth: 110, maxHeight: height)
        .frame(height: height)
        .accessibilityHidden(true)
}

// MARK: - Shared pieces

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

#Preview("Intro") { IntroView {}.environmentObject(WardrobeStore()) }
