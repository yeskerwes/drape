import SwiftUI

@main
struct DrapeApp: App {
    @StateObject private var store = WardrobeStore()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environmentObject(store)
                if showSplash {
                    SplashView { withAnimation(.easeOut(duration: 0.4)) { showSplash = false } }
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
        }
    }
}
