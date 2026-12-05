import SwiftUI

// Paper-doll stickers: every item is shown as a cut-out with a white outline and little paper "tabs".
// An item with a real cut-out photo shows the photo; any other item shows a drawn garment in its color.

enum GarmentKind: String, CaseIterable {
    case sweater, hoodie, tee, shirt
    case jeans, wide, barrel, joggers, skirt
    case sneakers, boots, loafers

    /// Picks the drawing for an item category from the API.
    init(slot: Slot, category: String) {
        let c = category.lowercased()
        switch slot {
        case .top:
            self = c.contains("hood") ? .hoodie : c.contains("shirt") && !c.contains("t-") ? .shirt
                : c.contains("t-shirt") || c.contains("tee") ? .tee : .sweater
        case .bottom:
            self = c.contains("skirt") ? .skirt : c.contains("jogger") ? .joggers : c.contains("barrel") ? .barrel
                : c.contains("chino") || c.contains("trouser") || c.contains("wide") || c.contains("pant") ? .wide : .jeans
        case .shoes:
            self = c.contains("boot") ? .boots : c.contains("loafer") ? .loafers : .sneakers
        }
    }
}

struct GarmentShape {
    struct Tab { let x: CGFloat; let y: CGFloat; let angle: Double }

    let width: CGFloat
    let height: CGFloat
    let pair: Bool
    let stitch: Bool
    let outline: String
    let details: String
    let sole: String?
    let dots: [CGPoint]
    let tabs: [Tab]

    /// White border around the garment, in garment units.
    static let pad: CGFloat = 14
    /// Shoes are drawn as a pair: the second shoe sits behind, up and to the left.
    var pairOffset: CGSize { pair ? CGSize(width: 18, height: 9) : .zero }
    var boxWidth: CGFloat { width + Self.pad * 2 + pairOffset.width }
    var boxHeight: CGFloat { height + Self.pad * 2 + pairOffset.height }
}

extension Item {
    var garment: GarmentKind { GarmentKind(slot: slot, category: category) }
    var color: Color { Color(hex: colorHex) }
}

// MARK: - Views

/// One item as a sticker: the cut-out photo if we have it, otherwise the drawn garment.
struct ItemSticker: View {
    let item: Item

    var body: some View {
        StickerView(kind: item.garment, color: item.color, photo: StickerStore.shared.image(for: item.id))
            .accessibilityLabel(item.title)
    }
}

struct StickerView: View {
    let kind: GarmentKind
    let color: Color
    var photo: UIImage? = nil

    var body: some View {
        let g = kind.shape
        Group {
            if let photo {
                PhotoSticker(image: photo).padding(8)
            } else {
                DrawnSticker(kind: kind, color: color)
            }
        }
        .aspectRatio(g.boxWidth / g.boxHeight, contentMode: .fit)
        .shadow(color: Color(hex: "#1B2B45").opacity(0.18), radius: 3, y: 3)
    }
}

/// Cut-out photo with a thick white outline (the photo's silhouette, grown) and two paper tabs.
struct PhotoSticker: View {
    let image: UIImage

    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, geo.size.height) * 0.035
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    let a = Double(i) / 12 * 2 * .pi
                    Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(.white)
                        .offset(x: cos(a) * w, y: sin(a) * w)
                }
                Image(uiImage: image).resizable().scaledToFit()
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .top) {
                HStack {
                    tab.rotationEffect(.degrees(-16))
                    Spacer()
                    tab.rotationEffect(.degrees(16))
                }
                .padding(.horizontal, geo.size.width * 0.04)
                .offset(y: geo.size.height * 0.08)
            }
        }
    }

    private var tab: some View {
        RoundedRectangle(cornerRadius: 1.5).fill(.white)
            .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(Color(hex: "#CBD3DD"), lineWidth: 0.8))
            .frame(width: 16, height: 9)
    }
}

/// Drawn garment, same look as the stickers on the design canvas.
struct DrawnSticker: View {
    let kind: GarmentKind
    let color: Color

