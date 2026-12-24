import AccountKit
import AppKit
import Observation
import SwiftUI

/// The accounts section: a header with the auto-switch switch, a banner when something needs saying, one card per account
/// (two columns when there is room), and the two ways to add an account. Follows the service by observation; redraws only
/// when something changed, and its times move on once a minute only while it is on screen.
///
/// Two presentations. `.standalone` stands alone (pictures, the panel's way it began in the agents dashboard): its own
/// title, auto-switch's switch and a "Rules and order" button. `.settingsWindow` (feat/acct-settings, the owner: the cards
/// belong in the settings window's Claude accounts section, not in the dashboard) drops what that section already has:
/// the title (the pane's heading says it), auto-switch's switch (its card below has it) and the rules (on the same page);
/// "Change order…" opens the accounts panel, where the priority order is dragged, and shows with two accounts or more. Its
/// empty state offers no Settings (we are in them), and while the feature does not run it shows nothing. Tab reaches its
/// buttons and switches there (`keyViews`).
@MainActor
public final class AccountsSectionView: NSView {
    public enum Presentation: Sendable { case standalone, settingsWindow }

    public let service: AccountService
    public let presentation: Presentation
    public var theme: AccountTheme { didSet { restyle() } }
    /// Two columns of cards from this width; nil: as many columns of at least `minCardWidth` as fit (the standalone rule,
    /// two from 610 pt). The settings window gives its own threshold, so the cards change with the rest of the pane.
    public var twoColumnsFrom: CGFloat? { didSet { if twoColumnsFrom != oldValue { relayout(animated: false) } } }
    /// Opens Zembil's settings (the feature is turned on there).
    public var onOpenSettings: (() -> Void)?
    /// Runs a sign-in in a new tab: the command, the variables to set and to remove. The app calls
    /// `service.finishSignIn()` when the command ends.
    public var onSignIn: ((AccountService.SignInLaunch) -> Void)?
    /// The section's preferred height changed (cards came or went, a banner appeared).
    public var onHeightChange: ((CGFloat) -> Void)?
    /// Opens the accounts panel (priority order, rules, what the menu bar shows) below this rectangle on the screen: the
    /// header's button ("Change order…" under the cards in the settings window). Without it the button is not shown.
    public var onOpenRules: ((NSRect) -> Void)? { didSet { refresh(animated: false) } }
    /// The clock the times are drawn against; pictures fix it.
    public var now: () -> Date = { Date() }
    /// The system's accessibility display settings, read again whenever they change; tests replace it.
    var systemOptions: () -> DisplayOptions = { DisplayOptions.system() }

    static let gap: CGFloat = 10
    static let minCardWidth: CGFloat = 300

    private(set) var style: AccountStyle
    /// Values fixed from outside (pictures, tests); nil follows the system.
    private var fixedContrast: Bool?, fixedTransparency: Bool?, fixedMotion: Bool?
    private let title: Label, subtitle: Label
    private let autoLabel: Label, autoSwitch: GlassSwitch
    let rulesButton: PillButton
    let banner: BannerView
    private var cards: [AccountID: AccountCardView] = [:]
    private var order: [AccountID] = []
    let addButton: PillButton, signInButton: PillButton
    let emptyArt: EmptyMark
    private let emptyTitle: Label, emptyDetail: Label, settingsButton: PillButton
    private var minuteTimer: Timer?
    private var noticeTimer: DispatchWorkItem?
    private var shownNotice: AccountService.Notice?
    private var lastHeight: CGFloat = 0

