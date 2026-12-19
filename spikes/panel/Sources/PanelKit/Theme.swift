import AppKit

/// Terminal theme colours as sRGB hex (Tabby Default from design B).
public struct TerminalTheme: Sendable {
    public var name: String
    public var foreground: UInt32
    public var background: UInt32
    public var cursor: UInt32
    /// 16 ANSI colours: 0-7 normal, 8-15 bright.
    public var ansi: [UInt32]
    public var isDark: Bool

    public static let tabbyDefault = TerminalTheme(
        name: "Tabby Default",
        foreground: 0xCACACA,
        background: 0x171717,
        cursor: 0xBBBBBB,
        ansi: [0x000000, 0xFF615A, 0xB1E969, 0xEBD99C, 0x5DA9F6, 0xE86AFF, 0x82FFF7, 0xDEDACF,
               0x313131, 0xF58C80, 0xDDF88F, 0xEEE5B2, 0xA5C7FF, 0xDDAAFF, 0xB7FFF9, 0xFFFFFF],
        isDark: true
    )
}

public extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// Label colours on the glass chrome (design B `--label`, `--label2`, `--sep`, `--lens`).
struct ChromePalette {
    let label: NSColor
    let label2: NSColor
    let separator: NSColor
    let lens: NSColor
    let fill: NSColor
    let accent: NSColor
    let orange: NSColor

    static func forDark(_ dark: Bool) -> ChromePalette {
        dark
            ? ChromePalette(
                label: NSColor(white: 1, alpha: 0.95), label2: NSColor(white: 1, alpha: 0.74),
                separator: NSColor(white: 1, alpha: 0.16), lens: NSColor(white: 1, alpha: 0.17),
                fill: NSColor(white: 1, alpha: 0.10), accent: NSColor(hex: 0x0A84FF), orange: NSColor(hex: 0xFFB340))
            : ChromePalette(
                label: NSColor(white: 0, alpha: 0.88), label2: NSColor(white: 0, alpha: 0.66),
                separator: NSColor(white: 0, alpha: 0.14), lens: NSColor(white: 1, alpha: 0.92),
                fill: NSColor(white: 0, alpha: 0.065), accent: NSColor(hex: 0x007AFF), orange: NSColor(hex: 0x9A5200))
    }
}
