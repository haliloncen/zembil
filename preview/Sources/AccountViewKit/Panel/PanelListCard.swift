import AccountKit
import AppKit

// The priority list's cards (feat/v2-compact-cards, the owner's request of 2026-12-18): at rest every account is one line
// of the same height, in columns, so the list reads like a table at a glance (its place, its name, its plan, where it
// stands within its limits, which one is active); a chevron at the end opens the card downward for the rest.

/// The columns the list's cards share: every name starts at the same place and its column is as wide as the longest name
/// (up to what the line leaves, then the name ends in "…", its tooltip and the open card say it whole); every plan chip
/// starts where the name column ends, the column as wide as the widest chip up to `PanelRowView.planCap` (a longer plan
/// name from the server ends in "…"). The usage, the state mark and the chevron stand at fixed places from the right.
struct PanelColumns: Equatable {
    var name: CGFloat = 80
    var plan: CGFloat = 0
}

/// One account in the priority list. Collapsed: the drag handle, its number (on an accent disc when it is the active
/// account, whose card also has the accent edge), its name and its plan over how long its login lasts still, the usage of
/// its windows, a state mark only when the state matters, and the chevron. Open: when it was read and its e-mail, each
/// window with its bar, how much is used and left and when it resets, when its login ends ("Renew sign-in…" when that is
/// soon), the state in words, "Use in auto-switch", and Switch or Sign in again. The whole card (but
/// its controls) carries it to another place; a click on its line opens or closes it.
@MainActor
final class PanelRowView: FocusableControl {
    private let plate: CardPlate
    let handle: HandleDots
    let grip: PriorityGrip
    let name = Label(font: AccountStyle.name)
    let planChip: Chip
    /// Under the name and the plan, always: "Login: 24 days left". Empty for a login that does not say when it ends: the
    /// tooltip and the open card do.
    let loginLabel = Label(font: PanelRowView.loginFont)
    let usage: UsageCell
    let stateMark = NSImageView()
    let chevron: CardChevron

    /// What opens under the line.
    let details = FlippedView()
    private let detailsMask = CALayer()
    private let hairline = CALayer()
    /// The whole name, first in the open card, when the line cuts it.
    let fullName = Label(font: AccountStyle.small)
    let email = Label(font: AccountStyle.detail)
    let lastRead = Label(font: AccountStyle.detail)
    let meters: [DetailMeter]
    /// The date the login ends, and "Renew sign-in…" when that is soon.
    let loginLine: LoginLineView
    private let stateIcon = NSImageView()
    let stateLine = Label(font: AccountStyle.small)
    let rotation: GlassSwitch
    let rotationLabel = Label(AccountStrings.useInAutoSwitch, font: AccountStyle.small)
    let switchButton: PillButton
    /// The account's own name (a nickname) is given here: the pencil in the open card, "Rename" on a right click. The line's
    /// name turns into a field; Return keeps it, Esc leaves it, an empty name goes back to the e-mail's part before "@".
    let renameButton: PillButton
    let nameField = NSTextField()
    var onRename: ((AccountID, String) -> Void)?
    var isRenaming: Bool { !nameField.isHidden }

    private(set) var row: PanelRow
    /// The number shown: the priority, or while a card is carried the place this one would have.
    private(set) var shownPriority: Int
    private(set) var isExpanded = false
    var columns = PanelColumns() { didSet { if columns != oldValue { needsLayout = true } } }
    var lifted = false { didSet { if lifted != oldValue { restyle() } } }
    private var hovering = false
    /// The next layout gives the plate the card's new height, this way.
    var resizes: PanelMotion.Pace?
    weak var motion: PanelMotion?
    var style: AccountStyle { didSet { restyle() } }

    var onSwitch: ((AccountID) -> Void)?
    var onSignInAgain: ((AccountID) -> Void)?
    /// The app can run a sign-in: a right click offers it, however long the login lasts still.
    var offersSignIn: () -> Bool = { false }
    var onRotation: ((AccountID, Bool) -> Void)?
    /// Carrying: began (true), moved, ended (false); the point in the list's coordinates.
    var onCarry: ((PanelRowView, NSEvent, CarryPhase) -> Void)?
    /// VoiceOver's move up (-1) and move down (+1).
    var onStep: ((AccountID, Int) -> Bool)?
    /// The chevron, a click on the line, Space or Return: open or close this card.
    var onToggle: ((AccountID) -> Void)?
    /// ↑ (-1) and ↓ (+1): the keyboard goes to the card above or below.
    var onKeyStep: ((AccountID, Int) -> Void)?

    enum CarryPhase { case down, dragged, up }

    /// Every card at rest, whatever it shows.
    static let collapsedHeight: CGFloat = 40
    /// Where the names start (and the open card's details under them).
    static let nameX: CGFloat = 46
    static let chevronSize: CGFloat = 16
    static let markSize: CGFloat = 16
    static var loginFont: NSFont { NSFont.systemFont(ofSize: 10, weight: .regular) }
    /// From the name column to the plan chip, and from the plan chip to the usage.
    static let nameGap: CGFloat = 6, usageGap: CGFloat = 8
    /// The plan column's widest: 72 pt, or the widest plan Zembil names in the shown language ("Enterprise", "Max 20×",
    /// a long word for "Free"), so those are always whole; a longer name from the server ends in "…", so the names keep
    /// their room and the chip never reaches the usage.
    static var planCap: CGFloat {
        let known = Plan.Kind.allCases.filter { $0 != .other }.map { AccountStrings.plan(Plan(kind: $0)) }
        return max(72, known.map { Chip.width(of: $0) }.max() ?? 0)
    }
    static func chevronX(width w: CGFloat) -> CGFloat { w - 8 - chevronSize }
    static func markX(width w: CGFloat) -> CGFloat { chevronX(width: w) - 3 - markSize }
    static func usageX(width w: CGFloat) -> CGFloat { markX(width: w) - 4 - UsageCell.width }

