import AccountKit
import AppKit

/// One window of usage: large in the active account's card (name, a big figure, a bar with the auto-switch line, how long
/// until it resets), or on one line in a list card (name, bar, figure) with the reset under it.
@MainActor
final class Meter: NSView {
    let label = Label(font: AccountStyle.small)
    let figure: Label
    let bar: UsageBar
    let caption = Label(font: AccountStyle.detail)
    /// "No 5-hour limit": in place of the figure and the bar when the account has no such limit.
    let quiet = Label(font: AccountStyle.detail)
    private(set) var hasLimit = true
    let large: Bool
    var style: AccountStyle { didSet { restyle() } }

    init(style: AccountStyle, large: Bool) {
        self.style = style
        self.large = large
        figure = Label(font: large ? Meter.bigFigure : AccountStyle.figure)
        bar = UsageBar(style: style)
        super.init(frame: .zero)
        wantsLayer = true
        figure.alignment = large ? .left : .right
        for v in [label, figure, bar, caption, quiet] as [NSView] { addSubview(v) }
        quiet.isHidden = true
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    static var bigFigure: NSFont {
        let base = NSFont.monospacedDigitSystemFont(ofSize: 24, weight: .semibold)
        return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 24) } ?? base
    }

    static func height(large: Bool) -> CGFloat { large ? 66 : 30 }

    /// A list card's columns: the names "5 h" and "Week" take the wider one's room and the figure "100 %"'s, so the bars of
    /// every card start and end at the same place.
    static var lineLabelWidth: CGFloat {
        ceil([AccountStrings.fiveHours, AccountStrings.week].map { ($0 as NSString).size(withAttributes: [.font: AccountStyle.small]).width }.max() ?? 0) + 4
    }
    static var lineFigureWidth: CGFloat { ceil((AccountFormat.percent(100) as NSString).size(withAttributes: [.font: AccountStyle.figure]).width) + 4 }

    /// A limit the account does not have: one quiet line, no figure, no bar, no caption.
    func setNoLimit(_ text: String) {
        hasLimit = false
        quiet.stringValue = text
        toolTip = nil
        for v in [label, figure, bar, caption] as [NSView] { v.isHidden = true }
        quiet.isHidden = false
        needsLayout = true
    }

    func set(label text: String, percent: Double?, percentText: String, caption words: String, line: Double, animated: Bool) {
        hasLimit = true
        for v in [label, figure, bar, caption] as [NSView] { v.isHidden = false }
        quiet.isHidden = true
        label.stringValue = text
        figure.stringValue = percentText
        caption.stringValue = words
        toolTip = words.isEmpty ? nil : "\(text) \(percentText) · \(words)"
        let fraction = percent.map { min(1, max(0, $0 / 100)) }
        bar.set(fraction: fraction, line: line, color: style.fill(percent: percent ?? 0, line: line * 100), animated: animated)
        figure.textColor = (percent ?? 0) >= line * 100 ? style.fill(percent: percent ?? 0, line: line * 100) : style.label
        needsLayout = true
    }

    private func restyle() {
        label.textColor = style.label2
        caption.textColor = style.label3
        quiet.textColor = style.label2
        bar.style = style
    }

    override func layout() {
        super.layout()
        let w = bounds.width
        if large {
            label.frame = CGRect(x: 0, y: 0, width: w, height: 15)
            figure.frame = CGRect(x: -1, y: 14, width: w, height: 29)
            bar.frame = CGRect(x: 0, y: 45, width: w, height: 6)
            caption.frame = CGRect(x: 0, y: 52, width: w, height: 14)
            // Where the big figure would stand, so the two meters' first lines still read as one row.
            quiet.frame = CGRect(x: 0, y: 22, width: w, height: 15)
        } else {
            // The label column is as wide as the longer window name (so the bars line up); the bar keeps at least 24 pt.
            let fw = min(w * 0.4, Self.lineFigureWidth), lw = max(0, min(Self.lineLabelWidth, w - fw - 30))
            label.frame = CGRect(x: 0, y: 0, width: lw, height: 15)
            figure.frame = CGRect(x: w - fw, y: 0, width: fw, height: 15)
            bar.frame = CGRect(x: lw + 2, y: 5, width: max(8, w - fw - lw - 6), height: 5)
            caption.frame = CGRect(x: 0, y: 16, width: w, height: 14)
            quiet.frame = CGRect(x: 0, y: 0, width: w, height: 15)
        }
    }
}

