import SwiftUI

/// Floating glass tab bar: a rounded pill above the home indicator.
/// Home and Wardrobe are icon-only tabs (the active one sits in a light inset pill);
/// the camera is a glossy black circle in the middle.
struct PillTabBar: View {
    @Binding var tab: Tab
    var onCamera: () -> Void
    @Namespace private var pill

    static let barHeight: CGFloat = 66
    /// Bottom inset for screen content so nothing hides behind the bar.
    static let contentInset: CGFloat = barHeight + 20

    var body: some View {
        HStack(spacing: 0) {
            item("Home", icon: "house", activeIcon: "house.fill", value: .today)
            Spacer(minLength: 8)
            cameraButton
            Spacer(minLength: 8)
            item("Wardrobe", icon: "hanger", activeIcon: "hanger", value: .wardrobe)
        }
        .padding(.horizontal, 7)
        .frame(height: Self.barHeight)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(.white.opacity(0.45)))
                .overlay(Capsule().strokeBorder(.white.opacity(0.95), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 15, y: 14)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 4)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab)
        .sensoryFeedback(.selection, trigger: tab)
    }

    private var cameraButton: some View {
        Button(action: onCamera) {
            Image(systemName: "camera")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .glossy(Circle())
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel("Snap a top")
    }

    private func item(_ title: String, icon: String, activeIcon: String, value: Tab) -> some View {
        let on = tab == value
        return Button { tab = value } label: {
            Image(systemName: on ? activeIcon : icon)
                .font(.system(size: 21, weight: on ? .bold : .medium))
                .foregroundStyle(on ? Theme.ink : Theme.sky)
                .frame(width: 104, height: 52)
                .background {
                    if on {
                        // Light inset pill under the active tab; slides between tabs.
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.ink.opacity(0.05), Theme.ink.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                            .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 1))
                            .matchedGeometryEffect(id: "pill", in: pill)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct TabPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    struct Demo: View {
        @State var tab: Tab = .today
        var body: some View {
            ZStack(alignment: .bottom) {
                Theme.appBackground.ignoresSafeArea()
                PillTabBar(tab: $tab, onCamera: {})
            }
        }
    }
    return Demo()
}
