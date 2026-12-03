import SwiftUI

/// What a stage works on, for its icon on the journey map.
enum StageKind: String, CaseIterable, Codable {
    case hydration, redness, pigment, texture, aging, acne, eyes, barrier, maintenance

    static func of(_ stage: Stage) -> StageKind {
        if stage.name == "תחזוקה" { return .maintenance }
        if stage.name == "מחסום עור" { return .barrier }
        switch stage.focus {
        case .hydration?: return .hydration
        case .redness?: return .redness
        case .pigment?: return .pigment
        case .texture?: return .texture
        case .aging?: return .aging
        case .acne?: return .acne
        case .eyes?: return .eyes
        case nil: return .hydration
        }
    }

    /// The chosen design for each kind (index into `options`).
    static let chosen: [StageKind: Int] = [.acne: 2, .maintenance: 1]   // Daniel's picks; option 1 for the rest

    var parts: [(path: String, filled: Bool)] {
        let all = Self.options[self] ?? []
        let index = min(Self.chosen[self] ?? 0, max(0, all.count - 1))
        return all.isEmpty ? [] : all[index]
    }

    /// Icon drawings on a 24-point grid: SVG path data (M, L, C, Q, Z), stroked or filled.
    static let options: [StageKind: [[(path: String, filled: Bool)]]] = [
        .hydration: [
            [("M12 2.5 C14.86 7.44 18.5 10.48 18.5 14.66 C18.5 18.84 15.64 21.5 12 21.5 C8.36 21.5 5.5 18.84 5.5 14.66 C5.5 10.48 9.14 7.44 12 2.5 Z", false), ("M7.2 14 C9 12.6 10.5 15.4 12.3 14 C14 12.6 15.4 15.2 16.8 14", false)],
            [("M8.5 6 C10.92 10.03 14 12.51 14 15.92 C14 19.33 11.58 21.5 8.5 21.5 C5.42 21.5 3 19.33 3 15.92 C3 12.51 6.08 10.03 8.5 6 Z", false), ("M17.75 3 C19.18 5.34 21 6.78 21 8.76 C21 10.74 19.57 12 17.75 12 C15.93 12 14.5 10.74 14.5 8.76 C14.5 6.78 16.32 5.34 17.75 3 Z", true)],
            [("M12 3 C14.64 7.55 18 10.35 18 14.2 C18 18.05 15.36 20.5 12 20.5 C8.64 20.5 6 18.05 6 14.2 C6 10.35 9.36 7.55 12 3 Z", false), ("M12 10.6 Q12.54 13.46 15.4 14 Q12.54 14.54 12 17.4 Q11.46 14.54 8.6 14 Q11.46 13.46 12 10.6 Z", true), ("M3 21 L21 21", false)]
        ],
        .redness: [
            [("M5.5 18.5 C3.5 9.5 12 4 19.5 4.5 C20 13 14 20.5 5.5 18.5 Z", false), ("M4 20 L14 10", false)],
            [("M12 20 C8 17 6 13.5 7 9 C9 10 11 12 12 14.5 C13 12 15 10 17 9 C18 13.5 16 17 12 20 Z", false), ("M12 14.5 C11 10.5 11.3 6.8 12 3.5 C12.7 6.8 13 10.5 12 14.5", false), ("M4 20.5 L20 20.5", false)],
            [("M6.5 18 C3.5 18 2.5 15.5 3.5 13.6 C4.3 12 6 11.6 7 12 C7.2 8.8 9.5 6.5 12.5 6.5 C15.5 6.5 17.6 8.6 18 11.3 C20 11.3 21.5 12.8 21.5 14.7 C21.5 16.6 20 18 18 18 Z", false), ("M18.5 2.8 Q18.85 4.65 20.7 5 Q18.85 5.35 18.5 7.2 Q18.15 5.35 16.3 5 Q18.15 4.65 18.5 2.8 Z", true)]
        ],
        .pigment: [
            [("M16.5 12 C16.5 14.49 14.49 16.5 12 16.5 C9.51 16.5 7.5 14.49 7.5 12 C7.5 9.51 9.51 7.5 12 7.5 C14.49 7.5 16.5 9.51 16.5 12 Z", false), ("M19 12 L21.3 12", false), ("M16.95 16.95 L18.58 18.58", false), ("M12 19 L12 21.3", false), ("M7.05 16.95 L5.42 18.58", false), ("M5 12 L2.7 12", false), ("M7.05 7.05 L5.42 5.42", false), ("M12 5 L12 2.7", false), ("M16.95 7.05 L18.58 5.42", false)],
            [("M10.5 4.5 Q11.86 11.64 19 13 Q11.86 14.36 10.5 21.5 Q9.14 14.36 2 13 Q9.14 11.64 10.5 4.5 Z", true), ("M19 2 Q19.48 4.52 22 5 Q19.48 5.48 19 8 Q18.52 5.48 16 5 Q18.52 4.52 19 2 Z", true)],
            [("M7 4 L17 4 L21 9.5 L12 20.5 L3 9.5 Z", false), ("M3 9.5 L21 9.5 M9 4 L7.5 9.5 L12 20.5 L16.5 9.5 L15 4", false)]
        ],
        .texture: [
            [("M3 7.5 C6 5 9 10 12 7.5 C15 5 18 10 21 7.5", false), ("M3 12.5 C6 10 9 15 12 12.5 C15 10 18 15 21 12.5", false), ("M3 17.5 C6 15 9 20 12 17.5 C15 15 18 20 21 17.5", false)],
            [("M6.8 6 C6.8 6.99 5.99 7.8 5 7.8 C4.01 7.8 3.2 6.99 3.2 6 C3.2 5.01 4.01 4.2 5 4.2 C5.99 4.2 6.8 5.01 6.8 6 Z", true), ("M13.5 6 C13.5 6.83 12.83 7.5 12 7.5 C11.17 7.5 10.5 6.83 10.5 6 C10.5 5.17 11.17 4.5 12 4.5 C12.83 4.5 13.5 5.17 13.5 6 Z", true), ("M20.2 6 C20.2 6.66 19.66 7.2 19 7.2 C18.34 7.2 17.8 6.66 17.8 6 C17.8 5.34 18.34 4.8 19 4.8 C19.66 4.8 20.2 5.34 20.2 6 Z", true), ("M6.4 12 C6.4 12.77 5.77 13.4 5 13.4 C4.23 13.4 3.6 12.77 3.6 12 C3.6 11.23 4.23 10.6 5 10.6 C5.77 10.6 6.4 11.23 6.4 12 Z", true), ("M13.1 12 C13.1 12.61 12.61 13.1 12 13.1 C11.39 13.1 10.9 12.61 10.9 12 C10.9 11.39 11.39 10.9 12 10.9 C12.61 10.9 13.1 11.39 13.1 12 Z", true), ("M19.8 12 C19.8 12.44 19.44 12.8 19 12.8 C18.56 12.8 18.2 12.44 18.2 12 C18.2 11.56 18.56 11.2 19 11.2 C19.44 11.2 19.8 11.56 19.8 12 Z", true), ("M6 18 C6 18.55 5.55 19 5 19 C4.45 19 4 18.55 4 18 C4 17.45 4.45 17 5 17 C5.55 17 6 17.45 6 18 Z", true), ("M12.7 18 C12.7 18.39 12.39 18.7 12 18.7 C11.61 18.7 11.3 18.39 11.3 18 C11.3 17.61 11.61 17.3 12 17.3 C12.39 17.3 12.7 17.61 12.7 18 Z", true), ("M19.45 18 C19.45 18.25 19.25 18.45 19 18.45 C18.75 18.45 18.55 18.25 18.55 18 C18.55 17.75 18.75 17.55 19 17.55 C19.25 17.55 19.45 17.75 19.45 18 Z", true)],
            [("M21 13.5 C21 17.09 16.97 20 12 20 C7.03 20 3 17.09 3 13.5 C3 9.91 7.03 7 12 7 C16.97 7 21 9.91 21 13.5 Z", false), ("M7 11.5 C8 9.8 10 9 12 9", false), ("M18 2.4 Q18.42 4.58 20.6 5 Q18.42 5.42 18 7.6 Q17.58 5.42 15.4 5 Q17.58 4.58 18 2.4 Z", true)]
        ],
        .aging: [
            [("M4 19 C7 19 9 9 15.5 6", false), ("M11.5 4.8 L16 5.7 L14.6 10", false), ("M18.5 12.2 Q18.95 14.55 21.3 15 Q18.95 15.45 18.5 17.8 Q18.05 15.45 15.7 15 Q18.05 14.55 18.5 12.2 Z", true)],
            [("M6.5 3.5 L17.5 3.5 M6.5 20.5 L17.5 20.5 M7.5 3.5 C7.5 9 16.5 9 16.5 12 C16.5 15 7.5 15 7.5 20.5 M16.5 3.5 C16.5 9 7.5 9 7.5 12 C7.5 15 16.5 15 16.5 20.5", false), ("M9.5 19.5 C10 17.5 14 17.5 14.5 19.5 Z", true)],
            [("M3.5 20.5 L20.5 20.5", false), ("M4.5 16.5 L9 12 L12.5 14.5 L19 7.5", false), ("M15 7.2 L19.2 7.2 L19.2 11.4", false), ("M7 3.1 Q7.38 5.12 9.4 5.5 Q7.38 5.88 7 7.9 Q6.62 5.88 4.6 5.5 Q6.62 5.12 7 3.1 Z", true)]
        ],
        .acne: [
            [("M12 3 L19 5.8 L19 11.5 C19 16 15.5 19.5 12 21 C8.5 19.5 5 16 5 11.5 L5 5.8 Z", false), ("M8.5 12 L11 14.5 L15.5 9.5", false)],
            [("M14.5 14 C14.5 17.04 12.04 19.5 9 19.5 C5.96 19.5 3.5 17.04 3.5 14 C3.5 10.96 5.96 8.5 9 8.5 C12.04 8.5 14.5 10.96 14.5 14 Z", false), ("M20 8 C20 9.93 18.43 11.5 16.5 11.5 C14.57 11.5 13 9.93 13 8 C13 6.07 14.57 4.5 16.5 4.5 C18.43 4.5 20 6.07 20 8 Z", false), ("M20 17.5 C20 18.6 19.1 19.5 18 19.5 C16.9 19.5 16 18.6 16 17.5 C16 16.4 16.9 15.5 18 15.5 C19.1 15.5 20 16.4 20 17.5 Z", false), ("M6.5 11.5 C7.2 10.5 8 10 9 9.8", false)],
            [("M5.5 18.5 C3.5 9.5 12 4 19.5 4.5 C20 13 14 20.5 5.5 18.5 Z", false), ("M4 20 L14 10", false), ("M17.5 14.5 L17.5 20.5 M14.5 17.5 L20.5 17.5", false)]
        ],
        .eyes: [
            [("M2.5 12 C5.5 6.5 9 5 12 5 C15 5 18.5 6.5 21.5 12 C18.5 17.5 15 19 12 19 C9 19 5.5 17.5 2.5 12 Z", false), ("M15.3 12 C15.3 13.82 13.82 15.3 12 15.3 C10.18 15.3 8.7 13.82 8.7 12 C8.7 10.18 10.18 8.7 12 8.7 C13.82 8.7 15.3 10.18 15.3 12 Z", true)],
            [("M3 10 C6.5 15 17.5 15 21 10", false), ("M6 13.2 L4.6 15.6 M9.3 14.6 L8.7 17.3 M14.7 14.6 L15.3 17.3 M18 13.2 L19.4 15.6", false)],
            [("M15.5 3.5 C11 4.5 8.5 9 9.5 13.5 C10.5 18 15 20.5 19.5 19.5 C17 22 12.5 22 9 20 C4 17 3 10 6.5 6 C8.8 3.6 12.3 2.8 15.5 3.5 Z", true), ("M17 7.4 Q17.42 9.58 19.6 10 Q17.42 10.42 17 12.6 Q16.58 10.42 14.4 10 Q16.58 9.58 17 7.4 Z", true)]
        ],
        .barrier: [
            [("M12 3 L19 5.8 L19 11.5 C19 16 15.5 19.5 12 21 C8.5 19.5 5 16 5 11.5 L5 5.8 Z", false), ("M12 8 Q12.64 11.36 16 12 Q12.64 12.64 12 16 Q11.36 12.64 8 12 Q11.36 11.36 12 8 Z", true)],
            [("M4.4 4 L10.1 4 Q11.5 4 11.5 5.4 L11.5 7.1 Q11.5 8.5 10.1 8.5 L4.4 8.5 Q3 8.5 3 7.1 L3 5.4 Q3 4 4.4 4 Z", false), ("M13.9 4 L19.6 4 Q21 4 21 5.4 L21 7.1 Q21 8.5 19.6 8.5 L13.9 8.5 Q12.5 8.5 12.5 7.1 L12.5 5.4 Q12.5 4 13.9 4 Z", false), ("M4.4 9.75 L5.6 9.75 Q7 9.75 7 11.15 L7 12.85 Q7 14.25 5.6 14.25 L4.4 14.25 Q3 14.25 3 12.85 L3 11.15 Q3 9.75 4.4 9.75 Z", false), ("M9.4 9.75 L14.6 9.75 Q16 9.75 16 11.15 L16 12.85 Q16 14.25 14.6 14.25 L9.4 14.25 Q8 14.25 8 12.85 L8 11.15 Q8 9.75 9.4 9.75 Z", false), ("M18.4 9.75 L19.6 9.75 Q21 9.75 21 11.15 L21 12.85 Q21 14.25 19.6 14.25 L18.4 14.25 Q17 14.25 17 12.85 L17 11.15 Q17 9.75 18.4 9.75 Z", false), ("M4.4 15.5 L10.1 15.5 Q11.5 15.5 11.5 16.9 L11.5 18.6 Q11.5 20 10.1 20 L4.4 20 Q3 20 3 18.6 L3 16.9 Q3 15.5 4.4 15.5 Z", false), ("M13.9 15.5 L19.6 15.5 Q21 15.5 21 16.9 L21 18.6 Q21 20 19.6 20 L13.9 20 Q12.5 20 12.5 18.6 L12.5 16.9 Q12.5 15.5 13.9 15.5 Z", false)],
            [("M19.36 16.25 L12 20.5 L4.64 16.25 L4.64 7.75 L12 3.5 L19.36 7.75 Z", false), ("M15.46 14 L12 16 L8.54 14 L8.54 10 L12 8 L15.46 10 Z", true)]
        ],
        .maintenance: [
            [("M12 12 C9.5 8 4 8 4 12 C4 16 9.5 16 12 12 C14.5 8 20 8 20 12 C20 16 14.5 16 12 12 Z", false)],
            [("M19.5 10 C18.5 6.3 15.5 4 12 4 C8.6 4 5.8 6.1 4.8 9", false), ("M19.8 5 L19.5 10 L14.8 9.4", false), ("M4.5 14 C5.5 17.7 8.5 20 12 20 C15.4 20 18.2 17.9 19.2 15", false), ("M4.2 19 L4.5 14 L9.2 14.6", false)],
            [("M7 4 L17 4 L17 9 C17 12 14.8 14 12 14 C9.2 14 7 12 7 9 Z", false), ("M7 6 L4.5 6 C4.5 9 5.5 10.5 7.3 10.6 M17 6 L19.5 6 C19.5 9 18.5 10.5 16.7 10.6", false), ("M12 14 L12 17.5 M8 20.5 L16 20.5 L15 17.5 L9 17.5 Z", false)]
        ]
    ]
}

