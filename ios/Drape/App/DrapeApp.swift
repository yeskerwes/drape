import SwiftUI

@main
struct DrapeApp: App {
    @StateObject private var store = WardrobeStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