    public init(service: AccountService, theme: AccountTheme, presentation: Presentation = .standalone) {
        self.service = service
        self.theme = theme
        self.presentation = presentation
        let style = AccountStyle(theme: theme, options: DisplayOptions.system())
        self.style = style
        title = Label(AccountStrings.title, font: AccountStyle.title)
        subtitle = Label(font: AccountStyle.detail)
        autoLabel = Label(AccountStrings.autoSwitch, font: AccountStyle.small)
        autoSwitch = GlassSwitch(style: style)
        // SF Symbol names. l10n-scan: off
        rulesButton = presentation == .settingsWindow
            ? PillButton(AccountStrings.changeOrder, symbol: "arrow.up.arrow.down", kind: .plain, style: style)
            : PillButton("", symbol: "slider.horizontal.3", kind: .plain, style: style)
        // l10n-scan: on
        banner = BannerView(style: style)
        emptyArt = EmptyMark(style: style)
        addButton = PillButton(AccountStrings.addCurrent, symbol: "plus", kind: .plain, style: style)
        signInButton = PillButton(AccountStrings.signInAnother, symbol: "person.crop.circle.badge.plus", kind: .plain, style: style)
        emptyTitle = Label(font: AccountStyle.title)
        emptyDetail = Label(font: AccountStyle.detail)
        emptyDetail.maximumNumberOfLines = 3
        emptyDetail.lineBreakMode = .byWordWrapping
        emptyDetail.alignment = .center
        emptyTitle.alignment = .center
        settingsButton = PillButton(AccountStrings.openSettings, kind: .quiet, style: style)
        super.init(frame: NSRect(x: 0, y: 0, width: 420, height: 300))
        wantsLayer = true
        for v in [title, subtitle, autoLabel, autoSwitch, rulesButton, banner, addButton, signInButton, emptyArt, emptyTitle, emptyDetail, settingsButton] as [NSView] {
            addSubview(v)
        }
        if presentation == .standalone {
            rulesButton.toolTip = AccountStrings.rulesAndOrder
            rulesButton.setAccessibilityLabel(AccountStrings.rulesAndOrder)
        } else {
            // The window takes typing: Tab reaches the buttons (the dashboard's never took the keyboard from the terminal).
            for b in [rulesButton, addButton, signInButton] { b.takesKeyboard = true }
            banner.takesKeyboard = true
            title.isHidden = true
            subtitle.isHidden = true
            autoLabel.isHidden = true
            autoSwitch.isHidden = true
        }
        rulesButton.isHidden = true
        rulesButton.onPress = { [weak self] in
            guard let self, let window = self.window else { return }
            self.onOpenRules?(window.convertToScreen(self.rulesButton.convert(self.rulesButton.bounds, to: nil)))
        }
        autoSwitch.label = AccountStrings.autoSwitch
        autoSwitch.onChange = { [weak self] on in self?.service.setAutoSwitch(on) }
        addButton.onPress = { [weak self] in
            guard let self else { return }
            Task { await self.service.addCurrentLogin() }
        }
        signInButton.onPress = { [weak self] in
            // Nothing runs the sign-in without the app (pictures, tests): it is not begun, so no tab is waited for.
            guard let self, let onSignIn = self.onSignIn, let launch = self.service.beginSignIn() else { return }
            onSignIn(launch)
        }
        settingsButton.onPress = { [weak self] in self?.onOpenSettings?() }
        banner.onAction = { [weak self] in self?.bannerAction() }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AccountStrings.title)
        // Increase Contrast, Reduce Transparency and Reduce Motion are followed while the section lives.
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(displayOptionsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        observe()
        // Every part takes this theme now, not only after the first change of it.
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override public var isFlipped: Bool { true }

    /// Accessibility options from outside (tests, pictures); nil follows the system's.
    public func setDisplayOptions(contrast: Bool?, transparency: Bool?, motion: Bool?) {
        fixedContrast = contrast
        fixedTransparency = transparency
        fixedMotion = motion
        restyle()
    }

    @objc private func displayOptionsChanged() { restyle() }

    // MARK: following the service

    private func observe() {
        withObservationTracking {
            _ = service.state
            _ = service.activeID
            _ = service.unsavedLogin
            _ = service.swapToolRunning
            _ = service.activity
            _ = service.notice
            // The active login may be refused without anything else changing.
            _ = service.activeID.map { service.loginTime(of: $0) }
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.refresh(animated: true)
                self.observe()
            }
        }
    }

    private func restyle() {
        let options = systemOptions().overriding(contrast: fixedContrast, transparency: fixedTransparency, motion: fixedMotion)
        style = AccountStyle(theme: theme, options: options)
        title.textColor = style.label
        subtitle.textColor = style.label3
        autoLabel.textColor = style.label2
        emptyTitle.textColor = style.label
        emptyDetail.textColor = style.label2
        autoSwitch.style = style
        for b in [addButton, signInButton, settingsButton, rulesButton] { b.style = style }
        banner.style = style
        emptyArt.style = style
        for card in cards.values { card.setStyle(theme: theme, options: options) }
        refresh(animated: false)
    }

