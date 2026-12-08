import SwiftUI

@main
struct DrapeApp: App {
    @StateObject private var store = WardrobeStore()
    @State private var showSplash = true

    init() {
        // Large titles in the app's own type: heavy and near-black.
        let ink = UIColor(red: 0x11 / 255, green: 0x12 / 255, blue: 0x14 / 255, alpha: 1)
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: UIFont.systemFont(ofSize: 34, weight: .heavy), .foregroundColor: ink]
        bar.titleTextAttributes = [.font: UIFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: ink]
    }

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
