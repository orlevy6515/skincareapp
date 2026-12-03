import SwiftUI
import CoreText

/// Design tokens. Direction: bold and glowing ("dewy" skin after dark too):
/// a violet-to-pink accent for the main action and moments of delight, soft gradient light behind every
/// screen, white cards that float on a faint violet shadow, and big black Hebrew headlines.
/// Every token has a night version: the evening routine turns the whole app to a deep indigo night.
/// Token names are kept from the first version so every screen picks up the new look.
enum Theme {
    static let porcelain = Color(light: 0xFAF8FF, dark: 0x0D0B1C)   // main background
    static let stone = Color(light: 0xEFECF8, dark: 0x262241)       // raised surfaces, second buttons
    static let ink = Color(light: 0x16131F, dark: 0xF4F1FF)         // text and dark accents
    static let onInk = Color(light: 0xFFFFFF, dark: 0x16131F)       // text on an ink fill
    static let iris = Color(light: 0x6A3DFF, dark: 0x9D80FF)        // the one main action
    static let pink = Color(light: 0xFF4F9A, dark: 0xFF73B0)        // the other end of the accent
    static let sage = Color(light: 0xEEE8FF, dark: 0x2B2452)        // AI and "fits you" (lavender)
    static let sageText = Color(light: 0x4F2BD9, dark: 0xC9BBFF)
    static let sageDeep = Color(light: 0x6A3DFF, dark: 0x9D80FF)
    static let rose = Color(light: 0xE2457F, dark: 0xFF7AA8)        // alerts and cart badge only
    static let muted = Color(light: 0x85839A, dark: 0x9C98BA)       // secondary text
    static let faint = Color(light: 0xBAB7CB, dark: 0x5E5A7E)
    static let line = Color(light: 0xE9E5F5, dark: 0x2F2A4D)
    static let track = Color(light: 0xE8E4F4, dark: 0x2D2849)
    static let chipBorder = Color(light: 0xD5D1E6, dark: 0x433E66)
    static let card = Color(light: 0xF4F1FC, dark: 0x1D1935)        // quiet filled panels
    static let warm = Color(light: 0xF6F3FF, dark: 0x1A1630)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1F1B3A)     // floating cards and fields
    static let shadow = Color(light: 0x5A3BD6, dark: 0x000000)      // card shadow tint
    static let success = Color(light: 0x1FB57A, dark: 0x4FE0A6)

    /// The bold accent: violet into magenta into pink.
    static let accentColors: [Color] = [Color(hex: 0x6A3DFF), Color(hex: 0xB43CF2), Color(hex: 0xFF4F9A)]
    static var accentGradient: LinearGradient {
        LinearGradient(colors: accentColors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var accentText: LinearGradient {
        LinearGradient(colors: [iris, Color(hex: 0xB43CF2), pink], startPoint: .leading, endPoint: .trailing)
    }

    /// Aurora gradient colours: violet, iris, orchid, pink and a peach mist.
    static let aurora: [Color] = [Color(hex: 0x6A3DFF), Color(hex: 0x8F5CFF), Color(hex: 0xC25BF0), Color(hex: 0xFF7DB8), Color(hex: 0xFFC2D6)]
    static var auroraText: LinearGradient { accentText }

    static let radius: CGFloat = 22
    static let hairline: CGFloat = 0.5

    /// Magazine headlines: Heebo Black, tight and big.
    static func display(_ size: CGFloat) -> Font { .custom("Heebo-Black", size: size) }
    /// Section titles: Heebo ExtraBold.
    static func headline(_ size: CGFloat) -> Font { .custom("Heebo-ExtraBold", size: size) }
}

// MARK: - Type

/// Rubik for body text (rounded, modern, full Hebrew support) and Heebo Black / ExtraBold for headlines.
/// Both SIL Open Font License, bundled in Resources/Fonts.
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
        case .medium, .semibold: "Rubik-Medium"
        case .bold: "Rubik-SemiBold"
        case .heavy, .black: "Rubik-Bold"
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

}

extension Color {
    /// A colour with a day and a night version, following the app's colour scheme.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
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

/// Big pill in the violet-pink gradient with a soft glow. Quiet grey when disabled (never just faded),
/// with a springy press and a light tap.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dewy(16, .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .foregroundStyle(isEnabled ? .white : Theme.faint)
            .background {
                if isEnabled {
                    Capsule().fill(Theme.accentGradient)
                        .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 1))
                        .shadow(color: Theme.accentColors[1].opacity(configuration.isPressed ? 0.2 : 0.38), radius: 14, y: 7)
                } else {
                    Capsule().fill(Theme.stone)
                }
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed }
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
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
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
            .foregroundStyle(prominent ? Color(hex: 0x16131F) : .white)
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
            .background(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .fill(highlighted ? Theme.sage : Theme.surface)
                    .shadow(color: Theme.shadow.opacity(0.08), radius: 16, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .stroke(highlighted ? Theme.iris : Theme.line, lineWidth: highlighted ? 1.4 : Theme.hairline)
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
