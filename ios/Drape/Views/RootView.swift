import SwiftUI

enum Tab { case today, wardrobe }

/// Lets a pushed screen (the look screen) hide the floating tab bar while it is on top.
final class TabBarState: ObservableObject {
    @Published var hidden = false
}

struct RootView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var tab: Tab = .today
    @AppStorage("introSeen") private var introSeen = false
    @State private var showCapture = false
    @State private var wardrobeReset = 0 // bumped after a save so Wardrobe opens at its root
    @StateObject private var tabBar = TabBarState()

    var body: some View {
        if !introSeen {
            IntroView { withAnimation { introSeen = true } }
        } else {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    // Room for the tab bar. Pushed screens (LookDetailView) hide the bar instead.
                    case .today: NavigationStack { TodayView { showCapture = true }.safeAreaPadding(.bottom, PillTabBar.contentInset) }
                    case .wardrobe: NavigationStack { WardrobeView().safeAreaPadding(.bottom, PillTabBar.contentInset) }.id(wardrobeReset)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .environmentObject(tabBar)

                // Always in the tree and slid away when hidden: an if/transition here got stuck half-faded.
                PillTabBar(tab: $tab, onCamera: { showCapture = true })
                    .offset(y: tabBar.hidden ? 180 : 0)
                    .opacity(tabBar.hidden ? 0 : 1)
                    .allowsHitTesting(!tabBar.hidden)
                    .accessibilityHidden(tabBar.hidden)
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.9), value: tabBar.hidden)
            .ignoresSafeArea(.keyboard)
            .fullScreenCover(isPresented: $showCapture) {
                CaptureFlow { saved in
                    showCapture = false
                    if saved { wardrobeReset += 1; tab = .wardrobe }
                }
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
