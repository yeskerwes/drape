import SwiftUI

/// A saved look on the mannequin, with Edit.
struct LookDetailView: View {
    @State var look: Look
    @EnvironmentObject private var store: WardrobeStore
    @State private var editing = false

    var body: some View {
        VStack(spacing: 14) {
            MannequinView(gender: store.gender, top: look.top, bottom: look.bottom, shoes: look.shoes)
                .frame(maxWidth: .infinity).frame(height: 440)
                .padding(.vertical, 12)
                .background(Theme.stageGradient, in: RoundedRectangle(cornerRadius: 28))
            HStack { ForEach([look.top, look.bottom, look.shoes]) { ItemRow(item: $0) } }
            Spacer()
            Button { editing = true } label: { Label("Edit", systemImage: "pencil") }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(20)
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle(look.name)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $editing) {
            LookEditView(look: look) { updated in
                if let updated { look = updated }
                editing = false
            }
        }
    }
}

/// Clothes without the mannequin: swipe each row with ← →, then Save dresses the mannequin.
struct LookEditView: View {
    let look: Look
    var onClose: (Look?) -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var index: [Slot: Int] = [:]

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button("Cancel") { onClose(nil) }
                Spacer()
                Text("Edit look").font(.headline)
                Spacer()
                Button { shuffle() } label: { Image(systemName: "shuffle") }
                    .accessibilityLabel("Shuffle")
            }
            .padding(.horizontal, 20)

            row(.top, height: 190)
            row(.bottom, height: 240)
            row(.shoes, height: 80)

            Spacer()
            Button { Task { await save() } } label: { Label("Save and dress mannequin", systemImage: "checkmark") }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20)
        }
        .padding(.vertical, 16)
        .background(LinearGradient(colors: [.white, Color(hex: "#E3EEF8")], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .onAppear {
            index[.top] = store.items(in: .top).firstIndex(of: look.top) ?? 0
            index[.bottom] = store.items(in: .bottom).firstIndex(of: look.bottom) ?? 0
            index[.shoes] = store.items(in: .shoes).firstIndex(of: look.shoes) ?? 0
        }
    }

    private func current(_ slot: Slot) -> Item? {
        let list = store.items(in: slot)
        guard !list.isEmpty else { return nil }
        return list[(index[slot] ?? 0) % list.count]
    }

    private func step(_ slot: Slot, _ by: Int) {
        let n = store.items(in: slot).count
        guard n > 0 else { return }
        index[slot] = ((index[slot] ?? 0) + by + n) % n
    }

    private func row(_ slot: Slot, height: CGFloat) -> some View {
        HStack {
            arrow("chevron.left") { step(slot, -1) }
            Spacer()
            VStack(spacing: 6) {
                // TODO: show the item's cut-out photo (imagePath) instead of a color block.
                RoundedRectangle(cornerRadius: 20).fill(Color(hex: current(slot)?.colorHex ?? "#CCCCCC"))
                    .frame(width: height * 0.8, height: height - 24)
                    .shadow(color: Theme.deep.opacity(0.18), radius: 10, y: 8)
                Text(current(slot)?.title ?? "—").font(.footnote.weight(.semibold))
            }
            Spacer()
            arrow("chevron.right") { step(slot, 1) }
        }
        .padding(.horizontal, 24)
        .frame(height: height)
    }

    private func arrow(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.headline).foregroundStyle(Theme.deep)
                .frame(width: 44, height: 44)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(Theme.line))
        }
    }

    private func shuffle() {
        for slot in Slot.allCases { index[slot] = Int.random(in: 0..<max(store.items(in: slot).count, 1)) }
    }

    private func save() async {
        guard let t = current(.top), let b = current(.bottom), let s = current(.shoes) else { return }
        let input = LookInput(name: look.name, occasion: look.occasion, topId: t.id, bottomId: b.id, shoesId: s.id)
        onClose(await store.save(input, editing: look))
    }
}
