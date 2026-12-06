import SwiftUI

/// Launch animation (mockup "00 · Splash" / "14 · Splash"): the word "drape" fades in with a normal e,
/// then the e turns into the logo: it tips over to −16°, a thin line sweeps across it under the bar,
/// and the hanger hook draws itself from the e upward.
///
/// The layers are cut from the same 805 × 315 px render of the logo, so they line up when stacked:
/// "drap" and the plain e. The cut and the hook are drawn in that same pixel space.
struct SplashView: View {
    var onFinished: () -> Void

    @State private var shown = false
    @State private var tilt: Double = 0
    @State private var cut: CGFloat = 0
    @State private var hook: CGFloat = 0

    private static let art = CGSize(width: 805, height: 315)
    /// Center of the e's turn (50% / 70% of the e's box), in the layer's unit space.
    private let anchor = UnitPoint(x: 0.8875, y: 0.6222)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            GeometryReader { g in
                let s = g.size.width / Self.art.width // points per art pixel
                ZStack(alignment: .topLeading) {
                    Image("splash-drap").resizable()
                    ZStack(alignment: .topLeading) {
                        Image("splash-e-plain").resizable()
                        // The cut under the bar: from .01em left of the e's box to .05em past its right edge.
                        Rectangle().fill(.black)
                            .frame(width: 168 * s, height: 13.5 * s)
                            .scaleEffect(x: cut, y: 1, anchor: .leading)
                            .offset(x: 639.6 * s, y: 185.5 * s)
                        // The hook draws itself from the e upward (the path starts at its base).
                        HookShape()
                            .trim(from: 0, to: hook)
                            .stroke(.white, style: StrokeStyle(lineWidth: 21.86 * s, lineCap: .round, lineJoin: .round))
                            .frame(width: 72 * s, height: 95.1 * s)
                            .opacity(hook > 0 ? 1 : 0)
                            .offset(x: 678.45 * s, y: -2.6 * s)
                    }
                    .rotationEffect(.degrees(tilt), anchor: anchor)
                }
            }
            .aspectRatio(Self.art.width / Self.art.height, contentMode: .fit)
            .frame(height: 76)
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
            .padding(.bottom, 60)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Drape")
        .task { await play() }
    }

    private func pause(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }

    /// Timings follow the mockup's 3.4 s loop (0.88 s tilt, 1.02 s cut, 1.22–1.7 s hook, then a 1.3 s hold).
    private func play() async {
        withAnimation(.easeOut(duration: 0.48)) { shown = true }
        await pause(0.88)
        withAnimation(.easeInOut(duration: 0.31)) { tilt = -19 }   // tips a little too far…
        await pause(0.14)
        withAnimation(.easeInOut(duration: 0.31)) { cut = 1 }      // …while the line sweeps across
        await pause(0.17)
        withAnimation(.easeOut(duration: 0.17)) { tilt = -16 }     // …and settles
        await pause(0.03)
        withAnimation(.timingCurve(0.4, 0, 0.2, 1, duration: 0.48)) { hook = 1 }
        await pause(0.48 + 1.3) // the finished logo stays on screen for a moment
        onFinished()
    }
}

/// The hanger hook (HangerArt.hook, its 36 4 28 37 box) fitted to the frame.
private struct HookShape: Shape {
    func path(in r: CGRect) -> Path {
        let k = r.width / 28
        return SVGPath.parse(HangerArt.hook).applying(
            CGAffineTransform(translationX: -36, y: -4)
                .concatenating(CGAffineTransform(scaleX: k, y: k))
                .concatenating(CGAffineTransform(translationX: r.minX, y: r.minY)))
    }
}

#Preview { SplashView {} }
