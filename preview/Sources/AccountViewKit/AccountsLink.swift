import AccountKit
import AppKit
import Observation

/// Ties the accounts to the app around them: the settings switch and the places that show them (the
/// agents panel's section, the accounts' own menu bar item and its panel, the line under the island's hover list and its
/// notices). The app
/// holds one; everything it decides is here, so that it can be tested on made-up accounts.
@MainActor
public final class AccountsLink {
    public let service: AccountService
    /// False in agent runs: the feature stays off whatever the switch says, so nothing reads a keychain item, a Claude
    /// file or the network there.
    public let mayRun: Bool
    /// What the settings switch says now.
    public private(set) var switchedOn = false
    /// The line under the island's hover list; hidden while there is nothing to say (`AccountIslandLine.make`).
    public let islandView: AccountIslandLineView
    /// The island's line came or went (true: it shows); the app hands `islandView` to the island or takes it back.
    public var onIslandLine: ((Bool) -> Void)?
    public private(set) var islandLine: AccountIslandLine?
    /// The clock the line is read against; tests fix it.
    public var now: () -> Date = { Date() }

    private var watching = false

    /// Where the accounts' own menu bar item goes (accounts2). The app sets `SystemStatusBar()`; tests set a stand-in or
    /// leave it nil, so nothing they do puts an item on the screen's menu bar.
    public var statusBar: StatusBarHost?
    /// Makes the accounts panel with the app's actions wired (rules and display to the settings, Settings, sign-in);
    /// without it a plain panel is made. One panel serves the item, the island's menu and the settings window's "Change order…".
    public var makePanel: ((AccountService) -> AccountsPanelController)?
    public private(set) var panel: AccountsPanelController?
    public private(set) var statusItem: AccountStatusItem?
    /// Settings → General "Show in menu bar" and what the item shows.
    public private(set) var menuBarWanted = true
    public private(set) var menuBarDisplay = MenuBarDisplay.standard
    /// The item shows the active account's name ("Show account name", off by default).
    public private(set) var menuBarShowsName = false
    /// The item shows while the feature runs and the setting wants it.
    public var showsMenuBarItem: Bool { isRunning && menuBarWanted }

    /// The island is black whatever the theme: its line is drawn as on a dark ground.
    public static let islandTheme = AccountTheme(isDark: true, accent: AccountTheme.dark.accent, background: 0x000000)

    public init(service: AccountService, mayRun: Bool) {
        self.service = service
        self.mayRun = mayRun
        islandView = AccountIslandLineView(theme: Self.islandTheme)
        islandView.isHidden = true
    }

    /// The feature runs: the switch is on and this run may.
    public var isRunning: Bool { service.settings.enabled }

    /// The settings switch, at launch and on every change. On: the service starts (it was on when Zembil quit) or is
    /// turned on. Off: it stops; at launch with the switch off and the service off nothing is written.
    public func apply(switchOn on: Bool) {
        switchedOn = on
        if on, mayRun {
            if service.settings.enabled { service.start() } else { service.setEnabled(true) }
        } else if service.settings.enabled {
            service.setEnabled(false)
        }
        watchIsland()
        updateIsland()
        updateStatusItem()
    }

    /// The menu bar item's settings, at launch and on every change.
    public func applyMenuBar(on: Bool, display: MenuBarDisplay, showsName: Bool = false) {
        menuBarWanted = on
        menuBarDisplay = display
        menuBarShowsName = showsName
        updateStatusItem()
    }

    /// The auto-switch rules from the settings; the service keeps them with the accounts (written only while it runs).
    public func setRules(_ rules: AutoSwitchRules) {
        service.setRules(rules)
    }

    /// The panel, made the first time it is needed.
    func ensurePanel() -> AccountsPanelController {
        if let panel { return panel }
        let made = makePanel?(service) ?? AccountsPanelController(view: AccountsPanelView(service: service, theme: .dark))
        made.view.display = menuBarDisplay
        made.view.showsName = menuBarShowsName
        panel = made
        return made
    }

    func updateStatusItem() {
        let want = showsMenuBarItem
        if want, statusItem == nil, let host = statusBar {
            statusItem = AccountStatusItem(service: service, panel: ensurePanel(), display: menuBarDisplay, host: host)
        }
        panel?.view.display = menuBarDisplay
        panel?.view.showsName = menuBarShowsName
        if !isRunning { panel?.close(animated: false) }
        guard let item = statusItem else { return }
        item.display = menuBarDisplay
        item.showsName = menuBarShowsName
        item.show(want)
    }

    /// Opens the accounts panel from another place (the island's menu, the settings window's "Change order…"): hanging from the menu bar item
    /// when it shows, else below `rect` (screen coordinates), else centred under the menu bar. The order, the rules and the
    /// display stay within reach with "Show in menu bar" off. Like the item, a second click on the same button closes it
    /// (and the click that closed it from outside never opens it again).
    public func openPanel(below rect: NSRect? = nil) {
        guard isRunning else { return }
        let panel = ensurePanel()
        panel.toggle(event: panel.currentEvent()) { place(panel, below: rect) }
    }

    /// Opens the accounts panel, never closing it: a choice made somewhere else (the accounts row of Zembil's own menu bar
    /// panel) that always means "show me the accounts", whatever the click was. Placed as `openPanel(below:)` places it.
    public func showPanel(below rect: NSRect? = nil) {
        guard isRunning else { return }
        let panel = ensurePanel()
        guard !panel.isOpen else { return }
        place(panel, below: rect)
    }

