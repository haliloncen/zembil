import AppKit
import NotchKit
import PanelKit
import SessionKit

/// What the tabs say, and the names their user gives them.
extension AppController {
    var tabTitles: [TabTitle] {
        let style = TabTitleStyle(rawValue: settings.model.tabTitle.rawValue) ?? .automatic
        let facts = tabs.map { tab in
            guard let pane = tab.shell else { return TabFacts(home: NSHomeDirectory(), folder: nil, name: tab.name) }
            var facts = pane.activity.facts(now: now, name: tab.name)
            // A remote shell's own title (`me@host: ~/src`) stays first; the tool's words are its shorter way.
            facts.toolTitles = pane.shownTool(now: now)?.titles(programTitle: facts.programTitle) ?? []
            return facts
        }
        return titleCache.titles(facts, style: style) { StatusText.sanitize($0, limit: $1) }
    }

    func setUpNames() {
        strip.onRename = { [weak self] id, name in self?.rename(id, to: name) }
        strip.onRenameEnd = { [weak self] in
            guard let self, panel.wantShown else { return }
            current?.host.focusCurrentPane()
        }
    }

    func rename(_ id: String, to name: String?) {
        guard let tab = tabs.first(where: { $0.id == id }) else { return }
        let clean = StatusText.sanitize(name, limit: 48)
        tab.name = clean.isEmpty ? nil : clean
        Log.session("tab \(id) named: \(tab.name ?? "-")")
        refreshStrip()
        tab.ordered.forEach(announce)
    }

    /// From the menu. A right click does not give the panel the keyboard, and the field needs it.
    func startRenaming(_ tab: Tab) {
        guard let index = tabs.firstIndex(where: { $0 === tab }) else { return }
        if !agentRun { panel.panel.makeKey() }
        strip.beginRename(at: index)
    }
}

extension TabItem {
    init(_ title: TabTitle, accessory: Accessory, id: String, paneCount: Int) {
        self.init(title.texts[0], accessory: accessory, id: id, paneCount: paneCount)
        shorter = Array(title.texts.dropFirst())
        automatic = title.automatic
        path = title.path
        command = title.command
        tipTitle = title.tipTitle
    }
}
