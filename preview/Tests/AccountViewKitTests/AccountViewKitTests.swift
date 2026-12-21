import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// Whether `text` shows the figure "0 %" as a figure of its own, as the shown language writes it ("0%", "%0", "0 %"): not
/// the end of "90%" nor the start of "%05". pack9: numbers follow the language, and an English test binary on a Turkish
/// Mac writes "0%", which "90%" holds; a plain `contains` said a zero showed where none did.
func showsZeroPercent(_ text: String) -> Bool {
    let zero = AccountFormat.percent(0)
    var from = text.startIndex
    while let found = text.range(of: zero, range: from ..< text.endIndex) {
        let before = found.lowerBound > text.startIndex ? text[text.index(before: found.lowerBound)] : " "
        let after = found.upperBound < text.endIndex ? text[found.upperBound] : " "
        if !before.isNumber && before != "," && before != "." && !after.isNumber { return true }
        from = found.upperBound
    }
    return false
}

/// A service on made-up accounts: a temporary home, keychains in memory, no network, state in memory.
@MainActor
func demoService(enabled: Bool = true, swapTool: Bool = false, accounts: Bool = true) -> (AccountService, work: AccountID, personal: AccountID) {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accountview-tests-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.test.view", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: swapTool), signInDirectory: dir.appendingPathComponent("signin"))
    let service = AccountService(environment: env)
    let work = AccountID("work"), personal = AccountID("personal")
    var state = AccountsState()
    state.settings.enabled = enabled
    if accounts {
        state.accounts = [
            Account(id: work, name: "Work", identity: AccountIdentity(email: "w@example.com"), plan: Plan(kind: .max20x)),
            Account(id: personal, name: "Personal", identity: AccountIdentity(email: "p@example.com"), plan: Plan(kind: .pro)),
        ]
    }
    service.setStateForTesting(state)
    service.setSwapToolForTesting(swapTool)
    return (service, work, personal)
}

let t0 = Date(timeIntervalSince1970: 1_800_000_000)

@Suite("Accounts view: words")
struct AccountWordsTests {
    @Test func everyStringHasEnglishAndTurkish() throws {
        let url = root.appendingPathComponent("Sources/AccountViewKit/Resources/Localizable.xcstrings")
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        #expect(catalog["sourceLanguage"] as? String == "en")
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        #expect(strings.count >= 55)
        for (key, entry) in strings {
            #expect((entry["comment"] as? String)?.isEmpty == false, "no comment: \(key)")
            let locs = entry["localizations"] as? [String: Any]
            for lang in ["en", "tr"] {
                let l = locs?[lang] as? [String: Any]
                let unit = (l?["stringUnit"] as? [String: Any])?["value"] as? String
                let plural = ((l?["variations"] as? [String: Any])?["plural"] as? [String: Any])?["other"]
                #expect(unit?.isEmpty == false || plural != nil, "no \(lang): \(key)")
            }
        }
    }

    /// Every entry speaks all twenty shipped languages (the panel's and the menu bar item's included), each with a text.
    @Test func everyKeySpeaksTheTwentyLanguages() throws {
        let url = root.appendingPathComponent("Sources/AccountViewKit/Resources/Localizable.xcstrings")
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        for (key, entry) in strings {
            let locs = entry["localizations"] as? [String: Any] ?? [:]
            for lang in AppLanguages.codes {
                let l = locs[lang] as? [String: Any]
                let unit = (l?["stringUnit"] as? [String: Any])?["value"] as? String
                let plural = ((l?["variations"] as? [String: Any])?["plural"] as? [String: Any])?["other"]
                #expect(unit?.isEmpty == false || plural != nil, "no \(lang): \(key)")
            }
        }
        let ru = try #require(Bundle.module.path(forResource: "ru", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(ru.localizedString(forKey: "Rules and order", value: nil, table: nil) == "Правила и порядок")
        #expect(String(localized: "\(3) points", bundle: ru) == "3 пункта")
    }

