import AccountKit
import AppKit

/// One account: who it is, its plan, how much of its 5-hour and weekly limits is used and when they reset, how long its
/// login lasts still, whether it is the one Claude Code uses, a switch button, and whether auto-switch may use it. Raised
/// glass lit from above; the active account's edge takes the accent. Lifts a little under the pointer. A note that does not
/// fit beside the footer's controls gets its own lines above them, and the card grows.
@MainActor
public final class AccountCardView: NSView {
    /// The height without a note of its own lines.
    public static let height: CGFloat = 184
    static let pad: CGFloat = 14
    /// Where the bars end, from the top.
    static let barsBottom: CGFloat = 114
    /// Over the login's line, and between it and the footer.
    static let loginGap: CGFloat = 8
    static let noteLines = 3

    public private(set) var model: AccountCardModel
    var style: AccountStyle { didSet { restyle() } }

    public var onSwitch: ((AccountID) -> Void)?
    public var onRotation: ((AccountID, Bool) -> Void)?
    public var onSignInAgain: ((AccountID) -> Void)?
    public var onRename: ((AccountID, String) -> Void)?
    public var onRemove: ((AccountID) -> Void)?
    /// The card changed on its own (the removal question came or went): its preferred height may differ now.
    public var onHeightChange: (() -> Void)?

    private let plate = CALayer(), sheen = CAGradientLayer(), glow = CAGradientLayer()
    private let monogram: Monogram
    private let name: Label, email: Label, planChip = CALayer(), plan: Label
    private let activeMark = CALayer(), activeDot = CALayer(), activeText: Label
    private var rows: [(label: Label, figure: Label, bar: UsageBar)] = []
    private let rotation: GlassSwitch, rotationLabel: Label
    private let switchButton: PillButton
    private let note: Label
    /// How long the login lasts still, under the bars, always; "Renew sign-in…" at its end when it is time to.
    let login: LoginLineView
    private let nameField = NSTextField()
    private var confirmRemove = false
    private let removeButton: PillButton, keepButton: PillButton
    private var hovering = false

