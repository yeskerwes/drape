import SwiftUI

struct MatchingView: View {
    private static let hop: Double = 0.7
    private let icons = LineIcon.allCases

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 26) {
                TimelineView(.animation) { tl in
                    let time = tl.date.timeIntervalSinceReferenceDate
                    let t = (time / Self.hop).truncatingRemainder(dividingBy: 1)
                    let icon = icons[Int(time / Self.hop) % icons.count]
                    let air = sin(t * .pi)
                    let squash = max(0, 1 - t / 0.12) + max(0, (t - 0.9) / 0.1)
                    VStack(spacing: 0) {
                        LineArt(icon)
                            .frame(width: 60, height: 60)
                            .scaleEffect(x: 1 + 0.08 * squash, y: 1 - 0.1 * squash, anchor: .bottom)
                            .offset(y: -11 * air)
                        Ellipse()
                            .fill(Color(hex: "#8A8D93"))
                            .frame(width: 36, height: 7)
                            .blur(radius: 3)
                            .scaleEffect(1.15 - 0.3 * air)
                            .opacity(0.55 - 0.2 * air)
                            .padding(.top, 12)
                    }
                }
                LoadingDotsText(text: "Matching")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.bottom, 40)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Matching bottoms and shoes")
    }
}

#Preview { MatchingView() }
