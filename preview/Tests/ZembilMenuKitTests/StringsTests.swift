import AccountKit
import AccountViewKit
import AppKit
import HotKeyKit
import LocaleKit
import Testing
@testable import ZembilMenuKit

/// No one-line text is cut, in any shipped language: the tiles' and the accounts' words shrink a little before they would be.
@Suite("Zembil menu: fit", .serialized)
@MainActor
struct FitTests {
    /// Every line the panel can show, with its longest words: the header beside the sounds' speaker with the key's hint and
    /// with the key's problem and its pills in its place; an update that waits, by a development build's name; the accounts
    /// row without an active account, with claude-swap at work, at 100 %, and without one limit or both ("no limit").
    @Test func noWordIsCutInAnyLanguage() throws {
        let longVersion = "0.3 (202612181430)"
        for code in AppLanguages.codes {
            try LanguageScope.$code.withValue(code) {
                let panels: [(shown: Bool, problem: String?, alternative: String?, update: ZembilMenuUpdate, accounts: AccountService)] = [
                    (false, nil, nil, updateWords(nil), fakeService(five: 100, week: 100)),
                    (true, HotKeyKitStrings.inUse("F1"), "F2", updateWords(.ready, version: longVersion), fakeService(active: false)),
                    (false, HotKeyKitStrings.inUse("⌃⌥Space"), nil, updateWords(.available, version: longVersion), fakeService(swapTool: true)),
                    (false, HotKeyKitStrings.notRegistered("F1", error: -9878), "F2", updateWords(.ready), fakeService(five: nil, week: 100)),
                    (true, HotKeyNotice.stayed(kept: .f2, wanted: .f1, wasStored: true).sentence, nil, updateWords(.available), fakeService(five: nil, week: nil)),
                ]
                for panel in panels {
                    var s = state(tabs: 3, accounts: ZembilMenuAccounts.make(panel.accounts, now: t0), shown: panel.shown, problem: panel.problem)
                    s.hotKeyAlternative = panel.alternative
                    s.update = panel.update
                    s.soundsOn = true
                    let view = ZembilMenuView(state: s, look: PanelLook(theme: .dark, motion: true))
                    view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
                    view.layoutSubtreeIfNeeded()
                    #expect(view.cutTexts().isEmpty, "\(code): \(view.cutTexts())")
                    for tile in view.tiles { #expect(tile.title.font!.pointSize >= 9.5, "\(code): \(tile.title.stringValue) at \(tile.title.font!.pointSize) pt") }
                    let usage = try #require(view.accountsRow?.usage)
                    #expect(usage.font!.pointSize >= 9.5, "\(code): \(usage.stringValue) at \(usage.font!.pointSize) pt")
                    if panel.problem != nil {
                        for pill in view.notice.pills {
                            #expect(pill.frame.maxX <= view.notice.bounds.width - 8, "\(code): \(pill.title.stringValue) leaves the line")
                            #expect(pill.frame.maxY <= view.notice.bounds.height - 6, "\(code): \(pill.title.stringValue) under the line's edge")
                        }
                    }
                    if !view.update.isHidden {
                        #expect(view.update.pill.frame.maxX <= view.update.bounds.width + 0.5 && view.update.pill.frame.maxY <= view.update.bounds.height + 0.5,
                                "\(code): the update's pill lies inside its row")
                    }
                }
            }
        }
    }

    @Test func theHeightFitsALaptopScreen() {
        let accounts = ZembilMenuAccounts(name: "Work", fiveHour: 64, weekly: 41, usage: "x", spoken: "")
        let view = ZembilMenuView(state: state(tabs: 40, accounts: accounts, problem: "F2 couldn’t be registered (error -9878); choose another shortcut…"),
                                  look: PanelLook(theme: .dark, motion: true))
        #expect(view.preferredHeight() < 700)
    }
}
