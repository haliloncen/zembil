import AppKit
import Darwin
import EngineKit
import LocaleKit
import PanelKit
import PtyKit
import RestoreKit
import SmartKit
import SplitKit

/// Restoring tabs (docs/v2/tabs.md, "Restoring tabs"): with "Bring back tabs when Zembil opens" on, the tabs, their
/// splits, folders and names, the dashboard where it was and what each shell showed come back at the next launch, with
/// fresh shells. Nothing runs by itself: a pane where Claude Code ran finds `claude --continue` on its command line.
extension AppController {
    // l10n-scan: off (paths, environment names and log lines)
    /// Where an agent run keeps its session; without it, an agent run keeps none.
    static let sessionFolderVariable = "ZEMBIL_SESSION_DIR"

    /// The owner's run: `~/Library/Application Support/Zembil/Session`. An agent run: only where `ZEMBIL_SESSION_DIR`
    /// says (an absolute path), so that nothing of it is left beside the owner's state.
    static func sessionFolder(agentRun: Bool, environment: [String: String] = ProcessInfo.processInfo.environment) -> URL? {
        if agentRun {
            guard let path = environment[sessionFolderVariable], path.hasPrefix("/") else { return nil }
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map(SessionStore.standardFolder(applicationSupport:))
    }
    // l10n-scan: on

    // MARK: - What is kept

    /// The tabs as they are now: shells with their folders and whether Claude Code runs in them, the dashboard where it is,
    /// the ratios, the names the user gave, the focus and the tab on screen.
    var savedLayout: SavedLayout {
        SavedLayout(tabs: tabs.map(Self.saved), selected: selected)
    }

    static func saved(_ tab: Tab) -> SavedTab {
        func pane(_ node: SplitTree.Node) -> SavedPane {
            switch node {
            case let .pane(id):
                guard let shell = tab.panes[id] else { return .dashboard }
                let front = ProgramKind.folder(of: tcgetpgrp(shell.engine.pty.masterFD))
                let folder = Self.folder(reported: shell.engine.workingDirectory, started: shell.engine.launch.workingDirectory, front: front)
                return .shell(SavedShell(folder: folder, claude: shell.runsClaudeCode))
            case let .split(axis, ratio, first, second):
                return .split(axis == .sideBySide ? .sideBySide : .stacked, ratio: ratio, first: pane(first), second: pane(second))
            }
        }
        return SavedTab(name: tab.name, layout: pane(tab.tree.root), focus: tab.tree.panes.firstIndex(of: tab.tree.focused) ?? 0)
    }

    /// Where a shell is: the folder of the program in front of its terminal (a `cd X && cmd` line never comes back to a
    /// prompt to tell its folder before the quit; Claude Code started that way resumes there), else the shell's own word
    /// (OSC 7, else where it started), whose spelling is kept when it is the same folder (a symlinked path, `/tmp`). The
    /// program in front counts only once the shell has said where it is: before its first prompt it is still reading its
    /// files, and what runs in front then (a theme's or a plugin manager's command in its own folder) is not the user's.
    static func folder(reported: String?, started: String, front: String?, resolve: (String) -> String? = realPath) -> String {
        guard let reported else { return started }
        guard let front, front != reported, resolve(reported) != front else { return reported }
        return front
    }

    nonisolated static func realPath(_ path: String) -> String? {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }

    /// Something the session holds may have changed (the strip is redrawn after every such change): written a moment
    /// after the last one, if it differs from what was written.
    func sessionMayHaveChanged() {
        guard !tabs.isEmpty else { return }
        restore.changed(savedLayout)
    }

    func restoreSettingChanged() {
        restore.setOn(settings.model.restoreTabs, layout: savedLayout)
        Log.life("restore: \(settings.model.restoreTabs ? "on" : "off")")
    }

    /// Every orderly quit ends here (⌘Q, Quit in the menus, the update's restart, logout and shutdown), before the shells
    /// close: what each shell shows, and the session after it.
    func saveSessionAtQuit() {
        let started = Date()
        var styled = 0, plain = 0
        restore.quit(savedLayout) { [tabs] tab, index in
            let shells = tabs[tab].ordered
            guard shells.indices.contains(index), let screen = shells[index].engine.takeScreen() else { return nil }
            if screen.styled { styled += 1 } else { plain += 1 }
            return screen.bytes
        }
        // l10n-scan: off
        Log.life("restore: quit took \(Int(Date().timeIntervalSince(started) * 1000)) ms, \(styled) panes with styles, \(plain) plain")
        // l10n-scan: on
    }

    // l10n-scan: off (ctl answers)
    /// `ctl preview session state | text [TAB [PANE]]`: the session as it would be kept, and a pane's text, plain.
    func sessionCommand(_ arg: String) -> String {
        let words = arg.split(separator: " ").map(String.init)
        if words.first == "alert" { return alertForPicture(Array(words.dropFirst())) }
        if words.first == "text" {
            let t = (words.count > 1 ? Int(words[1]) : nil) ?? selected + 1, p = (words.count > 2 ? Int(words[2]) : nil) ?? 1
            guard tabs.indices.contains(t - 1), tabs[t - 1].ordered.indices.contains(p - 1) else { return "session text \(t).\(p): none" }
            return "session text \(t).\(p)\n" + (tabs[t - 1].ordered[p - 1].engine.screenText() ?? "-") + "\nsession text end"
        }
        let outputs = restore.store?.outputFiles().map(\.lastPathComponent).sorted() ?? []
        return "session on=\(restore.isOn) folder=\(restore.store?.folder.path ?? "-") launched=\(restore.hasLaunched) writes=\(restore.writes)"
            + " waiting=\(restore.isWaiting) quit=\(restore.hasQuit) outputs=\(outputs) selected=\(selected + 1) tabs="
            + savedLayout.tabs.map { "[\($0.name ?? "-") focus=\($0.focus) \(Self.describe($0.layout))]" }.joined(separator: " ")
    }

    /// `session alert quit|restart [LANG]`, `session alert close`: the warning with its box, for a picture in an agent run.
    /// Ordered in as it is, never modal, never key, taking no clicks, the app not activated; its window number is in the
    /// answer for `screencapture -l`.
    private func alertForPicture(_ words: [String]) -> String {
        pictureAlert?.window.orderOut(nil)
        pictureAlert = nil
        guard agentRun, let kind = words.first, kind == "quit" || kind == "restart" else { return "session alert closed" }
        let alert = LanguageScope.$code.withValue(words.count > 1 ? words[1] : LanguageScope.code) {
            stoppingCommandsAlert(2, restart: kind == "restart")
        }
        alert.layout()
        alert.window.ignoresMouseEvents = true
        alert.window.alphaValue = 1 // clear until a modal run fades it in
        alert.window.center()
        alert.window.orderFrontRegardless()
        alert.window.display()
        pictureAlert = alert
        let r = GlobalCoords.topLeft(alert.window.frame)
        return "session alert window=\(alert.window.windowNumber) alpha=\(alert.window.alphaValue) visible=\(alert.window.isVisible)"
            + " rect=\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(r.height))"
    }

    static func describe(_ pane: SavedPane) -> String {
        switch pane {
        case let .shell(shell): "shell(\(shell.folder)\(shell.claude ? " claude" : ""))"
        case .dashboard: "dashboard"
        case let .split(axis, ratio, first, second): "\(axis.rawValue)(\(String(format: "%.3f", ratio)) \(describe(first)) \(describe(second)))"
        }
    }
    // l10n-scan: on

    // MARK: - The launch

    /// Brings back the tabs of the last session. False when there are none to bring back (the setting off, no file, a
    /// damaged one): the launch opens its usual first tab. Output files are gone afterwards, shown or not.
    func restoreSession() -> Bool {
        restore.log = { Log.life($0) }
        guard let session = restore.launch() else {
            restore.finishRestore(nil)
            return false
        }
        let words = TerminalPreviewStrings.restoredFrom(TerminalPreviewStrings.restoredTime(session.saved))
        let home = NSHomeDirectory()
        // A volume that does not answer holds the launch half a second once, not a minute per pane.
        let folders = RestoredFolder.Checker()
        var selectedTab: Tab?
        for (index, saved) in session.tabs.enumerated() {
            guard let tab = restoredTab(saved, banner: words, home: home, folders: folders) else { continue }
            tabs.append(tab)
            tab.show(animated: false)
            if index == session.selected || selectedTab == nil { selectedTab = tab }
        }
        guard !tabs.isEmpty else {
            restore.finishRestore(nil)
            return false
        }
        select(tabs.firstIndex { $0 === selectedTab } ?? 0)
        // The saved pane has the keyboard before the panel is first shown: otherwise the window gives it to the first
        // pane it finds when it first comes on screen, and the tab's focus follows that.
        current?.host.focusCurrentPane()
        restore.finishRestore(savedLayout)
        Log.life("restore: \(tabs.count) tabs back, tab \(selected + 1) chosen")
        return true
    }

    /// One saved tab with fresh shells; nil when a shell could not start (its output is deleted all the same).
    private func restoredTab(_ saved: SavedTab, banner: String, home: String, folders: RestoredFolder.Checker) -> Tab? {
        var panes: [Pane] = []
        var hasDashboard = false
        func node(_ saved: SavedPane) -> SplitTree.Node? {
            switch saved {
            case let .shell(shell):
                let history = Self.restoredHistory(shell.output.flatMap { restore.takeOutput($0) }, banner: banner)
                guard let pane = makePane(folder: RestoredFolder.nearest(shell.folder, home: home, isFolder: folders.callAsFunction), history: history,
                                          prefill: RestoredCommand.prefill(for: shell)) else { return nil }
                panes.append(pane)
                return .pane(pane.id)
            case .dashboard:
                hasDashboard = true
                return .pane(AgentPane.id)
            case let .split(axis, ratio, first, second):
                let a = node(first), b = node(second)
                guard let a, let b else { return nil }
                return .split(axis == .sideBySide ? .sideBySide : .stacked, ratio: ratio, first: a, second: b)
            }
        }
        let root = node(saved.layout)
        let ids = root.map(\.panes) ?? []
        guard let root, let first = panes.first, let tree = SplitTree(restoring: root, focused: ids.indices.contains(saved.focus) ? ids[saved.focus] : first.id)
        else {
            panes.forEach(end)
            return nil
        }
        let tab = makeTab(first)
        tab.add(Array(panes.dropFirst()))
        if hasDashboard { tab.extras[AgentPane.id] = dashboardForRestore(in: tab) }
        tab.tree = tree
        tab.name = saved.name
        return tab
    }

    /// What a restored pane shows above its new shell: the saved text cleaned again as it is read (a file on disk may hold
    /// anything: a mode, a title, the alternate screen), within the limits, and the dim line under it; nil when nothing
    /// visible is left.
    static func restoredHistory(_ output: Data?, banner: String) -> Data? {
        guard let output else { return nil }
        let kept = SavedOutput.prepare(output)
        return kept.isEmpty ? nil : kept + SavedOutput.banner(banner)
    }

    /// A pane's shell: its folder, and for a restored pane where Claude Code ran, `claude --continue` on the command line
    /// (our zsh integration puts it there, never runs it; without the integration nothing is put).
    static func shellLaunch(folder: String?, prefill: String?, integration: String?) -> ShellLaunch {
        ShellLaunch.loginZsh(workingDirectory: folder, integrationDirectory: integration, prefill: prefill)
    }
}

extension Pane {
    /// Claude Code is the tool at work in it now (`ToolKit`).
    var runsClaudeCode: Bool { tool.current?.tool.id == "claude-code" }
}
