import SwiftUI

enum Tab { case today, wardrobe }

struct RootView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var tab: Tab = .today
    @AppStorage("introSeen") private var introSeen = false
    @State private var showCapture = false
    @State private var wardrobeReset = 0 // bumped after a save so Wardrobe opens at its root

    var body: some View {
        if !introSeen {
            IntroView { withAnimation { introSeen = true } }
        } else {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    // Room for the tab bar. Pushed screens (LookDetailView) add it themselves:
                    // the stack does not pass this padding on to them.
                    case .today: NavigationStack { TodayView { showCapture = true }.safeAreaPadding(.bottom, CradleTabBar.contentInset) }
                    case .wardrobe: NavigationStack { WardrobeView().safeAreaPadding(.bottom, CradleTabBar.contentInset) }.id(wardrobeReset)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                CradleTabBar(tab: $tab, onCamera: { showCapture = true })
            }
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
