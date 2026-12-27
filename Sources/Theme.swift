import SwiftUI

/// LahLah Ember, the look the LahLah apps share: warm paper, white cards, dark ink and one ember accent,
/// with a warm dark version. Change the look here, not inline.
enum Theme {
    // Surfaces
    static let background = dynamic(0xF3F1EB, 0x1C1B19)
    static let card       = dynamic(0xFFFFFF, 0x2D2B28)
    static let hairline   = dynamic(0xE4E0D6, 0x45423D)
    static let selected   = dynamic(0xFBE3D7, 0x5A3420)

    // Text
    static let ink        = dynamic(0x1C1B19, 0xF3F1EB)
    static let mutedInk   = dynamic(0x6B6961, 0xB3AFA5)

    /// The brand ember, for fills, with `onEmber` on top. The same in light and dark.
    static let ember      = Color(hex: 0xE8743B)
    static let onEmber    = Color(hex: 0x1C1B19)
    /// Ember for text, icons and controls: deeper in light, so it stays readable when small.
    static let accent     = dynamic(0xB24A18, 0xF2935F)

    private static func dynamic(_ light: UInt, _ dark: UInt) -> Color {
        Color(uiColor: UIColor { UIColor(Color(hex: $0.userInterfaceStyle == .dark ? dark : light)) })
    }
}

// MARK: - Appearance (Light / Dark / System)

/// The theme chosen on the About tab. Light unless the user picks another.
enum Appearance: String, CaseIterable, Identifiable {
    case light = "Light", dark = "Dark", system = "System"

    static let storageKey = "pref.appearance"
    var id: Self { self }

    var style: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: .unspecified
        }
    }
}

/// Sets the theme on the window, so covers follow it and going back to System takes effect at once.
struct WindowAppearance: UIViewRepresentable {
    let appearance: Appearance

    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ view: Probe, context: Context) { view.style = appearance.style }

    final class Probe: UIView {
        var style: UIUserInterfaceStyle = .light { didSet { window?.overrideUserInterfaceStyle = style } }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            window?.overrideUserInterfaceStyle = style
        }
    }
}

// MARK: - Shared surfaces

extension View {
    /// White card with a hairline edge, used for every panel.
    func appCard(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.hairline, lineWidth: 1))
    }

    /// Keeps content a comfortable width and centred on iPad. No effect on iPhone.
    func readableWidth(_ width: CGFloat = 640) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}

/// The one filled button style: ember with dark ink.
struct EmberButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.onEmber)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.ember, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}
