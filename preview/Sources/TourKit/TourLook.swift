import AppKit

/// The colours and accessibility settings the note follows: the terminal theme's, live.
public struct TourLook: Equatable, Sendable {
    public var isDark: Bool
    public var background: UInt32
    public var foreground: UInt32
    public var accent: UInt32
    public var reduceMotion: Bool
    public var reduceTransparency: Bool
    public var increaseContrast: Bool

    public init(isDark: Bool, background: UInt32, foreground: UInt32, accent: UInt32,
                reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                reduceTransparency: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency,
                increaseContrast: Bool = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast) {
        self.isDark = isDark
        self.background = background
        self.foreground = foreground
        self.accent = accent
        self.reduceMotion = reduceMotion
        self.reduceTransparency = reduceTransparency
        self.increaseContrast = increaseContrast
    }

    public static let dark = TourLook(isDark: true, background: 0x171717, foreground: 0xE6E6E6, accent: 0x6CC5B0)
    public static let light = TourLook(isDark: false, background: 0xFBFBFD, foreground: 0x1D1D1F, accent: 0x2F7D6D)

    // MARK: derived colours

    var label: NSColor { .tour(foreground).withAlphaComponent(increaseContrast ? 1 : 0.96) }
    var secondary: NSColor { .tour(foreground).withAlphaComponent(increaseContrast ? 0.86 : isDark ? 0.66 : 0.7) }
    var tertiary: NSColor { .tour(foreground).withAlphaComponent(increaseContrast ? 0.7 : isDark ? 0.45 : 0.52) }
    var accentColor: NSColor { .tour(accent) }
    /// What a check is drawn with on the accent.
    var onAccent: NSColor { NSColor.tour(accent).brightness > 0.4 ? NSColor(white: 0.08, alpha: 1) : .white }
    /// The fill when there is no glass (Reduce Transparency, and pictures made without a screen). Light themes are near
    /// white already, so the card is a shade darker than the terminal there, not lighter.
    var solid: NSColor {
        let base = NSColor.tour(background)
        return (isDark ? base.blended(withFraction: 0.08, of: .white) : base.blended(withFraction: 0.06, of: .black)) ?? base
    }
    var rim: NSColor {
        increaseContrast ? NSColor.tour(foreground).withAlphaComponent(0.55) : NSColor(white: isDark ? 1 : 0, alpha: isDark ? 0.16 : 0.1)
    }
    /// The rim of the solid card: a touch firmer in light themes, where the card has no glass edge to show.
    var solidRim: NSColor { increaseContrast || isDark ? rim : NSColor(white: 0, alpha: 0.16) }
    var hoverWash: NSColor { NSColor.tour(foreground).withAlphaComponent(isDark ? 0.1 : 0.07) }
    var keycapFill: NSColor { NSColor.tour(foreground).withAlphaComponent(isDark ? 0.1 : 0.06) }
    var keycapRim: NSColor { NSColor.tour(foreground).withAlphaComponent(increaseContrast ? 0.6 : isDark ? 0.22 : 0.2) }
}

extension NSColor {
    static func tour(_ rgb: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255, blue: CGFloat(rgb & 0xFF) / 255, alpha: alpha)
    }

    /// Relative luminance, 0…1.
    var brightness: CGFloat {
        guard let c = usingColorSpace(.sRGB) else { return 0.5 }
        func lin(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(c.redComponent) + 0.7152 * lin(c.greenComponent) + 0.0722 * lin(c.blueComponent)
    }
}
