import AppKit
import LocaleKit

/// What the page says about updates, under the version chip (docs/v2/updates.md). Nil hides it: agent runs and builds
/// without an update channel have nothing to check.
public struct AboutUpdate: Equatable, Sendable {
    /// The last check that reached the feed; nil before the first.
    public var lastCheck: Date?
    /// A check is running (the button waits).
    public var checking: Bool
    /// "Download and install automatically" (Sparkle's own setting).
    public var automatic: Bool
    /// The version that was downloaded and is installed when Zembil quits ("0.3"); the button restarts then.
    public var ready: String?

    public init(lastCheck: Date? = nil, checking: Bool = false, automatic: Bool = true, ready: String? = nil) {
        self.lastCheck = lastCheck
        self.checking = checking
        self.automatic = automatic
        self.ready = ready
    }
}

/// What a control of the update rows asks the app to do.
public enum AboutUpdateAction: Equatable, Sendable {
    /// "Check for Updates…": Sparkle's own window shows what it finds.
    case check
    /// "Restart Now": the update that waits is installed now (the app asks first when commands run).
    case restart
    case automatic(Bool)
}

/// Two quiet rows: the button with when Zembil last looked (or what waits for the quit), and the switch.
@MainActor
final class UpdateRows: NSView {
    var style: AboutStyle { didSet { apply() } }
    var update: AboutUpdate { didSet { if update != oldValue { refresh() } } }
    var onAction: ((AboutUpdateAction) -> Void)?
    /// For the relative time of the last check; tests and pictures hold it still.
    var now: () -> Date = Date.init

    let button: UpdateButton
    let note: Label
    let toggle: UpdateSwitch
    var controls: [PageControl] { [button, toggle] }

    init(update: AboutUpdate, style: AboutStyle) {
        self.update = update
        self.style = style
        button = UpdateButton(style: style)
        note = Label("", font: AboutStyle.small)
        toggle = UpdateSwitch(style: style)
        super.init(frame: .zero)
        note.alignment = .center
        for v in [button, note, toggle] as [NSView] { addSubview(v) }
        button.action = { [weak self] in
            guard let self else { return }
            onAction?(self.update.ready == nil ? .check : .restart)
        }
        toggle.action = { [weak self] in
            guard let self else { return }
            self.update.automatic.toggle()
            onAction?(.automatic(self.update.automatic))
        }
        refresh()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    /// Called again when the page is shown, so that "3 min. ago" is not stale.
    func refresh() {
        button.title = update.ready == nil ? (update.checking ? AboutKitStrings.checking : AboutKitStrings.checkForUpdates) : AboutKitStrings.restartNow
        button.symbol = update.ready == nil ? "arrow.triangle.2.circlepath" : "arrow.clockwise"
        button.isEnabled = update.ready != nil || !update.checking
        note.stringValue = noteText
        note.setAccessibilityLabel(noteText)
        toggle.isOn = update.automatic
        apply()
    }

    private var noteText: String {
        if let ready = update.ready { return AboutKitStrings.installsOnQuit(ready) }
        guard let last = update.lastCheck else { return AboutKitStrings.notCheckedYet }
        return AboutKitStrings.lastChecked(LocaleFormat.relative(last, to: max(now(), last)))
    }

    private func apply() {
        button.style = style
        toggle.style = style
        note.paint(update.ready == nil ? style.label3 : style.label2)
        needsLayout = true
    }

    private static let gap: CGFloat = 8, rowGap: CGFloat = 4

    /// The button and the note side by side when they fit, else the note under the button.
    private func sideBySide(_ w: CGFloat) -> Bool { button.fittingWidth + Self.gap + note.fit().width <= w }

    func height(width w: CGFloat) -> CGFloat {
        let first = sideBySide(w) ? 26 : 26 + 2 + note.fit(width: w).height
        return first + Self.rowGap + 24
    }

    /// The widest line, for the cat that lies on the card below.
    func lineWidth(_ w: CGFloat) -> CGFloat {
        let first = sideBySide(w) ? button.fittingWidth + Self.gap + note.fit().width : max(button.fittingWidth, note.fit(width: w).width)
        return min(w, max(first, toggle.fittingWidth))
    }

    override func layout() {
        super.layout()
        let w = bounds.width, mid = (w / 2).rounded()
        let bw = button.fittingWidth
        var y: CGFloat = 0
        if sideBySide(w) {
            let ns = note.fit()
            let x0 = (mid - (bw + Self.gap + ns.width) / 2).rounded()
            button.frame = CGRect(x: x0, y: 0, width: bw, height: 26)
            note.frame = CGRect(x: button.frame.maxX + Self.gap, y: (26 - ns.height) / 2, width: ns.width, height: ns.height)
            y = 26
        } else {
            button.frame = CGRect(x: mid - bw / 2, y: 0, width: bw, height: 26)
            let ns = note.fit(width: w)
            note.frame = CGRect(x: mid - ns.width / 2, y: 28, width: ns.width, height: ns.height)
            y = note.frame.maxY
        }
        let tw = min(w, toggle.fittingWidth)
        toggle.frame = CGRect(x: mid - tw / 2, y: y + Self.rowGap, width: tw, height: 24)
    }
}

/// "Check for Updates…" or "Restart Now": the accent's words with a small symbol before them, as the page's links are.
@MainActor
final class UpdateButton: PageControl {
    var title = "" { didSet { setAccessibilityLabel(title); needsDisplay = true } }
    var symbol = "arrow.triangle.2.circlepath" { didSet { needsDisplay = true } }
    var isEnabled = true { didSet { setAccessibilityEnabled(isEnabled); needsDisplay = true } }

