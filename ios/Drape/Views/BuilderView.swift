import SwiftUI

/// Mannequin wears the new top; user taps bottoms and shoes to try them on.
struct BuilderView: View {
    let top: Item
    var onDone: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var rec: Recommendation?
    @State private var slot: Slot = .bottom
    @State private var bottom: Suggestion?
    @State private var shoes: Suggestion?
    @State private var name = ""
    @State private var occasion = "everyday"

    var body: some View {
        VStack(spacing: 12) {
            MannequinView(gender: store.gender, top: top, bottom: bottom?.item, shoes: shoes?.item)
                .frame(maxWidth: .infinity).frame(height: 340)
                .padding(.vertical, 8)
                .background(Theme.stageGradient, in: RoundedRectangle(cornerRadius: 28))

            if let reason = [bottom?.reason, shoes?.reason].compactMap({ $0 }).first {
                Label(reason, systemImage: "lightbulb")
                    .font(.footnote).foregroundStyle(Theme.deep)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10).background(.white, in: RoundedRectangle(cornerRadius: 14))
            }

            Picker("Garment", selection: $slot) {
                Text("Bottoms").tag(Slot.bottom)
                Text("Shoes").tag(Slot.shoes)
            }
            .pickerStyle(.segmented)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(slot == .bottom ? rec?.bottoms ?? [] : rec?.shoes ?? [], id: \.item.id) { s in
                        let on = (slot == .bottom ? bottom : shoes)?.item.id == s.item.id
                        Button {
                            if slot == .bottom { bottom = s } else { shoes = s }
                        } label: {
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 10).fill(Color(hex: s.item.colorHex)).frame(width: 44, height: 44)
                                Text(s.item.title).font(.caption.weight(.semibold)).lineLimit(1)
                                Text(s.item.isBasic ? "Basic" : "Yours").font(.caption2).foregroundStyle(Theme.soft)
                            }
                            .frame(width: 96).padding(.vertical, 8)
                            .background(.white, in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(on ? Theme.blue : Theme.line, lineWidth: 2))
                        }
                        .foregroundStyle(Theme.ink)
                    }
                }
            }

            Spacer(minLength: 0)
            Button("Save look") { Task { await save() } }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(bottom == nil || shoes == nil)
        }
        .padding(20)
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Build your look")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        do {
            let r = try await APIClient.shared.recommend(topId: top.id, lat: store.lat, lon: store.lon)
            rec = r
            bottom = r.bottoms.first
            shoes = r.shoes.first
        } catch {
            store.errorMessage = error.localizedDescription
        }
    }

    private func save() async {
        guard let bottom, let shoes else { return }
        let input = LookInput(name: name.isEmpty ? "\(top.title) look" : name, occasion: occasion,
                              topId: top.id, bottomId: bottom.item.id, shoesId: shoes.item.id)
        if await store.save(input) != nil { onDone() }
    }
}
