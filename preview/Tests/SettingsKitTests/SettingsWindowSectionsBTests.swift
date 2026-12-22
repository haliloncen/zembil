import AccountKit
import AccountViewKit
import AppKit
import LocaleKit
import SmartKit
import SoundKit
import Testing
@testable import SettingsKit

/// feat/v2-sw-sections-b: Smart links and Claude accounts laid out for the settings window's pane, the auto-switch rules
/// moved there from the accounts panel's rules page, and the Sounds section's twins of the other sections' tests
/// (docs/v2/settingswindow.md). The window's budgets, as `SettingsWindowTests` keeps them for Appearance and Notch: no
/// scrolling at the size the window opens at in every shipped language and the pseudo one, every control inside the
/// pane's column at every width the window allows, two columns read one after the other, the words whole. The rules'
/// own checks are the twins of the panel's (`MenuBarPanelTests`): each rule moves the rules the app hands to the service,
/// a swipe over a rule scrolls the page, every rule fits a laptop's screen with "More" open, the note on the lines. The
/// window is never shown; the accounts' service is one in memory (no keychain, no network, no file).
@MainActor @Suite(.english) struct SettingsWindowSectionsBTests {
    static let screen = SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32))
    static let widths: [CGFloat] = [SettingsWindowMetrics.minimumSize.width, SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.maximumSize.width]
    static let mascots = [MascotChoice(id: "bat", name: "Yarasa", canHang: true), MascotChoice(id: "cat", name: "Tekir"),
                          MascotChoice(id: "flame", name: "Alev"), MascotChoice(id: "zembil", name: "Zembil", canHang: true)]
    static let editors = EditorCatalog.known.map { ($0, URL(filePath: "/Applications/\($0.name).app")) }
    static let t0 = Date(timeIntervalSince1970: 1_790_000_000)

    // MARK: rig

    private func settle(_ view: NSView) {
        for _ in 0 ..< 4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    private func window(_ section: SettingsWindowSection, size: CGSize = SettingsWindowMetrics.defaultSize, service: AccountService? = nil,
                        editors: [(Editor, URL)] = SettingsWindowSectionsBTests.editors, scrollers: NSScroller.Style = .overlay,
                        model configure: (SettingsModel) -> Void = { _ in }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo", "Monaco", "SF Mono"], mascots: Self.mascots)
        context.showTour = {}
        context.sounds = SettingsSoundsTests.catalog
        context.screen = { Self.screen }
        context.smartEditors = editors
        context.accountService = service
        let model = SettingsModel()
        model.mascotID = "bat"
        configure(model)
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = section
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        view.pinScrollers(scrollers)
        settleNew(view)
        return (view, window)
    }

    /// Three accounts in memory, as the panel's tests have them: Work active (40 % of its 5 hours, 20 % of its week),
    /// Personal and Spare with room. Auto-switch on.
    static func accountService(swapTool: Bool = false) -> (AccountService, [AccountID]) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("settings-accounts-\(UUID().uuidString)")
        let now = t0
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.settings", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: swapTool), signInDirectory: dir.appendingPathComponent("signin"), clock: { now })
        let service = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        state.accounts = [("Work", "w@example.com", Plan.Kind.max20x), ("Personal", "p@example.com", .pro), ("Spare", "s@example.com", .max5x)].map {
            Account(id: AccountID($0.0.lowercased()), name: $0.0, identity: AccountIdentity(email: $0.1), plan: Plan(kind: $0.2))
        }
        service.setStateForTesting(state)
        service.setSwapToolForTesting(swapTool)
        let ids = state.accounts.map(\.id)
        service.setActiveForTesting(ids[0])
        for (id, (five, week)) in zip(ids, [(40.0, 20.0), (5, 5), (2, 2)]) {
            service.setUsageForTesting(id, UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: t0.addingTimeInterval(2 * 3600 + 50 * 60)),
                                                        weekly: UsageWindow(percent: week, resetsAt: t0.addingTimeInterval(3 * 86400)), fetchedAt: t0.addingTimeInterval(-120)))
        }
        return (service, ids)
    }

    /// The pane's controls (not the sidebar's list, not its foot), from the window's top left.
    private func paneControls(_ view: SettingsWindowView) -> [(label: String, frame: CGRect)] {
        view.focusOrder().filter { $0.surface.voice.role != .tabGroup && $0.readingGroup != .sidebarFoot }
            .map { ($0.accessibilityLabel() ?? "", $0.convert($0.bounds, to: view.host)) }
    }

    private func control(_ view: SettingsWindowView, _ label: String, role: NSAccessibility.Role? = nil) throws -> PointerSurfaceView {
        try #require(view.focusOrder().first { $0.accessibilityLabel() == label && (role == nil || $0.surface.voice.role == role) }, "\(label)")
    }

    /// The page needs no scrolling (the scroll view says so) and its lowest control stands clear of the fade at its
    /// lower edge, in a window `height` high.
    private func expectNoScrolling(_ view: SettingsWindowView, height: CGFloat = SettingsWindowMetrics.defaultSize.height, _ note: Comment) {
        let bottom = height - SettingsWindowMetrics.inset - SettingsWindowMetrics.fade
        let lowest = paneControls(view).map(\.frame.maxY).max() ?? 0
        #expect(!view.nav.paneScrolls, note)
        #expect(lowest <= bottom, "\(note): lowest \(lowest) under \(bottom)")
    }

    private func lowest(_ view: SettingsWindowView) -> CGFloat { paneControls(view).map(\.frame.maxY).max() ?? 0 }

    /// What the account cards add to the page above the menu bar rows (feat/acct-settings): their slot and its air (12 pt
    /// above, 10 below). The section's budgets from before the cards measure the page without it; the cards' own budget is
    /// `SettingsAccountCardsTests.theCardsAreInSightAtTheFirstSize`.
    private func cardsBlock(_ view: SettingsWindowView) -> CGFloat {
        guard let slot = view.accountCards?.superview else { return 0 }
        return slot.frame.height + 22
    }

    /// `expectNoScrolling` for the page without the account cards: its lowest control, moved up by the cards' block,
    /// stands clear of the fade at the window's lower edge (the page itself scrolls now, the cards above the rows).
    private func expectNoScrollingButForTheCards(_ view: SettingsWindowView, height: CGFloat = SettingsWindowMetrics.defaultSize.height, _ note: Comment) {
        let bottom = height - SettingsWindowMetrics.inset - SettingsWindowMetrics.fade
        let block = cardsBlock(view)
        #expect(block > 100, "\(note): the cards are there")
        #expect(lowest(view) - block <= bottom, "\(note): lowest \(lowest(view)) − cards \(block) under \(bottom)")
    }

    /// Every control inside the pane's column at the window's width, and under the title strip.
    private func expectInsideTheColumn(_ view: SettingsWindowView, _ note: Comment) {
        let (left, column) = column(window: view.bounds.width)
        for (label, frame) in paneControls(view) {
            #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
            #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
        }
    }

    /// Where a line of text the pane shows stands (as VoiceOver finds it), from the window's top left; nil when the pane
    /// does not show it.
    private func text(_ view: SettingsWindowView, _ words: String) -> CGRect? {
        view.textFramesForTesting()[words]
    }

    /// The pane's column at a window's width: its left edge and its width. Centred between the sidebar's card and the
    /// window's edge since feat/v2-sw-sections-a (`SettingsWindowMetrics.columnLeft`).
    private func column(window width: CGFloat) -> (left: CGFloat, width: CGFloat) {
        (SettingsWindowMetrics.columnLeft(window: width), SettingsWindowMetrics.contentWidth(window: width))
    }

    private func language(_ code: String) throws -> SettingsKitStrings.Language {
        try #require(code == "pseudo" ? PseudoLanguage.make() : SettingsKitStrings.Language.shipped(code))
    }

    /// The pseudo language runs with English's formats, as in the surface's tests.
    private func inLanguage(_ code: String, _ body: () throws -> Void) throws {
        let language = try language(code)
        try LanguageScope.$code.withValue(code == "pseudo" ? "en" : code) { try SettingsKitStrings.$language.withValue(language) { try body() } }
    }

    /// A choice control's labels whole at the size its lens gives them (`SettingsSegmentTests`' measure: a weight heavier
    /// than drawn, clear of the lens's mask). Returns the scale the labels are drawn at.
    @discardableResult
    private func expectWholeChoices(_ control: PointerSurfaceView, _ note: Comment) throws -> CGFloat {
        let choices = try #require(control.accessibilityChildren() as? [NSAccessibilityElement], note)
        let labels = choices.map { $0.accessibilityLabel() ?? "" }
        let fit = SegmentFit(labels: SegmentFit.measure(labels, size: 12), width: control.bounds.width)
        let heavy = SegmentFit.measure(labels, size: 12, weight: .semibold)
        for (i, choice) in choices.enumerated() {
            #expect(heavy[i] * fit.scale + 2 * (SegmentFit.mask + 2) <= choice.accessibilityFrame().width + 0.5,
                    "\(note): \(labels[i]) \(heavy[i] * fit.scale) in \(choice.accessibilityFrame().width)")
        }
        return fit.scale
    }

    // MARK: Smart links

    /// The switch, the two choices side by side and the named tiles of every known editor (two rows) need no scrolling at
    /// 820 × 600, in every shipped language and the pseudo one; with four editors, none, and off.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func smartLinksFitsTheFirstSize(language code: String) throws {
        try inLanguage(code) {
            for count in [8, 4, 0] {
                let (view, holder) = window(.smartLinks, editors: Array(Self.editors.prefix(count))) { $0.smartLinks = true }
                defer { holder.close() }
                expectNoScrolling(view, "\(code), \(count) editors")
                expectInsideTheColumn(view, "\(code), \(count) editors")
                if count == 8 { print("Smart links \(code): lowest control \(lowest(view))") }
            }
            let (off, holder) = window(.smartLinks) { $0.smartLinks = false }
            defer { holder.close() }
            expectNoScrolling(off, "\(code), off")
        }
    }

    /// At the narrowest, the first and the widest window, in every shipped language and the pseudo one (the twin of the
    /// surface's `everyControlHasRoom`), every control stands inside the pane's column, under the title strip; "⌘-click
    /// on a folder" beside "Hints on hover" from `twoColumns`, under it below. The choices keep their words.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func smartLinksStandsInThePane(language code: String) throws {
        do {
            try inLanguage(code) {
                for width in Self.widths {
                    let size = CGSize(width: width, height: SettingsWindowMetrics.defaultSize.height)
                    let (view, holder) = window(.smartLinks, size: size) { $0.smartLinks = true }
                    defer { holder.close() }
                    let (left, column) = column(window: width)
                    let note: Comment = "\(code) at \(width)"
                    let controls = paneControls(view)
                    #expect(controls.map(\.label) == [SmartKitStrings.settingTitle, SmartKitStrings.hintsTitle, SmartKitStrings.folderActionTitle], note)
                    for (label, frame) in controls {
                        #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
                        #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
                    }
                    let split = column >= SettingsWindowMetrics.twoColumns
                    let hints = try #require(controls.first { $0.label == SmartKitStrings.hintsTitle }?.frame, note)
                    let folders = try #require(controls.first { $0.label == SmartKitStrings.folderActionTitle }?.frame, note)
                    #expect((folders.minX > left + column / 2 - 1) == split, "\(note): \(folders)")
                    #expect((abs(folders.minY - hints.minY) < 1) == split, "\(note): \(hints) \(folders)")
                }
            }
        }
    }

    /// Each choice's words whole in every shipped language, in two columns at the first size and in one at the narrowest.
    @Test(arguments: AppLanguages.codes) func smartLinksChoicesKeepTheirWords(language code: String) throws {
        try inLanguage(code) {
            for width in [SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.minimumSize.width] {
                let (view, holder) = window(.smartLinks, size: CGSize(width: width, height: 600)) { $0.smartLinks = true }
                defer { holder.close() }
                for title in [SmartKitStrings.hintsTitle, SmartKitStrings.folderActionTitle] {
                    let scale = try expectWholeChoices(try control(view, title), "\(code) at \(width): \(title)")
                    if scale < 1 { print("Smart links \(code) at \(width): \(title) at \(scale)") }
                }
            }
        }
    }

    /// The switch says its sentence, on or off, and as help; on, the choices and the editors come; each choice
    /// writes the model. Its name is not the sidebar's ("Smart links" stands over the pane; the switch says "Smart paths
    /// and links") in any language.
    @Test func theSmartSwitchAndItsChoices() throws {
        let (view, holder) = window(.smartLinks) { $0.smartLinks = false }
        defer { holder.close() }
        let model = view.model
        var toggle = try control(view, SmartKitStrings.settingTitle)
        #expect(toggle.accessibilityHelp() == SmartKitStrings.settingDetail)
        #expect(paneControls(view).map(\.label) == [SmartKitStrings.settingTitle])
        #expect(toggle.accessibilityPerformPress())
        settle(view)
        #expect(model.smartLinks)
        let hints = try control(view, SmartKitStrings.hintsTitle)
        let choices = try #require(hints.accessibilityChildren() as? [NSAccessibilityElement])
        #expect(choices.count == SmartHoverHints.allCases.count)
        for (i, hint) in SmartHoverHints.allCases.enumerated().reversed() {
            #expect(choices[i].accessibilityPerformPress())
            #expect(model.smartHints == hint)
        }
        let folders = try #require(try control(view, SmartKitStrings.folderActionTitle).accessibilityChildren() as? [NSAccessibilityElement])
        for (i, action) in SmartFolderAction.allCases.enumerated().reversed() {
            #expect(folders[i].accessibilityPerformPress())
            #expect(model.smartFolderAction == action)
        }
        toggle = try control(view, SmartKitStrings.settingTitle)
        #expect(toggle.accessibilityHelp() == SmartKitStrings.settingDetail)
        #expect(toggle.accessibilityPerformPress())
        settle(view)
        #expect(!model.smartLinks && paneControls(view).map(\.label) == [SmartKitStrings.settingTitle])
        for code in AppLanguages.codes {
            try inLanguage(code) { #expect(SmartKitStrings.settingTitle != SettingsWindowSection.smartLinks.title, "\(code)") }
        }
    }

    // MARK: Claude accounts

    /// With the feature on, the menu bar item's rows and auto-switch's card ("More" closed, by priority, so that going
    /// back to priority shows too) need no scrolling at 820 × 600 but for the account cards above them (feat/acct-settings:
    /// the cards came into the section and the page scrolls; this budget stays what it was for what it measured), in every
    /// shipped language and the pseudo one.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func accountsFitsTheFirstSize(language code: String) throws {
        try inLanguage(code) {
            let (service, _) = Self.accountService()
            defer { service.stop() }
            let (view, holder) = window(.accounts, service: service) { $0.claudeAccounts = true; $0.accountsMenuBar = true }
            defer { holder.close() }
            expectNoScrollingButForTheCards(view, "\(code)")
            expectInsideTheColumn(view, "\(code)")
            let lines = try #require(text(view, AccountStrings.linesOnlyWhatItHas), "\(code): the note on the lines")
            #expect(lines.maxY - cardsBlock(view) <= SettingsWindowMetrics.defaultSize.height - SettingsWindowMetrics.inset - SettingsWindowMetrics.fade, "\(code): \(lines)")
            print("Claude accounts \(code): lowest control \(lowest(view))")
            let (off, w2) = window(.accounts, service: service) { $0.claudeAccounts = false }
            defer { w2.close() }
            expectNoScrolling(off, "\(code), off")
        }
    }

    /// The twin of the panel's `itFitsALaptopScreen`: with "More" open every rule fits a 14-inch MacBook's visible height
    /// (945 pt) at the window's first width without scrolling but for the account cards above them (feat/acct-settings),
    /// in every shipped language.
    @Test(arguments: AppLanguages.codes) func everyRuleFitsALaptopScreen(language code: String) throws {
        try inLanguage(code) {
            let (service, _) = Self.accountService()
            defer { service.stop() }
            let height: CGFloat = 945
            let (view, holder) = window(.accounts, size: CGSize(width: SettingsWindowMetrics.defaultSize.width, height: height), service: service) {
                $0.claudeAccounts = true; $0.accountsMenuBar = true
            }
            defer { holder.close() }
            let more = try control(view, AccountStrings.more)
            #expect(more.accessibilityPerformPress())
            settle(view)
            #expect(paneControls(view).contains { $0.label == AccountStrings.staleTitle }, "\(code): More opened")
            expectNoScrollingButForTheCards(view, height: height, "\(code), More open")
            print("Claude accounts \(code), More open: lowest control \(lowest(view))")
        }
    }

    /// At the narrowest, the first and the widest window, "More" open, in every shipped language and the pseudo one (the
    /// twin of the surface's `everyControlHasRoom`): every control inside the pane's column, under the title strip; the
    /// note that a line counts only for the limits an account has is there and inside the column too (the twin of the
    /// panel's `theRulesPageSaysALineCountsOnlyWhereItIs`); the lines beside how the next account is chosen from
    /// `twoColumns`, the pause beside the gain.
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func accountsStandsInThePane(language code: String) throws {
        let (service, _) = Self.accountService()
        defer { service.stop() }
        do {
            try inLanguage(code) {
                for width in Self.widths {
                    let (view, holder) = window(.accounts, size: CGSize(width: width, height: 1000), service: service) {
                        $0.claudeAccounts = true; $0.accountsMenuBar = true
                    }
                    defer { holder.close() }
                    #expect(try control(view, AccountStrings.more).accessibilityPerformPress())
                    settle(view)
                    let (left, column) = column(window: width)
                    let note: Comment = "\(code) at \(width)"
                    let controls = paneControls(view)
                    #expect(controls.count == 18, "\(note): \(controls.map(\.label))")
                    for (label, frame) in controls {
                        #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
                        #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
                    }
                    let lines = try #require(text(view, AccountStrings.linesOnlyWhatItHas), "\(note): the note on the lines")
                    #expect(lines.width > 0 && lines.height > 0, "\(note): \(lines)")
                    #expect(lines.minX >= left - 1 && lines.maxX <= left + column + 1 && lines.minY >= SettingsWindowMetrics.titleBar - 0.5,
                            "\(note): the note on the lines \(lines) in \(left)…\(left + column)")
                    let split = column >= SettingsWindowMetrics.twoColumns
                    for (probe, beside) in [(AccountStrings.fiveHourLineTitle, AccountStrings.strategyTitle), (AccountStrings.pauseTitle, AccountStrings.gainTitle)] {
                        let frame = try #require(controls.last { $0.label == probe }?.frame, note)
                        let other = try #require(controls.last { $0.label == beside }?.frame, note)
                        #expect((frame.minX > left + column / 2 - 1) == split, "\(note): \(probe) \(frame)")
                        #expect((frame.minY < other.maxY) == split, "\(note): \(probe) \(frame) beside \(beside) \(other)")
                    }
                }
            }
        }
    }

    /// `accountsStandsInThePane` with a mouse's legacy scrollers (or "Show scroll bars: Always"): with the cards and "More"
    /// open the page scrolls at every width, and the scroller takes 17 pt of the scroll view's clip. The same controls at
    /// the same frames as with a trackpad's overlay scrollers, inside the column and clear of the scroller, and the cards
    /// and the note on the lines where they were (a hosted CI runner, which has no trackpad, saw them 8 pt left of the
    /// column). In English and the pseudo language.
    @Test func accountsStaysPutBesideALegacyScroller() throws {
        let (service, _) = Self.accountService()
        defer { service.stop() }
        for code in ["en", "pseudo"] {
            try inLanguage(code) {
                for width in Self.widths {
                    var pages: [SettingsWindowView] = []
                    var holders: [NSWindow] = []
                    defer { holders.forEach { $0.close() } }
                    for scrollers in [NSScroller.Style.overlay, .legacy] {
                        let (view, holder) = window(.accounts, size: CGSize(width: width, height: 1000), service: service, scrollers: scrollers) {
                            $0.claudeAccounts = true; $0.accountsMenuBar = true
                        }
                        holders.append(holder)
                        #expect(try control(view, AccountStrings.more).accessibilityPerformPress())
                        settle(view)
                        #expect(view.paneScrollViewForTesting?.scrollerStyle == scrollers, "\(code) \(scrollers) at \(width)")
                        pages.append(view)
                    }
                    let (trackpad, mouse) = (pages[0], pages[1])
                    let note: Comment = "\(code) at \(width)"
                    let scroller = try #require(mouse.legacyScrollerFrameForTesting, "\(note): the page scrolls, the legacy scroller takes its room")
                    let (left, column) = column(window: width)
                    let a = paneControls(mouse), b = paneControls(trackpad)
                    #expect(a.count == 18 && a.map(\.label) == b.map(\.label), "\(note): \(a.map(\.label))")
                    for ((label, frame), (_, other)) in zip(a, b) {
                        let moved = max(abs(frame.minX - other.minX), abs(frame.minY - other.minY), abs(frame.width - other.width), abs(frame.height - other.height))
                        #expect(moved <= 0.5, "\(note): \(label) \(frame) with a legacy scroller, \(other) with an overlay one")
                        #expect(frame.maxX <= scroller.minX - 8, "\(note): \(label) \(frame) beside the scroller \(scroller)")
                    }
                    expectInsideTheColumn(mouse, "\(code) at \(width), legacy")
                    let cards = try #require(mouse.accountCards, note), others = try #require(trackpad.accountCards, note)
                    let block = cards.convert(cards.bounds, to: mouse.host), otherBlock = others.convert(others.bounds, to: trackpad.host)
                    #expect(abs(block.minX - otherBlock.minX) <= 0.5 && abs(block.width - otherBlock.width) <= 0.5, "\(note): cards \(block), \(otherBlock)")
                    #expect(block.minX >= left - 1 && block.maxX <= left + column + 1, "\(note): cards \(block) in \(left)…\(left + column)")
                    let lines = try #require(text(mouse, AccountStrings.linesOnlyWhatItHas), note)
                    let otherLines = try #require(text(trackpad, AccountStrings.linesOnlyWhatItHas), note)
                    #expect(abs(lines.minX - otherLines.minX) <= 0.5 && lines.minX >= left - 1 && lines.maxX <= left + column + 1,
                            "\(note): the note on the lines \(lines), \(otherLines) in \(left)…\(left + column)")
                }
            }
        }
    }

    /// No word cut in the section, in any shipped language, at the first width and the narrowest: each rule's name beside
    /// its value in at most two lines (the panel's names are long in some languages: "Przerwa między przełączeniami"),
    /// each choice's labels whole.
    @Test(arguments: AppLanguages.codes) func accountsWordsAreWhole(language code: String) throws {
        try inLanguage(code) {
            let (service, _) = Self.accountService()
            defer { service.stop() }
            for width in [SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.minimumSize.width] {
                let (view, holder) = window(.accounts, size: CGSize(width: width, height: 1000), service: service) {
                    $0.claudeAccounts = true; $0.accountsMenuBar = true
                }
                defer { holder.close() }
                #expect(try control(view, AccountStrings.more).accessibilityPerformPress())
                settle(view)
                let note: Comment = "\(code) at \(width)"
                for title in [AccountStrings.fiveHourLineTitle, AccountStrings.weeklyLineTitle, AccountStrings.gainTitle, AccountStrings.pauseTitle, AccountStrings.staleTitle] {
                    let track = try control(view, title, role: .slider)
                    let field = try control(view, SettingsKitStrings.typeValue(title))
                    let trackFrame = track.convert(track.bounds, to: view.host), fieldFrame = field.convert(field.bounds, to: view.host)
                    // The name, the spacer's least (4) and the row's two gaps of 8 before the value's field.
                    let room = fieldFrame.minX - trackFrame.minX - 20
                    let lines = SettingsSoundsTests.lines(title, size: 13, width: room)
                    #expect(lines <= 2, "\(note): \(title) takes \(lines) lines in \(room)")
                    if lines > 1 { print("Claude accounts \(note): \(title) in two lines in \(room)") }
                    #expect(fieldFrame.maxX <= trackFrame.maxX + 0.5, "\(note): \(title)'s value \(fieldFrame) past its track \(trackFrame)")
                }
                for title in [AccountStrings.menuBarShows, AccountStrings.strategyTitle] {
                    let scale = try expectWholeChoices(try control(view, title), "\(note): \(title)")
                    if scale < 1 { print("Claude accounts \(note): \(title) at \(scale)") }
                }
            }
        }
    }

    /// The twin of the panel's `theRulesEditorChangesTheRules`: each rule writes the model, which the app hands to the
    /// service as before (here as the app's `settingChanged` does); what auto-switch would do next follows; the choice of
    /// how the next account is chosen hides going back to priority; auto-switch's switch is the service's own. Nothing is
    /// told while a slider is dragged.
    @Test func theRulesCardChangesTheRules() throws {
        let (service, _) = Self.accountService()
        defer { service.stop() }
        let (view, holder) = window(.accounts, service: service) { $0.claudeAccounts = true }
        defer { holder.close() }
        let model = view.model
        model.accountRules = service.settings.rules
        var told: [SettingsChange] = []
        let rules: Set<SettingsChange.Setting> = [.accountsFiveHourLine, .accountsWeeklyLine, .accountsStrategy, .accountsReturnToPriority, .accountsMinimumGain,
                                                  .accountsPauseMinutes, .accountsStaleMinutes]
        model.onChange = { change in
            told.append(change)
            if rules.contains(change.setting), !change.isDragging { service.setRules(model.accountRules) }
        }
        #expect(PanelForecast.make(service, now: Self.t0).prediction == AccountStrings.wouldMove("Personal", AutoSwitchRuleText.line(90), weekly: false))
        #expect(try control(view, AccountStrings.fiveHourLineTitle, role: .slider).accessibilityPerformDecrement())
        #expect(model.accountsFiveHourLine == 89 && service.settings.rules.fiveHourLine == 89)
        #expect(PanelForecast.make(service, now: Self.t0).prediction == AccountStrings.wouldMove("Personal", AutoSwitchRuleText.line(89), weekly: false))
        #expect(try control(view, AccountStrings.weeklyLineTitle, role: .slider).accessibilityPerformIncrement())
        #expect(service.settings.rules.weeklyLine == 96)
        // By priority: going back shows; the most room: it goes.
        #expect(paneControls(view).contains { $0.label == AccountStrings.returnTitle })
        #expect(try control(view, AccountStrings.returnTitle).accessibilityPerformPress())
        #expect(!service.settings.rules.returnToPriority)
        let strategy = try #require(try control(view, AccountStrings.strategyTitle).accessibilityChildren() as? [NSAccessibilityElement])
        #expect(strategy.map { $0.accessibilityLabel() ?? "" } == [AccountStrings.byPriority, AccountStrings.mostRoom])
        #expect(strategy[1].accessibilityPerformPress())
        settle(view)
        #expect(service.settings.rules.strategy == .mostRoom)
        #expect(PanelForecast.make(service, now: Self.t0).prediction == AccountStrings.wouldMove("Spare", AutoSwitchRuleText.line(89), weekly: false))
        #expect(!paneControls(view).contains { $0.label == AccountStrings.returnTitle })
        // "More": the gain, the pause and how long a reading counts, in their steps.
        #expect(!paneControls(view).contains { $0.label == AccountStrings.gainTitle })
        #expect(try control(view, AccountStrings.more).accessibilityPerformPress())
        settle(view)
        #expect(try control(view, AccountStrings.gainTitle, role: .slider).accessibilityPerformIncrement())
        #expect(try control(view, AccountStrings.pauseTitle, role: .slider).accessibilityPerformIncrement())
        #expect(try control(view, AccountStrings.staleTitle, role: .slider).accessibilityPerformIncrement())
        #expect(service.settings.rules.minimumGain == 11 && service.settings.rules.cooldown == 6 * 60 && service.settings.rules.staleAfter == 25 * 60)
        #expect(told.allSatisfy { !$0.isDragging })
        // Each value as the panel wrote it.
        #expect(try control(view, AccountStrings.pauseTitle, role: .slider).accessibilityValue() as? String == AutoSwitchRuleText.pause(minutes: 6))
        #expect(AutoSwitchRuleText.pause(minutes: 0) == AccountStrings.noPause)
        // Auto-switch's switch is the service's: off and on again, the model untouched.
        let toggle = try control(view, AccountStrings.autoSwitch)
        #expect(toggle.accessibilityPerformPress())
        #expect(!service.settings.autoSwitch)
        settle(view)
        #expect(try control(view, AccountStrings.autoSwitch).accessibilityPerformPress())
        #expect(service.settings.autoSwitch)
        #expect(!told.contains { $0.setting == .claudeAccounts })
    }

    /// While claude-swap manages the accounts auto-switch's switch waits, as in the panel; without a service the card
    /// shows the rules alone; off, the section is its switch, whose name is not the section's, with its sentence.
    @Test func theCardWithoutAServiceAndOff() throws {
        let (busy, _) = Self.accountService(swapTool: true)
        defer { busy.stop() }
        let (view, holder) = window(.accounts, service: busy) { $0.claudeAccounts = true }
        defer { holder.close() }
        #expect(try control(view, AccountStrings.autoSwitch).accessibilityPerformPress())
        #expect(busy.settings.autoSwitch, "the switch waits while claude-swap runs")
        let (alone, w2) = window(.accounts) { $0.claudeAccounts = true }
        defer { w2.close() }
        let labels = paneControls(alone).map(\.label)
        #expect(!labels.contains(AccountStrings.autoSwitch) && labels.contains(AccountStrings.strategyTitle) && labels.contains(AccountStrings.fiveHourLineTitle), "\(labels)")
        let (off, w3) = window(.accounts) { $0.claudeAccounts = false }
        defer { w3.close() }
        #expect(paneControls(off).map(\.label) == [AccountStrings.switchingTitle])
        let toggle = try control(off, AccountStrings.switchingTitle)
        #expect(toggle.accessibilityHelp() == AccountStrings.settingsDetail)
        #expect(toggle.accessibilityPerformPress())
        #expect(off.model.claudeAccounts)
        for code in AppLanguages.codes {
            try inLanguage(code) {
                #expect(AccountStrings.switchingTitle != SettingsWindowSection.accounts.title && !AccountStrings.switchingTitle.isEmpty, "\(code)")
            }
        }
    }

    /// Tab from the sidebar: the switch, the menu bar item's two switches side by side and what it shows, auto-switch,
    /// then the card's left column (how the next account is chosen, going back), its right (each line's value, then its
    /// track), "More", and the sidebar's foot. The same at the first width and at the narrowest, where the columns stack.
    /// With "More" open its column is read before the pause beside it.
    @Test func accountsTabOrder() throws {
        let S = SettingsKitStrings.self, A = AccountStrings.self
        let (service, _) = Self.accountService()
        defer { service.stop() }
        for width in [SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.minimumSize.width] {
            let (view, holder) = window(.accounts, size: CGSize(width: width, height: 1000), service: service) {
                $0.claudeAccounts = true; $0.accountsMenuBar = true
            }
            defer { holder.close() }
            let head = [S.sidebarSections, A.switchingTitle, A.menuBarTitle, A.showAccountName, A.menuBarShows, A.autoSwitch, A.strategyTitle, A.returnTitle,
                        S.typeValue(A.fiveHourLineTitle), A.fiveHourLineTitle, S.typeValue(A.weeklyLineTitle), A.weeklyLineTitle, A.more]
            let foot = [S.export, S.import, S.tour]
            let order = view.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(order == head + foot, "\(width): \(order)")
            #expect(try control(view, A.more).accessibilityPerformPress())
            settle(view)
            let more = width >= 820 ? [A.gainTitle, A.staleTitle, A.pauseTitle] : [A.gainTitle, A.pauseTitle, A.staleTitle]
            let open = view.focusOrder().compactMap { $0.accessibilityLabel() }
            #expect(open == head + more.flatMap { [S.typeValue($0), $0] } + foot, "\(width): \(open)")
        }
    }

    /// From the keyboard (the twin of the panel's `onTheRulesPageTabStaysOnThePage`, whose page is gone: Tab's order is
    /// `accountsTabOrder`): Return on a focused "More" opens it, and ← steps the focused line down a point.
    @Test func theRulesTakeTheKeyboard() throws {
        let (service, _) = Self.accountService()
        defer { service.stop() }
        let (view, holder) = window(.accounts, service: service) { $0.claudeAccounts = true; $0.accountsMenuBar = true }
        defer { holder.close() }
        func key(_ code: UInt16, _ characters: String) throws -> NSEvent {
            try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                          characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
        }
        let more = try control(view, AccountStrings.more)
        more.takeFocus(byKeyboard: true)
        #expect(holder.firstResponder === more)
        more.keyDown(with: try key(36, "\r"))
        settle(view)
        #expect(paneControls(view).contains { $0.label == AccountStrings.gainTitle }, "Return opened More")
        let line = try control(view, AccountStrings.fiveHourLineTitle, role: .slider)
        line.takeFocus(byKeyboard: true)
        let before = view.model.accountsFiveHourLine
        line.keyDown(with: try key(123, "\u{F702}"))
        #expect(view.model.accountsFiveHourLine == before - 1)
    }

    /// The twin of the panel's `aScrollOverASliderScrollsThePage`: in a window short enough to scroll, a swipe right over
    /// each rule's track scrolls the page and never moves a rule.
    @Test func aSwipeOverARuleScrollsThePage() throws {
        let (service, _) = Self.accountService()
        defer { service.stop() }
        let (view, holder) = window(.accounts, size: SettingsWindowMetrics.minimumSize, service: service) { $0.claudeAccounts = true }
        defer { holder.close() }
        #expect(try control(view, AccountStrings.more).accessibilityPerformPress())
        settle(view)
        #expect(view.nav.paneScrolls)
        let before = view.model.accountRules
        var told = 0
        view.model.onChange = { _ in told += 1 }
        for title in [AccountStrings.fiveHourLineTitle, AccountStrings.weeklyLineTitle, AccountStrings.gainTitle, AccountStrings.pauseTitle, AccountStrings.staleTitle] {
            let track = try control(view, title, role: .slider)
            for _ in 0 ..< 3 {
                let cg = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: -20, wheel2: 0, wheel3: 0))
                track.scrollWheel(with: try #require(NSEvent(cgEvent: cg)))
            }
        }
        #expect(view.model.accountRules == before && told == 0)
    }

    // MARK: Sounds

    /// The twin of `theWideSectionsStandInThePane` for Sounds: at the narrowest, the first and the widest window every
    /// control stands inside the pane's column, under the title strip; Tab goes down the page as it reads. The update's
    /// sound has no row (it is the update's own notice), the accounts' only with the accounts.
    @Test func soundsStandsInThePaneAndReadsDown() throws {
        let S = SettingsKitStrings.self
        for code in ["en", "tr", "de", "ru"] {
            try inLanguage(code) {
                for width in Self.widths {
                    let (view, holder) = window(.sounds, size: CGSize(width: width, height: 1000)) { $0.claudeAccounts = true }
                    defer { holder.close() }
                    let (left, column) = column(window: width)
                    let note: Comment = "\(code) at \(width)"
                    let controls = paneControls(view)
                    let page = Set(SettingsSoundsTests.pageLabels(accounts: true)).subtracting([S.notch])
                    #expect(controls.filter { page.contains($0.label) }.count == page.count, note)
                    for (label, frame) in controls {
                        #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
                        #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
                    }
                    // Down the page: a row's chip, its switch and its name side by side, then the next row.
                    let tops = controls.map(\.frame.midY)
                    #expect(zip(tops, tops.dropFirst()).allSatisfy { $1 >= $0 - 8 }, "\(note): \(tops)")
                    let labels = controls.map(\.label)
                    #expect(!labels.contains(S.name(of: .updateReady)) && !labels.contains(S.soundFor(S.name(of: .updateReady))), note)
                    #expect(labels.contains(S.name(of: .accountSwitched)), note)
                }
            }
        }
        let (without, holder) = window(.sounds) { $0.claudeAccounts = false }
        defer { holder.close() }
        let labels = paneControls(without).map(\.label)
        #expect(!labels.contains(S.name(of: .accountSwitched)) && !labels.contains(S.name(of: .updateReady)))
        #expect(SoundsPage.events(accounts: true) == SoundEvent.allCases.filter { $0 != .updateReady })
    }

    // MARK: pictures

    /// The lane's pictures (off screen, PNG at 2x) when `ZEMBIL_SECTIONS_B_PICTURES` names a folder: Smart links and
    /// Claude accounts in English and Turkish, dark and light, German and Russian dark; the accounts with "More" open.
    /// Without editors: off screen the editors' tiles leave the page above them undrawn, as settings-demo's window
    /// pictures note (installed apps or not); the tiles' layout is the tests' (`smartLinksFitsTheFirstSize`).
    @Test func pictures() throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SECTIONS_B_PICTURES"] else { return }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let (service, _) = Self.accountService()
        defer { service.stop() }
        var made: [String] = []
        for (code, dark) in [("en", true), ("en", false), ("tr", true), ("tr", false), ("de", true), ("ru", true)] {
            try inLanguage(code) {
                for (section, more, height) in [(SettingsWindowSection.smartLinks, false, 600.0), (.accounts, false, 600), (.accounts, true, 860)] {
                    if more, code != "en" && code != "tr" { continue }
                    let (view, holder) = window(section, size: CGSize(width: 820, height: height), service: service, editors: []) {
                        $0.themeID = dark ? "wombat" : "gun"
                        $0.smartLinks = true
                        $0.claudeAccounts = true
                        $0.accountsMenuBar = true
                    }
                    holder.close()
                    view.removeFromSuperview()
                    let controller = SettingsWindowController(view: view)
                    controller.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                    controller.window.setContentSize(CGSize(width: 820, height: height))
                    defer { controller.window.close() }
                    if more { _ = try? control(view, AccountStrings.more).accessibilityPerformPress() }
                    let frame = controller.window.contentView?.superview ?? view
                    for _ in 0 ..< 6 {
                        frame.layoutSubtreeIfNeeded()
                        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    }
                    let name = "\(code)-\(dark ? "dark" : "light")-\(section.rawValue)\(more ? "-more" : "").png"
                    let rep = try #require(Self.bitmap(of: frame))
                    let out = try #require(Self.onDesktop(rep, dark: dark))
                    try #require(out.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
                    made.append(name)
                }
            }
        }
        print("Pictures in \(folder): \(made)")
    }

    static func bitmap(of view: NSView) -> NSBitmapImageRep? {
        let size = view.bounds.size
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = size
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep
    }

    /// The window on a made-up desktop with rounded corners and a shadow, as settings-demo's window pictures have it.
    static func onDesktop(_ window: NSBitmapImageRep, dark: Bool) -> NSBitmapImageRep? {
        let margin: CGFloat = 36, size = CGSize(width: window.size.width + 2 * margin, height: window.size.height + 2 * margin)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = { rep.size = size; return NSGraphicsContext(bitmapImageRep: rep) }() else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let colors = dark ? [NSColor(red: 0.10, green: 0.18, blue: 0.32, alpha: 1), NSColor(red: 0.36, green: 0.22, blue: 0.36, alpha: 1), NSColor(red: 0.62, green: 0.40, blue: 0.34, alpha: 1)]
            : [NSColor(red: 0.74, green: 0.84, blue: 0.95, alpha: 1), NSColor(red: 0.93, green: 0.86, blue: 0.90, alpha: 1), NSColor(red: 0.98, green: 0.90, blue: 0.80, alpha: 1)]
        NSGradient(colors: colors)?.draw(in: CGRect(origin: .zero, size: size), angle: -35)
        let frame = CGRect(x: margin, y: margin, width: window.size.width, height: window.size.height)
        let shape = NSBezierPath(roundedRect: frame, xRadius: 16, yRadius: 16)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = .black.withAlphaComponent(dark ? 0.55 : 0.3)
        shadow.shadowBlurRadius = 24
        shadow.shadowOffset = CGSize(width: 0, height: -10)
        shadow.set()
        NSColor.black.setFill()
        shape.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        shape.addClip()
        window.draw(in: frame)
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.withAlphaComponent(dark ? 0.16 : 0.5).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }
}