    /// Every `String(localized:)` in the sources has its entry: interpolations become %@ (text) or %lld (counts).
    @Test func theCatalogCoversTheSources() throws {
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent("Sources/AccountViewKit/Resources/Localizable.xcstrings"))) as? [String: Any])
        let keys = Set((catalog["strings"] as? [String: Any])?.keys.map { $0 } ?? [])
        let dir = root.appendingPathComponent("Sources/AccountViewKit")
        let call = try Regex(#"String\(localized:\s*"((?:[^"\\]|\\.)*)""#)
        let interpolation = try Regex(#"\\\(([^()]*(?:\([^()]*\))?[^()]*)\)"#)
        var found = 0
        for file in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: call) {
                guard let raw = match.output[1].substring.map(String.init) else { continue }
                let key = raw.replacing(interpolation) { m in m.output[1].substring == "n" ? "%lld" : "%@" }.replacingOccurrences(of: "\\\"", with: "\"")
                #expect(keys.contains(key), "not in the catalog: \(key) (\(file.lastPathComponent))")
                found += 1
            }
        }
        #expect(found >= 55)
    }

    @Test func theBuiltBundleSpeaksTurkish() throws {
        let path = try #require(Bundle.module.path(forResource: "tr", ofType: "lproj"))
        let tr = try #require(Bundle(path: path))
        #expect(tr.localizedString(forKey: "Switch", value: nil, table: nil) == "Geç")
        #expect(tr.localizedString(forKey: "claude-swap is managing accounts", value: nil, table: nil) == "Hesapları claude-swap yönetiyor")
        #expect(String(localized: "\(2) accounts", bundle: tr) == "2 hesap")
        #expect(String(localized: "\("Work") reached its limit; switched to \("Personal")", bundle: tr) == "Work sınıra ulaştı; Personal hesabına geçildi")
    }

    @Test func englishPlurals() throws {
        let path = try #require(Bundle.module.path(forResource: "en", ofType: "lproj"))
        let en = try #require(Bundle(path: path))
        #expect(String(localized: "\(1) accounts", bundle: en) == "1 account")
        #expect(String(localized: "\(3) accounts", bundle: en) == "3 accounts")
    }

    @Test func plans() {
        #expect(AccountStrings.plan(Plan(kind: .max20x)) == "Max 20×")
        #expect(AccountStrings.plan(Plan(kind: .pro, serverName: "Claude Pro")) == "Claude Pro")
    }

    @Test func formats() {
        #expect(AccountFormat.percent(nil) == "–")
        #expect(AccountFormat.percent(64).contains("64"))
        #expect(AccountFormat.duration(2 * 3600 + 50 * 60).contains("50"))
        #expect(AccountFormat.duration(10).contains("1"))
        #expect(AccountFormat.initials("Work") == "W")
        #expect(AccountFormat.initials("halil work") == "HW")
    }
}

@Suite("Accounts view: cards", .serialized)
@MainActor
struct AccountCardTests {
    @Test func aCardSaysWhatItShows() throws {
        let (service, work, personal) = demoService()
        service.setUsageForTesting(work, UsageReading(fiveHour: UsageWindow(percent: 64, resetsAt: t0.addingTimeInterval(3 * 3600)),
                                                      weekly: UsageWindow(percent: 41, resetsAt: t0.addingTimeInterval(4 * 86400)), fetchedAt: t0))
        service.setUsageForTesting(personal, UsageReading(fiveHour: UsageWindow(percent: 100, resetsAt: t0.addingTimeInterval(2 * 3600)),
                                                          weekly: nil, fetchedAt: t0.addingTimeInterval(-40 * 60)))
        service.setActiveForTesting(work)
        let a = try #require(service.state.account(work)), b = try #require(service.state.account(personal))
        let m = AccountCardModel.make(a, activeID: work, activity: .idle, canSwitch: service.canSwitch, settings: service.settings, now: t0)
        #expect(m.isActive && m.plan == "Max 20×" && m.initials == "W")
        #expect(m.windows.count == 2)
        #expect(m.windows[0].fraction == 0.64 && m.windows[0].line == 0.9 && m.windows[1].line == 0.95)
        #expect(m.windows[0].caption == AccountStrings.resets(AccountFormat.time(t0.addingTimeInterval(3 * 3600), now: t0)))
        #expect(m.age == nil)
        // At the limit: when it comes back, not when it resets; no weekly limit: a quiet line in place of the weekly bar
        // (fix/v2-accounts-menubar); an old reading says so.
        let n = AccountCardModel.make(b, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0)
        #expect(n.windows.count == 2 && !n.windows[1].hasLimit && n.windows[1].label == AccountStrings.noWeeklyLimit && n.windows[1].percentText.isEmpty)
        #expect(n.windows[0].caption == AccountStrings.backIn(AccountFormat.duration(2 * 3600)))
        #expect(n.age != nil && n.canSwitch && !n.isActive)
        // Without a reading both bars are there, empty.
        var c = b
        c.usage = nil
        let e = AccountCardModel.make(c, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0)
        #expect(e.windows.count == 2 && e.windows.allSatisfy { $0.fraction == nil && $0.percentText == "–" })
    }

