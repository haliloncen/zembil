import AccountKit
import AppKit

/// The auto-switch block of the panel: the switch, the rules in one line, what it would do next, and "Rules ›", which opens
/// the rules where they are edited: the settings window's Claude accounts section (feat/v2-sw-sections-b; before, a page of
/// this panel that slid over). Without an opener (`AccountsPanelView.onOpenRules` nil) "Rules ›" does not show. At the
/// same line's end the clock button opens the panel's history page (feat/acct-history): what auto-switch and the person
/// did, when, at which figures.
@MainActor
final class PanelRulesView: NSView {
    private let plate: CardPlate
    private let title = Label(AccountStrings.autoSwitch, font: AccountStyle.name)
    let toggle: GlassSwitch
    private let summary = Label(font: AccountStyle.detail)
    private let predictionIcon = NSImageView()
    private let prediction = Label(font: AccountStyle.small)
    let rulesDisclosure: Disclosure
    /// The clock: the history page.
    let historyButton: PillButton

    private(set) var forecast = PanelForecast(summary: "", prediction: "", warns: false)
    var enabled = true
    /// "Rules ›" shows: something opens the rules.
    var opensRules = false { didSet { if opensRules != oldValue { rulesDisclosure.isHidden = !opensRules; needsLayout = true } } }
    var style: AccountStyle { didSet { restyle() } }

    var onAutoSwitch: ((Bool) -> Void)?
    /// "Rules" was pressed.
    var onOpenRules: (() -> Void)?
    /// The clock was pressed.
    var onOpenHistory: (() -> Void)?

    init(style: AccountStyle) {
        self.style = style
        plate = CardPlate(in: nil)
        toggle = GlassSwitch(style: style)
        rulesDisclosure = Disclosure(AccountStrings.rules, style: style)
        // l10n-scan: off (SF Symbol names, not UI)
        historyButton = PillButton("", symbol: "clock.arrow.circlepath", kind: .plain, style: style)
        // l10n-scan: on
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate.plate)
        layer?.addSublayer(plate.sheen)
        for l in [summary, prediction] {
            l.maximumNumberOfLines = 3
            l.lineBreakMode = .byWordWrapping
        }
        for v in [title, toggle, summary, predictionIcon, prediction, rulesDisclosure, historyButton] as [NSView] { addSubview(v) }
        historyButton.setAccessibilityLabel(AccountStrings.history)
        historyButton.toolTip = AccountStrings.history
        historyButton.onPress = { [weak self] in self?.onOpenHistory?() }
        toggle.label = AccountStrings.autoSwitch
        toggle.onChange = { [weak self] on in self?.onAutoSwitch?(on) }
        rulesDisclosure.navigates = true
        rulesDisclosure.isHidden = !opensRules
        rulesDisclosure.onToggle = { [weak self] _ in self?.onOpenRules?() }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AccountStrings.autoSwitch)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func apply(autoSwitch on: Bool, enabled: Bool, forecast f: PanelForecast, animated: Bool) {
        forecast = f
        self.enabled = enabled
        toggle.set(on, animated: animated)
        toggle.isEnabled = enabled
        summary.stringValue = f.summary
        prediction.stringValue = f.prediction
        // l10n-scan: off (SF Symbol names, not UI)
        predictionIcon.image = NSImage(systemSymbolName: f.warns ? "exclamationmark.triangle" : "arrow.triangle.branch", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
        // l10n-scan: on
        restyle()
        needsLayout = true
    }

    private func restyle() {
        let s = style
        plate.style(s, active: false)
        title.textColor = s.label
        summary.textColor = s.label2
        prediction.textColor = forecast.warns ? s.warning : s.accent
        predictionIcon.contentTintColor = forecast.warns ? s.warning : s.accent
        toggle.style = s
        rulesDisclosure.style = s
        historyButton.style = s
    }

    // MARK: layout

    private static let pad: CGFloat = 14

    private func textHeight(_ l: Label, _ w: CGFloat) -> CGFloat { l.stringValue.isEmpty ? 0 : ceil(l.sizeThatFits(NSSize(width: w, height: 80)).height) }

    /// Frames for every visible part at a width, and the height they take; layout and the preferred height share it.
    private func plan(width w: CGFloat) -> (frames: [(NSView, CGRect)], height: CGFloat) {
        let p = Self.pad, inner = w - 2 * p
        var f: [(NSView, CGRect)] = []
        var y: CGFloat = 12
        f.append((toggle, CGRect(x: w - p - 28, y: y + 1, width: 28, height: 16)))
        // Nothing opens the rules: no line for "Rules ›", the clock goes beside the switch.
        f.append((title, CGRect(x: p, y: y, width: inner - 36 - (opensRules ? 0 : 30), height: 18)))
        if !opensRules { f.append((historyButton, CGRect(x: w - p - 28 - 30, y: y - 3, width: 24, height: 24))) }
        y += 22
        let sh = textHeight(summary, inner)
        f.append((summary, CGRect(x: p, y: y, width: inner, height: sh)))
        y += sh + 6
        let ph = max(16, textHeight(prediction, inner - 18))
        f.append((predictionIcon, CGRect(x: p, y: y + 1, width: 13, height: 13)))
        f.append((prediction, CGRect(x: p + 18, y: y, width: inner - 18, height: ph)))
        y += ph + 8
        // "Rules ›" at the start of the last line, the clock at its end; both from the same top, so Tab goes from one to the
        // other along the line (the disclosure centres its words in its height).
        if opensRules {
            f.append((rulesDisclosure, CGRect(x: p, y: y - 2, width: min(inner - 32, rulesDisclosure.fittingWidth), height: 24)))
            f.append((historyButton, CGRect(x: w - p - 24 + 5, y: y - 2, width: 24, height: 24)))
            y += 22
        }
        return (f, y + 10)
    }

    func preferredHeight(width: CGFloat) -> CGFloat { plan(width: width).height }

    override func layout() {
        super.layout()
        plate.layout(bounds, radius: 16)
        for (v, r) in plan(width: bounds.width).frames { v.frame = r }
    }

    func describe() -> String {
        // l10n-scan: off (rules state for tests and ctl, not UI)
        ["auto-switch \(toggle.isOn ? "on" : "off"): \(summary.stringValue)", "prediction: \(prediction.stringValue)"].joined(separator: "\n")
        // l10n-scan: on
    }
}

/// A rule's value as the accounts write it (the settings window's rules card, feat/v2-sw-sections-b), in the language shown.
public enum AutoSwitchRuleText {
    /// The 5-hour or weekly line: "90 %".
    public static func line(_ percent: Double) -> String { AccountFormat.percent(percent) }
    /// The minimum gain: "10 points".
    public static func gain(_ points: Double) -> String { AccountStrings.points(Int(points.rounded())) }
    /// The pause between switches, in minutes: "None" at zero, "5 min".
    public static func pause(minutes: Double) -> String { minutes == 0 ? AccountStrings.noPause : AccountFormat.duration(minutes * 60) }
    /// How long a reading counts, in minutes: "20 min", "1 h".
    public static func stale(minutes: Double) -> String { AccountFormat.duration(minutes * 60) }
}