/// A raised card plate: the section's card colours, its rim lit from the top, a glow when it is the active one.
@MainActor
final class CardPlate {
    let plate = CALayer(), sheen = CAGradientLayer()

    init(in layer: CALayer?) {
        for l in [plate, sheen] as [CALayer] {
            l.cornerCurve = .continuous
            l.actions = ["position": NSNull(), "bounds": NSNull()]
            layer?.addSublayer(l)
        }
        sheen.startPoint = CGPoint(x: 0, y: 0)
        sheen.endPoint = CGPoint(x: 0.6, y: 1)
    }

    func style(_ s: AccountStyle, active: Bool, lifted: Bool = false) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.backgroundColor = (lifted ? s.cardHover : s.card).cgColor
        plate.borderColor = (active ? s.activeRim : s.rim).cgColor
        plate.borderWidth = active || s.increasedContrast ? 1.5 : 1
        plate.shadowColor = s.shadow.cgColor
        plate.shadowOpacity = 1
        plate.shadowRadius = lifted ? 16 : 6
        plate.shadowOffset = CGSize(width: 0, height: lifted ? -8 : -2)
        sheen.colors = active && !s.increasedContrast ? [s.activeGlow.cgColor, s.activeGlow.withAlphaComponent(0).cgColor] : s.sheen
        sheen.opacity = s.reducedTransparency ? 0 : 1
        CATransaction.commit()
    }

    func layout(_ bounds: CGRect, radius: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let bounds = shown.map { CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: $0) } ?? bounds
        plate.frame = bounds
        plate.cornerRadius = radius
        sheen.frame = bounds
        sheen.cornerRadius = radius
        CATransaction.commit()
    }

    /// How tall it shows while it grows or shrinks, its card having its new height from the start; nil at rest.
    private(set) var shown: CGFloat?

    /// Its card's height changed: it grows or shrinks from where it shows now with what lies under the card. `show` lays out
    /// the plate (`layout`) and what goes with it.
    func resize(with card: NSView, on motion: PanelMotion?, _ pace: PanelMotion.Pace, show: @escaping () -> Void) {
        func place(_ height: CGFloat?) {
            shown = height
            show()
        }
        guard let motion else { return place(nil) }
        motion.grow(self, in: card, from: plate.bounds.height, to: card.bounds.height, pace, place: place)
    }
}

/// The active account, large: who it is and when it was read, both windows with their figures, bars and how long until
/// they reset, and under them how long its login lasts still, with the way to sign in again when it is time to.
@MainActor
final class PanelHeroView: NSView {
    private let plate: CardPlate
    private let monogram: Monogram
    private let name = Label(font: NSFont.systemFont(ofSize: 15, weight: .semibold))
    private let email = Label(font: AccountStyle.detail)
    /// When it was read, after the e-mail; the e-mail gives way, this stays whole.
    private let read = Label(font: AccountStyle.detail)
    private let planChip: Chip, stateChip: Chip
    private let meters: [Meter]
    let login: LoginLineView
    private(set) var hero: PanelHero?
    var style: AccountStyle { didSet { restyle() } }
    var onSignInAgain: ((AccountID) -> Void)?
    static let height: CGFloat = 158

    init(style: AccountStyle) {
        self.style = style
        monogram = Monogram(style: style)
        planChip = Chip(style: style)
        stateChip = Chip(style: style)
        meters = [Meter(style: style, large: true), Meter(style: style, large: true)]
        login = LoginLineView(style: style)
        plate = CardPlate(in: nil)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate.plate)
        layer?.addSublayer(plate.sheen)
        for v in [monogram, name, email, read, planChip, stateChip] + meters + [login] as [NSView] { addSubview(v) }
        login.onPress = { [weak self] in
            guard let self, let id = self.hero?.row.id else { return }
            self.onSignInAgain?(id)
        }
        email.lineBreakMode = .byTruncatingMiddle
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    /// The reading's age alone, each second while the panel shows.
    func setLastRead(_ text: String) {
        guard var hero, text != hero.row.lastRead else { return }
        hero.row.lastRead = text
        self.hero = hero
        let card = hero.row.card
        read.stringValue = card.email.isEmpty ? text : "· " + text
        setAccessibilityLabel(([card.accessibility, hero.row.stateText, text] + hero.meters.map(\.caption).filter { !$0.isEmpty }).joined(separator: ", "))
        needsLayout = true
    }