    @Test func phases() throws {
        let (service, work, personal) = demoService()
        var b = try #require(service.state.account(personal))
        #expect(AccountCardModel.make(b, activeID: work, activity: .switching(personal), canSwitch: true, settings: service.settings, now: t0).phase == .switching)
        #expect(AccountCardModel.make(b, activeID: work, activity: .switching(personal), canSwitch: true, settings: service.settings, now: t0).canSwitch == false)
        b.needsSignIn = true
        let m = AccountCardModel.make(b, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0)
        #expect(m.phase == .needsSignIn && !m.canSwitch)
    }

    @Test func theCardsButtonsCallBack() throws {
        let (service, work, personal) = demoService()
        let b = try #require(service.state.account(personal))
        let card = AccountCardView(model: AccountCardModel.make(b, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0), theme: .dark)
        var switched: [AccountID] = [], rotation: [Bool] = []
        card.onSwitch = { switched.append($0) }
        card.onRotation = { rotation.append($1) }
        card.pressSwitchForTesting()
        #expect(switched == [personal])
        card.toggleRotationForTesting()
        #expect(rotation == [false])
        // The active account has no switch button; claude-swap turns it off.
        let a = try #require(service.state.account(work))
        let active = AccountCardView(model: AccountCardModel.make(a, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0), theme: .light)
        active.onSwitch = { switched.append($0) }
        active.pressSwitchForTesting()
        #expect(active.describe().contains("[active]") && active.describe().contains("button -"))
        let blocked = AccountCardView(model: AccountCardModel.make(b, activeID: work, activity: .idle, canSwitch: false, settings: service.settings, now: t0), theme: .dark)
        blocked.onSwitch = { switched.append($0) }
        blocked.pressSwitchForTesting()
        #expect(switched == [personal])
    }

    /// The login in use can die (Claude Code gave it up): its card says so and offers the sign-in, as any other card.
    @Test func theActiveCardOffersTheSignInWhenItsLoginDied() throws {
        let (service, work, _) = demoService()
        var a = try #require(service.state.account(work))
        a.needsSignIn = true
        let card = AccountCardView(model: AccountCardModel.make(a, activeID: work, activity: .idle, canSwitch: true, settings: service.settings, now: t0), theme: .dark)
        var signIn: [AccountID] = []
        card.onSignInAgain = { signIn.append($0) }
        card.pressSwitchForTesting()
        #expect(signIn == [work] && card.noteForTesting?.text == AccountStrings.needsSignIn)
        for width: CGFloat in [300, 380, 520] {
            card.frame = NSRect(x: 0, y: 0, width: width, height: card.preferredHeight(width: width))
            card.layoutSubtreeIfNeeded()
            let frames = card.footerFramesForTesting
            for (i, f) in frames.enumerated() {
                #expect(card.bounds.insetBy(dx: 1, dy: 1).contains(f), "outside at \(width): \(f)")
                for g in frames.dropFirst(i + 1) { #expect(!f.insetBy(dx: 1, dy: 1).intersects(g), "overlap at \(width)") }
            }
        }
    }
}

@Suite("Accounts view: section, menu and island", .serialized)
@MainActor
struct AccountSectionTests {
    @Test func offByDefaultItSaysSo() {
        let (service, _, _) = demoService(enabled: false)
        let section = AccountsSectionView(service: service, theme: .dark)
        section.frame = NSRect(x: 0, y: 0, width: 640, height: 400)
        let text = section.describe()
        #expect(text.contains("empty: \(AccountStrings.offTitle)"))
        #expect(!text.contains("Work"))
        // Off screen nothing ticks.
        #expect(!section.isTickingForTesting)
    }

