import AccountViewKit
import AppKit
import HotKeyKit
import MarkKit
import NotchKit
import ToolKit
import ToolMarks

/// Springs for layer properties from where the layer is now, so a change in mid-flight turns without a jump; at once
/// under Reduce Motion.
@MainActor
enum MenuSpring {
    static func set(_ layer: CALayer, _ keyPath: String, to value: Any, animated: Bool, reduced: Bool, damping: CGFloat = 22, stiffness: CGFloat = 320) {
        let from = layer.presentation()?.value(forKeyPath: keyPath) ?? layer.value(forKeyPath: keyPath)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.setValue(value, forKeyPath: keyPath)
        CATransaction.commit()
        guard animated, !reduced, let from else { return }
        let a = CASpringAnimation(keyPath: keyPath)
        a.fromValue = from
        a.toValue = value
        a.damping = damping
        a.stiffness = stiffness
        a.duration = a.settlingDuration
        layer.add(a, forKey: keyPath)
    }

    static func fade(_ layer: CALayer, to opacity: Float, animated: Bool, duration: CFTimeInterval = 0.2) {
        let from = layer.presentation()?.opacity ?? layer.opacity
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = opacity
        CATransaction.commit()
        guard animated, from != opacity else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = from
        a.toValue = opacity
        a.duration = duration
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(a, forKey: "opacity")
    }
}

/// A line of text that is only read.
@MainActor
final class MenuLabel: NSTextField {
    init(_ text: String = "", font: NSFont) {
        super.init(frame: .zero)
        isEditable = false
        isSelectable = false
        isBordered = false
        drawsBackground = false
        lineBreakMode = .byTruncatingTail
        maximumNumberOfLines = 1
        cell?.truncatesLastVisibleLine = true
        self.font = font
        stringValue = text
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    /// The width the text needs on one line, as the cell draws it (centred text needs a little more than its own width:
    /// "Новая вкладка" was cut in a tile while its width said it fit).
    var fittingWidth: CGFloat { max(ceil(attributedStringValue.size().width) + 4, ceil(cell?.cellSize.width ?? 0)) }
    /// Cut: wider than its room on one line, or taller than its room on more (tests).
    var isCut: Bool {
        if maximumNumberOfLines == 1 { return fittingWidth > bounds.width + 0.5 }
        guard let cell else { return false }
        return ceil(cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: bounds.width, height: 1000)).height) > bounds.height + 0.5
    }
}

/// The colours of the states, as the island and the tab strip use them; brighter on dark glass, deeper on light.
@MainActor
enum StateInk {
    static func colour(_ state: ZembilMenuTabState, look: PanelLook) -> NSColor {
        let dark = look.isDark
        func hex(_ v: UInt32) -> NSColor { NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1) }
        switch state {
        case .waiting: return dark ? hex(0xFFB340) : hex(0xB25E00)
        case .done: return dark ? hex(0x5BD67A) : hex(0x1F7A35)
        case .failed: return dark ? hex(0xFF7A6B) : hex(0xC8372A)
        case .busy, .quiet: return look.label2
        }
    }

    static func marks(_ look: PanelLook) -> MarkColors {
        func hex(_ v: UInt32) -> NSColor { NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1) }
        return MarkColors(ink: look.label, waiting: hex(0xFF9F0A), done: hex(0x30D158), failed: hex(0xFF453A),
                          onWaiting: hex(0x1B1000), onDone: hex(0x04210C), onFailed: .white)
    }

    static func shape(_ state: ZembilMenuTabState) -> MarkShape {
        switch state {
        case .quiet: .prompt
        case .busy(nil): .working
        case let .busy(p?): .progress(p)
        case .waiting: .waiting
        case .done: .done
        case .failed: .failed
        }
    }
}

/// One status mark (`MarkKit`): the ring moves only while it can be seen.
@MainActor
final class StateMarkView: NSView {
    let mark: MarkLayer

    init(side: CGFloat) {
        mark = MarkLayer(side: side)
        super.init(frame: CGRect(x: 0, y: 0, width: side, height: side))
        layer = mark
        wantsLayer = true
        mark.view = self
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        mark.placed()
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        mark.placed()
    }
    override func viewDidHide() { super.viewDidHide(); MarkClock.shared.look() }
    override func viewDidUnhide() { super.viewDidUnhide(); MarkClock.shared.look() }
}

