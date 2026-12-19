import AppKit

/// What the panel takes from the terminal theme: the colour it draws below the text, and whether it is dark.
/// The engine owns the rest of the theme.
public struct PanelTheme: Sendable, Equatable {
    public var background: UInt32
    public var isDark: Bool

    public init(background: UInt32, isDark: Bool) {
        self.background = background
        self.isDark = isDark
    }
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
    let red: NSColor

    static func forDark(_ dark: Bool) -> ChromePalette {
        dark
            ? ChromePalette(
                label: NSColor(white: 1, alpha: 0.95), label2: NSColor(white: 1, alpha: 0.74),
                separator: NSColor(white: 1, alpha: 0.16), lens: NSColor(white: 1, alpha: 0.17),
                fill: NSColor(white: 1, alpha: 0.10), accent: NSColor(hex: 0x0A84FF), orange: NSColor(hex: 0xFFB340), red: NSColor(hex: 0xFF453A))
            : ChromePalette(
                label: NSColor(white: 0, alpha: 0.88), label2: NSColor(white: 0, alpha: 0.66),
                separator: NSColor(white: 0, alpha: 0.14), lens: NSColor(white: 1, alpha: 0.92),
                fill: NSColor(white: 0, alpha: 0.065), accent: NSColor(hex: 0x007AFF), orange: NSColor(hex: 0x9A5200), red: NSColor(hex: 0xD70015))
    }
}
