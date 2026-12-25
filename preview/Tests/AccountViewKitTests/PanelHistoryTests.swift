import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
import TestWaits
@testable import AccountViewKit

/// The accounts panel's history page (feat/acct-history): days, rows, what VoiceOver reads, that it follows the service,
/// that Back and Esc return, and that its words fit in every shipped language.
@Suite("Accounts: history page", .serialized)
@MainActor
struct PanelHistoryTests {
    // l10n-scan: off (made-up accounts and expected test values)
    nonisolated static let work = AccountRef(id: AccountID("work"), label: "Work")
    nonisolated static let personal = AccountRef(id: AccountID("personal"), label: "Personal")
    nonisolated static let spare = AccountRef(id: AccountID("spare"), label: "Spare")
    nonisolated static let gone = AccountRef(id: AccountID("old"), label: "Old laptop")

    /// Istanbul's clock (UTC+3), no daylight saving: 2027-01-15 11:40 there is `now`.
    nonisolated static func calendar(_ zone: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }
    // l10n-scan: on
    let now = Date(timeIntervalSince1970: 1_800_000_000 + 3 * 3600 + 40 * 60) // 2027-01-15 08:40 UTC

    func use(_ five: Double?, _ week: Double?) -> UsageSnapshot { UsageSnapshot(fiveHour: five, weekly: week, readAt: now) }