    var body: some View {
        let g = kind.shape
        Canvas { ctx, size in
            let s = size.width / g.boxWidth
            ctx.scaleBy(x: s, y: s)
            ctx.translateBy(x: GarmentShape.pad + g.pairOffset.width, y: GarmentShape.pad + g.pairOffset.height)
            if g.pair {
                var back = ctx
                back.translateBy(x: -g.pairOffset.width, y: -g.pairOffset.height)
                draw(&back, g)
            }
            draw(&ctx, g)
        }
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: inout GraphicsContext, _ g: GarmentShape) {
        let body = SVGPath.parse(g.outline)
        let sole = g.sole.map(SVGPath.parse)
        var full = body
        if let sole { full.addPath(sole) }

        for t in g.tabs {
            var c = ctx
            c.translateBy(x: t.x + 7, y: t.y + 4)
            c.rotate(by: .degrees(t.angle))
            let r = Path(roundedRect: CGRect(x: -7, y: -4, width: 14, height: 8), cornerRadius: 1)
            c.fill(r, with: .color(.white))
            c.stroke(r, with: .color(Color(hex: "#CBD3DD")), lineWidth: 0.8)
        }
        ctx.stroke(full, with: .color(Color(hex: "#D3DAE3")), style: StrokeStyle(lineWidth: 13, lineJoin: .round))
        ctx.stroke(full, with: .color(.white), style: StrokeStyle(lineWidth: 11, lineJoin: .round))
        ctx.fill(full, with: .color(.white))

        ctx.fill(body, with: .color(color))
        ctx.fill(body, with: .linearGradient(
            Gradient(stops: [.init(color: .white.opacity(0.16), location: 0), .init(color: .clear, location: 0.5),
                             .init(color: Color(hex: "#0E1B2D").opacity(0.2), location: 1)]),
            startPoint: .zero, endPoint: CGPoint(x: g.width * 0.7, y: g.height)))
        ctx.stroke(body, with: .color(Color(hex: "#0E1B2D").opacity(0.25)), style: StrokeStyle(lineWidth: 0.8, lineJoin: .round))
        if let sole {
            ctx.fill(sole, with: .color(Color(hex: "#F7F8FA")))
            ctx.stroke(sole, with: .color(Color(hex: "#0E1B2D").opacity(0.22)), lineWidth: 0.8)
        }
        let det = SVGPath.parse(g.details)
        ctx.stroke(det, with: .color(Color(hex: "#0E1B2D").opacity(0.2)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
        if g.stitch {
            ctx.stroke(det.offsetBy(dx: 0.9, dy: 0.9), with: .color(Color(hex: "#E2B36A").opacity(0.75)),
                       style: StrokeStyle(lineWidth: 0.7, dash: [1.6, 1.6]))
        }
        for d in g.dots {
            let c = Path(ellipseIn: CGRect(x: d.x - 1.4, y: d.y - 1.4, width: 2.8, height: 2.8))
            ctx.fill(c, with: .color(.white))
            ctx.stroke(c, with: .color(Color(hex: "#0E1B2D").opacity(0.3)), lineWidth: 0.5)
        }
    }
}

/// A look as a paper-doll board: bottom big on the left, top upper right, shoes lower right.
/// The board is 300 × 340 units, same as the design.
struct CollageView: View {
    let top: Item?
    let bottom: Item?
    let shoes: Item?

    init(top: Item?, bottom: Item?, shoes: Item?) {
        self.top = top; self.bottom = bottom; self.shoes = shoes
    }

    init(_ look: Look) { self.init(top: look.top, bottom: look.bottom, shoes: look.shoes) }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / 300
            ZStack(alignment: .topLeading) {
                if let bottom { place(bottom, left: 22, top: 96, fitHeight: true, size: 226, angle: -3, k: k) }
                if let top { place(top, left: 138, top: 10, fitHeight: false, size: 144, angle: 4, k: k) }
                if let shoes { place(shoes, left: 150, top: 262, fitHeight: false, size: 136, angle: -4, k: k) }
            }
        }
        .aspectRatio(300 / 340, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([top, bottom, shoes].compactMap { $0?.title }.joined(separator: ", "))
    }

    private func place(_ item: Item, left: CGFloat, top: CGFloat, fitHeight: Bool, size: CGFloat, angle: Double, k: CGFloat) -> some View {
        let g = item.garment.shape
        // Bottoms fit the column height, but wide ones are capped so they stay on the board.
        let s = (fitHeight ? min(size / g.height, 150 / g.width) : size / g.width) * k
        var x = left * k
        if fitHeight { x += (112 * k - g.width * s) / 2 } // center narrow bottoms in their column
        let lead = GarmentShape.pad + g.pairOffset.width, up = GarmentShape.pad + g.pairOffset.height
        return ItemSticker(item: item)
            .frame(width: g.boxWidth * s, height: g.boxHeight * s)
            .rotationEffect(.degrees(angle))
            .offset(x: x - lead * s, y: top * k - up * s)
    }
}

// MARK: - SVG path data (M, L, Q, Z — all the design uses)

enum SVGPath {
    static func parse(_ d: String) -> Path {
        var p = Path()
        var nums: [CGFloat] = []
        var cmd: Character = "M"
        func flush() {
            switch cmd {
            case "M": var i = 0; while i + 1 < nums.count { i == 0 ? p.move(to: pt(i)) : p.addLine(to: pt(i)); i += 2 }
            case "L": var i = 0; while i + 1 < nums.count { p.addLine(to: pt(i)); i += 2 }
            case "Q": var i = 0; while i + 3 < nums.count { p.addQuadCurve(to: pt(i + 2), control: pt(i)); i += 4 }
            case "Z": p.closeSubpath()
            default: break
            }
            nums.removeAll()
        }
        func pt(_ i: Int) -> CGPoint { CGPoint(x: nums[i], y: nums[i + 1]) }
        var token = ""
        func endToken() { if let v = Double(token) { nums.append(CGFloat(v)) }; token = "" }
        for ch in d {
            if "MLQZ".contains(ch) { endToken(); flush(); cmd = ch }
            else if ch == " " || ch == "," { endToken() }
            else if ch == "-" && !token.isEmpty { endToken(); token = "-" }
            else { token.append(ch) }
        }
        endToken(); flush()
        return p
    }
}

#Preview {
    VStack {
        HStack {
            ForEach([GarmentKind.sweater, .hoodie, .tee, .shirt], id: \.self) { StickerView(kind: $0, color: Color(hex: "#2C4266")).frame(height: 80) }
        }
        CollageView(top: .sample(.top, "sweater", "navy", "#2C4266"),
                    bottom: .sample(.bottom, "chinos", "beige", "#C8B08A"),
                    shoes: .sample(.shoes, "sneakers", "white", "#F4F4F2"))
            .frame(width: 300)
    }
    .padding()
    .background(Theme.appBackground)
}
