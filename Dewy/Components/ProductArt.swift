import SwiftUI

/// Placeholder product illustrations until real product photos arrive.
enum BottleShape: String, Codable {
    case dropper, tube, jar, pump, mask
}

struct BottleView: View {
    let shape: BottleShape
    let color: Color
    var height: CGFloat = 46

    var body: some View {
        Canvas { ctx, size in
            let s = size.height / 69
            func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
            }
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            let cap = Color(hex: 0x2A2438)
            let capShine = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [Color(hex: 0x4A4160), cap, Color(hex: 0x15111E)]), startPoint: pt(0, 0), endPoint: pt(60, 0))

            /// Fills a body in its colour, then shades it like a rounded bottle: light on the left, a little dark on the right,
            /// a printed label band, and a thin gloss line.
            func bottle(_ path: Path, label: CGRect?, shine: CGRect) {
                ctx.fill(path, with: .color(color))
                ctx.fill(path, with: .linearGradient(
                    Gradient(stops: [.init(color: .white.opacity(0.35), location: 0), .init(color: .white.opacity(0), location: 0.45),
                                     .init(color: .black.opacity(0.14), location: 1)]),
                    startPoint: CGPoint(x: path.boundingRect.minX, y: 0), endPoint: CGPoint(x: path.boundingRect.maxX, y: 0)))
                if let label {
                    var inside = ctx
                    inside.clip(to: path)
                    inside.fill(Path(roundedRect: label, cornerRadius: 2 * s), with: .color(.white.opacity(0.82)))
                    var lines = Path()
                    lines.move(to: CGPoint(x: label.minX + label.width * 0.2, y: label.minY + label.height * 0.38))
                    lines.addLine(to: CGPoint(x: label.maxX - label.width * 0.2, y: label.minY + label.height * 0.38))
                    lines.move(to: CGPoint(x: label.minX + label.width * 0.3, y: label.minY + label.height * 0.66))
                    lines.addLine(to: CGPoint(x: label.maxX - label.width * 0.3, y: label.minY + label.height * 0.66))
                    inside.stroke(lines, with: .color(cap.opacity(0.45)), style: StrokeStyle(lineWidth: 1.6 * s, lineCap: .round))
                }
                ctx.fill(Path(roundedRect: shine, cornerRadius: shine.width / 2), with: .color(.white.opacity(0.55)))
            }

            switch shape {
            case .dropper:
                bottle(Path(roundedRect: r(15, 24, 30, 40), cornerRadius: 9 * s), label: r(15, 38, 30, 14), shine: r(19, 28, 3, 20))
                ctx.fill(Path(roundedRect: r(22, 13, 16, 12), cornerRadius: 3 * s), with: capShine)
                ctx.fill(Path(ellipseIn: r(23.5, 3, 13, 12)), with: capShine)
                ctx.fill(Path(ellipseIn: r(26, 5, 4, 4)), with: .color(.white.opacity(0.3)))
            case .tube:
                var p = Path()
                p.move(to: pt(16, 6))
                p.addLine(to: pt(44, 6))
                p.addLine(to: pt(40, 54))
                p.addLine(to: pt(20, 54))
                p.closeSubpath()
                bottle(p, label: r(16, 22, 28, 14), shine: r(21, 10, 3, 38))
                ctx.fill(Path(roundedRect: r(15, 4, 30, 4), cornerRadius: 1 * s), with: .color(color.opacity(0.9)))
                ctx.fill(Path(roundedRect: r(21, 54, 18, 11), cornerRadius: 2.5 * s), with: capShine)
            case .jar:
                bottle(Path(roundedRect: r(9, 30, 42, 33), cornerRadius: 11 * s), label: r(9, 40, 42, 12), shine: r(14, 34, 3, 24))
                ctx.fill(Path(roundedRect: r(11, 20, 38, 12), cornerRadius: 4 * s), with: capShine)
                ctx.fill(Path(roundedRect: r(14, 22, 32, 2), cornerRadius: 1 * s), with: .color(.white.opacity(0.25)))
            case .pump:
                bottle(Path(roundedRect: r(13, 26, 34, 38), cornerRadius: 8 * s), label: r(13, 38, 34, 14), shine: r(17, 30, 3, 28))
                ctx.fill(Path(roundedRect: r(22, 17, 16, 10), cornerRadius: 2 * s), with: capShine)
                var nozzle = Path()
                nozzle.move(to: pt(27, 17))
                nozzle.addLine(to: pt(27, 10))
                nozzle.addLine(to: pt(44, 10))
                nozzle.addLine(to: pt(44, 14))
                ctx.stroke(nozzle, with: .color(cap), style: StrokeStyle(lineWidth: 4 * s, lineCap: .round, lineJoin: .round))
            case .mask:
                let sachet = Path(roundedRect: r(8, 8, 44, 54), cornerRadius: 6 * s)
                bottle(sachet, label: nil, shine: r(12, 14, 3, 40))
                ctx.fill(Path(ellipseIn: r(18, 22, 24, 24)), with: .color(.white.opacity(0.65)))
                ctx.fill(Path(ellipseIn: r(24.5, 30, 3, 3)), with: .color(cap.opacity(0.5)))
                ctx.fill(Path(ellipseIn: r(32.5, 30, 3, 3)), with: .color(cap.opacity(0.5)))
                var smile = Path()
                smile.move(to: pt(26, 38)); smile.addQuadCurve(to: pt(34, 38), control: pt(30, 41))
                ctx.stroke(smile, with: .color(cap.opacity(0.5)), style: StrokeStyle(lineWidth: 1.5 * s, lineCap: .round))
                // Zigzag tear edge at the top.
                var edge = Path()
                edge.move(to: pt(8, 12))
                for i in 0...10 { edge.addLine(to: pt(8 + CGFloat(i) * 4.4, i.isMultiple(of: 2) ? 8 : 11)) }
                ctx.stroke(edge, with: .color(.white.opacity(0.5)), lineWidth: 1 * s)
            }
        }
        .frame(width: height * 60 / 69, height: height)
        .shadow(color: .black.opacity(0.15), radius: height * 0.06, y: height * 0.04)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// Product image tile: the bottle on a soft tinted background.
