import AccountViewKit
import AppKit
import LocaleKit

/// Zembil's menu bar panel: the bat, the name, the version and the global key, with the sounds' speaker on the right; an
/// update that waits, with its pill; Show or
/// Hide Zembil; New Tab, Settings and Agents; the open tabs with their state (a click shows Zembil on that tab); the Claude
/// accounts in one row while that feature is on; under the hairline "Check for Updates…" and About, Tour and Quit. In the
/// accounts panel's design language (glass, type, springs), and as calm.
///
/// The keys work as in a menu: ↑ ↓ from line to line, ← → along a line, Tab and ⇧Tab through everything, Return or
/// Space chooses, Esc closes (the window's), ⌘Q quits. VoiceOver reads a group of labelled buttons.
@MainActor
public final class ZembilMenuView: NSView {
    public static let width: CGFloat = 344
    static let pad: CGFloat = 14
    /// Rows the list shows before it scrolls.
    public static let visibleRows = 8

    public private(set) var state: ZembilMenuState
    public var look: PanelLook { didSet { restyle() } }
    /// Glass drawn as a still stand-in: pictures made without a screen.
    public var stillGlass = false { didSet { glass.apply(look, still: stillGlass) } }
    /// A choice was made; the controller closes the panel and hands it to the app.
    public var onAction: ((ZembilMenuAction) -> Void)?
    /// The preferred height changed (rows came or went), and how the panel's parts go to their new places. Called just before
    /// they start.
    public var onHeightChange: ((CGFloat, PanelMotion.Pace) -> Void)?
    /// What moves here, and with it the window's height (which the controller sends on its way): as in the accounts panel.
    public private(set) lazy var motion = PanelMotion(view: self)
    /// A key came up (the controller waits for the key whose press closed the panel).
    public var onKeyUp: ((UInt16) -> Void)?
    /// While a key's press chooses: that key (its release is still to come), for `onAction`.
    public private(set) var choosingKey: UInt16?

    private let glass = PanelGlassView()
    let bat = BatMarkView()
    let name = MenuLabel(ZembilMenuStrings.appName, font: PanelLook.titleFont)
    private let version = MenuLabel(font: NSFont.systemFont(ofSize: 11))
    private let hint = MenuLabel(font: PanelLook.detailFont)
    let header = MenuFlippedView()
    /// The sounds' speaker at the header's right; hidden in a copy without sounds.
    let sound: SoundButton
    let notice: NoticeBox
    /// An update that waits (docs/v2/updates.md); hidden while none does.
    let update: UpdateBox
    let primary: PrimaryButton
    let tiles: [TileButton]
    private let tabsCaption = MenuLabel(ZembilMenuStrings.tabs, font: PanelLook.smallFont)
    private let tabsCount = MenuLabel(font: PanelLook.smallFont)
    private let noTabs = MenuLabel(ZembilMenuStrings.noTabs, font: PanelLook.detailFont)
    let list = MenuListScroll()
    /// Holds the list; its mask fades the list's edge where more rows lie beyond it.
    private let listHolder = NSView()
    /// The height the list has, or is on its way to.
    private var listHeight: CGFloat = 0
    private let fadeMask = CAGradientLayer()
    private let listContent = MenuFlippedView()
    private(set) var rows: [String: TabRowView] = [:]
    private(set) var accountsRow: AccountsRowView?
    let hairline = MenuFlippedView()
    /// "Check for Updates…"; hidden where nothing checks for updates and while an update waits.
    let check: CheckRow
    let footer: [FooterButton]
    public private(set) var focus = ZembilMenuFocus(lines: [])
    /// The keys chose the item (its ring shows); the pointer chooses without one.
    private var byKeys = false
    private var lastHeight: CGFloat = 0

