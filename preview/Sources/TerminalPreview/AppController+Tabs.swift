import AppKit
import EngineKit
import NotchKit
import PanelKit
import PtyKit
import SessionKit
import SideChannel
import SmartKit
import SplitKit
import ToolKit

/// Tabs, panes, and what is dragged between them.
extension AppController {
    private static let minimumShellSeconds: TimeInterval = 2

    var current: Tab? { tabs.indices.contains(selected) ? tabs[selected] : nil }

    func tab(of pane: PaneID) -> Tab? { tabs.first { $0.panes[pane] != nil } }

    /// The user is looking at this pane.
    func isSeen(_ pane: Pane) -> Bool { panel.wantShown && current?.visible.contains { $0 === pane } == true }

    /// Only the panes one can see render; for the rest libghostty frees its GPU memory.
    func applySurfaceVisibility(panelOnScreen: Bool) {
        for tab in tabs {
            let isCurrent = tab === current
            tab.host.isHidden = !isCurrent
            let visible = isCurrent && panelOnScreen ? Set(tab.visible.map(\.id)) : []
            for pane in tab.ordered where pane.engine.isSurfaceVisible != visible.contains(pane.id) {
                pane.engine.isSurfaceVisible = visible.contains(pane.id)
            }
        }
        updateAgentsVisibility(panelOnScreen: panelOnScreen)
    }

    // MARK: - Opening

    /// A new shell in `folder`. A restored pane (AppController+Restore) gets the text it showed before the quit as
    /// `history`, shown above the new prompt and never read as output, and maybe a command line waiting (`prefill`).
    func makePane(folder: String?, history: Data? = nil, prefill: String? = nil) -> Pane? {
        do {
            let integration = try ZshIntegration.install(in: ZshIntegration.defaultDirectory)
            let launch = Self.shellLaunch(folder: folder, prefill: prefill, integration: integration)
            // Every shell pane gets the smart view; switched off it is exactly today's view (SmartBenchTests).
            let engine = try EngineTab(controller: engineController, launch: launch, makeView: SmartFeature.makeView, history: history)
            let pane = Pane(id: PaneID(String(nextPane)), engine: engine, opened: now)
            nextPane += 1
            smart.attach(engine, paneID: pane.id.raw)
            // Over a pane's handle and close mark the pointer is the split's: no move for the program, no shape of the terminal.
            (engine.view as? SmartTerminalView)?.pointerClaimed = { [weak view = engine.view] point in
                view.map { SplitHostView.claimsPointer(over: $0, atWindowPoint: point) } ?? false
            }
            pane.activity.minimumCommandSeconds = settings.model.notchMinimumSeconds
            paneOpenedForSound(pane.id)
            Self.wirePaste(pane)
            pane.engine.onEvent = { [weak self, weak pane] event in
                guard let self, let pane else { return }
                handle(event, from: pane)
            }
            pane.engine.onCellSizeChange = { [weak self, weak pane] in
                guard let self, let cell = pane?.engine.cellSize else { return }
                takeCellSize(cell)
            }
            pane.engine.onExit = { [weak self, weak pane] code in
                guard let self, let pane else { return }
                Log.life("pane \(pane.id): shell exited (\(code))")
                // A shell that dies at once (an `exit` in .zshrc) keeps its pane: the message stays readable, and
                // replacing the last tab would start the next one right away, without end.
                if now - pane.opened < Self.minimumShellSeconds { return }
                close(pane.id)
            }
            Log.life("pane \(pane.id): shell pid \(pane.engine.pty.pid)")
            return pane
        } catch {
            Log.life("new shell failed: \(error)")
            NSSound.beep()
            return nil
        }
    }

