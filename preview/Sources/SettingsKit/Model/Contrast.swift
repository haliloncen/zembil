import Foundation

/// WCAG contrast of the terminal text over the least favourable desktop: white behind a dark theme, black behind a light one.
public enum Contrast {
    /// Below this, text stops being comfortable to read.
    public static let comfortable = 7.0

    public static func luminance(_ rgb: UInt32) -> Double {
        luminance(red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
    }

    static func luminance(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public static func ratio(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

    /// `color`, mixed with as little of `towards` as it takes to reach the contrast.
    public static func lifted(_ color: UInt32, on background: UInt32, towards: UInt32, ratio wanted: Double) -> UInt32 {
        let under = luminance(background)
        for step in 0 ... 20 {
            let mixed = mix(color, towards, Double(step) / 20)
            if ratio(luminance(mixed), under) >= wanted { return mixed }
        }
        return towards
    }

    private static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        [16, 8, 0].reduce(UInt32(0)) { out, shift in
            let x = Double((a >> UInt32(shift)) & 0xFF), y = Double((b >> UInt32(shift)) & 0xFF)
            return out | UInt32((x + (y - x) * t).rounded()) << UInt32(shift)
        }
    }

    /// What the system material shows where the desktop behind it is at its worst, as an sRGB grey. Measured on macOS
    /// 27.3 for a panel with the keyboard: the dark values reproduce the M0 table (docs/m0/panel.md); the light ones are
    /// from docs/v2/settings.md, the glass one moved by the same 7 steps that separate a key panel from another.
    static func underlay(_ backdrop: SettingsBackdrop, isDark: Bool) -> Double? {
        switch (backdrop, isDark) {
        case (.glass, true): 121.0 / 255
        case (.blur, true): 81.0 / 255
        case (.glass, false): 126.0 / 255
        case (.blur, false): 198.0 / 255
        case (.opaque, _): nil
        }
    }

    public static func text(_ palette: TerminalPalette, backdrop: SettingsBackdrop, opacity: Double) -> Double {
        let alpha = backdrop == .opaque ? 1 : opacity
        let under = underlay(backdrop, isDark: palette.isDark) ?? 0
        func mixed(_ shift: UInt32) -> Double { Double((palette.background >> shift) & 0xFF) / 255 * alpha + under * (1 - alpha) }
        return ratio(luminance(palette.foreground), luminance(red: mixed(16), green: mixed(8), blue: mixed(0)))
    }
}
