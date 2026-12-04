import SwiftUI

enum Tab { case today, wardrobe }

struct RootView: View {
    @EnvironmentObject private var store: WardrobeStore
    @AppStorage("gender") private var gender: String = ""
    @State private var tab: Tab = .today
    @State private var showCapture = false

    var body: some View {
        if Gender(rawValue: gender) == nil {
            OnboardingView { gender = $0.rawValue }
        } else {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    case .today: NavigationStack { TodayView() }
                    case .wardrobe: NavigationStack { WardrobeView() }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 64) }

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

/// Three tabs: Today · Camera · Wardrobe.
private struct TabBar: View {
    @Binding var tab: Tab
    var onCamera: () -> Void

    var body: some View {
        HStack {
            item("Today", "sun.max", .today)
            Spacer()
            Button(action: onCamera) {
                Image(systemName: "camera")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Theme.brandGradient, in: Circle())
                    .shadow(color: Theme.blue.opacity(0.4), radius: 10, y: 8)
            }
            .accessibilityLabel("Add item with camera")
            .offset(y: -22)
            Spacer()
            item("Wardrobe", "hanger", .wardrobe)
        }
        .padding(.horizontal, 44)
        .padding(.top, 8)
        .background(.white)
        .overlay(alignment: .top) { Divider() }
    }

    private func item(_ title: String, _ icon: String, _ value: Tab) -> some View {
        Button { tab = value } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.caption.weight(.semibold))
            }
            .foregroundStyle(tab == value ? Theme.blue : Theme.soft)
            .frame(width: 80)
        }
    }
}