    /// The shared columns for cards of this width: the plan column as wide as the widest chip (at most `planCap`), the
    /// name column as wide as the longest name that fits before it.
    static func columns(names: [CGFloat], plans: [CGFloat], width: CGFloat) -> PanelColumns {
        let plan = min(plans.max() ?? 0, planCap)
        let room = usageX(width: width) - usageGap - nameX - (plan > 0 ? plan + nameGap : 0)
        return PanelColumns(name: max(36, min(names.max() ?? 0, room)), plan: plan)
    }

    /// The line cuts the name: its tooltip and the open card say it whole.
    var nameIsCut: Bool { columns.name + 0.5 < name.fittingWidth }
    /// The line cuts the plan (a long name from the server): its tooltip says it whole, VoiceOver always does.
    var planIsCut: Bool { !planChip.isHidden && columns.plan + 0.5 < planChip.intrinsicContentSize.width }

    var nameWidth: CGFloat { name.fittingWidth }
    var planWidth: CGFloat { planChip.isHidden ? 0 : planChip.intrinsicContentSize.width }

    init(row: PanelRow, style: AccountStyle) {
        self.row = row
        self.style = style
        shownPriority = row.priority
        plate = CardPlate(in: nil)
        handle = HandleDots(style: style)
        grip = PriorityGrip(style: style)
        planChip = Chip(style: style)
        usage = UsageCell(style: style)
        chevron = CardChevron(style: style)
        meters = [DetailMeter(style: style), DetailMeter(style: style)]
        loginLine = LoginLineView(style: style)
        rotation = GlassSwitch(style: style)
        switchButton = PillButton(AccountStrings.switchTo, kind: .quiet, style: style)
        renameButton = PillButton("", symbol: "pencil", kind: .plain, style: style)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate.plate)
        layer?.addSublayer(plate.sheen)
        grip.showsDots = false
        for v in [handle, grip, name, planChip, loginLabel, usage, stateMark, chevron, details] as [NSView] { addSubview(v) }
        details.wantsLayer = true
        details.layer?.addSublayer(hairline)
        detailsMask.backgroundColor = NSColor.black.cgColor
        detailsMask.anchorPoint = CGPoint(x: 0.5, y: 0)
        details.layer?.mask = detailsMask
        details.isHidden = true
        for v in [fullName, email, lastRead, renameButton, loginLine, stateIcon, stateLine, rotation, rotationLabel, switchButton] + meters as [NSView] { details.addSubview(v) }
        fullName.maximumNumberOfLines = 2
        fullName.lineBreakMode = .byWordWrapping
        fullName.cell?.truncatesLastVisibleLine = true
        fullName.isHidden = true
        email.lineBreakMode = .byTruncatingMiddle
        lastRead.alignment = .right
        stateMark.setAccessibilityElement(false)
        stateIcon.setAccessibilityElement(false)
        rotation.label = AccountStrings.useInAutoSwitch
        rotation.onChange = { [weak self] on in
            guard let self else { return }
            self.onRotation?(self.row.id, on)
        }
        switchButton.onPress = { [weak self] in
            guard let self else { return }
            if self.row.state == .needsSignIn { self.onSignInAgain?(self.row.id) } else { self.onSwitch?(self.row.id) }
        }
        loginLine.onPress = { [weak self] in self?.signInAgain() }
        chevron.onPress = { [weak self] in
            guard let self else { return }
            self.onToggle?(self.row.id)
        }
        renameButton.setAccessibilityLabel(AccountStrings.rename)
        renameButton.toolTip = AccountStrings.rename
        renameButton.onPress = { [weak self] in self?.beginRename() }
        nameField.isHidden = true
        nameField.font = AccountStyle.name
        nameField.focusRingType = .none
        nameField.isBezeled = false
        nameField.isBordered = false
        nameField.drawsBackground = true
        nameField.wantsLayer = true
        nameField.layer?.cornerRadius = 5
        nameField.usesSingleLineMode = true
        nameField.cell?.isScrollable = true
        nameField.delegate = self
        addSubview(nameField)
        handle.toolTip = AccountStrings.dragHint
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        apply(row, animated: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    var preferredHeight: CGFloat { isExpanded ? expandedHeight : Self.collapsedHeight }
    /// The open card's height: the line and what opens under it.
    var expandedHeight: CGFloat { Self.collapsedHeight + detailFrames(width: bounds.width > 0 ? bounds.width : AccountsPanelView.width - 2 * AccountsPanelView.pad).height }

    static func tone(_ row: PanelRow) -> Chip.Tone {
        switch row.state {
        case .active, .switching: .accent
        case .standby: .quiet
        case .nearLimit: .warning
        case .atLimit, .needsSignIn, .error: .full
        }
    }

    // l10n-scan: off (SF Symbol names, not UI)
    /// The mark of a state that matters; nil for active and standby.
    static func symbol(_ state: PanelRow.State) -> String? {
        switch state {
        case .active, .standby: nil
        case .nearLimit: "exclamationmark.triangle.fill"
        case .atLimit: "gauge.with.dots.needle.100percent"
        case .switching: "arrow.triangle.2.circlepath"
        case .needsSignIn: "person.crop.circle.badge.exclamationmark"
        case .error: "exclamationmark.circle"
        }
    }
    // l10n-scan: on

    private func color(_ tone: Chip.Tone) -> NSColor {
        switch tone {
        case .quiet: style.label2
        case .accent: style.accent
        case .warning: style.warning
        case .full: style.coral
        }
    }

    func apply(_ row: PanelRow, animated: Bool) {
        self.row = row
        let card = row.card
        shownPriority = row.priority
        grip.set(row.priority)
        grip.isActive = card.isActive
        name.stringValue = card.name
        fullName.stringValue = card.name
        name.isHidden = isRenaming
        planChip.set(card.plan ?? "", tone: .quiet)
        usage.set(card.windows, stale: row.isStale)
        let symbol = Self.symbol(row.state).flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
        stateMark.image = symbol?.withSymbolConfiguration(.init(pointSize: 11.5, weight: .semibold))
        stateMark.isHidden = symbol == nil
        stateMark.toolTip = symbol == nil ? nil : row.stateText
        loginLabel.stringValue = card.login.isKnown ? card.login.text : ""
        loginLabel.isHidden = !card.login.isKnown
        loginLabel.toolTip = card.login.help
        // The details.
        email.stringValue = card.email
        lastRead.stringValue = row.lastRead
        for (i, meter) in meters.enumerated() {
            if card.windows.indices.contains(i) {
                meter.isHidden = false
                meter.set(card.windows[i], detail: row.details.indices.contains(i) ? row.details[i] : nil, stale: row.isStale, animated: animated && isExpanded)
            } else {
                meter.isHidden = true
            }
        }
        stateIcon.image = symbol?.withSymbolConfiguration(.init(pointSize: 11, weight: .semibold))
        stateLine.stringValue = row.stateText
        stateLine.isHidden = symbol == nil
        stateIcon.isHidden = symbol == nil
        loginLine.set(card.login, showsDate: true, action: card.login.tone == .soon ? AccountStrings.renewSignIn : nil, enabled: card.canSignIn)
        rotation.set(card.inRotation, animated: animated)
        rotation.isEnabled = card.canChangeRotation
        let signIn = row.state == .needsSignIn
        switchButton.text = signIn ? AccountStrings.signInAgain : AccountStrings.switchTo
        switchButton.isHidden = card.isActive && !signIn
        switchButton.isEnabled = signIn ? card.canSignIn : card.canSwitch
        updateAccessibility()
        restyle()
        needsLayout = true
    }

    /// While a card is carried, the numbers follow the places the cards would have.
    func showPriority(_ n: Int) {
        guard n != shownPriority else { return }
        shownPriority = n
        grip.set(n)
    }

    /// Opens or closes the card: it grows downward on the panel's spring and its details are revealed from the top. With
    /// Reduce Motion nothing moves: opening fades the details in briefly; closing takes them away at once, as the cards
    /// under it take their places at once (a fade would draw the details over the card that now stands there).
    func setExpanded(_ open: Bool, animated: Bool) {
        guard open != isExpanded else { return }
        isExpanded = open
        chevron.set(open: open, animated: animated)
        resizes = animated ? .parts : .atOnce
        guard let layer = details.layer else { return }
        let reduced = style.reducedMotion
        if open {
            details.isHidden = false
            Spring.fade(layer, to: 1, animated: animated, duration: reduced ? 0.15 : 0.2)
        } else if animated && !reduced {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self, !self.isExpanded else { return }
                self.details.isHidden = true
            }
        } else {
            // An opening fade still in flight ends too.
            layer.removeAnimation(forKey: "opacity")
            Spring.fade(layer, to: 0, animated: false)
            details.isHidden = true
        }
        updateAccessibility()
        needsLayout = true
        // VoiceOver on the card (Space, Return, the arrows) hears that it opened or closed, as on the chevron.
        NSAccessibility.post(element: self, notification: .valueChanged)
    }

