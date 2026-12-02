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
                // full path
                pathThrough(points).stroke(Theme.line, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                // completed part
                if let current = stages.firstIndex(where: { $0.status == .current }) {
                    pathThrough(Array(points.prefix(current + 1)))
                        .stroke(Theme.ink, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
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
            RoundedRectangle(cornerRadius: Theme.radius)
                .fill(LinearGradient(colors: [.white, Theme.warm], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.line, lineWidth: Theme.hairline))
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
        for p in points.dropFirst() { path.addLine(to: p) }
        return path
    }

    @ViewBuilder
    private func node(for stage: Stage, index: Int) -> some View {
        switch stage.status {
        case .done:
            FaceAvatar(index: index, size: 40)
                .overlay(Circle().stroke(Theme.ink, lineWidth: 3).padding(-1.5))
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(Theme.ink))
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .offset(x: 4, y: 4)
                }
        case .current:
            ZStack {
                Circle().fill(Theme.ink.opacity(0.2))
                    .frame(width: 52, height: 52)
                    .scaleEffect(pulse ? 1.15 : 0.9)
                    .opacity(pulse ? 0.4 : 0.8)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
                Circle().fill(.white).frame(width: 40, height: 40)
                    .overlay(Circle().stroke(Theme.ink, lineWidth: 3))
                Text("\(stage.id)").font(.system(size: 14, weight: .light))
            }
        case .locked:
            Circle().fill(Theme.track).frame(width: 40, height: 40)
                .overlay(Text("\(stage.id)").font(.system(size: 14, weight: .light)).foregroundStyle(Theme.faint))
        }
    }

    private func label(for stage: Stage, alignLeading: Bool) -> some View {
        VStack(alignment: alignLeading ? .leading : .trailing, spacing: 1) {
            Text(stage.name).font(.system(size: 13, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
            Group {
                if stage.status == .current {
                    Text("שבוע \(currentWeek) מתוך \(stage.weeks)")
                } else {
                    Text("\(stage.weeks) שבועות")
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(Theme.muted)
            switch stage.status {
            case .done(let stars):
                StarsView(rating: stars, size: 9)
            default:
                Text("◆ " + stage.reward.title)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.sageDeep)
            }
        }
        .foregroundStyle(Theme.ink)
        .multilineTextAlignment(alignLeading ? .leading : .trailing)
    }
}