/// Our bat, the menu bar mark, at any size in one colour.
@MainActor
final class BatMarkView: NSView {
    var colour: NSColor = .labelColor { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        let image = BrandGlyph.statusItemImage()
        let s = BrandGlyph.size, scale = min(bounds.width / s.width, bounds.height / s.height)
        let rect = NSRect(x: (bounds.width - s.width * scale) / 2, y: (bounds.height - s.height * scale) / 2, width: s.width * scale, height: s.height * scale)
        image.size = rect.size
        let tinted = NSImage(size: rect.size, flipped: false) { r in
            image.draw(in: r)
            self.colour.set()
            r.fill(using: .sourceAtop)
            return true
        }
        tinted.draw(in: rect)
    }
}

/// Something in the panel one can choose: by the pointer, by the keys (↑ ↓ ← → Tab, Return), by VoiceOver. A plate
/// behind it lights while it is chosen; a ring shows when the keys chose it.
@MainActor
class MenuItemView: NSView {
    let action: ZembilMenuAction
    var look: PanelLook { didSet { restyle() } }
    /// Chosen by the pointer or the keys: the plate lights.
    var isChosen = false { didSet { if isChosen != oldValue { restyle() } } }
    /// Chosen by the keys: the ring shows too.
    var showsRing = false { didSet { if showsRing != oldValue { restyle() } } }
    private(set) var isPressed = false
    var onAct: ((ZembilMenuAction) -> Void)?
    /// The pointer came over (the item) or left (nil).
    var onHover: ((ZembilMenuAction?) -> Void)?
    let plate = CALayer()
    private let ring = CALayer()
    var radius: CGFloat = 10 { didSet { needsLayout = true } }

    init(action: ZembilMenuAction, look: PanelLook) {
        self.action = action
        self.look = look
        super.init(frame: .zero)
        wantsLayer = true
        for l in [plate, ring] {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull(), "borderColor": NSNull(), "borderWidth": NSNull(), "cornerRadius": NSNull()]
            l.cornerCurve = .continuous
            layer?.addSublayer(l)
        }
        ring.backgroundColor = nil
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    /// A click never asks the panel for the keyboard (it is given when the item's click opens the panel).
    override var needsPanelToBecomeKey: Bool { false }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.bounds = CGRect(origin: .zero, size: bounds.size)
        plate.position = CGPoint(x: bounds.midX, y: bounds.midY)
        plate.cornerRadius = radius
        ring.frame = bounds.insetBy(dx: -2.5, dy: -2.5)
        ring.cornerRadius = radius + 2.5
        CATransaction.commit()
    }

    /// The plate's colour at rest and while chosen; subclasses say.
    func plateColour(chosen: Bool) -> NSColor? { chosen ? look.cardHover : nil }

    func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.backgroundColor = plateColour(chosen: isChosen)?.cgColor
        ring.borderWidth = showsRing && isChosen ? (look.increasedContrast ? 2.5 : 2) : 0
        ring.borderColor = look.accent.withAlphaComponent(0.75).cgColor
        CATransaction.commit()
    }

    override func mouseEntered(with event: NSEvent) { onHover?(action) }
    override func mouseExited(with event: NSEvent) {
        onHover?(nil)
        press(false)
    }

    override func mouseDown(with event: NSEvent) { press(true) }
    override func mouseDragged(with event: NSEvent) { press(bounds.contains(convert(event.locationInWindow, from: nil))) }
    override func mouseUp(with event: NSEvent) {
        guard isPressed else { return }
        press(false)
        if bounds.contains(convert(event.locationInWindow, from: nil)) { act() }
    }

    override func accessibilityPerformPress() -> Bool {
        act()
        return true
    }

    func act() { onAct?(action) }

    /// The plate gives a little under the finger.
    func press(_ down: Bool) {
        guard down != isPressed else { return }
        isPressed = down
        MenuSpring.set(plate, "transform.scale", to: down ? 0.96 : 1, animated: true, reduced: look.reducedMotion, damping: 18, stiffness: 420)
    }
}

