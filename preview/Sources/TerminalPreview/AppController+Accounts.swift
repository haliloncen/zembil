import AccountKit
import AccountViewKit
import AppKit
import CompanionKit
import NotchKit
import SessionKit
import SettingsKit
import SplitKit

/// Claude accounts (feat/v2-accounts, docs/v2/accounts.md): off until the switch in the settings window's Claude accounts is
/// turned on. Agent runs keep the state in memory and never turn it on. Three places switch: the account cards in that
/// section of the settings window (feat/acct-settings; they were in the agents dashboard), the accounts' own menu bar item
/// and its panel (accounts2), and the line under the island's hover list (a click opens the accounts menu there).
extension AppController {
    /// The island item that carries a word about the accounts; it is no tab's.
    static let accountsNoticeTab = "accounts"
    /// How long that word stays on the island.
    static let accountsNoticeSeconds = 10.0

    static var shortVersion: String? { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String }

    func setUpAccounts() {
        let link = accounts
        link.onIslandLine = { [weak self] shows in
            guard let self else { return }
            island.listFoot = shows ? accounts.islandView : nil
        }
        island.onListFoot = { [weak self] rect in self?.showAccountsMenu(at: rect) }
        link.service.onEvent = { [weak self] event in self?.accountsEvent(event) }
        link.service.onTrace = { Log.life("accounts: \($0)") }
        // The accounts' own menu bar item lives on the screen's menu bar; its panel also opens from the island's menu and
        // the settings window's "Change order…", so the order stays within reach with the item turned off.
        link.statusBar = SystemStatusBar()
        link.makePanel = { [weak self] service in
            let view = AccountsPanelView(service: service, theme: .dark)
            let panel = AccountsPanelController(view: view)
            self?.wireAccountsPanel(view, panel: panel)
            return panel
        }
        link.applyMenuBar(on: settings.model.accountsMenuBar, display: settings.model.accountsMenuBarShows, showsName: settings.model.accountsMenuBarName)
        link.apply(switchOn: settings.model.claudeAccounts)
        // The rules live in the settings; the service takes them once it runs (it writes nothing while off).
        link.setRules(settings.model.accountRules)
        companionDoor.onTrace = { Log.life("accounts: \($0)") }
        companionDoor.setOpen(link.isRunning)
        Log.life("accounts: \(link.isRunning ? "on" : "off")" + (agentRun ? " (agent run: in memory, never on)" : ""))
    }

    /// The accounts panel's ways out into the app.
    func wireAccountsPanel(_ view: AccountsPanelView, panel: AccountsPanelController) {
        view.onDisplay = { [weak self] display in self?.settings.model.accountsMenuBarShows = display }
        view.onShowsName = { [weak self] on in self?.settings.model.accountsMenuBarName = on }
        // The accounts' "Settings": the settings window's Claude accounts section.
        view.onOpenSettings = { [weak self, weak panel] in
            panel?.close(animated: true)
            self?.openSettings(.accounts)
        }
        // "Rules ›": the rules moved to the same section (feat/v2-sw-sections-b); the panel keeps the order.
        view.onOpenRules = { [weak self, weak panel] in
            panel?.close(animated: true)
            self?.openSettings(.accounts)
        }
        view.onSignIn = { [weak self, weak panel] launch in
            panel?.close(animated: true)
            self?.signIn(launch)
        }
    }

    /// The switch in the settings changed.
    func claudeAccountsChanged() {
        accounts.apply(switchOn: settings.model.claudeAccounts)
        accounts.setRules(settings.model.accountRules)
        companionDoor.setOpen(accounts.isRunning)
        if agentRun, settings.model.claudeAccounts { Log.life("accounts: the switch is on, the feature stays off in an agent run") }
        // Off: its last word on the island goes with it, or it would stay a line of Zembil's panel and of the classic menu
        // (opening the settings window's Claude accounts) until its time ran out (pack8). Zembil's panel drops its accounts row at once.
        if !accounts.isRunning { clearAccountsNotice() }
        statusMenu.setNeedsUpdate()
        Log.life("accounts: \(accounts.isRunning ? "on" : "off")")
    }

    /// The menu bar item's switch or display changed (Settings → General, or the panel's choice).
    func accountsMenuBarChanged() {
        accounts.applyMenuBar(on: settings.model.accountsMenuBar, display: settings.model.accountsMenuBarShows, showsName: settings.model.accountsMenuBarName)
    }

    /// A rule of auto-switch changed (the panel's editor, or a settings file).
    func accountsRulesChanged() {
        accounts.setRules(settings.model.accountRules)
    }

    /// The account cards in the settings window (their context, `makeSettingsWindowView`): the sign-in runs in a terminal
    /// tab, "Change order…" opens the accounts panel below the button (or from the menu bar item when it shows).
    func wireAccountCards(_ context: inout SettingsContext) {
        context.signInAccount = { [weak self] launch in self?.signIn(launch) }
        context.openAccountsPanel = { [weak self] rect in self?.accounts.openPanel(below: rect) }
    }

