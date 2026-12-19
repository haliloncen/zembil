import AppKit
import PanelKit

/// What the card takes from the terminal: its colours and font, so a file looks like the shell beside it.
public struct CardTheme: Equatable, Sendable {
    public var background: UInt32
    public var foreground: UInt32
    public var cursor: UInt32
    /// The 16 ANSI colours as the terminal shows them (after its contrast fix, `TerminalPalette.readable`).
    public var ansi: [UInt32]
    public var isDark: Bool
    public var fontFamily: String
    public var fontSize: CGFloat
    /// Height of a code row.
    public var rowHeight: CGFloat

    public init(background: UInt32, foreground: UInt32, cursor: UInt32, ansi: [UInt32], isDark: Bool,
                // l10n-scan: off (a font's name stays as it is)
                fontFamily: String = "Fira Code", fontSize: CGFloat = 13, rowHeight: CGFloat = 20) {
                // l10n-scan: on
        self.background = background
        self.foreground = foreground
        self.cursor = cursor
        self.ansi = ansi.count == 16 ? ansi : Array((ansi + Array(repeating: foreground, count: 16)).prefix(16))
        self.isDark = isDark
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.rowHeight = rowHeight
    }

    /// Wombat, the app's default, with colour 8 lifted as the terminal lifts it.
    public static let wombat = CardTheme(
        background: 0x171717, foreground: 0xCACACA, cursor: 0xBBBBBB,
        ansi: readable([0x000000, 0xFF615A, 0xB1E969, 0xEBD99C, 0x5DA9F6, 0xE86AFF, 0x82FFF7, 0xDEDACF,
                        0x313131, 0xF58C80, 0xDDF88F, 0xEEE5B2, 0xA5C7FF, 0xDDAAFF, 0xB7FFF9, 0xFFFFFF], on: 0x171717, towards: 0xCACACA),
        isDark: true)

    /// Gün, the first light theme of the catalogue.
    public static let gun = CardTheme(
        background: 0xFBFBFD, foreground: 0x1D1D1F, cursor: 0x1D1D1F,
        ansi: readable([0x1D1D1F, 0xC4001A, 0x16702F, 0x7D5200, 0x0054BD, 0x9229A6, 0x006A78, 0x6E6E73,
                        0x86868B, 0xC4001A, 0x16702F, 0x7D5200, 0x0054BD, 0x9229A6, 0x006A78, 0x1D1D1F], on: 0xFBFBFD, towards: 0x1D1D1F),
        isDark: false)

    /// Colours a reader can see on `background`: each is moved towards `foreground` until it reaches the ratio
    /// (4 for colour 8, which programs use for side notes, 3 for the rest). Colour 0 stays.
    public static func readable(_ ansi: [UInt32], on background: UInt32, towards foreground: UInt32) -> [UInt32] {
        ansi.enumerated().map { i, c in i == 0 ? c : lifted(c, on: background, towards: foreground, ratio: i == 8 ? 4 : 3) }
    }

    static func luminance(_ c: UInt32) -> Double {
        func ch(_ v: UInt32) -> Double {
            let s = Double(v) / 255
            return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * ch((c >> 16) & 0xFF) + 0.7152 * ch((c >> 8) & 0xFF) + 0.0722 * ch(c & 0xFF)
    }

    static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let x = luminance(a), y = luminance(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func ch(_ s: UInt32) -> UInt32 {
            let x = Double((a >> s) & 0xFF), y = Double((b >> s) & 0xFF)
            return UInt32((x + (y - x) * t).rounded()) << s
        }
        return ch(16) | ch(8) | ch(0)
    }

    static func lifted(_ c: UInt32, on background: UInt32, towards foreground: UInt32, ratio want: Double) -> UInt32 {
        guard ratio(c, background) < want else { return c }
        var t = 0.0
        while t < 1, ratio(mix(c, foreground, t), background) < want { t += 0.05 }
        return mix(c, foreground, min(1, t))
    }
}

/// The card's accessibility switches. nil follows the system; set for tests and captures.
@MainActor public enum CardAccessibility {
    public static var reduceMotionOverride: Bool?
    public static var increaseContrastOverride: Bool?
    public static var reduceTransparencyOverride: Bool?

