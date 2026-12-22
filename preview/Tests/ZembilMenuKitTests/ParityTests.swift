import AccountViewKit
import AppKit
import LocaleKit
import NotchKit
import Testing
@testable import ZembilMenuKit

private let words = ZembilClassicMenu.Words(showPanel: "Show Panel", hidePanel: "Hide Panel", settings: "Settings…", agents: "Show Agents", tour: "Zembil Tour",
                                            about: "About Zembil", quit: "Quit Zembil")

/// Nothing of the menu that was there before the panel is lost: every choice it offered is one the panel offers too, and
/// the menu itself is still a right click away.
@Suite("Zembil menu: inventory parity", .serialized)
@MainActor
struct ParityTests {
    /// What the island showed in the old menu: two panes of tab 1 (one waits, one runs), a failed pane of tab 3, and the
    /// accounts' word after a switch, which is no tab's.
    private var island: [NotchItem] {
        [NotchItem(tab: "2", name: "api", state: .waiting, text: "Allow?", progress: nil, seq: 4),
         NotchItem(tab: "1", name: "api", state: .busy, text: "", progress: 0.3, seq: 3),
         NotchItem(tab: "6", name: "web", state: .failed, text: "exit 1", progress: nil, seq: 2),
         NotchItem(tab: "accounts", name: "Claude accounts", state: .done, text: "", progress: nil, seq: 1, headline: "Switched to Work")]
    }

