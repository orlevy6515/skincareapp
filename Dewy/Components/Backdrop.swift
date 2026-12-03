import SwiftUI

/// The light behind every screen: a soft violet glow at the top, a pink one further down, on porcelain.
/// At night the same glows sit on deep indigo, with a few quiet stars.
struct DewyBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let night = scheme == .dark
            ZStack {
                Theme.porcelain
                glow(night ? Color(hex: 0x4A2FD0) : Color(hex: 0xC9B8FF), opacity: night ? 0.55 : 0.55,
                     size: w * 1.3, x: w * 0.85, y: h * 0.02)
                glow(night ? Color(hex: 0xB23C9E) : Color(hex: 0xFFD0E4), opacity: night ? 0.32 : 0.6,
                     size: w * 1.1, x: w * 0.05, y: h * 0.38)
                glow(night ? Color(hex: 0x2A3DB8) : Color(hex: 0xD9E4FF), opacity: night ? 0.35 : 0.5,
                     size: w * 1.2, x: w * 0.7, y: h * 0.95)
                if night { Starfield() }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func glow(_ color: Color, opacity: Double, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(opacity), color.opacity(0)], center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .position(x: x, y: y)
    }
}

/// Small fixed stars for the night mood. Positions come from a seeded sequence so they never jump.
struct Starfield: View {
    var count = 46

    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func next() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
            }
            for i in 0..<count {
                let x = next() * size.width
                let y = next() * size.height * 0.75
                let r = 0.6 + next() * 1.3
                let a = 0.25 + next() * 0.55
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(a)))
                if i % 9 == 0 {
                    // A few brighter stars with a small cross of light.
                    var cross = Path()
                    cross.move(to: CGPoint(x: x + r - 4, y: y + r)); cross.addLine(to: CGPoint(x: x + r + 4, y: y + r))
                    cross.move(to: CGPoint(x: x + r, y: y + r - 4)); cross.addLine(to: CGPoint(x: x + r, y: y + r + 4))
                    ctx.stroke(cross, with: .color(.white.opacity(a * 0.6)), lineWidth: 0.6)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

extension View {
    /// The app's gradient backdrop behind a whole screen (replaces the flat porcelain fill).
    func dewyBackground() -> some View {
        background { DewyBackdrop() }
    }

    /// A floating white (night: indigo) card with a soft violet shadow, for custom-shaped panels.
    func surfaceCard(corner: CGFloat = Theme.radius) -> some View {
        background(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Theme.surface)
                .shadow(color: Theme.shadow.opacity(0.08), radius: 14, y: 6)
        )
        .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous).stroke(Theme.line, lineWidth: Theme.hairline))
    }
}