/// A stage's icon, drawn in the current foreground style (a colour or a gradient).
struct StageIcon: View {
    let kind: StageKind
    var size: CGFloat = 24
    var weight: CGFloat = 1.8

    var body: some View {
        Canvas { ctx, sz in
            ctx.scaleBy(x: sz.width / 24, y: sz.height / 24)
            let style = StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round)
            for part in kind.parts {
                let path = Path(svgPath: part.path)
                if part.filled { ctx.fill(path, with: .foreground) } else { ctx.stroke(path, with: .foreground, style: style) }
            }
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

extension Path {
    /// Builds a path from simple SVG path data: absolute M, L, C, Q and Z, numbers separated by spaces.
    init(svgPath data: String) {
        self.init()
        var tokens: [String] = []
        var number = ""
        for ch in data {
            if "MLCQZ".contains(ch) {
                if !number.isEmpty { tokens.append(number); number = "" }
                tokens.append(String(ch))
            } else if ch == " " || ch == "," {
                if !number.isEmpty { tokens.append(number); number = "" }
            } else {
                number.append(ch)
            }
        }
        if !number.isEmpty { tokens.append(number) }

        var i = 0
        var command = "M"
        func next() -> CGFloat {
            defer { i += 1 }
            return i < tokens.count ? CGFloat(Double(tokens[i]) ?? 0) : 0
        }
        func point() -> CGPoint { let x = next(); return CGPoint(x: x, y: next()) }
        while i < tokens.count {
            if "MLCQZ".contains(tokens[i]) {
                command = tokens[i]
                i += 1
                if command == "Z" { closeSubpath(); continue }
            }
            switch command {
            case "M": move(to: point()); command = "L"
            case "L": addLine(to: point())
            case "C":
                let c1 = point(), c2 = point()
                addCurve(to: point(), control1: c1, control2: c2)
            case "Q":
                let c = point()
                addQuadCurve(to: point(), control: c)
            default: i += 1
            }
        }
    }
}
