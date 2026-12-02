import SwiftUI
import CoreText

/// Design tokens. Direction: calm, airy and glowing ("dewy" skin):
/// white space, soft grey cards without borders, an iridescent aurora gradient for moments of delight,
/// one iris accent for the main action, and lavender only for AI and "fits you".
/// Token names are kept from the first version so every screen picks up the new look.
enum Theme {
    static let porcelain = Color(hex: 0xFBFBFD)   // main background
    static let stone = Color(hex: 0xEFEEF5)       // raised surfaces
    static let ink = Color(hex: 0x17161D)         // text and dark accents
    static let iris = Color(hex: 0x5B55E6)        // the one main action
    static let sage = Color(hex: 0xEDEBFF)        // AI and "fits you" (lavender)
    static let sageText = Color(hex: 0x4842C4)
    static let sageDeep = Color(hex: 0x5B55E6)
    static let rose = Color(hex: 0xD0668A)        // alerts and cart badge only
    static let muted = Color(hex: 0x8C8B98)       // secondary text
    static let faint = Color(hex: 0xBAB9C6)
    static let line = Color(hex: 0xE8E7EF)
    static let track = Color(hex: 0xE7E6EF)
    static let chipBorder = Color(hex: 0xD5D4DF)
    static let card = Color(hex: 0xF3F3F8)        // cards are filled, not outlined
    static let warm = Color(hex: 0xF5F4FA)

    /// Aurora gradient colours: periwinkle, iris blue, lavender, lilac and a pink mist.
    static let aurora: [Color] = [Color(hex: 0x6F8FF4), Color(hex: 0x8C83F2), Color(hex: 0xB79BF4), Color(hex: 0xE1C3F6), Color(hex: 0xF5D9EE)]
    static var auroraText: LinearGradient {
        LinearGradient(colors: [Color(hex: 0x6F8FF4), Color(hex: 0xA58BF2), Color(hex: 0xD99BD8)], startPoint: .leading, endPoint: .trailing)
    }

    static let radius: CGFloat = 20
    static let hairline: CGFloat = 0.5

    /// Large titles: regular weight, slightly tight, lots of air around them.
    static func display(_ size: CGFloat) -> Font { .dewy(size, .regular) }
}

// MARK: - Type

/// Rubik for everything (rounded, modern, full Hebrew support) and Pacifico, a connected script, only for the "dewy" wordmark.
/// Both are SIL Open Font License fonts bundled in Resources/Fonts.
enum DewyFonts {
    static func register() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func name(_ weight: Font.Weight) -> String {
        switch weight {
        case .ultraLight, .thin, .light: "Rubik-Light"
        case .medium: "Rubik-Medium"
        case .semibold: "Rubik-SemiBold"
        case .bold, .heavy, .black: "Rubik-Bold"
        default: "Rubik-Regular"
        }
    }

    static func uiFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> UIFont {
        UIFont(name: name(weight), size: size) ?? .systemFont(ofSize: size)
    }
}

extension Font {
    static func dewy(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom(DewyFonts.name(weight), size: size)
    }

    /// The connected-script wordmark.
    static func wordmark(_ size: CGFloat) -> Font { .custom("Pacifico-Regular", size: size) }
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

/// Big pill. Iris when active, quiet grey when disabled (never just faded), with a soft press.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dewy(16, .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .foregroundStyle(isEnabled ? .white : Theme.faint)
            .background(Capsule().fill(isEnabled ? Theme.iris : Theme.stone))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Grey pill for second choices.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dewy(16, .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(Theme.ink)
            .background(Capsule().fill(Theme.stone))
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// White frosted pill, for use on top of the aurora gradient.
struct GlassButtonStyle: ButtonStyle {
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dewy(16, .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .foregroundStyle(prominent ? Theme.ink : .white)
            .background(Capsule().fill(.white.opacity(prominent ? 0.92 : 0.22)))
            .overlay(Capsule().stroke(.white.opacity(prominent ? 0 : 0.35), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var dewyPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var dewySecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension ButtonStyle where Self == GlassButtonStyle {
    static var dewyGlass: GlassButtonStyle { GlassButtonStyle() }
    static var dewyGhost: GlassButtonStyle { GlassButtonStyle(prominent: false) }
}

// MARK: - Card

struct CardModifier: ViewModifier {
    var padding: CGFloat = 12
    var highlighted = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous).fill(highlighted ? Theme.sage : Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .stroke(Theme.iris, lineWidth: highlighted ? 1.2 : 0)
            )
            .animation(.easeOut(duration: 0.18), value: highlighted)
    }
}

extension View {
    func dewyCard(padding: CGFloat = 12, highlighted: Bool = false) -> some View {
        modifier(CardModifier(padding: padding, highlighted: highlighted))
    }

    /// Small grey caption text.
    func captionStyle() -> some View {
        font(.dewy(12)).foregroundStyle(Theme.muted)
    }
}