struct ProductTile: View {
    let product: Product
    var size: CGFloat = 44
    var corner: CGFloat = 10

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(LinearGradient(colors: [product.tint.opacity(0.35), product.tint.opacity(0.8)], startPoint: .top, endPoint: .bottom))
            .overlay(
                // A soft spotlight behind the product.
                Circle().fill(RadialGradient(colors: [.white.opacity(0.7), .white.opacity(0)], center: .center, startRadius: 0, endRadius: size * 0.45))
                    .frame(width: size * 0.9).offset(y: -size * 0.08)
            )
            .frame(width: size, height: size)
            .overlay {
                AssetPhoto(name: Photos.product(product.id)) {
                    BottleView(shape: product.shape, color: product.tint, height: size * 0.66)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }
}

/// Neutral face placeholder for avatars and progress photos (no real faces in mock data).
struct FaceAvatar: View {
    let index: Int
    var size: CGFloat = 40
    var ring = false

    private static let palette: [(Color, Color)] = [
        (Color(hex: 0xECCDB7), Color(hex: 0x2B2420)),
        (Color(hex: 0xDDB497), Color(hex: 0x1A1614)),
        (Color(hex: 0xF0D6C4), Color(hex: 0x5E4535)),
        (Color(hex: 0xC99878), Color(hex: 0x231B17)),
        (Color(hex: 0xE8C6AD), Color(hex: 0x7D5A42)),
    ]

    var body: some View {
        AssetPhoto(name: Photos.face(index)) { drawnFace }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                if ring {
                    Circle().stroke(.white, lineWidth: 2)
                    Circle().stroke(Theme.ink, lineWidth: 2).padding(-3)
                }
            }
            .accessibilityHidden(true)
    }

    private var drawnFace: some View {
        let (skin, hair) = Self.palette[abs(index) % Self.palette.count]
        return Canvas { ctx, sz in
            let s = sz.width / 100
            ctx.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(hex: 0xE9E3DD)))
            var shoulders = Path()
            shoulders.move(to: CGPoint(x: 10 * s, y: 100 * s))
            shoulders.addQuadCurve(to: CGPoint(x: 90 * s, y: 100 * s), control: CGPoint(x: 50 * s, y: 40 * s))
            ctx.fill(shoulders, with: .color(Color(hex: 0xCFC6BD)))
            ctx.fill(Path(ellipseIn: CGRect(x: 22 * s, y: 12 * s, width: 56 * s, height: 66 * s)), with: .color(hair))
            ctx.fill(Path(ellipseIn: CGRect(x: 29 * s, y: 23 * s, width: 42 * s, height: 54 * s)), with: .color(skin))
            var fringe = Path()
            fringe.move(to: CGPoint(x: 29 * s, y: 42 * s))
            fringe.addQuadCurve(to: CGPoint(x: 73 * s, y: 40 * s), control: CGPoint(x: 50 * s, y: 8 * s))
            fringe.addQuadCurve(to: CGPoint(x: 29 * s, y: 42 * s), control: CGPoint(x: 50 * s, y: 26 * s))
            ctx.fill(fringe, with: .color(hair))
            var eyes = Path()
            eyes.move(to: CGPoint(x: 41 * s, y: 50 * s)); eyes.addLine(to: CGPoint(x: 47 * s, y: 50 * s))
            eyes.move(to: CGPoint(x: 54 * s, y: 50 * s)); eyes.addLine(to: CGPoint(x: 60 * s, y: 50 * s))
            ctx.stroke(eyes, with: .color(.black.opacity(0.28)), style: StrokeStyle(lineWidth: 1.3 * s, lineCap: .round))
            var smile = Path()
            smile.move(to: CGPoint(x: 46 * s, y: 65 * s))
            smile.addQuadCurve(to: CGPoint(x: 54 * s, y: 65 * s), control: CGPoint(x: 50 * s, y: 67 * s))
            ctx.stroke(smile, with: .color(Color(hex: 0xA5706A).opacity(0.55)), style: StrokeStyle(lineWidth: 1.5 * s, lineCap: .round))
        }
    }
}

/// Square face photo used for before/after and progress photos.
struct FacePhoto: View {
    let index: Int
    var redness = false
    var photoName: String? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AssetPhoto(name: photoName ?? Photos.face(index)) {
                    FaceAvatar(index: index, size: geo.size.width)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipShape(Rectangle())
                if redness {
                    Circle().fill(Color(hex: 0xD98C86).opacity(0.35))
                        .frame(width: geo.size.width * 0.14)
                        .position(x: geo.size.width * 0.37, y: geo.size.height * 0.58)
                    Circle().fill(Color(hex: 0xD98C86).opacity(0.3))
                        .frame(width: geo.size.width * 0.12)
                        .position(x: geo.size.width * 0.63, y: geo.size.height * 0.6)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
    }
}
