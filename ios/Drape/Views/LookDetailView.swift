import SwiftUI

/// A saved look: the collage, its three items, and Edit.
struct LookDetailView: View {
    @State var look: Look
    @State private var editing = false
    @EnvironmentObject private var tabBar: TabBarState

    var body: some View {
        VStack(spacing: 0) {
            BackHeader(title: look.name) { OccasionTag(occasion: look.occasion, size: 12) }

            ScrollView {
                VStack(spacing: 0) {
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

                    if let why = look.why, !why.isEmpty {
                        WhyItWorks(points: why)
                            .padding(.horizontal, 20).padding(.top, 16)
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
        }
        .safeAreaInset(edge: .bottom) {
            Button { editing = true } label: { Label("Edit look", systemImage: "pencil") }
                .buttonStyle(WidePillStyle())
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        // No tab bar on a look: the screen gets the whole height.
        .onAppear { tabBar.hidden = true }
        .onDisappear { tabBar.hidden = false }
        // A sheet, so pulling it down closes it (same as Cancel).
        .sheet(isPresented: $editing) {
            LookEditView(look: look) { updated in
                if let updated { look = updated }
                editing = false
            }
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(32)
            .presentationBackground(Theme.appBackground)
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

/// "Why it works": the color, style and occasion points behind the look, each with a plain icon.
/// Weak spots are shown too, marked in orange, so the note stays honest.
struct WhyItWorks: View {
    let points: [LookPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Why it works").font(.system(size: 17, weight: .heavy)).foregroundStyle(Theme.ink)
            ForEach(points, id: \.self) { p in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: icon(p.kind))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(p.good ? Color(hex: "#2F7D4B") : Color(hex: "#B86A1E"))
                        .frame(width: 30, height: 30)
                        .background((p.good ? Color(hex: "#E3F6E8") : Color(hex: "#FCEBD9")), in: Circle())
                    Text(p.text)
                        .font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 5)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(p.good ? "" : "Weak spot: ")\(p.text)")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: Theme.accent.opacity(0.08), radius: 9, y: 8)
    }

    private func icon(_ kind: String) -> String {
        switch kind {
        case "color": "paintpalette"
        case "style": "tshirt"
        default: "calendar"
        }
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
                .padding(.top, 8)
            // Scrolls (and bounces) like any other screen; pulled down from the top it closes the sheet.
            ScrollView {
                VStack(spacing: 0) {
                    CarouselRow(items: tops, index: $t, height: 150, label: "top").padding(.bottom, 14)
                    CarouselRow(items: bottoms, index: $b, height: 210, label: "bottom").padding(.bottom, 14)
                    CarouselRow(items: shoes, index: $s, height: 104, label: "shoes").padding(.bottom, 20)
                    OccasionChips(selection: $occasion)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 6).padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
        }
        .safeAreaInset(edge: .bottom) {
            Button { Task { await save() } } label: { Label(saving ? "Saving…" : "Save look", systemImage: "checkmark") }
                .buttonStyle(WidePillStyle())
                .disabled(saving || tops.isEmpty || bottoms.isEmpty || shoes.isEmpty)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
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
