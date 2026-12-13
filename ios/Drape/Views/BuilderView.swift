import SwiftUI

/// Your photographed top stays fixed (Change retakes it). The model suggests 3–4 bottoms and shoes;
/// flip through them with ← → and keep the ones you own.
struct BuilderView: View {
    let top: Item
    var onCancel: () -> Void
    var onChangeTop: () -> Void
    var onSave: (_ bottom: Item, _ shoes: Item) -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var bottoms: [Suggestion] = []
    @State private var shoes: [Suggestion] = []
    @State private var b = 0
    @State private var s = 0
    @State private var loading = true

    var body: some View {
        VStack(spacing: 0) {
            EditorHeader(title: "Build your look", onCancel: onCancel, onShuffle: shuffle)

            ScrollView {
            VStack(spacing: 0) {
            VStack(spacing: 4) {
                ItemSticker(item: top).frame(height: 150)
                HStack(spacing: 8) {
                    (Text(top.title).foregroundStyle(Theme.ink) + Text("  ·  your top").foregroundStyle(Theme.muted))
                        .font(.system(size: 14, weight: .bold))
                    Button(action: onChangeTop) {
                        Label("Change", systemImage: "camera")
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.accent)
                            .padding(.horizontal, 12).frame(height: 28)
                            .background(Theme.tint, in: Capsule())
                    }
                    .accessibilityLabel("Change top — take a new photo")
                }
            }
            .padding(.bottom, 14)

            if loading {
                Color.clear.frame(height: 340) // the Matching screen covers everything meanwhile
            } else {
                CarouselRow(items: bottoms.map(\.item), index: $b, height: 210, label: "bottom", tag: { tag(bottoms[$0]) })
                    .padding(.bottom, 14)
                CarouselRow(items: shoes.map(\.item), index: $s, height: 104, label: "shoes", tag: { tag(shoes[$0]) })
                if let why = bottoms[safe: b]?.reason {
                    Label(why, systemImage: "sparkles")
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.soft)
                        .padding(.top, 10).padding(.horizontal, 24)
                }
            }

            }
            .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
            .statusBarFade()
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                if let bi = bottoms[safe: b]?.item, let si = shoes[safe: s]?.item { onSave(bi, si) }
            } label: { Label("Save look", systemImage: "checkmark") }
                .buttonStyle(WidePillStyle())
                .disabled(bottoms.isEmpty || shoes.isEmpty)
                .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .overlay {
            if loading { MatchingView().transition(.opacity) }
        }
        .preferredColorScheme(loading ? .dark : .light) // white status bar on the black loader, dark again after
        .task { await load() }
    }

    private func tag(_ s: Suggestion) -> String { s.score >= 0.9 ? "Best match" : "Good" }

    private func shuffle() {
        if !bottoms.isEmpty { b = Int.random(in: 0..<bottoms.count) }
        if !shoes.isEmpty { s = Int.random(in: 0..<shoes.count) }
    }

    private func load() async {
        guard loading else { return }
        let started = Date()
        do {
            let r = try await APIClient.shared.recommend(topId: top.id, profile: store.profile, lat: store.lat, lon: store.lon)
            bottoms = Array(r.bottoms.prefix(4))
            shoes = Array(r.shoes.prefix(4))
        } catch {
            store.errorMessage = error.localizedDescription
        }
        // Keep the loader up for at least one full t-shirt → jeans → sneaker round.
        let left = 2.1 - Date().timeIntervalSince(started)
        if left > 0 { try? await Task.sleep(for: .seconds(left)) }
        withAnimation(.easeOut(duration: 0.35)) { loading = false }
    }
}

/// Name the look and tag the occasion.
struct SaveLookView: View {
    let top: Item
    let bottom: Item
    let shoes: Item
    var onSaved: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var name = ""
    @State private var occasion = Catalog.occasions[0]
    @State private var saving = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BackHeader(title: "Save look")

            ScrollView {
            VStack(alignment: .leading, spacing: 0) {
            CollageView(top: top, bottom: bottom, shoes: shoes)
                .frame(height: 260)
                .padding(.vertical, 20)
                .collageCard()
                .padding(.horizontal, 20).padding(.top, 4)

            SectionLabel("Name").padding(.horizontal, 24).padding(.top, 22).padding(.bottom, 8)
            TextField("e.g. Library day", text: $name)
                .font(.system(size: 17, weight: .semibold))
                .focused($nameFocused)
                .submitLabel(.done)
                .padding(.horizontal, 16).frame(height: 54)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(nameFocused ? Theme.accent : .clear, lineWidth: 2))
                .shadow(color: Theme.accent.opacity(0.1), radius: 10, y: 8)
                .padding(.horizontal, 20)

            SectionLabel("Occasion").padding(.horizontal, 24).padding(.top, 22).padding(.bottom, 8)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Catalog.occasions, id: \.self) { o in
                    let on = occasion == o
                    let c = Theme.occasionColors(o)
                    Button(o.capitalized) { occasion = o }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(on ? c.fg : Theme.soft)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(on ? c.bg : Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(on ? c.fg : .clear, lineWidth: 2))
                        .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 20)
            }
            .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
            .statusBarFade()
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) {
            Button(saving ? "Saving…" : "Save to Wardrobe") { Task { await save() } }
                .buttonStyle(WidePillStyle())
                .disabled(saving)
                .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func save() async {
        saving = true
        defer { saving = false }
        let title = name.trimmingCharacters(in: .whitespaces)
        let input = LookInput(name: title.isEmpty ? "\(top.title) look" : title, occasion: occasion,
                              topId: top.id, bottomId: bottom.id, shoesId: shoes.id)
        if await store.save(input) != nil { onSaved() }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
