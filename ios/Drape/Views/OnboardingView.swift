import SwiftUI

struct OnboardingView: View {
    var onPick: (Gender) -> Void
    @State private var picked: Gender = .male

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("DRAPE").font(.title3.weight(.bold)).kerning(4)
            Text("Who are we dressing?").font(.largeTitle.weight(.bold)).padding(.top, 32)
            Text("Pick a mannequin. Every look you build will be shown on it.")
                .foregroundStyle(Theme.soft).padding(.top, 8)

            HStack(spacing: 14) {
                ForEach(Gender.allCases) { g in
                    Button { picked = g } label: {
                        VStack(spacing: 10) {
                            MannequinView(gender: g)
                                .frame(height: 240)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Theme.stageGradient, in: RoundedRectangle(cornerRadius: 16))
                            Text(g.title).font(.headline).foregroundStyle(Theme.ink)
                        }
                        .padding(12)
                        .background(.white, in: RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(picked == g ? Theme.blue : Theme.line, lineWidth: 2))
                    }
                    .accessibilityAddTraits(picked == g ? .isSelected : [])
                }
            }
            .padding(.top, 28)

            Text("Coming later: your own body by height and weight")
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.deep)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Color(hex: "#E3EEF8"), in: Capsule())
                .frame(maxWidth: .infinity).padding(.top, 18)

            Spacer()
            Button("Continue") { onPick(picked) }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .background(Theme.paper.ignoresSafeArea())
    }
}