    /// The reading's age alone, each second while the panel shows: the text and what VoiceOver reads, nothing else moves.
    func setLastRead(_ text: String) {
        guard text != row.lastRead else { return }
        row.lastRead = text
        lastRead.stringValue = text
        updateAccessibility()
        needsLayout = true
    }

    private func updateAccessibility() {
        let card = row.card
        var parts = [AccountStrings.priorityNumber(shownPriority), card.name]
        if let plan = card.plan, !plan.isEmpty { parts.append(plan) }
        if card.isActive { parts.append(AccountStrings.active) }
        parts += card.windows.map { w in
            w.hasLimit ? "\(w.label) \(w.percent.map { AccountFormat.percent($0) } ?? AccountStrings.unknownShort)" : w.label
        }
        if card.login.isKnown { parts.append(card.login.text) }
        if row.marksState { parts.append(row.stateText) }
        // An old reading says how old, closed too: its figures may no longer be where the account stands.
        if isExpanded { parts += [card.email, row.lastRead].filter { !$0.isEmpty } } else if row.isStale { parts.append(row.lastRead) }
        setAccessibilityLabel(parts.joined(separator: ", "))
        setAccessibilityHelp(card.login.help)
        setAccessibilityExpanded(isExpanded)
        setAccessibilityCustomActions([
            NSAccessibilityCustomAction(name: AccountStrings.moveUp) { [weak self] in self.map { $0.onStep?($0.row.id, -1) ?? false } ?? false },
            NSAccessibilityCustomAction(name: AccountStrings.moveDown) { [weak self] in self.map { $0.onStep?($0.row.id, 1) ?? false } ?? false },
        ])
    }

    /// Inside the card VoiceOver finds only what the card's label does not say: the chevron ("Details"), and when it is
    /// open each window's used, left and reset, "Renew sign-in…" when it shows, the auto-switch switch and the button. The
    /// line's own parts (name, plan, figures, the mark's image) are said once, by the card.
    override func accessibilityChildren() -> [Any]? {
        var children: [Any] = [chevron]
        guard isExpanded else { return children }
        children += meters.filter { !$0.isHidden } as [Any]
        if loginLine.offers { children.append(loginLine.button) }
        if !rotation.isHidden { children.append(rotation) }
        if !switchButton.isHidden { children.append(switchButton) }
        return children
    }