    func makeTab(_ pane: Pane) -> Tab {
        let tab = Tab(id: "t\(nextTab)", pane: pane)
        nextTab += 1
        let host = tab.host
        host.style = splitStyle
        host.cellSize = panel.cellSize
        host.paneTitle = { [weak self, weak tab] id in
            guard let self, let pane = tab?.panes[id] else { return "" }
            return StatusText.sanitize(pane.title(now: now), limit: 48)
        }
        host.onTreeChange = { [weak self, weak tab] tree in
            guard let self, let tab, Set(tree.panes) == tab.paneIDs else { return }
            tab.tree = tree
            tourLayout(tab)
            applySurfaceVisibility(panelOnScreen: isPanelOnScreen)
            markVisibleSeen()
        }
        host.onPaneDrag = { [weak self, weak tab] in if let self, let tab { paneDragged($0, from: tab) } }
        host.onClosePane = { [weak self] id in
            guard let self else { return }
            if id == AgentPane.id { setAgents(open: false) } else { askToClose(pane: id, how: .closeButton) }
        }
        host.isCovered = { [weak self] in self?.shelf.covers(windowPoint: $0) == true }
        content.add(host)
        return tab
    }

    var splitStyle: SplitStyle {
        var style = SplitStyle()
        style.isDark = settings.model.theme.isDark
        style.background = NSColor(hex: settings.model.theme.background)
        style.increaseContrast = panel.sheet.increaseContrast
        return style
    }

    private func takeCellSize(_ cell: CGSize) {
        panel.cellSize = cell
        tabs.forEach { $0.host.cellSize = cell }
    }

    /// Opens in the focused shell's folder (OSC 7), or at home when there is none; or in `folder` ("New Tab Here").
    func newTab(in folder: String? = nil) {
        guard let pane = makePane(folder: folder ?? current?.shell?.folder) else { return }
        insert(makeTab(pane), at: tabs.isEmpty ? 0 : selected + 1)
        tourSaw(.tabOpened)
    }

    /// A new tab in this folder whose shell is given `typing` as if typed (it waits in the terminal until the shell reads it).
    func openTab(folder: String, typing: String) -> PaneID? {
        guard let pane = makePane(folder: folder) else { return nil }
        insert(makeTab(pane), at: tabs.isEmpty ? 0 : selected + 1)
        pane.engine.sendRaw(Array(typing.utf8))
        if !panel.wantShown { panel.show() }
        return pane.id
    }

    private func insert(_ tab: Tab, at index: Int) {
        tabs.insert(tab, at: min(index, tabs.count))
        tab.show(animated: false)
        select(min(index, tabs.count - 1))
    }

    func split(_ edge: PaneEdge) {
        guard let tab = current else { return }
        addPane(to: tab, at: .pane(tab.tree.focused, edge))
    }

    private func addPane(to tab: Tab, at target: DropTarget) {
        guard tab.host.hasRoom(for: target), let pane = makePane(folder: tab.shell?.folder) else { return NSSound.beep() }
        tab.add([pane])
        tab.tree.insert(pane.id, at: target)
        treeChanged(tab)
    }

    /// Shows a tree that was changed here, and everything that hangs on it.
    private func treeChanged(_ tab: Tab, animated: Bool = true) {
        tourLayout(tab)
        tab.show(animated: animated)
        applySurfaceVisibility(panelOnScreen: isPanelOnScreen)
        if tab === current, panel.wantShown { tab.host.focusCurrentPane() }
        markVisibleSeen()
    }

    // MARK: - Moving around

    func select(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        if tabs[index] !== current { cardFollowsTab(to: tabs[index]) }
        selected = index
        let id = tabs[index].id
        recent.removeAll { $0 == id }
        recent.append(id)
        applySurfaceVisibility(panelOnScreen: isPanelOnScreen)
        tourShell()
        if panel.wantShown {
            markVisibleSeen()
            if let view = current?.focused?.engine.view { panel.panel.makeFirstResponder(view) }
        }
        refreshStrip()
    }

    func stepTab(_ step: Int) -> Bool {
        if tabs.count > 1 { select((selected + step + tabs.count) % tabs.count) }
        return true
    }

    func stepPane(_ step: Int) -> Bool {
        guard let tab = current, let at = tab.tree.panes.firstIndex(of: tab.tree.focused) else { return true }
        let panes = tab.tree.panes
        return focus(panes[(at + step + panes.count) % panes.count])
    }

    func focusPane(toward edge: PaneEdge) -> Bool {
        guard let tree = current?.tree, let pane = tree.neighbour(of: tree.focused, toward: edge) else { return true }
        return focus(pane)
    }

    private func focus(_ pane: PaneID) -> Bool { editTree { $0.focus(pane) } }

