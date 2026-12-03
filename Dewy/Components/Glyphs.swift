import SwiftUI
import UIKit

/// Dewy's own icon set, drawn on a 24-point grid with soft round strokes and small filled accents,
/// so the app does not look like every other app built from system icons.
/// Draws in the current foreground style; `accent` paints the small filled details in the brand gradient.
enum Glyph: String, CaseIterable {
    case home, drop, scan, bag, person, sun, moon, sparkle, flask, shield, leaf, flame, star, gift, serum, jar, tube, bell, check, face, heart

    /// The tab bar needs a UIImage, so the glyph is rendered once into a template image.
    @MainActor
    func tabImage(filled: Bool = false) -> UIImage {
        let renderer = ImageRenderer(content: GlyphView(glyph: self, size: 26, weight: filled ? 2.1 : 1.7).foregroundStyle(.black))
        renderer.scale = 3
        return (renderer.uiImage ?? UIImage()).withRenderingMode(.alwaysTemplate)
    }
}

struct GlyphView: View {
    let glyph: Glyph
    var size: CGFloat = 22
    /// Stroke width on the 24-point grid.
    var weight: CGFloat = 1.8
    /// Paint the filled details in the violet-pink gradient instead of the foreground.
    var accent = false

    var body: some View {
        Canvas { ctx, sz in
            let s = sz.width / 24
            ctx.scaleBy(x: s, y: s)
            let style = StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round)
            let fillShading: GraphicsContext.Shading = accent
                ? .linearGradient(Gradient(colors: Theme.accentColors), startPoint: .zero, endPoint: CGPoint(x: 24, y: 24))
                : .foreground
            Self.draw(glyph, in: &ctx, style: style, fill: fillShading)
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static func draw(_ glyph: Glyph, in ctx: inout GraphicsContext, style: StrokeStyle, fill: GraphicsContext.Shading) {
        func stroke(_ build: (inout Path) -> Void) {
            var p = Path(); build(&p); ctx.stroke(p, with: .foreground, style: style)
        }
        func fillPath(_ build: (inout Path) -> Void) {
            var p = Path(); build(&p); ctx.fill(p, with: fill)
        }
        /// Erases a shape from what is already drawn (the canvas is its own transparent layer).
        func cutOut(_ path: Path) {
            var eraser = ctx
            eraser.blendMode = .destinationOut
            eraser.fill(path, with: .color(.black))
        }
        func dropPath(_ p: inout Path, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) {
            p.move(to: pt(x + w / 2, y))
            p.addCurve(to: pt(x + w, y + h * 0.64), control1: pt(x + w * 0.72, y + h * 0.26), control2: pt(x + w, y + h * 0.42))
            p.addCurve(to: pt(x + w / 2, y + h), control1: pt(x + w, y + h * 0.86), control2: pt(x + w * 0.78, y + h))
            p.addCurve(to: pt(x, y + h * 0.64), control1: pt(x + w * 0.22, y + h), control2: pt(x, y + h * 0.86))
            p.addCurve(to: pt(x + w / 2, y), control1: pt(x, y + h * 0.42), control2: pt(x + w * 0.28, y + h * 0.26))
            p.closeSubpath()
        }
        func sparklePath(_ p: inout Path, cx: CGFloat, cy: CGFloat, r: CGFloat) {
            let k = r * 0.16
            p.move(to: pt(cx, cy - r))
            p.addQuadCurve(to: pt(cx + r, cy), control: pt(cx + k, cy - k))
            p.addQuadCurve(to: pt(cx, cy + r), control: pt(cx + k, cy + k))
            p.addQuadCurve(to: pt(cx - r, cy), control: pt(cx - k, cy + k))
            p.addQuadCurve(to: pt(cx, cy - r), control: pt(cx - k, cy - k))
            p.closeSubpath()
        }

        switch glyph {
        case .home:
            stroke { p in
                p.move(to: pt(4.5, 10.5)); p.addLine(to: pt(12, 4)); p.addLine(to: pt(19.5, 10.5))
                p.move(to: pt(6.5, 9.5)); p.addLine(to: pt(6.5, 18))
                p.addQuadCurve(to: pt(8.5, 20), control: pt(6.5, 20)); p.addLine(to: pt(15.5, 20))
                p.addQuadCurve(to: pt(17.5, 18), control: pt(17.5, 20)); p.addLine(to: pt(17.5, 9.5))
            }
            fillPath { dropPath(&$0, x: 10, y: 11.5, w: 4, h: 5.5) }
        case .drop:
            stroke { dropPath(&$0, x: 5.5, y: 3, w: 13, h: 18) }
            stroke { p in p.move(to: pt(9, 14.5)); p.addQuadCurve(to: pt(11.5, 18), control: pt(9, 17.5)) }
            fillPath { sparklePath(&$0, cx: 19, cy: 5, r: 2.4) }
        case .scan:
            stroke { p in
                p.move(to: pt(3.5, 8.5)); p.addLine(to: pt(3.5, 6)); p.addQuadCurve(to: pt(6, 3.5), control: pt(3.5, 3.5)); p.addLine(to: pt(8.5, 3.5))
                p.move(to: pt(15.5, 3.5)); p.addLine(to: pt(18, 3.5)); p.addQuadCurve(to: pt(20.5, 6), control: pt(20.5, 3.5)); p.addLine(to: pt(20.5, 8.5))
                p.move(to: pt(20.5, 15.5)); p.addLine(to: pt(20.5, 18)); p.addQuadCurve(to: pt(18, 20.5), control: pt(20.5, 20.5)); p.addLine(to: pt(15.5, 20.5))
                p.move(to: pt(8.5, 20.5)); p.addLine(to: pt(6, 20.5)); p.addQuadCurve(to: pt(3.5, 18), control: pt(3.5, 20.5)); p.addLine(to: pt(3.5, 15.5))
                p.addEllipse(in: CGRect(x: 8.5, y: 7, width: 7, height: 9.5))
            }
            fillPath { sparklePath(&$0, cx: 17.5, cy: 15.5, r: 2.6) }
        case .bag:
            stroke { p in
                p.addRoundedRect(in: CGRect(x: 4.5, y: 8.5, width: 15, height: 12), cornerSize: CGSize(width: 3.5, height: 3.5))
                p.move(to: pt(8.8, 10.5)); p.addLine(to: pt(8.8, 7.5))
                p.addCurve(to: pt(15.2, 7.5), control1: pt(8.8, 3.2), control2: pt(15.2, 3.2)); p.addLine(to: pt(15.2, 10.5))
            }
            fillPath { $0.addEllipse(in: CGRect(x: 10.6, y: 13, width: 2.8, height: 2.8)) }
        case .person:
            stroke { p in
                p.addEllipse(in: CGRect(x: 8.2, y: 4, width: 7.6, height: 7.6))
                p.move(to: pt(4.5, 20.5)); p.addCurve(to: pt(19.5, 20.5), control1: pt(5.2, 14.2), control2: pt(18.8, 14.2))
            }
            fillPath { sparklePath(&$0, cx: 18.5, cy: 5.5, r: 2.2) }
        case .sun:
            stroke { p in
                p.addEllipse(in: CGRect(x: 7.5, y: 7.5, width: 9, height: 9))
                for i in 0..<8 {
                    let a = Double(i) * .pi / 4
                    p.move(to: pt(12 + 6.8 * cos(a), 12 + 6.8 * sin(a)))
                    p.addLine(to: pt(12 + 9 * cos(a), 12 + 9 * sin(a)))
                }
            }
        case .moon:
            ctx.fill(Path(ellipseIn: CGRect(x: 4, y: 4, width: 16, height: 16)), with: fill)
            cutOut(Path(ellipseIn: CGRect(x: 9, y: 1.5, width: 14, height: 14)))
            fillPath { sparklePath(&$0, cx: 18.5, cy: 15.5, r: 2) }
        case .sparkle:
            fillPath { sparklePath(&$0, cx: 11, cy: 13, r: 8.5) }
            fillPath { sparklePath(&$0, cx: 19, cy: 5, r: 3) }
        case .flask:
            stroke { p in
                p.move(to: pt(9, 3.5)); p.addLine(to: pt(15, 3.5))
                p.move(to: pt(10.2, 3.5)); p.addLine(to: pt(10.2, 9.2)); p.addLine(to: pt(5.2, 18))
                p.addQuadCurve(to: pt(7, 20.5), control: pt(4.5, 20.5)); p.addLine(to: pt(17, 20.5))
                p.addQuadCurve(to: pt(18.8, 18), control: pt(19.5, 20.5)); p.addLine(to: pt(13.8, 9.2)); p.addLine(to: pt(13.8, 3.5))
            }
            fillPath { p in
                p.move(to: pt(7.4, 14.5)); p.addLine(to: pt(16.6, 14.5)); p.addLine(to: pt(18.2, 17.6))
                p.addQuadCurve(to: pt(16.8, 19.4), control: pt(18.6, 19.4)); p.addLine(to: pt(7.2, 19.4))
                p.addQuadCurve(to: pt(5.8, 17.6), control: pt(5.4, 19.4)); p.closeSubpath()
            }
        case .shield:
            stroke { p in
                p.move(to: pt(12, 3)); p.addLine(to: pt(19, 5.8)); p.addLine(to: pt(19, 11.5))
                p.addCurve(to: pt(12, 21), control1: pt(19, 16), control2: pt(15.5, 19.5))
                p.addCurve(to: pt(5, 11.5), control1: pt(8.5, 19.5), control2: pt(5, 16))
                p.addLine(to: pt(5, 5.8)); p.closeSubpath()
            }
            fillPath { sparklePath(&$0, cx: 12, cy: 12, r: 4) }
        case .leaf:
            stroke { p in
                p.move(to: pt(5.5, 18.5)); p.addCurve(to: pt(19.5, 4.5), control1: pt(3.5, 9.5), control2: pt(12, 4))
                p.addCurve(to: pt(5.5, 18.5), control1: pt(20, 13), control2: pt(14, 20.5))
                p.move(to: pt(4, 20)); p.addLine(to: pt(14, 10))
            }
        case .flame:
            fillPath { p in
                p.move(to: pt(12, 21.5))
                p.addCurve(to: pt(5.2, 14.2), control1: pt(8, 21.5), control2: pt(5.2, 18.4))
                p.addCurve(to: pt(11.5, 2.5), control1: pt(5.2, 9), control2: pt(10.8, 7.2))
                p.addCurve(to: pt(18.8, 14.2), control1: pt(14, 7), control2: pt(18.8, 9.4))
                p.addCurve(to: pt(12, 21.5), control1: pt(18.8, 18.4), control2: pt(16, 21.5))
                p.closeSubpath()
            }
            var inner = Path()
            dropPath(&inner, x: 9.2, y: 12, w: 5.6, h: 7.4)
            cutOut(inner)
        case .star:
            fillPath { p in
                for i in 0..<10 {
                    let r: CGFloat = i.isMultiple(of: 2) ? 9.5 : 4.2
                    let a = -Double.pi / 2 + Double(i) * .pi / 5
                    let point = pt(12 + r * cos(a), 12.6 + r * sin(a))
                    if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
                }
                p.closeSubpath()
            }
        case .gift:
            stroke { p in
                p.addRoundedRect(in: CGRect(x: 5, y: 11, width: 14, height: 9.5), cornerSize: CGSize(width: 2, height: 2))
                p.addRoundedRect(in: CGRect(x: 3.5, y: 7.5, width: 17, height: 3.5), cornerSize: CGSize(width: 1.5, height: 1.5))
                p.move(to: pt(12, 7.5)); p.addLine(to: pt(12, 20.5))
                p.move(to: pt(12, 7.5)); p.addCurve(to: pt(7.5, 4.5), control1: pt(10, 4), control2: pt(7.5, 3))
                p.addCurve(to: pt(12, 7.5), control1: pt(7.5, 6.5), control2: pt(10, 7.5))
                p.move(to: pt(12, 7.5)); p.addCurve(to: pt(16.5, 4.5), control1: pt(14, 4), control2: pt(16.5, 3))
                p.addCurve(to: pt(12, 7.5), control1: pt(16.5, 6.5), control2: pt(14, 7.5))
            }
        case .serum:
            stroke { p in
                p.addRoundedRect(in: CGRect(x: 7, y: 10, width: 10, height: 11), cornerSize: CGSize(width: 3, height: 3))
                p.addRoundedRect(in: CGRect(x: 9.8, y: 7, width: 4.4, height: 3), cornerSize: CGSize(width: 0.8, height: 0.8))
                p.addEllipse(in: CGRect(x: 9.5, y: 2.5, width: 5, height: 4.5))
            }
            fillPath { dropPath(&$0, x: 10.3, y: 13, w: 3.4, h: 5) }
        case .jar:
            stroke { p in
                p.addRoundedRect(in: CGRect(x: 5, y: 5.5, width: 14, height: 4), cornerSize: CGSize(width: 1.5, height: 1.5))
                p.addRoundedRect(in: CGRect(x: 4, y: 9.5, width: 16, height: 11), cornerSize: CGSize(width: 3.5, height: 3.5))
            }
            fillPath { sparklePath(&$0, cx: 12, cy: 15, r: 3) }
        case .tube:
            stroke { p in
                p.move(to: pt(7, 3.5)); p.addLine(to: pt(17, 3.5)); p.addLine(to: pt(15.5, 16.5)); p.addLine(to: pt(8.5, 16.5)); p.closeSubpath()
                p.addRoundedRect(in: CGRect(x: 9.5, y: 16.5, width: 5, height: 4), cornerSize: CGSize(width: 1, height: 1))
                p.move(to: pt(7.6, 6.5)); p.addLine(to: pt(16.4, 6.5))
            }
            fillPath { $0.addEllipse(in: CGRect(x: 10.5, y: 9.5, width: 3, height: 3)) }
        case .bell:
            stroke { p in
                p.move(to: pt(6, 16.5)); p.addLine(to: pt(6, 11)); p.addCurve(to: pt(18, 11), control1: pt(6, 3.5), control2: pt(18, 3.5))
                p.addLine(to: pt(18, 16.5)); p.move(to: pt(4.5, 16.5)); p.addLine(to: pt(19.5, 16.5))
            }
            fillPath { $0.addEllipse(in: CGRect(x: 10, y: 18, width: 4, height: 3.5)) }
        case .check:
            stroke { p in p.move(to: pt(5, 12.5)); p.addLine(to: pt(10, 17.5)); p.addLine(to: pt(19, 7)) }
        case .face:
            stroke { p in
                p.addEllipse(in: CGRect(x: 5, y: 3.5, width: 14, height: 17))
                p.move(to: pt(9, 10.5)); p.addLine(to: pt(9.5, 10.5))
                p.move(to: pt(14.5, 10.5)); p.addLine(to: pt(15, 10.5))
                p.move(to: pt(9.5, 15)); p.addQuadCurve(to: pt(14.5, 15), control: pt(12, 17))
            }
            fillPath { sparklePath(&$0, cx: 19.5, cy: 4.5, r: 2.4) }
        case .heart:
            fillPath { p in
                p.move(to: pt(12, 20))
                p.addCurve(to: pt(3.5, 9.5), control1: pt(6, 16), control2: pt(3.5, 12.5))
                p.addCurve(to: pt(12, 6.5), control1: pt(3.5, 5), control2: pt(9.5, 3.5))
                p.addCurve(to: pt(20.5, 9.5), control1: pt(14.5, 3.5), control2: pt(20.5, 5))
                p.addCurve(to: pt(12, 20), control1: pt(20.5, 12.5), control2: pt(18, 16))
                p.closeSubpath()
            }
        }
    }
}

/// A glyph in a soft tinted circle, for list rows and feature bullets.
struct GlyphBadge: View {
    let glyph: Glyph
    var size: CGFloat = 40
    var filled = false

    var body: some View {
        ZStack {
            Circle().fill(filled ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Theme.sage))
            GlyphView(glyph: glyph, size: size * 0.55, accent: !filled)
                .foregroundStyle(filled ? Color.white : Theme.sageText)
        }
        .frame(width: size, height: size)
    }
}