    /// VO-Space on the card opens or closes it, as the chevron does.
    override func accessibilityPerformPress() -> Bool {
        guard let onToggle else { return false }
        onToggle(row.id)
        return true
    }

    private func restyle() {
        let s = style
        plate.style(s, active: row.card.isActive, lifted: lifted)
        name.textColor = s.label
        fullName.textColor = s.label
        email.textColor = s.label2
        lastRead.textColor = s.label3
        loginLabel.textColor = row.card.login.color(s)
        loginLine.style = s
        rotationLabel.textColor = rotation.isEnabled ? s.label2 : s.label3
        let tone = color(Self.tone(row))
        stateMark.contentTintColor = tone
        stateIcon.contentTintColor = tone
        stateLine.textColor = tone
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hairline.backgroundColor = s.hairline.cgColor
        CATransaction.commit()
        planChip.style = s
        usage.style = s
        grip.style = s
        handle.style = s
        handle.strong = hovering || lifted
        chevron.style = s
        for m in meters { m.style = s }
        rotation.style = s
        switchButton.style = s
        renameButton.style = s
        nameField.textColor = s.label
        nameField.backgroundColor = s.card
    }

    // MARK: pointer

    /// Clicks on the controls go to them; anywhere else the card is carried (or, without moving, opened and closed). While
    /// the card opens, only as far as it shows: under that a click is for what still stands there.
    override func hitTest(_ point: NSPoint) -> NSView? {
        if let shown = plate.shown, convert(point, from: superview).y >= shown { return nil }
        guard let hit = super.hitTest(point) else { return nil }
        for control in [rotation, switchButton, loginLine.button, chevron, renameButton, nameField] as [NSView]
            where !control.isHiddenOrHasHiddenAncestor && (hit === control || hit.isDescendant(of: control)) { return hit }
        return self
    }

    override func mouseDown(with event: NSEvent) {
        if isRenaming { commitName() }
        clickedForFocus()
        onCarry?(self, event, .down)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let rename = NSMenuItem(title: AccountStrings.rename, action: #selector(beginRename), keyEquivalent: "")
        rename.target = self
        menu.addItem(rename)
        if offersSignIn() {
            menu.autoenablesItems = false
            let again = NSMenuItem(title: row.state == .needsSignIn ? AccountStrings.signInAgain : AccountStrings.renewSignIn, action: #selector(signInAgain), keyEquivalent: "")
            again.target = self
            again.isEnabled = row.card.canSignIn
            menu.addItem(again)
        }
        return menu
    }

    @objc private func signInAgain() { onSignInAgain?(row.id) }

    // MARK: rename

    @objc func beginRename() {
        guard !isRenaming else { return }
        nameField.stringValue = row.card.name
        nameField.isHidden = false
        name.isHidden = true
        needsLayout = true
        layoutSubtreeIfNeeded()
        if window?.isKeyWindow == false, window?.canBecomeKey == true { window?.makeKey() }
        window?.makeFirstResponder(nameField)
        nameField.currentEditor()?.selectAll(nil)
    }

    /// Return, or a click elsewhere on the card: the name as typed (an empty one goes back to the default).
    func commitName() {
        guard isRenaming else { return }
        let text = nameField.stringValue
        endRename()
        if text.trimmingCharacters(in: .whitespacesAndNewlines) != row.card.name { onRename?(row.id, text) }
    }

    func cancelRename() { if isRenaming { endRename() } }

    private func endRename() {
        nameField.isHidden = true
        name.isHidden = false
        if window?.firstResponder === nameField.currentEditor() || window?.firstResponder === nameField { window?.makeFirstResponder(self) }
    }
    override func mouseDragged(with event: NSEvent) { onCarry?(self, event, .dragged) }
    override func mouseUp(with event: NSEvent) { onCarry?(self, event, .up) }
    override func resetCursorRects() { addCursorRect(CGRect(x: 0, y: 0, width: Self.nameX - 4, height: Self.collapsedHeight), cursor: .openHand) }

    override func mouseEntered(with event: NSEvent) {
        hovering = true
        handle.strong = true
        chevron.hovering = true
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        handle.strong = lifted
        chevron.hovering = false
    }

    /// A click that did not carry the card: on its line it opens or closes it; on the words "Use in auto-switch" it flips
    /// their switch.
    func clicked(at point: NSPoint) {
        if point.y < Self.collapsedHeight {
            onToggle?(row.id)
            return
        }
        let p = details.convert(point, from: self)
        if isExpanded, rotation.isEnabled, rotationLabel.frame.insetBy(dx: -2, dy: -4).contains(p) { _ = rotation.accessibilityPerformPress() }
    }

    // MARK: keyboard

    /// Tab and the arrows reach a card (with the ring); a click gives it the keyboard without one, as a switch does, so
    /// Space then opens or closes it.
    override var acceptsFirstResponder: Bool { true }
    /// Tab reaches the card whether or not Full Keyboard Access is on (AppKit asks it of a group only with it on).
    override var canBecomeKeyView: Bool { window != nil && !isHiddenOrHasHiddenAncestor }
    /// A click on a card does not make a panel opened from code key (the controls do; `onlyAControlMadeThePanelKeyBefore`).
    override var needsPanelToBecomeKey: Bool { false }
    override var focusRingShape: NSBezierPath { NSBezierPath(roundedRect: bounds, xRadius: 13, yRadius: 13) }
    /// The keyboard is on this card.
    var hasKeyboardFocus: Bool { window?.firstResponder === self }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 125: onKeyStep?(row.id, 1)
        case 126: onKeyStep?(row.id, -1)
        case 124: if !isExpanded { onToggle?(row.id) }
        case 123: if isExpanded { onToggle?(row.id) }
        case 49, 36, 76: if !event.isARepeat { onToggle?(row.id) }
        default: super.keyDown(with: event)
        }
    }