    /// Changes the arrangement of the tab on screen. Always true: the key was ours, even when nothing changed.
    @discardableResult
    func editTree(_ change: (inout SplitTree) -> Void) -> Bool {
        guard let tab = current else { return true }
        let before = tab.tree
        change(&tab.tree)
        if tab.tree != before { treeChanged(tab) }
        return true
    }

    func moveTab(from: Int, to: Int) {
        guard tabs.indices.contains(from), tabs.indices.contains(to) else { return }
        let chosen = current?.id
        tabs.insert(tabs.remove(at: from), at: to)
        selected = tabs.firstIndex { $0.id == chosen } ?? selected
        refreshStrip()
    }

    // MARK: - Closing

    /// ⌘W: the focused pane, and with the last one the tab. A running command is closed only when asked twice.
    func closePane() {
        if current?.tree.focused == AgentPane.id { return setAgents(open: false) }
        if let pane = current?.focused { askToClose(pane: pane.id, how: .commandW) }
    }

    private func askToClose(pane id: PaneID, how: CloseAgain) {
        guard let pane = tab(of: id)?.panes[id], mayClose([pane], key: "pane \(id)", how: how) else { return }
        settleCard(.closePane, closing: [id]) { [weak self] in self?.close(id) }
    }

    /// The close mark of a tab, or a middle click.
    func askToCloseTab(at index: Int) {
        guard tabs.indices.contains(index), mayClose(tabs[index].ordered, key: tabs[index].id, how: .click) else { return }
        let tab = tabs[index]
        // The card may ask about its edits first; the tab is found again by itself when the answer comes.
        settleCard(.closeTab, closing: Array(tab.panes.keys)) { [weak self] in
            guard let self, let at = tabs.firstIndex(where: { $0 === tab }) else { return }
            closeTab(at: at)
        }
    }

    private func mayClose(_ panes: [Pane], key: String, how: CloseAgain, within seconds: TimeInterval = 4) -> Bool {
        let running = panes.filter(\.activity.isRunning)
        if running.isEmpty || closeAsked.map({ $0.key == key && now - $0.at < seconds }) == true {
            closeAsked = nil
            notice.hide()
            return true
        }
        closeAsked = (key, now)
        let text = running.count == 1 ? TerminalPreviewStrings.running(StatusText.sanitize(running[0].title(now: now), limit: 32), how)
            : TerminalPreviewStrings.running(count: running.count, how)
        notice.show(text, seconds: seconds, in: panel, dark: settings.model.theme.isDark)
        return false
    }

    var runningCount: Int { tabs.flatMap(\.ordered).filter(\.activity.isRunning).count }

    private func close(_ id: PaneID) {
        guard let tab = tab(of: id) else { return }
        // The dashboard alone is no tab: with the last shell the tab goes.
        guard tab.panes.count > 1 else {
            if let index = tabs.firstIndex(where: { $0 === tab }) { closeTab(at: index) }
            return
        }
        tab.tree.remove(id)
        let pane = tab.take(id)
        treeChanged(tab)
        if let pane { end(pane) }
        refreshStrip()
    }

    func end(_ pane: Pane) {
        pane.engine.onExit = nil
        pane.engine.close()
        island.clear(tab: pane.id.raw)
        signInPaneEnded(pane.id)
        paneEnded(pane.id)
        paneEndedForSound(pane.id)
        Log.life("pane \(pane.id): closed")
    }

    func closeTab(at index: Int) {
        guard tabs.indices.contains(index) else { return }
        let tab = remove(at: index)
        tab.panes.values.forEach(end)
        tab.host.removeFromSuperview()
        if tabs.isEmpty {
            // The panel goes away with its last tab; a fresh shell waits for the next time.
            panel.hide()
            newTab()
        } else {
            select(selected)
        }
    }

    enum TabGroup: String { case others, right, left, all }

    func tabs(_ group: TabGroup, around index: Int) -> [Tab] {
        switch group {
        case .others: tabs.enumerated().filter { $0.offset != index }.map(\.element)
        case .right: Array(tabs.dropFirst(index + 1))
        case .left: Array(tabs.prefix(index))
        case .all: tabs
        }
    }

