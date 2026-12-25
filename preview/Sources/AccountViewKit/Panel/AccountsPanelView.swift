import AccountKit
import AppKit
import Observation

/// The panel that hangs from the accounts' menu bar item (or opens from the island's menu and the settings window): the active
/// account large, every account in priority order as a one-line card that opens downward for its details (one at a time;
/// carry a card to reorder), auto-switch in two lines with what it would do next, what the item shows, and the ways to add
/// an account. The rules are edited in the settings window's Claude accounts section (feat/v2-sw-sections-b): "Rules ›"
/// asks the app to open it (`onOpenRules`); before, they had a page of their own here that slid over. The clock beside
/// "Rules ›" slides the history page over (feat/acct-history, `PanelHistoryView`): what happened to the accounts, newest
/// first; Back or Esc return. Without the auto-switch block (the feature off, no account saved) a clock in the header opens
/// it while there is something to show. Glass on screen; a drawn stand-in for pictures.
@MainActor
public final class AccountsPanelView: NSView {
    public let service: AccountService
    public var theme: AccountTheme { didSet { if theme != oldValue { restyle(); refresh(animated: false) } } }
    /// What the menu bar item shows; the panel offers the six.
    public var display: MenuBarDisplay = .standard { didSet { if display != oldValue { displaySegments.select(MenuBarDisplay.allCases.firstIndex(of: display) ?? 0, animated: true) } } }
    /// The item shows the active account's name before its figures.
    public var showsName = false { didSet { if showsName != oldValue { nameSwitch.set(showsName, animated: true) } } }
    public var now: () -> Date = { Date() }
    /// Glass is drawn as a still stand-in: for pictures made without a screen.
    public var stillGlass = false { didSet { restyle() } }

    /// "Rules ›" under auto-switch: the app opens the settings window at Claude accounts, where the rules are edited (and
    /// closes this panel). nil: "Rules ›" does not show.
    public var onOpenRules: (() -> Void)? {
        didSet {
            guard (onOpenRules != nil) != rules.opensRules else { return }
            rules.opensRules = onOpenRules != nil
            relayout(animated: false)
            // "Rules ›" came or went where Tab goes: the key view loop is built again from where the views stand.
            rules.layoutSubtreeIfNeeded()
            keyLoopOrder = nil
            followOrderWithTab()
        }
    }
    /// The display was chosen here.
    public var onDisplay: ((MenuBarDisplay) -> Void)?
    /// "Show account name" was switched here.
    public var onShowsName: ((Bool) -> Void)?
    public var onOpenSettings: (() -> Void)?
    public var onSignIn: ((AccountService.SignInLaunch) -> Void)?
    /// The preferred height changed (a part opened, an account came), and how what shows goes to its new places. Called just
    /// before it starts.
    public var onHeightChange: ((CGFloat, PanelMotion.Pace) -> Void)?
    /// What moves here, and with it the window's height (which the controller sends on its way).
    public private(set) lazy var motion = PanelMotion(view: self)

    /// 412 since 2026-12-18 (was 384): "Next read 19:55:21" and the title side by side in every language, with room for
    /// wider digits (German needs 403).
    public static let width: CGFloat = 412
    static let pad: CGFloat = 16
    static let gap: CGFloat = 10
    /// Between two cards of the list.
    static let rowGap: CGFloat = 6

    /// The accounts, or what happened to them (feat/acct-history).
    public enum Page: Equatable, Sendable { case accounts, history }
    public private(set) var page = Page.accounts
    /// The history page's own scroll view, beside the accounts' (the pages slide).
    let historyScroll = NSScrollView()
    let historyPage: PanelHistoryView
    /// Entries the history page shows: a page at first, more with each "Show older"; back to one page when the panel opens.
    private var historyLimit = PanelHistoryView.pageSize

    private(set) var style: AccountStyle
    private var fixedContrast: Bool?, fixedTransparency: Bool?, fixedMotion: Bool?
    private let glass = PanelGlass()
    let scroll = NSScrollView()
    private let content = FlippedView()
    private var minuteTimer: Timer?

    private let glyph = GlyphView()
    let title = Label(AccountStrings.title, font: AccountStyle.title)
    let subtitle = Label(font: AccountStyle.detail)
    let refreshButton: PillButton
    let settingsButton: PillButton
    /// The history's door in the header, when the auto-switch block with its clock does not show (the feature off, no
    /// account saved) and there is something to show: a removed account, a failure written before.
    let historyButton: PillButton
    let banner: BannerView
    let hero: PanelHeroView
    private let priorityTitle = Label(AccountStrings.priority, font: AccountStyle.small)
    private let dragHint = Label(AccountStrings.dragHint, font: AccountStyle.detail)
    private(set) var rows: [AccountID: PanelRowView] = [:]
    private(set) var order: [AccountID] = []
    let rules: PanelRulesView
    private let displayTitle = Label(AccountStrings.menuBarShows, font: AccountStyle.small)
    let displaySegments: GlassSegments
    /// "Show account name", under the display choice; it works with every display.
    let nameSwitch: GlassSwitch
    private let nameLabel = Label(AccountStrings.showAccountName, font: AccountStyle.small)
    /// How often the active account is read, and how soon Refresh may read again: 3, 5, 10 or 15 minutes (owner,
    /// 2026-12-18: clear choices rather than a slider; 2026-12-19: 3 minutes at least, Anthropic answered 429 at 30 s).
    private let readTitle = Label(AccountStrings.readIntervalTitle, font: AccountStyle.small)
    let readSegments: GlassSegments
    let signInButton: PillButton, addButton: PillButton
    private let emptyArt: EmptyMark
    private let emptyTitle = Label(font: AccountStyle.title), emptyDetail = Label(font: AccountStyle.detail)

    private var bannerKind = AccountsSectionView.BannerKind.none
    private var reading = false
    private var readTimer: Timer?
    private var readingSince: Date?
    private var lastHeight: CGFloat = 0
    private var watching = false
    /// The card being carried: where it started, where the pointer took hold, where it would land, whether it was open
    /// (it closes while carried and opens again where it lands).
    private struct Carry {
        var id: AccountID
        var start: CGFloat
        var grab: CGFloat
        var target: Int
        var moved = false
        var reopen = false
    }
    private var carry: Carry?
    /// The open card (feat/v2-compact-cards): one at a time, so the list stays a list; remembered while the panel stays
    /// open, all closed when it opens again (`collapseCards`).
    public private(set) var expandedID: AccountID?
    /// The columns the cards share.
    private(set) var columns = PanelColumns()
    /// The history shows its foot, and goes on showing it while the foot's height changes.
    private var holdsFoot = false
    /// The order the window's key view loop was last built for: Tab walks the cards as they show (`recalculateKeyViewLoop`).
    private var keyLoopOrder: [AccountID]?

