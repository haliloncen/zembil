import Foundation

/// The colours of a terminal theme, as 0xRRGGBB.
public struct TerminalPalette: Equatable, Sendable, Identifiable {
    public var id: String
    /// As the theme's makers write it; our own ones have Turkish names.
    public var name: String
    /// What fits under a card, when the name does not.
    public var label: String
    public var isDark: Bool
    public var background: UInt32
    public var foreground: UInt32
    public var cursor: UInt32
    /// The 16 ANSI colours: black, red, green, yellow, blue, magenta, cyan, white, then the bright ones.
    public var ansi: [UInt32]

    public init(id: String, name: String, label: String? = nil, background: UInt32, foreground: UInt32, cursor: UInt32, ansi: [UInt32]) {
        self.id = id
        self.name = name
        self.label = label ?? name
        self.background = background
        self.foreground = foreground
        self.cursor = cursor
        self.ansi = ansi
        isDark = Contrast.luminance(background) <= 0.4
    }

    /// The colours as the terminal shows them: those that could not be read on the background are lifted. Programs write
    /// side notes in "bright black", which is #313131 on #171717 in Wombat. Colour 0 stays, they use it as a background.
    public var readable: [UInt32] {
        ansi.enumerated().map { index, color in
            index == 0 ? color : Contrast.lifted(color, on: background, towards: foreground, ratio: index == 8 ? 4 : 3)
        }
    }

    /// The theme's blue for controls and rings. A few themes have one that hardly leaves their background.
    public var accent: UInt32 { Contrast.lifted(ansi[4], on: background, towards: foreground, ratio: 3) }
}

/// Forty themes. The gallery opens with the twelve of design B; "Daha fazla tema" shows the rest (`more`).
public enum ThemeCatalog {
    public static let defaultID = "wombat"