    /// Brings every part up to date with the service.
    public func refresh(animated: Bool) {
        let s = service, now = now()
        let enabled = s.settings.enabled
        autoSwitch.set(s.settings.autoSwitch, animated: animated)
        autoSwitch.isEnabled = enabled && !s.swapToolRunning
        var sub = ""
        if enabled && !s.accounts.isEmpty {
            sub = AccountStrings.accountCount(s.accounts.count)
            if s.settings.autoSwitch {
                sub += " · " + AccountStrings.autoSwitchDetail(AccountFormat.percent(s.settings.fiveHourLine), AccountFormat.percent(s.settings.weeklyLine))
            }
        }
        subtitle.stringValue = sub
        subtitle.isHidden = sub.isEmpty || presentation == .settingsWindow
        // The settings window's pane is headed "Claude accounts" already: there VoiceOver hears how many accounts the group
        // holds, not the same name twice.
        if presentation == .settingsWindow { setAccessibilityLabel(AccountStrings.accountCount(enabled ? s.accounts.count : 0)) }

        // Cards: kept by id, so a card that stays keeps its layers and its bars spring to new values.
        let ids = enabled ? s.accounts.map(\.id) : []
        for id in cards.keys where !ids.contains(id) {
            let card = cards.removeValue(forKey: id)
            if animated && !style.reducedMotion, let card {
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.2
                    card.animator().alphaValue = 0
                }, completionHandler: { MainActor.assumeIsolated { card.removeFromSuperview() } })
            } else {
                card?.removeFromSuperview()
            }
        }
        for account in enabled ? s.accounts : [] {
            let model = AccountCardModel.make(account, activeID: s.activeID, activity: s.activity, canSwitch: s.canSwitch, settings: s.settings,
                                              swapToolRunning: s.swapToolRunning, login: s.loginTime(of: account.id, now: now), now: now)
            if let card = cards[account.id] {
                card.apply(model, animated: animated)
            } else {
                let card = AccountCardView(model: model, theme: theme)
                card.setStyle(theme: theme, options: DisplayOptions(contrast: style.increasedContrast, transparency: style.reducedTransparency, motion: style.reducedMotion))
                card.onSwitch = { [weak self] id in
                    guard let self else { return }
                    Task { await self.service.requestSwitch(to: id) }
                }
                card.onRotation = { [weak self] id, on in self?.service.setInRotation(id, on) }
                card.onRename = { [weak self] id, name in self?.service.rename(id, to: name) }
                card.onRemove = { [weak self] id in
                    guard let self else { return }
                    Task { await self.service.remove(id) }
                }
                card.onSignInAgain = { [weak self] id in
                    // As "Sign in another account": nothing runs the sign-in without the app, so it is not begun.
                    guard let self, let onSignIn = self.onSignIn, let launch = self.service.beginSignIn(for: id) else { return }
                    onSignIn(launch)
                }
                card.onHeightChange = { [weak self] in self?.relayout(animated: true) }
                card.takesKeyboard = presentation == .settingsWindow
                cards[account.id] = card
                addSubview(card)
                if animated && !style.reducedMotion {
                    card.alphaValue = 0
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 0.25
                        card.animator().alphaValue = 1
                    }
                }
            }
        }
        order = ids

        updateBanner(now: now)
        let empty = enabled && s.accounts.isEmpty
        // In the settings window a feature that does not run shows nothing: the section's switch above says it, and the
        // off words ("Turn it on in Settings") would point at the window they stand in.
        let quiet = presentation == .settingsWindow && !enabled
        emptyArt.isHidden = (enabled && !empty) || quiet
        emptyTitle.isHidden = !(empty || !enabled) || quiet
        emptyDetail.isHidden = emptyTitle.isHidden
        emptyTitle.stringValue = enabled ? AccountStrings.emptyTitle : AccountStrings.offTitle
        emptyDetail.stringValue = enabled ? AccountStrings.emptyDetail : AccountStrings.offDetail
        // Settings only where they are elsewhere: never in the settings window.
        settingsButton.isHidden = enabled || presentation == .settingsWindow
        addButton.isHidden = !enabled
        signInButton.isHidden = !enabled
        let busy = s.activity != .idle
        addButton.isEnabled = !busy
        signInButton.isEnabled = !busy
        signInButton.text = s.activity == .signingIn ? AccountStrings.signingIn : AccountStrings.signInAnother
        autoLabel.isHidden = !enabled || presentation == .settingsWindow
        autoSwitch.isHidden = !enabled || presentation == .settingsWindow
        switch presentation {
        case .standalone: rulesButton.isHidden = !enabled || onOpenRules == nil
        // The order is changed in the accounts panel; with one account there is no order to change.
        case .settingsWindow: rulesButton.isHidden = !enabled || onOpenRules == nil || s.accounts.count < 2
        }

        relayout(animated: animated)
    }

    private func relayout(animated: Bool) {
        layoutParts(animated: animated)
        let h = preferredHeight(width: bounds.width)
        if abs(h - lastHeight) > 0.5 {
            lastHeight = h
            onHeightChange?(h)
        }
    }

    enum BannerKind { case none, swapTool, unsaved, notice, allExhausted }
    private var bannerKind = BannerKind.none

    /// The banner over the cards: what holds the accounts or what just happened. The section and the menu bar
    /// item's panel show the same one.
    struct BannerContent: Equatable {
        var kind: BannerKind
        var symbol: String
        var title: String
        var detail: String?
        var action: String?
        var tone: BannerView.Tone
    }

    static func banner(_ s: AccountService, now: Date) -> BannerContent? {
        // l10n-scan: off (SF Symbol names, not UI)
        if s.settings.enabled, s.swapToolRunning {
            return BannerContent(kind: .swapTool, symbol: "arrow.triangle.2.circlepath", title: AccountStrings.swapToolTitle, detail: AccountStrings.swapToolDetail,
                                 action: nil, tone: .info)
        } else if let notice = s.notice, let text = text(for: notice, service: s) {
            return BannerContent(kind: .notice, symbol: text.problem ? "exclamationmark.triangle" : "checkmark.circle", title: text.title, detail: nil, action: nil,
                                 tone: text.problem ? .warning : .info)
        } else if s.settings.enabled, let unsaved = s.unsavedLogin {
            return BannerContent(kind: .unsaved, symbol: "person.crop.circle.badge.questionmark", title: AccountStrings.unsaved(unsaved.email), detail: nil,
                                 action: AccountStrings.save, tone: .info)
        } else if s.settings.enabled, s.settings.autoSwitch, case let .stay(.allExhausted(until))? = s.lastDecision, let until {
            return BannerContent(kind: .allExhausted, symbol: "moon.zzz", title: AccountStrings.allExhausted(AccountFormat.duration(until.timeIntervalSince(now))),
                                 detail: nil, action: nil, tone: .warning)
        }
        // l10n-scan: on
        return nil
    }

    private func updateBanner(now: Date) {
        let s = service
        if s.notice != shownNotice {
            shownNotice = s.notice
            noticeTimer?.cancel()
            noticeTimer = nil
        }
        if s.notice != nil, noticeTimer == nil, isSeen {
            // A notice stays a while after it was seen, then goes by itself: a one-shot, nothing ticks.
            let item = DispatchWorkItem { [weak self] in self?.service.dismissNotice() }
            noticeTimer = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: item)
        }
        if let content = Self.banner(s, now: now) {
            bannerKind = content.kind
            banner.show(symbol: content.symbol, title: content.title, detail: content.detail, action: content.action, tone: content.tone)
        } else {
            bannerKind = .none
        }
        banner.isHidden = bannerKind == .none
    }

    private func bannerAction() {
        guard bannerKind == .unsaved else { return }
        Task { await service.addCurrentLogin() }
    }

    /// A switch in one notice, for the panel and the island. An account that has to sign in again is what the person can
    /// do something about, so it takes the place of why the switch came; a login that ended is such an account itself.
    static func switched(_ from: String?, _ to: String, _ trigger: SwitchRecord.Trigger, signedOut: [String]) -> String {
        if trigger == .loginRefused, let from { return joined(AccountStrings.leftEnded(from, to), signedOut: signedOut.filter { $0 != from }) }
        guard trigger != .manual, signedOut.isEmpty, let from else { return joined(AccountStrings.switched(to), signedOut: signedOut) }
        return AccountStrings.autoSwitched(from, to)
    }

    private static func joined(_ text: String, signedOut: [String]) -> String {
        ([text] + signedOut.map(AccountStrings.needsSignInNotice)).joined(separator: " · ")
    }

    /// The words for a notice, and whether it reports a problem.
    static func text(for notice: AccountService.Notice, service s: AccountService) -> (title: String, problem: Bool)? {
        func name(_ id: AccountID?) -> String { s.state.account(id)?.name ?? "" }
        switch notice {
        case let .switched(from, to, trigger, signedOut):
            return (switched(from.map { name($0) }, name(to), trigger, signedOut: signedOut.map { name($0) }), false)
        case let .noneUsable(signedOut): return (joined(AccountStrings.noneUsable, signedOut: signedOut.map { name($0) }), true)
        case let .switchFailed(id, failure):
            switch failure {
            case .needsSignIn: return (AccountStrings.needsSignInNotice(name(id)), true)
            case .switchFailed(.busy): return (AccountStrings.busy, true)
            case .switchFailed(.rollbackFailed): return (AccountStrings.rollbackFailed, true)
            case .switchFailed(.unsupportedStorage), .unsupportedStorage: return (AccountStrings.unsupportedStorage, true)
            case .keychain, .live, .switchFailed(.vault), .switchFailed(.liveUnreadable): return (AccountStrings.keychainLocked, true)
            default: return (AccountStrings.nothingChanged, true)
            }
        case let .needsSignIn(id): return (AccountStrings.needsSignInNotice(name(id)), true)
        case let .added(id): return (AccountStrings.saved(name(id)), false)
        case let .refreshed(id): return (AccountStrings.refreshed(name(id)), false)
        // Another account than the card said: what was kept, and which one, but never as if it had gone as asked.
        case let .signedInAs(id, other, added):
            return (AccountStrings.signedInAs(name(id), insteadOf: name(other)) + " · " + (added ? AccountStrings.saved(name(id)) : AccountStrings.refreshed(name(id))), true)
        case .rescuedLogin: return (AccountStrings.rescued, false)
        case .notSignedIn: return (AccountStrings.notSignedIn, true)
        case .apiKeyLogin: return (AccountStrings.apiKey, true)
        case .signInFailed: return (AccountStrings.signInFailed, true)
        case .keychain: return (AccountStrings.keychainLocked, true)
        case .unsupportedStorage: return (AccountStrings.unsupportedStorage, true)
        }
    }

    // MARK: layout

    private func columns(for width: CGFloat) -> Int {
        if let twoColumnsFrom { return width >= twoColumnsFrom ? 2 : 1 }
        return max(1, Int((width + Self.gap) / (Self.minCardWidth + Self.gap)))
    }

    /// Where everything goes at a width. Layout and the preferred height both come from here, so they cannot differ.
    private struct Plan {
        var banner: CGRect?
        var emptyArt = CGRect.zero, emptyTitle = CGRect.zero, emptyDetail = CGRect.zero, settings = CGRect.zero
        var cards: [(AccountID, CGRect)] = []
        var add = CGRect.zero, signIn = CGRect.zero, order = CGRect.zero
        var height: CGFloat = 0
    }

    private func plan(width w: CGFloat) -> Plan {
        var plan = Plan()
        let enabled = service.settings.enabled
        // The settings window shows nothing while the feature does not run.
        if presentation == .settingsWindow && !enabled { return plan }
        // The header; the settings window has none (the pane's heading and auto-switch's card say it).
        var y: CGFloat = presentation == .settingsWindow ? 0 : (subtitle.isHidden ? 30 : 44)
        if !banner.isHidden {
            let bh = banner.preferredHeight(width: w)
            plan.banner = CGRect(x: 0, y: y, width: w, height: bh)
            y += bh + Self.gap
        }
        let empty = !enabled || order.isEmpty
        if empty {
            plan.emptyArt = CGRect(x: (w - 64) / 2, y: y + 8, width: 64, height: 48)
            plan.emptyTitle = CGRect(x: 8, y: y + 64, width: max(0, w - 16), height: 17)
            let dw = max(0, min(w - 32, 320))
            let dh = ceil(emptyDetail.sizeThatFits(NSSize(width: dw, height: 60)).height)
            plan.emptyDetail = CGRect(x: (w - dw) / 2, y: y + 86, width: dw, height: dh)
            y += 86 + dh + 14
            if !enabled {
                let sw = settingsButton.intrinsicContentSize.width
                plan.settings = CGRect(x: (w - sw) / 2, y: y, width: sw, height: 24)
                y += 24 + 8
            }
        } else {
            let cols = columns(for: w)
            let cw = floor((w - CGFloat(cols - 1) * Self.gap) / CGFloat(cols))
            // A row is as tall as its tallest card: a card whose note needs its own line makes room for it.
            var i = 0
            while i < order.count {
                let row = order[i ..< min(order.count, i + cols)]
                let rh = row.map { cards[$0]?.preferredHeight(width: cw) ?? AccountCardView.height }.max() ?? AccountCardView.height
                for (c, id) in row.enumerated() {
                    plan.cards.append((id, CGRect(x: CGFloat(c) * (cw + Self.gap), y: y, width: cw, height: rh)))
                }
                y += rh + Self.gap
                i += cols
            }
        }
        let ow = rulesButton.isHidden || presentation != .settingsWindow ? 0 : rulesButton.intrinsicContentSize.width
        if enabled, ow > 0 {
            // The settings window: "Change order…" at the end of the buttons' line when all three fit, else on a line of
            // its own under them, at the left as they are.
            let aw = addButton.intrinsicContentSize.width, sw = signInButton.intrinsicContentSize.width
            if aw + 4 + sw + 16 + ow <= w + 8 {
                plan.add = CGRect(x: -4, y: y + 2, width: aw, height: 24)
                plan.signIn = CGRect(x: aw, y: y + 2, width: sw, height: 24)
                plan.order = CGRect(x: w + 4 - ow, y: y + 2, width: ow, height: 24)
                y += 30
            } else if aw + 4 + sw <= w + 8 {
                plan.add = CGRect(x: -4, y: y + 2, width: aw, height: 24)
                plan.signIn = CGRect(x: aw, y: y + 2, width: sw, height: 24)
                plan.order = CGRect(x: -4, y: y + 28, width: ow, height: 24)
                y += 56
            } else {
                plan.add = CGRect(x: -4, y: y + 2, width: aw, height: 24)
                plan.signIn = CGRect(x: -4, y: y + 28, width: sw, height: 24)
                plan.order = CGRect(x: -4, y: y + 54, width: ow, height: 24)
                y += 82
            }
        } else if enabled {
            // Side by side when both fit, one above the other when they do not (long words, a narrow panel).
            // Plain buttons have 4 pt inside their frame: left-aligned frames start at -4 so the words line up.
            let aw = addButton.intrinsicContentSize.width, sw = signInButton.intrinsicContentSize.width
            if aw + 4 + sw <= w + 8 {
                let ax = empty ? floor((w - (aw + 4 + sw)) / 2) : -4
                plan.add = CGRect(x: ax, y: y + 2, width: aw, height: 24)
                plan.signIn = CGRect(x: ax + aw + 4, y: y + 2, width: sw, height: 24)
                y += 30
            } else {
                plan.add = CGRect(x: empty ? floor((w - aw) / 2) : -4, y: y + 2, width: aw, height: 24)
                plan.signIn = CGRect(x: empty ? floor((w - sw) / 2) : -4, y: y + 28, width: sw, height: 24)
                y += 56
            }
        }
        plan.height = ceil(y)
        return plan
    }

    public func preferredHeight(width: CGFloat) -> CGFloat { plan(width: width).height }

    override public func layout() {
        super.layout()
        layoutParts(animated: false)
    }

    private func layoutParts(animated: Bool) {
        let w = bounds.width
        let plan = plan(width: w)
        addButton.frame = plan.add
        signInButton.frame = plan.signIn
        if presentation == .settingsWindow {
            rulesButton.frame = plan.order
            layoutCards(plan, animated: animated)
            return
        }
        title.frame = CGRect(x: 2, y: 2, width: max(0, w - 160), height: 17)
        subtitle.frame = CGRect(x: 2, y: 21, width: max(0, w - 4), height: 15)
        let lw = autoLabel.fittingWidth + 2
        autoSwitch.frame = CGRect(x: w - 30, y: 2, width: 28, height: 16)
        autoLabel.frame = CGRect(x: w - 30 - 8 - lw, y: 2.5, width: lw, height: 15)
        // The panel's way in: a small button left of auto-switch.
        let bw = rulesButton.intrinsicContentSize.width
        rulesButton.frame = CGRect(x: autoLabel.frame.minX - 8 - bw, y: -2, width: bw, height: 24)
        if !rulesButton.isHidden { title.frame.size.width = max(0, min(title.frame.width, rulesButton.frame.minX - 8 - title.frame.minX)) }
        layoutCards(plan, animated: animated)
    }

    /// Everything under the header: the banner, the empty state or the cards.
    private func layoutCards(_ plan: Plan, animated: Bool) {
        if let frame = plan.banner { banner.frame = frame }
        emptyArt.frame = plan.emptyArt
        emptyTitle.frame = plan.emptyTitle
        emptyDetail.frame = plan.emptyDetail
        settingsButton.frame = plan.settings
        let move = animated && !style.reducedMotion
        if move {
            NSAnimationContext.animate(.spring(duration: 0.42, bounce: 0.12)) {
                for (id, frame) in plan.cards where cards[id]?.frame != frame { cards[id]?.frame = frame }
            }
        } else {
            for (id, frame) in plan.cards { cards[id]?.frame = frame }
        }
    }

    // MARK: time moves on, only while seen

    override public func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        if let window {
            NotificationCenter.default.addObserver(self, selector: #selector(visibilityChanged), name: NSWindow.didChangeOcclusionStateNotification, object: window)
        }
        visibilityChanged()
    }

    override public func viewDidHide() { super.viewDidHide(); visibilityChanged() }
    override public func viewDidUnhide() { super.viewDidUnhide(); visibilityChanged() }

    private var isSeen: Bool { window?.occlusionState.contains(.visible) == true && !isHiddenOrHasHiddenAncestor }

    @objc private func visibilityChanged() {
        if isSeen {
            if minuteTimer == nil { refresh(animated: false); armMinute() }
            service.poke()
        } else {
            minuteTimer?.invalidate()
            minuteTimer = nil
            noticeTimer?.cancel()
            noticeTimer = nil
        }
    }

    private func armMinute() {
        let now = Date()
        let next = (floor(now.timeIntervalSince1970 / 60) + 1) * 60 + 0.5
        let timer = Timer(fire: Date(timeIntervalSince1970: next), interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.minuteTimer = nil
                guard self.isSeen else { return }
                self.refresh(animated: true)
                self.armMinute()
            }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer
    }

    // MARK: testing

    public func describe() -> String {
        // The settings window's has no header: its cards, then its buttons.
        var lines = presentation == .settingsWindow ? [] : ["\(title.stringValue) — \(subtitle.stringValue)", "auto-switch \(autoSwitch.isOn ? "on" : "off")\(autoSwitch.isEnabled ? "" : " (off)")"
            + (rulesButton.isHidden ? "" : " · [\(AccountStrings.rulesAndOrder)]")]
        if !banner.isHidden { lines.append("banner: \(banner.describe())") }
        if !emptyTitle.isHidden { lines.append("empty: \(emptyTitle.stringValue)") }
        for id in order { if let c = cards[id] { lines.append(c.describe()) } }
        if presentation == .settingsWindow {
            let buttons = [addButton, signInButton, rulesButton].filter { !$0.isHidden }.map { "[\($0.text)]" }
            if !buttons.isEmpty { lines.append(buttons.joined(separator: " ")) }
        }
        return lines.joined(separator: "\n")
    }

    public func card(_ id: AccountID) -> AccountCardView? { cards[id] }

    /// What Tab reaches, in reading order: the banner's button, each card's switch and button (row by row, left to right,
    /// as the cards read), "Save current login", "Sign in another account", "Change order…". Hidden and dimmed ones are left
    /// out. The settings window walks them between its own controls.
    public var keyViews: [NSView] {
        var views: [NSView] = []
        if !banner.isHidden, let button = banner.actionButton { views.append(button) }
        for id in order { if let card = cards[id] { views += card.keyViews } }
        views += [addButton, signInButton, rulesButton]
        return views.filter { !$0.isHiddenOrHasHiddenAncestor && $0.acceptsFirstResponder }
    }

    /// One line for `ctl … accounts state`: counts and states only, never a name or an e-mail.
    public var stateLine: String {
        // l10n-scan: off (a state line for agent runs, not UI)
        let columns = order.isEmpty ? 0 : columns(for: bounds.width)
        var line = "cards=\(order.count) columns=\(columns) banner=\(banner.isHidden ? "-" : "\(bannerKind)")"
            + " empty=\(!emptyTitle.isHidden) order=\(!rulesButton.isHidden) height=\(Int(preferredHeight(width: bounds.width)))"
        if presentation == .standalone { line += " auto-switch=\(autoSwitch.isOn ? "on" : "off")" }
        // l10n-scan: on
        return line
    }

    /// "Save current login", "Sign in another account" and "Change order…" (the settings window's), for tests.
    public var orderButtonForTesting: (shown: Bool, frame: CGRect) { (!rulesButton.isHidden, rulesButton.frame) }
    public func pressOrderForTesting() { if !rulesButton.isHidden { rulesButton.onPress?() } }
    /// Whether the empty state offers Settings, and its words; for tests.
    public var emptyForTesting: (title: String?, settings: Bool, add: Bool) {
        (emptyTitle.isHidden ? nil : emptyTitle.stringValue, !settingsButton.isHidden, !addButton.isHidden && !signInButton.isHidden)
    }
    /// The header's parts that show: title, subtitle, auto-switch; for tests.
    public var headerForTesting: (title: Bool, autoSwitch: Bool) { (!title.isHidden, !autoSwitch.isHidden) }
    /// The cards' frames in their order, for tests.
    public var cardFramesForTesting: [CGRect] { order.compactMap { cards[$0]?.frame } }
    /// "Save current login" and "Sign in another account"; for tests.
    public var bottomButtonFramesForTesting: (add: CGRect, signIn: CGRect) { (addButton.frame, signInButton.frame) }
    /// Whether the minute clock runs (only while the section is on screen).
    public var isTickingForTesting: Bool { minuteTimer != nil }
}

