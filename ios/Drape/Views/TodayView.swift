import SwiftUI

/// Home: today's weather as a backdrop over the top quarter of the screen,
/// and the look picked for it right on the mannequin in the center.
struct TodayView: View {
    @EnvironmentObject private var store: WardrobeStore
    @State private var index = 0
    @State private var wearing = false

    private struct Option {
        var name: String
        var why: String
        var top: Item
        var bottom: Item?
        var shoes: Item?
    }

    /// Today's pick from the API first, then saved looks as alternatives.
    private var options: [Option] {
        var out: [Option] = []
        if let t = store.today, let top = t.top {
            let why = t.explanation.isEmpty ? "Picked for \(temperature)° and \(weatherText.lowercased())." : t.explanation
            out.append(Option(name: "\(top.item.colorName.capitalized) \(top.item.category) day", why: why,
                              top: top.item, bottom: t.bottom?.item, shoes: t.shoes?.item))
        }
        out += store.looks.map { Option(name: $0.name, why: "From your wardrobe — \($0.occasion).", top: $0.top, bottom: $0.bottom, shoes: $0.shoes) }
        return out
    }

    private var temperature: Int { Int((store.today?.weather.temperatureC ?? 0).rounded()) }
    private var weatherText: String { store.today?.weather.description ?? "Loading…" }

    var body: some View {
        GeometryReader { geo in
            let fullHeight = geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
            ZStack(alignment: .top) {
                Theme.paper.ignoresSafeArea()
                WeatherBackdrop(kind: WeatherKind(store.today?.weather.description))
                    .frame(height: fullHeight * 0.25)   // never more than a quarter of the screen
                    .ignoresSafeArea(edges: .top)

                VStack(spacing: 0) {
                    header
                    if options.isEmpty { emptyStage } else { stage(options[index % options.count]) }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: options.count) { _, n in if index >= n { index = 0 } }
    }

    // MARK: Weather header (sits on the backdrop)

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide))) · Almaty")
                    .font(.footnote.weight(.medium)).opacity(0.85)
                HStack(alignment: .bottom, spacing: 10) {
                    Text(store.today == nil ? "—" : "\(temperature)°")
                        .font(.system(size: 60, weight: .light)).kerning(-2)
                    Text(weatherText).font(.footnote).opacity(0.9).padding(.bottom, 10)
                }
            }
            Spacer()
            Image(systemName: "person.fill")
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.18), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.4)))
                .accessibilityLabel("Profile")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
    }

    // MARK: Look on the mannequin

    private func stage(_ o: Option) -> some View {
        VStack(spacing: 0) {
            GeometryReader { g in
                let h = g.size.height
                ZStack {
                    Circle().fill(RadialGradient(colors: [Theme.sky.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 150))
                        .frame(width: 300, height: 300).position(x: g.size.width / 2, y: h * 0.42)
                    Ellipse().fill(RadialGradient(colors: [Theme.deep.opacity(0.2), .clear], center: .center, startRadius: 0, endRadius: 100))
                        .frame(width: 200, height: 30).position(x: g.size.width / 2, y: h - 12)
                    MannequinView(gender: store.gender, top: o.top, bottom: o.bottom, shoes: o.shoes)
                        .frame(height: h * 0.94)
                        .position(x: g.size.width / 2, y: h * 0.51)
                        .id(index)
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))

                    tag("Top", o.top, tilt: -6).position(x: 84, y: h * 0.30)
                    if let b = o.bottom { tag("Bottom", b, tilt: 6).position(x: g.size.width - 84, y: h * 0.56) }
                    if let s = o.shoes { tag("Shoes", s, tilt: -4).position(x: 80, y: h * 0.82) }

                    Label("Today’s look · \(index % options.count + 1) of \(options.count)", systemImage: "sparkle")
                        .font(.caption.weight(.bold)).foregroundStyle(Theme.deep)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(.white, in: Capsule())
                        .shadow(color: Theme.deep.opacity(0.14), radius: 9, y: 6)
                        .position(x: g.size.width - 90, y: h * 0.10)
                }
            }
            .animation(.spring(response: 0.4), value: index)

            VStack(spacing: 6) {
                Text(o.name).font(.system(size: 24, weight: .heavy)).kerning(-0.4).foregroundStyle(Theme.ink)
                Text(o.why).font(.subheadline).foregroundStyle(Theme.soft).multilineTextAlignment(.center).lineLimit(2)
            }
            .padding(.horizontal, 24).padding(.top, 6)

            HStack(spacing: 12) {
                Button {
                    withAnimation { index = (index + 1) % max(options.count, 1); wearing = false }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.deep)
                        .frame(width: 52, height: 52)
                        .background(.white, in: Circle())
                        .overlay(Circle().stroke(Theme.line, lineWidth: 1.5))
                }
                .disabled(options.count < 2)
                .accessibilityLabel("Show another look")

                Button { withAnimation(.spring(response: 0.3)) { wearing.toggle() } } label: {
                    Label(wearing ? "Wearing it today" : "Wear this today", systemImage: wearing ? "checkmark" : "tshirt")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(wearing ? Theme.deep : .white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(wearing ? AnyShapeStyle(Theme.tint) : AnyShapeStyle(Theme.brandGradient), in: Capsule())
                        .shadow(color: Theme.blue.opacity(wearing ? 0 : 0.32), radius: 12, y: 10)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 8)
        }
    }

    private func tag(_ label: String, _ item: Item, tilt: Double) -> some View {
        HangTag(label: label, value: item.title, swatch: Color(hex: item.colorHex), valueSize: 13, tilt: tilt)
    }

    private var emptyStage: some View {
        VStack(spacing: 14) {
            MannequinView(gender: store.gender).frame(height: 300).opacity(0.6)
            Text("No look yet").font(.system(size: 24, weight: .heavy))
            Text("Snap your first top with the camera button — today’s outfit will appear here.")
                .font(.subheadline).foregroundStyle(Theme.soft).multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxHeight: .infinity)
    }
}