    /// The accounts menu; "Rules and order…" opens the accounts panel below `rect` (screen coordinates) unless the menu bar
    /// item shows, where it hangs from the item: the priority order is changed there, the rules are summed up with
    /// auto-switch's switch, and "Rules ›" opens them in the settings window's Claude accounts.
    func accountsMenu(panelBelow rect: CGRect? = nil) -> NSMenu {
        // The account cards live in the settings window's Claude accounts (feat/acct-settings; before, the dashboard's
        // Claude Code tab).
        accounts.menu(actions: .init(showAccounts: { [weak self] in self?.openSettings(.accounts) },
                                     openSettings: { [weak self] in self?.openSettings(.accounts) },
                                     showRules: { [weak self] in self?.accounts.openPanel(below: rect) }))
    }

    /// The island's line was clicked: the same menu hangs below it, to switch from there.
    private func showAccountsMenu(at rect: CGRect) {
        let menu = accountsMenu(panelBelow: rect)
        menu.appearance = NSAppearance(named: .darkAqua)
        menu.popUp(positioning: nil, at: NSPoint(x: rect.minX + 8, y: rect.minY), in: nil)
    }

    /// A switch happened or failed while the panel may be away: the island says so for a moment.
    private func accountsEvent(_ event: AccountService.Event) {
        Log.life("accounts event: \(event)")
        accountsSound(event)
        if let notice = accounts.islandNotice(for: event) { showAccountsNotice(notice) }
    }

    private func showAccountsNotice(_ notice: AccountsLink.IslandNotice) {
        island.show(notice.problem ? .failed : .done, tab: Self.accountsNoticeTab, name: notice.account ?? AccountStrings.title, text: "", headline: notice.text)
        accountsNoticeTask?.cancel()
        accountsNoticeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(Self.accountsNoticeSeconds))
            guard !Task.isCancelled else { return }
            self?.island.clear(tab: Self.accountsNoticeTab)
        }
    }

    /// The island's word about the accounts was clicked: their cards, in the settings window's Claude accounts.
    func openAccountsNotice() {
        clearAccountsNotice()
        openSettings(.accounts)
    }

    /// The island's word about the accounts goes, before its time (`island` is nil before launch: a door still works then).
    private func clearAccountsNotice() {
        accountsNoticeTask?.cancel()
        island?.clear(tab: Self.accountsNoticeTab)
    }

    // MARK: - Signing in a second account

    /// Runs the sign-in in a new tab, in its own folder and with its own variables, so the live login stays as it is. The
    /// panel comes forward with the tab and the keyboard (from the settings window too, which stays open behind it: when the
    /// login is collected its cards show the account).
    func signIn(_ launch: AccountService.SignInLaunch) {
        let wasShown = panel.wantShown
        guard let pane = openTab(folder: launch.directory.path, typing: Self.commandLine(launch) + "\r") else {
            accounts.service.cancelSignIn()
            return
        }
        // A panel that was out stays where it is: made key, it comes in front of the settings window with the new tab's
        // pane typing. A hidden one comes in with `openTab` and takes the keyboard there; `show()` again would not be a
        // no-op while it is still moving in (it retargets the movement and calls `onWillShow` a second time).
        if wasShown { panel.show() }
        signInPane = pane
        Log.life("accounts: sign-in in pane \(pane.raw)")
    }

    /// `env -u A B=… claude auth login`, every word quoted for zsh.
    static func commandLine(_ launch: AccountService.SignInLaunch) -> String {
        func quote(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        let unset = launch.removing.sorted().flatMap { ["-u", quote($0)] }
        let set = launch.environment.sorted { $0.key < $1.key }.map { quote("\($0.key)=\($0.value)") }
        return (["env"] + unset + set + launch.command.map(quote)).joined(separator: " ")
    }

    /// The side channel said a command ended in the sign-in's pane: the login is collected.
    func signInCommandEnded(in pane: PaneID) {
        guard pane == signInPane else { return }
        signInPane = nil
        Task { [weak self] in
            guard let self else { return }
            await accounts.service.finishSignIn()
            // Signed in as somebody else than the card said: the panel or the page that says so may be away.
            if let notice = accounts.signInNotice() { showAccountsNotice(notice) }
        }
    }

    /// Its pane went away before the command ended: nothing to collect.
    func signInPaneEnded(_ pane: PaneID) {
        guard pane == signInPane else { return }
        signInPane = nil
        accounts.service.cancelSignIn()
    }

    /// For `ctl preview accounts state`: the switch and the state, never names or e-mails. `section=` is the settings window's
    /// cards (counts, columns, banner, height) while it is open on Claude accounts; "-" otherwise.
    var accountsState: String {
        let s = accounts.service
        let cards = isSettingsOpen ? settingsLink.controller?.view.accountCards : nil
        return "switch=\(settings.model.claudeAccounts ? "on" : "off") running=\(accounts.isRunning) mayRun=\(accounts.mayRun) accounts=\(s.accounts.count)"
            + " active=\(s.activeID != nil) islandLine=\(accounts.islandLine != nil) islandFoot=\(island.listFoot != nil)"
            + " section=" + (cards.map { "[\($0.stateLine)]" } ?? "-")
    }
}