    /// Closes the tabs around `index` (the selected one if nil). Running commands are asked about once, for all of them.
    func closeTabs(_ group: TabGroup, around index: Int? = nil, how: CloseAgain, within seconds: TimeInterval = 5) {
        let index = index ?? selected
        guard tabs.indices.contains(index) else { return }
        let anchor = tabs[index], leaving = tabs(group, around: index)
        guard !leaving.isEmpty else { return NSSound.beep() }
        guard mayClose(leaving.flatMap(\.ordered), key: "\(group.rawValue) \(anchor.id)", how: how, within: seconds) else { return }
        settleCard(.closeTab, closing: leaving.flatMap { Array($0.panes.keys) }) { [weak self] in self?.close(leaving, anchor: anchor) }
    }

    /// The tabs go, after the commands and the card's edits were asked about.
    private func close(_ leaving: [Tab], anchor: Tab) {
        let before = current
        for tab in leaving {
            guard let at = tabs.firstIndex(where: { $0 === tab }) else { continue }
            _ = remove(at: at)
            tab.panes.values.forEach(end)
            tab.host.removeFromSuperview()
        }
        guard !tabs.isEmpty else {
            panel.hide()
            return newTab()
        }
        select(tabs.firstIndex { $0 === before } ?? tabs.firstIndex { $0 === anchor } ?? 0)
    }

    /// Takes a tab out of the list; its shells live on.
    private func remove(at index: Int) -> Tab {
        let tab = tabs.remove(at: index)
        recent.removeAll { $0 == tab.id }
        tour?.forget(tab: tab.id)
        if index < selected || selected == tabs.count { selected = max(0, selected - 1) }
        return tab
    }

    // MARK: - Presets

    /// The tab on screen in this arrangement: its panes fill the cells in order, empty cells get new shells.
    func arrange(_ preset: SplitPreset) {
        guard let tab = current else { return }
        arrange(preset, in: tab, others: tab.tree.panes, focus: tab.tree.focused)
    }

    /// `placed` goes into its cell; `others` must be all the remaining panes of the tab.
    @discardableResult
    private func arrange(_ preset: SplitPreset, in tab: Tab, placed: (node: SplitTree.Node, cell: Int)? = nil, others: [PaneID], focus: PaneID) -> Bool {
        let missing = max(0, preset.cells - (placed == nil ? 0 : 1) - others.count)
        let trial = preset.tree(placed: placed, others: others + (0 ..< missing).map { PaneID("new \($0)") }, focused: focus)
        let folder = tab.shell?.folder
        guard tab.host.hasRoom(for: trial) else { NSSound.beep(); return false }
        var new: [Pane] = []
        for _ in 0 ..< missing {
            guard let pane = makePane(folder: folder) else { new.forEach(end); return false }
            new.append(pane)
        }
        tab.add(new)
        tab.tree = preset.tree(placed: placed, others: others + new.map(\.id), focused: focus)
        treeChanged(tab)
        return true
    }

    private func showShelf() {
        guard let host = current?.host else { return }
        // Below the tab in the hand, above the terminal.
        if shelf.superview == nil { chrome.superview?.addSubview(shelf, positioned: .below, relativeTo: chrome) }
        shelf.appear(over: host)
    }

    /// A tab dropped on a cell of the shelf joins the tab on screen there, with its own splits.
    private func drop(tab id: String, at place: PresetShelfView.Place) {
        guard let goal = current, let index = tabs.firstIndex(where: { $0.id == id }) else {
            strip.completeDragOut(accepted: false)
            return returnFromDrag()
        }
        if goal.id == id {
            // The only tab: it stays, and its focused pane takes the cell.
            strip.completeDragOut(accepted: false)
            draggedTab = nil
            let pane = goal.tree.focused
            arrange(place.preset, in: goal, placed: (.pane(pane), place.cell), others: goal.tree.panes.filter { $0 != pane }, focus: pane)
            return
        }
        let moving = tabs[index], panes = moving.ordered, carried = moving.extras.keys
        goal.add(panes)
        goal.takeExtras(of: moving)
        guard arrange(place.preset, in: goal, placed: (moving.tree.root, place.cell), others: goal.tree.panes, focus: moving.tree.focused) else {
            panes.forEach { goal.take($0.id) }
            for id in carried { moving.extras[id] = goal.extras.removeValue(forKey: id) }
            strip.completeDragOut(accepted: false)
            return returnFromDrag()
        }
        strip.completeDragOut(accepted: true)
        draggedTab = nil
        _ = remove(at: index)
        moving.host.removeFromSuperview()
        select(tabs.firstIndex { $0 === goal } ?? selected)
        treeChanged(goal)
    }

