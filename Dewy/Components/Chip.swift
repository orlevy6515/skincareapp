import SwiftUI

enum ChipKind {
    case plain, selected, ai
}

struct Chip: View {
    let title: String
    var kind: ChipKind = .plain
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage { Image(systemName: systemImage).font(.caption2) }
            Text(title)
        }
        .font(.system(size: 13))
        .lineLimit(1)
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .foregroundStyle(foreground)
        .background(Capsule().fill(background))
        .overlay(Capsule().stroke(border, lineWidth: Theme.hairline))
    }

    private var foreground: Color {
        switch kind {
        case .plain: Color(hex: 0x4A4643)
        case .selected: .white
        case .ai: Theme.sageText
        }
    }

    private var background: Color {
        switch kind {
        case .plain: .clear
        case .selected: Theme.ink
        case .ai: Theme.sage
        }
    }

    private var border: Color {
        switch kind {
        case .plain: Theme.chipBorder
        case .selected: Theme.ink
        case .ai: Theme.sage
        }
    }
}

/// A chip that toggles on tap.
struct ToggleChip: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Chip(title: title, kind: isOn ? .selected : .plain)
        }
        .buttonStyle(.plain)
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > bounds.width {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            view.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

struct StarsView: View {
    let rating: Int
    var size: CGFloat = 11

    var body: some View {
        HStack(spacing: 1) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: "star.fill")
                    .font(.system(size: size))
                    .foregroundStyle(i <= rating ? Theme.ink : Color(hex: 0xE0DBD6))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}
