import AppKit

/// Springs for layer properties, started from where the layer is now, so a change in mid-flight turns without a jump.
/// Under Reduce Motion the value is set at once (a cross-fade where something appears).
@MainActor
enum Spring {
    static func set(_ layer: CALayer, _ keyPath: String, to value: Any, animated: Bool, reduced: Bool, damping: CGFloat = 26, stiffness: CGFloat = 300) {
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
        a.mass = 1
        a.duration = a.settlingDuration
        layer.add(a, forKey: keyPath)
    }

    static func fade(_ layer: CALayer, to opacity: Float, animated: Bool, duration: CFTimeInterval = 0.22) {
        let from = layer.presentation()?.opacity ?? layer.opacity
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = opacity
        CATransaction.commit()
        guard animated else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = from
        a.toValue = opacity
        a.duration = duration
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(a, forKey: "opacity")
    }
}

/// Where the keyboard's focus came from (the checker of fix/v2-accounts-menubar: the panel took the keyboard on open and
/// AppKit gave the first switch the focus, unseen, so a stray Space turned an account out of auto-switch).
@MainActor
enum KeyboardFocus {
    /// The event being handled; tests give their own (`NSApp.currentEvent` is nil there).
    static var currentEvent: () -> NSEvent? = { NSApp?.currentEvent }

    /// A mouse button event is being handled: a click is moving the focus, not the keyboard (Tab, Shift-Tab) or code.
    static var isClicking: Bool {
        guard let event = currentEvent() else { return false }
        switch event.type {
        case .leftMouseDown, .leftMouseUp, .leftMouseDragged, .rightMouseDown, .rightMouseUp, .rightMouseDragged,
             .otherMouseDown, .otherMouseUp, .otherMouseDragged:
            return true
        default:
            return false
        }
    }
}

/// A view that holds our controls and walks its own reading order with Tab (the settings window's account cards): asked
/// where the keyboard goes when one of its controls hides while it has it. nil: nowhere (AppKit makes the window the
/// first responder).
@MainActor
public protocol KeyViewOrder: NSView {
    func keyView(after view: NSView) -> NSView?
}

/// One of our own controls that the keyboard can reach. It shows the system's focus ring only when the keyboard brought
/// the focus there, as macOS shows focus for keyboard navigation; a click that makes it first responder (a switch, a
/// choice, a slider keep the keyboard for Space and the arrows) shows no ring, and a click on it hides the ring.
@MainActor
class FocusableControl: NSView {
    /// The ring is showing: the keyboard put the focus here.
    private(set) var showsFocusRing = false
    /// The ring's shape in the view's coordinates: a capsule around the bounds unless the control says otherwise.
    var focusRingShape: NSBezierPath { NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2) }

    override func becomeFirstResponder() -> Bool {
        guard super.becomeFirstResponder() else { return false }
        setFocusRing(!KeyboardFocus.isClicking)
        return true
    }

    override func resignFirstResponder() -> Bool {
        guard super.resignFirstResponder() else { return false }
        setFocusRing(false)
        return true
    }

    /// A click on the control: the focus may stay, the ring goes (it is the keyboard's).
    func clickedForFocus() {
        if showsFocusRing { setFocusRing(false) }
    }

    private func setFocusRing(_ on: Bool) {
        showsFocusRing = on
        noteFocusRingMaskChanged()
        // Tab may land on a control scrolled out of sight.
        if on { scrollToVisible(focusRingShape.bounds.insetBy(dx: -8, dy: -8)) }
    }

    /// AppKit hands the keyboard of a control that hides to its `nextValidKeyView`: in the accounts panel that is the key
    /// view loop Tab walks there. In a view that walks its own reading order (`KeyViewOrder`: the settings window's account
    /// cards) AppKit's loop is not that order (a card's "Switch" that hid sent the keyboard back to the first card's switch);
    /// there the keyboard goes on to the stop that reads next, as Tab would take it (review of feat/acct-settings).
    override var nextValidKeyView: NSView? {
        if isHiddenOrHasHiddenAncestor, let order = enclosingKeyViewOrder { return order.keyView(after: self) }
        return super.nextValidKeyView
    }

    private var enclosingKeyViewOrder: (any KeyViewOrder)? {
        var view = superview
        while let next = view, !(next is any KeyViewOrder) { view = next.superview }
        return view as? any KeyViewOrder
    }

    override var focusRingMaskBounds: NSRect { showsFocusRing ? focusRingShape.bounds : .zero }
    override func drawFocusRingMask() {
        if showsFocusRing { focusRingShape.fill() }
    }
}