    public init(model: AccountCardModel, theme: AccountTheme) {
        self.model = model
        let style = AccountStyle(theme: theme)
        self.style = style
        monogram = Monogram(style: style)
        name = Label(font: AccountStyle.name)
        email = Label(font: AccountStyle.detail)
        plan = Label(font: AccountStyle.chip)
        activeText = Label(AccountStrings.active, font: AccountStyle.chip)
        rotation = GlassSwitch(style: style)
        rotationLabel = Label(AccountStrings.inAutoSwitch, font: AccountStyle.detail)
        switchButton = PillButton(AccountStrings.switchTo, kind: .primary, style: style)
        removeButton = PillButton(AccountStrings.remove, kind: .primary, style: style)
        keepButton = PillButton(AccountStrings.keep, kind: .plain, style: style)
        note = Label(font: AccountStyle.detail)
        login = LoginLineView(style: style)
        super.init(frame: NSRect(x: 0, y: 0, width: 360, height: Self.height))
        wantsLayer = true
        guard let layer else { return }
        layer.addSublayer(plate)
        layer.addSublayer(sheen)
        layer.addSublayer(glow)
        sheen.startPoint = CGPoint(x: 0.5, y: 0)
        sheen.endPoint = CGPoint(x: 0.5, y: 0.6)
        glow.type = .radial
        glow.startPoint = CGPoint(x: 0.12, y: 0)
        glow.endPoint = CGPoint(x: 0.9, y: 1.1)
        planChip.cornerRadius = 8
        activeMark.cornerRadius = 9
        activeDot.cornerRadius = 3
        layer.addSublayer(planChip)
        layer.addSublayer(activeMark)
        layer.addSublayer(activeDot)
        for v in [monogram, name, email, plan, activeText, login, rotation, rotationLabel, switchButton, note, removeButton, keepButton] as [NSView] { addSubview(v) }
        login.onPress = { [weak self] in self?.renewSignIn() }
        rotation.label = AccountStrings.inAutoSwitch
        rotation.onChange = { [weak self] on in
            guard let self else { return }
            self.onRotation?(self.model.id, on)
        }
        switchButton.onPress = { [weak self] in
            guard let self else { return }
            switch self.model.phase {
            case .needsSignIn: self.onSignInAgain?(self.model.id)
            default: self.onSwitch?(self.model.id)
            }
        }
        removeButton.onPress = { [weak self] in
            guard let self else { return }
            self.confirmRemove = false
            self.onRemove?(self.model.id)
        }
        keepButton.onPress = { [weak self] in self?.setConfirmRemove(false) }
        nameField.isHidden = true
        nameField.font = AccountStyle.name
        nameField.focusRingType = .none
        nameField.isBezeled = false
        nameField.drawsBackground = false
        nameField.target = self
        nameField.action = #selector(commitName)
        addSubview(nameField)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        apply(model, animated: false)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override public var isFlipped: Bool { true }
    override public func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    public var theme: AccountTheme {
        get { style.theme }
        set { style = AccountStyle(theme: newValue, increasedContrast: style.increasedContrast, reducedTransparency: style.reducedTransparency, reducedMotion: style.reducedMotion) }
    }

    /// The card's buttons take the keyboard from Tab outside the accounts panel too (the settings window).
    var takesKeyboard = false {
        didSet { for b in [login.button, switchButton, removeButton, keepButton] { b.takesKeyboard = takesKeyboard } }
    }

    /// What Tab reaches on the card, in reading order: "Renew sign-in…" while the login ends soon, then the footer from left
    /// to right (the auto-switch switch, then the button: Switch or Sign in again; while the removal question shows, Keep
    /// then Remove). Hidden or dimmed ones are left out.
    var keyViews: [NSView] {
        ([login.button, rotation, switchButton, keepButton, removeButton] as [NSView]).filter { !$0.isHidden && $0.acceptsFirstResponder }
    }

    func setStyle(theme: AccountTheme, options: DisplayOptions) {
        let next = AccountStyle(theme: theme, options: options)
        if next.theme != style.theme || next.increasedContrast != style.increasedContrast || next.reducedTransparency != style.reducedTransparency
            || next.reducedMotion != style.reducedMotion { style = next }
    }

    // MARK: content

    public func apply(_ model: AccountCardModel, animated: Bool) {
        let wasActive = self.model.isActive
        self.model = model
        name.stringValue = model.name
        email.stringValue = model.email
        plan.stringValue = model.plan ?? ""
        monogram.set(initials: model.initials, tone: style.tone(for: model.id), style: style)
        while rows.count < model.windows.count {
            let row = (Label(font: AccountStyle.detail), Label(font: AccountStyle.figure), UsageBar(style: style))
            row.1.alignment = .right
            [row.0, row.1, row.2].forEach { addSubview($0) }
            rows.append(row)
        }
        while rows.count > model.windows.count {
            let row = rows.removeLast()
            [row.label, row.figure, row.bar].forEach { $0.removeFromSuperview() }
        }
        for (row, w) in zip(rows, model.windows) {
            row.label.stringValue = w.caption.isEmpty ? w.label : "\(w.label) · \(w.caption)"
            row.figure.stringValue = w.percentText
            // A limit the account does not have is its quiet line alone, never an empty bar.
            row.bar.isHidden = !w.hasLimit
            row.bar.set(fraction: w.fraction, line: w.line, color: style.fill(percent: w.percent ?? 0, line: w.line * 100), animated: animated)
        }
        rotation.set(model.inRotation, animated: animated)
        rotation.isEnabled = model.canChangeRotation
        rotationLabel.alphaValue = model.canChangeRotation ? 1 : 0.45
        switch model.phase {
        case .idle:
            switchButton.text = AccountStrings.switchTo
            switchButton.kind = .primary
            switchButton.isBusy = false
        case .switching:
            switchButton.text = AccountStrings.switching
            switchButton.isBusy = true
        case .needsSignIn:
            switchButton.text = AccountStrings.signInAgain
            switchButton.kind = .quiet
            switchButton.isBusy = false
        }
        switchButton.isEnabled = model.phase == .needsSignIn ? model.canSignIn : model.canSwitch
        login.set(model.login, action: model.login.tone == .soon ? AccountStrings.renewSignIn : nil, enabled: model.canSignIn)
        setAccessibilityLabel(model.accessibility)
        setAccessibilityHelp(model.login.help)
        if wasActive != model.isActive { restyle(animated: animated) }
        updateVisibility()
        needsLayout = true
    }

    /// What the note says: the removal question, or how old the reading is. (A login that is over says so on its own line.)
    private var noteText: String {
        if confirmRemove { return AccountStrings.removeQuestion(model.name) }
        return model.phase == .idle ? model.age ?? "" : ""
    }

    private var noteColor: NSColor { confirmRemove ? style.label : style.label3 }

    private func updateVisibility() {
        let active = model.isActive
        // The active account has nothing to switch to, but its login can die too (Claude Code gave it up).
        switchButton.isHidden = confirmRemove || (active && model.phase == .idle)
        rotation.isHidden = confirmRemove
        rotationLabel.isHidden = confirmRemove
        removeButton.isHidden = !confirmRemove
        keepButton.isHidden = !confirmRemove
        note.stringValue = noteText
        note.textColor = noteColor
        note.isHidden = note.stringValue.isEmpty
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        activeMark.isHidden = !active
        activeDot.isHidden = !active
        activeText.isHidden = !active
        planChip.isHidden = model.plan == nil
        plan.isHidden = model.plan == nil
        CATransaction.commit()
    }

    private func restyle(animated: Bool = false) {
        let s = style
        CATransaction.begin()
        CATransaction.setDisableActions(!animated)
        CATransaction.setAnimationDuration(s.reducedMotion ? 0.15 : 0.35)
        plate.backgroundColor = (hovering ? s.cardHover : s.card).cgColor
        plate.shadowColor = s.shadow.cgColor
        plate.shadowOpacity = 1
        plate.shadowRadius = hovering ? 14 : 8
        plate.shadowOffset = CGSize(width: 0, height: hovering ? -5 : -2)
        plate.borderColor = (model.isActive ? s.activeRim : s.rim).cgColor
        plate.borderWidth = model.isActive || s.increasedContrast ? 1.5 : 1
        sheen.colors = s.sheen
        glow.colors = model.isActive && !s.increasedContrast ? [s.activeGlow.cgColor, s.activeGlow.withAlphaComponent(0).cgColor] : [NSColor.clear.cgColor, NSColor.clear.cgColor]
        planChip.backgroundColor = s.track.cgColor
        planChip.borderColor = s.hairline.cgColor
        planChip.borderWidth = 0.5
        activeMark.backgroundColor = s.accent.withAlphaComponent(s.dark ? 0.16 : 0.12).cgColor
        activeDot.backgroundColor = s.accent.cgColor
        CATransaction.commit()
        name.textColor = s.label
        email.textColor = s.label2
        plan.textColor = s.label2
        activeText.textColor = s.accent
        rotationLabel.textColor = s.label2
        note.textColor = noteColor
        for row in rows {
            row.label.textColor = s.label2
            row.figure.textColor = s.label
            row.bar.style = s
        }
        rotation.style = s
        login.style = s
        switchButton.style = s
        removeButton.style = s
        keepButton.style = s
        monogram.set(initials: model.initials, tone: s.tone(for: model.id), style: s)
        nameField.textColor = s.label
        for (row, w) in zip(rows, model.windows) {
            row.bar.set(fraction: w.fraction, line: w.line, color: s.fill(percent: w.percent ?? 0, line: w.line * 100), animated: false)
        }
    }

    // MARK: layout

    override public func layout() {
        super.layout()
        let b = bounds, p = Self.pad, w = b.width
        let radius = style.cardRadius
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in [plate, sheen, glow] as [CALayer] {
            l.frame = b
            l.cornerRadius = radius
            l.cornerCurve = .continuous
        }
        glow.masksToBounds = true
        sheen.masksToBounds = true
        plate.shadowPath = CGPath(roundedRect: b, cornerWidth: radius, cornerHeight: radius, transform: nil)
        CATransaction.commit()

        monogram.frame = CGRect(x: p, y: p, width: 30, height: 30)
        let textX = p + 30 + 10
        // The active mark on the right of the first line.
        var right = w - p
        if model.isActive {
            let tw = activeText.fittingWidth
            let markW = tw + 22
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            activeMark.frame = CGRect(x: right - markW, y: p - 1, width: markW, height: 18)
            activeDot.frame = CGRect(x: right - markW + 8, y: p + 5, width: 6, height: 6)
            CATransaction.commit()
            activeText.frame = CGRect(x: right - markW + 17, y: p + 1, width: tw + 2, height: 14)
            right -= markW + 8
        }
        let planW = model.plan == nil ? 0 : plan.fittingWidth + 12
        let nameW = min(name.fittingWidth + 2, max(40, right - textX - (planW > 0 ? planW + 6 : 0)))
        name.frame = CGRect(x: textX, y: p - 1, width: nameW, height: 17)
        nameField.frame = name.frame.insetBy(dx: -2, dy: 0)
        if planW > 0 {
            let chip = CGRect(x: textX + nameW + 6, y: p, width: planW, height: 16)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            planChip.frame = chip
            CATransaction.commit()
            plan.frame = CGRect(x: chip.minX + 6, y: chip.minY + 1.5, width: planW - 11, height: 13)
        }
        email.frame = CGRect(x: textX, y: p + 17, width: max(0, w - textX - p), height: 15)

        var y = p + 30 + 12
        for row in rows {
            let fw: CGFloat = 44
            row.figure.frame = CGRect(x: w - p - fw, y: y, width: fw, height: 15)
            row.label.frame = CGRect(x: p, y: y, width: max(0, w - 2 * p - fw - 6), height: 15)
            row.bar.frame = CGRect(x: p, y: y + 18, width: w - 2 * p, height: 7)
            y += 23 + 10
        }
        login.frame = CGRect(x: p, y: Self.barsBottom + Self.loginGap, width: w - 2 * p, height: login.preferredHeight(width: w - 2 * p))

        // Footer: the rotation switch on the left, the action on the right. When they do not fit side by side the
        // switch gets a line of its own above, and a note that does not fit either gets lines above that.
        let plan = footerPlan(width: w)
        let footY = b.height - p - 24
        var bx = w - p
        for button in footerButtons {
            let bw = button.intrinsicContentSize.width
            bx -= bw
            button.frame = CGRect(x: bx, y: footY, width: bw, height: 24)
            bx -= 6
        }
        var above = footY
        if plan.rotationOwnLine { above -= 26 }
        rotation.frame = CGRect(x: p, y: (plan.rotationOwnLine ? above + 2 : footY + 4), width: 28, height: 16)
        rotationLabel.frame = CGRect(x: p + 34, y: rotation.frame.minY + 0.5, width: min(rotationLabel.fittingWidth + 2, max(0, w - 2 * p - 34)), height: 15)
        if !note.isHidden {
            note.maximumNumberOfLines = plan.noteBlock > 0 ? Self.noteLines : 1
            note.lineBreakMode = plan.noteBlock > 0 ? .byWordWrapping : .byTruncatingTail
            if plan.noteBlock > 0 {
                note.frame = CGRect(x: p, y: above - 6 - plan.noteBlock, width: w - 2 * p, height: plan.noteBlock)
            } else {
                note.frame = CGRect(x: plan.noteLeft, y: footY + 4.5, width: max(0, bx - plan.noteLeft), height: 15)
            }
        }
    }

    private var footerButtons: [PillButton] { [switchButton, removeButton, keepButton].filter { !$0.isHidden } }

    struct FooterPlan: Equatable {
        /// The rotation switch and its label sit on a line of their own above the footer.
        var rotationOwnLine = false
        /// Where an inline note starts.
        var noteLeft: CGFloat = 0
        /// The height of the note's own lines, 0 when it sits in the footer (or there is none).
        var noteBlock: CGFloat = 0
    }

    func footerPlan(width w: CGFloat) -> FooterPlan {
        let p = Self.pad
        var plan = FooterPlan()
        let buttons = footerButtons
        let buttonsLeft = w - p - buttons.reduce(0) { $0 + $1.intrinsicContentSize.width } - CGFloat(max(0, buttons.count - 1)) * 6
        let rotationRight = rotation.isHidden ? p : p + 34 + rotationLabel.fittingWidth + 2
        plan.rotationOwnLine = !rotation.isHidden && rotationRight + 8 > buttonsLeft
        let inlineRotation = !rotation.isHidden && !plan.rotationOwnLine
        plan.noteLeft = inlineRotation ? rotationRight + 10 : p
        let text = noteText
        guard !text.isEmpty else { return plan }
        let attributed = NSAttributedString(string: text, attributes: [.font: AccountStyle.detail])
        let room = (buttons.isEmpty ? w - p : buttonsLeft - 6) - plan.noteLeft
        if ceil(attributed.size().width) + 5 <= room { return plan }
        let font = AccountStyle.detail
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        let measured = attributed.boundingRect(with: NSSize(width: w - 2 * p - 5, height: 1000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height
        plan.noteBlock = min(ceil(measured) + 2, lineHeight * CGFloat(Self.noteLines) + 2)
        return plan
    }

    /// The height this card wants at a width: the usual one, or more for a note, the rotation switch or "Renew sign-in…" on
    /// lines of their own.
    public func preferredHeight(width: CGFloat) -> CGFloat {
        let plan = footerPlan(width: width)
        let stacked = (plan.rotationOwnLine ? 26 : 0) + (plan.noteBlock > 0 ? plan.noteBlock + 6 : 0)
        return Self.height + login.preferredHeight(width: width - 2 * Self.pad) - LoginLineView.height + stacked
    }

    // MARK: pointer

    override public func mouseEntered(with event: NSEvent) { setHover(true) }
    override public func mouseExited(with event: NSEvent) { setHover(false) }

    private func setHover(_ on: Bool) {
        guard on != hovering else { return }
        hovering = on
        restyle(animated: true)
        Spring.set(plate, "transform.translation.y", to: on && !style.reducedMotion ? -1.0 : 0.0, animated: true, reduced: style.reducedMotion, damping: 22, stiffness: 280)
    }

    override public func mouseDown(with event: NSEvent) {
        if event.clickCount == 2, name.frame.insetBy(dx: -4, dy: -4).contains(convert(event.locationInWindow, from: nil)) { beginRename() }
    }

    override public func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let rename = NSMenuItem(title: AccountStrings.rename, action: #selector(beginRename), keyEquivalent: "")
        rename.target = self
        menu.addItem(rename)
        menu.autoenablesItems = false
        // Always there, however long the login lasts still: signing in again starts its time anew.
        let renew = NSMenuItem(title: model.phase == .needsSignIn ? AccountStrings.signInAgain : AccountStrings.renewSignIn, action: #selector(renewSignIn), keyEquivalent: "")
        renew.target = self
        renew.isEnabled = model.canSignIn
        menu.addItem(renew)
        let remove = NSMenuItem(title: AccountStrings.removeAccount, action: #selector(askRemove), keyEquivalent: "")
        remove.target = self
        menu.addItem(remove)
        return menu
    }

    @objc private func renewSignIn() { onSignInAgain?(model.id) }

    @objc func beginRename() {
        nameField.stringValue = model.name
        nameField.isHidden = false
        name.isHidden = true
        window?.makeFirstResponder(nameField)
        nameField.currentEditor()?.selectAll(nil)
    }

    @objc private func commitName() {
        let text = nameField.stringValue
        endRename()
        if text != model.name { onRename?(model.id, text) }
    }

    private func endRename() {
        nameField.isHidden = true
        name.isHidden = false
    }

    override public func cancelOperation(_ sender: Any?) {
        if !nameField.isHidden { endRename() } else { super.cancelOperation(sender) }
    }

    @objc func askRemove() { setConfirmRemove(true) }

    func setConfirmRemove(_ on: Bool) {
        confirmRemove = on
        restyle()
        updateVisibility()
        needsLayout = true
        onHeightChange?()
    }

    // MARK: testing

    public func describe() -> String {
        // l10n-scan: off (a test description, not UI)
        var lines = ["\(model.name) <\(model.email)> \(model.plan ?? "-")\(model.isActive ? " [active]" : "")"]
        for (row, w) in zip(rows, model.windows) { lines.append(w.hasLimit ? "  \(row.label.stringValue): \(row.figure.stringValue)" : "  \(row.label.stringValue)") }
        lines.append("  \(model.login.text) (\(model.login.help.replacingOccurrences(of: "\n", with: " · ")))\(login.offers ? ", button \(login.button.text)" : "")")
        lines.append("  rotation \(rotation.isOn ? "on" : "off"), button \(switchButton.isHidden ? "-" : switchButton.text)\(switchButton.isEnabled ? "" : " (off)")")
        // l10n-scan: on
        return lines.joined(separator: "\n")
    }

    /// The note's words and whether they sit on lines of their own; for tests. A login that is over is said on its own line.
    public var noteForTesting: (text: String, ownLines: Bool)? {
        if note.isHidden { return model.login.tone == .ended ? (login.label.stringValue, true) : nil }
        return (note.stringValue, footerPlan(width: bounds.width).noteBlock > 0)
    }
    public var noteFrameForTesting: CGRect? { note.isHidden ? nil : note.frame }
    /// Frames of the footer's parts, to check that nothing overlaps; for tests.
    public var footerFramesForTesting: [CGRect] {
        ([rotationLabel, note] + footerButtons as [NSView]).filter { !$0.isHidden }.map(\.frame) + loginFramesForTesting
    }
    /// The login's words and its button, in the card's coordinates; for tests.
    var loginFramesForTesting: [CGRect] {
        ([login.label] + (login.button.isHidden ? [] : [login.button]) as [NSView]).map { convert($0.frame, from: login) }
    }
    public var isRotationEnabledForTesting: Bool { rotation.isEnabled }
    public func askRemoveForTesting() { askRemove() }

    public func pressSwitchForTesting() { if !switchButton.isHidden, switchButton.isEnabled { switchButton.onPress?() } }
    public func toggleRotationForTesting() { _ = rotation.accessibilityPerformPress() }
}