/// The large button: Show Zembil, Hide Zembil.
@MainActor
final class PrimaryButton: MenuItemView {
    private let icon = NSImageView()
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 13, weight: .semibold))
    var shown = false { didSet { if shown != oldValue { update() } } }
    /// The SF Symbol beside the words.
    private(set) var symbol = ""

    init(look: PanelLook) {
        super.init(action: .toggle, look: look)
        radius = 12
        icon.imageScaling = .scaleProportionallyDown
        addSubview(icon)
        addSubview(title)
        update()
    }

    private func update() {
        title.stringValue = shown ? ZembilMenuStrings.hide : ZembilMenuStrings.show
        // Show: the panel drops from the top; Hide: it goes up into the menu bar.
        symbol = shown ? "menubar.arrow.up.rectangle" : "rectangle.topthird.inset.filled"
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 14, weight: .semibold))
        setAccessibilityLabel(title.stringValue)
        restyle()
        needsLayout = true
    }

    override func plateColour(chosen: Bool) -> NSColor? {
        // Filled with the accent while it would show Zembil; a quiet card once Zembil is out.
        if shown { return chosen ? look.cardHover : look.card }
        return look.accent.withAlphaComponent(chosen ? 1 : 0.88)
    }

    override func restyle() {
        super.restyle()
        let ink: NSColor = shown ? look.label : (look.isDark ? NSColor(white: 0.06, alpha: 1) : .white)
        title.textColor = ink
        icon.contentTintColor = ink
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.borderWidth = shown ? (look.increasedContrast ? 1 : 0.5) : 0
        plate.borderColor = look.rim.cgColor
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        let w = title.fittingWidth, iw: CGFloat = 18, gap: CGFloat = 7
        let total = min(bounds.width - 24, iw + gap + w)
        let x = (bounds.width - total) / 2
        icon.frame = CGRect(x: x, y: (bounds.height - 16) / 2, width: iw, height: 16)
        let h = ceil(title.intrinsicContentSize.height)
        title.frame = CGRect(x: x + iw + gap, y: (bounds.height - h) / 2, width: total - iw - gap, height: h)
    }
}

/// A small tile of the quick actions: a symbol over a word.
@MainActor
final class TileButton: MenuItemView {
    private let icon = NSImageView()
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 11, weight: .medium))
    static let height: CGFloat = 54

    init(action: ZembilMenuAction, symbol: String, title text: String, shortcut: String?, look: PanelLook) {
        super.init(action: action, look: look)
        radius = 12
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 15, weight: .medium))
        icon.imageScaling = .scaleProportionallyDown
        title.stringValue = text
        title.alignment = .center
        addSubview(icon)
        addSubview(title)
        setAccessibilityLabel(text)
        // The shortcut that does the same where the panel is not open; VoiceOver says it as the button's help.
        toolTip = shortcut
        if let shortcut { setAccessibilityHelp(shortcut) }
        restyle()
    }

    override func plateColour(chosen: Bool) -> NSColor? { chosen ? look.cardHover : look.card }

    override func restyle() {
        super.restyle()
        icon.contentTintColor = look.label
        title.textColor = look.label2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.borderWidth = look.increasedContrast ? 1 : 0.5
        plate.borderColor = look.rim.cgColor
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        icon.frame = CGRect(x: (bounds.width - 22) / 2, y: 9, width: 22, height: 19)
        // A long word gets smaller type before it would be cut (German, Russian).
        let room = bounds.width - 10
        var size: CGFloat = 11
        title.font = NSFont.systemFont(ofSize: size, weight: .medium)
        while title.fittingWidth > room, size > 9 {
            size -= 0.5
            title.font = NSFont.systemFont(ofSize: size, weight: .medium)
        }
        let h = ceil(title.intrinsicContentSize.height)
        title.frame = CGRect(x: 5, y: 33, width: bounds.width - 10, height: h)
    }
}