    override init(style: AboutStyle) {
        super.init(style: style)
        setAccessibilityRole(.button)
    }

    private var text: NSAttributedString {
        NSAttributedString(string: title, attributes: [.font: AboutStyle.link, .foregroundColor: isEnabled ? style.accent : style.label3])
    }
    var fittingWidth: CGFloat { ceil(text.size().width) + 10 + 14 + 5 + 10 }

    override func activate() { if isEnabled { super.activate() } }

    override func draw(_ dirtyRect: NSRect) {
        if isEnabled { drawPlate() } else if hasFocus { drawPlate() }
        let t = text, s = t.size()
        if let glyph = Self.symbol(symbol, 11, .semibold, isEnabled ? style.accent : style.label3) {
            let g = glyph.size
            glyph.draw(in: CGRect(x: 10 + (14 - g.width) / 2, y: (bounds.height - g.height) / 2, width: g.width, height: g.height))
        }
        t.draw(at: CGPoint(x: 10 + 14 + 5, y: (bounds.height - s.height) / 2))
    }
}

/// "Download and install automatically" with a small switch of the page's own drawing before it.
@MainActor
final class UpdateSwitch: PageControl {
    var isOn = true { didSet { if isOn != oldValue { setAccessibilityValue(isOn ? 1 : 0); animateKnob() } } }
    private let track = CALayer(), knob = CALayer()

    override init(style: AboutStyle) {
        super.init(style: style)
        setAccessibilityRole(.checkBox)
        setAccessibilityLabel(AboutKitStrings.automaticUpdates)
        setAccessibilityValue(1)
        layer?.addSublayer(track)
        layer?.addSublayer(knob)
    }

    private static let trackSize = CGSize(width: 28, height: 16)
    private var text: NSAttributedString {
        NSAttributedString(string: AboutKitStrings.automaticUpdates, attributes: [.font: AboutStyle.small, .foregroundColor: style.label2])
    }
    var fittingWidth: CGFloat { 8 + Self.trackSize.width + 7 + ceil(text.size().width) + 10 }
    override var cornerRadius: CGFloat { 8 }

    override func layout() {
        super.layout()
        placeKnob(animated: false)
    }

    private func placeKnob(animated: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(!animated || style.reducedMotion)
        let t = Self.trackSize
        track.frame = CGRect(x: 8, y: (bounds.height - t.height) / 2, width: t.width, height: t.height)
        track.cornerRadius = t.height / 2
        track.backgroundColor = (isOn ? style.accent : style.label3.withAlphaComponent(style.dark ? 0.35 : 0.3)).cgColor
        track.borderWidth = style.increasedContrast ? 1 : 0
        track.borderColor = style.label2.cgColor
        let d = t.height - 4
        knob.frame = CGRect(x: track.frame.minX + (isOn ? t.width - d - 2 : 2), y: track.frame.minY + 2, width: d, height: d)
        knob.cornerRadius = d / 2
        knob.backgroundColor = NSColor.white.cgColor
        knob.shadowOpacity = 0.25
        knob.shadowRadius = 1
        knob.shadowOffset = CGSize(width: 0, height: -0.5)
        CATransaction.commit()
    }

    private func animateKnob() { placeKnob(animated: true) }

    override func draw(_ dirtyRect: NSRect) {
        drawPlate()
        placeKnob(animated: false)
        let t = text, s = t.size()
        t.draw(at: CGPoint(x: 8 + Self.trackSize.width + 7, y: (bounds.height - s.height) / 2))
    }
}