// MARK: - Weather backdrop

enum WeatherKind {
    case clear, cloudy, rain, snow

    init(_ description: String?) {
        let d = (description ?? "").lowercased()
        if d.contains("snow") { self = .snow }
        else if d.contains("rain") || d.contains("drizzle") || d.contains("shower") || d.contains("thunder") { self = .rain }
        else if d.contains("cloud") || d.contains("fog") { self = .cloudy }
        else { self = .clear }
    }

    var colors: [Color] {
        switch self {
        case .snow: [Theme.deep, Color(hex: "#2E6DB8"), Color(hex: "#7FCBF5")]
        case .rain: [Color(hex: "#26364F"), Color(hex: "#3E5878"), Color(hex: "#7D9BB8")]
        case .cloudy: [Color(hex: "#4F6C93"), Color(hex: "#7E9CC0"), Color(hex: "#BFD6EE")]
        case .clear: [Theme.blue, Theme.sky, Color(hex: "#BFE8FF")]
        }
    }
}

struct WeatherBackdrop: View {
    var kind: WeatherKind
    @State private var drift = false

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: kind.colors, startPoint: .top, endPoint: .bottom)
            if kind == .clear {
                Circle().fill(RadialGradient(colors: [Color(hex: "#FFF4C8").opacity(0.9), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .offset(x: 60, y: -40)
            }
            cloud(width: 220, opacity: kind == .clear ? 0.18 : 0.35)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .offset(x: drift ? 30 : 50, y: 10)
            cloud(width: 170, opacity: kind == .clear ? 0.12 : 0.22)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .offset(x: drift ? -30 : -50, y: -30)
            if kind == .snow { Precipitation(kind: .snow) }
            if kind == .rain { Precipitation(kind: .rain, count: 40) }
            WaveEdge().fill(Theme.paper).frame(height: 46).offset(y: 1)
        }
        .clipped()
        .onAppear { withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drift = true } }
        .accessibilityHidden(true)
    }

    private func cloud(width: CGFloat, opacity: Double) -> some View {
        Image(systemName: "cloud.fill")
            .resizable().scaledToFit()
            .frame(width: width)
            .foregroundStyle(.white.opacity(opacity))
    }
}

struct ItemRow: View {
    let item: Item
    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8).fill(Color(hex: item.colorHex))
                .frame(width: 26, height: 26)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.black.opacity(0.1)))
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title).font(.subheadline.weight(.semibold))
                Text(item.isBasic ? "Basic" : "Yours").font(.caption).foregroundStyle(Theme.soft)
            }
        }
    }
}