    // MARK: layout

    /// The open part's frames, in the details' coordinates, and its height.
    private func detailFrames(width w: CGFloat) -> (frames: [(NSView, CGRect)], height: CGFloat) {
        var f: [(NSView, CGRect)] = []
        let x0 = Self.nameX, right = w - 12, inner = max(40, right - x0)
        var y: CGFloat = 8
        // The whole name first when the line cuts it (two lines at most).
        if nameIsCut {
            let h = min(30, ceil(fullName.sizeThatFits(NSSize(width: inner, height: 100)).height))
            f.append((fullName, CGRect(x: x0, y: y - 1, width: inner, height: h)))
            y += h + 3
        }
        // When it was read on the right, whole; the e-mail before it gives way (cut in the middle).
        let rw = min(lastRead.fittingWidth, inner * 0.6)
        f.append((lastRead, CGRect(x: right - rw, y: y, width: rw, height: 15)))
        // The pencil right after the e-mail: the name is given here.
        let ew = max(0, min(email.fittingWidth, inner - rw - 8 - 26))
        f.append((email, CGRect(x: x0, y: y, width: ew, height: 15)))
        f.append((renameButton, CGRect(x: x0 + ew + 2, y: y - 4.5, width: 24, height: 24)))
        y += 15 + 9
        for m in meters where !m.isHidden {
            f.append((m, CGRect(x: x0, y: y, width: inner, height: m.preferredHeight)))
            y += m.preferredHeight + 8
        }
        let lh = loginLine.preferredHeight(width: inner)
        f.append((loginLine, CGRect(x: x0, y: y, width: inner, height: lh)))
        y += lh + 8
        // Switch (or Sign in again) on the right of "Use in auto-switch"; when that row has no room for it, beside the
        // state it answers ("Needs sign-in"); only when neither has room, on a line of its own.
        let lw = rotationLabel.fittingWidth
        let bw = switchButton.isHidden ? 0 : min(switchButton.intrinsicContentSize.width, inner)
        let onRotationRow = switchButton.isHidden || 36 + lw + 12 + bw <= inner
        let onStateRow = !onRotationRow && !stateLine.isHidden && 19 + stateLine.fittingWidth + 12 + bw <= inner
        if !stateLine.isHidden {
            let lift: CGFloat = onStateRow ? 4 : 0
            f.append((stateIcon, CGRect(x: x0, y: y + lift + 1, width: 14, height: 14)))
            f.append((stateLine, CGRect(x: x0 + 19, y: y + lift, width: max(0, min(stateLine.fittingWidth, inner - 19 - (onStateRow ? 12 + bw : 0))), height: 16)))
            if onStateRow { f.append((switchButton, CGRect(x: right - bw, y: y, width: bw, height: 24))) }
            // With the button the row is 24 high and its words sit 4 lower: 4 under it keeps the same 13 from these
            // words to "Use in auto-switch" as without it.
            y += (onStateRow ? 24 + 4 : 16 + 8)
        }
        y += 1
        f.append((rotation, CGRect(x: x0, y: y + 4, width: 28, height: 16)))
        f.append((rotationLabel, CGRect(x: x0 + 36, y: y + 4, width: max(0, min(lw, inner - 36)), height: 16)))
        if !switchButton.isHidden && !onStateRow {
            if !onRotationRow { y += 24 + 6 }
            f.append((switchButton, CGRect(x: right - bw, y: y, width: bw, height: 24)))
        }
        y += 24 + 11
        return (f, y)
    }

    override func layout() {
        super.layout()
        let b = bounds, w = b.width, cy = Self.collapsedHeight / 2
        handle.frame = CGRect(x: 7, y: cy - 7, width: 9, height: 14)
        grip.frame = CGRect(x: 19, y: cy - 9, width: 20, height: 18)
        chevron.frame = CGRect(x: Self.chevronX(width: w), y: cy - Self.chevronSize / 2, width: Self.chevronSize, height: Self.chevronSize)
        stateMark.frame = CGRect(x: Self.markX(width: w), y: cy - Self.markSize / 2, width: Self.markSize, height: Self.markSize)
        usage.frame = CGRect(x: Self.usageX(width: w), y: cy - UsageCell.height / 2, width: UsageCell.width, height: UsageCell.height)
        // Two rows as the usage beside them has: the name and the plan, and how long the login lasts still. Without a word on
        // the login the name stands in the middle of the line.
        let mid = loginLabel.isHidden ? cy : cy - 6.5
        name.frame = CGRect(x: Self.nameX, y: mid - 9, width: columns.name, height: 18)
        let loginRoom = Self.usageX(width: w) - Self.usageGap - Self.nameX
        loginLabel.frame = CGRect(x: Self.nameX, y: cy + 2, width: max(0, min(loginLabel.fittingWidth, loginRoom)), height: 14)
        removeAllToolTips()
        if !row.card.login.isKnown { addToolTip(CGRect(x: Self.nameX, y: 0, width: loginRoom, height: Self.collapsedHeight), owner: self, userData: nil) }
        // The field covers the name and the plan, up to the usage.
        nameField.frame = CGRect(x: Self.nameX - 3, y: mid - 10, width: max(columns.name + 6, Self.usageX(width: w) - Self.usageGap - Self.nameX + 3), height: 20)
        planChip.frame = CGRect(x: Self.nameX + columns.name + Self.nameGap, y: mid - 8.5, width: min(planChip.intrinsicContentSize.width, columns.plan), height: 17)
        // A cut name or plan says itself whole under the pointer (and the open card shows the whole name).
        name.toolTip = nameIsCut ? row.card.name : nil
        planChip.toolTip = planIsCut ? row.card.plan : nil
        fullName.isHidden = !nameIsCut
        let d = detailFrames(width: w)
        details.frame = CGRect(x: 0, y: Self.collapsedHeight, width: w, height: d.height)
        for (v, r) in d.frames { v.frame = r }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        hairline.frame = CGRect(x: 12, y: 0, width: max(0, w - 24), height: 1)
        detailsMask.bounds.size.width = w
        detailsMask.position = CGPoint(x: w / 2, y: 0)
        CATransaction.commit()
        if let pace = resizes {
            resizes = nil
            plate.resize(with: self, on: motion, style.reducedMotion ? .atOnce : pace) { [weak self] in self?.showPlate() }
        } else {
            showPlate()
        }
    }

