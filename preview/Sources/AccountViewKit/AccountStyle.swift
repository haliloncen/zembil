import AccountKit
import AppKit
import LocaleKit

/// The colours the views take from the app: the terminal theme's background, text and accent, or the settings window's.
public struct AccountTheme: Equatable, Sendable {
    /// Where the cards stand. In the settings window (feat/acct-settings) they sit beside the window's own cards (the
    /// auto-switch card): as round (16 pt), as bright over the wash, with a lighter drop. Only the style reads it; the
    /// cards are the same views.
    public enum Surface: Sendable { case panel, settingsWindow }

    public var isDark: Bool
    /// 0xRRGGBB
    public var accent: UInt32
    public var background: UInt32
    public var surface: Surface

    public init(isDark: Bool, accent: UInt32, background: UInt32, surface: Surface = .panel) {
        self.isDark = isDark
        self.accent = accent
        self.background = background
        self.surface = surface
    }

    public static let dark = AccountTheme(isDark: true, accent: 0x6CB6FF, background: 0x171717)
    public static let light = AccountTheme(isDark: false, accent: 0x2F6FDB, background: 0xF7F7F5)
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// The system's accessibility display settings that change how the views draw.
struct DisplayOptions: Equatable, Sendable {
    var contrast = false
    var transparency = false
    var motion = false

    @MainActor static func system() -> DisplayOptions {
        let ws = NSWorkspace.shared
        return DisplayOptions(contrast: ws.accessibilityDisplayShouldIncreaseContrast, transparency: ws.accessibilityDisplayShouldReduceTransparency,
                              motion: ws.accessibilityDisplayShouldReduceMotion)
    }

    /// Fixed values where given, the system's elsewhere.
    func overriding(contrast c: Bool?, transparency t: Bool?, motion m: Bool?) -> DisplayOptions {
        DisplayOptions(contrast: c ?? contrast, transparency: t ?? transparency, motion: m ?? motion)
    }
}

/// Colours and type for one theme and the accessibility settings, in the language of design B: raised glass, a rim
/// lit from the top left, quiet labels.
@MainActor
struct AccountStyle {
    var theme: AccountTheme
    var increasedContrast: Bool
    var reducedTransparency: Bool
    var reducedMotion: Bool

    init(theme: AccountTheme, increasedContrast: Bool? = nil, reducedTransparency: Bool? = nil, reducedMotion: Bool? = nil) {
        let system = (increasedContrast == nil || reducedTransparency == nil || reducedMotion == nil) ? DisplayOptions.system() : DisplayOptions()
        self.theme = theme
        self.increasedContrast = increasedContrast ?? system.contrast
        self.reducedTransparency = reducedTransparency ?? system.transparency
        self.reducedMotion = reducedMotion ?? system.motion
    }

    init(theme: AccountTheme, options: DisplayOptions) {
        self.init(theme: theme, increasedContrast: options.contrast, reducedTransparency: options.transparency, reducedMotion: options.motion)
    }

    var dark: Bool { theme.isDark }
    private var ink: CGFloat { dark ? 1 : 0 }
    var label: NSColor { NSColor(white: ink, alpha: dark ? 0.94 : 0.88) }
    var label2: NSColor { NSColor(white: ink, alpha: dark ? (increasedContrast ? 0.9 : 0.68) : (increasedContrast ? 0.82 : 0.6)) }
    var label3: NSColor { NSColor(white: ink, alpha: dark ? (increasedContrast ? 0.78 : 0.48) : (increasedContrast ? 0.7 : 0.46)) }
    var hairline: NSColor { NSColor(white: ink, alpha: increasedContrast ? 0.5 : (dark ? 0.12 : 0.1)) }
    var accent: NSColor { NSColor(hex: theme.accent) }

    /// In the settings window as its own cards stand on its wash (SettingsKit's `Look.raised`: white 9 % dark, 55 % light).
    private var inWindow: Bool { theme.surface == .settingsWindow }
    /// The card's corner: the settings window's cards are 16 pt round.
    var cardRadius: CGFloat { inWindow ? 16 : 14 }

