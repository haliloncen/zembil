import AccountViewKit
import AppKit
import Testing
@testable import ZembilMenuKit

/// A responder at the end of the chain that counts the keys that reach it (a beep, in the app).
@MainActor
private final class KeyCounter: NSResponder {
    var keys: [UInt16] = []
    override func keyDown(with event: NSEvent) { keys.append(event.keyCode) }
}

@Suite("Zembil menu: polish", .serialized)
@MainActor
struct PolishTests {
    /// Letters typed in the panel are swallowed quietly, as in a menu; Esc and ⌘ keys the panel does not use go on.
    @Test func unusedKeysAreSwallowedQuietly() {
        let view = ZembilMenuView(state: state(), look: PanelLook(theme: .dark, motion: true))
        let counter = KeyCounter()
        view.nextResponder = counter
        view.keyDown(with: key(0, "a"))
        view.keyDown(with: key(122, "\u{F704}"))
        #expect(counter.keys.isEmpty)
        view.keyDown(with: key(53, "\u{1b}"))
        view.keyDown(with: key(7, "x", flags: .command))
        #expect(counter.keys == [53, 7])
    }

    /// With 12 tabs the list's bottom edge fades while rows lie below it, its top edge once rows are scrolled away above.
    @Test func theListFadesWhereItGoesOn() {
        let rig = Rig(state(tabs: 12))
        rig.clickItem()
        let view = rig.controller.view
        view.layoutSubtreeIfNeeded()
        #expect(view.fades.above == false && view.fades.below == true)
        for _ in 0 ..< 16 { view.keyDown(with: key(125)) }
        #expect(view.fades.above == true && view.fades.below == false, "scrolled to the end: \(view.fades)")
        let few = Rig(state(tabs: 3))
        few.clickItem()
        few.controller.view.layoutSubtreeIfNeeded()
        #expect(few.controller.view.fades.above == false && few.controller.view.fades.below == false)
    }

    /// With a problem of the key the hint makes room for the warning, and the name sits level with the bat.
    @Test func theHeaderStaysBalancedWithoutTheHint() {
        for problem in [nil, "F2 couldn’t be registered (error -9878); choose another shortcut…"] as [String?] {
            let view = ZembilMenuView(state: state(problem: problem), look: PanelLook(theme: .dark, motion: true))
            view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
            view.layoutSubtreeIfNeeded()
            if problem == nil {
                #expect(view.name.frame.midY < view.bat.frame.midY, "with the hint the name sits above it")
            } else {
                #expect(abs(view.name.frame.midY - view.bat.frame.midY) <= 1, "name \(view.name.frame) bat \(view.bat.frame)")
            }
        }
    }

    /// Without a global key (none set) the header says nothing about one, and the classic menu shows no empty key cap.
    @Test func withoutAGlobalKeyNoHint() {
        let none = ZembilMenuState(version: "0.2", hotKeyLabel: "", panelShown: false, rows: [])
        let view = ZembilMenuView(state: none, look: PanelLook(theme: .dark, motion: true))
        view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        #expect(view.describe().hasPrefix("header: Zembil 0.2\n"), "\(view.describe())")
        #expect(abs(view.name.frame.midY - view.bat.frame.midY) <= 1)
        let words = ZembilClassicMenu.Words(showPanel: "Show Panel", hidePanel: "Hide Panel", settings: "S", agents: "A", tour: "T", about: "B", quit: "Q")
        let menu = ZembilClassicMenu.make(items: [], panelShown: false, hotKeyLabel: "", hotKeyProblem: nil, words: words) { _ in }
        #expect(menu.items.first?.title == "Show Panel")
    }

    @Test func showAndHideHaveTheirOwnSymbols() {
        let view = ZembilMenuView(state: state(shown: false), look: PanelLook(theme: .dark, motion: true))
        let show = view.primary.symbol
        view.apply(state(shown: true), animated: false)
        #expect(!show.isEmpty && view.primary.symbol != show)
        #expect(NSImage(systemSymbolName: view.primary.symbol, accessibilityDescription: nil) != nil)
    }

    /// VoiceOver says the tiles' shortcuts too (they were tooltips only).
    @Test func tilesSayTheirShortcuts() {
        let view = ZembilMenuView(state: state(), look: PanelLook(theme: .dark, motion: true))
        #expect(view.tiles.map { $0.accessibilityHelp() ?? "" } == ["⌘T", "⌘,", "⇧⌘A"])
    }

    @Test func theCornerIsTheAccountsPanels() {
        #expect(PanelLook.radius == PanelGlassView().radius)
    }
}