/// A tab in the list: its state mark, the mark of its tool, its title, and the state in a word. A pane's own row (another
/// active pane of the tab above) is a little lower and indented, its name quieter.
@MainActor
final class TabRowView: MenuItemView {
    private(set) var row: ZembilMenuRow
    let mark = StateMarkView(side: 14)
    let tool = ToolMarkView(side: 13)
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 13))
    let words = MenuLabel(font: NSFont.systemFont(ofSize: 11))
    private let dot = CALayer()
    static let height: CGFloat = 30
    static let paneHeight: CGFloat = 26
    static let paneIndent: CGFloat = 18

    static func height(_ row: ZembilMenuRow) -> CGFloat { row.parent == nil ? height : paneHeight }

    init(row: ZembilMenuRow, look: PanelLook) {
        self.row = row
        super.init(action: row.action, look: look)
        radius = 8
        words.alignment = .right
        for v in [mark, tool, title, words] as [NSView] { addSubview(v) }
        dot.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull()]
        layer?.addSublayer(dot)
        apply(row, animated: false)
    }

    func apply(_ new: ZembilMenuRow, animated: Bool) {
        row = new
        title.stringValue = new.title
        // A topic is cut at its end, as on the tab; of a folder or a command both ends say something.
        title.lineBreakMode = new.agent == nil ? .byTruncatingMiddle : .byTruncatingTail
        title.font = new.parent == nil ? NSFont.systemFont(ofSize: 13, weight: new.isCurrent ? .semibold : .regular) : NSFont.systemFont(ofSize: 12)
        words.stringValue = new.words ?? ""
        words.isHidden = new.words == nil
        tool.isHidden = new.tool == nil
        mark.mark.show(StateInk.shape(new.state), colors: StateInk.marks(look), animated: animated)
        tool.show(new.tool, ink: look.label2)
        var spoken = [new.words].compactMap { $0 }
        // The island's own detail ("Allow?", "exit 1") where the words do not say it already.
        if let detail = new.detail, detail != new.words { spoken.append(detail) }
        if new.isCurrent { spoken.append(ZembilMenuStrings.currentTab) }
        if new.unread { spoken.append(ZembilMenuStrings.unread) }
        setAccessibilityLabel(new.agent.map { $0 + " · " + new.title } ?? new.title)
        setAccessibilityValue(spoken.joined(separator: ", "))
        toolTip = new.detail == new.words ? nil : new.detail
        restyle()
        needsLayout = true
    }

    override func restyle() {
        super.restyle()
        title.textColor = row.parent == nil ? look.label : look.label2
        words.textColor = StateInk.colour(row.state, look: look)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        dot.backgroundColor = look.accent.cgColor
        dot.isHidden = !row.unread
        CATransaction.commit()
        if mark.mark.shape != nil { mark.mark.show(StateInk.shape(row.state), colors: StateInk.marks(look), animated: false) }
        tool.show(row.tool, ink: look.label2)
    }

    override func layout() {
        super.layout()
        let b = bounds
        let indent = row.parent == nil ? 0 : Self.paneIndent
        mark.frame = CGRect(x: 9 + indent, y: (b.height - 14) / 2, width: 14, height: 14)
        // The tool's column stays when a tab has no tool, so that every title starts at the same place.
        tool.frame = CGRect(x: 31 + indent, y: (b.height - 13) / 2, width: 13, height: 13)
        let x: CGFloat = 50 + indent
        var right = b.width - 10
        if !words.isHidden {
            let w = min(words.fittingWidth, b.width * 0.42)
            let h = ceil(words.intrinsicContentSize.height)
            words.frame = CGRect(x: right - w, y: (b.height - h) / 2 + 0.5, width: w, height: h)
            right -= w + 8
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        dot.frame = CGRect(x: right - 6, y: (b.height - 6) / 2, width: 6, height: 6)
        dot.cornerRadius = 3
        CATransaction.commit()
        if row.unread { right -= 12 }
        let h = ceil(title.intrinsicContentSize.height)
        title.frame = CGRect(x: x, y: (b.height - h) / 2, width: max(10, right - x), height: h)
    }
}

