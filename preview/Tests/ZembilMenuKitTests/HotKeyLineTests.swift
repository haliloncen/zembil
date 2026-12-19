import AccountViewKit
import AppKit
import HotKeyKit
import LocaleKit
import NotchKit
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

    @Test(.language("en")) func theProblemOffersUseF2AndChangeShortcut() throws {
        let rig = Rig(problem("F1 is in use by another app", alternative: "F2"))
        rig.clickItem()
        let v = rig.controller.view
        #expect(v.describe().contains("notice: F1 is in use by another app [Use F2 | Change Shortcut…]"), "\(v.describe())")
        #expect(v.state.lines.first == [.hotKeyUseOther, .hotKey])
        #expect(v.press(.hotKeyUseOther))
        #expect(rig.chosen == [.hotKeyUseOther])
    }

    @Test(.language("en")) func changeShortcutChoosesTheShortcutSettings() {
        let rig = Rig(problem("F1 is in use by another app", alternative: "F2"))
        rig.clickItem()
        #expect(rig.controller.view.press(.hotKey))
        #expect(rig.chosen == [.hotKey])
    }

    /// F2 is held elsewhere too, or the move to F1 met another app: only Change Shortcut….
    @Test(.language("en")) func withoutAFreeKeyOnlyChangeShortcut() {
        let v = view(problem("Another app uses F1, so Zembil uses F2", label: "F2"))
        #expect(v.describe().contains("notice: Another app uses F1, so Zembil uses F2 [Change Shortcut…]"), "\(v.describe())")
        #expect(v.state.lines.first == [.hotKey])
        #expect(!v.press(.hotKeyUseOther))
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

    /// No word of the line or its pills is cut in any shipped language, for the longest sentences the app gives.
    @Test func theLineFitsInEveryLanguage() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let lines: [(String, String?)] = [
                    (HotKeyKitStrings.inUse("F1"), "F2"),
                    (HotKeyKitStrings.inUse("⌃⌥Space"), nil),
                    (HotKeyKitStrings.notRegistered("F1", error: -9878), "F2"),
                    (HotKeyNotice.stayed(kept: .f2, wanted: .f1, wasStored: true).sentence, nil),
                ]
                for (line, alternative) in lines {
                    let v = view(problem(line, alternative: alternative))
                    #expect(v.cutTexts().isEmpty, "\(code): \(v.cutTexts())")
                    for pill in v.notice.pills {
                        #expect(pill.frame.maxX <= v.notice.bounds.width - 8, "\(code): \(pill.title.stringValue) leaves the line")
                        #expect(pill.frame.maxY <= v.notice.bounds.height - 6, "\(code): \(pill.title.stringValue) under the line's edge")
                    }
                }
            }
        }
    }

    /// The pills' words are HotKeyKit's, so they say what the island and the settings say, in the shown language.
    @Test(.language("tr")) func thePillsSpeakTheLanguage() {
        let v = view(problem(HotKeyKitStrings.inUse("F1"), alternative: "F2"))
        #expect(v.notice.pills.map(\.title.stringValue) == [HotKeyKitStrings.use("F2"), HotKeyKitStrings.changeShortcut])
        #expect(HotKeyKitStrings.changeShortcut != "Change Shortcut…")
    }
}
