import SwiftUI

/// Rounded white line icons used by the splash and the "Matching…" loader (style C in the design).
/// Paths are in design units: 100 × 100 for the clothes, 100 × 130 for the hanger.
enum LineIcon: CaseIterable {
    case tee, jeans, sneaker

    var paths: [String] {
        switch self {
        case .tee: return [
            "M36 20 Q50 34 64 20 L82 26 Q92 30 94 40 Q95 47 88 49 L78 51 V78 Q78 88 68 88 H32 Q22 88 22 78 V51 L12 49 Q5 47 6 40 Q8 30 18 26 Z",
            "M40 70 Q50 76 60 70",
        ]
        case .jeans: return [
            "M32 10 H68 Q74 10 74 16 L80 82 Q80 90 72 90 H62 Q56 90 55 84 L50 46 L45 84 Q44 90 38 90 H28 Q20 90 20 82 L26 16 Q26 10 32 10 Z",
            "M27 23 H73",
        ]
        case .sneaker: return [
            "M10 70 Q8 50 22 48 Q34 47 42 52 Q52 56 58 44 Q62 38 68 44 Q74 54 86 56 Q96 58 94 70 Z",
            "M8 70 Q8 82 20 82 H82 Q94 82 94 70",
        ]
        }
    }

    /// Small filled dots (lace holes on the sneaker).
    var dots: [CGPoint] { self == .sneaker ? [CGPoint(x: 62, y: 54), CGPoint(x: 70, y: 58)] : [] }
}

enum HangerArt {
    /// Short neck (logo hook v8, variant B): the curl sits close to the e.
    static let hook = "M50 40 V39 Q50 35 55 32 Q60 29 59 23 Q57 15 49 16 Q43 17 42 23"
}

/// Strokes design-unit paths, scaled to fit the frame width.
struct LineArt: View {
    let paths: [String]
    var dots: [CGPoint] = []
    var viewBox = CGSize(width: 100, height: 100)
    var color: Color = .white
    var lineWidth: CGFloat = 6

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / viewBox.width
            ctx.scaleBy(x: k, y: k)
            let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            for d in paths { ctx.stroke(SVGPath.parse(d), with: .color(color), style: style) }
            for c in dots { ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2.5, y: c.y - 2.5, width: 5, height: 5)), with: .color(color)) }
        }
        .aspectRatio(viewBox.width / viewBox.height, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

extension LineArt {
    init(_ icon: LineIcon) { self.init(paths: icon.paths, dots: icon.dots) }
}

/// "Matching…" with three dots that light up in turn.
struct LoadingDotsText: View {
    let text: String

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            HStack(spacing: 0) {
                Text(text)
                ForEach(0..<3, id: \.self) { i in
                    // Each dot fades in and out, 0.25 s after the one before it (1.4 s loop).
                    let phase = ((t - Double(i) * 0.25) / 1.4).truncatingRemainder(dividingBy: 1)
                    let lit = phase > 0 && phase < 0.4 ? sin(phase / 0.4 * .pi) : 0
                    Text(".").opacity(0.2 + 0.8 * lit)
                }
            }
        }
        .accessibilityLabel(text)
    }
}
