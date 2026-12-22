import AccountViewKit
import AppKit
import Testing
@testable import ZembilMenuKit

/// The global key in Zembil's panel (pack9, feat/v2-hotkey-f1's merge notes): the hint names the key the app shows (none
/// while it is not wholly ours), and the problem's line offers the same ways out as the island and the settings:
/// "Use F2" while F2 is free, and "Change Shortcut…".
@Suite("Zembil menu: the global key's line", .serialized)
@MainActor
struct HotKeyLineTests {
    private func view(_ state: ZembilMenuState) -> ZembilMenuView {
        let view = ZembilMenuView(state: state, look: PanelLook(theme: .dark, motion: true))
        view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        return view
    }

    private func problem(_ line: String?, label: String = "", alternative: String? = nil) -> ZembilMenuState {
        ZembilMenuState(version: "0.2", hotKeyLabel: label, hotKeyProblem: line, hotKeyAlternative: alternative, panelShown: false,
                        rows: ZembilMenuRow.rows(tabs: tabs(2), island: []))
    }

    /// The hint says the key it is given, never a written F1 or F2.
    @Test(.language("en")) func theHintSaysTheKeyItIsGiven() {
        for key in ["F1", "F5", "⌃⌥Space"] {
            let v = view(problem(nil, label: key))
            #expect(v.describe().hasPrefix("header: Zembil 0.2 · \(key) shows and hides\n"), "\(v.describe())")
        }
        // A key another app holds too: the app gives no label, so the hint goes and the line says it.
        let shared = view(problem("F1 is in use by another app", label: "", alternative: "F2"))
        #expect(!shared.describe().contains("shows and hides"))
    }

    /// Without a global key (none set) the header says nothing about one, the name sits level with the bat, and the classic
    /// menu shows no empty key cap.
    @Test func withoutAGlobalKeyNoHint() {
        let v = view(ZembilMenuState(version: "0.2", hotKeyLabel: "", panelShown: false, rows: []))
        #expect(v.describe().hasPrefix("header: Zembil 0.2\n"), "\(v.describe())")
        #expect(abs(v.name.frame.midY - v.bat.frame.midY) <= 1)
        let words = ZembilClassicMenu.Words(showPanel: "Show Panel", hidePanel: "Hide Panel", settings: "S", agents: "A", tour: "T", about: "B", quit: "Q")
        let menu = ZembilClassicMenu.make(items: [], panelShown: false, hotKeyLabel: "", hotKeyProblem: nil, words: words) { _ in }
        #expect(menu.items.first?.title == "Show Panel")
    }

    @Test(.language("en")) func theProblemOffersUseF2AndChangeShortcut() throws {
        let rig = Rig(problem("F1 is in use by another app", alternative: "F2"))
        rig.clickItem()
        let v = rig.controller.view
        #expect(v.describe().contains("notice: F1 is in use by another app [Use F2 | Change Shortcut…]"), "\(v.describe())")
        #expect(v.state.lines.first == [.hotKeyUseOther, .hotKey])
        #expect(v.press(.hotKeyUseOther))
        #expect(rig.chosen == [.hotKeyUseOther])
    }

    /// F2 is held elsewhere too, or the move to F1 met another app: only Change Shortcut….
    @Test(.language("en")) func withoutAFreeKeyOnlyChangeShortcut() {
        let v = view(problem("Another app uses F1, so Zembil uses F2", label: "F2"))
        #expect(v.describe().contains("notice: Another app uses F1, so Zembil uses F2 [Change Shortcut…]"), "\(v.describe())")
        #expect(v.state.lines.first == [.hotKey])
        #expect(!v.press(.hotKeyUseOther))
        // The line takes the hint's place, also with a key to name; the name sits level with the bat then.
        #expect(!v.describe().contains("shows and hides"))
        #expect(abs(v.name.frame.midY - v.bat.frame.midY) <= 1)
    }

    /// ← → walk the two pills, Return chooses: as everything else in the panel.
    @Test(.language("en")) func theKeysReachBothPills() throws {
        let rig = Rig(problem("F1 is in use by another app", alternative: "F2"))
        rig.clickItem()
        let v = rig.controller.view
        func key(_ code: UInt16) {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                         characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code)!
            v.handleKey(event)
        }
        key(125) // ↓: the first line
        #expect(v.focusedForTesting == .hotKeyUseOther)
        key(124) // →
        #expect(v.focusedForTesting == .hotKey)
        key(36) // Return
        #expect(rig.chosen == [.hotKey])
    }
}
