import AccountKit
import AppKit
import HotKeyKit
import SessionKit
import ZembilMenuKit

/// What Zembil's menu bar panel shows (docs/v2/zembilpanel.md). Read only while the panel is open: `refreshStrip`, the
/// island, the terminal panel, the global key and the accounts say `statusMenu.setNeedsUpdate()`, which does nothing while
/// it is closed.
extension AppController {
    /// The tabs as the panel lists them, by the names of the strip.
    var menuTabs: [ZembilMenuTabSource] {
        zip(tabs, tabTitles).enumerated().map { index, pair in
            let (tab, title) = pair
            let display = tab.display
            // The pane the tab's state is about: the first with the most urgent state.
            let pane = tab.ordered.first { $0.display.rank == display.rank }
            let reading = pane?.reading(for: display)
            let quiet = if case .quiet = display { true } else { false }
            return ZembilMenuTabSource(id: tab.id, title: title.texts.first ?? "", agent: title.agent, panes: tab.ordered.map(\.id.raw), state: ZembilMenuTabState(display),
                                       statePane: quiet ? nil : pane?.id.raw, unread: tab.unread,
                                       tool: reading?.mark ?? tab.shell?.shownTool(now: now)?.mark,
                                       words: reading?.agreeing(with: display).stateWords, isCurrent: index == selected)
        }
    }

    func zembilMenuState() -> ZembilMenuState {
        // The key as everything else shows it: left out while it is not wholly ours, so the hint never offers a key that
        // may do nothing; the problem's line says it instead, with its ways out (docs/v2/hotkey.md).
        let key = menuHotKey
        // The island's notices about the key and the update are no pane and no row: their own lines say them.
        let items = island.model.active.filter { !Self.ownLineNotices.contains($0.tab) }
        return ZembilMenuState(version: Self.shortVersion, hotKeyLabel: settings.hotKeyStatus.shownLabel(for: settings.model.hotKey),
                               hotKeyProblem: key.line, hotKeyAlternative: key.alternative,
                               panelShown: panel.wantShown, rows: ZembilMenuRow.rows(tabs: menuTabs, island: items),
                               accounts: menuAccounts(), update: menuUpdate, soundsOn: settings.model.soundsEnabled)
    }

    /// The island's notices that are no tab's and have lines of their own in the panel and the classic menu: the global
    /// key's problem, and an update that waits.
    static var ownLineNotices: Set<String> { [hotKeyNoticeTab, updateNoticeTab] }

    /// The panel's line about the key, without the menu's "choose another shortcut…" (its pills say what to do): the
    /// problem while it lasts ("F1 is in use by another app", with "Use F2" while F2 is free); for this launch, the word
    /// that the move to F1 met another app ("Another app uses F1, so Zembil uses F2", Change Shortcut… only).
    var menuHotKey: (line: String?, alternative: String?) {
        let status = settings.hotKeyStatus
        if let problem = status.problem(for: settings.model.hotKey) { return (problem.message, problem.alternative?.label) }
        if let told = status.told, case .stayed = told { return (told.sentence, nil) }
        return (nil, nil)
    }

    /// The accounts' row, watched until it changes once; the next read (only while the panel is open) watches again.
    private func menuAccounts() -> ZembilMenuAccounts? {
        guard accounts.isRunning else { return nil }
        let service = accounts.service
        return withObservationTracking {
            ZembilMenuAccounts.make(service, now: Date())
        } onChange: { [weak self] in
            Task { @MainActor in self?.statusMenu.setNeedsUpdate() }
        }
    }
}

extension ZembilMenuTabState {
    init(_ display: TabActivity.Display) {
        switch display {
        case .quiet: self = .quiet
        case let .busy(progress, _, _): self = .busy(progress: progress)
        case .waiting: self = .waiting
        case .done: self = .done
        case .failed: self = .failed
        }
    }
}