    // MARK: - Dragging

    /// A tab over the content: the content shows the tab it would join. A lone tab stays, and a drop opens a new shell.
    func tabDragged(_ drag: TabDrag) {
        switch drag.phase {
        case .began:
            var cameFrom: String?
            if current?.id == drag.tabID, let other = recent.last(where: { $0 != drag.tabID }), let index = tabs.firstIndex(where: { $0.id == other }) {
                cameFrom = drag.tabID
                select(index)
            }
            draggedTab = (drag.tabID, cameFrom)
            showShelf()
        case .moved:
            shelf.follow(windowPoint: drag.windowPoint)
            let target = current?.host.dropTarget(atWindowPoint: drag.windowPoint)
            current?.host.showDrop(target, label: nil)
        case .ended:
            shelf.follow(windowPoint: drag.windowPoint)
            let place = shelf.place, target = current?.host.dropTarget(atWindowPoint: drag.windowPoint)
            shelf.leave()
            current?.host.showDrop(nil, label: nil)
            if let place { drop(tab: drag.tabID, at: place) } else { drop(tab: drag.tabID, at: target) }
        case .cancelled:
            shelf.leave()
            current?.host.showDrop(nil, label: nil)
            returnFromDrag()
        }
    }

    private func returnFromDrag() {
        if let back = draggedTab?.cameFrom, let index = tabs.firstIndex(where: { $0.id == back }) { select(index) }
        draggedTab = nil
    }

    private func drop(tab id: String, at target: DropTarget?) {
        guard let target, let goal = current, let index = tabs.firstIndex(where: { $0.id == id }) else {
            strip.completeDragOut(accepted: false)
            return returnFromDrag()
        }
        if goal.id == id {
            // The only tab, dropped on itself: it stays, and a new shell opens where it was dropped.
            strip.completeDragOut(accepted: false)
            draggedTab = nil
            return addPane(to: goal, at: target)
        }
        strip.completeDragOut(accepted: true)
        draggedTab = nil
        let moved = remove(at: index)
        goal.add(moved.ordered)
        goal.takeExtras(of: moved)
        goal.tree.insert(moved.tree, at: target)
        goal.show(animated: true)
        moved.host.removeFromSuperview()
        select(tabs.firstIndex { $0 === goal } ?? selected)
        treeChanged(goal)
    }

    /// Where a pane dropped here would become a tab. The empty rest of the row counts as its end.
    private func tabPlace(at point: CGPoint) -> Int? {
        if let index = strip.insertionIndex(atWindowPoint: point) { return index }
        let sheet = panel.sheetRectInWindow, row = PanelMetrics.chromeInset + PanelMetrics.chromeHeight
        return sheet.contains(point) && sheet.maxY - point.y <= row ? tabs.count : nil
    }

    /// A pane over the strip becomes a tab of its own. Inside the tab the host does everything itself.
    private func paneDragged(_ drag: PaneDrag, from tab: Tab) {
        let index = drag.target == nil ? tabPlace(at: drag.windowPoint) : nil
        switch drag.phase {
        case .began: showShelf()
        case .moved:
            shelf.follow(windowPoint: drag.windowPoint)
            strip.showInsertion(at: index)
        case .cancelled:
            shelf.leave()
            strip.showInsertion(at: nil)
        case .ended:
            shelf.follow(windowPoint: drag.windowPoint)
            let place = shelf.place
            shelf.leave()
            strip.showInsertion(at: nil)
            if let place, tab.panes[drag.pane] != nil {
                let others = tab.tree.panes.filter { $0 != drag.pane }
                if arrange(place.preset, in: tab, placed: (.pane(drag.pane), place.cell), others: others, focus: drag.pane) { tab.host.completePaneDrag(accepted: true) }
                return
            }
            // Only a shell becomes a tab, and never the last one: the dashboard alone is no tab. Refused, it flies back.
            guard let index, tab.panes.count > 1, let pane = tab.take(drag.pane) else { return }
            tab.tree.remove(pane.id)
            tab.host.completePaneDrag(accepted: true)
            let new = makeTab(pane)
            new.show(animated: false) // first into its new home, then the old one closes the gap
            tab.show(animated: true)
            insert(new, at: index)
        }
    }

