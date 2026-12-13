import PhotosUI
import SwiftUI

/// Camera / gallery → your item (background removed) → pick bottoms & shoes → save look.
struct CaptureFlow: View {
    /// Called when the flow closes; `true` if a look was saved.
    var onDone: (Bool) -> Void
    @EnvironmentObject private var store: WardrobeStore
    @State private var path: [Route] = []
    @State private var showCamera = false
    @State private var galleryPick: PhotosPickerItem?
    @State private var working = false
    @State private var lastPhoto: UIImage?
    /// The item uploaded for this snap; deleted again unless a look is saved with it.
    @State private var pending: Item?
    @StateObject private var liveCamera = LiveCamera()
    /// "Before you shoot" tip over the camera; shown every time the camera opens.
    @State private var showTip = true
    /// Set when the model could not recognize the photo; shows "Couldn't recognize this".
    @State private var notRecognized: String?

    enum Route: Hashable {
        case item(Item, confidence: Double)
        case build(Item)
        case save(top: Item, bottom: Item, shoes: Item)
    }

    var body: some View {
        NavigationStack(path: $path) {
            camera
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case let .item(item, confidence):
                        RecognizedView(item: item, confidence: confidence, photo: lastPhoto,
                                       onRetake: { path.removeAll() },
                                       onNext: { path.append(.build($0)) })
                    case let .build(top):
                        BuilderView(top: top,
                                    onCancel: { close(saved: false) },
                                    onChangeTop: { path.removeAll() },
                                    onSave: { b, s in path.append(.save(top: top, bottom: b, shoes: s)) })
                    case let .save(top, bottom, shoes):
                        SaveLookView(top: top, bottom: bottom, shoes: shoes) { close(saved: true) }
                    }
                }
        }
        .sheet(isPresented: $showTip) {
            PhotoTipSheet { showTip = false }
                .presentationDetents([.height(530)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(34)
                .presentationBackground(Color(hex: "#E6E6E4"))
        }
        .alert("Couldn't recognize this", isPresented: .constant(notRecognized != nil)) {
            Button("Try again") { notRecognized = nil }
        } message: {
            Text(notRecognized ?? "")
        }
        // Back to the camera (Retake, Change top, swipe back): the snapped item was not used.
        .onChange(of: path) { _, new in if new.isEmpty { discardPending() } }
    }

    private func close(saved: Bool) {
        if saved { pending = nil } else { discardPending() }
        onDone(saved)
    }

    private func discardPending() {
        guard let item = pending else { return }
        pending = nil
        Task { await store.delete(item) }
    }

    // MARK: Camera screen

    private var camera: some View {
        GeometryReader { geo in
        ScrollView {
        VStack(spacing: 0) {
            HStack {
                circleButton("xmark", "Close") { close(saved: false) }
                Spacer()
                Text("Snap a top").font(.system(size: 18, weight: .heavy)).foregroundStyle(Theme.ink)
                Spacer()
                circleButton("bolt", "Flash") {}.hidden()
            }
            .padding(.horizontal, 20).frame(height: 56)

            ZStack {
                viewfinderBackground
                FrameCorners().padding(.horizontal, 36).padding(.vertical, 74)
                VStack {
                    Text("Place the top inside the frame")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(Theme.ink.opacity(0.55), in: Capsule())
                        .padding(.top, 20)
                    Spacer()
                    Text("One item · plain background · good light")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(liveCamera.state == .running ? .white : Theme.ink.opacity(0.6))
                        .shadow(color: .black.opacity(liveCamera.state == .running ? 0.4 : 0), radius: 4)
                        .padding(.bottom, 22)
                }
                if working {
                    VStack(spacing: 12) {
                        ProgressView().controlSize(.large).tint(Theme.accent)
                        Text("Cutting it out…").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                    }
                    .padding(28)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
                }
            }
            .padding(.horizontal, 20)

            HStack {
                PhotosPicker(selection: $galleryPick, matching: .images) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.accent)
                        .frame(width: 56, height: 56)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        .shadow(color: Theme.accent.opacity(0.12), radius: 10, y: 8)
                }
                .accessibilityLabel("Choose from gallery")
                Spacer()
                // Live camera: take the photo right here. No camera (simulator, no access): the system picker.
                Button { liveCamera.state == .running ? liveCamera.capture { process($0) } : (showCamera = true) } label: {
                    Color.clear.frame(width: 70, height: 70).glossy(Circle())
                        .padding(6)
                        .overlay(Circle().stroke(.white, lineWidth: 5))
                        .shadow(color: .black.opacity(0.18), radius: 12, y: 10)
                }
                .accessibilityLabel("Take photo")
                Spacer()
                Color.clear.frame(width: 56, height: 56)
            }
            .padding(.horizontal, 32).padding(.vertical, 22)
            .disabled(working)
        }
        .frame(height: geo.size.height)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.always)
        .statusBarFade()
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showCamera) { CameraPicker { process($0) }.ignoresSafeArea() }
        .onAppear { liveCamera.start() }
        .onDisappear { liveCamera.stop() }
        .onChange(of: galleryPick) { _, pick in
            guard let pick else { return }
            galleryPick = nil
            Task {
                if let data = try? await pick.loadTransferable(type: Data.self), let img = UIImage(data: data) { process(img) }
            }
        }
    }

    /// The live camera when there is one; otherwise the warm placeholder, plus a note if access was denied.
    @ViewBuilder private var viewfinderBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 36)
        switch liveCamera.state {
        case .running:
            CameraPreview(session: liveCamera.session).clipShape(shape)
        case .denied:
            shape.fill(Color(hex: "#D7C6AE"))
                .overlay {
                    VStack(spacing: 10) {
                        Text("Camera access is off").font(.system(size: 16, weight: .heavy)).foregroundStyle(Theme.ink)
                        Text("Turn it on in Settings, or pick a photo from the gallery.")
                            .font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.soft)
                            .multilineTextAlignment(.center)
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        }
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).frame(height: 38)
                        .background(Theme.ink, in: Capsule())
                    }
                    .padding(40)
                }
        default:
            shape.fill(RadialGradient(colors: [Color(hex: "#EFE4D4"), Color(hex: "#D7C6AE")],
                                      center: UnitPoint(x: 0.3, y: 0.2), startRadius: 10, endRadius: 420))
        }
    }

    private func circleButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: Circle())
                .shadow(color: Theme.accent.opacity(0.12), radius: 8, y: 6)
        }
        .accessibilityLabel(label)
    }

    /// Cut the background out on the phone, send the photo to the API, keep the sticker for this item.
    private func process(_ image: UIImage) {
        working = true
        Task {
            defer { working = false }
            async let cutout = StickerStore.cutOut(image)
            do {
                let result = try await APIClient.shared.uploadPhoto(image, hint: "sweater")
                if let sticker = await cutout { StickerStore.shared.save(sticker, for: result.item.id) }
                discardPending()
                store.items.insert(result.item, at: 0)
                pending = result.item
                lastPhoto = image
                path.append(.item(result.item, confidence: result.confidence))
            } catch APIError.notRecognized(let message) {
                notRecognized = message
            } catch {
                store.errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Your item

/// The cut-out sticker of the photo, with its type and color. Both can be fixed in one tap.
struct RecognizedView: View {
    @State var item: Item
    let confidence: Double
    let photo: UIImage?
    var onRetake: () -> Void
    var onNext: (Item) -> Void
    @EnvironmentObject private var store: WardrobeStore

    private let types: [(label: String, category: String)] = [("Sweater", "sweater"), ("Hoodie", "hoodie"), ("Shirt", "shirt"), ("T-shirt", "t-shirt")]
    private var hasCutout: Bool { StickerStore.shared.image(for: item.id) != nil }
    private var badgeText: String {
        let sure = confidence > 0 ? "\(Int(confidence * 100))% sure" : nil
        return [hasCutout ? "Background removed" : nil, sure].compactMap { $0 }.joined(separator: " · ").nonEmpty ?? "Check the type and color"
    }

    var body: some View {
        VStack(spacing: 0) {
            BackHeader(title: "Your item")

            ScrollView {
            VStack(spacing: 0) {
            ZStack {
                ItemSticker(item: item).frame(height: 200)
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                        .frame(width: 64, height: 76).clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white, lineWidth: 4))
                        .rotationEffect(.degrees(-5))
                        .shadow(color: Color(hex: "#3C2814").opacity(0.18), radius: 9, y: 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(16)
                        .accessibilityLabel("Your photo")
                }
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolRenderingMode(.palette).foregroundStyle(.white, Color(hex: "#2F7D4B"))
                    Text(badgeText)
                }
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.card, in: Capsule())
                    .shadow(color: .black.opacity(0.1), radius: 9, y: 8)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 14)
            }
            .frame(height: 300)
            .collageCard()
            .padding(.horizontal, 20).padding(.top, 6)

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("Type")
                FlowLayout(spacing: 8) {
                    ForEach(types, id: \.category) { t in
                        let on = item.category.lowercased() == t.category
                        Button(t.label) { fix(category: t.category) }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(on ? .white : Theme.soft)
                            .padding(.horizontal, 15).frame(height: 38)
                            .background(on ? Theme.accent : Color(hex: "#EDEEF0"), in: Capsule())
                            .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                HStack(spacing: 0) {
                    SectionLabel("Color · ")
                    Text(item.colorName.capitalized).font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                }
                .padding(.top, 6)
                HStack(spacing: 10) {
                    ForEach(Catalog.colors, id: \.name) { c in
                        let on = item.colorName.lowercased() == c.name
                        Button { fix(color: c.name) } label: {
                            Circle().fill(Color(hex: c.hex)).frame(width: 34, height: 34)
                                .overlay(Circle().stroke(.black.opacity(0.12)))
                                .padding(3)
                                .overlay(Circle().stroke(on ? Theme.accent : .clear, lineWidth: 3))
                        }
                        .accessibilityLabel(c.name)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                Text("Wrong? Tap the right type or color.")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.soft)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
            .shadow(color: Theme.accent.opacity(0.1), radius: 14, y: 10)
            .padding(.horizontal, 20).padding(.top, 16)
            }
            .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
            .statusBarFade()
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button("Retake", action: onRetake).buttonStyle(SoftPillStyle())
                Button("Find matches") { onNext(item) }.buttonStyle(WidePillStyle())
            }
            .padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Theme.appBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func fix(category: String? = nil, color: String? = nil) {
        Task {
            do {
                item = try await APIClient.shared.fixItem(id: item.id, category: category, colorName: color)
                if let i = store.items.firstIndex(where: { $0.id == item.id }) { store.items[i] = item }
            } catch {
                store.errorMessage = error.localizedDescription
            }
        }
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .bold)).kerning(1.4)
            .foregroundStyle(Theme.muted)
    }
}

/// Wraps chips onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        rows(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, p) in rows(bounds.width, subviews).points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func rows(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        var pts: [CGPoint] = []
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            pts.append(CGPoint(x: x, y: y))
            x += s.width + spacing; rowH = max(rowH, s.height); maxX = max(maxX, x - spacing)
        }
        return (pts, CGSize(width: maxX, height: y + rowH))
    }
}

/// Four white camera-frame corners.
struct FrameCorners: View {
    var body: some View {
        ZStack {
            ForEach(0..<4) { i in
                CornerShape()
                    .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 34, height: 34)
                    .rotationEffect(.degrees(Double(i) * 90))
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: [Alignment.topLeading, .topTrailing, .bottomTrailing, .bottomLeading][i])
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CornerShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + 14))
        p.addQuadCurve(to: CGPoint(x: r.minX + 14, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        return p
    }
}
