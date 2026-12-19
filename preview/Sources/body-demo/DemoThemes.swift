import EngineKit
import PanelKit

/// Four of the design's themes, two dark and two light. The catalogue itself belongs to SettingsKit.
enum DemoThemes {
    struct Theme {
        var engine: EngineTheme
        var panel: PanelTheme
    }

    static let all: [String: Theme] = [
        "wombat": make("Wombat", "#cacaca #171717 #bbbbbb #000000 #ff615a #b1e969 #ebd99c #5da9f6 #e86aff #82fff7 #dedacf #313131 #f58c80 #ddf88f #eee5b2 #a5c7ff #ddaaff #b7fff9 #ffffff", dark: true),
        "tokyo": make("Tokyo Night", "#c0caf5 #1a1b26 #c0caf5 #15161e #f7768e #9ece6a #e0af68 #7aa2f7 #bb9af7 #7dcfff #a9b1d6 #414868 #f7768e #9ece6a #e0af68 #7aa2f7 #bb9af7 #7dcfff #c0caf5", dark: true),
        "gun": make("Gün", "#1d1d1f #fbfbfd #1d1d1f #1d1d1f #c4001a #16702f #7d5200 #0054bd #9229a6 #006a78 #6e6e73 #86868b #c4001a #16702f #7d5200 #0054bd #9229a6 #006a78 #1d1d1f", dark: false),
        "kagit": make("Kâğıt", "#322e28 #f6f1e6 #322e28 #322e28 #a82b25 #44701a #845808 #255a8a #84386f #22696a #7a7365 #8f8778 #a82b25 #44701a #845808 #255a8a #84386f #22696a #322e28", dark: false),
    ]

    /// Foreground, background, cursor, then the sixteen colours.
    private static func make(_ name: String, _ colors: String, dark: Bool) -> Theme {
        let c = colors.split(separator: " ").map(String.init)
        return Theme(
            engine: EngineTheme(name: name, background: String(c[1].dropFirst()), foreground: String(c[0].dropFirst()), cursor: String(c[2].dropFirst()), palette: Array(c[3...])),
            panel: PanelTheme(background: UInt32(c[1].dropFirst(), radix: 16) ?? 0, isDark: dark))
    }
}