    @Test func cardsFollowTheService() async throws {
        let (service, work, personal) = demoService()
        service.setActiveForTesting(work)
        let section = AccountsSectionView(service: service, theme: .light)
        section.now = { t0 }
        section.frame = NSRect(x: 0, y: 0, width: 680, height: 500)
        #expect(section.card(work) != nil && section.card(personal) != nil)
        #expect(section.describe().contains("Work <w@example.com> Max 20× [active]"))
        // Two columns at this width, one when narrow.
        #expect(section.preferredHeight(width: 680) < section.preferredHeight(width: 360))
        // The service changes, the section follows (through observation, on the main queue).
        service.rename(personal, to: "Home")
        service.setSwapToolForTesting(true)
        for _ in 0..<50 where !section.describe().contains("Home") { try await Task.sleep(for: .milliseconds(10)) }
        let text = section.describe()
        #expect(text.contains("Home <p@example.com>"))
        #expect(text.contains("banner: \(AccountStrings.swapToolTitle)"))
        #expect(text.contains("auto-switch off (off)"))
        #expect(text.contains("button Switch (off)"))
        // A removed account's card goes.
        await service.remove(personal)
        for _ in 0..<50 where section.card(personal) != nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(section.card(personal) == nil)
    }

    @Test func noticesHaveWords() {
        let (service, work, personal) = demoService()
        let cases: [(AccountService.Notice, Bool)] = [
            (.switched(from: work, to: personal, trigger: .manual), false),
            (.switched(from: work, to: personal, trigger: .fiveHour), false),
            (.switchFailed(personal, .switchFailed(.busy(".claude.lock"))), true),
            (.switchFailed(personal, .switchFailed(.rollbackFailed)), true),
            (.switchFailed(personal, .live(.keychain(.timedOut))), true),
            (.needsSignIn(personal), true), (.added(work), false), (.rescuedLogin, false), (.apiKeyLogin, true), (.keychain, true),
        ]
        for (notice, problem) in cases {
            let text = AccountsSectionView.text(for: notice, service: service)
            #expect(text?.title.isEmpty == false && text?.problem == problem)
        }
        #expect(AccountsSectionView.text(for: .switched(from: work, to: personal, trigger: .fiveHour), service: service)?.title == AccountStrings.autoSwitched("Work", "Personal"))
        // Claude Code's item could not be read: the same words whether the proof or the switch itself found out.
        #expect(AccountsSectionView.text(for: .switchFailed(personal, .live(.keychain(.timedOut))), service: service)?.title == AccountStrings.keychainLocked)
    }

    /// Everybody it could move to has just failed: the auto-switch block says so, as the notice above it does, and not that
    /// it is moving (review of fix/accounts-next-account).
    @Test func thePredictionWhenNobodyCouldBeUsed() {
        let (service, work, personal) = demoService()
        let now = service.now
        var state = service.state
        state.settings.autoSwitch = true
        service.setStateForTesting(state)
        service.setActiveForTesting(work)
        service.setUsageForTesting(work, UsageReading(fiveHour: UsageWindow(percent: 93, resetsAt: now.addingTimeInterval(3600)), weekly: UsageWindow(percent: 20), fetchedAt: now))
        service.setUsageForTesting(personal, UsageReading(fiveHour: UsageWindow(percent: 5, resetsAt: now.addingTimeInterval(3600)), weekly: UsageWindow(percent: 20), fetchedAt: now))
        LanguageScope.$code.withValue("en") {
            #expect(PanelForecast.make(service, now: now).prediction == "Moving to Personal")
            service.setAsideForTesting([personal])
            let forecast = PanelForecast.make(service, now: now)
            #expect(forecast.prediction == "No other account could be used" && forecast.warns)
        }
    }

