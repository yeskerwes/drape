import SwiftUI

/// Tab bar "Classic with cradle": a full-width white bar with a curved notch
/// in the middle. The camera button sits in the notch. Tabs: Today · Wardrobe.
struct CradleTabBar: View {
    @Binding var tab: Tab
    var onCamera: () -> Void
    @Namespace private var line

    /// Height of the white bar above the home indicator.
    static let barHeight: CGFloat = 64
    /// Bottom inset for screen content: the bar plus the part of the camera that sticks out above it.
    static let contentInset: CGFloat = barHeight + 40
    private let cameraSize: CGFloat = 60

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                item("Today", icon: "sun.max.fill", value: .today)
                Spacer(minLength: 110) // room for the notch
                item("Wardrobe", icon: "hanger", value: .wardrobe)
            }
            .padding(.horizontal, 44)
            .frame(maxWidth: .infinity)
            .frame(height: Self.barHeight, alignment: .top)
            .background(alignment: .top) {
                CradleShape()
                    .fill(.white)
                    .shadow(color: Theme.blue.opacity(0.10), radius: 14, y: -6)
                    .ignoresSafeArea(edges: .bottom)
            }

            cameraButton
                .offset(y: -cameraSize / 2) // center sits on the bar's top edge, inside the notch
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab)
        .sensoryFeedback(.selection, trigger: tab)
    }

    private var cameraButton: some View {
        Button(action: onCamera) {
            Image(systemName: "camera.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: cameraSize, height: cameraSize)
                .background(Theme.brandGradient, in: Circle())
                .shadow(color: Theme.deep.opacity(0.4), radius: 10, y: 8)
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel("Snap a top")
    }

    private func item(_ title: String, icon: String, value: Tab) -> some View {
        let on = tab == value
        return Button { tab = value } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(height: 24)
                Text(title)
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(on ? Theme.blue : Theme.muted)
            .frame(width: 84)
            .padding(.top, 11)
            .frame(maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .top) {
                if on {
                    // Blue line on top of the active tab; slides between tabs.
                    Capsule()
                        .fill(Theme.blue)
                        .frame(height: 3)
                        .matchedGeometryEffect(id: "line", in: line)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TabPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// White bar with a smooth notch (cradle) in the middle of the top edge.
/// The notch is 110 pt wide and 42 pt deep, same as the design.
struct CradleShape: Shape {
    var notchHalfWidth: CGFloat = 55
    var notchDepth: CGFloat = 42

    func path(in rect: CGRect) -> Path {
        let mid = rect.midX, top = rect.minY
        let w = notchHalfWidth, d = notchDepth
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: top))
        p.addLine(to: CGPoint(x: mid - w, y: top))
        p.addCurve(to: CGPoint(x: mid - w * 0.636, y: top + d * 0.38),
                   control1: CGPoint(x: mid - w * 0.78, y: top),
                   control2: CGPoint(x: mid - w * 0.71, y: top + d * 0.14))
        p.addCurve(to: CGPoint(x: mid, y: top + d),
                   control1: CGPoint(x: mid - w * 0.49, y: top + d * 0.86),
                   control2: CGPoint(x: mid - w * 0.24, y: top + d))
        p.addCurve(to: CGPoint(x: mid + w * 0.636, y: top + d * 0.38),
                   control1: CGPoint(x: mid + w * 0.24, y: top + d),
                   control2: CGPoint(x: mid + w * 0.49, y: top + d * 0.86))
        p.addCurve(to: CGPoint(x: mid + w, y: top),
                   control1: CGPoint(x: mid + w * 0.71, y: top + d * 0.14),
                   control2: CGPoint(x: mid + w * 0.78, y: top))
        p.addLine(to: CGPoint(x: rect.maxX, y: top))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct TabPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    struct Demo: View {
        @State var tab: Tab = .today
        var body: some View {
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [Color(hex: "#E4F1FE"), Color(hex: "#F5F9FF"), Color(hex: "#FFF8F1")],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                CradleTabBar(tab: $tab, onCamera: {})
            }
        }
    }
    return Demo()
}