    @Test func everyChoiceOfTheClassicMenuIsInThePanel() {
        for problem in [nil, "F2 couldn’t be registered (error -9878); choose another shortcut…"] as [String?] {
            for shown in [false, true] {
                let menu = ZembilClassicMenu.make(items: island, panelShown: shown, hotKeyLabel: "F2", hotKeyProblem: problem, words: words) { _ in }
                let old = ZembilClassicMenu.actions(menu)
                let panel = ZembilMenuState(version: "0.2", hotKeyLabel: "F2", hotKeyProblem: problem, panelShown: shown,
                                            rows: ZembilMenuRow.rows(tabs: tabs(3), island: island))
                let offered = Set(panel.actions)
                for action in old {
                    if case let .open(_, pane?) = action {
                        // A pane's item: one row of the panel goes to that very pane (the app opens a pane by its id,
                        // `AppController.perform`), the tab's own row or the pane's row under it.
                        #expect(offered.contains { if case .open(_, pane) = $0 { true } else { false } }, "\(action): no row of the panel opens pane \(pane)")
                    } else {
                        #expect(offered.contains(action), "\(action) is not in the panel")
                    }
                }
                // The eight kinds of the old menu (with a problem of the key) and what the panel adds.
                if problem != nil { #expect(Set(old.filter { if case .open = $0 { false } else { true } }) == [.toggle, .settings, .agents, .hotKey, .tour, .about, .quit]) }
                #expect(offered.isSuperset(of: [.toggle, .newTab, .settings, .agents, .about, .tour, .quit]))
                #expect(offered.contains(.hotKey) == (problem != nil))
            }
        }
    }

    /// A tab named after an agent's topic: the row shows the mark and the topic, VoiceOver says the agent too.
    @Test func aTopicsRowSaysWhoWorksOnIt() throws {
        let tab = ZembilMenuTabSource(id: "t1", title: "Fix login", agent: "Claude Code", panes: ["1"], tool: .claude)
        let row = try #require(ZembilMenuRow.rows(tabs: [tab], island: []).first)
        #expect(row.title == "Fix login" && row.agent == "Claude Code" && row.tool == .claude)
        let view = TabRowView(row: row, look: PanelLook(theme: .dark, motion: true))
        #expect(view.title.stringValue == "Fix login" && view.accessibilityLabel() == "Claude Code · Fix login")
        // Cut at its end like the tab, other titles in the middle.
        #expect(view.title.lineBreakMode == .byTruncatingTail)
        let folder = ZembilMenuTabSource(id: "t1", title: "web", panes: ["1"])
        view.apply(try #require(ZembilMenuRow.rows(tabs: [folder], island: []).first), animated: false)
        #expect(view.title.lineBreakMode == .byTruncatingMiddle && view.accessibilityLabel() == "web")
    }

    /// A split with a failed build beside a waiting agent: the tab's row opens the agent's pane (the most urgent), and the
    /// build's pane has its own row under it, with the island's words.
    @Test func everyActivePaneOfATabHasItsWayIn() throws {
        let tab = ZembilMenuTabSource(id: "t1", title: "api", panes: ["1", "2", "3"], state: .waiting, statePane: "2", tool: .claude)
        let island = [NotchItem(tab: "2", name: "api", state: .waiting, text: "Allow?", progress: nil, seq: 4),
                      NotchItem(tab: "1", name: "build", state: .failed, text: "exit 1", progress: nil, seq: 3),
                      NotchItem(tab: "3", name: "watch", state: .busy, text: "", progress: 0.3, seq: 2, status: "12 files")]
        let rows = ZembilMenuRow.rows(tabs: [tab], island: island)
        #expect(rows.map(\.id) == ["t1", "t1/1", "t1/3"])
        #expect(rows.map(\.action) == [.open(row: "t1", pane: "2"), .open(row: "t1/1", pane: "1"), .open(row: "t1/3", pane: "3")])
        #expect(rows.map(\.parent) == [nil, "t1", "t1"])
        #expect(rows.filter(\.isTab).count == 1, "the count says tabs, not panes")
        // The words: the tab's state, the island's detail, the tool's own words.
        #expect(rows.map(\.words) == ["waiting for you", "exit 1", "12 files"])
        #expect(rows[0].detail == "Allow?" && rows[1].state == .failed)
        // In the panel: a click on the pane's row opens that pane; the tab's row reads the island's detail too.
        let rig = Rig(ZembilMenuState(version: "0.2", hotKeyLabel: "F2", panelShown: false, rows: rows))
        rig.clickItem()
        let view = rig.controller.view
        #expect(view.item(.open(row: "t1", pane: "2"))?.accessibilityValue() as? String == "waiting for you, Allow?")
        view.layoutSubtreeIfNeeded()
        let pane = try #require(view.rowView("t1/1"))
        #expect(pane.frame.height == TabRowView.paneHeight)
        #expect(pane.mark.frame.minX > (view.rowView("t1")?.mark.frame.minX ?? 0), "the pane's row is indented")
        pane.mouseDown(with: press())
        pane.mouseUp(with: press(.leftMouseUp, in: pane.window, at: pane.convert(NSPoint(x: 40, y: 10), to: nil)))
        #expect(rig.chosen == [.open(row: "t1/1", pane: "1")])
        #expect(view.describe().contains("  ↳ build — exit 1"))
    }

    /// A quiet pane is not listed (it needs nothing), and the tab's own pane is not listed twice.
    @Test func quietPanesAndTheTabsOwnPaneHaveNoRow() {
        let tab = ZembilMenuTabSource(id: "t1", title: "api", panes: ["1", "2"], state: .done, statePane: "2")
        let island = [NotchItem(tab: "2", name: "api", state: .done, text: "", progress: nil, seq: 2),
                      NotchItem(tab: "1", name: "zsh", state: .idle, text: "", progress: nil, seq: 1)]
        #expect(ZembilMenuRow.rows(tabs: [tab], island: island).map(\.id) == ["t1"])
    }

    @Test func theAccountsWordIsARowOfItsOwn() {
        let rows = ZembilMenuRow.rows(tabs: tabs(3), island: island)
        let accounts = rows.first { $0.id == "accounts" }
        #expect(accounts?.isTab == false)
        #expect(accounts?.action == .open(row: "accounts", pane: "accounts"))
        #expect(accounts?.words == "Switched to Work")
        #expect(rows.filter(\.isTab).map(\.id) == ["t1", "t2", "t3"])
    }

    @Test func theClassicMenuIsTheOldMenu() {
        var chosen: [ZembilMenuAction] = []
        let menu = ZembilClassicMenu.make(items: island, panelShown: false, hotKeyLabel: "F2", hotKeyProblem: nil, words: words) { chosen.append($0) }
        #expect(menu.items.map { $0.isSeparatorItem ? "—" : $0.title } == [
            "Agent needs approval · api: Allow?", "Running · api", "Command failed · web: exit 1", "Switched to Work · Claude accounts", "—",
            "Show Panel  (F2)", "Settings…", "Show Agents  (⇧⌘A)", "Zembil Tour", "About Zembil", "—", "Quit Zembil",
        ])
        #expect(ZembilClassicMenu.choose(.open(row: "2", pane: "2"), in: menu))
        #expect(ZembilClassicMenu.choose(.quit, in: menu))
        #expect(chosen == [.open(row: "2", pane: "2"), .quit])
    }
}

