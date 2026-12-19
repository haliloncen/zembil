import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

/// feat/acct-settings (the owner, 2026-12-19: the account cards belong in the settings window's Claude accounts section, not
/// in the agents dashboard): the section in its `.settingsWindow` presentation. It drops what that pane already has (the
/// title, auto-switch's switch, the rules), its empty state offers no Settings, "Change order…" shows with two accounts or
/// more and opens the accounts panel, its height follows the cards and the banner, its two columns come where the window
/// gives them, Tab reaches its buttons and switches in reading order, its cards take the window's shape, and no line of it
/// is cut short in any shipped language at the narrowest widths the window gives it. The service is in memory.
@MainActor
@Suite(.serialized) struct SettingsPresentationTests {
    /// The window's narrowest pane (a 660 pt window: one column) and the narrowest with two columns (550 pt, the pane at
    /// the window's first size: `SettingsWindowMetrics.cardColumns`).
    static let oneColumn: CGFloat = 390
    static let twoColumns: CGFloat = 550

    /// Work active with room, Personal near the line of its 5 hours, Spare signed out (the pictures' accounts).
    static func service(accounts: Int = 3, enabled: Bool = true) -> (AccountService, [AccountID]) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-settings-\(UUID().uuidString)")
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.settingscards", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"), clock: { t0 })
        let service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = enabled
        state.settings.autoSwitch = true
        let all = [("Work", "w@example.com", Plan.Kind.max20x), ("Personal", "p@example.com", .pro), ("Spare", "s@example.com", .max5x)]
        state.accounts = all.prefix(accounts).map {
            Account(id: AccountID($0.0.lowercased()), name: $0.0, identity: AccountIdentity(email: $0.1), plan: Plan(kind: $0.2), needsSignIn: $0.0 == "Spare")
        }
        service.setStateForTesting(state)
        let ids = state.accounts.map(\.id)
        if let first = ids.first { service.setActiveForTesting(first) }
        for (id, (five, week)) in zip(ids, [(34.0, 22.0), (86, 47), (12, 30)]) {
            service.setUsageForTesting(id, UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: t0.addingTimeInterval(2 * 3600 + 50 * 60)),
                                                        weekly: UsageWindow(percent: week, resetsAt: t0.addingTimeInterval(3 * 86400 + 5 * 3600)),
                                                        fetchedAt: t0.addingTimeInterval(-120)))
        }
        return (service, ids)
    }

    /// The section as the settings window makes it, at `width`, in a floating window far off every display.
    static func section(_ service: AccountService, width: CGFloat = 550, order: ((NSRect) -> Void)? = { _ in }) -> (AccountsSectionView, NSWindow) {
        let section = AccountsSectionView(service: service, theme: AccountTheme(isDark: true, accent: AccountTheme.dark.accent, background: 0x1E1E1E,
                                                                              surface: .settingsWindow), presentation: .settingsWindow)
        section.now = { t0 }
        section.twoColumnsFrom = twoColumns
        section.onOpenRules = order
        section.setDisplayOptions(contrast: false, transparency: false, motion: true)
        section.frame = NSRect(x: 0, y: 0, width: width, height: max(1, section.preferredHeight(width: width)))
        let window = offscreenWindow(section, x: -29000, level: .floating)
        section.layoutSubtreeIfNeeded()
        return (section, window)
    }

    /// The settings presentation keeps only the cards and the ways to add one: no title, no auto-switch switch (the pane's
    /// card has it), no rules (on the same page).
    @Test func theWindowsPresentationDropsWhatThePaneHas() throws {
        let (service, _) = Self.service()
        let (section, window) = Self.section(service)
        defer { window.orderOut(nil); window.close() }
        #expect(section.headerForTesting.title == false && section.headerForTesting.autoSwitch == false)
        #expect(!section.describe().contains(AccountStrings.rulesAndOrder) && !section.describe().contains(AccountStrings.autoSwitch))
        #expect(section.describe().contains("[\(AccountStrings.changeOrder)]"))
        // The cards start at the top: nothing of a header above them.
        let first = try #require(section.cardFramesForTesting.first)
        #expect(first.minY == 0)
        #expect(section.cardFramesForTesting.count == 3)
        // Standalone, the same service keeps its header.
        let alone = AccountsSectionView(service: service, theme: .dark)
        alone.frame = NSRect(x: 0, y: 0, width: 550, height: alone.preferredHeight(width: 550))
        alone.layoutSubtreeIfNeeded()
        #expect(alone.headerForTesting.title && alone.headerForTesting.autoSwitch)
    }

    /// No account yet: the sentence and the two ways to add one, no "Settings" (the user is in them). The feature off: the
    /// section shows nothing (the switch above it says so).
    @Test func theEmptyStateOffersNoSettings() {
        let (service, _) = Self.service(accounts: 0)
        let (section, window) = Self.section(service)
        defer { window.orderOut(nil); window.close() }
        let empty = section.emptyForTesting
        #expect(empty.title == AccountStrings.emptyTitle)
        #expect(!empty.settings && empty.add)
        #expect(!section.orderButtonForTesting.shown)
        #expect(!section.describe().contains(AccountStrings.openSettings))
        let (off, _) = Self.service(enabled: false)
        let (quiet, other) = Self.section(off)
        defer { other.orderOut(nil); other.close() }
        #expect(quiet.preferredHeight(width: 550) == 0)
        #expect(quiet.emptyForTesting.title == nil && !quiet.emptyForTesting.settings && !quiet.emptyForTesting.add)
    }

    /// "Change order…" shows with two accounts or more (one account has no order) and only when the app can open the
    /// panel; it hands the app the button's place on the screen.
    @Test func theOrderButtonShowsWithTwoAccountsAndOpensThePanel() throws {
        let (one, _) = Self.service(accounts: 1)
        let (single, w1) = Self.section(one)
        defer { w1.orderOut(nil); w1.close() }
        #expect(!single.orderButtonForTesting.shown)
        let (two, _) = Self.service(accounts: 2)
        var asked: [NSRect] = []
        let (pair, w2) = Self.section(two) { asked.append($0) }
        defer { w2.orderOut(nil); w2.close() }
        #expect(pair.orderButtonForTesting.shown)
        let frame = pair.orderButtonForTesting.frame
        #expect(frame.width > 0 && frame.minX >= -4 && frame.maxX <= pair.bounds.width + 4, "\(frame)")
        pair.pressOrderForTesting()
        let rect = try #require(asked.first)
        #expect(rect.width > 0 && rect.height > 0)
        // Without the app's door the button does not show.
        let (three, _) = Self.service()
        let (orphan, w3) = Self.section(three, order: nil)
        defer { w3.orderOut(nil); w3.close() }
        #expect(!orphan.orderButtonForTesting.shown)
        // (The panel opening through the link, as the app wires it, is RealOpenersTests' and PanelToggleTests' with this
        // presentation: they keep its windows off every display.)
    }

    /// The height follows the cards and the banner: a third account adds a row at one column, the banner adds its height,
    /// and the section says so (`onHeightChange`, which the window answers by measuring the slot again).
    @Test func theHeightFollowsTheCardsAndTheBanner() {
        let (service, ids) = Self.service(accounts: 2)
        let (section, window) = Self.section(service, width: Self.oneColumn)
        defer { window.orderOut(nil); window.close() }
        var heard: [CGFloat] = []
        section.onHeightChange = { heard.append($0) }
        let two = section.preferredHeight(width: Self.oneColumn)
        var state = service.state
        state.accounts.append(Account(id: AccountID("spare"), name: "Spare", identity: AccountIdentity(email: "s@example.com"), plan: Plan(kind: .max5x)))
        service.setStateForTesting(state)
        section.refresh(animated: false)
        let three = section.preferredHeight(width: Self.oneColumn)
        #expect(three > two + 100, "\(two) → \(three)")
        #expect(heard.last.map { abs($0 - three) < 0.5 } == true, "\(heard)")
        // At two columns the third card starts a second row; the first row holds two.
        let wide = section.preferredHeight(width: 600)
        #expect(wide < three)
        service.setSwapToolForTesting(true)
        section.refresh(animated: false)
        let banner = section.preferredHeight(width: Self.oneColumn)
        #expect(banner > three, "the banner adds its height: \(three) → \(banner)")
        #expect(heard.last.map { abs($0 - banner) < 0.5 } == true)
        _ = ids
    }

    /// Two columns where the window gives two (from 550 pt), one below.
    @Test func twoColumnsFromTheWindowsWidth() {
        let (service, _) = Self.service()
        let (section, window) = Self.section(service, width: Self.twoColumns)
        defer { window.orderOut(nil); window.close() }
        let frames = section.cardFramesForTesting
        #expect(frames.count == 3)
        #expect(frames[0].minY == frames[1].minY && frames[1].minX > frames[0].maxX, "\(frames)")
        #expect(frames[2].minY > frames[0].maxY)
        #expect(section.stateLine.contains("columns=2"))
        section.frame.size.width = Self.oneColumn
        section.layoutSubtreeIfNeeded()
        let narrow = section.cardFramesForTesting
        #expect(Set(narrow.map(\.minX)).count == 1 && narrow[1].minY > narrow[0].maxY, "\(narrow)")
        #expect(section.stateLine.contains("columns=1"))
        // The state line names no account and no address.
        for word in ["Work", "Personal", "Spare", "@example.com"] { #expect(!section.stateLine.contains(word)) }
    }

    /// Tab's stops in the cards, in reading order: card by card (row by row), each card's auto-switch switch then its
    /// button, then the ways to add an account, then "Change order…". In the settings window every one takes the keyboard.
    @Test func tabReachesTheCardsInReadingOrder() throws {
        let (service, ids) = Self.service()
        let (section, window) = Self.section(service)
        defer { window.orderOut(nil); window.close() }
        KeyboardFocus.currentEvent = { nil }
        let stops = section.keyViews
        let work = try #require(section.card(ids[0])), personal = try #require(section.card(ids[1])), spare = try #require(section.card(ids[2]))
        // Work is active (no Switch), Personal can be switched to, Spare signs in again.
        #expect(stops.count == 1 + 2 + 2 + 3, "\(stops.map { String(describing: type(of: $0)) })")
        func of(_ card: AccountCardView, _ i: Int) -> Bool { stops[i].isDescendant(of: card) }
        #expect(of(work, 0) && stops[0] is GlassSwitch)
        #expect(of(personal, 1) && stops[1] is GlassSwitch && of(personal, 2) && stops[2] is PillButton)
        #expect(of(spare, 3) && stops[3] is GlassSwitch && of(spare, 4) && stops[4] is PillButton)
        #expect(stops[5] === section.addButton && stops[6] === section.signInButton && stops[7] === section.rulesButton)
        for stop in stops { #expect(stop.acceptsFirstResponder && window.makeFirstResponder(stop), "\(stop)") }
        // Every card keeps its VoiceOver label.
        for card in [work, personal, spare] { #expect(card.isAccessibilityElement() && !(card.accessibilityLabel() ?? "").isEmpty) }
    }

    /// The window's cards: its radius and fill, the panel's unchanged. With the display options pinned off: a style left to
    /// the system reads the Mac's Reduce Transparency, and with it both cards are the same solid grey (the next test).
    @Test func theCardsTakeTheWindowsShape() {
        let plain = DisplayOptions()
        let dark = AccountTheme(isDark: true, accent: AccountTheme.dark.accent, background: 0x1E1E1E, surface: .settingsWindow)
        let window = AccountStyle(theme: dark, options: plain)
        let panel = AccountStyle(theme: .dark, options: plain)
        #expect(window.cardRadius == 16 && panel.cardRadius == 14)
        #expect(window.card != panel.card)
        let light = AccountStyle(theme: AccountTheme(isDark: false, accent: AccountTheme.light.accent, background: 0xF5F5F5, surface: .settingsWindow), options: plain)
        #expect(light.cardRadius == 16)
    }

    /// Reduce Transparency (hosted CI runners have it on): the cards are solid, in the window as in the panel, light and
    /// dark, at rest and under the pointer; the window keeps its radius.
    @Test func withReduceTransparencyTheCardsAreSolid() {
        let solid = DisplayOptions(transparency: true)
        for (dark, background) in [(true, UInt32(0x1E1E1E)), (false, 0xF5F5F5)] {
            let accent = dark ? AccountTheme.dark.accent : AccountTheme.light.accent
            let window = AccountStyle(theme: AccountTheme(isDark: dark, accent: accent, background: background, surface: .settingsWindow), options: solid)
            let panel = AccountStyle(theme: dark ? .dark : .light, options: solid)
            #expect(window.cardRadius == 16 && panel.cardRadius == 14)
            for style in [window, panel] {
                #expect(style.card.alphaComponent == 1 && style.cardHover.alphaComponent == 1, "dark \(dark): \(style.card) \(style.cardHover)")
                #expect(style.sheen.allSatisfy { $0.alpha == 0 })
            }
        }
    }

    /// A button or switch that hid with the keyboard on it (a card's "Switch" once its account is the active one, "Keep"
    /// once pressed) keeps the keyboard until Tab moves on: Space and Return there press nothing (review of
    /// feat/acct-settings: Space pressed the hidden button again). Shown again, they press as before.
    @Test func aHiddenControlTakesNoKeys() throws {
        func key(_ characters: String, _ code: UInt16) throws -> NSEvent {
            try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                          characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
        }
        let space = try key(" ", 49), ret = try key("\r", 36)
        let style = AccountStyle(theme: .dark)
        let holder = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 60))
        let button = PillButton("Switch", kind: .primary, style: style)
        button.takesKeyboard = true
        button.frame = NSRect(x: 8, y: 8, width: 80, height: 24)
        var presses = 0
        button.onPress = { presses += 1 }
        let toggle = GlassSwitch(style: style)
        toggle.frame = NSRect(x: 120, y: 8, width: 28, height: 16)
        var flips = 0
        toggle.onChange = { _ in flips += 1 }
        holder.addSubview(button)
        holder.addSubview(toggle)
        button.keyDown(with: space)
        toggle.keyDown(with: space)
        #expect(presses == 1 && flips == 1, "shown: Space presses")
        button.isHidden = true
        toggle.isHidden = true
        button.keyDown(with: space)
        button.keyDown(with: ret)
        toggle.keyDown(with: space)
        #expect(presses == 1 && flips == 1, "hidden: nothing")
        // Hidden with what holds it (a card that went away) is hidden too.
        button.isHidden = false
        holder.isHidden = true
        button.keyDown(with: ret)
        #expect(presses == 1)
        holder.isHidden = false
        button.keyDown(with: ret)
        #expect(presses == 2, "shown again: Return presses")
    }

    /// A signed-out card's "Sign in again", as "Sign in another account": nothing is begun while no app runs the sign-in
    /// (a demo, a test, a context without `signInAccount`), so neither add button is left dimmed with "Signing in…" until
    /// the service gives up; with the app's door the sign-in begins and goes to it (review of feat/acct-settings).
    @Test func signInAgainWaitsForTheApp() throws {
        let (service, ids) = Self.service()
        let (section, window) = Self.section(service)
        defer { window.orderOut(nil); window.close() }
        let spare = try #require(section.card(ids[2]))
        #expect(spare.describe().contains(AccountStrings.signInAgain), "\(spare.describe())")
        spare.pressSwitchForTesting()
        #expect(service.activity == .idle, "no app: not begun")
        section.refresh(animated: false)
        #expect(section.signInButton.isEnabled && section.addButton.isEnabled)
        var launches = 0
        section.onSignIn = { _ in launches += 1 }
        spare.pressSwitchForTesting()
        #expect(launches == 1 && service.activity == .signingIn)
        service.cancelSignIn()
    }

    /// VoiceOver: in the settings window the group says how many accounts it holds, not "Claude accounts" again under the
    /// pane's heading of that name; on its own it keeps the name.
    @Test func theGroupIsNotNamedTwice() {
        let (service, _) = Self.service()
        let (section, window) = Self.section(service)
        defer { window.orderOut(nil); window.close() }
        #expect(section.accessibilityLabel() == AccountStrings.accountCount(3))
        #expect(section.accessibilityLabel() != AccountStrings.title)
        let alone = AccountsSectionView(service: service, theme: .dark)
        #expect(alone.accessibilityLabel() == AccountStrings.title)
    }

    /// No one-line text is cut short and no button leaves its card or the section, in any shipped language, at the
    /// window's narrowest one-column pane and its narrowest two-column one: the cards' names, plans, windows, states and
    /// buttons, "Save current login", "Sign in another account", "Change order…".
    @Test(arguments: AppLanguages.codes) func theWordsAreWhole(code: String) {
        LanguageScope.$code.withValue(code) {
            for width in [Self.oneColumn, Self.twoColumns] {
                let (service, _) = Self.service()
                let (section, window) = Self.section(service, width: width)
                defer { window.orderOut(nil); window.close() }
                section.frame.size.height = section.preferredHeight(width: width)
                section.layoutSubtreeIfNeeded()
                var cut: [String] = []
                @MainActor func walk(_ v: NSView) {
                    for sub in v.subviews where !sub.isHidden {
                        if let label = sub as? Label, label.maximumNumberOfLines == 1, !label.stringValue.isEmpty, label.fittingWidth - 1 > label.frame.width {
                            cut.append("\(label.stringValue) (\(Int(label.fittingWidth)) > \(Int(label.frame.width)))")
                        }
                        if let button = sub as? PillButton, let parent = button.superview {
                            if button.intrinsicContentSize.width - 1 > button.frame.width || button.frame.minX < -4.5 || button.frame.maxX > parent.bounds.width + 4.5 {
                                cut.append("\(button.text) \(button.frame) in \(parent.bounds.width)")
                            }
                        }
                        walk(sub)
                    }
                }
                walk(section)
                #expect(cut.isEmpty, "\(code) at \(width): \(cut)")
            }
        }
    }
}
