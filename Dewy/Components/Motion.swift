import SwiftUI

// MARK: - Confetti

/// A short burst of confetti in the brand colours, played each time `trigger` changes.
/// Drawn on one Canvas so it stays light; it never takes taps.
struct ConfettiBurst: View {
    let trigger: Int
    var duration: Double = 2.6

    @State private var start: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Piece {
        let x: CGFloat, vx: CGFloat, vy: CGFloat, spin: Double, size: CGFloat, color: Color, round: Bool
    }

    private static let colors: [Color] = [Color(hex: 0x6A3DFF), Color(hex: 0xB43CF2), Color(hex: 0xFF4F9A),
                                          Color(hex: 0xFFC44D), Color(hex: 0x4FD1C5), Color(hex: 0x9D80FF)]

    private static let pieces: [Piece] = {
        var seed: UInt64 = 0x2545F4914F6CDD1D
        func r() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
        }
        return (0..<90).map { i in
            Piece(x: 0.2 + r() * 0.6, vx: (r() - 0.5) * 1.4, vy: -(0.7 + r() * 0.8),
                  spin: Double(r() * 10 - 5), size: 5 + r() * 6,
                  color: colors[i % colors.count], round: i % 4 == 0)
        }
    }()

    var body: some View {
        Group {
            if let start, !reduceMotion {
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSince(start)
                    Canvas { ctx, size in
                        guard t < duration else { return }
                        let fade = t > duration - 0.6 ? (duration - t) / 0.6 : 1
                        for piece in Self.pieces {
                            let x = (piece.x + piece.vx * CGFloat(t) * 0.45) * size.width
                            let y = size.height * 0.32 + (piece.vy * CGFloat(t) + 0.9 * CGFloat(t * t)) * size.height * 0.45
                            var c = ctx
                            c.opacity = fade
                            c.translateBy(x: x, y: y)
                            c.rotate(by: .radians(piece.spin * t))
                            let rect = CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.round ? piece.size : piece.size / 2)
                            c.fill(piece.round ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: 1), with: .color(piece.color))
                        }
                    }
                }
                .task(id: start) {
                    try? await Task.sleep(for: .seconds(duration))
                    self.start = nil
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in start = .now }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Confetti over this view every time `trigger` changes, with a success tap.
    func confetti(trigger: Int) -> some View {
        overlay { ConfettiBurst(trigger: trigger).ignoresSafeArea() }
            .sensoryFeedback(.success, trigger: trigger)
    }

    /// A springy pop each time `trigger` changes (used when a step is ticked).
    func pop<T: Equatable>(on trigger: T) -> some View { modifier(Pop(trigger: trigger)) }
}

private struct Pop<T: Equatable>: ViewModifier {
    let trigger: T
    @State private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onChange(of: trigger) { _, _ in
                withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { scale = 1.25 }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55).delay(0.12)) { scale = 1 }
            }
    }
}

// MARK: - Skin score ring

/// The skin score as a ring that fills up in the brand gradient, with the number counting up inside.
struct SkinScoreRing: View {
    let score: Int
    var size: CGFloat = 120
    var lineWidth: CGFloat = 12
    /// White ring and text, for use on the gradient hero card.
    var onAccent = false
    var caption: String? = "ציון עור"
    var delay: Double = 0.2

    @State private var shown: Double = 0
    @State private var counted = 0

    var body: some View {
        ZStack {
            Circle().stroke(onAccent ? Color.white.opacity(0.22) : Theme.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: Double(score) / 100 * shown)
                .stroke(onAccent
                        ? AnyShapeStyle(LinearGradient(colors: [.white, .white.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                        : AnyShapeStyle(AngularGradient(colors: Theme.accentColors + [Theme.accentColors[0]], center: .center)),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: (onAccent ? Color.white : Theme.accentColors[1]).opacity(0.35), radius: 6)
            VStack(spacing: -2) {
                Text("\(counted)")
                    .font(Theme.display(size * 0.34))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(counted)))
                if let caption {
                    Text(caption).font(.dewy(size * 0.1, .medium)).opacity(0.75)
                }
            }
            .foregroundStyle(onAccent ? Color.white : Theme.ink)
        }
        .frame(width: size, height: size)
        .task(id: score) {
            try? await Task.sleep(for: .seconds(delay))
            withAnimation(.easeOut(duration: 1.1)) { shown = 1 }
            // Count up in a few steps, so the number climbs with the ring.
            let from = max(0, score - 30)
            for step in 0...12 {
                withAnimation(.snappy(duration: 0.12)) { counted = from + (score - from) * step / 12 }
                try? await Task.sleep(for: .milliseconds(80))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("ציון עור \(score) מתוך 100")
    }
}