    /// How tall the card shows now, on its way too.
    var plateHeight: CGFloat { plate.plate.frame.height }

    /// The plate as tall as it shows now, and the details from the top down as far as it reaches.
    private func showPlate() {
        plate.layout(bounds, radius: 13)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        detailsMask.bounds.size.height = plate.shown.map { max(0, $0 - Self.collapsedHeight) } ?? (isExpanded ? details.frame.height : 0)
        CATransaction.commit()
    }

    // l10n-scan: off (panel state for tests and the demo, not UI)
    func describe() -> String {
        var s = "\(shownPriority). \(row.card.name)" + (row.card.plan.map { " [\($0)]" } ?? "") + " " + usage.describe()
        if !loginLabel.isHidden { s += " · \(loginLabel.stringValue)" }
        if row.marksState { s += " ! \(row.stateText)" }
        if row.card.isActive { s += " · active" }
        guard isExpanded else { return s }
        s += " ▾ " + [fullName.isHidden ? "" : fullName.stringValue, row.card.email, row.lastRead].filter { !$0.isEmpty }.joined(separator: " · ")
        s += " | " + meters.filter { !$0.isHidden }.map { $0.describe() }.joined(separator: " | ")
        s += " | " + loginLine.label.stringValue + (loginLine.offers ? " · \(loginLine.button.text)" : "")
        if !stateLine.isHidden { s += " | " + stateLine.stringValue }
        s += " | auto \(row.card.inRotation ? "on" : "off")"
        if !switchButton.isHidden { s += " · \(switchButton.text)\(switchButton.isEnabled ? "" : " (disabled)")" }
        return s
    }
    // l10n-scan: on
}

/// The usage on a one-line card: for each window a tiny caption ("5h", "wk"), a slim bar and the percentage, the 5 hours
/// above the week, so every card's figures stand in the same two rows. Quiet until a window nears its line (amber) or
/// reaches it (coral); a window the account does not have says "no limit" quietly in its row, never 0 %; one not read yet
/// says "–" over an empty track. A reading older than the rules' `staleAfter` is dimmed: it may no longer be where the
/// account stands (the open card and VoiceOver say how old it is).
@MainActor
final class UsageCell: NSView {
    @MainActor
    final class Line {
        let caption = Label(font: UsageCell.captionFont)
        let figure = Label(font: UsageCell.figureFont)
        let quiet = Label(font: UsageCell.quietFont)
        let track = CALayer(), fill = CALayer()
        var window: AccountCardModel.Window?
    }

    private let lines = [Line(), Line()]
    private(set) var stale = false
    var style: AccountStyle { didSet { recolor() } }