    /// A service on made-up accounts (no files, no network) whose clock stands at `t0`.
    func service(names: [String] = ["Work", "Personal", "Spare"]) -> AccountService {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-history-\(UUID().uuidString)")
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.history", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"), clock: { t0 })
        let s = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        state.accounts = names.map { Account(id: AccountID($0.lowercased()), name: $0, identity: AccountIdentity(email: "\($0.lowercased())@example.com")) }
        s.setStateForTesting(state)
        s.setActiveForTesting(AccountID("work"))
        return s
    }

    func panel(_ s: AccountService, motion reduced: Bool = true) -> AccountsPanelView {
        let view = AccountsPanelView(service: s, theme: .dark)
        view.now = { t0 }
        view.onOpenRules = {}
        view.stillGlass = true
        view.setDisplayOptions(contrast: false, transparency: false, motion: reduced)
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        return view
    }

    /// Every kind of entry, one after another before `t0`.
    func everyKind(_ s: AccountService) {
        let events: [AccountHistoryEntry.Event] = [
            .added(Self.spare), .signInNeeded(Self.gone), .removed(Self.gone),
            .switched(from: .account(Self.personal), to: Self.work, trigger: .manual, fromUsage: use(41, 62), toUsage: use(8, 2)),
            .switched(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, fromUsage: use(95, 11), toUsage: use(12, 30)),
            .switched(from: .account(Self.work), to: Self.personal, trigger: .weekly, fromUsage: use(37, 96), toUsage: use(22, nil)),
            .switched(from: .account(Self.spare), to: Self.work, trigger: .priority, fromUsage: use(48, 37), toUsage: use(3, 12)),
            .switched(from: .unsaved, to: Self.spare, trigger: .exhausted, fromUsage: nil, toUsage: use(nil, nil)),
            .rescuedLogin,
            .loginChanged(from: .account(Self.work), to: .account(Self.personal)), .loginChanged(from: .unsaved, to: .signedOut),
            .switched(from: .signedOut, to: Self.work, trigger: .manual, fromUsage: nil,
                      toUsage: UsageSnapshot(fiveHour: 12, weekly: 30, readAt: t0.addingTimeInterval(-3 * 86400))),
            .allExhausted(until: t0.addingTimeInterval(3 * 86400)), .allExhausted(until: nil), .allExhausted(until: t0.addingTimeInterval(1800)),
        ] + AccountHistoryEntry.FailureReason.allCases.map { .switchFailed(from: .account(Self.work), to: Self.personal, trigger: .exhausted, reason: $0) }
        for (i, e) in events.enumerated() { s.recordForTesting(e, at: t0.addingTimeInterval(Double(i - events.count) * 1500)) }
    }

    // MARK: the model

    @Test func daysFollowTheClockOfTheRegionAcrossMidnight() throws {
        try LanguageScope.$code.withValue("en") {
            // 23:50 and 00:10 in Istanbul: two days there, one afternoon in Los Angeles.
            let before = Date(timeIntervalSince1970: 1_800_000_000 - 11 * 3600 - 10 * 60) // 2027-01-14 20:50 UTC
            let after = before.addingTimeInterval(20 * 60)
            let entries = [AccountHistoryEntry(id: "b", at: after, event: .rescuedLogin), AccountHistoryEntry(id: "a", at: before, event: .rescuedLogin)]
            let istanbul = PanelHistory.make(entries, name: { _ in nil }, now: now, calendar: Self.calendar("Europe/Istanbul"))
            #expect(istanbul.days.map(\.title) == ["Today", "Yesterday"])
            #expect(istanbul.days.map { $0.rows.map(\.id) } == [["b"], ["a"]])
            let la = PanelHistory.make(entries, name: { _ in nil }, now: now, calendar: Self.calendar("America/Los_Angeles"))
            #expect(la.days.map(\.title) == ["Yesterday"])
            #expect(la.days.first?.rows.map(\.id) == ["b", "a"])
            // The times are written in the region's zone.
            let zulu = PanelHistory.make(entries, name: { _ in nil }, now: now, calendar: Self.calendar("GMT"))
            let i = try #require(istanbul.rows.last?.time), z = try #require(zulu.rows.last?.time)
            #expect(i != z && i.contains("50") && z.contains("50"))
        }
    }

    @Test func olderDaysAreDatesWithTheirWeekdayAndAnotherYearSaysItsYear() throws {
        try LanguageScope.$code.withValue("en") {
            let cal = Self.calendar("Europe/Istanbul")
            let tuesday = now.addingTimeInterval(-3 * 86400)
            let lastYear = now.addingTimeInterval(-20 * 86400)
            let h = PanelHistory.make([AccountHistoryEntry(at: tuesday, event: .rescuedLogin), AccountHistoryEntry(at: lastYear, event: .rescuedLogin)],
                                      name: { _ in nil }, now: now, calendar: cal)
            let titles = h.days.map(\.title)
            #expect(titles.count == 2)
            #expect(titles[0].contains("Tuesday") && titles[0].contains("January") && titles[0].contains("12") && !titles[0].contains("2027"))
            #expect(titles[1].contains("December") && titles[1].contains("2026"))
            // Turkish: the words of the language.
            let tr = LanguageScope.$code.withValue("tr") { PanelHistory.make([AccountHistoryEntry(at: tuesday, event: .rescuedLogin)], name: { _ in nil }, now: now, calendar: cal) }
            let title = try #require(tr.days.first?.title)
            #expect(title.contains("Salı") && title.contains("Ocak"))
        }
    }

    @Test func aRowSaysWhoWhyAndTheFigures() throws {
        try LanguageScope.$code.withValue("en") {
            let entry = AccountHistoryEntry(at: now.addingTimeInterval(-3600),
                                            event: .switched(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, fromUsage: use(95, 11), toUsage: use(12, 30)))
            let row = try #require(PanelHistory.make([entry], name: { _ in nil }, now: now, calendar: Self.calendar("Europe/Istanbul")).rows.first)
            #expect(row.kind == .automatic && row.kind.symbol == "arrow.triangle.2.circlepath")
            #expect(row.title == "Work → Spare")
            #expect(row.reason == "Automatic · 5-hour limit at 95%")
            #expect(row.figures == "Spare: 5 h 12% · week 30%")
            #expect(row.spoken.hasPrefix("Today, \(row.time), From Work to Spare, Automatic, 5-hour limit at 95%"))
            #expect(row.spoken.hasSuffix("Spare: 5 hours 12%, week 30%"))
        }
    }

    @Test func eachKindHasItsGlyphAndWords() throws {
        try LanguageScope.$code.withValue("en") {
            func row(_ e: AccountHistoryEntry.Event) throws -> PanelHistory.Row {
                try #require(PanelHistory.make([AccountHistoryEntry(at: now, event: e)], name: { _ in nil }, now: now, calendar: Self.calendar("GMT")).rows.first)
            }
            let manual = try row(.switched(from: .account(Self.personal), to: Self.work, trigger: .manual, fromUsage: nil, toUsage: use(8, nil)))
            #expect(manual.kind.symbol == "hand.tap" && manual.reason == "Manual" && manual.figures == "Work: 5 h 8% · week no limit")
            let weekly = try row(.switched(from: .account(Self.work), to: Self.personal, trigger: .weekly, fromUsage: use(37, 96), toUsage: nil))
            #expect(weekly.reason == "Automatic · weekly limit at 96%" && weekly.figures == nil)
            #expect(try row(.switched(from: .account(Self.work), to: Self.spare, trigger: .exhausted, fromUsage: nil, toUsage: nil)).reason == "Automatic · limit reached")
            #expect(try row(.switched(from: .account(Self.spare), to: Self.work, trigger: .priority, fromUsage: nil, toUsage: nil)).reason == "Automatic · back to priority: it has room again")
            // The login in use was refused: its figures are said, as nothing in the reason line does.
            let refusedLogin = try row(.switched(from: .account(Self.work), to: Self.spare, trigger: .loginRefused, fromUsage: use(38, 69), toUsage: use(0, 22)))
            #expect(refusedLogin.kind == .automatic && refusedLogin.reason == "Automatic · its login ended")
            #expect(refusedLogin.figures == "Work: 5 h 38% · week 69%\nSpare: 5 h 0% · week 22%")
            #expect(refusedLogin.spoken.contains("From Work to Spare, Automatic, its login ended, Work: 5 hours 38%, week 69%"))
            let failed = try row(.switchFailed(from: .account(Self.work), to: Self.personal, trigger: .manual, reason: .needsSignIn))
            #expect(failed.kind.symbol == "exclamationmark.triangle" && failed.kind.warns)
            #expect(failed.title == "Work → Personal" && failed.reason == "Manual · not switched: it has to sign in again")
            let added = try row(.added(Self.spare))
            #expect(added.kind.symbol == "plus.circle" && added.title == "Spare" && added.reason == "Account added" && !added.kind.warns)
            #expect(try row(.removed(Self.gone)).kind.symbol == "minus.circle")
            let refused = try row(.signInNeeded(Self.gone))
            #expect(refused.kind.symbol == "key" && refused.kind.warns && refused.reason == "Login ended; it has to sign in again")
            let full = try row(.allExhausted(until: now.addingTimeInterval(1800)))
            #expect(full.kind.warns && full.title == "Every account at its limit" && full.reason.hasPrefix("The first is back at "))
            #expect(try row(.allExhausted(until: nil)).reason == "No reset time known")
            let other = try row(.switched(from: .unsaved, to: Self.work, trigger: .manual, fromUsage: nil, toUsage: nil))
            #expect(other.title == "Another login → Work" && other.from?.id == nil)
        }
    }

    @Test func aSwitchByHandSaysWhatTheAccountLeftWasAtAndHowOldAReadingWas() throws {
        try LanguageScope.$code.withValue("en") {
            func row(_ e: AccountHistoryEntry.Event) throws -> PanelHistory.Row {
                try #require(PanelHistory.make([AccountHistoryEntry(at: now, event: e)], name: { _ in nil }, now: now, calendar: Self.calendar("GMT")).rows.first)
            }
            // By hand: the left account's figures too (the reason line says nothing of them).
            let manual = try row(.switched(from: .account(Self.personal), to: Self.work, trigger: .manual, fromUsage: use(41, 62), toUsage: use(8, 2)))
            #expect(manual.figures == "Personal: 5 h 41% · week 62%\nWork: 5 h 8% · week 2%")
            #expect(manual.spoken.hasSuffix("Manual, Personal: 5 hours 41%, week 62%, Work: 5 hours 8%, week 2%"))
            // Back to priority too; automatic at a line says the figure in its reason, so only the target's.
            #expect(try row(.switched(from: .account(Self.spare), to: Self.work, trigger: .priority, fromUsage: use(48, 37), toUsage: use(3, 12))).figures?
                .hasPrefix("Spare: 5 h 48%") == true)
            #expect(try row(.switched(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, fromUsage: use(95, 11), toUsage: use(12, 30))).figures
                == "Spare: 5 h 12% · week 30%")
            // A reading two days old when the switch was made says so.
            let old = UsageSnapshot(fiveHour: 12, weekly: 30, readAt: now.addingTimeInterval(-2 * 86400))
            let stale = try row(.switched(from: .account(Self.work), to: Self.spare, trigger: .manual, fromUsage: nil, toUsage: old))
            let read = "read \(AccountFormat.duration(2 * 86400)) before the switch"
            #expect(stale.figures == "Spare: 5 h 12% · week 30% · " + read)
            #expect(stale.spoken.hasSuffix("Spare: 5 hours 12%, week 30%, " + read))
            // A fresh one (10 minutes) does not.
            let fresh = UsageSnapshot(fiveHour: 12, weekly: 30, readAt: now.addingTimeInterval(-600))
            #expect(try row(.switched(from: .account(Self.work), to: Self.spare, trigger: .manual, fromUsage: nil, toUsage: fresh)).figures == "Spare: 5 h 12% · week 30%")
        }
    }

    @Test func aLoginChangedOutsideZembilAndNoLoginAtAll() throws {
        try LanguageScope.$code.withValue("en") {
            func row(_ e: AccountHistoryEntry.Event) throws -> PanelHistory.Row {
                try #require(PanelHistory.make([AccountHistoryEntry(at: now, event: e)], name: { _ in nil }, now: now, calendar: Self.calendar("GMT")).rows.first)
            }
            let outside = try row(.loginChanged(from: .account(Self.work), to: .account(Self.personal)))
            #expect(outside.kind == .outside && outside.kind.symbol == "person.crop.circle" && !outside.kind.warns)
            #expect(outside.title == "Work → Personal" && outside.reason == "Changed outside Zembil")
            #expect(outside.spoken.contains("From Work to Personal, Changed outside Zembil"))
            let signedOut = try row(.loginChanged(from: .account(Self.work), to: .signedOut))
            #expect(signedOut.title == "Work → No login" && signedOut.to?.id == nil)
            // A side that is no saved account is spoken as a list: no "from" to agree with.
            #expect(signedOut.spoken.contains("Work, then No login"))
            let fromNothing = try row(.switched(from: .signedOut, to: Self.work, trigger: .manual, fromUsage: nil, toUsage: nil))
            #expect(fromNothing.title == "No login → Work" && fromNothing.spoken.contains("No login, then Work"))
            // Turkish: no "hesabından" after a name that is no account.
            let tr = try LanguageScope.$code.withValue("tr") { try row(.switched(from: .unsaved, to: Self.work, trigger: .manual, fromUsage: nil, toUsage: nil)) }
            #expect(!tr.spoken.contains("hesabından") && tr.spoken.contains("Başka bir giriş"))
            // The two reasons a token renewal fails: no connection, or the server.
            #expect(try row(.switchFailed(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, reason: .network)).reason == "Automatic · not switched: no connection")
            #expect(try row(.switchFailed(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, reason: .server)).reason
                == "Automatic · not switched: the server did not renew the login")
            // A trigger of a newer build: an automatic switch, no more said.
            #expect(try row(.switched(from: .account(Self.work), to: Self.spare, trigger: nil, fromUsage: nil, toUsage: nil)).reason == "Automatic")
        }
    }

    @Test func aRowNamesTheAccountAsItIsCalledNowOrAsItWasThen() throws {
        let entry = AccountHistoryEntry(at: now, event: .switched(from: .account(Self.work), to: Self.gone, trigger: .manual, fromUsage: nil, toUsage: nil))
        let row = try #require(PanelHistory.make([entry], name: { $0 == Self.work.id ? "Office" : nil }, now: now).rows.first)
        #expect(row.from?.text == "Office" && row.to?.text == "Old laptop")
        #expect(row.from?.id == Self.work.id)
    }

    // MARK: the page in the panel

    @Test func theClockOpensItAndBackOrEscReturns() throws {
        let s = service()
        everyKind(s)
        let view = panel(s)
        let clock = view.rules.historyButton
        #expect(!clock.isHidden && clock.toolTip == AccountStrings.history && clock.accessibilityLabel() == AccountStrings.history)
        clock.onPress?()
        #expect(view.page == .history)
        #expect(view.preferredHeight() == view.preferredHeight(of: .history))
        #expect(view.historyPage.shownRows.count == s.history.count)
        // Back.
        view.historyPage.backButton.onPress?()
        #expect(view.page == .accounts)
        // Esc through the controller: back first, a question at the foot answered "Keep" before that.
        let controller = AccountsPanelController(view: view)
        view.showPage(.history, animated: false)
        view.historyPage.clearButton.onPress?()
        #expect(view.historyPage.confirming)
        controller.escape()
        #expect(view.page == .history && !view.historyPage.confirming)
        controller.escape()
        #expect(view.page == .accounts)
        #expect(!view.goBack())
        // The clock is there with "Rules ›" hidden too.
        view.onOpenRules = nil
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(!view.rules.historyButton.isHidden && view.rules.historyButton.frame.width > 0)
    }

    @Test func outOfSightTheHistoryCostsTheAccountsPageNothing() throws {
        let s = service()
        for i in 0 ..< 1000 {
            s.recordForTesting(.switched(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, fromUsage: use(95, 10), toUsage: use(12, 30)),
                               at: t0.addingTimeInterval(Double(i - 1000) * 60))
        }
        let view = panel(s)
        let page = view.historyPage
        // Never shown: never measured.
        let before = page.measures
        for _ in 0 ..< 5 { view.layout() }
        #expect(page.measures == before)
        // Shown: the newest first, "Show older" while there are older ones. Every entry asked for (nine times), then Back:
        // its rows go and it is measured no more.
        view.showPage(.history, animated: false)
        #expect(page.shownRows.count == PanelHistoryView.pageSize && page.shownRows.first?.row.at == t0.addingTimeInterval(-60))
        #expect(!page.olderButton.isHidden)
        for _ in 0 ..< 9 { page.olderButton.onPress?() }
        #expect(page.shownRows.count == 1000 && page.olderButton.isHidden)
        view.showPage(.accounts, animated: false)
        #expect(page.shownRows.isEmpty && page.model == PanelHistory())
        let after = page.measures
        for _ in 0 ..< 5 { view.layout() }
        #expect(page.measures == after)
        // Turned to again: built again, a page at a time as at first after the panel opens again.
        view.showPage(.history, animated: false)
        view.resetPages()
        #expect(page.shownRows.isEmpty)
        view.showPage(.history, animated: false)
        #expect(page.shownRows.count == PanelHistoryView.pageSize)
    }

    /// "Show older" makes the page as long as its rows: the last of them, and Clear… under them, can be scrolled to.
    @Test func showOlderMakesThePageLonger() {
        let s = service()
        for i in 0 ..< 150 { s.recordForTesting(.rescuedLogin, at: t0.addingTimeInterval(Double(i - 150) * 60)) }
        let view = panel(s), page = view.historyPage
        view.showPage(.history, animated: false)
        view.layoutSubtreeIfNeeded()
        page.olderButton.onPress?()
        view.layoutSubtreeIfNeeded()
        #expect(page.shownRows.count == 150 && page.frame.height == view.preferredHeight())
        #expect(page.bounds.contains(page.clearButton.frame), "\(page.clearButton.frame) on \(page.bounds.height) pt")
    }

    @Test func withoutTheAutoSwitchBlockTheHeaderHasTheHistorysDoor() throws {
        let s = service()
        let view = panel(s)
        // With accounts the door is the clock beside "Rules ›".
        #expect(view.historyButton.isHidden && !view.rules.historyButton.isHidden)
        // The last account removed: no auto-switch block, nothing written yet, no door.
        var state = s.state
        state.accounts = []
        s.setStateForTesting(state)
        s.setActiveForTesting(nil)
        view.refresh(animated: false)
        #expect(view.rules.isHidden && view.historyButton.isHidden)
        // Something written (the removal): the header's clock opens it.
        s.recordForTesting(.removed(Self.work), at: t0)
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(!view.historyButton.isHidden && view.historyButton.frame.width > 0)
        #expect(view.historyButton.accessibilityLabel() == AccountStrings.history && view.historyButton.toolTip == AccountStrings.history)
        #expect(view.historyButton.frame.maxX <= view.settingsButton.frame.minX + 1)
        #expect(view.describe().contains("[\(AccountStrings.history)]"))
        view.historyButton.onPress?()
        #expect(view.page == .history && view.historyPage.shownRows.count == 1)
        // The feature off: the same.
        view.showPage(.accounts, animated: false)
        s.setEnabled(false)
        view.refresh(animated: false)
        #expect(!view.historyButton.isHidden)
    }

    @Test func clearingAsksFirstThenEmptiesIt() throws {
        let s = service()
        everyKind(s)
        let view = panel(s)
        view.showPage(.history, animated: false)
        let page = view.historyPage
        page.clearButton.onPress?()
        #expect(page.confirming && !page.question.isHidden && !page.keepButton.isHidden && page.clearButton.isHidden)
        page.keepButton.onPress?()
        #expect(!page.confirming && !s.history.isEmpty)
        page.clearButton.onPress?()
        page.confirmButton.onPress?()
        #expect(s.history.isEmpty && !page.confirming)
    }

    @Test func itFollowsTheServiceWhileItShows() async throws {
        let s = service()
        let view = panel(s)
        view.showPage(.history, animated: false)
        #expect(view.historyPage.model.isEmpty && !view.historyPage.emptyText.isHidden)
        s.recordForTesting(.switched(from: .account(Self.work), to: Self.spare, trigger: .fiveHour, fromUsage: use(95, 10), toUsage: use(12, 30)), at: t0)
        await until { view.historyPage.model.total == 1 }
        #expect(view.historyPage.model.total == 1)
        #expect(view.historyPage.emptyText.isHidden)
        let row = try #require(view.historyPage.shownRows.first)
        #expect(row.row.title == "Work → Spare")
        // A rename shows at once in the rows.
        s.rename(AccountID("spare"), to: "Backup")
        await until { view.historyPage.model.rows.first?.title == "Work → Backup" }
        #expect(view.historyPage.model.rows.first?.title == "Work → Backup")
    }

    @Test func eachRowIsOneSentenceForVoiceOver() throws {
        try LanguageScope.$code.withValue("en") {
            let s = service()
            everyKind(s)
            let view = panel(s)
            view.showPage(.history, animated: false)
            let rows = view.historyPage.shownRows
            #expect(rows.count == s.history.count)
            for row in rows {
                #expect(row.isAccessibilityElement() && row.accessibilityRole() == .staticText)
                let sentence = try #require(row.accessibilityValue() as? String)
                #expect(sentence == row.row.spoken && sentence.contains(row.row.time) && sentence.contains(row.row.reason.components(separatedBy: " · ").last ?? ""))
                #expect(row.accessibilityChildren()?.isEmpty == true)
            }
            #expect(view.historySentences.contains { $0.contains("From Work to Spare, Automatic, 5-hour limit at 95%") })
        }
    }

    @Test func reduceMotionTurnsThePageAtOnce() {
        let s = service()
        let still = panel(s, motion: true)
        still.showPage(.history, animated: true)
        #expect(still.scroll.isHidden && !still.historyScroll.isHidden)
        let moving = panel(s, motion: false)
        // In a window that is never shown, as on screen: the pages have their layers to slide.
        let window = NSWindow(contentRect: NSRect(x: -30000, y: 0, width: AccountsPanelView.width, height: 600), styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = moving
        moving.layoutSubtreeIfNeeded()
        moving.motion.followsDisplay = false
        moving.showPage(.history, animated: true)
        #expect(moving.historyScroll.frame.minX == AccountsPanelView.width && moving.scroll.frame.minX == 0)
        // The accounts slide away first, then go.
        #expect(!moving.scroll.isHidden)
        moving.motion.finish()
        #expect(moving.historyScroll.frame.minX == 0 && moving.scroll.isHidden)
    }

    /// Nothing on the page is cut short in any shipped language: the day headers, the times, every kind of row (they wrap
    /// to their lines), the foot and its question.
    @Test(arguments: AppLanguages.codes) func theWordsFit(code: String) {
        LanguageScope.$code.withValue(code) {
            let s = service()
            everyKind(s)
            let view = panel(s)
            view.showPage(.history, animated: false)
            var cut: [String] = []
            @MainActor func walk(_ v: NSView) {
                for sub in v.subviews where !sub.isHidden {
                    if let label = sub as? Label, !label.stringValue.isEmpty {
                        if label.maximumNumberOfLines == 1 {
                            if label.fittingWidth - 1 > label.frame.width { cut.append("\(label.stringValue) (\(Int(label.fittingWidth)) > \(Int(label.frame.width)))") }
                        } else {
                            let need = ceil(label.attributedStringValue.boundingRect(with: NSSize(width: label.frame.width - 4, height: 10_000),
                                                                                     options: [.usesLineFragmentOrigin, .usesFontLeading]).height)
                            if need > label.frame.height + 2 { cut.append("\(label.stringValue) (\(Int(need)) > \(Int(label.frame.height)) high)") }
                        }
                    }
                    if let button = sub as? PillButton, button.frame.width + 0.5 < button.intrinsicContentSize.width {
                        cut.append("button \(button.text) (\(Int(button.intrinsicContentSize.width)) > \(Int(button.frame.width)))")
                    }
                    walk(sub)
                }
            }
            for confirming in [false, true] {
                if confirming { view.askToClearHistory() }
                let h = view.preferredHeight()
                view.frame.size.height = h
                view.layoutSubtreeIfNeeded()
                view.historyPage.layoutSubtreeIfNeeded()
                walk(view.historyPage)
            }
            // The clock beside "Rules ›" leaves "Rules ›" whole.
            view.showPage(.accounts, animated: false)
            view.layoutSubtreeIfNeeded()
            let rules = view.rules.rulesDisclosure, clock = view.rules.historyButton
            #expect(rules.frame.maxX <= clock.frame.minX, "\(code)")
            #expect(cut.isEmpty, "\(code): \(cut)")
        }
    }

    @Test func theEmptyPageSaysWhatWillComeAndHasNothingToClear() throws {
        let view = panel(service())
        view.showPage(.history, animated: false)
        let page = view.historyPage
        #expect(!page.emptyText.isHidden && page.emptyText.stringValue == AccountStrings.historyEmpty)
        #expect(page.clearButton.isHidden && !page.keptLabel.isHidden)
        page.setConfirming(true)
        #expect(!page.confirming)
        #expect(view.preferredHeight() >= PanelHistoryView.minHeight)
    }
}