/// A click on a tab's row shows Zembil on that tab, on the pane its state is about.
@Suite("Zembil menu: tab rows", .serialized)
@MainActor
struct RoutingTests {
    @Test func aRowOpensItsTabOnThePaneThatMatters() throws {
        let rig = Rig(state(tabs: 6))
        rig.clickItem()
        let view = rig.controller.view
        let row = try #require(view.rowView("t2"))
        row.mouseDown(with: press())
        row.mouseUp(with: press(.leftMouseUp, in: row.window, at: row.convert(NSPoint(x: 20, y: 10), to: nil)))
        #expect(rig.chosen == [.open(row: "t2", pane: "4")])
        #expect(!rig.controller.isOpen)
        // A quiet tab has no pane to go to: its tab shows as it was left.
        #expect(view.rowView("t6")?.action == .open(row: "t6", pane: nil))
    }

    @Test func aPressThatLeavesTheRowChoosesNothing() throws {
        let rig = Rig(state(tabs: 3))
        rig.clickItem()
        let row = try #require(rig.controller.view.rowView("t1"))
        row.mouseDown(with: press())
        row.mouseUp(with: press(.leftMouseUp, in: row.window, at: row.convert(NSPoint(x: -50, y: -50), to: nil)))
        #expect(rig.chosen.isEmpty && rig.controller.isOpen)
    }

    @Test func rowsSayTheirState() {
        let rows = ZembilMenuRow.rows(tabs: tabs(6), island: [])
        #expect(rows.map(\.words) == ["waiting for you", "running", "finished", "failed", LocaleFormat.percent(0.42), nil])
        #expect(rows.map(\.tool) == [.claude, .package, .branch, .tests, .container, nil])
        #expect(rows.map(\.isCurrent) == [true, false, false, false, false, false])
        // The tool's own words win over the state's.
        var source = tabs(1)
        source[0].words = "214 passed"
        #expect(ZembilMenuRow.rows(tabs: source, island: []).first?.words == "214 passed")
    }

    @Test func twelveTabsScrollInsideEightRows() {
        let rig = Rig(state(tabs: 12))
        rig.clickItem()
        let view = rig.controller.view
        view.layoutSubtreeIfNeeded()
        #expect(view.list.frame.height == CGFloat(ZembilMenuView.visibleRows) * TabRowView.height)
        // The list's edge fades where it goes on.
        #expect(!view.fades.above && view.fades.below)
        // The keys reach the last tab and the list follows.
        for _ in 0 ..< 14 { view.keyDown(with: key(125)) }
        #expect(view.focusedForTesting == .open(row: "t12", pane: nil))
        #expect(view.list.contentView.bounds.minY > 0)
        #expect(view.fades.above && !view.fades.below, "scrolled to the end: \(view.fades)")
        // A list that shows whole fades nowhere.
        let few = Rig(state(tabs: 3))
        few.clickItem()
        few.controller.view.layoutSubtreeIfNeeded()
        #expect(!few.controller.view.fades.above && !few.controller.view.fades.below)
    }
}
