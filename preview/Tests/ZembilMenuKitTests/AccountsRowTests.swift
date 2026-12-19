import AccountKit
import AccountViewKit
import AppKit
import LocaleKit
import Testing
@testable import ZembilMenuKit

/// The Claude accounts get one row, only while that feature is on; it opens the accounts' own panel.
@Suite("Zembil menu: accounts row", .serialized)
@MainActor
struct AccountsRowTests {
    @Test func noRowWhileTheFeatureIsOff() {
        #expect(ZembilMenuAccounts.make(fakeService(enabled: false), now: t0) == nil)
        let view = ZembilMenuView(state: state(accounts: nil), look: PanelLook(theme: .dark, motion: true))
        #expect(view.item(.accounts) == nil)
        #expect(!view.state.actions.contains(.accounts))
        #expect(!view.describe().contains("accounts:"))
    }

    @Test func theRowShowsTheActiveAccountAndItsUsage() throws {
        let summary = try #require(ZembilMenuAccounts.make(fakeService(five: 64, week: 41), now: t0))
        #expect(summary.name == "Work")
        #expect(summary.usage == AccountStrings.menuUsage(LocaleFormat.percent(0.64), LocaleFormat.percent(0.41)))
        #expect(summary.spoken == AccountStrings.itemLabel("Work", LocaleFormat.percent(0.64), LocaleFormat.percent(0.41)))
        #expect(summary.ringTone == .normal)
        let view = ZembilMenuView(state: state(accounts: summary), look: PanelLook(theme: .dark, motion: true))
        #expect(view.item(.accounts) != nil)
        #expect(view.state.lines.suffix(2).first == [.accounts], "the row sits right above the footer")
        #expect(view.describe().contains("accounts: Work · "))
    }

    /// Coloured as the accounts' own item: amber at the line, red at 100 %, the worse of the two windows.
    @Test func theRowWarnsAsTheItemDoes() throws {
        let near = try #require(ZembilMenuAccounts.make(fakeService(five: 92, week: 10), now: t0))
        #expect(near.fiveTone == .warning && near.ringTone == .warning)
        let week = try #require(ZembilMenuAccounts.make(fakeService(five: 10, week: 100), now: t0))
        #expect(week.weekTone == .full && week.ringTone == .full)
        #expect(week.spoken.hasSuffix(AccountStrings.stateAtLimit))
    }

    @Test func withoutAnActiveAccountOrWithClaudeSwapItSaysSo() throws {
        let none = try #require(ZembilMenuAccounts.make(fakeService(active: false), now: t0))
        // Seen: the accounts panel's words; heard: the accounts' item's.
        #expect(none.name == nil && none.usage == AccountStrings.noActiveAccount)
        #expect(none.spoken == AccountStrings.itemLabelNoAccount && none.ring == nil)
        let view = ZembilMenuView(state: state(accounts: none), look: PanelLook(theme: .dark, motion: true))
        #expect(view.describe().contains("accounts: \(AccountStrings.title) · \(AccountStrings.noActiveAccount)"))
        let swap = try #require(ZembilMenuAccounts.make(fakeService(swapTool: true), now: t0))
        #expect(swap.name == nil && swap.usage == AccountStrings.swapToolTitle)
        let unread = try #require(ZembilMenuAccounts.make(fakeService(read: false), now: t0))
        #expect(unread.usage == AccountStrings.usageUnknown && unread.ring == nil)
    }

    /// Accounts differ: some have no 5-hour window, some no weekly one, a few neither (fix/v2-accounts-menubar). A window
    /// the reading does not have is a limit the account lacks: the line says "no limit" for it, as the accounts' own menu
    /// does (never "unknown", a word for VoiceOver, and never "–", which is a figure not read yet), and the ring fills from
    /// the window the accounts' item fills it from (`MenuBarContent.ringKind`).
    @Test func aWindowTheAccountDoesNotHave() throws {
        let pct = { (v: Double) in LocaleFormat.percent(v / 100) }
        let none = AccountStrings.noLimitShort
        let both = try #require(ZembilMenuAccounts.make(fakeService(five: 64, week: 41), now: t0))
        #expect(both.usage == AccountStrings.menuUsage(pct(64), pct(41)) && both.ring == 0.64 && both.ringKind == .fiveHour)
        let fiveOnly = try #require(ZembilMenuAccounts.make(fakeService(five: 64, week: nil), now: t0))
        #expect(fiveOnly.usage == AccountStrings.menuUsage(pct(64), none) && fiveOnly.ring == 0.64 && fiveOnly.ringKind == .fiveHour)
        #expect(!fiveOnly.usage.contains(AccountStrings.unknownShort) && !fiveOnly.usage.contains("–"))
        let weekOnly = try #require(ZembilMenuAccounts.make(fakeService(five: nil, week: 41), now: t0))
        #expect(weekOnly.usage == AccountStrings.menuUsage(none, pct(41)) && weekOnly.ring == 0.41 && weekOnly.ringKind == .weekly)
        #expect(weekOnly.weekTone == .normal && weekOnly.fiveTone == .normal)
        // A reading without either window: an account without any limit; its ring stays quiet.
        let neither = try #require(ZembilMenuAccounts.make(fakeService(five: nil, week: nil), now: t0))
        #expect(neither.usage == AccountStrings.menuUsage(none, none) && neither.ring == nil && neither.ringKind == nil)
        // Not read yet: no figure, no limit claimed.
        let unread = try #require(ZembilMenuAccounts.make(fakeService(read: false), now: t0))
        #expect(unread.usage == AccountStrings.usageUnknown && unread.ring == nil)
        // The line is the accounts' menu's row for the active account, word for word.
        for service in [fakeService(five: 64, week: 41), fakeService(five: 64, week: nil), fakeService(five: nil, week: 41), fakeService(five: nil, week: nil)] {
            let row = try #require(ZembilMenuAccounts.make(service, now: t0))
            let menuRow = try #require(AccountMenu.rows(service, now: t0).first { $0.isActive })
            #expect(row.usage == menuRow.usage)
        }
        // What VoiceOver says is the accounts' item's, word for word ("no limit" for a window it lacks).
        for service in [fakeService(five: 64, week: nil), fakeService(five: nil, week: 41), fakeService(five: 100, week: 41), fakeService(five: nil, week: nil)] {
            let row = try #require(ZembilMenuAccounts.make(service, now: t0))
            #expect(row.spoken == MenuBarContent.make(service, display: .automatic, now: t0).accessibility)
        }
        #expect(try #require(ZembilMenuAccounts.make(fakeService(five: nil, week: 41), now: t0)).spoken.contains(none))
        // The row's ring in the view follows.
        let view = ZembilMenuView(state: state(accounts: weekOnly), look: PanelLook(theme: .dark, motion: true))
        #expect(view.accountsRow?.ringForTesting == 0.41)
    }