    public init(service: AccountService, theme: AccountTheme) {
        self.service = service
        self.theme = theme
        let style = AccountStyle(theme: theme, options: DisplayOptions.system())
        self.style = style
        refreshButton = PillButton(AccountStrings.refresh, symbol: "arrow.clockwise", kind: .quiet, style: style)
        settingsButton = PillButton("", symbol: "gearshape", kind: .plain, style: style)
        // l10n-scan: off (SF Symbol names, not UI)
        historyButton = PillButton("", symbol: "clock.arrow.circlepath", kind: .plain, style: style)
        // l10n-scan: on
        banner = BannerView(style: style)
        hero = PanelHeroView(style: style)
        rules = PanelRulesView(style: style)
        historyPage = PanelHistoryView(style: style)
        displaySegments = GlassSegments(MenuBarDisplay.allCases.map(\.label), style: style)
        nameSwitch = GlassSwitch(style: style)
        readSegments = GlassSegments(AccountSettings.readEveryChoices.map { AccountFormat.interval($0) }, style: style)
        signInButton = PillButton(AccountStrings.signInAnother, symbol: "person.crop.circle.badge.plus", kind: .plain, style: style)
        addButton = PillButton(AccountStrings.addCurrent, symbol: "plus", kind: .plain, style: style)
        emptyArt = EmptyMark(style: style)
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: 400))
        wantsLayer = true
        addSubview(glass)
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.borderType = .noBorder
        scroll.contentView.drawsBackground = false
        scroll.documentView = content
        addSubview(scroll)
        content.wantsLayer = true
        // The two pages slide by their layers: layer-backed from the start, not only once the window is on screen.
        scroll.wantsLayer = true
        historyScroll.wantsLayer = true
        historyScroll.drawsBackground = false
        historyScroll.hasVerticalScroller = true
        historyScroll.autohidesScrollers = true
        historyScroll.scrollerStyle = .overlay
        historyScroll.borderType = .noBorder
        historyScroll.contentView.drawsBackground = false
        historyScroll.documentView = historyPage
        historyScroll.isHidden = true
        addSubview(historyScroll)
        historyPage.onBack = { [weak self] in self?.showPage(.accounts, animated: true) }
        historyPage.onClear = { [weak self] in self?.service.clearHistory() }
        historyPage.onShowOlder = { [weak self] in
            guard let self else { return }
            self.historyLimit += PanelHistoryView.pageSize
            self.updateHistory(animated: false)
            self.relayout(animated: false)
        }
        historyPage.motion = motion
        historyPage.onHeightChange = { [weak self] animated in self?.historyFootChanged(animated: animated) }
        motion.onPageHeight = { [weak self] height in self?.keepScroll(within: height) }
        emptyTitle.alignment = .center
        emptyDetail.alignment = .center
        emptyDetail.maximumNumberOfLines = 4
        emptyDetail.lineBreakMode = .byWordWrapping
        for v in [glyph, title, subtitle, refreshButton, historyButton, settingsButton, banner, hero, priorityTitle, dragHint, rules, displayTitle, displaySegments, nameSwitch, nameLabel, readTitle, readSegments,
                  signInButton, addButton, emptyArt, emptyTitle, emptyDetail] as [NSView] { content.addSubview(v) }
        settingsButton.setAccessibilityLabel(AccountStrings.openSettings)
        settingsButton.toolTip = AccountStrings.openSettings
        settingsButton.onPress = { [weak self] in self?.onOpenSettings?() }
        historyButton.setAccessibilityLabel(AccountStrings.history)
        historyButton.toolTip = AccountStrings.history
        historyButton.onPress = { [weak self] in self?.showPage(.history, animated: true) }
        refreshButton.onPress = { [weak self] in self?.refreshPressed() }
        banner.onAction = { [weak self] in self?.bannerAction() }
        hero.onSignInAgain = { [weak self] id in self?.signIn(for: id) }
        displaySegments.title = AccountStrings.menuBarShows
        displaySegments.select(MenuBarDisplay.allCases.firstIndex(of: display) ?? 0, animated: false)
        displaySegments.onChange = { [weak self] i in
            guard let self else { return }
            let choice = MenuBarDisplay.allCases[i]
            self.display = choice
            self.onDisplay?(choice)
        }
        nameSwitch.label = AccountStrings.showAccountName
        nameSwitch.set(showsName, animated: false)
        nameSwitch.onChange = { [weak self] on in
            guard let self else { return }
            self.showsName = on
            self.onShowsName?(on)
        }
        readSegments.title = AccountStrings.readIntervalTitle
        readSegments.toolTip = AccountStrings.readIntervalDetail
        readTitle.toolTip = AccountStrings.readIntervalDetail
        readSegments.setAccessibilityHelp(AccountStrings.readIntervalDetail)
        readSegments.select(Self.readChoice(service.state.settings.readEvery), animated: false)
        readSegments.onChange = { [weak self] i in
            guard let self, AccountSettings.readEveryChoices.indices.contains(i) else { return }
            self.service.setReadEvery(AccountSettings.readEveryChoices[i])
            self.updateRefresh(now: self.now())
        }
        rules.onAutoSwitch = { [weak self] on in self?.service.setAutoSwitch(on) }
        rules.onOpenRules = { [weak self] in self?.onOpenRules?() }
        rules.onOpenHistory = { [weak self] in self?.showPage(.history, animated: true) }
        signInButton.onPress = { [weak self] in self?.signIn() }
        addButton.onPress = { [weak self] in
            guard let self else { return }
            Task { await self.service.addCurrentLogin() }
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AccountStrings.title)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        restyle()
        refresh(animated: false)
        watch()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override public var isFlipped: Bool { true }

    /// Accessibility options from outside (tests, pictures); nil follows the system's.
    public func setDisplayOptions(contrast: Bool?, transparency: Bool?, motion: Bool?) {
        fixedContrast = contrast
        fixedTransparency = transparency
        fixedMotion = motion
        restyle()
        refresh(animated: false)
    }

    @objc private func displayOptionsChanged() {
        restyle()
        refresh(animated: false)
    }

    // MARK: pages

    /// Turns to a page: the new one slides in from its side on a spring (at once with Reduce Motion), the other goes. The
    /// keyboard follows a press from the keyboard: to Back on the history page, to the clock on the way back.
    public func showPage(_ new: Page, animated: Bool) {
        guard new != page else { return }
        let keyboard = window.map { w in
            w.firstResponder === rules.historyButton || w.firstResponder === historyButton || historyPage.subviews.contains { $0 === w.firstResponder }
        } ?? false
        page = new
        if new == .history {
            historyPage.setConfirming(false, animated: false)
            updateHistory(animated: false)
            historyScroll.contentView.scroll(to: .zero)
        }
        scroll.isHidden = false
        historyScroll.isHidden = false
        relayout(animated && !style.reducedMotion ? .pages : .atOnce)
        if keyboard { window?.makeFirstResponder(new == .history ? historyPage.backButton : (historyButton.isHidden ? rules.historyButton : historyButton)) }
        NSAccessibility.post(element: self, notification: .layoutChanged)
        let outgoing = new == .history ? scroll : historyScroll
        motion.whenThere(outgoing) { [weak self] in
            guard let self else { return }
            outgoing.isHidden = true
            if new == .accounts { self.dropHistoryRows() }
            self.window?.recalculateKeyViewLoop()
        }
    }

    /// Off the history page its rows go (built again when it is turned to): a page of 100 or 1000 rows kept out of sight
    /// would still be measured, and the accounts page laid out at every pointer move of a carried card (review of
    /// feat/acct-history: 33 ms per layout after "Show older" nine times).
    private func dropHistoryRows() {
        guard historyPage.model != PanelHistory() else { return }
        historyPage.apply(PanelHistory(), animated: false)
        historyPage.frame.size.height = 0
    }

    /// Esc on the history page: a question at its foot is answered "Keep" first, then the page goes back to the accounts.
    /// True when it did either.
    public func goBack() -> Bool {
        guard page == .history else { return false }
        if historyPage.confirming {
            historyPage.setConfirming(false)
            return true
        }
        showPage(.accounts, animated: true)
        return true
    }

    /// The panel opens on its accounts, the history at its first page.
    public func resetPages() {
        historyLimit = PanelHistoryView.pageSize
        showPage(.accounts, animated: false)
        historyPage.setConfirming(false, animated: false)
        dropHistoryRows()
    }

    /// The history page's foot asks before it clears, as Clear… makes it (pictures, tests).
    public func askToClearHistory(animated: Bool = false) { historyPage.setConfirming(true, animated: animated) }

    /// What VoiceOver reads for each row the history page shows, top to bottom.
    public var historySentences: [String] { historyPage.shownRows.map(\.row.spoken) }

    /// The history page brought up to date with the service: names as the accounts are called now, the days as the clock
    /// stands.
    private func updateHistory(animated: Bool) {
        let s = service
        let model = PanelHistory.make(s.history, name: { s.state.account($0)?.name }, now: now(), limit: historyLimit)
        guard model != historyPage.model else { return }
        historyPage.apply(model, animated: animated)
    }

    // MARK: following the service

    private func watch() {
        guard !watching else { return }
        watching = true
        withObservationTracking {
            _ = service.state
            _ = service.activeID
            _ = service.unsavedLogin
            _ = service.swapToolRunning
            _ = service.activity
            _ = service.notice
            _ = service.lastDecision
            _ = service.history
            // The active login may be refused without anything else changing.
            _ = service.activeID.map { service.loginTime(of: $0) }
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.watching = false
                self.readDone()
                self.refresh(animated: true)
                self.watch()
            }
        }
    }

    private func restyle() {
        let options = DisplayOptions.system().overriding(contrast: fixedContrast, transparency: fixedTransparency, motion: fixedMotion)
        style = AccountStyle(theme: theme, options: options)
        let s = style
        glass.apply(s, still: stillGlass)
        title.textColor = s.label
        subtitle.textColor = s.label2
        priorityTitle.textColor = s.label2
        dragHint.textColor = s.label3
        displayTitle.textColor = s.label2
        nameLabel.textColor = s.label
        emptyTitle.textColor = s.label
        emptyDetail.textColor = s.label2
        glyph.color = s.accent
        for b in [refreshButton, historyButton, settingsButton, signInButton, addButton] { b.style = s }
        banner.style = s
        hero.style = s
        rules.style = s
        historyPage.style = s
        displaySegments.style = s
        nameSwitch.style = s
        readTitle.textColor = s.label2
        readSegments.style = s
        emptyArt.style = s
        for row in rows.values { row.style = s }
        appearance = NSAppearance(named: s.dark ? .darkAqua : .aqua)
    }

    /// Brings every part up to date with the service.
    public func refresh(animated: Bool) {
        let s = service, now = now()
        let animated = animated && !style.reducedMotion
        let enabled = s.settings.enabled
        var sub = ""
        if enabled, !s.accounts.isEmpty {
            sub = AccountStrings.accountCount(s.accounts.count)
        }
        subtitle.stringValue = sub
        subtitle.isHidden = sub.isEmpty
        glyph.fill = s.activeAccount?.usage?.window(.fiveHour)?.percent(at: now).map { $0 / 100 }

        // The banner, as the accounts section over the cards shows it (the settings window's Claude accounts).
        if let content = AccountsSectionView.banner(s, now: now) {
            bannerKind = content.kind
            banner.show(symbol: content.symbol, title: content.title, detail: content.detail, action: content.action, tone: content.tone)
        } else {
            bannerKind = .none
        }
        let comes = banner.isHidden && bannerKind != .none
        banner.isHidden = bannerKind == .none
        if comes, animated { PanelMotion.fadeIn(banner) }

        // The active account.
        if enabled, let h = PanelHero.make(s, now: now) {
            hero.apply(h, animated: animated)
            hero.isHidden = false
        } else {
            hero.isHidden = true
        }

        // The accounts, by priority; a card that stays keeps its layers.
        let ids = enabled ? s.accounts.map(\.id) : []
        for id in rows.keys where !ids.contains(id) {
            rows.removeValue(forKey: id)?.removeFromSuperview()
        }
        if let open = expandedID, !ids.contains(open) { expandedID = nil }
        for (i, account) in (enabled ? s.accounts : []).enumerated() {
            let model = PanelRow.make(account, priority: i + 1, service: s, now: now)
            if let row = rows[account.id] {
                row.apply(model, animated: animated)
            } else {
                let row = PanelRowView(row: model, style: style)
                row.onSwitch = { [weak self] id in
                    guard let self else { return }
                    Task { await self.service.requestSwitch(to: id) }
                }
                row.onSignInAgain = { [weak self] id in self?.signIn(for: id) }
                row.onRotation = { [weak self] id, on in self?.service.setInRotation(id, on) }
                row.onRename = { [weak self] id, name in self?.service.rename(id, to: name) }
                row.onCarry = { [weak self] row, event, phase in self?.carry(row, event, phase) }
                row.onToggle = { [weak self] id in self?.toggleExpanded(id) }
                row.onKeyStep = { [weak self] id, step in self?.moveKeyFocus(from: id, by: step) }
                row.setExpanded(account.id == expandedID, animated: false)
                row.onStep = { [weak self] id, step in
                    guard let self, let at = self.service.state.accounts.firstIndex(where: { $0.id == id }) else { return false }
                    let to = at + step
                    guard to >= 0, to < self.service.accounts.count else { return false }
                    self.service.move(id, to: to)
                    return true
                }
                row.offersSignIn = { [weak self] in self?.onSignIn != nil }
                row.motion = motion
                rows[account.id] = row
                content.addSubview(row)
                if animated { PanelMotion.fadeIn(row) }
            }
        }
        order = ids

        // Auto-switch: two lines here; every rule in the settings window ("Rules ›").
        rules.isHidden = !enabled || s.accounts.isEmpty
        historyButton.isHidden = !rules.isHidden || s.history.isEmpty
        rules.apply(autoSwitch: s.settings.autoSwitch, enabled: enabled && !s.swapToolRunning, forecast: PanelForecast.make(s, now: now), animated: animated)

        // Empty and off.
        let empty = enabled && s.accounts.isEmpty
        emptyArt.isHidden = !(empty || !enabled)
        emptyTitle.isHidden = emptyArt.isHidden
        emptyDetail.isHidden = emptyArt.isHidden
        emptyTitle.stringValue = enabled ? AccountStrings.emptyTitle : AccountStrings.offTitle
        emptyDetail.stringValue = enabled ? AccountStrings.emptyDetail : AccountStrings.offDetail
        let rowsShown = enabled && !s.accounts.isEmpty
        priorityTitle.isHidden = !rowsShown
        dragHint.isHidden = !rowsShown || s.accounts.count < 2
        signInButton.isHidden = !enabled
        addButton.isHidden = !enabled
        displayTitle.isHidden = !enabled
        displaySegments.isHidden = !enabled
        nameSwitch.isHidden = !enabled
        nameLabel.isHidden = !enabled
        readTitle.isHidden = !enabled
        readSegments.isHidden = !enabled
        if readSegments.selected != Self.readChoice(s.settings.readEvery) { readSegments.select(Self.readChoice(s.settings.readEvery), animated: false) }
        let busy = s.activity != .idle
        signInButton.isEnabled = !busy
        addButton.isEnabled = !busy
        signInButton.text = s.activity == .signingIn ? AccountStrings.signingIn : AccountStrings.signInAnother
        refreshButton.isHidden = !rowsShown
        updateRefresh(now: now)
        // The history moves only while it shows (a new entry slides in); it is brought up to date when it is turned to.
        if page == .history { updateHistory(animated: animated) }
        relayout(animated: animated)
        followOrderWithTab()
    }

    /// Tab goes down the cards as they show: after a reorder (a carry, Move up / Move down) or an account that came or
    /// went, the window builds its key view loop again from where the views stand.
    private func followOrderWithTab() {
        guard let window, keyLoopOrder != order else { return }
        keyLoopOrder = order
        window.recalculateKeyViewLoop()
    }

    // MARK: open cards

    /// Opens a card (and closes the one that was open) or, with nil, closes them all. It grows downward on a spring and the
    /// cards under it make room (Reduce Motion: no movement, a short fade).
    public func setExpanded(_ id: AccountID?, animated: Bool) {
        let id = id.flatMap { rows[$0] == nil ? nil : $0 }
        guard id != expandedID else { return }
        let old = expandedID
        expandedID = id
        if let old { rows[old]?.setExpanded(false, animated: animated) }
        if let id { rows[id]?.setExpanded(true, animated: animated) }
        relayout(animated: animated && !style.reducedMotion)
        NSAccessibility.post(element: self, notification: .layoutChanged)
    }

    /// The chevron, a click on a card's line, Space or Return on it.
    public func toggleExpanded(_ id: AccountID) { setExpanded(expandedID == id ? nil : id, animated: true) }

    /// Every card closed: the panel opens with the list at a glance.
    public func collapseCards() { setExpanded(nil, animated: false) }

    // MARK: keyboard

    /// ↑ and ↓: the keyboard goes to the card above or below (from none: the first, or the last going up). False when the
    /// panel shows no card.
    @discardableResult
    public func moveKeyFocus(by step: Int) -> Bool {
        let current = order.firstIndex { rows[$0]?.hasKeyboardFocus == true }
        return moveKeyFocus(from: current.map { order[$0] }, by: step)
    }

    @discardableResult
    func moveKeyFocus(from id: AccountID?, by step: Int) -> Bool {
        guard page == .accounts, !order.isEmpty else { return false }
        let next: Int
        if let id, let at = order.firstIndex(of: id) {
            next = min(max(0, at + step), order.count - 1)
        } else {
            next = step >= 0 ? 0 : order.count - 1
        }
        guard let row = rows[order[next]], let window else { return false }
        window.makeFirstResponder(row)
        return true
    }

    // MARK: refresh

    private func refreshPressed() {
        guard service.refreshNow() else {
            updateRefresh(now: now())
            return
        }
        reading = true
        readingSince = now()
        updateRefresh(now: now())
        // A read reports through the state; if nothing comes, the button gives up waiting after a while.
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
            guard let self, self.reading else { return }
            self.readDone()
            self.updateRefresh(now: self.now())
        }
    }

    private func readDone() {
        guard reading else { return }
        // The poke itself changes the state; a reading has come when some account was tried after the press.
        let since = readingSince ?? .distantPast
        if service.state.accounts.contains(where: { ($0.fetch.lastAttemptAt ?? .distantPast) >= since }) { reading = false }
    }

    var refreshState: PanelRefresh { PanelRefresh.make(service, reading: reading, now: now()) }

    private func updateRefresh(now: Date) {
        let state = PanelRefresh.make(service, reading: reading, now: now)
        refreshButton.text = state.text(now: now)
        refreshButton.isBusy = state == .reading
        refreshButton.isEnabled = state == .now
        readTimer?.invalidate()
        readTimer = nil
        // When a read is allowed again the button says so; one timer for that moment, only while the panel shows.
        if case let .at(date) = state, window != nil {
            let t = Timer(fire: date.addingTimeInterval(1), interval: 0, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.updateRefresh(now: self?.now() ?? Date()) }
            }
            RunLoop.main.add(t, forMode: .common)
            readTimer = t
        }
        needsLayout = true
    }

    /// The choice shown for an interval: the nearest one.
    static func readChoice(_ seconds: TimeInterval) -> Int {
        let choices = AccountSettings.readEveryChoices
        return choices.indices.min { abs(choices[$0] - seconds) < abs(choices[$1] - seconds) } ?? 2
    }

    override public func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            readTimer?.invalidate()
            readTimer = nil
            stopTicking()
        } else {
            keyLoopOrder = nil
            refresh(animated: false)
        }
    }

    // MARK: time moves on while the panel shows

    /// The times ("resets in 2 h 50 min", a pause's end) move on once a minute, on the minute, while the panel shows; a
    /// reading under an hour old says its age to the second ("read 10 s ago"), so then that age alone moves on each
    /// second in between. The controller starts and stops it with the panel.
    public func startTicking() {
        guard minuteTimer == nil else { return }
        armMinute()
    }

    public func stopTicking() {
        minuteTimer?.invalidate()
        minuteTimer = nil
    }

    public var isTickingForTesting: Bool { minuteTimer != nil }

    private func armMinute() {
        let t = Date().timeIntervalSince1970
        let minute = (floor(t / 60) + 1) * 60 + 0.5
        let perSecond = Self.agesToTheSecond(service, now: now())
        // The second's tick lands just after the second, so that a reading's age never shows one second behind.
        let next = perSecond ? min(minute, floor(t) + 1.05) : minute
        let timer = Timer(fire: Date(timeIntervalSince1970: next), interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.minuteTimer != nil else { return }
                self.minuteTimer = nil
                if next == minute {
                    // A card in hand keeps its place; the next minute brings the times.
                    if self.carry == nil { self.refresh(animated: true) }
                } else {
                    self.refreshAges()
                }
                self.armMinute()
            }
        }
        timer.tolerance = perSecond ? 0.1 : 1
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer
    }

    /// For tests: what the minute does.
    func tickForTesting() { refresh(animated: false) }

    /// For tests: what the second does.
    func tickSecondForTesting() { refreshAges() }

    /// Whether a reading shown is young enough to say its age to the second: the panel then ticks each second.
    static func agesToTheSecond(_ service: AccountService, now: Date) -> Bool {
        service.settings.enabled && service.accounts.contains { a in a.usage.map { now.timeIntervalSince($0.fetchedAt) < 3600 } ?? false }
    }

    /// The readings' ages alone ("read 12 s ago"), on the hero and the cards: no layout of the panel, no spring cut short.
    private func refreshAges() {
        guard service.settings.enabled else { return }
        let now = now()
        if !hero.isHidden, let id = hero.hero?.row.card.id, let account = service.state.account(id) {
            hero.setLastRead(PanelRow.lastRead(account, now: now))
        }
        for (id, row) in rows {
            if let account = service.state.account(id) { row.setLastRead(PanelRow.lastRead(account, now: now)) }
        }
    }

    private func bannerAction() {
        guard bannerKind == .unsaved else { return }
        Task { await service.addCurrentLogin() }
    }

    /// `id`: from this account's own card, whose address the sign-in page is filled in with; nil: another account.
    private func signIn(for id: AccountID? = nil) {
        // As in the settings window: nothing runs the sign-in without the app, so it is not begun.
        guard let onSignIn, let launch = service.beginSignIn(for: id) else { return }
        onSignIn(launch)
    }

    // MARK: layout

    private struct Plan {
        var frames: [(NSView, CGRect)] = []
        var rowTop: CGFloat = 0
        var height: CGFloat = 0
    }

    private func textHeight(_ l: Label, _ w: CGFloat) -> CGFloat { ceil(l.sizeThatFits(NSSize(width: w, height: 200)).height) }

    private func rowHeight(_ id: AccountID) -> CGFloat { rows[id]?.preferredHeight ?? PanelRowView.collapsedHeight }

    /// The top of each card when the list is in this order.
    private func tops(_ ids: [AccountID], from top: CGFloat) -> [AccountID: CGFloat] {
        var y = top, result: [AccountID: CGFloat] = [:]
        for id in ids {
            result[id] = y
            y += rowHeight(id) + Self.rowGap
        }
        return result
    }

    /// Where a carried card would land: the place whose slot lies closest to where the card is now.
    private func landing(_ id: AccountID, top: CGFloat, rowTop: CGFloat) -> Int {
        let rest = order.filter { $0 != id }
        var best = 0, distance = CGFloat.infinity
        for i in 0 ... rest.count {
            var ids = rest
            ids.insert(id, at: i)
            let d = abs((tops(ids, from: rowTop)[id] ?? 0) - top)
            if d < distance { (best, distance) = (i, d) }
        }
        return best
    }

    private func plan(width w: CGFloat) -> Plan {
        var p = Plan()
        let pad = Self.pad, inner = w - 2 * pad
        // The cards' columns first: an open card's height depends on them (a name the line cuts is said whole inside).
        shareColumns(width: inner)
        var y: CGFloat = 16
        // Header: the glyph, the title and the count; Refresh and the settings on the right.
        let gearW = settingsButton.intrinsicContentSize.width
        p.frames.append((settingsButton, CGRect(x: w - pad - gearW + 4, y: y + 2, width: gearW, height: 24)))
        var right = w - pad - gearW
        if !historyButton.isHidden {
            let hw = historyButton.intrinsicContentSize.width
            p.frames.append((historyButton, CGRect(x: right - hw + 4, y: y + 2, width: hw, height: 24)))
            right -= hw
        }
        if !refreshButton.isHidden {
            // Never cut: it says when the next read comes, to the second. The title keeps at least 60 pt.
            let rw = min(refreshButton.intrinsicContentSize.width, right - (pad + 28) - 6 - 60)
            p.frames.append((refreshButton, CGRect(x: right - rw, y: y + 2, width: rw, height: 24)))
            right -= rw + 6
        }
        p.frames.append((glyph, CGRect(x: pad - 1, y: y + 3, width: 22, height: 22)))
        let tx = pad + 28
        if subtitle.isHidden {
            p.frames.append((title, CGRect(x: tx, y: y + 5, width: max(20, right - tx), height: 18)))
        } else {
            p.frames.append((title, CGRect(x: tx, y: y - 1, width: max(20, right - tx), height: 18)))
            p.frames.append((subtitle, CGRect(x: tx, y: y + 17, width: max(20, right - tx), height: 15)))
        }
        y += 44
        if !banner.isHidden {
            let h = banner.preferredHeight(width: inner)
            p.frames.append((banner, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + Self.gap
        }
        if !emptyArt.isHidden {
            y += 6
            p.frames.append((emptyArt, CGRect(x: (w - 84) / 2, y: y, width: 84, height: 56)))
            y += 64
            p.frames.append((emptyTitle, CGRect(x: pad, y: y, width: inner, height: 20)))
            y += 22
            let dh = textHeight(emptyDetail, inner - 20)
            p.frames.append((emptyDetail, CGRect(x: pad + 10, y: y, width: inner - 20, height: dh)))
            y += dh + 14
        }
        if !hero.isHidden {
            p.frames.append((hero, CGRect(x: pad, y: y, width: inner, height: PanelHeroView.height)))
            y += PanelHeroView.height + 14
        }
        if !priorityTitle.isHidden {
            let hw = dragHint.isHidden ? 0 : min(dragHint.fittingWidth, inner * 0.6)
            p.frames.append((priorityTitle, CGRect(x: pad + 2, y: y, width: inner - hw - 8, height: 16)))
            if !dragHint.isHidden { p.frames.append((dragHint, CGRect(x: w - pad - hw, y: y + 1, width: hw, height: 15))) }
            y += 22
            p.rowTop = y
            for id in order {
                guard let row = rows[id] else { continue }
                p.frames.append((row, CGRect(x: pad, y: y, width: inner, height: row.preferredHeight)))
                y += row.preferredHeight + Self.rowGap
            }
            y += 6
        }
        if !rules.isHidden {
            let h = rules.preferredHeight(width: inner)
            p.frames.append((rules, CGRect(x: pad, y: y, width: inner, height: h)))
            y += h + 14
        }
        if !displaySegments.isHidden {
            p.frames.append((displayTitle, CGRect(x: pad + 2, y: y, width: inner, height: 16)))
            y += 20
            // "Show account name" on the caption's line, at its end, when both fit; else on a line of its own under the choice.
            let nameW = ceil(nameLabel.fittingWidth) + 2, titleW = ceil(displayTitle.fittingWidth) + 2
            let together = titleW + 16 + nameW + 36 <= inner
            if together {
                p.frames.removeLast()
                p.frames.append((displayTitle, CGRect(x: pad + 2, y: y - 20, width: titleW, height: 16)))
                p.frames.append((nameSwitch, CGRect(x: pad + inner - 28, y: y - 20 + 1, width: 28, height: 16)))
                p.frames.append((nameLabel, CGRect(x: pad + inner - 36 - nameW, y: y - 20, width: nameW, height: 16)))
            }
            p.frames.append((displaySegments, CGRect(x: pad, y: y, width: inner, height: GlassSegments.height)))
            y += GlassSegments.height + 14
            if !together {
                y -= 4
                p.frames.append((nameSwitch, CGRect(x: pad + inner - 28, y: y + 1, width: 28, height: 16)))
                p.frames.append((nameLabel, CGRect(x: pad + 2, y: y, width: inner - 36, height: 16)))
                y += 18 + 14
            }
        }
        if !readSegments.isHidden {
            // The caption and its choices on one line when they fit, else the caption over the choices.
            let titleW = ceil(readTitle.fittingWidth) + 2
            let segW = readSegments.fittingWidth
            if titleW + 12 + segW <= inner {
                p.frames.append((readTitle, CGRect(x: pad + 2, y: y + (GlassSegments.height - 16) / 2, width: titleW, height: 16)))
                p.frames.append((readSegments, CGRect(x: pad + inner - segW, y: y, width: segW, height: GlassSegments.height)))
            } else {
                p.frames.append((readTitle, CGRect(x: pad + 2, y: y, width: inner, height: 16)))
                y += 20
                p.frames.append((readSegments, CGRect(x: pad, y: y, width: inner, height: GlassSegments.height)))
            }
            y += GlassSegments.height + 14
        }
        // The ways to add an account: side by side when they fit, else one over the other.
        if !signInButton.isHidden {
            let a = signInButton.intrinsicContentSize.width, b = addButton.intrinsicContentSize.width
            if a + b + 12 <= inner {
                p.frames.append((signInButton, CGRect(x: pad - 4, y: y, width: a, height: 24)))
                p.frames.append((addButton, CGRect(x: pad - 4 + a + 12, y: y, width: b, height: 24)))
                y += 28
            } else {
                p.frames.append((signInButton, CGRect(x: pad - 4, y: y, width: min(a, inner), height: 24)))
                y += 28
                p.frames.append((addButton, CGRect(x: pad - 4, y: y, width: min(b, inner), height: 24)))
                y += 28
            }
        }
        p.height = y + 10
        return p
    }

    /// The shown page's whole height at its width (it scrolls inside a smaller window).
    public func preferredHeight(width: CGFloat = AccountsPanelView.width) -> CGFloat { preferredHeight(of: page, width: width) }

    public func preferredHeight(of page: Page, width: CGFloat = AccountsPanelView.width) -> CGFloat {
        page == .accounts ? plan(width: width).height : historyPage.preferredHeight(width: width)
    }

    private func relayout(_ pace: PanelMotion.Pace) {
        needsLayout = true
        followHeight(pace)
        layoutParts(pace)
        // A card that opens or closes lays itself out: now, so that it starts with what lies under it.
        if pace == .parts { layoutSubtreeIfNeeded() }
    }

    private func relayout(animated: Bool) { relayout(animated ? .parts : .atOnce) }

    /// Says when the shown page is taller or shorter than it was.
    private func followHeight(_ pace: PanelMotion.Pace) {
        let h = preferredHeight(width: bounds.width)
        guard abs(h - lastHeight) > 0.5 else { return }
        lastHeight = h
        onHeightChange?(h, pace)
    }

    /// The history's foot asks, or has its answer. Where the screen has no more room the foot stays in sight: the question's
    /// buttons are not left under the window's edge.
    private func historyFootChanged(animated: Bool) {
        let clip = historyScroll.contentView.bounds
        let atFoot = page == .history && clip.maxY > historyPage.frame.height - 1
        holdsFoot = atFoot
        relayout(animated: animated)
        guard atFoot, motion.height == nil else { return }
        layoutSubtreeIfNeeded()
        holdsFoot = true
        keepScroll(within: lastHeight)
        holdsFoot = false
    }

    /// A page taller than the screen has room for, on its way to another height: it is scrolled no further than it reaches
    /// now, so its end comes up with its parts and does not jump.
    private func keepScroll(within height: CGFloat) {
        let s = page == .accounts ? scroll : historyScroll, at = s.contentView.bounds.minY
        // The spring swings a little past its place: there the page's end lets go of the window's for a moment.
        let most = max(0, (holdsFoot ? height : max(height, lastHeight)) - s.frame.height)
        guard at > most || holdsFoot && at < most else { return }
        s.contentView.scroll(to: NSPoint(x: 0, y: most))
        s.reflectScrolledClipView(s.contentView)
    }

    override public func layout() {
        super.layout()
        // On the way to a new height the page has its places already: a frame moves the edge alone.
        if motion.isStepping { glass.frame = bounds } else { layoutParts(.atOnce) }
    }

    /// The page's parts and the pages in their places. While the pages turn, each page's own parts take theirs at once.
    private func layoutParts(_ pace: PanelMotion.Pace) {
        let parts = pace == .parts ? pace : .atOnce
        let w = bounds.width
        let p = plan(width: w)
        glass.frame = bounds
        glass.radius = 22
        let height = motion.height?.target ?? bounds.height, room = motion.height?.room ?? bounds.height
        if motion.height == nil { holdsFoot = false }
        // The pages side by side, the shown one in the window. On the way to a new height a page is as tall as it gets, in a
        // scroll view with room for it: a page shorter than its view at every moment shows no scroller.
        func tall(_ shown: Page, _ own: CGFloat) -> CGFloat { max(own, height, page == shown ? motion.height?.page ?? 0 : 0) }
        let shift: CGFloat = page == .accounts ? 0 : -w
        let views = {
            for (s, x) in [(self.scroll, shift), (self.historyScroll, shift + w)] {
                self.motion.place(s, at: CGRect(x: x, y: 0, width: w, height: room), pace == .pages ? pace : .atOnce)
            }
        }
        if room > scroll.frame.height { views() }
        content.frame = CGRect(x: 0, y: 0, width: w, height: tall(.accounts, p.height))
        // The history page is measured only while it shows or slides: out of sight it costs the accounts page nothing.
        if page == .history || !historyScroll.isHidden {
            let size = CGSize(width: w, height: tall(.history, historyPage.preferredHeight(width: w)))
            // Leaving, it stays as it was.
            if page == .history { historyPage.room = height }
            if historyPage.frame.size != size { historyPage.frame = CGRect(origin: .zero, size: size) }
        }
        views()
        // The other cards make room where a carried one would land, and every number says the place it would have.
        var places: [AccountID: CGFloat] = [:]
        if let carry, rows[carry.id] != nil {
            var ids = order.filter { $0 != carry.id }
            ids.insert(carry.id, at: min(carry.target, ids.count))
            places = tops(ids, from: p.rowTop)
            for (i, id) in ids.enumerated() { rows[id]?.showPriority(i + 1) }
        }
        for (v, r) in p.frames {
            guard let row = v as? PanelRowView else {
                motion.place(v, at: r, parts)
                continue
            }
            if let carry, carry.id == row.row.id {
                row.setFrameSize(CGSize(width: r.width, height: row.preferredHeight))
                continue
            }
            // What lies under a card that opens or closes moves on the spring; the card has its height at once, and its plate
            // and its details follow on the spring (its own layout).
            if row.frame.height != r.height { row.resizes = row.frame == .zero ? .atOnce : parts }
            motion.place(row, at: CGRect(x: r.minX, y: places[row.row.id] ?? r.minY, width: r.width, height: r.height),
                         carry?.moved == true && !style.reducedMotion ? .parts : parts)
        }
        motion.forgetHidden(in: content)
    }

    /// The cards' columns, shared so the list reads like a table.
    private func shareColumns(width: CGFloat) {
        let shown = order.compactMap { rows[$0] }
        columns = PanelRowView.columns(names: shown.map(\.nameWidth), plans: shown.map(\.planWidth), width: width)
        for row in shown { row.columns = columns }
    }

    // MARK: carrying a card

    private func carry(_ row: PanelRowView, _ event: NSEvent, _ phase: PanelRowView.CarryPhase) {
        let y = content.convert(pointer(event), from: nil).y
        switch phase {
        case .down:
            guard let index = order.firstIndex(of: row.row.id) else { return }
            carry = Carry(id: row.row.id, start: row.frame.minY, grab: y, target: index)
        case .dragged:
            guard var c = carry, c.id == row.row.id else { return }
            if !c.moved, abs(y - c.grab) < 4 { return }
            if !c.moved {
                c.moved = true
                motion.stop(row)
                // An open card closes while it is carried (it opens again where it lands), so it is a line among lines.
                if expandedID == c.id {
                    c.reopen = true
                    expandedID = nil
                    row.setExpanded(false, animated: true)
                    row.setFrameSize(CGSize(width: row.frame.width, height: row.preferredHeight))
                    // Taken by its details (under the line), the card is held by the middle of its line from now on, so
                    // the line stays under the pointer and lands where the pointer is.
                    c.start = Self.reanchor(start: c.start, grab: c.grab)
                    // The list is a card's details shorter while it is carried, and the panel with it.
                    followHeight(style.reducedMotion ? .atOnce : .parts)
                }
                row.lifted = true
                content.addSubview(row, positioned: .above, relativeTo: nil)
                Spring.set(row.layer!, "transform.scale", to: 1.02, animated: true, reduced: style.reducedMotion, damping: 18, stiffness: 340)
                NSCursor.closedHand.set()
            }
            let p = plan(width: bounds.width)
            let rest = order.filter { $0 != c.id }.map { rowHeight($0) + Self.rowGap }.reduce(0, +)
            // Not past the ends of the list; a tall card taken low in its details starts under the closed list's end, and is
            // held under the pointer from there too.
            let top = min(max(p.rowTop - 8, c.start + (y - c.grab)), max(p.rowTop + rest + 8, c.start))
            row.setFrameOrigin(CGPoint(x: Self.pad, y: top))
            c.target = landing(c.id, top: top, rowTop: p.rowTop)
            carry = c
            layoutParts(style.reducedMotion ? .atOnce : .parts)
        case .up:
            guard let c = carry, c.id == row.row.id else { return }
            carry = nil
            guard c.moved else {
                // A click: on the line it opens or closes the card.
                row.clicked(at: row.convert(pointer(event), from: nil))
                return
            }
            row.lifted = false
            Spring.set(row.layer!, "transform.scale", to: 1, animated: true, reduced: style.reducedMotion, damping: 18, stiffness: 340)
            NSCursor.arrow.set()
            drop(c)
        }
    }

    /// Where the pointer is in the window. While the panel's edge moves the event's own answer counts from where the edge was
    /// when the pointer moved, so it is asked of the screen: the card stays under the pointer.
    private func pointer(_ event: NSEvent) -> NSPoint {
        guard motion.height != nil, let window, let at = event.cgEvent?.location, let main = NSScreen.screens.first else { return event.locationInWindow }
        return window.convertPoint(fromScreen: NSPoint(x: at.x, y: main.frame.maxY - at.y))
    }

    /// Where a carried card's top would have been when it was taken, so that the pointer holds its one line: unchanged when
    /// the pointer took the line itself, else the line's middle under the pointer.
    static func reanchor(start: CGFloat, grab: CGFloat) -> CGFloat {
        grab - start <= PanelRowView.collapsedHeight ? start : grab - PanelRowView.collapsedHeight / 2
    }

    /// A carried card let go: the service saves the order with the accounts and the cards follow its state; an open card
    /// opens again where it landed.
    private func drop(_ c: Carry) {
        if let from = order.firstIndex(of: c.id), from != c.target {
            service.move(c.id, to: c.target)
            order = service.accounts.map(\.id)
        }
        refresh(animated: true)
        if c.reopen { setExpanded(c.id, animated: true) }
    }

    /// Carries a card to a place as a pointer would (tests): down on it, moved to the place, let go.
    func carryForTesting(_ id: AccountID, to index: Int) -> Bool {
        guard let row = rows[id], let from = order.firstIndex(of: id) else { return false }
        var c = Carry(id: id, start: row.frame.minY, grab: 0, target: from, moved: true)
        if expandedID == id {
            c.reopen = true
            expandedID = nil
            row.setExpanded(false, animated: false)
        }
        carry = c
        let p = plan(width: bounds.width)
        var ids = order.filter { $0 != id }
        ids.insert(id, at: max(0, min(index, ids.count)))
        let top = tops(ids, from: p.rowTop)[id] ?? row.frame.minY
        row.setFrameOrigin(CGPoint(x: Self.pad, y: top))
        carry?.target = landing(id, top: top, rowTop: p.rowTop)
        layoutParts(.atOnce)
        c.target = carry?.target ?? from
        carry = nil
        if c.target != from { service.move(id, to: c.target) }
        order = service.accounts.map(\.id)
        refresh(animated: false)
        if c.reopen { setExpanded(id, animated: false) }
        return true
    }

    /// Holds a card as a pointer would, moved to a place but not let go (tests: the numbers while carrying).
    func holdForTesting(_ id: AccountID, at index: Int) -> Bool {
        guard let row = rows[id], let from = order.firstIndex(of: id) else { return false }
        var c = Carry(id: id, start: row.frame.minY, grab: 0, target: from, moved: true)
        if expandedID == id {
            c.reopen = true
            expandedID = nil
            row.setExpanded(false, animated: false)
        }
        carry = c
        let p = plan(width: bounds.width)
        var ids = order.filter { $0 != id }
        ids.insert(id, at: max(0, min(index, ids.count)))
        let top = tops(ids, from: p.rowTop)[id] ?? row.frame.minY
        row.setFrameOrigin(CGPoint(x: Self.pad, y: top))
        carry?.target = landing(id, top: top, rowTop: p.rowTop)
        layoutParts(.atOnce)
        return true
    }

    /// Lets go of the card `holdForTesting` holds.
    func releaseForTesting() {
        guard let c = carry else { return }
        carry = nil
        rows[c.id]?.lifted = false
        drop(c)
    }

    // MARK: describing

    public func describe() -> String {
        var lines = ["header: \(title.stringValue)" + (subtitle.isHidden ? "" : " · \(subtitle.stringValue)") + (refreshButton.isHidden ? "" : " · [\(refreshButton.text)]")
            + (historyButton.isHidden ? "" : " · [\(AccountStrings.history)]")]
        if !banner.isHidden { lines.append("banner: " + banner.describe()) }
        if !emptyTitle.isHidden { lines.append("empty: \(emptyTitle.stringValue) | \(emptyDetail.stringValue)") }
        if !hero.isHidden { lines.append(hero.describe()) }
        for id in order { if let row = rows[id] { lines.append("row " + row.describe()) } }
        if !rules.isHidden { lines.append(rules.describe()) }
        // l10n-scan: off (panel state for tests and ctl, not UI)
        if !displaySegments.isHidden { lines.append("menu bar: \(displaySegments.choices[displaySegments.selected])" + (nameSwitch.isOn ? " + name" : "")) }
        if page == .history { lines.append(historyPage.describe()) }
        // l10n-scan: on
        return lines.joined(separator: "\n")
    }

    public var rowOrderForTesting: [AccountID] { order }
    func rowView(_ id: AccountID) -> PanelRowView? { rows[id] }
}

/// A plain flipped view: the scroll view's document.
@MainActor
final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