    var card: NSColor {
        if reducedTransparency { return dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.985, alpha: 1) }
        return dark ? NSColor(white: 1, alpha: inWindow ? 0.09 : 0.06) : NSColor(white: 1, alpha: 0.55)
    }
    var cardHover: NSColor {
        if reducedTransparency { return dark ? NSColor(white: 0.19, alpha: 1) : NSColor(white: 1, alpha: 1) }
        return dark ? NSColor(white: 1, alpha: inWindow ? 0.12 : 0.085) : NSColor(white: 1, alpha: 0.72)
    }
    /// The card's edge. Plain borders and gradients only (no masks), so pictures drawn without a screen match it.
    var rim: NSColor {
        if increasedContrast { return NSColor(white: ink, alpha: 0.55) }
        return dark ? NSColor(white: 1, alpha: 0.13) : NSColor(white: 0, alpha: 0.09)
    }
    var activeRim: NSColor { increasedContrast ? accent : accent.withAlphaComponent(0.7) }
    /// Light from above on the glass.
    var sheen: [CGColor] {
        if increasedContrast || reducedTransparency { return [NSColor.clear.cgColor, NSColor.clear.cgColor] }
        return [NSColor(white: 1, alpha: dark ? 0.07 : 0.45).cgColor, NSColor(white: 1, alpha: 0).cgColor]
    }
    /// The settings window's own cards have no drop at all; a lighter one keeps the account cards' lift on hover.
    var shadow: NSColor { NSColor(white: 0, alpha: dark ? (inWindow ? 0.18 : 0.3) : (inWindow ? 0.05 : 0.08)) }
    var activeGlow: NSColor { accent.withAlphaComponent(dark ? 0.16 : 0.1) }

    var track: NSColor { NSColor(white: ink, alpha: dark ? (increasedContrast ? 0.24 : 0.1) : (increasedContrast ? 0.2 : 0.08)) }

    /// The bar's colour by how close it is to its line: the accent while there is room, amber near it, coral at it.
    func fill(percent: Double, line: Double) -> NSColor {
        if percent >= line { return dark ? NSColor(hex: 0xFF7A6B) : NSColor(hex: 0xD8483A) }
        if percent >= line - 15 { return dark ? NSColor(hex: 0xF2B35B) : NSColor(hex: 0xC27C12) }
        return accent
    }

    /// A calm tone per account for its monogram, stable across launches.
    func tone(for id: AccountID) -> NSColor {
        let tones: [UInt32] = dark ? [0x8FB8FF, 0x9ED9B5, 0xF2C38B, 0xD6A6F0, 0x8ED6D9, 0xF0A6B4] : [0x3B6FC9, 0x2E8A5A, 0xB36F1C, 0x8A4FB0, 0x23878B, 0xB84A62]
        var h: UInt32 = 2166136261
        for b in id.raw.utf8 { h = (h ^ UInt32(b)) &* 16777619 }
        return NSColor(hex: tones[Int(h % UInt32(tones.count))])
    }

    var warning: NSColor { dark ? NSColor(hex: 0xF2B35B) : NSColor(hex: 0xA8650C) }
    /// A window at its limit, as words and marks (the chips' full tone).
    var coral: NSColor { dark ? NSColor(hex: 0xFF7A6B) : NSColor(hex: 0xC23A2C) }

    // MARK: type

    static let title = NSFont.systemFont(ofSize: 13, weight: .semibold)
    static let name = NSFont.systemFont(ofSize: 13, weight: .semibold)
    static let detail = NSFont.systemFont(ofSize: 11, weight: .regular)
    static let small = NSFont.systemFont(ofSize: 11, weight: .medium)
    static let chip = NSFont.systemFont(ofSize: 10, weight: .semibold)
    static let figure = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
    static let button = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
    static func monogram(_ size: CGFloat) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: .bold)
        return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    }
}

/// Percentages and durations as the shown language writes them (`AppLocale.numbers`, pack9), times of day with the user's
/// region too (`AppLocale.current`); a test's `LanguageScope` for both.
enum AccountFormat {
    static func percent(_ value: Double?) -> String {
        guard let value else { return "–" }
        return LocaleFormat.percent(value / 100)
    }