    public init(state: ZembilMenuState, look: PanelLook) {
        self.state = state
        self.look = look
        notice = NoticeBox(look: look)
        update = UpdateBox(look: look)
        sound = SoundButton(look: look)
        check = CheckRow(look: look)
        primary = PrimaryButton(look: look)
        tiles = [TileButton(action: .newTab, symbol: "plus", title: ZembilMenuStrings.newTab, shortcut: "⌘T", look: look),
                 TileButton(action: .settings, symbol: "gearshape", title: ZembilMenuStrings.settings, shortcut: "⌘,", look: look),
                 TileButton(action: .agents, symbol: "chart.bar.xaxis", title: ZembilMenuStrings.agents, shortcut: "⇧⌘A", look: look)]
        footer = [FooterButton(action: .about, title: ZembilMenuStrings.about, spoken: ZembilMenuStrings.aboutSpoken, look: look),
                  FooterButton(action: .tour, title: ZembilMenuStrings.tour, spoken: ZembilMenuStrings.tourSpoken, look: look),
                  FooterButton(action: .quit, title: ZembilMenuStrings.quit, spoken: ZembilMenuStrings.quitSpoken, key: "⌘Q", look: look)]
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: 300))
        wantsLayer = true
        addSubview(glass)
        glass.radius = PanelLook.radius
        header.setAccessibilityElement(true)
        header.setAccessibilityRole(.staticText)
        for v in [bat, name, version, hint] as [NSView] { header.addSubview(v) }
        hint.lineBreakMode = .byTruncatingTail
        noTabs.alignment = .center
        list.drawsBackground = false
        list.hasVerticalScroller = true
        list.autohidesScrollers = true
        list.scrollerStyle = .overlay
        list.borderType = .noBorder
        list.contentView.drawsBackground = false
        list.documentView = listContent
        list.setAccessibilityLabel(ZembilMenuStrings.tabs)
        list.onScroll = { [weak self] in self?.updateFades() }
        listHolder.wantsLayer = true
        listHolder.addSubview(list)
        fadeMask.actions = ["position": NSNull(), "bounds": NSNull(), "colors": NSNull(), "locations": NSNull()]
        tabsCount.alignment = .right
        hairline.wantsLayer = true
        for v in [header, sound, notice, update, primary] + tiles + [tabsCaption, tabsCount, noTabs, listHolder, hairline, check] + footer as [NSView] { addSubview(v) }
        for item in [sound, notice.useOther, notice.change, update.restart, update.view, primary] + tiles + [check] + footer as [MenuItemView] { wire(item) }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(ZembilMenuStrings.appName)
        restyle()
        apply(state, animated: false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override public var isFlipped: Bool { true }
    override public var acceptsFirstResponder: Bool { true }

    private func wire(_ item: MenuItemView) {
        item.onAct = { [weak self] action in self?.choose(action) }
        item.onHover = { [weak self] action in self?.pointerChose(action) }
    }

    // MARK: state

    /// Brings every part up to date. Rows that stay keep their layers and glide to their new places.
    public func apply(_ new: ZembilMenuState, animated: Bool) {
        let animated = animated && !look.reducedMotion
        state = new
        var absent: [NSView] = [notice, update, check].filter(\.isHidden)
        if let v = new.version, !v.isEmpty {
            version.stringValue = v
            header.setAccessibilityLabel(ZembilMenuStrings.spokenHeader(v))
        } else {
            version.stringValue = ""
            header.setAccessibilityLabel(ZembilMenuStrings.appName)
        }
        hint.attributedStringValue = hintText(new.hotKeyLabel)
        // No hint without a key (none set), nor while the key has a problem (the warning says it).
        hint.isHidden = new.hotKeyProblem != nil || new.hotKeyLabel.isEmpty
        notice.isHidden = new.hotKeyProblem == nil
        if let problem = new.hotKeyProblem { notice.set(problem, alternative: new.hotKeyAlternative) }
        sound.isHidden = new.soundsOn == nil
        if let on = new.soundsOn { sound.set(on: on) }
        update.isHidden = new.update?.notice == nil
        if let waiting = new.update?.notice { update.set(waiting) }
        // Beside an update that waits for the quit the check would only be dimmed: its row says what to do instead.
        check.isHidden = new.update == nil || new.update?.notice?.kind == .ready
        if let u = new.update { check.set(u.check, enabled: u.canCheck) }
        primary.shown = new.panelShown

        let ids = new.rows.map(\.id)
        for (id, row) in rows where !ids.contains(id) {
            rows.removeValue(forKey: id)
            if animated, row.frame != .zero {
                MenuSpring.fade(row.layer!, to: 0, animated: true, duration: 0.16)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { row.removeFromSuperview() }
            } else {
                row.removeFromSuperview()
            }
        }
        for model in new.rows {
            if let row = rows[model.id] {
                row.apply(model, animated: animated)
            } else {
                let row = TabRowView(row: model, look: look)
                wire(row)
                rows[model.id] = row
                listContent.addSubview(row)
                if animated, let layer = row.layer {
                    layer.opacity = 0
                    MenuSpring.fade(layer, to: 1, animated: true)
                }
            }
        }
        tabsCount.stringValue = new.rows.isEmpty ? "" : LocaleFormat.count(new.rows.filter(\.isTab).count)
        noTabs.isHidden = !new.rows.isEmpty

        if let accounts = new.accounts {
            if let accountsRow {
                accountsRow.apply(accounts)
            } else {
                let row = AccountsRowView(accounts: accounts, look: look)
                wire(row)
                addSubview(row)
                accountsRow = row
                absent.append(row)
            }
        } else if let row = accountsRow {
            row.removeFromSuperview()
            accountsRow = nil
        }

        for v in absent where animated && !v.isHidden { PanelMotion.fadeIn(v) }

        let was = focus.current
        focus.update(lines: new.lines)
        if was != nil, focus.current == nil { byKeys = false }
        showFocus()
        relayout(animated: animated)
    }

    /// "F2 shows and hides" with the key a little stronger, wherever the language puts it.
    private func hintText(_ key: String) -> NSAttributedString {
        let text = ZembilMenuStrings.hotKeyHint(key)
        let out = NSMutableAttributedString(string: text, attributes: [.font: PanelLook.detailFont, .foregroundColor: look.label2])
        if !key.isEmpty, let range = text.range(of: key) {
            out.addAttributes([.font: NSFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: look.label], range: NSRange(range, in: text))
        }
        return out
    }

    private func restyle() {
        glass.apply(look, still: stillGlass)
        bat.colour = look.label
        name.textColor = look.label
        version.textColor = look.label3
        hint.attributedStringValue = hintText(state.hotKeyLabel)
        tabsCaption.textColor = look.label2
        tabsCount.textColor = look.label3
        noTabs.textColor = look.label3
        hairline.layer?.backgroundColor = look.hairline.cgColor
        notice.look = look
        update.look = look
        for item in allItems { item.look = look }
        for row in rows.values { row.apply(row.row, animated: false) }
        appearance = NSAppearance(named: look.isDark ? .darkAqua : .aqua)
    }

    var allItems: [MenuItemView] {
        // The problem line's pills only while it shows; the update's pill and "Check for Updates…" likewise.
        var items: [MenuItemView] = sound.isHidden ? [] : [sound]
        if !notice.isHidden { items += notice.pills as [MenuItemView] }
        if !update.isHidden { items += update.pills }
        items.append(primary)
        items += tiles as [MenuItemView]
        items += state.rows.compactMap { rows[$0.id] } as [MenuItemView]
        if let accountsRow { items.append(accountsRow) }
        if !check.isHidden { items.append(check) }
        return items + footer as [MenuItemView]
    }

    func item(_ action: ZembilMenuAction) -> MenuItemView? { allItems.first { $0.action == action } }

    // MARK: choosing

    private func choose(_ action: ZembilMenuAction) {
        onAction?(action)
    }

    private func pointerChose(_ action: ZembilMenuAction?) {
        // The pointer moving over the panel takes over from the keys, as in a menu; leaving an item lets it go.
        byKeys = false
        focus.choose(action)
        showFocus()
    }

    private func showFocus() {
        for item in allItems {
            item.isChosen = item.action == focus.current
            item.showsRing = byKeys
        }
        if let current = focus.current, let row = state.rows.first(where: { $0.action == current }), let view = rows[row.id] {
            list.contentView.scrollToVisible(view.frame.insetBy(dx: 0, dy: -4))
            list.reflectScrolledClipView(list.contentView)
        }
    }

    /// The keys, as a menu takes them. Returns false for a key the panel does not use (Esc goes to the window).
    @discardableResult
    public func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if flags == .command, event.charactersIgnoringModifiers?.lowercased() == "q" {
            choose(.quit, key: event.keyCode)
            return true
        }
        if flags == .command, event.charactersIgnoringModifiers == "," {
            choose(.settings, key: event.keyCode)
            return true
        }
        if flags == .command, event.charactersIgnoringModifiers?.lowercased() == "t" {
            choose(.newTab, key: event.keyCode)
            return true
        }
        let move: ZembilMenuFocus.Move? = switch event.keyCode {
        case 126: .up
        case 125: .down
        case 123: .left
        case 124: .right
        case 48: flags.contains(.shift) ? .previous : .next
        default: nil
        }
        if let move {
            byKeys = true
            focus.move(move)
            showFocus()
            return true
        }
        switch event.keyCode {
        case 36, 76, 49: // Return, Enter, Space
            guard let current = focus.current else { return true }
            guard !event.isARepeat else { return true }
            item(current)?.press(true)
            item(current)?.press(false)
            choose(current, key: event.keyCode)
            return true
        default:
            return false
        }
    }

    /// A choice by a key: the key is still down while the choice runs.
    private func choose(_ action: ZembilMenuAction, key: UInt16) {
        choosingKey = key
        defer { choosingKey = nil }
        choose(action)
    }

    override public func keyDown(with event: NSEvent) {
        guard !handleKey(event) else { return }
        // Esc is the window's (it closes the panel), and so are ⌘ keys the panel does not use; any other key is swallowed
        // quietly, as a menu does, instead of a beep.
        if event.keyCode == 53 || event.modifierFlags.contains(.command) { super.keyDown(with: event) }
    }

    override public func keyUp(with event: NSEvent) {
        onKeyUp?(event.keyCode)
        super.keyUp(with: event)
    }

    override public func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, event.modifierFlags.contains(.command), handleKey(event) { return true }
        return super.performKeyEquivalent(with: event)
    }

    /// Nothing chosen (the panel opens that way).
    public func resetFocus() {
        byKeys = false
        focus.choose(nil)
        showFocus()
        list.contentView.scroll(to: .zero)
        list.reflectScrolledClipView(list.contentView)
    }

    // MARK: layout

    private struct Plan {
        var frames: [(NSView, CGRect)] = []
        var rowFrames: [(TabRowView, CGRect)] = []
        var listContentHeight: CGFloat = 0
        var hairlineY: CGFloat = 0
        var height: CGFloat = 0
    }

    private func plan(width w: CGFloat) -> Plan {
        var p = Plan()
        let pad = Self.pad, inner = w - 2 * pad
        var y: CGFloat = 14
        // Header: the bat, the name and the version; the key under them.
        p.frames.append((header, CGRect(x: pad, y: y, width: inner, height: 36)))
        // The speaker sits level with the bat, at the header's right edge.
        if !sound.isHidden {
            let s = SoundButton.side
            p.frames.append((sound, CGRect(x: pad + inner - s + 4, y: y + (36 - s) / 2, width: s, height: s)))
        }
        y += 36 + 12
        if !notice.isHidden {
            let h = notice.preferredHeight(width: inner)
            p.frames.append((notice, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + 10
        }
        if !update.isHidden {
            let h = update.preferredHeight(width: inner)
            p.frames.append((update, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + 10
        }
        p.frames.append((primary, CGRect(x: pad, y: y, width: inner, height: 38)))
        y += 38 + 8
        let gap: CGFloat = 8, tw = (inner - 2 * gap) / 3
        for (i, tile) in tiles.enumerated() {
            p.frames.append((tile, CGRect(x: pad + CGFloat(i) * (tw + gap), y: y, width: tw, height: TileButton.height)))
        }
        y += TileButton.height + 16
        p.frames.append((tabsCaption, CGRect(x: pad + 4, y: y, width: inner * 0.7, height: 15)))
        p.frames.append((tabsCount, CGRect(x: pad + inner * 0.7, y: y, width: inner * 0.3 - 4, height: 15)))
        y += 20
        if state.rows.isEmpty {
            p.frames.append((noTabs, CGRect(x: pad, y: y + 6, width: inner, height: 16)))
            y += TabRowView.height
        } else {
            var ry: CGFloat = 0
            for model in state.rows {
                guard let row = rows[model.id] else { continue }
                let h = TabRowView.height(model)
                p.rowFrames.append((row, CGRect(x: 0, y: ry, width: inner + 2 * 6, height: h)))
                ry += h
            }
            p.listContentHeight = ry
            let shown = min(ry, CGFloat(Self.visibleRows) * TabRowView.height)
            p.frames.append((listHolder, CGRect(x: pad - 6, y: y, width: inner + 12, height: shown)))
            y += shown
        }
        y += 12
        if let accountsRow {
            let h = accountsRow.preferredHeight(width: inner)
            p.frames.append((accountsRow, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + 12
        }
        p.hairlineY = y
        y += 7
        // "Check for Updates…" first under the hairline, with the app's own things, as About sits beside it in a Mac app's menu.
        if !check.isHidden {
            p.frames.append((check, CGRect(x: pad - 6, y: y, width: min(check.preferredWidth, inner + 12), height: 26)))
            y += 26 + 1
        }
        // About and Tour on the left, Quit ⌘Q on the right.
        var x = pad - 6
        for b in footer.dropLast() {
            let bw = min(b.preferredWidth, inner * 0.36)
            p.frames.append((b, CGRect(x: x, y: y, width: bw, height: 26)))
            x += bw + 2
        }
        if let quit = footer.last {
            let qw = min(quit.preferredWidth, w - pad + 6 - x)
            p.frames.append((quit, CGRect(x: w - pad + 6 - qw, y: y, width: qw, height: 26)))
        }
        y += 26 + 9
        p.height = y
        return p
    }

    public func preferredHeight(width: CGFloat = ZembilMenuView.width) -> CGFloat { plan(width: width).height }

    private func relayout(animated: Bool) {
        let pace = animated ? PanelMotion.Pace.parts : .atOnce
        let h = preferredHeight(width: bounds.width)
        if abs(h - lastHeight) > 0.5 {
            lastHeight = h
            onHeightChange?(h, pace)
        }
        layoutParts(pace)
    }

    override public func layout() {
        super.layout()
        // On the way to a new height the parts have their places already: a frame moves the edge alone.
        if motion.isStepping { glass.frame = bounds } else { layoutParts(.atOnce) }
    }

    private func layoutParts(_ pace: PanelMotion.Pace) {
        let w = bounds.width
        let p = plan(width: w)
        glass.frame = bounds
        listHolder.isHidden = state.rows.isEmpty
        if listHolder.isHidden { motion.stop(list) }
        for (v, r) in p.frames {
            if v === listHolder { placeList(r, pace) } else { motion.place(v, at: r, pace) }
        }
        motion.forgetHidden(in: self)
        list.hasVerticalScroller = p.listContentHeight > listHeight
        listContent.frame = CGRect(x: 0, y: 0, width: list.frame.width, height: max(p.listContentHeight, listHeight))
        for (row, r) in p.rowFrames {
            motion.place(row, at: r, pace)
        }
        let line = CGRect(x: Self.pad, y: p.hairlineY, width: w - 2 * Self.pad, height: 1 / max(1, window?.backingScaleFactor ?? 2))
        motion.place(hairline, at: line, pace)
        // Header inside.
        bat.frame = CGRect(x: 0, y: 4, width: 30, height: 27)
        let nw = name.fittingWidth
        // Without the hint (a problem of the key shows below instead) the name sits level with the bat.
        let top: CGFloat = hint.isHidden ? 8.5 : 1
        // The words stop short of the speaker.
        let room = header.bounds.width - (sound.isHidden ? 0 : SoundButton.side + 2)
        name.frame = CGRect(x: 40, y: top, width: nw, height: 18)
        version.frame = CGRect(x: 40 + nw + 4, y: top + 2, width: max(0, room - nw - 44), height: 15)
        hint.frame = CGRect(x: 40, y: 19, width: room - 40, height: 15)
        updateFades()
    }

    /// The list grows and shrinks with what lies under it, so a row that comes shows as far as there is room for it.
    private func placeList(_ frame: CGRect, _ pace: PanelMotion.Pace) {
        let from = listHolder.frame.height, to = frame.height
        let pace = from > 0 ? pace : .atOnce
        motion.place(listHolder, at: CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: from), pace)
        guard to != listHeight || from == 0 else { return }
        listHeight = to
        motion.grow(list, in: listHolder, from: from, to: to, pace) { [weak self] height in
            guard let self else { return }
            self.listHolder.setFrameSize(CGSize(width: frame.width, height: height ?? to))
            self.list.frame = self.listHolder.bounds
            self.updateFades()
        }
    }

    /// Where more rows lie beyond the list's edge (scrolled away above, or below the last row shown), that edge fades out:
    /// with 12 tabs the eye sees that the list goes on.
    private func updateFades() {
        let visible = list.contentView.bounds
        let above = visible.minY > 0.5
        let below = list.hasVerticalScroller && listContent.frame.height - visible.maxY > 0.5
        fades = (above, below)
        guard let layer = listHolder.layer else { return }
        guard above || below, listHolder.bounds.height > 0 else {
            layer.mask = nil
            return
        }
        let h = listHolder.bounds.height, f = min(22 / h, 0.3)
        let clear = NSColor.clear.cgColor, opaque = NSColor.black.cgColor
        // A view's layer runs as the view does: in the holder (not flipped) the mask's first colour is at the bottom.
        let down = listHolder.isFlipped
        let (top, bottom) = (above ? clear : opaque, below ? clear : opaque)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fadeMask.frame = listHolder.bounds
        fadeMask.startPoint = CGPoint(x: 0.5, y: 0)
        fadeMask.endPoint = CGPoint(x: 0.5, y: 1)
        fadeMask.colors = down ? [top, opaque, opaque, bottom] : [bottom, opaque, opaque, top]
        fadeMask.locations = [0, NSNumber(value: Double(f)), NSNumber(value: Double(1 - f)), 1]
        layer.mask = fadeMask
        CATransaction.commit()
    }

    /// For tests: whether the list fades at its top and at its bottom.
    private(set) var fades = (above: false, below: false)

    // MARK: describing

    /// The panel as text, for tests and the control channel.
    public func describe() -> String {
        // l10n-scan: off (panel state for tests and ctl, not UI)
        var lines = ["header: \(name.stringValue) \(version.stringValue)" + (hint.isHidden ? "" : " · \(hint.stringValue)")
            + (sound.isHidden ? "" : " · sounds \(sound.on ? "on" : "off")")]
        if !notice.isHidden { lines.append("notice: \(notice.text.stringValue) [" + notice.pills.map(\.title.stringValue).joined(separator: " | ") + "]") }
        if !update.isHidden { lines.append("update: \(update.text.stringValue) [\(update.pill.title.stringValue)]") }
        lines.append("primary: \(primary.title.stringValue)")
        lines.append("tiles: " + tiles.map(\.title.stringValue).joined(separator: " | "))
        lines.append("tabs: \(state.rows.filter(\.isTab).count)")
        for model in state.rows {
            lines.append("  " + (model.parent == nil ? "" : "  ↳ ") + (model.isCurrent ? "* " : "") + "\(model.title)" + (model.words.map { " — \($0)" } ?? "")
                + (model.tool.map { " [\($0.rawValue)]" } ?? ""))
        }
        if let accountsRow { lines.append("accounts: \(accountsRow.name.stringValue) · \(accountsRow.usage.stringValue)") }
        if !check.isHidden { lines.append("check: \(check.title.stringValue)" + (check.enabled ? "" : " (dimmed)")) }
        lines.append("footer: " + footer.map { $0.title.stringValue + ($0.key.map { " " + $0.stringValue } ?? "") }.joined(separator: " | "))
        if let current = focus.current { lines.append("chosen: \(current)" + (byKeys ? " (keys)" : "")) }
        // l10n-scan: on
        return lines.joined(separator: "\n")
    }

    /// One-line texts that do not fit their room (tests: no word is cut in any language).
    public func cutTexts() -> [String] {
        layoutSubtreeIfNeeded()
        var cut: [String] = []
        let labels: [MenuLabel] = [name, hint, primary.title, tabsCaption, noTabs] + tiles.map(\.title) + footer.map(\.title)
            + (notice.isHidden ? [] : [notice.text] + notice.pills.map(\.title))
            + (update.isHidden ? [] : [update.text, update.pill.title]) + (check.isHidden ? [] : [check.title])
            + (accountsRow.map { [$0.name, $0.usage] } ?? [])
        for label in labels where !label.isHidden && label.superview != nil && label.isCut { cut.append(label.stringValue) }
        return cut
    }

    /// Chooses an item as a click on it would (the control channel); false when the panel shows no such item.
    @discardableResult
    public func press(_ action: ZembilMenuAction) -> Bool {
        guard let item = item(action), !item.isHiddenOrHasHiddenAncestor else { return false }
        return item.accessibilityPerformPress()
    }

    public var focusedForTesting: ZembilMenuAction? { focus.current }
    public var ringShowsForTesting: Bool { byKeys }
    func rowView(_ id: String) -> TabRowView? { rows[id] }
}

/// The list's scroll view; it says when it scrolled (the edges fade).
@MainActor
final class MenuListScroll: NSScrollView {
    var onScroll: (() -> Void)?
    override func reflectScrolledClipView(_ clipView: NSClipView) {
        super.reflectScrolledClipView(clipView)
        onScroll?()
    }
}

/// A plain flipped view: the list's document.
@MainActor
final class MenuFlippedView: NSView {
    override var isFlipped: Bool { true }
}