    func apply(_ hero: PanelHero, animated: Bool) {
        self.hero = hero
        let card = hero.row.card
        name.stringValue = card.name
        // Who it is and how fresh the figures are, on one quiet line.
        email.stringValue = card.email
        read.stringValue = card.email.isEmpty ? hero.row.lastRead : "· " + hero.row.lastRead
        planChip.set(card.plan ?? "", tone: .quiet)
        stateChip.set(hero.row.stateText, tone: PanelRowView.tone(hero.row))
        for (i, meter) in meters.enumerated() {
            if hero.meters.indices.contains(i) {
                let m = hero.meters[i]
                meter.isHidden = false
                if m.hasLimit { meter.set(label: m.label, percent: m.percent, percentText: m.percentText, caption: m.caption, line: m.line, animated: animated) }
                else { meter.setNoLimit(m.label) }
            } else {
                meter.isHidden = true
            }
        }
        monogram.set(initials: card.initials, tone: style.tone(for: card.id), style: style)
        login.set(card.login, action: card.login.tone == .ended ? AccountStrings.signInAgain : card.login.tone == .soon ? AccountStrings.renewSignIn : nil, enabled: card.canSignIn)
        setAccessibilityHelp(card.login.help)
        setAccessibilityLabel(([card.accessibility, hero.row.stateText, hero.row.lastRead] + hero.meters.map(\.caption).filter { !$0.isEmpty }).joined(separator: ", "))
        needsLayout = true
    }

    private func restyle() {
        plate.style(style, active: true)
        name.textColor = style.label
        email.textColor = style.label2
        read.textColor = style.label3
        planChip.style = style
        stateChip.style = style
        for m in meters { m.style = style }
        login.style = style
        if let hero { monogram.set(initials: hero.row.card.initials, tone: style.tone(for: hero.row.id), style: style) }
    }

    override func layout() {
        super.layout()
        let b = bounds
        plate.layout(b, radius: 18)
        monogram.frame = CGRect(x: 14, y: 13, width: 34, height: 34)
        let chips = [planChip, stateChip].filter { !$0.isHidden }
        var right = b.width - 14
        for chip in chips.reversed() {
            let w = chip.intrinsicContentSize.width
            chip.frame = CGRect(x: right - w, y: 14, width: w, height: 17)
            right -= w + 6
        }
        name.frame = CGRect(x: 58, y: 12, width: max(20, right - 58 - 4), height: 20)
        let rw = min(read.fittingWidth, (b.width - 72) * 0.6)
        let ew = min(email.fittingWidth, b.width - 58 - 14 - rw - 4)
        email.frame = CGRect(x: 58, y: 32, width: max(0, ew), height: 15)
        read.frame = CGRect(x: 58 + max(0, ew) + 4, y: 32, width: rw, height: 15)
        let visible = meters.filter { !$0.isHidden }
        let gap: CGFloat = 20
        let mw = (b.width - 28 - gap * CGFloat(max(0, visible.count - 1))) / CGFloat(max(1, visible.count))
        for (i, m) in visible.enumerated() {
            m.frame = CGRect(x: 14 + CGFloat(i) * (mw + gap), y: 58, width: mw, height: Meter.height(large: true))
        }
        login.frame = CGRect(x: 14, y: 130, width: b.width - 28, height: LoginLineView.height)
    }

    func describe() -> String {
        guard let hero else { return "hero: -" }
        return "hero: \(hero.row.card.name) [\(hero.row.stateText)] \(hero.row.lastRead) " + hero.meters.map { "\($0.label) \($0.percentText) \($0.caption)" }.joined(separator: " | ")
            + " | \(hero.row.card.login.text)" + (login.offers ? " · \(login.button.text)" : "")
    }
}
