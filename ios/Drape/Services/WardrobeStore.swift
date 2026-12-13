import SwiftUI

/// App state shared by all screens.
@MainActor
final class WardrobeStore: ObservableObject {
    @Published var items: [Item] = []
    @Published var looks: [Look] = []
    @Published var errorMessage: String?
    /// Men's or women's wardrobe; remembered between launches.
    @Published var profile: Profile = Profile(rawValue: UserDefaults.standard.string(forKey: "profile") ?? "") ?? .men {
        didSet { UserDefaults.standard.set(profile.rawValue, forKey: "profile") }
    }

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

    func items(in slot: Slot) -> [Item] { items.filter { $0.slot == slot && $0.fits(profile) } }

    /// Saved looks for the current profile: every piece is the profile's own or unisex.
    var visibleLooks: [Look] {
        looks.filter { [$0.top, $0.bottom, $0.shoes].allSatisfy { $0.fits(profile) } }
    }

    /// What the wardrobe shows as "your" items: photos you took plus anything used in a saved look.
    /// Drawn basics are not shown on their own; basics with a real photo (the ready set) are.
    /// An occasion folder holds the items that suit it (Catalog.occasionFit) plus anything worn in a look for it.
    func wardrobeItems(occasion: String? = nil) -> [Item] {
        let own = items.filter { $0.fits(profile) && (!$0.isBasic || StickerStore.shared.image(for: $0) != nil) }
        var seen = Set<Int>(), all: [Item] = []
        for item in own + visibleLooks.flatMap({ [$0.top, $0.bottom, $0.shoes] }) where seen.insert(item.id).inserted {
            all.append(item)
        }
        guard let occasion else { return all }
        let fit = Catalog.occasionFit[occasion] ?? []
        let worn = Set(visibleLooks.filter { $0.occasion.lowercased() == occasion }.flatMap { [$0.top.id, $0.bottom.id, $0.shoes.id] })
        return all.filter { fit.contains($0.category.lowercased()) || worn.contains($0.id) }
    }

    /// Looks that would go away with this item (the backend deletes them with it).
    func looks(using item: Item) -> [Look] {
        looks.filter { $0.top.id == item.id || $0.bottom.id == item.id || $0.shoes.id == item.id }
    }

    /// Delete an item and the looks built on it.
    func delete(_ item: Item) async {
        do {
            try await APIClient.shared.deleteItem(id: item.id)
            StickerStore.shared.remove(for: item.id)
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
