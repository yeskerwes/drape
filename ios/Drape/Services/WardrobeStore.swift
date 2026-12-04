import SwiftUI

/// App state shared by all screens.
@MainActor
final class WardrobeStore: ObservableObject {
    @Published var items: [Item] = []
    @Published var looks: [Look] = []
    @Published var today: Today?
    @Published var errorMessage: String?

    private let api = APIClient.shared

    var gender: Gender { Gender(rawValue: UserDefaults.standard.string(forKey: "gender") ?? "") ?? .male }

    // MVP: fixed city coordinates until CoreLocation is wired in.
    let lat = 43.24
    let lon = 76.89

    func refresh() async {
        do {
            async let items = api.items()
            async let looks = api.looks()
            async let today = api.today(lat: lat, lon: lon)
            self.items = try await items
            self.looks = try await looks
            self.today = try await today
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func items(in slot: Slot) -> [Item] { items.filter { $0.slot == slot } }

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