    private func place(_ panel: AccountsPanelController, below rect: NSRect?) {
        switch Self.panelPlace(itemShows: statusItem?.button?.window != nil, below: rect) {
        case .item: statusItem?.openPanel()
        case let .below(r): panel.open(at: r, screen: NSScreen.screens.first { $0.frame.intersects(r.insetBy(dx: -1, dy: -1)) })
        case .underMenuBar:
            guard let screen = NSScreen.main else { return }
            let v = screen.visibleFrame
            panel.open(at: NSRect(x: v.midX - 1, y: v.maxY, width: 2, height: 0), screen: screen)
        }
    }

    enum PanelPlace: Equatable { case item, below(NSRect), underMenuBar }

    static func panelPlace(itemShows: Bool, below rect: NSRect?) -> PanelPlace {
        if itemShows { return .item }
        if let rect { return .below(rect) }
        return .underMenuBar
    }

    /// The accounts menu (the island's line); when the feature is off it says so and offers the settings.
    public func menu(actions: AccountMenu.Actions, appearance: NSAppearance? = nil) -> NSMenu {
        AccountMenu.make(service, actions: actions, appearance: appearance, now: now())
    }

    /// The accounts section, with the link's clock: on its own (pictures, tests) or as the settings window shows it.
    public func makeSection(theme: AccountTheme, presentation: AccountsSectionView.Presentation = .standalone) -> AccountsSectionView {
        let section = AccountsSectionView(service: service, theme: theme, presentation: presentation)
        section.now = { [weak self] in self?.now() ?? Date() }
        return section
    }

    /// A word on the island about the accounts. `account`: the line under the words, with the account they are about where
    /// they do not name it.
    public struct IslandNotice: Equatable, Sendable {
        /// The island cuts the words after this many characters (`NotchModel.apply`), and a name may be 40 long.
        static let room = 48
        public var text: String
        public var problem: Bool
        public var account: String?

        init(_ text: String, problem: Bool, account: String? = nil) {
            self.text = text
            self.problem = problem
            self.account = account
        }
    }

    /// What the island says after something happened to the accounts while nobody looked at the panel: a switch, by hand
    /// or on its own, one that failed, every account at its limit, a login that is over or ends within three days. nil:
    /// nothing worth the island.
    public func islandNotice(for event: AccountService.Event) -> IslandNotice? {
        func name(_ id: AccountID) -> String { service.state.account(id)?.name ?? "" }
        switch event {
        case let .switched(from, to, trigger, signedOut):
            // Why it switched must not be what the island cuts off: in two lines when one is too long.
            if trigger == .loginRefused, let from, AccountStrings.leftEnded(name(from), name(to)).count > IslandNotice.room {
                return IslandNotice(AccountStrings.switched(name(to)), problem: false, account: "\(name(from)) · \(AccountStrings.loginEnded)")
            }
            return IslandNotice(AccountsSectionView.switched(from.map(name), name(to), trigger, signedOut: signedOut.map(name)), problem: false)
        // The same accounts still fail for the same reasons: said before.
        case .switchFailed(_, again: true): return nil
        case .switchFailed:
            if let notice = service.notice, let text = AccountsSectionView.text(for: notice, service: service) { return IslandNotice(text.title, problem: true) }
            return IslandNotice(AccountStrings.nothingChanged, problem: true)
        // Said once when auto-switch finds no account with room left; it stays where it is.
        case let .allExhausted(until):
            guard let until else { return IslandNotice(AccountStrings.allExhaustedNoTime, problem: true) }
            return IslandNotice(AccountStrings.allExhausted(AccountFormat.duration(until.timeIntervalSince(now()))), problem: true)
        case let .loginEnded(id, nobodyElse):
            return IslandNotice(nobodyElse ? AccountStrings.loginEndedNobodyElse : AccountStrings.historySignInNeeded, problem: true, account: name(id))
        case let .loginEndsSoon(id, end):
            return IslandNotice(AccountStrings.loginLeft(AccountFormat.loginLeft(end.timeIntervalSince(now()))), problem: true, account: name(id))
        case .swapToolChanged: return nil
        }
    }

    /// After a sign-in: only when it was as another account than the card said, which must not pass unseen (the panel the
    /// button was in is closed by then). A sign-in that went as asked shows on the card.
    public func signInNotice() -> IslandNotice? {
        guard case let .signedInAs(id, other, added)? = service.notice else { return nil }
        func name(_ id: AccountID) -> String { service.state.account(id)?.name ?? "" }
        return IslandNotice(AccountStrings.signedInAs(name(id), insteadOf: name(other)), problem: true,
                            account: added ? AccountStrings.saved(name(id)) : AccountStrings.refreshed(name(id)))
    }

    // MARK: - The island's line

    /// Follows the service while the feature runs; the line changes only when what it shows does.
    private func watchIsland() {
        guard !watching, isRunning else { return }
        watching = true
        withObservationTracking {
            _ = service.state
            _ = service.activeID
            _ = service.swapToolRunning
            // The active login may be refused without anything else changing.
            _ = service.activeID.map { service.loginTime(of: $0) }
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.watching = false
                self.updateIsland()
                self.watchIsland()
            }
        }
    }

    /// The line as it is now, without the feature running: for pictures of made-up accounts.
    public func updateIslandForPicture() {
        let line = AccountIslandLine.make(service, now: now())
        islandLine = line
        islandView.apply(line, theme: Self.islandTheme, animated: false)
    }

    func updateIsland() {
        let line = isRunning ? AccountIslandLine.make(service, now: now()) : nil
        guard line != islandLine else { return }
        let came = (line == nil) != (islandLine == nil)
        islandLine = line
        islandView.apply(line, theme: Self.islandTheme, animated: !came)
        if came { onIslandLine?(line != nil) }
    }
}
