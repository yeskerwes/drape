import SwiftUI

/// "Before you shoot": shown over the camera each time it opens (Photo tip B2 on the canvas).
/// Two pairs, wrong on the left and right on the right: a plain background, and the piece laid straight.
struct PhotoTipSheet: View {
    var onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Before you shoot")
                .font(.system(size: 24, weight: .heavy)).kerning(-0.3)
                .foregroundStyle(Theme.ink)
                .padding(.top, 26)

            VStack(alignment: .leading, spacing: 16) {
                TipPair(title: "1 · Plain background",
                        wrong: ("Busy pattern", AnyView(TipPhoto(item: "grey-sweater", surface: .pattern))),
                        right: ("Clean, light surface", AnyView(TipPhoto(item: "grey-sweater", surface: .plain))))
                TipPair(title: "2 · Lay it straight",
                        wrong: ("Thrown at an angle", AnyView(TipPhoto(item: "white-tee", surface: .plain, crooked: true))),
                        right: ("Flat and straight", AnyView(TipPhoto(item: "white-tee", surface: .plain))))
            }
            .padding(.top, 14)

            Spacer(minLength: 16)

            Button("Got it", action: onDone)
                .buttonStyle(WidePillStyle())
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct TipPair: View {
    let title: String
    let wrong: (caption: String, photo: AnyView)
    let right: (caption: String, photo: AnyView)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 14, weight: .heavy)).foregroundStyle(Theme.ink)
            HStack(alignment: .top, spacing: 10) {
                cell(ok: false, wrong.caption, wrong.photo)
                cell(ok: true, right.caption, right.photo)
            }
        }
    }

    private func cell(ok: Bool, _ caption: String, _ photo: AnyView) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            photo
                .frame(maxWidth: .infinity).frame(height: 132)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topLeading) { TipBadge(ok: ok).padding(8) }
            Text(caption)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(ok ? TipBadge.green : TipBadge.red)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ok ? "Right" : "Wrong"): \(caption)")
    }
}

/// A mock photo: a real cut-out on a plain or loudly patterned surface, straight or thrown at an angle.
private struct TipPhoto: View {
    enum Surface { case plain, pattern }
    let item: String
    let surface: Surface
    var crooked = false

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width * 0.7, geo.size.height * 0.66)
            ZStack {
                background
                Image("intro-\(item)").resizable().scaledToFit()
                    .frame(width: crooked ? geo.size.width * 0.85 : side)
                    .shadow(color: .black.opacity(surface == .pattern ? 0.25 : 0.14), radius: 5, y: 5)
                    .rotationEffect(.degrees(crooked ? 34 : 0))
                    .offset(x: crooked ? geo.size.width * 0.28 : 0, y: crooked ? geo.size.height * 0.1 : 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder private var background: some View {
        switch surface {
        case .plain:
            RadialGradient(colors: [Color(hex: "#FBFBFA"), Color(hex: "#EFEFED"), Color(hex: "#E4E4E1")],
                           center: UnitPoint(x: 0.5, y: 0.35), startRadius: 0, endRadius: 160)
        case .pattern:
            // A loud plaid blanket: mustard with red and navy stripes.
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: "#D9A441")))
                var x: CGFloat = 0
                while x < size.width {
                    ctx.fill(Path(CGRect(x: x, y: 0, width: 12, height: size.height)), with: .color(Color(hex: "#B23A2C").opacity(0.85)))
                    x += 30
                }
                var y: CGFloat = 0
                while y < size.height {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 10)), with: .color(Color(hex: "#244A78").opacity(0.8)))
                    y += 26
                }
            }
        }
    }
}

private struct TipBadge: View {
    static let red = Color(hex: "#C2412D")
    static let green = Color(hex: "#2F7D4B")
    let ok: Bool

    var body: some View {
        Image(systemName: ok ? "checkmark" : "xmark")
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(ok ? Self.green : Self.red, in: Circle())
            .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
    }
}

#Preview { PhotoTipSheet {} .background(Color(hex: "#E6E6E4")) }