    // MARK: - What panes report

    private func handle(_ event: SideChannelEvent, from pane: Pane) {
        Log.session("pane \(pane.id) event: \(event)")
        pane.activity.handle(event, now: now, visible: isSeen(pane))
        senseTool(event, in: pane)
        if case .semanticPrompt(.commandEnd) = event { signInCommandEnded(in: pane.id) }
        if case .semanticPrompt(.commandStart) = event {
            // The command's name takes over the title only if it is still running after a moment.
            Task { [weak self, weak pane] in
                try? await Task.sleep(for: .seconds(TabActivity.titleDelay + 0.02))
                if let pane { self?.probeTool(pane) }
                self?.refreshStrip()
            }
        }
        announce(pane)
        refreshStrip()
        tourShell()
    }

    func markVisibleSeen() {
        for pane in current?.visible ?? [] where panel.wantShown {
            pane.activity.seen()
            pane.tool.seen()
            announce(pane)
        }
        refreshStrip()
    }

    func announce(_ pane: Pane) {
        let display = pane.display, id = pane.id.raw, own = ownName(of: pane)
        let reading = pane.reading(for: display)
        guard display != pane.announced || display != .quiet && (own != pane.announcedName || reading != pane.announcedTool) else { return }
        pane.announced = display
        pane.announcedName = own
        pane.announcedTool = reading
        Log.session("pane \(id) shows: \(display)")
        let name = own ?? pane.activity.folderName, what = reading?.label ?? pane.activity.workName, seconds = pane.activity.workSeconds(now: now)
        // The tool's mark and words where it is known (`ToolKit`).
        let mark = reading?.mark, status = reading?.agreeing(with: display).stateWords
        func words(_ headline: String?) -> String? { reading?.headline(for: display) ?? headline }
        switch display {
        case .quiet: island.clear(tab: id)
        case let .busy(progress, headline, text):
            island.show(.busy, tab: id, name: name, text: islandText(text, of: pane), progress: progress, headline: words(headline), what: what, elapsed: seconds, mark: mark, status: status)
        case let .waiting(headline, text):
            island.show(.waiting, tab: id, name: name, text: islandText(text, of: pane), headline: words(headline), what: what, elapsed: seconds, mark: mark, status: status)
        case let .done(headline, text):
            island.show(.done, tab: id, name: name, text: reading?.detail(islandText(text, of: pane)) ?? text, headline: words(headline), what: what, elapsed: seconds, mark: mark, status: status)
        case let .failed(headline, text):
            island.show(.failed, tab: id, name: name, text: reading?.detail(islandText(text, of: pane)) ?? text, headline: words(headline), what: what, elapsed: seconds, mark: mark, status: status)
        }
    }

    /// The tabs as the strip shows them.
    var tabItems: [TabItem] {
        zip(tabs, tabTitles).map { tab, title in
            let accessory: TabItem.Accessory = switch tab.display {
            case .waiting: .waiting(TerminalPreviewStrings.tabWaiting)
            case .failed: .failed
            case let .busy(progress, _, _): .progress(progress)
            case .done: .done
            case .quiet: tab.unread ? .unread : .none
            }
            var item = TabItem(title, accessory: accessory, id: tab.id, paneCount: tab.tree.count)
            item.tool = tab.shell?.shownTool(now: now)?.mark
            return item
        }
    }

    func refreshStrip() {
        // Another tab's topic, or the pane that gives the tab its title, can change a name the island shows.
        for pane in tabs.flatMap(\.ordered) where pane.announced != .quiet { announce(pane) }
        strip.update(tabItems, selected: selected)
        watchResources()
        statusMenu.setNeedsUpdate()
        // Every change the session holds redraws the strip: the tabs, their order, names, splits and folders, the tool.
        sessionMayHaveChanged()
    }
}
