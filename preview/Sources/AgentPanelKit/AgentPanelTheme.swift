import AgentKit
import AppKit
import SwiftUI

/// The colours the dashboard takes from the terminal theme, so it sits in the panel like a pane of text.
public struct AgentPanelTheme: Equatable, Sendable {
    public var background: UInt32
    public var foreground: UInt32
    /// The theme's 16 colours; 1…6 tint the agents and the charts.
    public var ansi: [UInt32]
    public var isDark: Bool
    public var increaseContrast: Bool
    public var reduceTransparency: Bool

    public init(background: UInt32, foreground: UInt32, ansi: [UInt32], isDark: Bool, increaseContrast: Bool = false, reduceTransparency: Bool = false) {
        self.background = background
        self.foreground = foreground
        self.ansi = ansi.count >= 16 ? ansi : ansi + [UInt32](repeating: foreground, count: 16 - ansi.count)
        self.isDark = isDark
        self.increaseContrast = increaseContrast
        self.reduceTransparency = reduceTransparency
    }

    /// The app's default dark theme.
    public static let standard = AgentPanelTheme(
        background: 0x171717, foreground: 0xE8E8E8,
        ansi: [0x1E1E1E, 0xFF6B6B, 0x7BD88F, 0xFFD866, 0x6CB6FF, 0xC792EA, 0x5FD7D7, 0xD0D0D0,
               0x6E6E6E, 0xFF8A8A, 0x9BE5A8, 0xFFE38F, 0x8CC8FF, 0xD8B0F0, 0x87E5E5, 0xFFFFFF],
        isDark: true)
}

/// SwiftUI colours derived from the theme.
struct Palette {
    let theme: AgentPanelTheme

    private func color(_ hex: UInt32, _ alpha: Double = 1) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }

    var ink: Color { color(theme.foreground) }
    var ink2: Color { color(theme.foreground, theme.increaseContrast ? 0.86 : 0.70) }
    var ink3: Color { color(theme.foreground, theme.increaseContrast ? 0.72 : 0.50) }
    var hairline: Color { color(theme.foreground, theme.increaseContrast ? 0.32 : 0.11) }
    var well: Color { color(theme.foreground, theme.increaseContrast ? 0.14 : (theme.isDark ? 0.055 : 0.045)) }
    var chipFill: Color { color(theme.foreground, theme.reduceTransparency ? 0.12 : (theme.isDark ? 0.07 : 0.05)) }
    var background: Color { color(theme.background) }
    /// The chosen choice of a small control, as the lens of the chosen tab.
    var lens: Color { Color(nsColor: theme.lensColor) }

    /// Bright variants on dark themes, normal ones on light themes: readable on the theme's background.
    private func ansi(_ i: Int) -> UInt32 { theme.ansi[theme.isDark ? i + 8 : i] }

    var accent: Color { color(ansi(4)) }
    var live: Color { color(ansi(2)) }

    func tint(_ kind: AgentKind) -> Color {
        switch kind {
        case .claude: color(ansi(3))
        case .codex: color(ansi(2))
        case .opencode: color(ansi(5))
        case .gemini: color(ansi(4))
        case .cursor: color(ansi(6))
        }
    }

    /// Bars of the charts: today in the full accent, the days before softer.
    func barToday(_ tint: Color? = nil) -> Color { tint ?? accent }
    func barPast(_ tint: Color? = nil) -> Color { (tint ?? accent).opacity(theme.increaseContrast ? 0.62 : (theme.isDark ? 0.42 : 0.36)) }
}

/// The same colours for the AppKit parts (the tab strip).
extension AgentPanelTheme {
    func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    var inkColor: NSColor { color(foreground) }
    var ink2Color: NSColor { color(foreground, increaseContrast ? 0.86 : 0.70) }
    var hairlineColor: NSColor { color(foreground, increaseContrast ? 0.32 : 0.11) }
    /// The capsule behind the tabs, as the header's chips were: the glass's body on the theme's ground.
    var capsuleColor: NSColor { color(foreground, reduceTransparency ? 0.12 : (isDark ? 0.07 : 0.05)) }
    /// Under the lens of the chosen tab (the panel's lens: white over dark glass, almost white on light).
    var lensColor: NSColor { isDark ? NSColor(white: 1, alpha: increaseContrast ? 0.26 : (reduceTransparency ? 0.16 : 0.10)) : NSColor(white: 1, alpha: 0.86) }
    var hoverColor: NSColor { color(foreground, isDark ? 0.06 : 0.05) }

    private func ansiHex(_ i: Int) -> UInt32 { ansi[isDark ? i + 8 : i] }
    var accentColor: NSColor { color(ansiHex(4)) }
    var liveColor: NSColor { color(ansiHex(2)) }

    func tintColor(_ kind: AgentKind) -> NSColor {
        switch kind {
        case .claude: color(ansiHex(3))
        case .codex: color(ansiHex(2))
        case .opencode: color(ansiHex(5))
        case .gemini: color(ansiHex(4))
        case .cursor: color(ansiHex(6))
        }
    }
}
