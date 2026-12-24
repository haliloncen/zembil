import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

/// How long each account's login lasts still, on every card in the settings window and the menu bar panel, and what can be
/// done about it (feat/login-end). Made-up accounts in memory; the views in windows far off every display.
@MainActor
@Suite("Accounts: how long a login lasts", .serialized)
struct LoginLineTests {
    static let hour = 3600.0, day = 86400.0
    /// Work 24 days, Personal 2 days, Spare 5 hours, Side over since 3 hours, Lab not known. A minute more than the words
    /// say, as the time is rounded down.
    static let left: [Double?] = [24 * day + 60, 2 * day + 60, 5 * hour + 60, -3 * hour, nil]

    static func service(active: Int = 0) -> (AccountService, [AccountID]) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-login-\(UUID().uuidString)")
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.login", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"), clock: { t0 })
        let service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        let all = [("Work", Plan.Kind.max20x), ("Personal", .pro), ("Spare", .max5x), ("Side", .team), ("Lab", .pro)]
        state.accounts = zip(all, left).map { a, left in
            Account(id: AccountID(a.0.lowercased()), name: a.0, identity: AccountIdentity(email: "\(a.0.lowercased())@example.com"), plan: Plan(kind: a.1),
                    needsSignIn: (left ?? 1) < 0, loginEndsAt: left.map { t0.addingTimeInterval($0) })
        }
        service.setStateForTesting(state)
        let ids = state.accounts.map(\.id)
        service.setActiveForTesting(ids[active])
        for id in ids {
            service.setUsageForTesting(id, UsageReading(fiveHour: UsageWindow(percent: 20, resetsAt: t0.addingTimeInterval(2 * 3600)),
                                                        weekly: UsageWindow(percent: 30, resetsAt: t0.addingTimeInterval(3 * 86400)), fetchedAt: t0.addingTimeInterval(-120)))
        }
        return (service, ids)
    }

    static func panel(_ service: AccountService) -> AccountsPanelView {
        let view = AccountsPanelView(service: service, theme: .dark)
        view.now = { t0 }
        view.stillGlass = true
        view.setDisplayOptions(contrast: false, transparency: false, motion: false)
        settle(view)
        return view
    }

    static func settle(_ view: AccountsPanelView) {
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
    }

    /// "Reading paused" is said only while Claude Code will go on by itself; with no login there is nothing it could go on with.
    @Test func aMissingLoginIsNoPause() {
        #expect(PanelRow.text(.error(.unauthorized)) == AccountStrings.errorPaused)
        #expect(PanelRow.text(.error(.noToken)) == AccountStrings.stateNeedsSignIn)
    }

    static func rightClick(_ view: NSView) throws -> NSMenu {
        let click = try #require(NSEvent.mouseEvent(with: .rightMouseDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                                    eventNumber: 0, clickCount: 1, pressure: 1))
        return try #require(view.menu(for: click))
    }

    // MARK: the words

    /// Days from one day up, hours under a day, minutes under an hour, rounded down (never more time than there is), and the
    /// warning at three days and under. Over and not known have words of their own.
    @Test func theWordsSayTheTimeLeft() {
        func line(_ left: TimeInterval) -> LoginLine {
            let end = t0.addingTimeInterval(left)
            return LoginLine(left <= 0 ? .ended(at: end) : left <= LoginTime.soon ? .soon(until: end) : .fine(until: end), now: t0)
        }
        // CLDR puts a no-break or a thin space between a figure and its unit.
        func plain(_ s: String) -> String { s.replacingOccurrences(of: "[\\u00A0\\u2009\\u202F]", with: " ", options: .regularExpression) }
        let table: [(TimeInterval, String, String, LoginLine.Tone)] = [
            (24 * Self.day + 60, "Login: 24 days left", "Giriş: 24 gün kaldı", .fine),
            (4 * Self.day - 3600, "Login: 3 days left", "Giriş: 3 gün kaldı", .fine),
            (2 * Self.day + 60, "Login: 2 days left", "Giriş: 2 gün kaldı", .soon),
            (Self.day + 60, "Login: 1 day left", "Giriş: 1 gün kaldı", .soon),
            (23.5 * Self.hour, "Login: 23 hours left", "Giriş: 23 saat kaldı", .soon),
            (Self.hour + 60, "Login: 1 hour left", "Giriş: 1 saat kaldı", .soon),
            (59.5 * 60, "Login: 59 minutes left", "Giriş: 59 dakika kaldı", .soon),
            (20, "Login: 1 minute left", "Giriş: 1 dakika kaldı", .soon),
            (-1, "Login ended", "Giriş sona erdi", .ended),
        ]
        for (left, en, tr, tone) in table {
            LanguageScope.$code.withValue("en") { #expect(line(left).text == en && line(left).tone == tone) }
            LanguageScope.$code.withValue("tr") { #expect(plain(line(left).text) == tr) }
        }
        LanguageScope.$code.withValue("en") {
            // The tooltip: the date, and that it may end sooner.
            let help = line(24 * Self.day).help
            #expect(help.hasPrefix("Login ends by ") && help.hasSuffix("\nClaude may end it a few days sooner."), "\(help)")
            #expect(line(-1).help.hasPrefix("Login ended on "))
            let unknown = LoginLine(.unknown, now: t0)
            #expect(unknown.text == "Login end not known" && unknown.help.contains("after the next sign-in") && !unknown.isKnown)
        }
    }

    // MARK: the settings window's cards

    /// Every card says how long its login lasts, in sight. "Renew sign-in…" comes in the last three days beside Switch, not
    /// in its place; an account whose login is over offers to sign in again and never Switch.
    @Test func everySettingsCardSaysItAndOffersWhatHelps() throws {
        try LanguageScope.$code.withValue("en") {
            let (service, ids) = Self.service()
            let (section, window) = SettingsPresentationTests.section(service)
            defer { window.orderOut(nil); window.close() }
            let cards = try ids.map { try #require(section.card($0)) }
            #expect(cards.map(\.login.label.stringValue) == ["Login: 24 days left", "Login: 2 days left", "Login: 5 hours left", "Login ended", "Login end not known"])
            #expect(cards.allSatisfy { !$0.login.isHiddenOrHasHiddenAncestor && $0.login.toolTip?.isEmpty == false })
            #expect(cards.map(\.login.offers) == [false, true, true, false, false])
            #expect(cards[1].describe().hasSuffix("button Switch") && cards[2].describe().hasSuffix("button Switch"))
            #expect(cards[3].describe().hasSuffix("button Sign in again"))
            // VoiceOver: the time left with the card's name, the date as its help.
            #expect(cards[1].accessibilityLabel()?.hasSuffix("Login: 2 days left") == true && cards[1].accessibilityHelp()?.hasPrefix("Login ends by ") == true)
            // A right click renews at any time.
            #expect(try Self.rightClick(cards[0]).items.map(\.title) == ["Rename", "Renew sign-in…", "Remove Account"])
            #expect(try Self.rightClick(cards[3]).items.map(\.title) == ["Rename", "Sign in again", "Remove Account"])
        }
    }

    /// "Renew sign-in…" and "Sign in again" begin the sign-in of that account: its address goes to the sign-in page. While it
    /// runs no other can be begun.
    @Test func renewSignsInThatAccount() throws {
        let (service, ids) = Self.service()
        let (section, window) = SettingsPresentationTests.section(service)
        defer { window.orderOut(nil); window.close() }
        var launches: [String] = []
        section.onSignIn = { launches.append($0.command.joined(separator: " ")) }
        let personal = try #require(section.card(ids[1])), side = try #require(section.card(ids[3]))
        personal.login.button.onPress?()
        #expect(launches.count == 1 && launches[0].contains("personal@example.com") && service.activity == .signingIn)
        section.refresh(animated: false)
        #expect(!personal.login.button.isEnabled)
        service.cancelSignIn()
        section.refresh(animated: false)
        side.pressSwitchForTesting()
        #expect(launches.count == 2 && launches[1].contains("side@example.com"))
        service.cancelSignIn()
        // The panel's card and the large one of the active account.
        let view = Self.panel(service)
        view.onSignIn = { launches.append($0.command.joined(separator: " ")) }
        view.setExpanded(ids[2], animated: false)
        Self.settle(view)
        try #require(view.rowView(ids[2])).loginLine.button.onPress?()
        #expect(launches.count == 3 && launches[2].contains("spare@example.com"))
        service.cancelSignIn()
        service.setActiveForTesting(ids[1])
        view.refresh(animated: false)
        view.hero.login.button.onPress?()
        #expect(launches.count == 4 && launches[3].contains("personal@example.com"))
        service.cancelSignIn()
    }

    /// In every language, at the window's narrowest widths with one and two columns: the line is whole, inside its card, and
    /// neither it nor its button touches the bars above or the footer below.
    @Test(arguments: AppLanguages.codes) func theSettingsLineFits(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = Self.service()
            for width in [SettingsPresentationTests.oneColumn, SettingsPresentationTests.twoColumns] {
                let (section, window) = SettingsPresentationTests.section(service, width: width)
                defer { window.orderOut(nil); window.close() }
                for id in ids {
                    let card = try #require(section.card(id))
                    let login = card.login
                    #expect(login.label.frame.width >= login.label.fittingWidth, "\(code) \(width) \(id): \(login.label.stringValue)")
                    let frames = card.footerFramesForTesting
                    for (i, a) in frames.enumerated() {
                        #expect(card.bounds.contains(a.insetBy(dx: 1, dy: 1)), "\(code) \(width) \(id): \(a)")
                        for b in frames.dropFirst(i + 1) { #expect(!a.insetBy(dx: 1, dy: 4).intersects(b.insetBy(dx: 1, dy: 4)), "\(code) \(width) \(id): \(a) \(b)") }
                    }
                    if login.offers { #expect(login.button.frame.width >= login.button.intrinsicContentSize.width, "\(code) \(width) \(id)") }
                }
            }
        }
    }

    // MARK: the panel's cards

    /// The closed line says it under the name; an unknown end says nothing there (its tooltip does). The open card says the
    /// date, with "Renew sign-in…" in the last days and Switch still there. The large card of the active account says it too.
    @Test func thePanelSaysItOnEveryLine() throws {
        try LanguageScope.$code.withValue("en") {
            let (service, ids) = Self.service()
            let view = Self.panel(service)
            view.onSignIn = { _ in }
            let rows = try ids.map { try #require(view.rowView($0)) }
            #expect(rows.map { $0.loginLabel.isHidden ? "" : $0.loginLabel.stringValue }
                == ["Login: 24 days left", "Login: 2 days left", "Login: 5 hours left", "Login ended", ""])
            #expect(rows[4].view(rows[4], stringForToolTip: 0, point: .zero, userData: nil).contains("after the next sign-in"))
            #expect(rows[0].accessibilityLabel()?.contains("Login: 24 days left") == true)
            #expect(try Self.rightClick(rows[0]).items.map(\.title) == ["Rename", "Renew sign-in…"])
            for (i, words, button) in [(1, "Login ends by ", "Switch"), (3, "Login ended on ", "Sign in again"), (4, "Login end not known", "Switch")] {
                view.setExpanded(ids[i], animated: false)
                Self.settle(view)
                #expect(rows[i].loginLine.label.stringValue.hasPrefix(words) && rows[i].loginLine.offers == (i == 1))
                #expect(!rows[i].switchButton.isHidden && rows[i].switchButton.text == button)
            }
            for (i, words, button) in [(0, "Login: 24 days left", nil), (2, "Login: 5 hours left", "Renew sign-in…"), (3, "Login ended", "Sign in again"), (4, "Login end not known", nil)] as [(Int, String, String?)] {
                service.setActiveForTesting(ids[i])
                view.refresh(animated: false)
                #expect(view.hero.login.label.stringValue == words && (view.hero.login.offers ? view.hero.login.button.text : nil) == button)
            }
        }
    }

    /// In every language: the closed line's words are whole beside the usage, and the open and the large card's too.
    @Test(arguments: AppLanguages.codes) func thePanelsLinesFit(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = Self.service(active: 1)
            let view = Self.panel(service)
            view.onSignIn = { _ in }
            for id in ids {
                let row = try #require(view.rowView(id))
                #expect(row.loginLabel.frame.width >= row.loginLabel.fittingWidth, "\(code) \(id): \(row.loginLabel.stringValue)")
                view.setExpanded(id, animated: false)
                Self.settle(view)
                let line = row.loginLine
                #expect(line.label.frame.width >= line.label.fittingWidth, "\(code) \(id): \(line.label.stringValue)")
                if line.offers { #expect(!line.label.frame.intersects(line.button.frame.insetBy(dx: 4, dy: 5)), "\(code) \(id)") }
                service.setActiveForTesting(id)
                view.refresh(animated: false)
                Self.settle(view)
                let hero = view.hero.login
                #expect(hero.label.frame.width >= hero.label.fittingWidth && hero.preferredHeight(width: hero.bounds.width) == LoginLineView.height, "\(code) \(id): \(hero.label.stringValue)")
            }
        }
    }

    // MARK: the menus, the menu bar item and the island

    /// The menu says a login that ends soon after its usage, and one that is over alone: it cannot be chosen.
    @Test func theMenuNamesLoginsThatNeedSomething() {
        LanguageScope.$code.withValue("en") {
            let rows = AccountMenu.rows(Self.service().0, now: t0)
            #expect(rows.map { $0.usage.components(separatedBy: " · ").last } == [rows[0].usage.components(separatedBy: " · ").last, "Login: 2 days left", "Login: 5 hours left", "Login ended", rows[4].usage.components(separatedBy: " · ").last])
            #expect(!rows[0].usage.contains("Login") && !rows[4].usage.contains("Login") && rows[3].usage == "Login ended")
            #expect(rows.map(\.enabled) == [false, true, true, false, true])
        }
    }

    /// The active login is over: the menu bar item has the red ring of an account at its limit, no other figures, and
    /// VoiceOver says why; the island's line says it in place of the usage. Days before that the item says nothing.
    @Test func theMenuBarItemMarksAnActiveLoginThatIsOver() {
        LanguageScope.$code.withValue("en") {
            let (service, ids) = Self.service(active: 2)
            let soon = MenuBarContent.make(service, display: .automatic, now: t0)
            #expect(soon.isTemplate && !soon.accessibility.contains("Login"))
            service.setActiveForTesting(ids[3])
            for display in MenuBarDisplay.allCases {
                let over = MenuBarContent.make(service, display: display, now: t0)
                #expect(over.ringTone == .full && !over.isTemplate && over.accessibility.hasSuffix(", Login ended"), "\(display)")
            }
            #expect(MenuBarContent.make(service, display: .automatic, now: t0).figures == soon.figures)
            let line = AccountIslandLine.make(service, now: t0)
            #expect(line?.text == "Side · Login ended" && line?.kind == nil)
        }
    }

    /// The island's words, each naming the account; none is cut (it shows 48 characters) in any language.
    @Test func theIslandSaysWhatHappenedToALogin() {
        let (service, ids) = Self.service()
        let link = AccountsLink(service: service, mayRun: false)
        link.now = { t0 }
        func notices() -> [AccountsLink.IslandNotice] {
            service.setNoticeForTesting(.signedInAs(ids[2], insteadOf: ids[1], added: false))
            return [link.islandNotice(for: .loginEndsSoon(ids[1], at: t0.addingTimeInterval(2 * Self.day))), link.islandNotice(for: .loginEnded(ids[0], nobodyElse: false)),
                    link.islandNotice(for: .loginEnded(ids[0], nobodyElse: true)), link.islandNotice(for: .switched(from: ids[0], to: ids[1], trigger: .loginRefused)),
                    link.signInNotice()].compactMap { $0 }
        }
        LanguageScope.$code.withValue("en") {
            let n = notices()
            #expect(n.map(\.text) == ["Login: 2 days left", "Login ended; it has to sign in again", "Login ended; no other account can take over",
                                      "The login of Work ended; switched to Personal", "Signed in as Spare, not Personal"])
            #expect(n.map(\.account) == ["Personal", "Work", "Work", nil, AccountStrings.refreshed("Spare")])
            // A sign-in that went as asked is the card's to show.
            service.setNoticeForTesting(.refreshed(ids[1]))
            #expect(link.signInNotice() == nil)
        }
        LanguageScope.$code.withValue("tr") {
            let switched = notices()[3]
            #expect(switched.text == "Personal hesabına geçildi" && switched.account == "Work · Giriş sona erdi")
        }
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) { for n in notices() { #expect(n.text.count <= 48 && (n.account?.count ?? 0) <= 48, "\(code): \(n.text)") } }
        }
    }

    /// Signed in as somebody else than the card said: the panel says which account it was, and that it was kept.
    @Test func aSignInAsSomebodyElseIsSaid() {
        let (service, ids) = Self.service()
        LanguageScope.$code.withValue("en") {
            let said = AccountsSectionView.text(for: .signedInAs(ids[2], insteadOf: ids[1], added: false), service: service)
            #expect(said?.title == "Signed in as Spare, not Personal · \(AccountStrings.refreshed("Spare"))" && said?.problem == true)
        }
    }
}
