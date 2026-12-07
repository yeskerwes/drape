import SwiftUI

/// Wardrobe: occasion folders on top, then your items as a sticker grid or your looks as collage cards.
struct WardrobeView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var section: Section = .items
    @State private var occasion: String? = nil // nil = All
    @State private var slot: Slot? = nil       // nil = all slots
    @State private var searching = false
    @State private var query = ""
    @State private var deleting: Item?

    enum Section { case items, looks }

    private var items: [Item] {
        store.wardrobeItems(occasion: occasion)
            .filter { slot == nil || $0.slot == slot }
            .filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) }
    }

    private var looks: [Look] {
        store.looks
            .filter { occasion == nil || $0.occasion.lowercased() == occasion }
            .filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var deleteTitle: String { "Delete \(deleting?.title ?? "item")?" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                tabs
                folders
                if section == .items { slotChips }
                content
            }
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.always)
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: Look.self) { LookDetailView(look: $0) }
        .sensoryFeedback(.impact(weight: .medium), trigger: deleting) { _, new in new != nil }
        .confirmationDialog(deleteTitle, isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { item in
            Button("Delete", role: .destructive) {
                Task { await store.delete(item) }
            }
        } message: { item in
            let n = store.looks(using: item).count
            Text(n == 0 ? "This can't be undone." : "\(n) look\(n == 1 ? "" : "s") with it will be deleted too. This can't be undone.")
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: occasion)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: slot)
        .animation(.easeOut(duration: 0.2), value: section)
    }

    // MARK: Header and tabs

    private var header: some View {
        HStack {
            if searching {
                TextField("Search", text: $query)
                    .font(.system(size: 17, weight: .semibold))
                    .padding(.horizontal, 16).frame(height: 44)
                    .background(Theme.card, in: Capsule())
                    .submitLabel(.search)
            } else {
                Text("Wardrobe").font(.system(size: 30, weight: .heavy)).foregroundStyle(Theme.ink)
            }
            Spacer()
            Button {
                withAnimation { searching.toggle(); if !searching { query = "" } }
            } label: {
                Image(systemName: searching ? "xmark" : "magnifyingglass")
                    .font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: Circle())
                    .shadow(color: Theme.accent.opacity(0.12), radius: 8, y: 6)
            }
            .accessibilityLabel(searching ? "Close search" : "Search")
        }
        .padding(.leading, 24).padding(.trailing, 20).padding(.top, 6)
    }

    private var tabs: some View {
        HStack(spacing: 22) {
            tab("Items", .items)
            tab("Looks", .looks)
        }
        .padding(.horizontal, 24).padding(.top, 10)
    }

    private func tab(_ title: String, _ value: Section) -> some View {
        let on = section == value
        return Button { section = value } label: {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(on ? Theme.ink : Theme.muted)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) { Rectangle().fill(on ? Theme.ink : .clear).frame(height: 2) }
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Occasion folders

    private var folders: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                folder(nil)
                ForEach(Catalog.occasions, id: \.self) { folder($0) }
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 10)
        }
        .scrollClipDisabled()
    }

    private func folder(_ value: String?) -> some View {
        let folderItems = store.wardrobeItems(occasion: value)
        let count = section == .items ? folderItems.count
            : store.looks.filter { value == nil || $0.occasion.lowercased() == value }.count
        let unit = section == .items ? (count == 1 ? "item" : "items") : (count == 1 ? "look" : "looks")
        return Button { occasion = value } label: {
            FolderCard(title: value?.capitalized ?? (section == .items ? "All items" : "All looks"), subtitle: "\(count) \(unit)",
                       stickers: Self.peek(folderItems), selected: occasion == value)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(value?.capitalized ?? "All"), \(count) \(unit)")
        .accessibilityAddTraits(occasion == value ? .isSelected : [])
    }

    /// Up to three items to stick out of a folder: a top, a bottom and another top if there is one.
    static func peek(_ items: [Item]) -> [Item] {
        let tops = items.filter { $0.slot == .top }, bottoms = items.filter { $0.slot == .bottom }
        return Array(([tops.first, bottoms.first, tops.dropFirst().first ?? items.last].compactMap { $0 }).prefix(3))
    }

    // MARK: Items / looks

    private var slotChips: some View {
        HStack(spacing: 8) {
            chip("All", nil)
            chip("Tops", .top)
            chip("Bottoms", .bottom)
            chip("Shoes", .shoes)
        }
        .padding(.horizontal, 20).padding(.top, 6)
    }

    private func chip(_ title: String, _ value: Slot?) -> some View {
        let on = slot == value
        return Button { slot = value } label: {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(on ? .white : Theme.soft)
                .padding(.horizontal, 14).frame(height: 34)
                .background(on ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(.white), in: Capsule())
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private var content: some View {
        if section == .items {
            if items.isEmpty {
                emptyText(store.looks.isEmpty ? "Snap a top with the camera —\nyour items will show up here." : "Nothing here yet.")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 6) {
                    ForEach(items) { item in
                        ItemSticker(item: item).frame(height: 116)
                            .contentShape(Rectangle())
                            // Hold an item to delete it (starter items can't be deleted).
                            .onLongPressGesture(minimumDuration: 0.4) {
                                if !item.isBasic { deleting = item }
                            }
                            .accessibilityAction(named: "Delete") { if !item.isBasic { deleting = item } }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 14)
            }
        } else {
            if looks.isEmpty {
                emptyText(store.looks.isEmpty ? "No looks yet.\nSnap a top to build your first one." : "No \(occasion?.capitalized ?? "") looks yet.")
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(looks) { look in
                        NavigationLink(value: look) {
                            CollageView(look)
                                .padding(12)
                                .aspectRatio(1, contentMode: .fit)
                                .frame(maxWidth: .infinity)
                                .background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 28))
                                .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.9)))
                                .shadow(color: Theme.accent.opacity(0.10), radius: 12, y: 10)
                        }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityLabel(look.name)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 14)
            }
        }
    }

    private func emptyText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.soft)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity).padding(.top, 50)
    }
}