    static var captionFont: NSFont { NSFont.systemFont(ofSize: 9, weight: .semibold) }
    static var figureFont: NSFont { NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold) }
    static var quietFont: NSFont { NSFont.systemFont(ofSize: 10, weight: .regular) }
    static let barWidth: CGFloat = 30, barHeight: CGFloat = 3.5
    static let rowHeight: CGFloat = 13, height: CGFloat = 26

    /// A label's room for a text (what `Label.fittingWidth` asks).
    static func room(_ text: String, _ font: NSFont) -> CGFloat { ceil((text as NSString).size(withAttributes: [.font: font]).width) + 5 }
    static var captionWidth: CGFloat { max(room(AccountStrings.captionFiveHour, captionFont), room(AccountStrings.captionWeek, captionFont)) }
    static var figureWidth: CGFloat { room(AccountFormat.percent(100), figureFont) }
    /// The bar and the figure, or "no limit" when that is longer in the shown language.
    static var valueWidth: CGFloat { max(barWidth + 4 + figureWidth, room(AccountStrings.noLimitShort, quietFont)) }
    /// As wide in every card, in the shown language.
    static var width: CGFloat { captionWidth + 3 + valueWidth }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        for l in lines {
            for t in [l.track, l.fill] {
                t.actions = ["position": NSNull(), "bounds": NSNull(), "backgroundColor": NSNull()]
                t.cornerRadius = Self.barHeight / 2
            }
            layer?.addSublayer(l.track)
            l.track.addSublayer(l.fill)
            l.fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            l.figure.alignment = .right
            for v in [l.caption, l.figure, l.quiet] { addSubview(v) }
        }
        setAccessibilityElement(false)
        recolor()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    func set(_ windows: [AccountCardModel.Window], stale: Bool = false) {
        self.stale = stale
        for (i, l) in lines.enumerated() {
            let w = windows.indices.contains(i) ? windows[i] : nil
            l.window = w
            l.caption.stringValue = w.map { $0.kind == .fiveHour ? AccountStrings.captionFiveHour : AccountStrings.captionWeek } ?? ""
            let has = w?.hasLimit ?? false
            l.figure.stringValue = has ? w?.percentText ?? "" : ""
            l.quiet.stringValue = AccountStrings.noLimitShort
            l.figure.isHidden = !has
            l.quiet.isHidden = w == nil || has
            l.track.isHidden = !has
            l.caption.isHidden = w == nil
        }
        recolor()
        needsLayout = true
    }

    /// Amber near the window's line, coral at it; nil while there is room. The open card's bars take the same colours.
    static func tone(_ w: AccountCardModel.Window, style: AccountStyle) -> NSColor? {
        guard w.hasLimit, let p = w.percent else { return nil }
        if p >= w.line * 100 { return style.coral }
        if p >= w.line * 100 - 15 { return style.warning }
        return nil
    }

    /// A calm bar: grey, never the accent (only nearing or at a line tints it).
    static func calmFill(_ style: AccountStyle) -> NSColor { style.label2.withAlphaComponent(style.dark ? 0.62 : 0.5) }

    func tone(_ w: AccountCardModel.Window) -> NSColor? { Self.tone(w, style: style) }

    /// The bar's and the figure's colour per row (tests).
    func colors() -> [NSColor?] { lines.map { $0.window.flatMap { tone($0) } } }

    /// The figures' colours as drawn (tests: an old reading is dimmed).
    var figureColors: [NSColor?] { lines.map { $0.figure.isHidden ? nil : $0.figure.textColor } }

    private func recolor() {
        let s = style
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in lines {
            // An old reading keeps its tint, faded; a calm one goes to the quietest grey.
            let tint = l.window.flatMap { tone($0) }.map { stale ? $0.withAlphaComponent(0.55) : $0 }
            l.track.backgroundColor = s.track.cgColor
            l.fill.backgroundColor = (tint ?? (stale ? s.label3.withAlphaComponent(0.5) : Self.calmFill(s))).cgColor
            l.figure.textColor = tint ?? (stale ? s.label3 : s.label2)
            l.caption.textColor = s.label3
            l.quiet.textColor = s.label3
        }
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        let cw = Self.captionWidth, vw = Self.valueWidth, fw = Self.figureWidth
        let bx = cw + 3
        for (i, l) in lines.enumerated() {
            let y = CGFloat(i) * Self.rowHeight
            l.caption.frame = CGRect(x: 0, y: y + 1, width: cw, height: 12)
            l.figure.frame = CGRect(x: bx + vw - fw, y: y - 0.5, width: fw, height: 14)
            l.quiet.frame = CGRect(x: bx, y: y, width: vw, height: 13)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            l.track.frame = CGRect(x: bx, y: y + (Self.rowHeight - Self.barHeight) / 2, width: Self.barWidth, height: Self.barHeight)
            let fraction = l.window?.percent.map { min(1, max(0, $0 / 100)) }
            l.fill.isHidden = fraction == nil
            l.fill.bounds = CGRect(x: 0, y: 0, width: max(Self.barHeight, Self.barWidth * CGFloat(fraction ?? 0)), height: Self.barHeight)
            l.fill.position = CGPoint(x: 0, y: Self.barHeight / 2)
            CATransaction.commit()
        }
    }

    /// The words of each row, as shown (tests).
    var rowTexts: [String] {
        lines.compactMap { l in
            guard !l.caption.isHidden else { return nil }
            return l.caption.stringValue + " " + (l.quiet.isHidden ? l.figure.stringValue : l.quiet.stringValue)
        }
    }

    /// Where each row's bar and figure stand (tests: the columns line up from card to card).
    var columnsForTesting: (bar: CGFloat, figure: CGFloat) { (lines[0].track.frame.minX, lines[0].figure.frame.maxX) }

    func describe() -> String { rowTexts.joined(separator: " ") }
}

/// Six quiet dots that say a card can be carried; stronger under the pointer and while carried.
@MainActor
final class HandleDots: NSView {
    private var dots: [CALayer] = []
    var style: AccountStyle { didSet { restyle() } }
    var strong = false { didSet { if strong != oldValue { restyle() } } }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        dots = (0 ..< 6).map { _ in
            let d = CALayer()
            d.cornerRadius = 1.1
            d.actions = ["position": NSNull(), "bounds": NSNull()]
            layer?.addSublayer(d)
            return d
        }
        setAccessibilityElement(false)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    /// The dots' colour now (tests).
    var color: NSColor { strong ? style.label2 : style.label3.withAlphaComponent(style.increasedContrast ? 1 : 0.7) }

    private func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for d in dots { d.backgroundColor = color.cgColor }
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let x0 = (bounds.width - 6.2) / 2, y0 = (bounds.height - 10.2) / 2
        for (i, d) in dots.enumerated() {
            d.frame = CGRect(x: x0 + CGFloat(i % 2) * 4, y: y0 + CGFloat(i / 2) * 4, width: 2.2, height: 2.2)
        }
        CATransaction.commit()
    }
}

/// The chevron at the end of a card that opens and closes it: points down, turns up when open. VoiceOver: a disclosure
/// triangle, "Details", collapsed or expanded.
@MainActor
final class CardChevron: NSView {
    private let shape = CAShapeLayer()
    private(set) var isOpen = false
    var hovering = false { didSet { if hovering != oldValue { restyle() } } }
    var onPress: (() -> Void)?
    var style: AccountStyle { didSet { restyle() } }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(shape)
        shape.fillColor = nil
        shape.lineWidth = 1.6
        shape.lineCap = .round
        shape.lineJoin = .round
        shape.actions = ["position": NSNull(), "bounds": NSNull(), "strokeColor": NSNull()]
        setAccessibilityElement(true)
        setAccessibilityRole(.disclosureTriangle)
        setAccessibilityLabel(AccountStrings.details)
        setAccessibilityValue(0)
        setAccessibilityExpanded(false)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func set(open: Bool, animated: Bool) {
        guard open != isOpen else { return }
        isOpen = open
        setAccessibilityValue(open ? 1 : 0)
        setAccessibilityExpanded(open)
        Spring.set(shape, "transform.rotation.z", to: open ? CGFloat.pi : 0, animated: animated, reduced: style.reducedMotion, damping: 22, stiffness: 300)
        restyle()
        // VoiceOver says the new state.
        NSAccessibility.post(element: self, notification: .valueChanged)
    }