/// A thin usage bar: a track, a fill that springs to its value, and a fine mark where auto-switch moves on.
@MainActor
final class UsageBar: NSView {
    private let track = CALayer(), fill = CALayer(), mark = CALayer()
    private var fraction: Double?
    private var line: Double = 0.9
    var style: AccountStyle { didSet { recolor() } }
    private var color = NSColor.systemBlue

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(track)
        track.addSublayer(fill)
        layer?.addSublayer(mark)
        track.masksToBounds = true
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        recolor()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 5) }

    func set(fraction: Double?, line: Double, color: NSColor, animated: Bool) {
        self.fraction = fraction
        self.line = line
        self.color = color
        recolor()
        place(animated: animated)
    }

    private func recolor() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        track.backgroundColor = style.track.cgColor
        fill.backgroundColor = color.cgColor
        mark.backgroundColor = style.label3.cgColor
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        place(animated: false)
    }

    private func place(animated: Bool) {
        let h: CGFloat = 5, w = bounds.width
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        track.frame = CGRect(x: 0, y: (bounds.height - h) / 2, width: w, height: h)
        track.cornerRadius = h / 2
        fill.cornerRadius = h / 2
        fill.position = CGPoint(x: 0, y: h / 2)
        fill.bounds.size.height = h
        // The mark sits just past the line, a hair taller than the track.
        mark.frame = CGRect(x: (w * line).rounded() - 0.5, y: (bounds.height - h) / 2 - 2, width: 1, height: h + 4)
        mark.opacity = fraction == nil ? 0 : 0.9
        CATransaction.commit()
        let target = fraction.map { max(h, w * $0) } ?? 0
        Spring.set(fill, "bounds.size.width", to: target, animated: animated, reduced: style.reducedMotion, damping: 24, stiffness: 220)
    }
}

