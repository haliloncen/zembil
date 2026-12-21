import AppKit
@testable import PanelKit
import ResourceKit
import Testing
import ToolKit

/// The tool's mark in the tab and in the resource card (`ToolKit`).
@MainActor
@Suite struct ToolTabTests {
    let style = ChromeStyle(dark: true, increaseContrast: false)

    private func cell(_ item: TabItem, width: CGFloat = 200) -> TabCell {
        let cell = TabCell()
        cell.frame = CGRect(x: 0, y: 0, width: width, height: 36)
        cell.restWidth = width
        cell.show(item, look: TabCell.Look(), style: style, animated: false)
        return cell
    }

    @Test func theToolTakesThePromptsPlace() {
        var item = TabItem("Claude Code", id: "a")
        item.tool = .claude
        let c = cell(item)
        #expect(c.showsTool)
        #expect(c.toolMark.opacity == 1 && c.glyph.opacity == 0)
        #expect(c.toolMark.mark == .claude)
    }

    @Test func aRingOrADiscSaysMore() {
        for accessory: TabItem.Accessory in [.progress(0.4), .waiting("bekliyor"), .done, .failed] {
            var item = TabItem("pnpm test", accessory: accessory, id: "a")
            item.tool = .tests
            let c = cell(item)
            #expect(!c.showsTool, "\(accessory)")
            #expect(c.glyph.opacity == 1 && c.toolMark.opacity == 0, "\(accessory)")
        }
        // Unread is a dot beside the title, not a state of the icon.
        var unread = TabItem("htop", accessory: .unread, id: "a")
        unread.tool = .pulse
        #expect(cell(unread).showsTool)
    }

    @Test func withoutAToolThePromptComesBack() {
        var item = TabItem("nvim · notes.md", id: "a")
        item.tool = .pencil
        let c = cell(item)
        #expect(c.showsTool)
        c.show(TabItem("web", id: "a"), look: TabCell.Look(), style: style, animated: false)
        #expect(!c.showsTool && c.glyph.opacity == 1 && c.toolMark.opacity == 0)
    }

    /// An agent's topic alone names its tab: as much as fits and an ellipsis, measured in the heavier weight, the same words
    /// at rest, under the pointer and chosen. VoiceOver has the agent and all of the topic.
    @Test(arguments: [TabStripLayout.minTab, TabStripLayout.maxTab])
    func aTopicIsCutAtItsEnd(width: CGFloat) {
        let topic = "Move the whole settings page to SwiftUI."
        var item = TabItem(topic, id: "a")
        (item.tool, item.agent) = (.claude, "Claude Code")
        let c = cell(item, width: width), shown = c.shownTitle, font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        func room(_ text: String) -> CGFloat { ceil((text as NSString).size(withAttributes: [.font: font]).width) + 1 }
        #expect(shown.hasSuffix("…") && topic.hasPrefix(shown.dropLast()) && room(shown) <= c.titleRoom && room(shown) <= c.restRoom)
        // One more letter would not fit.
        #expect(room(topic.prefix(shown.count + 1) + "…") > c.restRoom, "\(shown)")
        for look in [TabCell.Look(selected: true), TabCell.Look(hovered: true), TabCell.Look(selected: true, hovered: true)] {
            c.show(item, look: look, style: style, animated: false)
            #expect(c.shownTitle == shown && room(shown) <= c.titleRoom)
        }
        #expect(c.accessibilityLabel() == "Claude Code · " + topic)
        // One that fits stays whole, and without room yet nothing is cut.
        item.title = "Tests"
        #expect(cell(item, width: width).shownTitle == "Tests" && TabTitleFit.cut(topic, room: 0, font: font) == topic)
        // Other long titles fade out as before.
        #expect(cell(TabItem(topic, id: "a"), width: width).shownTitle == topic)
    }

    /// The list of all tabs shows the mark too: a topic does not say which agent works on it.
    @Test func theListSaysWhoWorksOnATopic() {
        var item = TabItem("Fix login", id: "a")
        (item.tool, item.agent) = (.claude, "Claude Code")
        let idle = TabListView.RowView(row: .init(index: 0, item: item), isSelected: false, style: style)
        #expect(idle.toolMark.mark == .claude && idle.glyph.opacity == 0)
        #expect(idle.accessibilityLabel()?.hasPrefix("Claude Code · Fix login") == true)
        item.accessory = .progress(nil)
        let busy = TabListView.RowView(row: .init(index: 0, item: item), isSelected: false, style: style)
        #expect(busy.toolMark.mark == nil && busy.glyph.opacity == 1)
        #expect(TabListView.RowView(row: .init(index: 0, item: TabItem("web")), isSelected: false, style: style).glyph.opacity == 1)
    }

    @Test func aNarrowTabFadesTheToolLikeThePrompt() {
        var item = TabItem("Claude Code", id: "a")
        item.tool = .claude
        #expect(cell(item, width: 12).toolMark.opacity == 0)
    }

    @Test func theCardSaysTheToolBeforeItsAge() {
        var r = TabResources(title: "web", openSeconds: 300, use: TabUse(total: ResourceUse(cpu: 0.1, memory: 1 << 20, processes: 2)))
        let plain = ResourceCardView(r, style: style, room: 600)
        r.tool = .tests
        r.toolWords = "214 passed"
        let card = ResourceCardView(r, style: style, room: 600)
        let label = card.accessibilityLabel() ?? ""
        #expect(label.contains("214 passed"))
        #expect(label.hasSuffix(plain.accessibilityLabel()?.components(separatedBy: ", ").last ?? "-"))
    }
}
