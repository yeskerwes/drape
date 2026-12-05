import SwiftUI

enum Tab { case today, wardrobe }

struct RootView: View {
    @EnvironmentObject private var store: WardrobeStore
    @AppStorage("gender") private var gender: String = ""
    @State private var tab: Tab = .today
    @AppStorage("introSeen") private var introSeen = false
    @State private var showCapture = false

    var body: some View {
        if !introSeen {
            IntroView { withAnimation { introSeen = true } }
        } else if Gender(rawValue: gender) == nil {
            WelcomeView { g in withAnimation { gender = g.rawValue } }
        } else {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    // Room for the floating tab bar, applied inside each stack so every screen respects it.
                    case .today: NavigationStack { TodayView().safeAreaPadding(.bottom, 84) }
                    case .wardrobe: NavigationStack { WardrobeView().safeAreaPadding(.bottom, 84) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                TabBar(tab: $tab, onCamera: { showCapture = true })
            }
            .ignoresSafeArea(.keyboard)
            .fullScreenCover(isPresented: $showCapture) {
                CaptureFlow { showCapture = false; tab = .wardrobe }
            }
            .task { await store.refresh() }
            .alert("Something went wrong", isPresented: .constant(store.errorMessage != nil)) {
                Button("OK") { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
        }
    }
}

/// Floating tab bar: Today · Camera · Wardrobe.
private struct TabBar: View {
    @Binding var tab: Tab
    var onCamera: () -> Void
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            item("Today", "sun.max.fill", .today)
            cameraButton
            item("Wardrobe", "hanger", .wardrobe)
        }
        .padding(6)
        .frame(height: 72)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(.white.opacity(0.7)))
                .overlay(Capsule().stroke(.white, lineWidth: 1))
                .shadow(color: Theme.deep.opacity(0.18), radius: 24, y: 10)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 4)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab)
    }

    private var cameraButton: some View {
        Button(action: onCamera) {
            Image(systemName: "camera.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(Theme.brandGradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 4))
                .shadow(color: Theme.blue.opacity(0.45), radius: 12, y: 8)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Add item with camera")
        .offset(y: -18)
        .padding(.horizontal, 10)
    }

    private func item(_ title: String, _ icon: String, _ value: Tab) -> some View {
        let on = tab == value
        return Button { tab = value } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                if on { Text(title).font(.subheadline.weight(.semibold)).transition(.opacity.combined(with: .scale(scale: 0.8))) }
            }
            .foregroundStyle(on ? Theme.deep : Theme.soft)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if on {
                    Capsule().fill(Color(hex: "#E3EEF8")).matchedGeometryEffect(id: "pill", in: pill)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
