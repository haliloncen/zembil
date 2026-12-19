import AccountKit
import AccountViewKit
import AppKit
import LocaleKit
import Testing
@testable import ZembilMenuKit

@Suite("Zembil menu: words in Turkish", .language("tr"))
@MainActor
struct TurkishTests {
    @Test func theWordsAreTurkish() {
        #expect(ZembilMenuStrings.show == "Zembil’i aç")
        #expect(ZembilMenuStrings.hide == "Zembil’i gizle")
        #expect(ZembilMenuStrings.hotKeyHint("F2") == "F2 ile açılır ve gizlenir")
        #expect(ZembilMenuStrings.tabs == "Sekmeler")
        #expect(ZembilMenuStrings.waitingForYou == "seni bekliyor")
        #expect(ZembilMenuStrings.quitSpoken == "Zembil’den Çık")
        #expect(ZembilMenuTabState.busy(progress: 0.42).words == "%42")
    }
}

@Suite("Zembil menu: words in English", .language("en"))
@MainActor
struct EnglishTests {
    @Test func theWordsAreEnglish() {
        #expect(ZembilMenuStrings.show == "Show Zembil")
        #expect(ZembilMenuStrings.hotKeyHint("F2") == "F2 shows and hides")
        #expect(ZembilMenuStrings.spokenHeader("0.2") == "Zembil, version 0.2")
        #expect(ZembilMenuTabState.busy(progress: nil).words == "running")
    }
}

/// No one-line text is cut, in any shipped language: the tiles' words shrink a little before they would be.
@Suite("Zembil menu: fit", .serialized)
@MainActor
struct FitTests {
    @Test func noWordIsCutInAnyLanguage() {
        let accounts = ZembilMenuAccounts(name: "Work", fiveHour: 64, weekly: 41, usage: "5 h 64% · week 41%", spoken: "")
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for shown in [false, true] {
                    let view = ZembilMenuView(state: state(tabs: 3, accounts: accounts, shown: shown), look: PanelLook(theme: .dark, motion: true))
                    view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
                    view.layoutSubtreeIfNeeded()
                    #expect(view.cutTexts().isEmpty, "\(code): \(view.cutTexts())")
                    for tile in view.tiles { #expect(tile.title.font!.pointSize >= 9.5, "\(code): \(tile.title.stringValue) at \(tile.title.font!.pointSize) pt") }
                }
            }
        }
    }

    /// The accounts row's longest lines: no saved account is active, claude-swap at work, both windows at 100 %, and an
    /// account without one limit or without either ("no limit" in place of a figure, pack8 integration).
    @Test func theAccountsRowFitsInEveryLanguage() throws {
        for code in AppLanguages.codes {
            try LanguageScope.$code.withValue(code) {
                let rows = [try #require(ZembilMenuAccounts.make(fakeService(active: false), now: t0)),
                            try #require(ZembilMenuAccounts.make(fakeService(swapTool: true), now: t0)),
                            try #require(ZembilMenuAccounts.make(fakeService(five: 100, week: 100), now: t0)),
                            try #require(ZembilMenuAccounts.make(fakeService(five: nil, week: 100), now: t0)),
                            try #require(ZembilMenuAccounts.make(fakeService(five: nil, week: nil), now: t0))]
                for accounts in rows {
                    let view = ZembilMenuView(state: state(tabs: 1, accounts: accounts), look: PanelLook(theme: .dark, motion: true))
                    view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
                    view.layoutSubtreeIfNeeded()
                    #expect(view.cutTexts().isEmpty, "\(code): \(view.cutTexts())")
                    let font = try #require(view.accountsRow?.usage.font)
                    #expect(font.pointSize >= 9.5, "\(code): \(accounts.usage) at \(font.pointSize) pt")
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
