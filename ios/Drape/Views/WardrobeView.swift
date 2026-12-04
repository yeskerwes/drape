import SwiftUI

struct WardrobeView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var showItems = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("View", selection: $showItems) {
                    Text("Looks").tag(false)
                    Text("Items").tag(true)
                }
                .pickerStyle(.segmented)

                if showItems {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(store.items) { item in
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 12).fill(Color(hex: item.colorHex)).frame(width: 40, height: 40)
                                Text(item.category.capitalized).font(.caption.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 100)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                } else if store.looks.isEmpty {
                    ContentUnavailableView("No looks yet", systemImage: "hanger",
                                           description: Text("Tap the camera to build your first look."))
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        ForEach(store.looks) { look in
                            NavigationLink(value: look) { LookCard(look: look, gender: store.gender) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Wardrobe")
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
    }
}

private struct LookCard: View {
    let look: Look
    let gender: Gender

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MannequinView(gender: gender, top: look.top, bottom: look.bottom, shoes: look.shoes)
                .frame(maxWidth: .infinity).frame(height: 190)
                .padding(.vertical, 4)
                .background(Theme.stageGradient, in: RoundedRectangle(cornerRadius: 16))
            Text(look.name).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text(look.occasion.capitalized).font(.caption).foregroundStyle(Theme.soft)
        }
        .padding(10)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
    }
}
