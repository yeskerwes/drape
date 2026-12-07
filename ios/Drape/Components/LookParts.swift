import SwiftUI

// Pieces shared by the builder, the look screen and edit: carousel rows, headers, tags, buttons.

/// One row of the builder / edit screen: the current item big in the middle,
/// its neighbours peeking in faded at the edges, ← → buttons, and "Name · 2/4" under it.
struct CarouselRow: View {
    let items: [Item]
    @Binding var index: Int
    var height: CGFloat
    var label: String
    var tag: ((Int) -> String?)? = nil

    var body: some View {
        let n = items.count
        VStack(spacing: 6) {
            ZStack {
                if n > 1 {
                    side(items[(index + n - 1) % n], alignment: .leading)
                    side(items[(index + 1) % n], alignment: .trailing)
                }
                if n > 0 {
                    ItemSticker(item: items[index % n])
                        .frame(height: height)
                        .id(items[index % n].id)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
                HStack {
                    arrow("chevron.left", "Previous \(label)") { step(-1) }
                    Spacer()
                    arrow("chevron.right", "Next \(label)") { step(1) }
                }
                .padding(.horizontal, 24)
                .opacity(n > 1 ? 1 : 0)
            }
            .frame(height: height)
            // Simultaneous, so a vertical drag still scrolls the screen; only a mostly sideways drag flips.
            .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { v in
                guard abs(v.translation.width) > abs(v.translation.height) else { return }
                if v.translation.width < -40 { step(1) } else if v.translation.width > 40 { step(-1) }
            })

            if n > 0 {
                HStack(spacing: 8) {
                    (Text(items[index % n].title).foregroundStyle(Theme.ink)
                     + Text("  ·  \(index % n + 1)/\(n)").foregroundStyle(Theme.muted))
                        .font(.system(size: 14, weight: .bold))
                    if let t = tag?(index % n) { MatchTag(text: t) }
                }
            } else {
                Text("No \(label) yet").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: index)
        .sensoryFeedback(.selection, trigger: index)
    }

    private func side(_ item: Item, alignment: Alignment) -> some View {
        ItemSticker(item: item)
            .frame(height: height)
            .saturation(0.6).opacity(0.4)
            .offset(x: alignment == .leading ? -172 : 172)
            .frame(maxWidth: .infinity)
            .clipped()
            .accessibilityHidden(true)
    }

    private func step(_ by: Int) {
        guard items.count > 1 else { return }
        index = (index + by + items.count) % items.count
    }

    private func arrow(_ icon: String, _ a11y: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.deep)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: Circle())
                .shadow(color: Theme.accent.opacity(0.16), radius: 9, y: 8)
        }
        .accessibilityLabel(a11y)
    }
}

/// "Best match" / "Good" pill next to a suggested item.
struct MatchTag: View {
    let text: String
    var body: some View {
        let best = text == "Best match"
        Text(text)
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(best ? Theme.accent : Theme.soft)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(best ? Color(hex: "#E8E9EC") : Color(hex: "#F1F2F4"), in: Capsule())
    }
}

/// Small colored pill with the occasion name (Study, Work, Walk, Date, Sport).
struct OccasionTag: View {
    let occasion: String
    var size: CGFloat = 11

    var body: some View {
        let c = Theme.occasionColors(occasion)
        Text(occasion.capitalized)
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(c.fg)
            .padding(.horizontal, size * 0.82)
            .padding(.vertical, size * 0.36)
            .background(c.bg, in: Capsule())
            .fixedSize()
    }
}

/// "Cancel   Title   ⤨" header of the builder and edit screens.
struct EditorHeader: View {
    let title: String
    var onCancel: () -> Void
    var onShuffle: (() -> Void)?

    var body: some View {
        HStack {
            Button("Cancel", action: onCancel)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.accent)
            Spacer()
            Button(action: { onShuffle?() }) {
                Image(systemName: "shuffle")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(Theme.tint, in: Circle())
            }
            .accessibilityLabel("Shuffle")
            .opacity(onShuffle == nil ? 0 : 1)
        }
        .overlay(Text(title).font(.system(size: 18, weight: .heavy)).foregroundStyle(Theme.ink))
        .padding(.horizontal, 20)
        .frame(height: 56)
    }
}

/// "‹   Title   [trailing]" header for pushed screens.
struct BackHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: Circle())
                    .shadow(color: Theme.accent.opacity(0.12), radius: 8, y: 6)
            }
            .accessibilityLabel("Back")
            Spacer()
            trailing
        }
        .overlay(Text(title).font(.system(size: 18, weight: .heavy)).foregroundStyle(Theme.ink).lineLimit(1).padding(.horizontal, 60))
        .padding(.horizontal, 20)
        .frame(height: 56)
    }
}

extension BackHeader where Trailing == EmptyView {
    init(title: String) { self.init(title: title) { EmptyView() } }
}

/// White rounded card the collages sit on.
struct CollageCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 40))
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color(hex: "#EDEEF0"), lineWidth: 1))
            .shadow(color: Theme.accent.opacity(0.14), radius: 25, y: 20)
    }
}

extension View {
    func collageCard() -> some View { modifier(CollageCard()) }
}

/// White pill for secondary actions ("Retake", "Another").
struct SoftPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 22)
            .frame(minHeight: 54)
            .background(Theme.card, in: Capsule())
            .shadow(color: Theme.accent.opacity(0.12), radius: 10, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