/// The accounts row: the active account and its two windows; a click opens the accounts panel.
@MainActor
final class AccountsRowView: MenuItemView {
    private(set) var accounts: ZembilMenuAccounts
    private let glyph = AccountsGlyphView()
    let name = MenuLabel(font: NSFont.systemFont(ofSize: 13, weight: .semibold))
    let usage = MenuLabel(font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular))
    private let chevron = NSImageView()
    static let height: CGFloat = 46

    init(accounts: ZembilMenuAccounts, look: PanelLook) {
        self.accounts = accounts
        super.init(action: .accounts, look: look)
        radius = 12
        chevron.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 10, weight: .semibold))
        for v in [glyph, name, usage, chevron] as [NSView] { addSubview(v) }
        setAccessibilityHelp(ZembilMenuStrings.accountsHelp)
        apply(accounts)
    }

    func apply(_ new: ZembilMenuAccounts) {
        accounts = new
        name.stringValue = new.name ?? AccountStrings.title
        usage.stringValue = new.usage
        glyph.fill = new.ring
        setAccessibilityLabel(new.spoken)
        restyle()
        needsLayout = true
    }

    override func plateColour(chosen: Bool) -> NSColor? { chosen ? look.cardHover : look.card }

    /// For tests: how far the glyph's ring is filled.
    var ringForTesting: Double? { glyph.fill }

    override func restyle() {
        super.restyle()
        let warn = MenuBarArt.warningColor(accounts.ringTone, dark: look.isDark)
        name.textColor = look.label
        usage.textColor = warn ?? look.label2
        glyph.ink = look.label
        glyph.accent = warn
        chevron.contentTintColor = look.label3
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.borderWidth = look.increasedContrast ? 1 : 0.5
        plate.borderColor = look.rim.cgColor
        CATransaction.commit()
    }

    /// The row's height in a panel this wide: one line of usage, or two for a line that does not fit on one.
    func preferredHeight(width: CGFloat) -> CGFloat { wraps(Self.usageWidth(width)) ? Self.height + 14 : Self.height }

    private static func usageWidth(_ width: CGFloat) -> CGFloat { width - 43 - 28 }
    private static func usageFont(_ size: CGFloat) -> NSFont { NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular) }

    /// A line that does not fit even a little smaller (no saved account is active, in Russian) goes onto two lines.
    private func wraps(_ width: CGFloat) -> Bool {
        ceil(NSAttributedString(string: accounts.usage, attributes: [.font: Self.usageFont(9.5)]).size().width) + 4 > width
    }

    override func layout() {
        super.layout()
        let b = bounds
        glyph.frame = CGRect(x: 11, y: (b.height - 22) / 2, width: 22, height: 22)
        chevron.frame = CGRect(x: b.width - 22, y: (b.height - 12) / 2, width: 10, height: 12)
        let x: CGFloat = 43, w = Self.usageWidth(b.width)
        name.frame = CGRect(x: x, y: 6, width: w, height: 17)
        if wraps(w) {
            usage.font = Self.usageFont(11)
            usage.maximumNumberOfLines = 2
            usage.lineBreakMode = .byWordWrapping
            usage.cell?.wraps = true
            usage.frame = CGRect(x: x, y: 24, width: w, height: 29)
            return
        }
        usage.maximumNumberOfLines = 1
        usage.lineBreakMode = .byTruncatingTail
        usage.cell?.wraps = false
        // A long line (no saved account is active, in German) gets smaller type before it would be cut.
        var size: CGFloat = 11
        usage.font = Self.usageFont(size)
        while usage.fittingWidth > w, size > 9.5 {
            size -= 0.5
            usage.font = Self.usageFont(size)
        }
        usage.frame = CGRect(x: x, y: 24, width: w, height: 15)
    }
}

/// The accounts' glyph (a person inside a ring of usage), as their menu bar item draws it.
@MainActor
final class AccountsGlyphView: NSView {
    var fill: Double? { didSet { needsDisplay = true } }
    var ink: NSColor = .labelColor { didSet { needsDisplay = true } }
    var accent: NSColor? { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) { MenuBarArt.glyph(in: bounds, fill: fill, ink: ink, accent: accent) }
}

/// A word in the footer (About, Tour, Quit ⌘Q).
@MainActor
final class FooterButton: MenuItemView {
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 12, weight: .regular))
    let key: MenuLabel?

    init(action: ZembilMenuAction, title text: String, spoken: String, key keyText: String? = nil, look: PanelLook) {
        key = keyText.map { MenuLabel($0, font: NSFont.systemFont(ofSize: 11.5)) }
        super.init(action: action, look: look)
        radius = 7
        title.stringValue = text
        addSubview(title)
        if let key { addSubview(key) }
        setAccessibilityLabel(spoken)
        restyle()
    }

    var preferredWidth: CGFloat { title.fittingWidth + 16 + (key.map { $0.fittingWidth + 6 } ?? 0) }

    override func restyle() {
        super.restyle()
        title.textColor = look.label2
        key?.textColor = look.label3
    }

    override func layout() {
        super.layout()
        let h = ceil(title.intrinsicContentSize.height)
        let tw = title.fittingWidth
        title.frame = CGRect(x: 8, y: (bounds.height - h) / 2, width: min(tw, bounds.width - 16), height: h)
        if let key {
            let kw = key.fittingWidth
            key.frame = CGRect(x: bounds.width - 8 - kw, y: (bounds.height - h) / 2 + 0.5, width: kw, height: h)
        }
    }
}

