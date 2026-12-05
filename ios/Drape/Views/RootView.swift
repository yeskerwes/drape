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
                    // Room for the tab bar, applied inside each stack so every screen respects it.
                    case .today: NavigationStack { TodayView().safeAreaPadding(.bottom, CradleTabBar.contentInset) }
                    case .wardrobe: NavigationStack { WardrobeView().safeAreaPadding(.bottom, CradleTabBar.contentInset) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                CradleTabBar(tab: $tab, onCamera: { showCapture = true })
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