    /// "14:30" today, "Fri 08:00" within a week, a date beyond.
    static func time(_ date: Date, now: Date) -> String {
        let locale = AppLocale.current
        let cal = Calendar.current
        if cal.isDate(date, inSameDayAs: now) { return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)) }
        if date.timeIntervalSince(now) < 6 * 86400 { return date.formatted(Date.FormatStyle().weekday(.abbreviated).hour().minute().locale(locale)) }
        return date.formatted(Date.FormatStyle().day().month(.abbreviated).hour().minute().locale(locale))
    }

    /// "14:30:05" today, "Fri 08:00:05" within a week, a date beyond: the next read, which comes less than a minute after
    /// the last one, so a time in minutes kept showing the same minute (owner, 2026-12-18).
    static func preciseTime(_ date: Date, now: Date) -> String {
        let locale = AppLocale.current
        if Calendar.current.isDate(date, inSameDayAs: now) { return date.formatted(Date.FormatStyle(date: .omitted, time: .standard).locale(locale)) }
        if date.timeIntervalSince(now) < 6 * 86400 { return date.formatted(Date.FormatStyle().weekday(.abbreviated).hour().minute().second().locale(locale)) }
        return date.formatted(Date.FormatStyle().day().month(.abbreviated).hour().minute().second().locale(locale))
    }

    /// "2 h 10 min", rounded up to the minute.
    /// "30 sn", "1 dk 30 sn": an interval to the second.
    static func interval(_ seconds: TimeInterval) -> String {
        var style = Duration.UnitsFormatStyle(allowedUnits: [.minutes, .seconds], width: .abbreviated, maximumUnitCount: 2)
        style.locale = AppLocale.numbers
        return Duration.seconds(Int(seconds.rounded())).formatted(style)
    }

    /// How long ago a reading was taken: to the second under an hour ("10 sn", "2 dk 5 sn"; the panel moves it on each
    /// second then), as `duration` after. Never "0 sn". A whole minute at least ("1 dk" for a reading 10 s old) told the
    /// owner nothing (2026-12-18).
    static func age(_ seconds: TimeInterval) -> String {
        seconds < 3600 ? interval(max(1, seconds.rounded(.down))) : duration(seconds)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = max(1, Int((seconds / 60).rounded(.up)))
        var style = Duration.UnitsFormatStyle(allowedUnits: [.days, .hours, .minutes], width: .abbreviated, maximumUnitCount: 2)
        style.locale = AppLocale.numbers
        return Duration.seconds(minutes * 60).formatted(style)
    }

    /// What is left of a login, in one unit: "24 days" from a day up, "5 hours" from an hour up, then minutes. Rounded down:
    /// a card never promises more than there is, and Claude may end the login sooner anyway. Ten minutes are overlooked for
    /// the days, so that the word said a pass after "three days" began still says three.
    static func loginLeft(_ seconds: TimeInterval) -> String {
        let day = 86400.0, hour = 3600.0
        let days = ((seconds + 600) / day).rounded(.down), hours = (seconds / hour).rounded(.down)
        let (unit, left): (Duration.UnitsFormatStyle.Unit, TimeInterval) = days >= 1 ? (.days, days * day)
            : hours >= 1 ? (.hours, hours * hour) : (.minutes, max(1, (seconds / 60).rounded(.down)) * 60)
        var style = Duration.UnitsFormatStyle(allowedUnits: [unit], width: .wide, maximumUnitCount: 1)
        style.locale = AppLocale.numbers
        return Duration.seconds(left).formatted(style)
    }

    /// "Jan 18 at 11:41": the moment a login ends or ended. The year only when it is far away; a login lasts a month.
    static func dateAndTime(_ date: Date, now: Date) -> String {
        let style = abs(date.timeIntervalSince(now)) > 180 * 86400 ? Date.FormatStyle(date: .abbreviated, time: .shortened)
            : Date.FormatStyle().day().month(.abbreviated).hour().minute()
        return date.formatted(style.locale(AppLocale.current))
    }

    static func initials(_ name: String) -> String {
        let words = name.split(whereSeparator: { $0 == " " || $0 == "-" || $0 == "_" || $0 == "." }).filter { !$0.isEmpty }
        let letters = words.count >= 2 ? [words[0].first, words[1].first] : [words.first?.first]
        return String(letters.compactMap { $0 }).uppercased(with: Locale.current)
    }
}

/// A line of text that is only read.
@MainActor
final class Label: NSTextField {
    init(_ text: String = "", font: NSFont, color: NSColor = .labelColor) {
        super.init(frame: .zero)
        wantsLayer = true
        isEditable = false
        isSelectable = false
        isBordered = false
        drawsBackground = false
        lineBreakMode = .byTruncatingTail
        maximumNumberOfLines = 1
        cell?.truncatesLastVisibleLine = true
        self.font = font
        textColor = color
        stringValue = text
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    /// The width the text needs on one line (a field that may wrap has no intrinsic width).
    var fittingWidth: CGFloat { ceil(attributedStringValue.size().width) + 5 }
}