/// A quiet strip above the cards: what runs, what waits, what went wrong.
@MainActor
final class BannerView: NSView {
    enum Tone { case info, warning }
    var style: AccountStyle { didSet { restyle() } }
    var onAction: (() -> Void)?
    /// Its button takes the keyboard from Tab (the settings window).
    var takesKeyboard = false
    private let plate = CALayer()
    private let icon = NSImageView()
    private let title = Label(font: AccountStyle.small), detail = Label(font: AccountStyle.detail)
    private var button: PillButton?
    private var tone = Tone.info

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(plate)
        title.maximumNumberOfLines = 2
        title.lineBreakMode = .byWordWrapping
        detail.maximumNumberOfLines = 2
        detail.lineBreakMode = .byWordWrapping
        for v in [icon, title, detail] as [NSView] { addSubview(v) }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func show(symbol: String, title text: String, detail more: String?, action: String?, tone: Tone) {
        self.tone = tone
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 13, weight: .medium))
        title.stringValue = text
        detail.stringValue = more ?? ""
        detail.isHidden = more == nil
        if let action {
            if button == nil {
                let b = PillButton(action, kind: .quiet, style: style)
                b.takesKeyboard = takesKeyboard
                b.onPress = { [weak self] in self?.onAction?() }
                addSubview(b)
                button = b
            }
            button?.text = action
        } else {
            button?.removeFromSuperview()
            button = nil
        }
        setAccessibilityLabel([text, more].compactMap { $0 }.joined(separator: ". "))
        restyle()
        needsLayout = true
    }

    private func restyle() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let tint = tone == .warning ? style.warning : style.accent
        plate.backgroundColor = tint.withAlphaComponent(style.reducedTransparency ? 0.22 : (style.dark ? 0.12 : 0.09)).cgColor
        plate.borderColor = tint.withAlphaComponent(style.increasedContrast ? 0.8 : 0.25).cgColor
        plate.borderWidth = style.increasedContrast ? 1 : 0.5
        CATransaction.commit()
        icon.contentTintColor = tint
        title.textColor = style.label
        detail.textColor = style.label2
        button?.style = style
    }

    private var textWidth: (CGFloat) -> CGFloat {
        { [button] w in w - 12 - 18 - 10 - 12 - (button.map { $0.intrinsicContentSize.width + 10 } ?? 0) }
    }

    func preferredHeight(width: CGFloat) -> CGFloat {
        let tw = max(40, textWidth(width))
        var h = ceil(title.sizeThatFits(NSSize(width: tw, height: 40)).height)
        if !detail.isHidden { h += 2 + ceil(detail.sizeThatFits(NSSize(width: tw, height: 40)).height) }
        return max(40, h + 20)
    }

    override func layout() {
        super.layout()
        let b = bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        plate.frame = b
        plate.cornerRadius = 12
        plate.cornerCurve = .continuous
        CATransaction.commit()
        let tw = max(40, textWidth(b.width))
        let th = ceil(title.sizeThatFits(NSSize(width: tw, height: 40)).height)
        let dh = detail.isHidden ? 0 : ceil(detail.sizeThatFits(NSSize(width: tw, height: 40)).height)
        let total = th + (detail.isHidden ? 0 : 2 + dh)
        let top = (b.height - total) / 2
        icon.frame = CGRect(x: 12, y: (b.height - 18) / 2, width: 18, height: 18)
        title.frame = CGRect(x: 40, y: top, width: tw, height: th)
        detail.frame = CGRect(x: 40, y: top + th + 2, width: tw, height: dh)
        if let button {
            let bw = button.intrinsicContentSize.width
            button.frame = CGRect(x: b.width - 10 - bw, y: (b.height - 24) / 2, width: bw, height: 24)
        }
    }

    /// The banner's button ("Save"), when it has one.
    var actionButton: PillButton? { button }

    func describe() -> String { [title.stringValue, detail.isHidden ? nil : detail.stringValue, button?.text].compactMap { $0 }.joined(separator: " | ") }
    var titleColorForTesting: NSColor? { title.textColor }
}

