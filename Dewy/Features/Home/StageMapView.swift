import SwiftUI

/// The game-like path of program stages on Home.
struct StageMapView: View {
    let stages: [Stage]
    let currentWeek: Int
    var onTap: (Stage) -> Void

    private let rowHeight: CGFloat = 68
    @State private var pulse = false

    var body: some View {
        GeometryReader { geo in
            let points = nodePoints(width: geo.size.width)
            ZStack(alignment: .topLeading) {
                // The road: a soft wide track, with a dotted centre line still ahead.
                pathThrough(points).stroke(Theme.track, style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
                pathThrough(points).stroke(Theme.faint.opacity(0.7), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 7]))
                // The part already walked glows in the brand gradient.
                if let current = stages.firstIndex(where: { $0.status == .current }) {
                    pathThrough(Array(points.prefix(current + 1)))
                        .stroke(LinearGradient(colors: Theme.accentColors, startPoint: .top, endPoint: .bottom),
                                style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                        .shadow(color: Theme.accentColors[1].opacity(0.45), radius: 6, y: 2)
                }
                ForEach(Array(stages.enumerated()), id: \.element.id) { index, stage in
                    let p = points[index]
                    let labelOnLeft = p.x < geo.size.width / 2
                    node(for: stage, index: index)
                        .contentShape(Circle())
                        .onTapGesture { onTap(stage) }
                        .position(p)
                    // Labels sit on the outer side of each node, away from the zig-zag line.
                    let labelWidth = max(60, labelOnLeft ? p.x - 38 : geo.size.width - p.x - 38)
                    label(for: stage, alignLeading: !labelOnLeft)
                        .frame(width: labelWidth, alignment: labelOnLeft ? .trailing : .leading)
                        .contentShape(Rectangle())
                        .onTapGesture { onTap(stage) }
                        .position(x: labelOnLeft ? p.x - 30 - labelWidth / 2 : p.x + 30 + labelWidth / 2,
                                  y: p.y)
                }
            }
        }
        .frame(height: rowHeight * CGFloat(stages.count) + 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .fill(LinearGradient(colors: [Theme.surface, Theme.sage.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Theme.shadow.opacity(0.1), radius: 18, y: 10)
        )
        .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).stroke(Theme.line, lineWidth: Theme.hairline))
        // The map is drawn in absolute coordinates, so keep it left-to-right; text inside stays Hebrew.
        .environment(\.layoutDirection, .leftToRight)
        .onAppear { pulse = true }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("מסלול שלבי השגרה")
    }

    private func nodePoints(width: CGFloat) -> [CGPoint] {
        stages.indices.map { i in
            CGPoint(x: i.isMultiple(of: 2) ? width * 0.60 : width * 0.40,
                    y: rowHeight * CGFloat(i) + rowHeight / 2 + 6)
        }
    }

    private func pathThrough(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        // Soft S-curves between the stages instead of a sharp zig-zag.
        var previous = first
        for p in points.dropFirst() {
            let midY = (previous.y + p.y) / 2
            path.addCurve(to: p, control1: CGPoint(x: previous.x, y: midY), control2: CGPoint(x: p.x, y: midY))
            previous = p
        }
        return path
    }

    @ViewBuilder
    private func node(for stage: Stage, index: Int) -> some View {
        switch stage.status {
        case .done:
            Circle().fill(Theme.surface).frame(width: 40, height: 40)
                .overlay(StageIcon(kind: StageKind.of(stage), size: 24).foregroundStyle(Theme.accentGradient))
                .overlay(Circle().stroke(Theme.accentGradient, lineWidth: 3).padding(-1.5))
                .shadow(color: Theme.shadow.opacity(0.25), radius: 6, y: 4)
                .overlay(alignment: .bottomTrailing) {
                    GlyphView(glyph: .check, size: 11, weight: 3.4)
                        .foregroundStyle(.white)
                        .frame(width: 17, height: 17)
                        .background(Circle().fill(Theme.accentGradient))
                        .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                        .offset(x: 4, y: 4)
                }
        case .current:
            ZStack {
                // A glowing halo that breathes.
                Circle().fill(RadialGradient(colors: [Theme.accentColors[1].opacity(0.55), Theme.accentColors[1].opacity(0)],
                                             center: .center, startRadius: 10, endRadius: 34))
                    .frame(width: 68, height: 68)
                    .scaleEffect(pulse ? 1.12 : 0.85)
                    .opacity(pulse ? 0.6 : 1)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
                // A glossy sphere: gradient body, light from the top.
                Circle().fill(Theme.accentGradient).frame(width: 46, height: 46)
                    .overlay(
                        Circle().fill(RadialGradient(colors: [.white.opacity(0.55), .white.opacity(0)],
                                                     center: UnitPoint(x: 0.35, y: 0.25), startRadius: 1, endRadius: 22))
                    )
                    .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2))
                    .shadow(color: Theme.accentColors[0].opacity(0.45), radius: 10, y: 6)
                StageIcon(kind: StageKind.of(stage), size: 26, weight: 2).foregroundStyle(.white)
            }
        case .locked:
            Circle()
                .fill(LinearGradient(colors: [Theme.surface, Theme.track], startPoint: .top, endPoint: .bottom))
                .frame(width: 40, height: 40)
                .overlay(Circle().stroke(Theme.chipBorder, lineWidth: 1))
                .shadow(color: Theme.shadow.opacity(0.12), radius: 4, y: 3)
                .overlay(StageIcon(kind: StageKind.of(stage), size: 22).foregroundStyle(Theme.faint))
        }
    }

    private func label(for stage: Stage, alignLeading: Bool) -> some View {
        VStack(alignment: alignLeading ? .leading : .trailing, spacing: 1) {
            Text(stage.name).font(Theme.headline(15)).lineLimit(1).minimumScaleFactor(0.8)
            Group {
                if stage.status == .current {
                    Text("שבוע \(currentWeek) מתוך \((stage.plannedDays + 6) / 7)")
                } else {
                    Text("\(stage.weeks) שבועות")
                }
            }
            .font(.dewy(11))
            .foregroundStyle(Theme.muted)
            switch stage.status {
            case .done(let stars):
                StarsView(rating: stars, size: 9)
            default:
                HStack(spacing: 3) {
                    GlyphView(glyph: .gift, size: 11, weight: 2)
                    Text(stage.reward.title)
                }
                .font(.dewy(10.5))
                .foregroundStyle(Theme.sageDeep)
            }
        }
        .foregroundStyle(Theme.ink)
        .multilineTextAlignment(alignLeading ? .leading : .trailing)
    }
}
