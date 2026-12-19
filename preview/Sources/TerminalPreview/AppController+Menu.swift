import AppKit
import SplitKit

/// The menu of a tab. A real NSMenu: the system gives it its glass, its keyboard and its voice.
extension AppController {
    private static let secondsToRepeat: TimeInterval = 10

    func tabMenu(for index: Int) -> NSMenu? {
        guard tabs.indices.contains(index) else { return nil }
        let tab = tabs[index], isCurrent = index == selected
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.appearance = NSAppearance(named: settings.model.theme.isDark ? .darkAqua : .aqua)

        menu.addItem(MenuAction(TerminalPreviewStrings.newTab, symbol: "plus", key: "t") { [weak self] in self?.newTab() })
        menu.addItem(MenuAction(TerminalPreviewStrings.rename, symbol: "pencil") { [weak self, weak tab] in if let tab { self?.startRenaming(tab) } })
        if tab.name != nil {
            menu.addItem(MenuAction(TerminalPreviewStrings.automaticName, symbol: "arrow.uturn.backward") { [weak self, weak tab] in if let tab { self?.rename(tab.id, to: nil) } })
        }
        menu.addItem(.separator())
        // ⌘W closes a pane; that is the tab only while it has a single shell and the shell has the focus. Beside the agents
        // dashboard that shell is still the last one (the dashboard alone is no tab); on the dashboard ⌘W closes the dashboard.
        menu.addItem(MenuAction(TerminalPreviewStrings.closeTab, symbol: "xmark", key: isCurrent && tab.panes.count == 1 && tab.focused != nil ? "w" : "") { [weak self, weak tab] in
            guard let self, let tab, let at = tabs.firstIndex(where: { $0 === tab }) else { return }
            askToCloseTab(at: at)
        })
        func group(_ title: String, _ symbol: String, _ group: TabGroup, _ flags: NSEvent.ModifierFlags) {
            let item = MenuAction(title, symbol: symbol, key: isCurrent || group == .all ? "w" : "", flags: flags) { [weak self, weak tab] in
                guard let self, let tab, let at = tabs.firstIndex(where: { $0 === tab }) else { return }
                closeTabs(group, around: at, how: .menu, within: Self.secondsToRepeat)
            }
            item.isEnabled = !tabs(group, around: index).isEmpty
            menu.addItem(item)
        }
        group(TerminalPreviewStrings.closeOtherTabs, "xmark.square", .others, [.command, .option])
        group(TerminalPreviewStrings.closeTabsRight, "arrow.right.to.line", .right, [.command, .control])
        group(TerminalPreviewStrings.closeTabsLeft, "arrow.left.to.line", .left, [.command, .control, .option])
        group(TerminalPreviewStrings.closeAllTabs, "xmark.circle", .all, [.command, .shift])

        menu.addItem(.separator())
        menu.addItem(MenuAction(TerminalPreviewStrings.resources, symbol: "gauge.with.dots.needle.33percent") { [weak self, weak tab] in
            if let self, let tab { chrome.showResources(of: tab.id) }
        })

        menu.addItem(.separator())
        let presets = SplitPreset.allCases
        let view = PresetMenuView(style: splitStyle, allowed: Set(presets.filter(tab.host.hasRoom)),
                                  keys: Dictionary(uniqueKeysWithValues: presets.enumerated().map { ($1, "⌥⌘\($0 + 1)") }))
        view.onPick = { [weak self, weak tab] preset in
            guard let self, let tab, let at = tabs.firstIndex(where: { $0 === tab }) else { return }
            if at != selected { select(at) }
            arrange(preset)
        }
        let item = NSMenuItem()
        item.view = view
        menu.addItem(item)
        return menu
    }

    /// Agent runs: opens the menu below its tab for a moment, without a click.
    func showTabMenuForTesting(_ index: Int) {
        guard let menu = tabMenu(for: index) else { return }
        for item in menu.items {
            Log.life("menu item: \(item.isSeparatorItem ? "-" : item.title) \(item.isEnabled ? "" : "(kapalı)")\(item.keyEquivalent.isEmpty ? "" : " key=\(item.keyEquivalent)")")
        }
        menu.perform(#selector(NSMenu.cancelTracking), with: nil, afterDelay: 2.5, inModes: [.common, .eventTracking])
        menu.popUp(positioning: nil, at: NSPoint(x: 40 + 180 * CGFloat(index), y: strip.bounds.maxY + 4), in: strip)
    }
}

@MainActor
private final class MenuAction: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, symbol: String, key: String = "", flags: NSEvent.ModifierFlags = .command, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        keyEquivalentModifierMask = flags
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        target = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError() }

    @objc private func fire() { run() }
}
