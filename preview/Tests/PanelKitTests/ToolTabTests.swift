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
