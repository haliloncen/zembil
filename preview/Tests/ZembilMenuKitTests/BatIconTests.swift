import AppKit
import NotchKit
import Testing
@testable import ZembilMenuKit

/// The menu bar item is the app's icon: always the bat (owner, 2026-12-19: "the app's icon turns into a still spinner;
/// the notch has a spinner already, the menu bar icon must not change"). Tabs working, waiting or failing show in the
/// notch or the capsule, never here.
@MainActor
@Suite struct BatIconTests {
    @Test func theItemIsTheBatWhateverTheTabsDo() throws {
        let busy = NotchItem(tab: "t1", name: "Claude Code", state: .busy, text: "Working", progress: 0.4, seq: 1)
        let rig = Rig(state(tabs: 3, island: [busy]))
        let button = try #require(rig.item.button)
        let bat = BrandGlyph.statusItemImage()
        #expect(button.image?.isTemplate == true)
        #expect(button.image?.size == bat.size)
        #expect(button.image?.tiffRepresentation == bat.tiffRepresentation)
        #expect(button.title.isEmpty, "title: \(button.title)")
        #expect(button.imagePosition == .imageOnly, "position: \(button.imagePosition.rawValue)")
        #expect(button.accessibilityLabel() == "Zembil")
    }
}
