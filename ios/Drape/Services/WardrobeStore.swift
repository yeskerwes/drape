import SwiftUI

/// App state shared by all screens.
@MainActor
final class WardrobeStore: ObservableObject {
    @Published var items: [Item] = []
    @Published var looks: [Look] = []
    @Published var errorMessage: String?

    private let api = APIClient.shared

    // MVP: fixed city coordinates until CoreLocation is wired in.
    let lat = 43.24
    let lon = 76.89

    func refresh() async {
        do {
            async let items = api.items()
            async let looks = api.looks()
            self.items = try await items
            self.looks = try await looks
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        // Server photos (the basic set) become stickers in the background; the wardrobe
        // lists basics only once they have one, so it is redrawn as they arrive.
        let all = self.items
        Task {
            await StickerStore.shared.fetchMissing(all)
            objectWillChange.send()
        }
    }

    func items(in slot: Slot) -> [Item] { items.filter { $0.slot == slot } }

    /// What the wardrobe shows as "your" items: photos you took plus anything used in a saved look.
    /// Drawn basics are not shown on their own; basics with a real photo (the ready set) are.
    func wardrobeItems(occasion: String? = nil) -> [Item] {
        let picked = looks.filter { occasion == nil || $0.occasion.lowercased() == occasion }
        var seen = Set<Int>(), out: [Item] = []
        let own = occasion == nil ? items.filter { !$0.isBasic || StickerStore.shared.image(for: $0) != nil } : []
        for item in own + picked.flatMap({ [$0.top, $0.bottom, $0.shoes] }) where seen.insert(item.id).inserted {
            out.append(item)
        }
        return out
    }

    /// Looks that would go away with this item (the backend deletes them with it).
    func looks(using item: Item) -> [Look] {
        looks.filter { $0.top.id == item.id || $0.bottom.id == item.id || $0.shoes.id == item.id }
    }

    /// Delete an item and the looks built on it.
    func delete(_ item: Item) async {
        do {
            try await APIClient.shared.deleteItem(id: item.id)
            items.removeAll { $0.id == item.id }
            looks.removeAll { $0.top.id == item.id || $0.bottom.id == item.id || $0.shoes.id == item.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save(_ input: LookInput, editing look: Look? = nil) async -> Look? {
        do {
            let saved: Look
            if let look {
                saved = try await api.updateLook(id: look.id, input)
            } else {
                saved = try await api.saveLook(input)
            }
            if let i = looks.firstIndex(where: { $0.id == saved.id }) {
                looks[i] = saved
            } else {
                looks.insert(saved, at: 0)
            }
            return saved
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
