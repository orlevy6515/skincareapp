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
            let highlight = Color.white.opacity(0.35)
            let ink = Theme.ink
            switch shape {
            case .dropper:
                ctx.fill(Path(roundedRect: r(15, 24, 30, 40), cornerRadius: 9 * s), with: .color(color))
                ctx.fill(Path(roundedRect: r(15, 24, 8, 40), cornerRadius: 4 * s), with: .color(highlight))
                ctx.fill(Path(roundedRect: r(22, 12, 16, 13), cornerRadius: 3 * s), with: .color(ink))
                ctx.fill(Path(ellipseIn: r(24, 5, 12, 10)), with: .color(ink))
            case .tube:
                var p = Path()
                p.move(to: CGPoint(x: 18 * s, y: 8 * s))
                p.addLine(to: CGPoint(x: 42 * s, y: 8 * s))
                p.addLine(to: CGPoint(x: 39 * s, y: 54 * s))
                p.addLine(to: CGPoint(x: 21 * s, y: 54 * s))
                p.closeSubpath()
                ctx.fill(p, with: .color(color))
                ctx.fill(Path(roundedRect: r(22, 54, 16, 10), cornerRadius: 2 * s), with: .color(.white))
                ctx.stroke(Path(roundedRect: r(22, 54, 16, 10), cornerRadius: 2 * s), with: .color(.black.opacity(0.08)))
            case .jar:
                ctx.fill(Path(roundedRect: r(10, 30, 40, 32), cornerRadius: 10 * s), with: .color(color))
                ctx.fill(Path(roundedRect: r(12, 22, 36, 11), cornerRadius: 4 * s), with: .color(.white))
                ctx.stroke(Path(roundedRect: r(12, 22, 36, 11), cornerRadius: 4 * s), with: .color(.black.opacity(0.08)))
                ctx.fill(Path(roundedRect: r(12, 34, 8, 24), cornerRadius: 4 * s), with: .color(highlight))
            case .pump:
                ctx.fill(Path(roundedRect: r(14, 26, 32, 38), cornerRadius: 7 * s), with: .color(color))
                ctx.fill(Path(r(24, 16, 12, 11)), with: .color(.white))
                var p = Path()
                p.move(to: CGPoint(x: 26 * s, y: 16 * s))
                p.addLine(to: CGPoint(x: 26 * s, y: 10 * s))
                p.addLine(to: CGPoint(x: 42 * s, y: 10 * s))
                p.addLine(to: CGPoint(x: 42 * s, y: 14 * s))
                ctx.stroke(p, with: .color(ink), lineWidth: 3 * s)
                ctx.fill(Path(roundedRect: r(14, 26, 7, 38), cornerRadius: 3.5 * s), with: .color(highlight))
            case .mask:
                ctx.fill(Path(roundedRect: r(8, 10, 44, 52), cornerRadius: 6 * s), with: .color(color))
                ctx.fill(Path(ellipseIn: r(19, 21, 22, 22)), with: .color(.white.opacity(0.6)))
                ctx.fill(Path(roundedRect: r(8, 10, 44, 7), cornerRadius: 3 * s), with: .color(.white.opacity(0.4)))
            }
        }
        .frame(width: height * 60 / 69, height: height)
        .accessibilityHidden(true)
    }
}

/// Product image tile: the bottle on a soft tinted background.
struct ProductTile: View {
    let product: Product
    var size: CGFloat = 44
    var corner: CGFloat = 10

    var body: some View {
        RoundedRectangle(cornerRadius: corner)
            .fill(product.tint.opacity(0.55))
            .frame(width: size, height: size)
            .overlay {
                AssetPhoto(name: Photos.product(product.id)) {
                    BottleView(shape: product.shape, color: product.tint, height: size * 0.66)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner))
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