    /// Design B: eight dark ones, four light ones.
    // Theme names are names: never translated (docs/v2/i18n.md). l10n-scan: off
    public static let featured: [TerminalPalette] = [
        // The colours Tabby starts with: Wombat with a greyer text. They were called "Tabby" here until 2026-12-17.
        theme("wombat", "Wombat", 0xCACACA, 0x171717, 0xBBBBBB,
              [0x000000, 0xFF615A, 0xB1E969, 0xEBD99C, 0x5DA9F6, 0xE86AFF, 0x82FFF7, 0xDEDACF,
               0x313131, 0xF58C80, 0xDDF88F, 0xEEE5B2, 0xA5C7FF, 0xDDAAFF, 0xB7FFF9, 0xFFFFFF]),
        theme("grafit", "Grafit", 0xE3E3E6, 0x1C1C1E, 0xE3E3E6,
              [0x3A3A3C, 0xFF6961, 0x67D17A, 0xF5C85B, 0x6CB0FF, 0xD79BFF, 0x6FD6E0, 0xD1D1D6,
               0x8E8E93, 0xFF8A84, 0x8BE39A, 0xFFD97D, 0x93C5FF, 0xE4B8FF, 0x98E6EE, 0xFFFFFF]),
        theme("nord", "Nord", 0xD8DEE9, 0x2E3440, 0xD8DEE9,
              [0x3B4252, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x88C0D0, 0xE5E9F0,
               0x4C566A, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x8FBCBB, 0xECEFF4]),
        theme("gruvbox", "Gruvbox Dark", 0xEBDBB2, 0x282828, 0xEBDBB2,
              [0x282828, 0xFB4934, 0xB8BB26, 0xFABD2F, 0x83A598, 0xD3869B, 0x8EC07C, 0xA89984,
               0x928374, 0xFB4934, 0xB8BB26, 0xFABD2F, 0x83A598, 0xD3869B, 0x8EC07C, 0xEBDBB2]),
        theme("tokyo", "Tokyo Night", 0xC0CAF5, 0x1A1B26, 0xC0CAF5,
              [0x15161E, 0xF7768E, 0x9ECE6A, 0xE0AF68, 0x7AA2F7, 0xBB9AF7, 0x7DCFFF, 0xA9B1D6,
               0x414868, 0xF7768E, 0x9ECE6A, 0xE0AF68, 0x7AA2F7, 0xBB9AF7, 0x7DCFFF, 0xC0CAF5]),
        theme("mocha", "Catppuccin Mocha", short: "Mocha", 0xCDD6F4, 0x1E1E2E, 0xF5E0DC,
              [0x45475A, 0xF38BA8, 0xA6E3A1, 0xF9E2AF, 0x89B4FA, 0xF5C2E7, 0x94E2D5, 0xBAC2DE,
               0x585B70, 0xF38BA8, 0xA6E3A1, 0xF9E2AF, 0x89B4FA, 0xF5C2E7, 0x94E2D5, 0xFFFFFF]),
        theme("rose", "Rosé Pine", 0xE0DEF4, 0x191724, 0xE0DEF4,
              [0x26233A, 0xEB6F92, 0x8FC1B5, 0xF6C177, 0x9CCFD8, 0xC4A7E7, 0xEBBCBA, 0xE0DEF4,
               0x6E6A86, 0xEB6F92, 0x8FC1B5, 0xF6C177, 0x9CCFD8, 0xC4A7E7, 0xEBBCBA, 0xFFFFFF]),
        theme("dracula", "Dracula", 0xF8F8F2, 0x282A36, 0xF8F8F2,
              [0x21222C, 0xFF5555, 0x50FA7B, 0xF1FA8C, 0xBD93F9, 0xFF79C6, 0x8BE9FD, 0xF8F8F2,
               0x6272A4, 0xFF6E6E, 0x69FF94, 0xFFFFA5, 0xD6ACFF, 0xFF92DF, 0xA4FFFF, 0xFFFFFF]),
        theme("gun", "Gün", 0x1D1D1F, 0xFBFBFD, 0x1D1D1F,
              [0x1D1D1F, 0xC4001A, 0x16702F, 0x7D5200, 0x0054BD, 0x9229A6, 0x006A78, 0x6E6E73,
               0x86868B, 0xC4001A, 0x16702F, 0x7D5200, 0x0054BD, 0x9229A6, 0x006A78, 0x1D1D1F]),
        theme("kagit", "Kâğıt", 0x322E28, 0xF6F1E6, 0x322E28,
              [0x322E28, 0xA82B25, 0x44701A, 0x845808, 0x255A8A, 0x84386F, 0x22696A, 0x7A7365,
               0x8F8778, 0xA82B25, 0x44701A, 0x845808, 0x255A8A, 0x84386F, 0x22696A, 0x322E28]),
        theme("gacik", "Gruvbox Light", 0x3C3836, 0xFBF1C7, 0x3C3836,
              [0x3C3836, 0x9D0006, 0x686000, 0x8A5200, 0x076678, 0x8F3F71, 0x35684C, 0x7C6F64,
               0x928374, 0x9D0006, 0x686000, 0x8A5200, 0x076678, 0x8F3F71, 0x35684C, 0x3C3836]),
        theme("buz", "Buz", 0x1F2A37, 0xEEF3F7, 0x1F2A37,
              [0x1F2A37, 0xB3233A, 0x1F6B45, 0x7C5410, 0x1F5FA8, 0x7D3F9C, 0x0D6A7A, 0x66727F,
               0x7E8A97, 0xB3233A, 0x1F6B45, 0x7C5410, 0x1F5FA8, 0x7D3F9C, 0x0D6A7A, 0x1F2A37]),
    ]
    // l10n-scan: on

    public static let all = featured + more
    public static let dark = all.filter(\.isDark)
    public static let light = all.filter { !$0.isDark }

    /// Themes that were stored under another id.
    private static let renamed = ["tabby": "wombat"]

    /// The theme with this id, or the one it has become.
    public static func find(_ id: String) -> TerminalPalette? {
        let id = renamed[id] ?? id
        return all.first { $0.id == id }
    }

    /// The default theme for an id nobody knows (a stored setting from another version).
    public static func palette(_ id: String) -> TerminalPalette { find(id) ?? all[0] }

    /// What the gallery shows. Closed, it is always eight and four; a chosen theme from further down takes the last place
    /// of its group, so that the choice is in sight.
    public static func shown(all isOpen: Bool, chosen: String) -> (dark: [TerminalPalette], light: [TerminalPalette]) {
        guard !isOpen else { return (dark, light) }
        var first = (dark: featured.filter(\.isDark), light: featured.filter { !$0.isDark })
        let theme = palette(chosen)
        if !featured.contains(where: { $0.id == theme.id }) {
            if theme.isDark { first.dark[first.dark.count - 1] = theme } else { first.light[first.light.count - 1] = theme }
        }
        return first
    }

    static func theme(_ id: String, _ name: String, short: String? = nil, _ foreground: UInt32, _ background: UInt32, _ cursor: UInt32, _ ansi: [UInt32]) -> TerminalPalette {
        TerminalPalette(id: id, name: name, label: short, background: background, foreground: foreground, cursor: cursor, ansi: ansi)
    }
}
