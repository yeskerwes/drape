import PhotosUI
import SwiftUI

/// Camera / gallery -> recognized item -> dress the mannequin -> save look.
struct CaptureFlow: View {
    var onDone: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var showCamera = false
    @State private var galleryPick: PhotosPickerItem?
    @State private var uploading = false
    @State private var recognized: Item?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "tshirt").font(.system(size: 80)).foregroundStyle(.white.opacity(0.9))
                Text("Snap a top").font(.title2.weight(.bold)).foregroundStyle(.white)
                Text("One item · plain background · good light").foregroundStyle(.white.opacity(0.75))
                Spacer()
                if uploading { ProgressView().tint(.white) }
                HStack {
                    PhotosPicker(selection: $galleryPick, matching: .images) {
                        controlLabel("Gallery", "photo.on.rectangle")
                    }
                    Spacer()
                    Button { showCamera = true } label: {
                        Circle().fill(Theme.brandGradient).frame(width: 64, height: 64)
                            .padding(6).overlay(Circle().stroke(.white, lineWidth: 4))
                    }
                    .accessibilityLabel("Take photo")
                    Spacer()
                    controlLabel("", "").hidden()
                }
                .padding(.horizontal, 28)
            }
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(hex: "#0B1626").ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close", action: onDone).foregroundStyle(.white)
                }
            }
            .sheet(isPresented: $showCamera) { CameraPicker { upload($0) }.ignoresSafeArea() }
            .onChange(of: galleryPick) { _, pick in
                guard let pick else { return }
                Task {
                    if let data = try? await pick.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                        upload(img)
                    }
                }
            }
            .navigationDestination(item: $recognized) { item in
                RecognizedView(item: item, onDone: onDone)
            }
        }
    }

    private func controlLabel(_ title: String, _ icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title2).frame(width: 52, height: 52)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
            Text(title).font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
    }

    private func upload(_ image: UIImage) {
        uploading = true
        Task {
            defer { uploading = false }
            do {
                let result = try await APIClient.shared.uploadPhoto(image, hint: "sweater")
                store.items.insert(result.item, at: 0)
                recognized = result.item
            } catch {
                store.errorMessage = error.localizedDescription
            }
        }
    }
}

/// "We see: Sweater · Black". Fix category or color in one tap.
struct RecognizedView: View {
    @State var item: Item
    var onDone: () -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var goBuild = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("We see").foregroundStyle(Theme.soft)
            Text("\(item.category.capitalized) · \(item.colorName.capitalized)").font(.largeTitle.weight(.bold))

            Text("Not right? Fix it in one tap").font(.footnote.weight(.semibold)).foregroundStyle(Theme.soft)
            FlowChips(options: Catalog.categories, selected: item.category) { fix(category: $0) }

            Text("Color").font(.footnote.weight(.semibold)).foregroundStyle(Theme.soft)
            HStack(spacing: 12) {
                ForEach(Catalog.colors, id: \.name) { c in
                    Button { fix(color: c.name) } label: {
                        Circle().fill(Color(hex: c.hex)).frame(width: 36, height: 36)
                            .overlay(Circle().stroke(.black.opacity(0.1)))
                            .padding(3)
                            .overlay(Circle().stroke(item.colorName == c.name ? Theme.blue : .clear, lineWidth: 3))
                    }
                    .accessibilityLabel(c.name)
                }
            }
            Spacer()
            Button("Dress the mannequin") { goBuild = true }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .background(Theme.paper.ignoresSafeArea())
        .navigationDestination(isPresented: $goBuild) { BuilderView(top: item, onDone: onDone) }
    }

    private func fix(category: String? = nil, color: String? = nil) {
        Task {
            do { item = try await APIClient.shared.fixItem(id: item.id, category: category, colorName: color) }
            catch { store.errorMessage = error.localizedDescription }
        }
    }
}

struct FlowChips: View {
    let options: [String]
    let selected: String
    var onPick: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { o in
                    Button(o.capitalized) { onPick(o) }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).frame(height: 38)
                        .foregroundStyle(o == selected ? .white : Theme.ink)
                        .background(o == selected ? Theme.blue : .white, in: Capsule())
                        .overlay(Capsule().stroke(o == selected ? Theme.blue : Theme.line))
                }
            }
        }
    }
}