    @Test func aClickOpensTheAccountsPanel() throws {
        let summary = try #require(ZembilMenuAccounts.make(fakeService(), now: t0))
        let rig = Rig(state(accounts: summary))
        rig.clickItem()
        let row = try #require(rig.controller.view.item(.accounts))
        row.mouseDown(with: press())
        row.mouseUp(with: press(.leftMouseUp, in: row.window, at: row.convert(NSPoint(x: 30, y: 20), to: nil)))
        #expect(rig.chosen == [.accounts])
        #expect(!rig.controller.isOpen, "Zembil's panel goes before the accounts' opens")
    }

    @Test func theRowComesAndGoesWithTheFeature() throws {
        let rig = Rig(state(accounts: nil))
        rig.clickItem()
        #expect(rig.controller.view.item(.accounts) == nil)
        rig.current = state(accounts: try #require(ZembilMenuAccounts.make(fakeService(), now: t0)))
        rig.controller.updateNowForTesting()
        #expect(rig.controller.view.item(.accounts) != nil)
        rig.current = state(accounts: nil)
        rig.controller.updateNowForTesting()
        #expect(rig.controller.view.item(.accounts) == nil)
    }
}

/// The panel reads the app only while it is open; closed, nothing runs.
@Suite("Zembil menu: live only while open", .serialized)
@MainActor
struct LiveTests {
    @Test func closedItReadsNothing() async throws {
        let rig = Rig()
        for _ in 0 ..< 5 { rig.controller.setNeedsUpdate() }
        try await Task.sleep(for: .milliseconds(30))
        #expect(rig.controller.stateReads == 0)
    }

    @Test func openItReadsOnceForManyChanges() async throws {
        let rig = Rig(state(tabs: 1))
        rig.clickItem()
        let opened = rig.controller.stateReads
        #expect(opened == 1)
        rig.current = state(tabs: 4)
        for _ in 0 ..< 5 { rig.controller.setNeedsUpdate() }
        try await Task.sleep(for: .milliseconds(30))
        #expect(rig.controller.stateReads == opened + 1)
        #expect(rig.controller.view.describe().contains("tabs: 4"))
        rig.clickItem()
        rig.controller.setNeedsUpdate()
        try await Task.sleep(for: .milliseconds(30))
        #expect(rig.controller.stateReads == opened + 1)
    }

    @Test func theShowButtonFollowsThePanel() {
        let rig = Rig(state(shown: false))
        rig.clickItem()
        #expect(rig.controller.view.primary.title.stringValue == ZembilMenuStrings.show)
        rig.current = state(shown: true)
        rig.controller.updateNowForTesting()
        #expect(rig.controller.view.primary.title.stringValue == ZembilMenuStrings.hide)
    }

    @Test func aRowThatStaysKeepsItsView() throws {
        let rig = Rig(state(tabs: 3))
        rig.clickItem()
        let row = try #require(rig.controller.view.rowView("t2"))
        var s = state(tabs: 3)
        s.rows.removeFirst()
        rig.current = s
        rig.controller.updateNowForTesting()
        #expect(rig.controller.view.rowView("t2") === row)
        #expect(rig.controller.view.rowView("t1") == nil)
    }

    @Test func theKeyProblemTakesTheHintsPlace() {
        let rig = Rig(state(problem: "F2 couldn’t be registered (error -9878); choose another shortcut…"))
        rig.clickItem()
        let view = rig.controller.view
        #expect(view.describe().contains("notice: F2 couldn’t be registered"))
        #expect(!view.describe().contains("shows and hides"))
        #expect(view.state.lines.first == [.hotKey])
    }
}
