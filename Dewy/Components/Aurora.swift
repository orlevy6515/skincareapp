import SwiftUI

/// Slowly drifting iridescent glow: soft blurred colour fields, like light on dewy skin.
/// Used for the splash, the scan entry and the top of each question.
struct AuroraBackground: View {
    var animated = true
    var intensity: Double = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if animated && !reduceMotion {
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                field(time: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            field(time: 0)
        }
    }

    private func field(time t: Double) -> some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: [Theme.aurora[0], Theme.aurora[2]], startPoint: .topLeading, endPoint: .bottomTrailing)
                blob(Theme.aurora[3], size: w * 1.1, x: w * (0.85 + 0.12 * sin(t / 7)), y: h * (0.15 + 0.08 * cos(t / 9)))
                blob(Theme.aurora[0], size: w * 0.95, x: w * (0.15 + 0.10 * cos(t / 8)), y: h * (0.45 + 0.10 * sin(t / 6)))
                blob(Theme.aurora[1], size: w * 0.9, x: w * (0.70 + 0.15 * sin(t / 5)), y: h * (0.70 + 0.08 * cos(t / 7)))
                blob(Theme.aurora[4], size: w * 0.8, x: w * (0.25 + 0.12 * sin(t / 10)), y: h * (0.95 + 0.05 * cos(t / 8)))
            }
            .opacity(intensity)
        }
        .clipped()
    }

    private func blob(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .position(x: x, y: y)
            .blur(radius: size * 0.28)
    }
}

/// Frosted rounded tile, for the logo and small floating panels on the aurora.
struct GlassTile<Content: View>: View {
    var corner: CGFloat = 40
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(.white.opacity(0.18))
                    .background(.ultraThinMaterial.opacity(0.35), in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.1)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            )
            .shadow(color: Color(hex: 0x4B44C8).opacity(0.18), radius: 24, y: 12)
    }
}

/// The handle at the top of sheet-like cards.
struct GrabHandle: View {
    var body: some View {
        Capsule().fill(Theme.chipBorder).frame(width: 40, height: 5).frame(maxWidth: .infinity)
    }
}

extension View {
    /// Fade and rise into place when first shown.
    func riseIn(delay: Double = 0) -> some View { modifier(RiseIn(delay: delay)) }
}

private struct RiseIn: ViewModifier {
    let delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.85).delay(delay)) { shown = true }
            }
    }
}