/// A small on/off switch drawn as glass: the knob springs across, the track fills with the accent.
@MainActor
final class GlassSwitch: FocusableControl {
    private let trackLayer = CALayer(), knob = CALayer()
    private(set) var isOn = false
    var isEnabled = true { didSet { alphaValue = isEnabled ? 1 : 0.45 } }
    var onChange: ((Bool) -> Void)?
    var style: AccountStyle { didSet { redraw(animated: false) } }
    var label = "" { didSet { setAccessibilityLabel(label) } }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: NSRect(x: 0, y: 0, width: 28, height: 16))
        wantsLayer = true
        layer?.addSublayer(trackLayer)
        layer?.addSublayer(knob)
        knob.shadowColor = NSColor.black.cgColor
        knob.shadowOpacity = 0.25
        knob.shadowRadius = 1.5
        knob.shadowOffset = CGSize(width: 0, height: -0.5)
        setAccessibilityElement(true)
        setAccessibilityRole(.checkBox)
        setAccessibilitySubrole(.switch)
        redraw(animated: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: NSSize { NSSize(width: 28, height: 16) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { isEnabled }

    func set(_ on: Bool, animated: Bool) {
        guard on != isOn else { return }
        isOn = on
        redraw(animated: animated)
    }

    override func layout() {
        super.layout()
        redraw(animated: false)
    }

    private func redraw(animated: Bool) {
        let b = bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trackLayer.frame = b
        trackLayer.cornerRadius = b.height / 2
        trackLayer.borderWidth = style.increasedContrast ? 1 : 0.5
        trackLayer.borderColor = style.hairline.cgColor
        let d = b.height - 4
        knob.bounds = CGRect(x: 0, y: 0, width: d, height: d)
        knob.cornerRadius = d / 2
        knob.backgroundColor = NSColor.white.cgColor
        CATransaction.commit()
        let color = isOn ? style.accent.cgColor : style.track.cgColor
        if animated && !style.reducedMotion {
            let a = CABasicAnimation(keyPath: "backgroundColor")
            a.fromValue = trackLayer.presentation()?.backgroundColor ?? trackLayer.backgroundColor
            a.toValue = color
            a.duration = 0.2
            trackLayer.add(a, forKey: "backgroundColor")
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trackLayer.backgroundColor = color
        CATransaction.commit()
        let x = isOn ? b.width - 2 - d / 2 : 2 + d / 2
        Spring.set(knob, "position", to: NSValue(point: CGPoint(x: x, y: b.height / 2)), animated: animated, reduced: style.reducedMotion, damping: 20, stiffness: 340)
        setAccessibilityValue(isOn)
    }

    override func mouseDown(with event: NSEvent) {
        clickedForFocus()
        guard isEnabled else { return }
        toggle()
    }

    /// Space toggles; not while hidden (it may keep the keyboard after it hid, until Tab moves on).
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49 && isEnabled && !event.isARepeat && !isHiddenOrHasHiddenAncestor { toggle() } else if event.keyCode != 49 { super.keyDown(with: event) }
    }

    override func accessibilityPerformPress() -> Bool {
        guard isEnabled else { return false }
        toggle()
        return true
    }

    private func toggle() {
        isOn.toggle()
        redraw(animated: true)
        onChange?(isOn)
    }
}

/// A capsule button. `primary` is filled with the accent; otherwise a quiet glass capsule. Springs on press. In the
/// accounts panel (a menu-like panel that holds the keyboard) and in the settings window (`takesKeyboard`) Tab reaches it
/// and Return or Space presses it; a click never gives it the focus, so a stray key after a click never presses it again.
/// Elsewhere it never takes the keyboard from the terminal.
@MainActor
final class PillButton: FocusableControl {
    enum Kind { case primary, quiet, plain }

    private let background = CALayer()
    private let title: Label
    private let icon = NSImageView()
    private let spinner = CAShapeLayer()
    private var hovering = false, pressing = false
    var kind: Kind { didSet { redraw() } }
    var style: AccountStyle { didSet { redraw() } }
    var isEnabled = true { didSet { redraw() } }
    var isBusy = false { didSet { if isBusy != oldValue { busyChanged() } } }
    var onPress: (() -> Void)?
    /// Tab may bring the keyboard here outside the accounts panel too: the settings window, a window that takes typing
    /// (feat/acct-settings).
    var takesKeyboard = false

    init(_ text: String, symbol: String? = nil, kind: Kind, style: AccountStyle) {
        self.kind = kind
        self.style = style
        title = Label(text, font: AccountStyle.button)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(background)
        if let symbol {
            icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
            icon.wantsLayer = true
            addSubview(icon)
        }
        addSubview(title)
        spinner.fillColor = nil
        spinner.lineWidth = 1.6
        spinner.lineCap = .round
        spinner.strokeEnd = 0.7
        spinner.opacity = 0
        layer?.addSublayer(spinner)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(text)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        redraw()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    var text: String {
        get { title.stringValue }
        set {
            title.stringValue = newValue
            setAccessibilityLabel(newValue)
            invalidateIntrinsicContentSize()
            needsLayout = true
        }
    }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var acceptsFirstResponder: Bool { (window is HangingPanel || takesKeyboard) && isEnabled && !isBusy && !KeyboardFocus.isClicking }

    private var hasIcon: Bool { icon.image != nil }
    /// A symbol without words (the panel's gear, the section's rules button): a round 24 pt button with the symbol in its
    /// middle. It used to keep the room of the empty title and the gap after the symbol, so the symbol sat 3 pt left of
    /// its circle (owner, 2026-12-18).
    var isIconOnly: Bool { hasIcon && title.stringValue.isEmpty }
    override var intrinsicContentSize: NSSize {
        if isIconOnly { return NSSize(width: 24 + (isBusy ? 16 : 0), height: 24) }
        let pad: CGFloat = kind == .plain ? 4 : 12
        let iconW: CGFloat = hasIcon ? 15 : 0
        let busyW: CGFloat = isBusy ? 16 : 0
        return NSSize(width: ceil(title.fittingWidth + 2 * pad + iconW + busyW), height: 24)
    }

    override func layout() {
        super.layout()
        let b = bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        background.bounds = CGRect(origin: .zero, size: b.size)
        background.position = CGPoint(x: b.midX, y: b.midY)
        background.cornerRadius = b.height / 2
        let pad: CGFloat = kind == .plain ? 4 : 12
        var x = pad
        if isBusy {
            spinner.frame = CGRect(x: x, y: (b.height - 11) / 2, width: 11, height: 11)
            spinner.path = CGPath(ellipseIn: CGRect(x: 0.8, y: 0.8, width: 9.4, height: 9.4), transform: nil)
            x += 16
        }
        CATransaction.commit()
        if isIconOnly {
            let left: CGFloat = isBusy ? 16 : 0
            icon.frame = CGRect(x: left + (b.width - left - 13) / 2, y: (b.height - 13) / 2, width: 13, height: 13)
            title.frame = .zero
            return
        }
        if hasIcon {
            icon.frame = CGRect(x: x, y: (b.height - 13) / 2, width: 13, height: 13)
            x += 15
        }
        let h = ceil(title.intrinsicContentSize.height)
        title.frame = CGRect(x: x, y: (b.height - h) / 2, width: max(0, b.width - x - pad + 1), height: h)
    }

    private func redraw() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let s = style
        switch kind {
        case .primary:
            background.backgroundColor = s.accent.withAlphaComponent(hovering ? 1 : 0.9).cgColor
            background.borderWidth = 0
            title.textColor = s.dark ? NSColor(white: 0.06, alpha: 1) : .white
        case .quiet:
            background.backgroundColor = (hovering ? s.cardHover : s.card).cgColor
            background.borderWidth = s.increasedContrast ? 1 : 0.5
            background.borderColor = s.hairline.cgColor
            title.textColor = s.label
        case .plain:
            background.backgroundColor = hovering ? s.accent.withAlphaComponent(s.dark ? 0.14 : 0.1).cgColor : NSColor.clear.cgColor
            background.borderWidth = 0
            title.textColor = s.accent
        }
        icon.contentTintColor = title.textColor
        spinner.strokeColor = title.textColor?.cgColor
        CATransaction.commit()
        alphaValue = isEnabled ? 1 : 0.42
        setAccessibilityEnabled(isEnabled)
    }

    private func busyChanged() {
        invalidateIntrinsicContentSize()
        needsLayout = true
        superview?.needsLayout = true
        Spring.fade(spinner, to: isBusy ? 1 : 0, animated: true)
        if isBusy && !style.reducedMotion {
            let spin = CABasicAnimation(keyPath: "transform.rotation.z")
            spin.fromValue = 0
            spin.toValue = -2 * Double.pi
            spin.duration = 0.9
            spin.repeatCount = .infinity
            spinner.add(spin, forKey: "spin")
        } else {
            spinner.removeAnimation(forKey: "spin")
        }
    }

    override func mouseEntered(with event: NSEvent) { hovering = true; redraw() }
    override func mouseExited(with event: NSEvent) { hovering = false; redraw(); press(false) }

    override func mouseDown(with event: NSEvent) {
        clickedForFocus()
        guard isEnabled, !isBusy else { return }
        press(true)
    }

    override func mouseUp(with event: NSEvent) {
        guard pressing else { return }
        press(false)
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onPress?() }
    }

    /// Return, Enter or Space while it has the focus: once per press. Not while hidden: a button that hid with the keyboard
    /// on it (a card's "Switch" once its account is the active one, "Keep" once pressed) keeps it until Tab moves on, and a
    /// key there must not press what is no longer seen.
    override func keyDown(with event: NSEvent) {
        guard [36, 76, 49].contains(event.keyCode) else { return super.keyDown(with: event) }
        guard isEnabled, !isBusy, !event.isARepeat, !isHiddenOrHasHiddenAncestor else { return }
        onPress?()
    }

    override func accessibilityPerformPress() -> Bool {
        guard isEnabled, !isBusy else { return false }
        onPress?()
        return true
    }

    private func press(_ down: Bool) {
        guard down != pressing else { return }
        pressing = down
        // The capsule gives under the finger; the title stays put and sharp.
        Spring.set(background, "transform.scale", to: down ? 0.94 : 1, animated: true, reduced: style.reducedMotion, damping: 18, stiffness: 420)
    }
}

/// The account's initials on a disc in its own tone.
@MainActor
final class Monogram: NSView {
    private let disc = CALayer()
    private let letters: Label

    init(style: AccountStyle) {
        letters = Label("", font: AccountStyle.monogram(11.5))
        letters.alignment = .center
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(disc)
        addSubview(letters)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func set(initials: String, tone: NSColor, style: AccountStyle) {
        letters.stringValue = initials
        letters.textColor = tone
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.backgroundColor = tone.withAlphaComponent(style.dark ? 0.18 : 0.14).cgColor
        disc.borderColor = tone.withAlphaComponent(style.increasedContrast ? 0.9 : 0.35).cgColor
        disc.borderWidth = style.increasedContrast ? 1 : 0.5
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.frame = bounds
        disc.cornerRadius = bounds.width / 2
        CATransaction.commit()
        let h = ceil(letters.intrinsicContentSize.height)
        letters.frame = CGRect(x: 0, y: (bounds.height - h) / 2, width: bounds.width, height: h)
    }
}