/// The warning that the global key is not wholly Zembil's ("F1 is in use by another app"), with its ways out under the words
/// as two small pills, as the island's notice and the settings' shortcut row offer them: "Use F2" (only while the other key
/// is free) and "Change Shortcut…" (the shortcut settings, recording). The words themselves choose nothing; VoiceOver reads
/// them as the group's label and finds the two buttons inside.
@MainActor
final class NoticeBox: NSView {
    private let plate = CALayer()
    private let icon = NSImageView()
    let text = MenuLabel(font: NSFont.systemFont(ofSize: 11.5))
    /// "Use F2"; hidden while that way is not offered.
    let useOther: NoticePill
    /// "Change Shortcut…".
    let change: NoticePill
    var look: PanelLook { didSet { restyle() } }
    static let pillHeight: CGFloat = 24
    static let pillGap: CGFloat = 6

    init(look: PanelLook) {
        self.look = look
        useOther = NoticePill(action: .hotKeyUseOther, look: look)
        change = NoticePill(action: .hotKey, look: look)
        super.init(frame: .zero)
        wantsLayer = true
        plate.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull()]
        plate.cornerCurve = .continuous
        plate.cornerRadius = 10
        layer?.addSublayer(plate)
        icon.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 12, weight: .medium))
        text.maximumNumberOfLines = 3
        text.lineBreakMode = .byWordWrapping
        text.cell?.wraps = true
        for v in [icon, text, useOther, change] as [NSView] { addSubview(v) }
        useOther.isHidden = true
        change.title.stringValue = HotKeyKitStrings.changeShortcut
        change.setAccessibilityLabel(HotKeyKitStrings.changeShortcut)
        change.setAccessibilityHelp(ZembilMenuStrings.hotKeyHelp)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    /// The words, and the key "Use …" offers (nil: only "Change Shortcut…").
    func set(_ words: String, alternative: String?) {
        text.stringValue = words
        setAccessibilityLabel(words)
        useOther.isHidden = alternative == nil
        if let alternative {
            let title = HotKeyKitStrings.use(alternative)
            useOther.title.stringValue = title
            useOther.setAccessibilityLabel(title)
        }
        needsLayout = true
    }

    /// The pills shown, first to last.
    var pills: [NoticePill] { [useOther, change].filter { !$0.isHidden } }

    private func textWidth(_ width: CGFloat) -> CGFloat { width - 44 }

    /// The pills' frames under the words: on one line when they fit, else one under the other.
    private func pillFrames(width: CGFloat, top: CGFloat) -> [CGRect] {
        let room = textWidth(width)
        let widths = pills.map { min(room, $0.preferredWidth) }
        let together = widths.reduce(0, +) + Self.pillGap * CGFloat(max(0, widths.count - 1))
        var frames: [CGRect] = []
        var x: CGFloat = 33, y = top
        for w in widths {
            if together > room, !frames.isEmpty {
                x = 33
                y += Self.pillHeight + Self.pillGap
            }
            frames.append(CGRect(x: x, y: y, width: w, height: Self.pillHeight))
            x += w + Self.pillGap
        }
        return frames
    }

    private func textHeight(width: CGFloat) -> CGFloat {
        ceil(text.sizeThatFits(NSSize(width: textWidth(width), height: 200)).height)
    }

    func preferredHeight(width: CGFloat) -> CGFloat {
        let th = textHeight(width: width)
        let pills = pillFrames(width: width, top: 8 + th + 6)
        return (pills.last?.maxY ?? (8 + th)) + 8
    }

    func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.backgroundColor = look.warning.withAlphaComponent(0.12).cgColor
        CATransaction.commit()
        icon.contentTintColor = look.warning
        text.textColor = look.label
        for pill in [useOther, change] { pill.look = look }
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.frame = bounds
        CATransaction.commit()
        let th = textHeight(width: bounds.width)
        icon.frame = CGRect(x: 11, y: 9, width: 16, height: 15)
        text.frame = CGRect(x: 33, y: 8, width: textWidth(bounds.width), height: th)
        for (pill, frame) in zip(pills, pillFrames(width: bounds.width, top: 8 + th + 6)) { pill.frame = frame }
    }
}

