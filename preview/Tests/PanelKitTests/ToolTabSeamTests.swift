import AppKit
import ResourceKit
import Testing
import ToolKit
@testable import PanelKit

/// Where the tools lane's mark (`TabItem.tool`, `TabCell.toolMark`) meets the titles lane's name field and the resources
/// lane's gauge in one tab. The window is never shown.
@MainActor @Suite struct ToolTabSeamTests {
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
    /// While the tab is named the mark stays and the gauge gives way.
    @Test func theMarkLeavesTheTitleAndTheGaugeTheirRoom() {
        let title = "Claude Code · Fix the login form"
        let marked = Rig(Self.tool(title, .claude)), plain = Rig(Self.tool(title, nil))
        #expect(marked.marks == ["-", "claude", "-", "-"] && plain.marks == ["-", "-", "-", "-"])
        #expect(marked.gauges[1] == "0.3" && plain.gauges[1] == "0.3", "\(marked.gauges) \(plain.gauges) \(marked.state["tabWidth"] ?? "-")")
        #expect(marked.shown[1] == plain.shown[1])
        marked.strip.beginRename(at: 1)
        #expect(marked.marks[1] == "claude" && marked.gauges[1] == "-")
        marked.strip.endRename(keep: false)
        #expect(marked.marks[1] == "claude" && marked.gauges[1] == "0.3")
    }
}