/// A folder: back wall, a few stickers tucked in, and a glass front pocket that is low on the left
/// and rises on the right. Selected = brand blue, otherwise white.
struct FolderCard: View {
    let title: String
    let subtitle: String
    let stickers: [Item]
    let selected: Bool

    private let poses: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: Double)] = [(2, 10, 68, -10), (40, 0, 74, 2), (70, 6, 66, 10)]

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(selected ? Color(hex: "#16171A") : Color(hex: "#D5D7DB"))
                .padding(.top, 26)

            ForEach(Array(stickers.enumerated()), id: \.offset) { i, item in
                let p = poses[i]
                ItemSticker(item: item)
                    .frame(width: p.size, height: p.size)
                    .rotationEffect(.degrees(p.angle))
                    .offset(x: p.x, y: p.y)
            }

            FolderFront()
                .fill(.ultraThinMaterial.opacity(0.7))
                .overlay(FolderFront().fill(LinearGradient(
                    stops: selected
                        ? [.init(color: Color(hex: "#3A3D44").opacity(0.2), location: 0), .init(color: Color(hex: "#1E2025").opacity(0.62), location: 0.5), .init(color: Color(hex: "#050608").opacity(0.9), location: 1)]
                        : [.init(color: .white.opacity(0.12), location: 0), .init(color: .white.opacity(0.45), location: 0.5), .init(color: .white.opacity(0.7), location: 1)],
                    startPoint: .top, endPoint: .bottom)))
                .overlay(FolderFront().stroke(.white.opacity(0.8), lineWidth: 1.2))

            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 15, weight: .heavy)).foregroundStyle(selected ? .white : Theme.ink)
                Text(subtitle).font(.system(size: 12, weight: .semibold)).foregroundStyle(selected ? .white.opacity(0.8) : Theme.muted)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(width: 132, height: 150)
        .shadow(color: Theme.accent.opacity(0.14), radius: 8, y: 10)
    }
}

/// Front pocket outline from the design (132 × 150 box): soft, large corners and a smooth
/// rise from the low left part to the high right part.
struct FolderFront: Shape {
    func path(in r: CGRect) -> Path {
        let sx = r.width / 132, sy = r.height / 150
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var path = Path()
        path.move(to: p(0, 100))
        path.addCurve(to: p(30, 70), control1: p(0, 80), control2: p(9, 70))
        path.addLine(to: p(48, 70))
        path.addCurve(to: p(70, 55), control1: p(61, 70), control2: p(66, 64))
        path.addCurve(to: p(97, 38), control1: p(75, 44), control2: p(83, 38))
        path.addLine(to: p(102, 38))
        path.addCurve(to: p(132, 69), control1: p(123, 38), control2: p(132, 48))
        path.addLine(to: p(132, 118))
        path.addCurve(to: p(100, 150), control1: p(132, 140), control2: p(122, 150))
        path.addLine(to: p(32, 150))
        path.addCurve(to: p(0, 118), control1: p(10, 150), control2: p(0, 140))
        path.closeSubpath()
        return path
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

