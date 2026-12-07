import SwiftUI

/// A saved look: the collage, its three items, and Edit.
struct LookDetailView: View {
    @State var look: Look
    @State private var editing = false

    var body: some View {
        VStack(spacing: 0) {
            BackHeader(title: look.name) { OccasionTag(occasion: look.occasion, size: 12) }

            CollageView(look)
                .frame(height: 290)
                .padding(.vertical, 20)
                .collageCard()
                .padding(.horizontal, 20).padding(.top, 4)

            VStack(spacing: 8) {
                row(look.top, "Top")
                row(look.bottom, "Bottom")
                row(look.shoes, "Shoes")
            }
            .padding(.horizontal, 20).padding(.top, 16)

            Spacer(minLength: 0)
            Button { editing = true } label: { Label("Edit look", systemImage: "pencil") }
                .buttonStyle(WidePillStyle())
                .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .safeAreaPadding(.bottom, PillTabBar.contentInset) // shown inside a tab, above the tab bar
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(isPresented: $editing) {
            LookEditView(look: look) { updated in
                if let updated { look = updated }
                editing = false
            }
        }
    }

    private func row(_ item: Item, _ kind: String) -> some View {
        HStack(spacing: 12) {
            ItemSticker(item: item)
                .frame(width: 46, height: 46)
                .frame(width: 52, height: 52)
                .background(Color(hex: "#F1F2F4"), in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                Text(item.isBasic ? "\(kind) · starter set" : "\(kind) · your photo")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .padding(8).padding(.trailing, 6)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: Theme.accent.opacity(0.08), radius: 9, y: 8)
        .accessibilityElement(children: .combine)
    }
}

/// Same carousel as the builder, but every row can change — top included — and so can the occasion.
struct LookEditView: View {
    let look: Look
    var onClose: (Look?) -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var t = 0
    @State private var b = 0
    @State private var s = 0
    @State private var occasion = ""
    @State private var saving = false

    private var tops: [Item] { store.items(in: .top) }
    private var bottoms: [Item] { store.items(in: .bottom) }
    private var shoes: [Item] { store.items(in: .shoes) }

    var body: some View {
        VStack(spacing: 0) {
            EditorHeader(title: "Edit look", onCancel: { onClose(nil) }, onShuffle: shuffle)
            CarouselRow(items: tops, index: $t, height: 150, label: "top").padding(.bottom, 14)
            CarouselRow(items: bottoms, index: $b, height: 210, label: "bottom").padding(.bottom, 14)
            CarouselRow(items: shoes, index: $s, height: 104, label: "shoes")
            Spacer(minLength: 0)
            OccasionChips(selection: $occasion)
                .padding(.horizontal, 20).padding(.bottom, 14)
            Button { Task { await save() } } label: { Label(saving ? "Saving…" : "Save look", systemImage: "checkmark") }
                .buttonStyle(WidePillStyle())
                .disabled(saving || tops.isEmpty || bottoms.isEmpty || shoes.isEmpty)
                .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .onAppear {
            t = tops.firstIndex { $0.id == look.top.id } ?? 0
            b = bottoms.firstIndex { $0.id == look.bottom.id } ?? 0
            s = shoes.firstIndex { $0.id == look.shoes.id } ?? 0
            occasion = look.occasion.lowercased()
        }
    }

    private func shuffle() {
        if !tops.isEmpty { t = Int.random(in: 0..<tops.count) }
        if !bottoms.isEmpty { b = Int.random(in: 0..<bottoms.count) }
        if !shoes.isEmpty { s = Int.random(in: 0..<shoes.count) }
    }

    private func save() async {
        guard let ti = tops[safe: t], let bi = bottoms[safe: b], let si = shoes[safe: s] else { return }
        saving = true
        defer { saving = false }
        let input = LookInput(name: look.name, occasion: occasion.isEmpty ? look.occasion : occasion, topId: ti.id, bottomId: bi.id, shoesId: si.id)
        if let saved = await store.save(input, editing: look) { onClose(saved) }
    }
}

/// One row of occasion chips (Study, Work, Walk, Date, Sport); the picked one takes its tag colors.
struct OccasionChips: View {
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Occasion").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.graphite)
            HStack(spacing: 6) {
                ForEach(Catalog.occasions, id: \.self) { o in
                    let on = selection == o
                    let c = Theme.occasionColors(o)
                    Button(o.capitalized) { selection = o }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(on ? c.fg : Theme.graphite)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(on ? c.bg : Theme.card, in: Capsule())
                        .overlay(Capsule().stroke(on ? c.fg : .clear, lineWidth: 1.5))
                        .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: selection)
        }
    }
}