/// A way out of the key's problem: a small pill with a word, on the warning's tint.
@MainActor
final class NoticePill: MenuItemView {
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 11.5, weight: .medium))

    override init(action: ZembilMenuAction, look: PanelLook) {
        super.init(action: action, look: look)
        radius = 8
        addSubview(title)
        restyle()
    }

    var preferredWidth: CGFloat { title.fittingWidth + 18 }

    override func plateColour(chosen: Bool) -> NSColor? { chosen ? look.cardHover : look.card }

    override func restyle() {
        super.restyle()
        title.textColor = look.label
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.borderWidth = look.increasedContrast ? 1 : 0.5
        plate.borderColor = look.rim.cgColor
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        let h = ceil(title.intrinsicContentSize.height)
        title.frame = CGRect(x: 9, y: (bounds.height - h) / 2, width: max(0, bounds.width - 18), height: h)
    }
}

/// An update that waits, in one calm row under the header: "Zembil 0.3 is ready" with its pill, Restart Now, or "Zembil 0.3
/// is available" with View Update (docs/v2/updates.md). On the accent's tint, as the key's warning sits on the warning's.
/// The words and the pill share a line where it has room for both; otherwise the words wrap and the pill goes under them.
/// VoiceOver reads the headline and what it means ("It installs when you quit.") and finds the pill inside.
@MainActor
final class UpdateBox: NSView {
    private let plate = CALayer()
    private let icon = NSImageView()
    let text = MenuLabel(font: NSFont.systemFont(ofSize: 12, weight: .medium))
    /// Restart Now; shown for an update that waits for the quit.
    let restart: NoticePill
    /// View Update; shown for an update a scheduled check found while automatic installing is off.
    let view: NoticePill
    var look: PanelLook { didSet { restyle() } }
    private(set) var notice: ZembilMenuUpdate.Notice?
    static let lineHeight: CGFloat = 38

    init(look: PanelLook) {
        self.look = look
        restart = NoticePill(action: .restartToUpdate, look: look)
        view = NoticePill(action: .viewUpdate, look: look)
        super.init(frame: .zero)
        wantsLayer = true
        plate.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull(), "borderColor": NSNull()]
        plate.cornerCurve = .continuous
        plate.cornerRadius = 10
        layer?.addSublayer(plate)
        icon.imageScaling = .scaleProportionallyDown
        text.maximumNumberOfLines = 3
        text.lineBreakMode = .byWordWrapping
        text.cell?.wraps = true
        for v in [icon, text, restart, view] as [NSView] { addSubview(v) }
        view.isHidden = true
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func set(_ notice: ZembilMenuUpdate.Notice) {
        self.notice = notice
        text.stringValue = notice.headline
        let ready = notice.kind == .ready
        restart.isHidden = !ready
        view.isHidden = ready
        pill.title.stringValue = notice.button
        pill.setAccessibilityLabel(notice.button)
        pill.setAccessibilityHelp(notice.detail)
        setAccessibilityLabel(notice.headline)
        setAccessibilityHelp(notice.detail)
        toolTip = notice.detail
        // Ready: the arrow has landed; available: it is still to come.
        icon.image = NSImage(systemSymbolName: ready ? "arrow.down.circle.fill" : "arrow.down.circle", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .medium))
        needsLayout = true
    }

    /// The pill shown.
    var pill: NoticePill { notice?.kind == .available ? view : restart }
    var pills: [NoticePill] { [pill] }

    /// The words' room beside the pill on one line.
    private func lineRoom(_ width: CGFloat) -> CGFloat { width - 33 - 10 - min(pill.preferredWidth, width - 44) - 8 }
    private func oneLine(_ width: CGFloat) -> Bool { text.fittingWidth <= lineRoom(width) }
    private func textHeight(width: CGFloat) -> CGFloat { ceil(text.sizeThatFits(NSSize(width: width - 44, height: 200)).height) }

    func preferredHeight(width: CGFloat) -> CGFloat {
        oneLine(width) ? Self.lineHeight : 8 + textHeight(width: width) + 6 + NoticeBox.pillHeight + 8
    }

    func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.backgroundColor = look.accent.withAlphaComponent(look.isDark ? 0.16 : 0.12).cgColor
        plate.borderWidth = look.increasedContrast ? 1 : 0
        plate.borderColor = look.accent.withAlphaComponent(0.6).cgColor
        CATransaction.commit()
        icon.contentTintColor = look.accent
        text.textColor = look.label
        for p in [restart, view] { p.look = look }
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.frame = bounds
        CATransaction.commit()
        let w = bounds.width
        let pw = min(pill.preferredWidth, w - 44)
        if oneLine(w) {
            let h = ceil(text.intrinsicContentSize.height)
            icon.frame = CGRect(x: 11, y: (bounds.height - 16) / 2, width: 16, height: 16)
            text.frame = CGRect(x: 33, y: (bounds.height - h) / 2, width: lineRoom(w), height: h)
            pill.frame = CGRect(x: w - 8 - pw, y: (bounds.height - NoticeBox.pillHeight) / 2, width: pw, height: NoticeBox.pillHeight)
        } else {
            let th = textHeight(width: w)
            icon.frame = CGRect(x: 11, y: 9, width: 16, height: 16)
            text.frame = CGRect(x: 33, y: 8, width: w - 44, height: th)
            pill.frame = CGRect(x: 33, y: 8 + th + 6, width: pw, height: NoticeBox.pillHeight)
        }
    }
}