    static var reduceMotion: Bool { reduceMotionOverride ?? ChromeMotion.reducedOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    static var increaseContrast: Bool { increaseContrastOverride ?? ChromeMotion.contrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast }
    static var reduceTransparency: Bool { reduceTransparencyOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency }
}

/// Colours of the glass parts (header, list, capsule) and of the theme parts (body, code), as design B draws them.
@MainActor struct CardStyle {
    let theme: CardTheme
    let dark: Bool
    let contrast: Bool
    let label: NSColor, label2: NSColor, label3: NSColor
    let fill: NSColor, fill2: NSColor, hair: NSColor
    /// The mint of smart marks (#62e6c6; a deep green on light themes).
    let mint: NSColor
    let primaryFill: NSColor, primaryText: NSColor
    let background: NSColor, foreground: NSColor
    let gutter: NSColor
    let targetBand: NSColor
    let shadowAlpha: Float

    init(_ theme: CardTheme) {
        self.theme = theme
        dark = theme.isDark
        contrast = CardAccessibility.increaseContrast
        let ink: CGFloat = dark ? 1 : 0
        label = NSColor(white: ink, alpha: contrast ? 1 : (dark ? 0.95 : 0.88))
        label2 = NSColor(white: ink, alpha: contrast ? 0.9 : (dark ? 0.74 : 0.62))
        label3 = NSColor(white: ink, alpha: contrast ? 0.8 : (dark ? 0.52 : 0.46))
        fill = NSColor(white: ink, alpha: (dark ? 0.10 : 0.06) + (contrast ? 0.08 : 0))
        fill2 = NSColor(white: ink, alpha: (dark ? 0.17 : 0.11) + (contrast ? 0.10 : 0))
        hair = NSColor(white: ink, alpha: contrast ? 0.4 : (dark ? 0.11 : 0.09))
        mint = dark ? NSColor(hex: 0x62E6C6) : NSColor(hex: 0x0A7A63)
        primaryFill = dark ? NSColor(white: 1, alpha: 0.92) : NSColor(white: 0, alpha: 0.84)
        primaryText = dark ? NSColor(hex: 0x111111) : .white
        background = NSColor(hex: theme.background)
        foreground = NSColor(hex: theme.foreground)
        gutter = NSColor(hex: theme.foreground, alpha: contrast ? 0.6 : 0.34)
        targetBand = NSColor(hex: theme.foreground, alpha: dark ? 0.075 : 0.055)
        shadowAlpha = dark ? 0.42 : 0.22
    }

    func ansi(_ i: Int) -> NSColor { NSColor(hex: theme.ansi[max(0, min(15, i))]) }

    /// The theme font at `size`, or the system's monospaced one. Without contextual alternates: Fira Code draws `=>` and
    /// `>=` as arrows through them, and the terminal shows the characters as they are.
    func mono(_ size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        let base = NSFontManager.shared.font(withFamily: theme.fontFamily, traits: [], weight: weight == .regular ? 5 : 8, size: size)
            ?? .monospacedSystemFont(ofSize: size, weight: weight)
        let plain = base.fontDescriptor.addingAttributes([.featureSettings: [
            [NSFontDescriptor.FeatureKey.typeIdentifier: kContextualAlternatesType, .selectorIdentifier: kContextualAlternatesOffSelector],
            [NSFontDescriptor.FeatureKey.typeIdentifier: kLigaturesType, .selectorIdentifier: kCommonLigaturesOffSelector],
        ]])
        return NSFont(descriptor: plain, size: size) ?? base
    }

    var codeFont: NSFont { mono(theme.fontSize) }
}