    /// What the panel says after auto-switch passed over accounts (fix/accounts-next-account), and that it fits two lines
    /// of the panel in every language.
    @Test func noticesOfAccountsPassedOver() {
        let (service, work, personal) = demoService()
        func text(_ notice: AccountService.Notice) -> (title: String, problem: Bool)? { AccountsSectionView.text(for: notice, service: service) }
        let skipped = AccountService.Notice.switched(from: work, to: personal, trigger: .fiveHour, signedOut: [work])
        let refused = AccountService.Notice.switched(from: work, to: personal, trigger: .loginRefused)
        let nobody = AccountService.Notice.noneUsable(signedOut: [personal])
        LanguageScope.$code.withValue("en") {
            #expect(text(skipped)?.title == "Switched to Personal · Work has to sign in again" && text(skipped)?.problem == false)
            #expect(text(refused)?.title == "The login of Work was refused; switched to Personal" && text(refused)?.problem == false)
            #expect(text(nobody)?.title == "No other account could be used · Personal has to sign in again" && text(nobody)?.problem == true)
            #expect(text(.noneUsable(signedOut: []))?.title == "No other account could be used")
            // A dead login chosen by hand says what to do, not that something failed.
            #expect(text(.switchFailed(personal, .needsSignIn))?.title == "Personal has to sign in again")
        }
        for language in AppLanguages.codes {
            LanguageScope.$code.withValue(language) {
                for notice in [skipped, refused, nobody] {
                    let title = text(notice)?.title ?? ""
                    let field = NSTextField(wrappingLabelWithString: title)
                    field.font = AccountStyle.small
                    let line = NSTextField(labelWithString: "X")
                    line.font = AccountStyle.small
                    let height = field.sizeThatFits(NSSize(width: AccountsPanelView.width - 80, height: 1000)).height
                    #expect(height <= 2 * line.fittingSize.height + 1, "\(language): \(title)")
                }
            }
        }
    }

    @Test func theMenu() throws {
        let (service, work, personal) = demoService()
        service.setActiveForTesting(work)
        service.setUsageForTesting(personal, UsageReading(fiveHour: UsageWindow(percent: 12), weekly: UsageWindow(percent: 83), fetchedAt: Date()))
        let rows = AccountMenu.rows(service)
        #expect(rows.map(\.name) == ["Work", "Personal"])
        #expect(rows[0].isActive && !rows[0].enabled && rows[1].enabled)
        #expect(rows[1].usage == AccountStrings.menuUsage(AccountFormat.percent(12), AccountFormat.percent(83)))
        let menu = AccountMenu.make(service, actions: .init(showAccounts: {}, openSettings: {}))
        #expect(menu.items.first?.state == .on && menu.items.first?.isEnabled == false)
        #expect(menu.items.contains { $0.title == AccountStrings.autoSwitch })
        #expect(menu.items.last?.title == AccountStrings.showInPanel + "…")
        // claude-swap: said first, nothing switches.
        service.setSwapToolForTesting(true)
        let blocked = AccountMenu.make(service, actions: .init(showAccounts: {}, openSettings: {}))
        #expect(blocked.items.first?.title == AccountStrings.swapToolTitle)
        #expect(AccountMenu.rows(service).allSatisfy { !$0.enabled })
        // Off: a pointer to the settings, nothing else.
        let (off, _, _) = demoService(enabled: false)
        var opened = false
        let offMenu = AccountMenu.make(off, actions: .init(showAccounts: {}, openSettings: { opened = true }))
        #expect(offMenu.items.count == 2)
        let item = try #require(offMenu.items.last)
        _ = (item.target as? NSObject)?.perform(item.action)
        #expect(opened)
        // "Rules and order…" when the app can open the panel (the island's menu): the order and the rules stay within
        // reach with the menu bar item turned off.
        service.setSwapToolForTesting(false)
        var rulesOpened = false
        let withRules = AccountMenu.make(service, actions: .init(showAccounts: {}, openSettings: {}, showRules: { rulesOpened = true }))
        let rulesItem = try #require(withRules.items.last)
        #expect(rulesItem.title == AccountStrings.rulesAndOrder + "…")
        _ = (rulesItem.target as? NSObject)?.perform(rulesItem.action)
        #expect(rulesOpened)
    }

    @Test func theIslandLine() {
        let (service, work, _) = demoService()
        #expect(AccountIslandLine.make(service) == nil) // no saved account is active
        service.setActiveForTesting(work)
        service.setUsageForTesting(work, UsageReading(fiveHour: UsageWindow(percent: 82), weekly: nil, fetchedAt: Date()))
        let line = AccountIslandLine.make(service)
        #expect(line?.text == AccountStrings.islandLine("Work", AccountFormat.percent(82)))
        #expect(line?.warn == true)
        service.setSwapToolForTesting(true)
        #expect(AccountIslandLine.make(service) == nil)
        let (off, _, _) = demoService(enabled: false)
        #expect(AccountIslandLine.make(off) == nil)
        let view = AccountIslandLineView(theme: .dark)
        view.apply(nil, theme: .dark, animated: false)
        #expect(view.isHidden)
    }
}