/// "Check for Updates…" under the hairline, a quiet line as the footer's words are. While a check runs it stays, dimmed,
/// and chooses nothing (Sparkle's window says how the check goes); while an update waits for the quit it is not there.
@MainActor
final class CheckRow: MenuItemView {
    private let icon = NSImageView()
    let title = MenuLabel(font: NSFont.systemFont(ofSize: 12, weight: .regular))
    var enabled = true {
        didSet {
            guard enabled != oldValue else { return }
            setAccessibilityEnabled(enabled)
            restyle()
        }
    }

    init(look: PanelLook) {
        super.init(action: .checkForUpdates, look: look)
        radius = 7
        icon.image = NSImage(systemSymbolName: "arrow.triangle.2.circlepath", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .medium))
        icon.imageScaling = .scaleProportionallyDown
        addSubview(icon)
        addSubview(title)
        restyle()
    }

    func set(_ words: String, enabled: Bool) {
        title.stringValue = words
        setAccessibilityLabel(words)
        self.enabled = enabled
        needsLayout = true
    }

    var preferredWidth: CGFloat { 8 + 15 + 5 + title.fittingWidth + 8 }

    override func act() { if enabled { super.act() } }

    override func restyle() {
        super.restyle()
        let ink = enabled ? look.label2 : look.label3
        title.textColor = ink
        icon.contentTintColor = ink
        title.alphaValue = enabled ? 1 : 0.7
    }

    override func layout() {
        super.layout()
        let h = ceil(title.intrinsicContentSize.height)
        icon.frame = CGRect(x: 8, y: (bounds.height - 14) / 2, width: 15, height: 14)
        title.frame = CGRect(x: 28, y: (bounds.height - h) / 2, width: max(0, min(title.fittingWidth, bounds.width - 36)), height: h)
    }
}

/// The header's speaker, top right: the notch's sounds play (a speaker with waves) or are muted (a speaker struck through).
/// A press mutes them or brings them back, as the classic menu's "Mute Sounds" / "Unmute Sounds" and the settings' "Play
/// sounds" do; the tooltip and VoiceOver say what a press does.
@MainActor
final class SoundButton: MenuItemView {
    private let icon = NSImageView()
    static let side: CGFloat = 28
    private(set) var on = true

    init(look: PanelLook) {
        super.init(action: .toggleSounds, look: look)
        radius = 8
        icon.imageScaling = .scaleProportionallyDown
        addSubview(icon)
        set(on: true)
    }

    func set(on: Bool) {
        self.on = on
        // l10n-scan: off (SF Symbols' names)
        icon.image = NSImage(systemSymbolName: on ? "speaker.wave.2.fill" : "speaker.slash.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .medium))
        // l10n-scan: on
        let words = on ? ZembilMenuStrings.muteSounds : ZembilMenuStrings.unmuteSounds
        toolTip = words
        setAccessibilityLabel(words)
        restyle()
    }

    override func restyle() {
        super.restyle()
        // Muted is a state worth seeing: the struck speaker keeps the label's colour, the playing one is quieter.
        icon.contentTintColor = on ? look.label2 : look.label
    }

    override func layout() {
        super.layout()
        icon.frame = CGRect(x: (bounds.width - 18) / 2, y: (bounds.height - 16) / 2, width: 18, height: 16)
    }
}