/// Two people, each on a disc, and an arrow that arches from the first to the second: our own small drawing for the
/// empty and the off state, in the manner of the system's person and swap symbols.
@MainActor
final class EmptyMark: NSView {
    var style: AccountStyle { didSet { needsDisplay = true } }

    override var isFlipped: Bool { true }

    init(style: AccountStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    /// The discs, the arrow's ends and its control points, for a size; tests check the arrow's head against them.
    struct Geometry {
        var left: CGRect, right: CGRect
        var start: CGPoint, end: CGPoint, control1: CGPoint, control2: CGPoint
        /// The direction the arrow points at its end: the curve's last tangent, as a unit vector.
        var direction: CGVector {
            let dx = end.x - control2.x, dy = end.y - control2.y, len = max(0.001, hypot(dx, dy))
            return CGVector(dx: dx / len, dy: dy / len)
        }
    }

    static func geometry(in b: CGRect) -> Geometry {
        let d: CGFloat = 28, gap: CGFloat = 6
        // The discs sit low; the arrow arches over them (y grows downwards).
        let cy = b.maxY - d / 2 - 2
        let left = CGRect(x: b.midX - gap / 2 - d, y: cy - d / 2, width: d, height: d)
        let right = CGRect(x: b.midX + gap / 2, y: cy - d / 2, width: d, height: d)
        let start = CGPoint(x: left.midX + 2, y: left.minY - 3)
        let end = CGPoint(x: right.midX - 2, y: right.minY - 3)
        let lift: CGFloat = 13
        return Geometry(left: left, right: right, start: start, end: end,
                        control1: CGPoint(x: start.x + 5, y: start.y - lift), control2: CGPoint(x: end.x - 5, y: end.y - lift))
    }

    /// The two wing points of the arrow's head, set along the curve's last tangent.
    static func head(_ g: Geometry, size: CGFloat = 5, spread: CGFloat = 0.52) -> (CGPoint, CGPoint) {
        let back = CGVector(dx: -g.direction.dx, dy: -g.direction.dy)
        func wing(_ a: CGFloat) -> CGPoint {
            CGPoint(x: g.end.x + size * (back.dx * cos(a) - back.dy * sin(a)), y: g.end.y + size * (back.dx * sin(a) + back.dy * cos(a)))
        }
        return (wing(spread), wing(-spread))
    }

    override func draw(_ dirtyRect: NSRect) {
        let g = Self.geometry(in: bounds)
        for (rect, alpha) in [(g.left, 1.0), (g.right, 0.6)] as [(CGRect, CGFloat)] {
            let disc = NSBezierPath(ovalIn: rect)
            style.accent.withAlphaComponent((style.dark ? 0.16 : 0.12) * alpha).setFill()
            disc.fill()
            // A head, and shoulders as the top of a larger disc cut by the rim: a person, not a face.
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(ovalIn: rect.insetBy(dx: 0.75, dy: 0.75)).addClip()
            style.accent.withAlphaComponent((style.increasedContrast ? 1 : 0.85) * alpha).setFill()
            NSBezierPath(ovalIn: NSRect(x: rect.midX - 4.75, y: rect.minY + 5.5, width: 9.5, height: 9.5)).fill()
            NSBezierPath(ovalIn: NSRect(x: rect.midX - 10, y: rect.minY + 17, width: 20, height: 20)).fill()
            NSGraphicsContext.restoreGraphicsState()
            style.accent.withAlphaComponent((style.increasedContrast ? 0.9 : 0.55) * alpha).setStroke()
            disc.lineWidth = 1
            disc.stroke()
        }
        let ink = style.increasedContrast ? style.label : style.label2
        ink.setStroke()
        let arc = NSBezierPath()
        arc.move(to: g.start)
        arc.curve(to: g.end, controlPoint1: g.control1, controlPoint2: g.control2)
        arc.lineWidth = 1.5
        arc.lineCapStyle = .round
        arc.stroke()
        let (a, b) = Self.head(g)
        let head = NSBezierPath()
        head.move(to: a)
        head.line(to: g.end)
        head.line(to: b)
        head.lineWidth = 1.5
        head.lineCapStyle = .round
        head.lineJoinStyle = .round
        head.stroke()
    }
}
