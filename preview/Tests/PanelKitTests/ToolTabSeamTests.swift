import AppKit
import ResourceKit
import Testing
import ToolKit
@testable import PanelKit

/// Where the tools lane's mark (`TabItem.tool`, `TabCell.toolMark`) meets the titles lane's name field and the resources
/// lane's gauge in one tab. The window is never shown.
/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.language("tr")) struct ToolTabSeamTests {
    @MainActor final class Rig {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        var strip: TabStripView { chrome.tabStrip }

        /// Four tabs of 212 pt; tab 1 is chosen and carries `item`, every tab a light load.
        init(_ item: TabItem) {
            window.isReleasedWhenClosed = false
            window.contentView = chrome
            chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
            chrome.layoutSubtreeIfNeeded()
            strip.onRename = { _, _ in }
            chrome.resources = { id in
                TabResources(title: id, openSeconds: 100, use: TabUse(total: ResourceUse(cpu: 0.4, memory: 1 << 30, processes: 2, top: [])))
            }
            var items = (0 ..< 4).map { TabItem("sekme \($0)", id: "t\($0)") }
            items[1] = item
            strip.update(items, selected: 1) // a light load shows its gauge on the chosen tab
            strip.show(loads: Dictionary(uniqueKeysWithValues: (0 ..< 4).map { ("t\($0)", TabLoad(level: 0.3, spoken: "CPU yüzde 40")) }))
            chrome.layoutSubtreeIfNeeded()
        }

        var state: [String: Any] { chrome.debugState["strip"] as? [String: Any] ?? [:] }
        var shown: [String] { state["shown"] as? [String] ?? [] }
        var gauges: [String] { state["gauges"] as? [String] ?? [] }
        var marks: [String] { state["marks"] as? [String] ?? [] }
    }

    private static func tool(_ title: String, _ mark: ToolMark?) -> TabItem {
        var item = TabItem(title, id: "t1")
        item.tool = mark
        return item
    }

    /// The mark takes the prompt's place, not the title's: the same title is shown with the gauge beside it, with or without.
    @Test func theMarkLeavesTheTitleAndTheGaugeTheirRoom() {
        let title = "Claude Code · Fix the login form"
        let marked = Rig(Self.tool(title, .claude)), plain = Rig(Self.tool(title, nil))
        #expect(marked.marks == ["-", "claude", "-", "-"] && plain.marks == ["-", "-", "-", "-"])
        #expect(marked.gauges[1] == "0.3" && plain.gauges[1] == "0.3", "\(marked.gauges) \(plain.gauges) \(marked.state["tabWidth"] ?? "-")")
        #expect(marked.shown[1] == plain.shown[1])
    }

    /// Naming the tab: only the icon stays, and the icon is the tool's mark; the gauge gives way to the field (also for
    /// VoiceOver) and comes back after, with the mark still there.
    @Test func whileNamedTheMarkStaysAndTheGaugeGivesWay() {
        let r = Rig(Self.tool("Claude Code", .claude))
        r.strip.beginRename(at: 1)
        #expect(r.strip.isRenaming)
        #expect(r.marks[1] == "claude" && r.gauges[1] == "-")
        let during = r.strip.accessibilityChildren() ?? []
        #expect(during.contains { ($0 as? NSTextField)?.accessibilityLabel() == "Sekmenin adı" })
        #expect(during.compactMap { $0 as? GaugeElement }.count == 3)
        r.strip.endRename(keep: false)
        #expect(r.marks[1] == "claude" && r.gauges[1] == "0.3")
    }

    /// A busy ring wins over the mark; when the run ends the mark comes back in the same place.
    @Test func aRingWinsAndTheMarkComesBack() {
        let r = Rig(Self.tool("pnpm test", .tests))
        var busy = Self.tool("pnpm test", .tests)
        busy.accessory = .progress(0.4)
        r.strip.update([TabItem("sekme 0", id: "t0"), busy, TabItem("sekme 2", id: "t2"), TabItem("sekme 3", id: "t3")], selected: 1)
        #expect(r.marks[1] == "-")
        r.strip.update([TabItem("sekme 0", id: "t0"), Self.tool("pnpm test", .tests), TabItem("sekme 2", id: "t2"), TabItem("sekme 3", id: "t3")], selected: 1)
        #expect(r.marks[1] == "tests" && r.gauges[1] == "0.3", "\(r.marks) \(r.gauges)")
    }
}
