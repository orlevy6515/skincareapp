import SwiftUI

/// Design tokens from the approved "Dewy" direction:
/// porcelain white, stone surfaces, ink for the one main action, sage only for AI / "fits you".
enum Theme {
    static let porcelain = Color(hex: 0xFAF8F5)   // main background
    static let stone = Color(hex: 0xEFE9E4)       // surfaces
    static let ink = Color(hex: 0x1F1D1C)         // primary action + text
    static let sage = Color(hex: 0xE3E8E1)        // AI and "fits you"
    static let sageText = Color(hex: 0x3F5A48)
    static let sageDeep = Color(hex: 0x4D6B58)
    static let rose = Color(hex: 0xB07A74)        // alerts and cart badge only
    static let muted = Color(hex: 0x8A8580)       // secondary text
    static let faint = Color(hex: 0xB3ADA7)
    static let line = Color(hex: 0xE6E1DC)
    static let track = Color(hex: 0xEBE6E1)
    static let chipBorder = Color(hex: 0xCFC9C3)
    static let card = Color.white
    static let warm = Color(hex: 0xF6F3EF)

    static let radius: CGFloat = 12
    static let hairline: CGFloat = 0.5

    /// Thin display type (the premium feel comes from light weights on big numbers and titles).
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .light) }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

/// Formats a whole-shekel price as "₪189".
func shekels(_ value: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "he_IL")
    return "₪" + (f.string(from: NSNumber(value: value)) ?? "\(value)")
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(.white)
            .background(Capsule().fill(Theme.ink))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .foregroundStyle(Theme.ink)
            .background(Capsule().stroke(Theme.ink, lineWidth: 1))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var dewyPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var dewySecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

// MARK: - Card

struct CardModifier: ViewModifier {
    var padding: CGFloat = 12
    var highlighted = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: Theme.radius).fill(Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius)
                    .stroke(highlighted ? Theme.ink : Theme.line, lineWidth: highlighted ? 1.5 : Theme.hairline)
            )
    }
}

extension View {
    func dewyCard(padding: CGFloat = 12, highlighted: Bool = false) -> some View {
        modifier(CardModifier(padding: padding, highlighted: highlighted))
    }

    /// Small grey caption text.
    func captionStyle() -> some View {
        font(.caption).foregroundStyle(Theme.muted)
    }
}