    private func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.strokeColor = (hovering || isOpen ? style.label2 : style.label3).cgColor
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.bounds = CGRect(x: 0, y: 0, width: 10, height: 10)
        shape.position = CGPoint(x: bounds.midX, y: bounds.midY)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 1.5, y: 3.5))
        p.addLine(to: CGPoint(x: 5, y: 7))
        p.addLine(to: CGPoint(x: 8.5, y: 3.5))
        shape.path = p
        CATransaction.commit()
    }

    override func mouseDown(with event: NSEvent) { onPress?() }
    override func accessibilityPerformPress() -> Bool {
        onPress?()
        return true
    }
}

/// One window in an open card: its name and "42 % used · 58 % left" on a line, the bar with the auto-switch line, and when
/// it resets ("resets in 2 h 50 min · 14:30"). A limit the account does not have is one quiet line ("No weekly limit").
@MainActor
final class DetailMeter: NSView {
    let title = Label(font: AccountStyle.small)
    let amount = Label(font: AccountStyle.detail)
    let bar: UsageBar
    let caption = Label(font: AccountStyle.detail)
    let quiet = Label(font: AccountStyle.detail)
    private(set) var hasLimit = true
    private var shown: AccountCardModel.Window?
    var style: AccountStyle { didSet { restyle() } }

    init(style: AccountStyle) {
        self.style = style
        bar = UsageBar(style: style)
        super.init(frame: .zero)
        wantsLayer = true
        amount.alignment = .right
        for v in [title, amount, bar, caption, quiet] as [NSView] { addSubview(v) }
        quiet.isHidden = true
        // One element for VoiceOver: "5 hours, 42 % used · 58 % left, resets in 2 hr, 50 min · 14:30".
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    var preferredHeight: CGFloat { hasLimit ? (caption.stringValue.isEmpty ? 25 : 39) : 15 }

    func set(_ w: AccountCardModel.Window, detail: PanelRow.WindowDetail?, stale: Bool = false, animated: Bool) {
        shown = w
        hasLimit = w.hasLimit
        for v in [title, amount, bar, caption] as [NSView] { v.isHidden = !w.hasLimit }
        quiet.isHidden = w.hasLimit
        guard w.hasLimit else {
            quiet.stringValue = w.label
            needsLayout = true
            return
        }
        title.stringValue = w.label
        amount.stringValue = detail.map(\.amount).flatMap { $0.isEmpty ? nil : $0 } ?? AccountStrings.usageUnknown
        caption.stringValue = detail?.reset ?? ""
        caption.isHidden = caption.stringValue.isEmpty
        self.stale = stale
        restyle(animated: animated)
        needsLayout = true
    }

    private var stale = false

    /// The bar's colour: the line's (calm grey, amber near the line, coral at it), so the bar keeps its colour when the
    /// card opens.
    var barColor: NSColor { shown.flatMap { UsageCell.tone($0, style: style) } ?? UsageCell.calmFill(style) }

    private func restyle(animated: Bool = false) {
        title.textColor = style.label2
        caption.textColor = style.label3
        quiet.textColor = style.label2
        bar.style = style
        if let w = shown, w.hasLimit {
            bar.set(fraction: w.percent.map { min(1, max(0, $0 / 100)) }, line: w.line, color: barColor, animated: animated)
        }
        amount.textColor = shown.flatMap { UsageCell.tone($0, style: style) } ?? (stale ? style.label2 : style.label)
    }

    override func layout() {
        super.layout()
        let w = bounds.width
        let aw = min(amount.fittingWidth, w * 0.7)
        title.frame = CGRect(x: 0, y: 0, width: max(0, min(title.fittingWidth, w - aw - 8)), height: 15)
        amount.frame = CGRect(x: w - aw, y: 0, width: aw, height: 15)
        bar.frame = CGRect(x: 0, y: 18, width: w, height: 5)
        caption.frame = CGRect(x: 0, y: 25, width: w, height: 14)
        quiet.frame = CGRect(x: 0, y: 0, width: w, height: 15)
    }

    /// What VoiceOver says of this window; its parts are not elements of their own.
    override func accessibilityValue() -> Any? { spoken }
    override func accessibilityChildren() -> [Any]? { [] }
    var spoken: String {
        guard hasLimit else { return quiet.stringValue }
        return [title.stringValue, amount.stringValue, caption.stringValue].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    // l10n-scan: off (panel state for tests and the demo, not UI)
    func describe() -> String {
        guard hasLimit else { return quiet.stringValue }
        return "\(title.stringValue) \(amount.stringValue)" + (caption.stringValue.isEmpty ? "" : " (\(caption.stringValue))")
    }
    // l10n-scan: on
}

extension PanelRowView: NSViewToolTipOwner {
    /// Over the name of an account whose login does not say when it ends: the line itself says nothing of it.
    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint, userData data: UnsafeMutableRawPointer?) -> String { row.card.login.help }
}

extension PanelRowView: NSTextFieldDelegate {
    /// Return keeps the name, Esc leaves it (and does not close the panel), Tab keeps it and goes on.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)), #selector(NSResponder.insertTab(_:)), #selector(NSResponder.insertBacktab(_:)):
            commitName()
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            cancelRename()
            return true
        default:
            return false
        }
    }
}
