import AccountKit
import AppKit
import Foundation
import LocaleKit
import Testing
@testable import AccountViewKit

/// A service on made-up accounts whose clock stands at `t0`: up to five accounts (Work, Personal, Spare, Side, Fifth) in that
/// order.
@MainActor
private func panelService(enabled: Bool = true, accounts: Int = 3, swapTool: Bool = false) -> (AccountService, [AccountID]) {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-panel-\(UUID().uuidString)")
    let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                 vaultService: "works.halil.zembil.test.panel", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                 swapTool: FixedSwapTool(running: swapTool), signInDirectory: dir.appendingPathComponent("signin"),
                                 clock: { t0 })
    let service = AccountService(environment: env)
    let all = [("Work", "w@example.com", Plan.Kind.max20x), ("Personal", "p@example.com", .pro), ("Spare", "s@example.com", .max5x),
               ("Side", "d@example.com", .pro), ("Fifth", "f@example.com", .max5x)]
    var state = AccountsState()
    state.settings.enabled = enabled
    state.settings.autoSwitch = true
    state.accounts = all.prefix(accounts).map { Account(id: AccountID($0.0.lowercased()), name: $0.0, identity: AccountIdentity(email: $0.1), plan: Plan(kind: $0.2)) }
    service.setStateForTesting(state)
    service.setSwapToolForTesting(swapTool)
    return (service, state.accounts.map(\.id))
}

@MainActor
private func reading(_ five: Double?, _ week: Double?, ago: TimeInterval = 120) -> UsageReading {
    UsageReading(fiveHour: five.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval(2 * 3600 + 50 * 60)) },
                 weekly: week.map { UsageWindow(percent: $0, resetsAt: t0.addingTimeInterval(3 * 86400)) }, fetchedAt: t0.addingTimeInterval(-ago))
}

/// A menu bar that is not the screen's: counts the items put on it and taken off.
@MainActor
final class FakeStatusBar: StatusBarHost {
    final class Slot: StatusBarSlot {
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 40, height: 22))
        var slotButton: NSButton? { button }
    }
    private(set) var added = 0, removed = 0
    private(set) var slots: [Slot] = []
    var showing: Int { added - removed }

    func addSlot() -> StatusBarSlot {
        added += 1
        let slot = Slot()
        slots.append(slot)
        return slot
    }

    func removeSlot(_ slot: StatusBarSlot) { removed += 1 }
}

/// WCAG contrast of two sRGB colours.
private func contrast(_ a: NSColor, _ b: NSColor) -> Double {
    func lum(_ c: NSColor) -> Double {
        let c = c.usingColorSpace(.sRGB)!
        func ch(_ v: CGFloat) -> Double { let v = Double(v); return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * ch(c.redComponent) + 0.7152 * ch(c.greenComponent) + 0.0722 * ch(c.blueComponent)
    }
    let (x, y) = (lum(a), lum(b))
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)
}

@Suite("Accounts: menu bar item", .serialized)
@MainActor
struct MenuBarItemTests {
    @Test func eachDisplayShowsItsFigures() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, 17))
        let icon = MenuBarContent.make(service, display: .icon, now: t0)
        #expect(icon.figures.isEmpty && icon.hasActive && icon.fiveHour == 42 && icon.weekly == 17 && icon.shown == .glyph)
        let five = MenuBarContent.make(service, display: .fiveHour, now: t0)
        #expect(five.figures == [AccountFormat.percent(42)] && five.shown == .single(.fiveHour))
        let week = MenuBarContent.make(service, display: .weekly, now: t0)
        #expect(week.figures == [AccountFormat.percent(17)] && week.shown == .single(.weekly) && week.ringKind == .weekly)
        let both = MenuBarContent.make(service, display: .both, now: t0)
        #expect(both.figures == [AccountFormat.percent(42), AccountFormat.percent(17)] && both.shown == .stacked)
        let auto = MenuBarContent.make(service, display: .automatic, now: t0)
        #expect(auto.figures == both.figures && auto.shown == .stacked, "an account with both windows: both figures")
        let bars = MenuBarContent.make(service, display: .bars, now: t0)
        #expect(bars.figures.isEmpty && bars.fiveHour == 42 && bars.shown == .bars([.fiveHour, .weekly]))
        // VoiceOver hears the numbers in every display.
        for content in [icon, five, week, both, auto, bars] {
            #expect(content.accessibility == AccountStrings.itemLabel("Work", AccountFormat.percent(42), AccountFormat.percent(17)))
            #expect(content.isTemplate)
        }
        #expect(MenuBarDisplay.standard == .automatic)
        #expect(MenuBarDisplay.allCases.map(\.label) == [AccountStrings.displayAutomatic, AccountStrings.displayFiveHour, AccountStrings.week, AccountStrings.displayBoth,
                                                          AccountStrings.displayBars, AccountStrings.displayIcon])
        // The settings file's names: the four of accounts2 kept theirs.
        #expect(MenuBarDisplay.allCases.map(\.rawValue) == ["automatic", "fiveHour", "weekly", "both", "bars", "icon"])
    }

    @Test func colourOnlyWarns() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(89, 50))
        #expect(MenuBarContent.make(service, display: .both, now: t0).isTemplate)
        service.setUsageForTesting(ids[0], reading(90, 50))
        let near = MenuBarContent.make(service, display: .both, now: t0)
        #expect(!near.isTemplate && near.fiveTone == .warning && near.weekTone == .normal)
        service.setUsageForTesting(ids[0], reading(100, 96))
        let full = MenuBarContent.make(service, display: .both, now: t0)
        #expect(full.fiveTone == .full && full.weekTone == .warning)
        // The lines are the rules' own: a lower 5-hour line warns sooner.
        var rules = service.settings.rules
        rules.fiveHourLine = 70
        service.setRules(rules)
        service.setUsageForTesting(ids[0], reading(75, 10))
        #expect(MenuBarContent.make(service, display: .fiveHour, now: t0).fiveTone == .warning)
        // Readable on both bars: at least 4.5 : 1 against a light and a dark menu bar.
        let lightBar = NSColor(srgbRed: 0.94, green: 0.94, blue: 0.94, alpha: 1), darkBar = NSColor(srgbRed: 0.13, green: 0.13, blue: 0.14, alpha: 1)
        for tone in [MenuBarContent.Tone.warning, .full] {
            let onLight = MenuBarArt.warningColor(tone, dark: false)!, onDark = MenuBarArt.warningColor(tone, dark: true)!
            #expect(contrast(onLight, lightBar) >= 4.5, "\(tone) light \(contrast(onLight, lightBar))")
            #expect(contrast(onDark, darkBar) >= 4.5, "\(tone) dark \(contrast(onDark, darkBar))")
        }
        #expect(MenuBarArt.warningColor(.normal, dark: true) == nil)
    }

    @Test func withoutAnAccountItIsTheGlyphAndSaysHowToStart() {
        let (service, _) = panelService(accounts: 0)
        let content = MenuBarContent.make(service, display: .both, now: t0)
        #expect(!content.hasActive && content.fiveHour == nil && content.accessibility == AccountStrings.itemLabelNoAccount)
        #expect(content.figures.allSatisfy { $0 == "–" })
        #expect(MenuBarArt.width(content) == MenuBarArt.glyphBox && content.shown == .glyph, "the glyph alone")
        // Feature off, or claude-swap in charge: no account's figures either.
        let (off, offIDs) = panelService(enabled: false)
        off.setActiveForTesting(offIDs[0])
        off.setUsageForTesting(offIDs[0], reading(42, 17))
        #expect(!MenuBarContent.make(off, display: .fiveHour, now: t0).hasActive)
        let (swap, swapIDs) = panelService(swapTool: true)
        swap.setActiveForTesting(swapIDs[0])
        swap.setUsageForTesting(swapIDs[0], reading(42, 17))
        #expect(!MenuBarContent.make(swap, display: .fiveHour, now: t0).hasActive)
    }

    /// The item keeps its width while the numbers move: the column is as wide as the widest figure, in every language, and a
    /// 5-hour and a weekly figure take the same room (their captions share a column). With a name, the name sets the width,
    /// never the figures. Under 80 pt without a name (a caption, "100%" and the glyph).
    @Test(arguments: ["en", "tr", "de", "pl", "ja", "hi"]) func theWidthStaysWhileTheFiguresMove(code: String) {
        LanguageScope.$code.withValue(code) {
            let (service, ids) = panelService()
            service.setActiveForTesting(ids[0])
            for showsName in [false, true] {
                for display in MenuBarDisplay.allCases {
                    var widths = Set<CGFloat>()
                    for v in stride(from: 0.0, through: 100, by: 1) {
                        let text = AccountFormat.percent(v)
                        #expect(MenuBarArt.measure(text, MenuBarArt.figureFont) <= MenuBarArt.figuresWidth(.single(.fiveHour)) + 0.5, "\(code) \(text)")
                        #expect(MenuBarArt.measure(text, MenuBarArt.stackedFont) <= MenuBarArt.figuresWidth(.stacked) + 0.5, "\(code) \(text)")
                        service.setUsageForTesting(ids[0], reading(v, 100 - v))
                        widths.insert(MenuBarArt.width(MenuBarContent.make(service, display: display, showsName: showsName, now: t0)))
                    }
                    #expect(widths.count == 1, "\(code) \(display) \(widths)")
                    if !showsName { #expect((widths.first ?? 0) <= 80, "\(code) \(display) \(widths)") }
                }
            }
            #expect(MenuBarArt.partWidth(.single(.fiveHour)) == MenuBarArt.partWidth(.single(.weekly)))
            #expect(MenuBarArt.partWidth(.glyph) == 0 && MenuBarArt.partWidth(.single(.fiveHour)) > MenuBarArt.partWidth(.bars([.fiveHour, .weekly])))
        }
    }

    /// The item draws again only when what it shows changes: a reading, the active account, the display; a fetch time or a
    /// renamed spare account does not.
    @Test func itRedrawsOnlyOnChange() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, 17))
        let item = AccountStatusItem(service: service, panel: AccountsPanelController(view: AccountsPanelView(service: service, theme: .dark)), host: FakeStatusBar())
        item.now = { t0 }
        #expect(!item.isShown)
        item.update()
        #expect(item.drawCount == 1)
        item.update()
        service.rename(ids[2], to: "Spare 2")
        item.update()
        #expect(item.drawCount == 1)
        service.setUsageForTesting(ids[0], reading(43, 17))
        item.update()
        #expect(item.drawCount == 2)
        service.setActiveForTesting(ids[1])
        item.update()
        #expect(item.drawCount == 3 && item.shown?.fiveHour == nil)
        item.display = .bars
        #expect(item.drawCount == 4 && item.shown?.display == .bars)
    }

    /// An account at its weekly limit cannot work: where the week has no figure of its own (the glyph alone, the default
    /// 5-hour figure) the glyph and the figure take the worse tone, and VoiceOver says the limit (accounts2 check).
    @Test func aFullWeekIsNeverCalm() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(30, 100))
        for display in [MenuBarDisplay.icon, .fiveHour] {
            let content = MenuBarContent.make(service, display: display, now: t0)
            #expect(!content.isTemplate, "\(display)")
            #expect(content.ringTone == .full && content.fiveTone == .normal && content.weekTone == .full)
            #expect(content.accessibility.hasSuffix(", " + AccountStrings.stateAtLimit))
        }
        // The figure in the default display is drawn in the warning red.
        let image = try #require(MenuBarArt.picture(MenuBarContent.make(service, display: .fiveHour, now: t0), dark: false))
        let rep = NSBitmapImageRep(cgImage: image)
        var reddish = 0
        for x in 0 ..< rep.pixelsWide { for y in 0 ..< rep.pixelsHigh {
            if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), c.redComponent > 0.55, c.greenComponent < 0.3, c.blueComponent < 0.35 { reddish += 1 }
        } }
        #expect(reddish > 20)
        // A week over its line (not full) warns too; with both figures the week speaks for itself.
        service.setUsageForTesting(ids[0], reading(30, 96))
        #expect(MenuBarContent.make(service, display: .fiveHour, now: t0).ringTone == .warning)
        let both = MenuBarContent.make(service, display: .both, now: t0)
        #expect(both.ringTone == .normal && both.weekTone == .warning && !both.isTemplate)
        #expect(!both.accessibility.contains(AccountStrings.stateAtLimit))
        // Calm when both are calm.
        service.setUsageForTesting(ids[0], reading(30, 40))
        #expect(MenuBarContent.make(service, display: .fiveHour, now: t0).isTemplate)
    }

    /// The figure sits next to the glyph, whatever its length (no loose column on the glyph's side; its caption comes
    /// first); the item's width does not move.
    @Test func theFigureSitsNextToTheGlyph() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        var firstInk: [Int] = []
        for v in [5.0, 42, 100] {
            service.setUsageForTesting(ids[0], reading(v, 10))
            let content = MenuBarContent.make(service, display: .fiveHour, now: t0)
            #expect(MenuBarArt.width(content) == MenuBarArt.glyphBox + MenuBarArt.gap + MenuBarArt.partWidth(.single(.fiveHour)))
            let image = try #require(MenuBarArt.picture(content, dark: true, scale: 1))
            let rep = NSBitmapImageRep(cgImage: image)
            // The first column right of the glyph's box with any light ink in it.
            let start = 10 + Int(MenuBarArt.glyphBox) + 1
            let column = (start ..< rep.pixelsWide).first { x in
                (0 ..< rep.pixelsHigh).contains { y in (rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB)?.brightnessComponent ?? 0) > 0.5 }
            }
            firstInk.append(try #require(column))
        }
        // Within a few points of the glyph's box whatever the figure (right-aligned, "5 %" began two digits further).
        for x in firstInk { #expect(x - (10 + Int(MenuBarArt.glyphBox)) <= 6, "\(firstInk)") }
    }

    /// The pictures: a template glyph is drawn in black for the system to tint; the warning colours show as drawn.
    @Test func thePictureShowsTheWarning() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(100, 40))
        let content = MenuBarContent.make(service, display: .fiveHour, now: t0)
        let image = try #require(MenuBarArt.picture(content, dark: true))
        #expect(image.width > 0 && image.height > 0)
        let rep = NSBitmapImageRep(cgImage: image)
        var reddish = 0
        for x in 0 ..< rep.pixelsWide { for y in 0 ..< rep.pixelsHigh {
            if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), c.redComponent > 0.8, c.greenComponent < 0.6, c.blueComponent < 0.6 { reddish += 1 }
        } }
        #expect(reddish > 20)
    }
}

@Suite("Accounts: panel", .serialized)
@MainActor
struct AccountsPanelTests {
    /// As in the app, something opens the rules ("Rules ›" shows) unless `opensRules` is false.
    private func panel(_ service: AccountService, theme: AccountTheme = .dark, opensRules: Bool = true) -> AccountsPanelView {
        let view = AccountsPanelView(service: service, theme: theme)
        view.now = { t0 }
        if opensRules { view.onOpenRules = {} }
        view.stillGlass = true
        view.setDisplayOptions(contrast: false, transparency: false, motion: true)
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        return view
    }

    @Test func rowsFollowThePriorityAndSayTheirState() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(91, 40))
        service.setUsageForTesting(ids[1], reading(100, 60))
        service.setUsageForTesting(ids[2], reading(10, 5, ago: 3600))
        service.setUsageForTesting(ids[2], nil)
        var spare = try #require(service.state.account(ids[2]))
        spare.fetch.lastError = .rateLimited
        var state = service.state
        state.accounts[2] = spare
        service.setStateForTesting(state)
        let view = panel(service)
        #expect(view.rowOrderForTesting == ids)
        let rows = ids.compactMap { view.rowView($0)?.row }
        #expect(rows.map(\.priority) == [1, 2, 3])
        #expect(rows.map(\.state) == [.nearLimit, .atLimit, .error(.rateLimited)])
        #expect(rows[2].stateText == AccountStrings.errorRateLimited)
        #expect(rows[0].card.isActive && view.rowView(ids[0])?.switchButton.isHidden == true)
        #expect(view.rowView(ids[1])?.switchButton.isHidden == false)
        let text = view.describe()
        #expect(text.contains("hero: Work"))
        #expect(text.contains(AccountStrings.resetsIn(AccountFormat.duration(2 * 3600 + 50 * 60))))
        // Standby, needs sign-in, and the plain active state.
        service.setUsageForTesting(ids[0], reading(20, 10))
        service.setUsageForTesting(ids[1], reading(30, 10))
        var personal = try #require(service.state.account(ids[1]))
        personal.needsSignIn = true
        state = service.state
        state.accounts[1] = personal
        service.setStateForTesting(state)
        view.refresh(animated: false)
        let again = ids.compactMap { view.rowView($0)?.row }
        #expect(again.map(\.state) == [.active, .needsSignIn, .error(.rateLimited)])
        #expect(view.rowView(ids[1])?.switchButton.text == AccountStrings.signInAgain)
        personal.needsSignIn = false
        state.accounts[1] = personal
        service.setStateForTesting(state)
        view.refresh(animated: false)
        #expect(view.rowView(ids[1])?.row.state == .standby)
    }

    /// Carrying a card to another place changes the priority; the order is the accounts' own and is kept with them.
    @Test func carryingACardReorders() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        let view = panel(service)
        #expect(view.carryForTesting(ids[2], to: 0))
        #expect(service.accounts.map(\.id) == [ids[2], ids[0], ids[1]])
        #expect(view.rowOrderForTesting == [ids[2], ids[0], ids[1]])
        #expect(view.rowView(ids[2])?.row.priority == 1)
        // VoiceOver's move down and up do the same, one step at a time; past the end is refused.
        let row = try #require(view.rowView(ids[2]))
        let actions = try #require(row.accessibilityCustomActions())
        #expect(actions.map(\.name) == [AccountStrings.moveUp, AccountStrings.moveDown])
        #expect(actions[0].handler?() == false)
        #expect(actions[1].handler?() == true)
        view.refresh(animated: false)
        #expect(service.accounts.map(\.id) == [ids[0], ids[2], ids[1]])
        // A real drag: down on the card, moved two rows' height, let go.
        let window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: AccountsPanelView.width, height: view.preferredHeight()),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.frame = window.contentView!.bounds
        view.layoutSubtreeIfNeeded()
        let card = try #require(view.rowView(ids[0]))
        let start = card.convert(NSPoint(x: card.bounds.midX, y: 50), to: nil)
        func event(_ type: NSEvent.EventType, _ dy: CGFloat) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: NSPoint(x: start.x, y: start.y - dy), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        card.mouseDown(with: event(.leftMouseDown, 0))
        for step in 1 ... 10 { card.mouseDragged(with: event(.leftMouseDragged, CGFloat(step) * 24)) }
        card.mouseUp(with: event(.leftMouseUp, 240))
        #expect(service.accounts.map(\.id) == [ids[2], ids[1], ids[0]])
        window.contentView = nil
        window.close()
    }

    /// The auto-switch block (feat/v2-sw-sections-b: the rules are edited in the settings window's Claude accounts section,
    /// whose tests move the rules, step a line with the wheel over it and read the note; before, a page of this panel did):
    /// "Rules ›" asks the app to open them, and shows only when the app listens; the switch is the service's; the summary and
    /// the prediction follow the service's rules. The display choice goes to the app.
    @Test func rulesOpensTheSettingsAndTheBlockFollowsTheService() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(40, 20))
        service.setUsageForTesting(ids[1], reading(5, 5))
        service.setUsageForTesting(ids[2], reading(2, 2))
        // Nothing to open the rules: no "Rules ›", and no room kept for it.
        let alone = panel(service, opensRules: false)
        #expect(!alone.rules.isHidden && alone.rules.rulesDisclosure.isHidden)
        let view = panel(service)
        #expect(!view.rules.isHidden && !view.rules.rulesDisclosure.isHidden)
        #expect(view.preferredHeight() > alone.preferredHeight())
        #expect(view.describe().contains(AccountStrings.wouldMove("Personal", AccountFormat.percent(90), weekly: false)))
        var opened = 0
        view.onOpenRules = { opened += 1 }
        #expect(view.rules.rulesDisclosure.accessibilityPerformPress())
        #expect(opened == 1)
        // The panel no longer has a page of rules: it stays on the accounts, and says nothing of one.
        #expect(!view.describe().contains("page: rules"))
        // The rules change where they are edited (the app hands them to the service): the summary and the prediction follow.
        var rules = service.settings.rules
        rules.fiveHourLine = 89
        service.setRules(rules)
        view.refresh(animated: false)
        #expect(view.describe().contains(AccountStrings.wouldMove("Personal", AccountFormat.percent(89), weekly: false)))
        rules.strategy = .mostRoom
        service.setRules(rules)
        view.refresh(animated: false)
        #expect(view.describe().contains(AccountStrings.wouldMove("Spare", AccountFormat.percent(89), weekly: false)))
        // Auto-switch's switch is the service's, here as in the settings window.
        #expect(service.settings.autoSwitch)
        #expect(view.rules.toggle.accessibilityPerformPress())
        #expect(!service.settings.autoSwitch)
        // The display choice goes to the app.
        var shown: [MenuBarDisplay] = []
        view.onDisplay = { shown.append($0) }
        view.displaySegments.choose(try #require(MenuBarDisplay.allCases.firstIndex(of: .bars)))
        #expect(shown == [.bars] && view.display == .bars)
    }

    /// With four accounts the panel fits a 14-inch MacBook's visible height (about 945 pt, less the panel's 16) in every
    /// shipped language (its rules page, which had to fit too, is the settings window's Claude accounts section now,
    /// feat/v2-sw-sections-b, whose tests fit it). Every account, the active one too, is one line of the same height in
    /// the list (feat/v2-compact-cards; before, the others were 84 pt cards).
    @Test(arguments: AppLanguages.codes) func itFitsALaptopScreen(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = panelService(accounts: 4)
            service.setActiveForTesting(ids[0])
            for (i, id) in ids.enumerated() { service.setUsageForTesting(id, reading(Double(20 + 15 * i), Double(10 + 20 * i))) }
            let view = panel(service)
            let room: CGFloat = 945 - 16
            #expect(view.preferredHeight() <= room, "\(code) accounts \(view.preferredHeight())")
            for id in ids {
                let row = try #require(view.rowView(id))
                #expect(!row.isExpanded && row.preferredHeight == PanelRowView.collapsedHeight && row.frame.height == PanelRowView.collapsedHeight)
            }
            // Five accounts still fit on the accounts page.
            let (five, fiveIDs) = panelService(accounts: 5)
            five.setActiveForTesting(fiveIDs[0])
            #expect(panel(five).preferredHeight() <= room, "\(code) five accounts")
        }
    }

    /// No one-line text is cut short in the panel, in any shipped language: the hero's reset times (the longest durations),
    /// the chips, the hint beside Priority, "Rules ›". (The rule names and values are the settings window's now,
    /// feat/v2-sw-sections-b, whose tests keep them whole.)
    @Test(arguments: AppLanguages.codes) func theWordsAreWhole(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = panelService()
            service.setActiveForTesting(ids[0])
            let long = UsageReading(fiveHour: UsageWindow(percent: 86, resetsAt: t0.addingTimeInterval(2 * 3600 + 50 * 60)),
                                    weekly: UsageWindow(percent: 41, resetsAt: t0.addingTimeInterval(3 * 86400 + 5 * 3600)),
                                    fetchedAt: t0.addingTimeInterval(-120))
            service.setUsageForTesting(ids[0], long)
            service.setUsageForTesting(ids[1], reading(12, 83))
            service.setUsageForTesting(ids[2], reading(30, 20))
            var state = service.state
            state.accounts[2].fetch.lastError = .rateLimited
            service.setStateForTesting(state)
            let view = panel(service)
            var cut: [String] = []
            @MainActor func walk(_ v: NSView) {
                for sub in v.subviews where !sub.isHidden {
                    if let label = sub as? Label, label.maximumNumberOfLines == 1, !label.stringValue.isEmpty,
                       label.fittingWidth - 1 > label.frame.width {
                        cut.append("\(label.stringValue) (\(Int(label.fittingWidth)) > \(Int(label.frame.width)))")
                    }
                    walk(sub)
                }
            }
            view.frame.size.height = view.preferredHeight()
            view.layoutSubtreeIfNeeded()
            walk(view)
            // Each card open in turn (feat/v2-compact-cards): what it says of its windows, its state, its switch and button.
            for id in ids {
                view.setExpanded(id, animated: false)
                view.frame.size.height = view.preferredHeight()
                view.layoutSubtreeIfNeeded()
                walk(view)
            }
            view.setExpanded(nil, animated: false)
            #expect(cut.isEmpty, "\(code): \(cut)")
        }
    }

    /// The times move on once a minute while the panel shows, and only then.
    @Test func theTimesMoveOnWhileItShows() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(40, 20))
        service.setUsageForTesting(ids[1], reading(10, 10))
        var clock = t0
        let view = panel(service)
        view.now = { clock }
        view.refresh(animated: false)
        #expect(!view.isTickingForTesting)
        view.startTicking()
        #expect(view.isTickingForTesting)
        let before = view.describe()
        clock = t0.addingTimeInterval(5 * 60)
        view.tickForTesting()
        let after = view.describe()
        #expect(before != after)
        #expect(after.contains(AccountStrings.resetsIn(AccountFormat.duration(2 * 3600 + 45 * 60))))
        view.stopTicking()
        #expect(!view.isTickingForTesting)
    }

    /// A reading under an hour old says its age to the second, and that age alone moves on each second: "read 10 s ago",
    /// not "1 min" (owner, 2026-12-18). Older readings keep whole minutes and the minute's tick.
    @Test func aYoungReadingSaysItsAgeToTheSecond() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(40, 20, ago: 10))
        service.setUsageForTesting(ids[1], reading(10, 10, ago: 7200))
        var clock = t0
        let view = panel(service)
        view.now = { clock }
        view.refresh(animated: false)
        let account = try #require(service.state.account(ids[0]))
        #expect(PanelRow.lastRead(account, now: t0) == AccountStrings.updatedAgo(AccountFormat.age(10)))
        #expect(AccountFormat.age(10).contains("10") && AccountFormat.age(10) != AccountFormat.duration(10))
        #expect(AccountFormat.age(0.3) == AccountFormat.age(1))
        #expect(AccountFormat.age(7200) == AccountFormat.duration(7200))
        let card = try #require(view.rowView(ids[0]))
        #expect(card.row.lastRead == AccountStrings.updatedAgo(AccountFormat.age(10)))
        #expect(view.describe().contains(AccountStrings.updatedAgo(AccountFormat.age(10))))
        #expect(AccountsPanelView.agesToTheSecond(service, now: t0))
        // The second moves the age on and nothing else: no card moves.
        let frames = ids.compactMap { view.rowView($0)?.frame }
        clock = t0.addingTimeInterval(5)
        view.tickSecondForTesting()
        #expect(card.row.lastRead == AccountStrings.updatedAgo(AccountFormat.age(15)))
        #expect(view.describe().contains(AccountStrings.updatedAgo(AccountFormat.age(15))))
        #expect(ids.compactMap { view.rowView($0)?.frame } == frames)
        // Every reading an hour old or more: the minute is enough.
        service.setUsageForTesting(ids[0], reading(40, 20, ago: 3600))
        #expect(!AccountsPanelView.agesToTheSecond(service, now: t0))
    }

    @Test func refreshKeepsToTheBudget() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        let view = panel(service)
        #expect(view.refreshState == .now)
        var state = service.state
        for i in state.accounts.indices { state.accounts[i].fetch.lastAttemptAt = t0.addingTimeInterval(-10) }
        service.setStateForTesting(state)
        let next = PanelRefresh.make(service, reading: false, now: t0)
        guard case let .at(date) = next else {
            Issue.record("expected a time, got \(next)")
            return
        }
        #expect(date > t0)
        #expect(next.text(now: t0) == AccountStrings.nextRead(AccountFormat.preciseTime(date, now: t0)))
        #expect(PanelRefresh.reading.text(now: t0) == AccountStrings.reading)
    }

    /// The read interval sits in the panel as four choices, 3 minutes the shortest; picking one changes how soon Refresh
    /// may read again, at once (owner, 2026-12-18: clear choices rather than a slider; 2026-12-19: 3 minutes at least).
    @Test func theReadIntervalChoicesMoveRefresh() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        var state = service.state
        for i in state.accounts.indices { state.accounts[i].fetch.lastAttemptAt = t0.addingTimeInterval(-20) }
        service.setStateForTesting(state)
        let view = panel(service)
        #expect(!view.readSegments.isHidden && view.readSegments.frame.height > 0)
        #expect(view.readSegments.choices.count == 4 && view.readSegments.selected == 0)
        #expect(view.readSegments.toolTip == AccountStrings.readIntervalDetail)
        #expect(view.refreshState == .at(t0.addingTimeInterval(160)))
        view.readSegments.onChange?(2)
        #expect(service.state.settings.readEvery == 600)
        #expect(view.refreshState == .at(t0.addingTimeInterval(580)))
        view.readSegments.onChange?(3)
        #expect(service.state.settings.readEvery == 900)
        view.readSegments.onChange?(0)
        #expect(service.state.settings.readEvery == 180)
        #expect(view.refreshState == .at(t0.addingTimeInterval(160)))
        service.stop()
    }

    /// Every choice is whole and never cut, with the caption beside it or over it, in every language.
    @Test func theReadIntervalChoicesFitInEveryLanguage() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let (service, ids) = panelService()
                service.setActiveForTesting(ids[0])
                let view = panel(service)
                let seg = view.readSegments
                #expect(seg.frame.width >= seg.fittingWidth - 0.5 || seg.frame.width >= AccountsPanelView.width - 40, "\(code): \(seg.frame.width) < \(seg.fittingWidth)")
                #expect(seg.scale(width: seg.frame.width) == 1, "\(code): words shrink")
                #expect(Set(seg.choices).count == 4, "\(code): \(seg.choices)")
                service.stop()
            }
        }
    }

    /// "3 dk", "15 dk": every choice reads in every language.
    @Test func theReadIntervalReadsInEveryLanguage() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for v in AccountSettings.readEveryChoices {
                    let text = AccountFormat.interval(v)
                    #expect(!text.isEmpty && text.count <= 18, "\(code) \(v): \(text)")
                }
                #expect(AccountStrings.readIntervalTitle != "Read interval" || code == "en", "\(code)")
            }
        }
    }

    /// Nothing waits: Refresh, even when the panel read the clock a moment before the service would have. The service
    /// read the clock again, microseconds later, and its "now" came back as a next read in the future: the button stayed
    /// off and showed the time of day, a second later again, and so on (owner, 2026-12-18).
    @Test func refreshComesBackWhenNothingWaits() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        for lag in [0.000_001, 0.001, 0.5] {
            #expect(PanelRefresh.make(service, reading: false, now: t0.addingTimeInterval(-lag)) == .now, "panel clock \(lag) s behind")
        }
        // A read 10 s ago: the next one is allowed 3 minutes after it, whatever the clocks.
        var state = service.state
        for i in state.accounts.indices { state.accounts[i].fetch.lastAttemptAt = t0.addingTimeInterval(-10) }
        service.setStateForTesting(state)
        #expect(PanelRefresh.make(service, reading: false, now: t0.addingTimeInterval(-0.001)) == .at(t0.addingTimeInterval(170)))
        service.stop()
    }

    /// "Next read 19:55:21" is never cut, and the title beside it neither, in any language (owner, 2026-12-18: the seconds
    /// turned into "…" when the button had at most half the row).
    @Test func theNextReadIsNeverCut() {
        var need: [(String, CGFloat)] = []
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let (service, ids) = panelService()
                service.setActiveForTesting(ids[0])
                var state = service.state
                for i in state.accounts.indices { state.accounts[i].fetch.lastAttemptAt = t0.addingTimeInterval(-10) }
                service.setStateForTesting(state)
                let view = panel(service)
                view.refresh(animated: false)
                view.layoutSubtreeIfNeeded()
                guard case .at = view.refreshState else {
                    Issue.record("\(code): expected a next read, got \(view.refreshState)")
                    return
                }
                let b = view.refreshButton
                #expect(b.frame.width + 0.5 >= b.intrinsicContentSize.width, "\(code): '\(b.text)' \(b.frame.width) < \(b.intrinsicContentSize.width)")
                #expect(view.title.frame.width + 0.5 >= view.title.fittingWidth, "\(code): title \(view.title.frame.width) < \(view.title.fittingWidth)")
                need.append((code, 16 + 28 + max(view.title.fittingWidth, view.subtitle.fittingWidth) + 6 + b.intrinsicContentSize.width + view.settingsButton.intrinsicContentSize.width + 16))
                service.stop()
            }
        }
        print("next read width need: " + need.sorted { $0.1 > $1.1 }.prefix(5).map { "\($0.0) \(Int($0.1.rounded(.up)))" }.joined(separator: ", "))
    }

    /// Reads come less than a minute apart, so the next one is shown to the second, as each language writes a time
    /// (owner, 2026-12-18: the minute alone kept showing the same minute).
    @Test func theNextReadShowsSeconds() {
        let at = t0.addingTimeInterval(37)
        for code in ["tr", "en", "de", "ja", "ru", "zh-Hans"] {
            LanguageScope.$code.withValue(code) {
                let text = AccountFormat.preciseTime(at, now: t0)
                #expect(text.filter { $0 == ":" }.count == 2, "\(code): \(text)")
                #expect(text != AccountFormat.time(at, now: t0))
                #expect(PanelRefresh.at(at).text(now: t0) == AccountStrings.nextRead(text))
            }
        }
    }

    @Test func emptyAndOff() {
        let (empty, _) = panelService(accounts: 0)
        let e = panel(empty)
        #expect(e.describe().contains("empty: \(AccountStrings.emptyTitle)"))
        #expect(e.rules.isHidden && e.hero.isHidden && !e.signInButton.isHidden)
        let (off, _) = panelService(enabled: false)
        let o = panel(off)
        #expect(o.describe().contains("empty: \(AccountStrings.offTitle)"))
        #expect(o.signInButton.isHidden && o.displaySegments.isHidden)
    }

    /// Every part lies inside the panel at every state and in every shipped language (German and Russian are the longest).
    @Test(arguments: AppLanguages.codes) func everythingFits(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = panelService()
            service.setActiveForTesting(ids[0])
            service.setUsageForTesting(ids[0], reading(91, 97))
            service.setUsageForTesting(ids[1], reading(100, 60))
            var state = service.state
            state.accounts[2].fetch.lastError = .keychain
            state.accounts[2].name = "A rather long account name for the panel"
            service.setStateForTesting(state)
            service.setNoticeForTesting(.unsupportedStorage)
            for theme in [AccountTheme.dark, .light] {
                let view = panel(service, theme: theme)
                func check(_ v: NSView, in container: NSView, _ path: String) {
                    for sub in v.subviews where !sub.isHidden {
                        let r = sub.convert(sub.bounds, to: container)
                        #expect(r.minX >= -0.5 && r.maxX <= container.bounds.width + 0.5, "\(code) \(path)/\(type(of: sub)) \(r)")
                        if !(sub is NSScrollView || sub is NSClipView) { check(sub, in: container, path + "/\(type(of: sub))") }
                        else { check(sub, in: container, path) }
                    }
                }
                // The page at its own height (its rules page is the settings window's now, feat/v2-sw-sections-b).
                view.frame.size.height = view.preferredHeight()
                view.layoutSubtreeIfNeeded()
                #expect(!view.scroll.isHidden)
                check(view, in: view, "panel")
                // The buttons say their whole words; chips and names stay inside their card, closed and open.
                for id in ids {
                    let row = try #require(view.rowView(id))
                    for open in [false, true] {
                        view.setExpanded(open ? id : nil, animated: false)
                        view.frame.size.height = view.preferredHeight()
                        view.layoutSubtreeIfNeeded()
                        if !row.switchButton.isHidden { #expect(row.switchButton.frame.width >= row.switchButton.intrinsicContentSize.width - 0.5) }
                        #expect(row.switchButton.frame.maxX <= row.bounds.width)
                        for sub in row.subviews where !sub.isHidden { #expect(sub.frame.maxY <= row.bounds.height + 0.5, "\(code) \(type(of: sub)) \(sub.frame)") }
                        if open {
                            check(row, in: row, "card-\(id)")
                            for sub in row.details.subviews where !sub.isHidden {
                                #expect(sub.frame.maxY <= row.details.bounds.height + 0.5, "\(code) open \(type(of: sub)) \(sub.frame)")
                            }
                        }
                    }
                }
            }
        }
    }

    @Test func thePanelHangsInsideTheScreen() {
        let screen = NSRect(x: 0, y: 0, width: 1512, height: 944)
        let item = NSRect(x: 1480, y: 950, width: 30, height: 24)
        let f = AccountsPanelController.frame(below: item, height: 700, on: screen)
        #expect(f.maxX <= screen.maxX - 8 && f.width == AccountsPanelView.width)
        #expect(f.maxY <= item.minY && f.minY >= screen.minY)
        let tall = AccountsPanelController.frame(below: item, height: 3000, on: screen)
        #expect(tall.height == screen.height - 16)
        let left = AccountsPanelController.frame(below: NSRect(x: 4, y: 950, width: 30, height: 24), height: 400, on: screen)
        #expect(left.minX == 8)
    }

    /// pack7 integration (the owner, 2026-12-18: a held Esc closed the language list and then the settings): Esc acts once
    /// per press in the panel too: a held Esc closes the panel once (before feat/v2-sw-sections-b, on the panel's rules
    /// page, it went back to the accounts once); its repeats, through `keyDown` or through a control's `cancelOperation`, do
    /// nothing. A new press acts again, through either way. The panel's window is never shown.
    @Test func aHeldEscapeActsOnce() throws {
        let (service, _) = panelService()
        let controller = AccountsPanelController(view: panel(service))
        let window = HangingPanel(contentRect: NSRect(x: -30000, y: 0, width: AccountsPanelView.width, height: 400),
                                  styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        var presses = 0
        window.onEscape = {
            presses += 1
            controller.escape()
        }
        func esc(held: Bool) throws -> NSEvent {
            try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                                          characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: held, keyCode: 53))
        }
        window.keyDown(with: try esc(held: false))
        #expect(presses == 1 && !controller.isOpen)
        for _ in 0 ..< 30 { window.keyDown(with: try esc(held: true)) }
        // The same tail through a control that sends Esc on as cancelOperation (a switch, a choice).
        let repeated = try esc(held: true)
        window.handledEvent = { repeated }
        for _ in 0 ..< 5 { window.cancelOperation(nil) }
        #expect(presses == 1)
        // A new press acts, through either way.
        let pressed = try esc(held: false)
        window.handledEvent = { pressed }
        window.cancelOperation(nil)
        #expect(presses == 2)
        window.handledEvent = { nil }
        window.cancelOperation(nil)
        #expect(presses == 3)
    }
}

@Suite("Accounts: the link's menu bar item", .serialized)
@MainActor
struct AccountsLinkMenuBarTests {
    /// Without a menu bar nothing reaches the screen's; with one (a stand-in here), the item comes and goes with the
    /// switch and the setting, and never in an agent run.
    @Test func theItemFollowsTheSettings() throws {
        let (service, _) = panelService(enabled: false)
        let link = AccountsLink(service: service, mayRun: true)
        link.apply(switchOn: false)
        link.applyMenuBar(on: true, display: .both)
        #expect(!link.showsMenuBarItem && link.statusItem == nil)
        link.apply(switchOn: true)
        #expect(link.showsMenuBarItem && link.statusItem == nil, "no menu bar: no item")
        link.apply(switchOn: false)
        // With a menu bar: on, off by the setting, on again, off with the feature.
        let bar = FakeStatusBar()
        link.statusBar = bar
        link.apply(switchOn: true)
        #expect(bar.showing == 1 && link.statusItem?.isShown == true)
        let item = try #require(link.statusItem)
        #expect(item.display == .both && link.panel?.view.display == .both)
        #expect(bar.slots.first?.button.image != nil && bar.slots.first?.button.accessibilityLabel() == item.shown?.accessibility)
        link.applyMenuBar(on: false, display: .both)
        #expect(bar.showing == 0 && !item.isShown)
        link.applyMenuBar(on: true, display: .bars)
        #expect(bar.showing == 1 && bar.added == 2 && item.display == .bars && link.panel?.view.display == .bars)
        link.apply(switchOn: false)
        #expect(bar.showing == 0)
        // One item and one panel throughout.
        #expect(link.statusItem === item)
        // An agent run: never, whatever the settings say.
        let (agent, _) = panelService(enabled: false)
        let agentLink = AccountsLink(service: agent, mayRun: false)
        let agentBar = FakeStatusBar()
        agentLink.statusBar = agentBar
        agentLink.applyMenuBar(on: true, display: .fiveHour)
        agentLink.apply(switchOn: true)
        #expect(!agentLink.showsMenuBarItem && agentBar.added == 0)
    }

    /// The panel opens from the island's menu and the settings window's "Change order…" too: from the item when it shows,
    /// else below the place that asked, else under the middle of the menu bar.
    @Test func thePanelOpensFromElsewhere() {
        let rect = NSRect(x: 600, y: 900, width: 200, height: 30)
        #expect(AccountsLink.panelPlace(itemShows: true, below: rect) == .item)
        #expect(AccountsLink.panelPlace(itemShows: false, below: rect) == .below(rect))
        #expect(AccountsLink.panelPlace(itemShows: false, below: nil) == .underMenuBar)
        // The standalone section's header shows the way in only when the app can open the panel.
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        let section = AccountsSectionView(service: service, theme: .dark)
        section.frame = NSRect(x: 0, y: 0, width: 520, height: section.preferredHeight(width: 520))
        section.layoutSubtreeIfNeeded()
        #expect(section.rulesButton.isHidden)
        section.onOpenRules = { _ in }
        section.layoutSubtreeIfNeeded()
        #expect(!section.rulesButton.isHidden && section.describe().contains(AccountStrings.rulesAndOrder))
        #expect(section.rulesButton.frame.maxX <= section.bounds.width && section.rulesButton.frame.minX > 40)
    }

    @Test func rulesGoToTheService() {
        let (service, _) = panelService()
        let link = AccountsLink(service: service, mayRun: true)
        var rules = AutoSwitchRules()
        rules.weeklyLine = 80
        rules.strategy = .mostRoom
        link.setRules(rules)
        #expect(service.settings.rules == rules)
    }
}

/// fix/v2-accounts-menubar: accounts differ (the owner, 2026-12-18: some have no 5-hour limit, some no weekly one). The
/// six displays meet the windows an account has; a fixed choice whose window is missing shows the one it has, with its
/// caption, never a 0 % or 100 % for a limit that is not there; the name, when asked for, comes before the figures.
@Suite("Accounts: menu bar item, windows and name", .serialized)
@MainActor
struct MenuBarWindowsTests {
    @Test func whatEachDisplayShowsForEachAccount() {
        typealias S = MenuBarContent.Shown
        let five: [UsageWindowKind] = [.fiveHour], week: [UsageWindowKind] = [.weekly], both = UsageWindowKind.allCases, none: [UsageWindowKind] = []
        let table: [(MenuBarDisplay, [UsageWindowKind]?, S)] = [
            (.automatic, both, .stacked), (.automatic, five, .single(.fiveHour)), (.automatic, week, .single(.weekly)), (.automatic, none, .glyph),
            (.automatic, nil, .stacked),
            (.fiveHour, both, .single(.fiveHour)), (.fiveHour, five, .single(.fiveHour)), (.fiveHour, week, .single(.weekly)), (.fiveHour, none, .glyph),
            (.fiveHour, nil, .single(.fiveHour)),
            (.weekly, both, .single(.weekly)), (.weekly, five, .single(.fiveHour)), (.weekly, week, .single(.weekly)), (.weekly, none, .glyph),
            (.weekly, nil, .single(.weekly)),
            (.both, both, .stacked), (.both, five, .single(.fiveHour)), (.both, week, .single(.weekly)), (.both, none, .glyph), (.both, nil, .stacked),
            (.bars, both, .bars(both)), (.bars, five, .bars(five)), (.bars, week, .bars(week)), (.bars, none, .glyph), (.bars, nil, .bars(both)),
            (.icon, both, .glyph), (.icon, five, .glyph), (.icon, week, .glyph), (.icon, none, .glyph), (.icon, nil, .glyph),
        ]
        for (display, has, shown) in table { #expect(MenuBarContent.shown(display, has: has) == shown, "\(display) \(String(describing: has))") }
    }

    /// A missing window is never a figure or a bar: not 0 %, not 100 %, not "–"; VoiceOver says "no limit" for it.
    @Test func aMissingWindowIsNeverAFigure() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, nil))
        for display in MenuBarDisplay.allCases {
            let c = MenuBarContent.make(service, display: display, now: t0)
            #expect(c.weekly == nil && c.weekTone == .normal && c.ringKind == .fiveHour, "\(display)")
            #expect(c.figures.allSatisfy { $0 == AccountFormat.percent(42) }, "\(display) \(c.figures)")
            #expect(c.accessibility == AccountStrings.itemLabel("Work", AccountFormat.percent(42), AccountStrings.noLimitShort))
            if case let .bars(kinds) = c.shown { #expect(kinds == [.fiveHour]) }
        }
        service.setUsageForTesting(ids[0], reading(nil, 63))
        let weekly = MenuBarContent.make(service, display: .fiveHour, now: t0)
        #expect(weekly.shown == .single(.weekly) && weekly.figures == [AccountFormat.percent(63)] && weekly.ringKind == .weekly)
        #expect(weekly.accessibility == AccountStrings.itemLabel("Work", AccountStrings.noLimitShort, AccountFormat.percent(63)))
        // Without any limit: the glyph alone with a quiet ring.
        service.setUsageForTesting(ids[0], reading(nil, nil))
        for display in MenuBarDisplay.allCases {
            let c = MenuBarContent.make(service, display: display, now: t0)
            #expect(c.shown == .glyph && c.figures.isEmpty && c.ringKind == nil && c.isTemplate, "\(display)")
            #expect(MenuBarArt.width(c) == MenuBarArt.glyphBox)
            #expect(c.accessibility == AccountStrings.itemLabel("Work", AccountStrings.noLimitShort, AccountStrings.noLimitShort))
        }
        // Not read yet: both are assumed, drawn as "–", and VoiceOver says it does not know.
        var state = service.state
        state.accounts[0].usage = nil
        service.setStateForTesting(state)
        let unread = MenuBarContent.make(service, display: .automatic, now: t0)
        #expect(unread.shown == .stacked && unread.figures == ["–", "–"])
        #expect(unread.accessibility == AccountStrings.itemLabel("Work", AccountStrings.unknownShort, AccountStrings.unknownShort))
    }

    /// The tone follows the windows that exist: a weekly-only account at its line warns in the 5-hour display too (it shows
    /// the week there).
    @Test func aWeeklyOnlyAccountWarnsByItsWeek() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(nil, 97))
        for display in MenuBarDisplay.allCases {
            let c = MenuBarContent.make(service, display: display, now: t0)
            #expect(c.weekTone == .warning && c.fiveTone == .normal && !c.isTemplate, "\(display)")
            if display != .icon, display != .bars { #expect(c.ringTone == .warning, "\(display)") }
        }
    }

    /// The tiny captions: two different words in every language, narrow enough for the menu bar.
    @Test(arguments: AppLanguages.codes) func theCaptionsAreShortAndDistinct(code: String) {
        LanguageScope.$code.withValue(code) {
            #expect(AccountStrings.captionFiveHour != AccountStrings.captionWeek, "\(code)")
            #expect(MenuBarArt.captionWidth <= 24, "\(code) \(MenuBarArt.captionWidth)")
        }
    }

    /// Each caption ends right before its figure: the narrower one ("hf" beside "5sa" in Turkish) leaves its room on the
    /// glyph's side, so no gap opens before the weekly figure (the checker of fix/v2-accounts-menubar). The width stays.
    @Test(arguments: ["tr", "en", "de", "ru"]) func theCaptionSitsNextToItsFigure(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            let (service, ids) = panelService()
            service.setActiveForTesting(ids[0])
            var gaps: [CGFloat] = [], widths: [CGFloat] = []
            for (five, week) in [(42.0, nil), (nil, 63.0)] as [(Double?, Double?)] {
                service.setUsageForTesting(ids[0], reading(five, week))
                let c = MenuBarContent.make(service, display: .automatic, now: t0)
                widths.append(MenuBarArt.width(c))
                let scale: CGFloat = 4
                let image = try #require(MenuBarArt.picture(c, dark: true, scale: scale))
                let rep = NSBitmapImageRep(cgImage: image)
                func inked(_ x: Int) -> Bool {
                    (0 ..< rep.pixelsHigh).contains { y in (rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB)?.brightnessComponent ?? 0) > 0.35 }
                }
                // In the picture the item starts 10 pt in; the caption's column starts after the glyph and the gap.
                let column = 10 + MenuBarArt.glyphBox + MenuBarArt.gap
                let captionEnd = try #require((Int(column * scale) ..< Int((column + MenuBarArt.captionWidth + 0.5) * scale)).last(where: inked))
                let figureStart = try #require((Int((column + MenuBarArt.captionWidth + 0.5) * scale) ..< rep.pixelsWide).first(where: inked))
                gaps.append(CGFloat(figureStart - captionEnd) / scale)
            }
            #expect(abs(gaps[0] - gaps[1]) <= 0.75, "\(code): caption to figure \(gaps)")
            #expect(widths[0] == widths[1], "\(code): same width \(widths)")
        }
    }

    /// The name: whole when it fits about 13 average characters, else cut by measure with an ellipsis; wide scripts fit
    /// fewer characters. Never the e-mail. The item's width follows the name, never the figures; VoiceOver hears the whole name.
    @Test func theNameComesFirstAndIsCutByWidth() throws {
        #expect(MenuBarArt.fit(name: "Work") == "Work")
        #expect(MenuBarArt.fit(name: "  Personal work ") == "Personal work", "13 characters fit")
        let long = MenuBarArt.fit(name: "Personal side projects")
        #expect(long.hasSuffix("…") && "Personal side projects".hasPrefix(long.dropLast()))
        #expect(MenuBarArt.measure(long, MenuBarArt.nameFont) <= MenuBarArt.nameLimit)
        #expect(long.count >= 11 && long.count <= 15, "\(long)")
        let japanese = MenuBarArt.fit(name: "個人用アカウントの名前です")
        #expect(japanese.hasSuffix("…") && MenuBarArt.measure(japanese, MenuBarArt.nameFont) <= MenuBarArt.nameLimit)
        #expect(japanese.count < long.count, "measured, not counted: \(japanese)")

        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.rename(ids[0], to: "Personal side projects")
        service.setUsageForTesting(ids[0], reading(42, 17))
        let off = MenuBarContent.make(service, display: .automatic, now: t0)
        #expect(off.name == nil)
        for display in MenuBarDisplay.allCases {
            let c = MenuBarContent.make(service, display: display, showsName: true, now: t0)
            #expect(c.name == long && !(c.name ?? "").contains("@"), "\(display)")
            #expect(c.accessibility.contains("Personal side projects"))
            let nameWidth = ceil(MenuBarArt.measure(long, MenuBarArt.nameFont))
            let part = MenuBarArt.partWidth(c.shown)
            #expect(MenuBarArt.width(c) == MenuBarArt.glyphBox + MenuBarArt.gap + nameWidth + (part > 0 ? MenuBarArt.nameGap + part : 0), "\(display)")
        }
        // Icon only with the name: the glyph and the name.
        let icon = MenuBarContent.make(service, display: .icon, showsName: true, now: t0)
        #expect(icon.shown == .glyph && MenuBarArt.width(icon) > MenuBarArt.glyphBox + MenuBarArt.gap)
        // The picture has ink right of the glyph where the name is drawn.
        let image = try #require(MenuBarArt.picture(icon, dark: true, scale: 1))
        let rep = NSBitmapImageRep(cgImage: image)
        let inked = (10 + Int(MenuBarArt.glyphBox) + 4 ..< rep.pixelsWide - 10).filter { x in
            (0 ..< rep.pixelsHigh).contains { y in (rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB)?.brightnessComponent ?? 0) > 0.5 }
        }
        #expect(inked.count > 30)
    }

    /// The name shows as it is, also one never given (the e-mail's part before "@"): the user switched it on. It used to
    /// show as its initials, which left a one-word name as a lone letter (owner, 2026-12-18). VoiceOver says the whole name.
    @Test func aNameNeverGivenShowsAsItIs() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, 17))
        let email = service.accounts[0].identity.email
        let local = Account.defaultName(for: email)
        for given in [local, "halil", "sam.taylor"] {
            var state = service.state
            state.accounts[0].identity.email = given == "sam.taylor" ? "sam.taylor@example.com" : email
            state.accounts[0].name = given
            service.setStateForTesting(state)
            for display in MenuBarDisplay.allCases {
                let c = MenuBarContent.make(service, display: display, showsName: true, now: t0)
                #expect(c.name == MenuBarArt.fit(name: given), "\(given) in \(display) shows as \(c.name ?? "-")")
                if given.count > 1 { #expect((c.name ?? "").count > 1, "never a lone letter") }
            }
            #expect(MenuBarContent.make(service, display: .automatic, showsName: true, now: t0).accessibility.contains(given))
        }
        service.rename(ids[0], to: "Personal")
        #expect(MenuBarContent.make(service, display: .automatic, showsName: true, now: t0).name == "Personal")
        #expect(MenuBarContent.make(service, display: .automatic, showsName: false, now: t0).name == nil)
    }

    /// The item draws again when the name is switched on or off, and with it shown when the active account is renamed.
    @Test func theItemFollowsTheNameSwitch() {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, 17))
        let item = AccountStatusItem(service: service, panel: AccountsPanelController(view: AccountsPanelView(service: service, theme: .dark)), host: FakeStatusBar())
        item.now = { t0 }
        item.update()
        #expect(item.drawCount == 1 && item.shown?.name == nil)
        item.showsName = true
        #expect(item.drawCount == 2 && item.shown?.name == "Work")
        service.rename(ids[0], to: "Office")
        item.update()
        #expect(item.drawCount == 3 && item.shown?.name == "Office")
    }

    /// A stored display keeps its meaning, but the old default "fiveHour" written before the automatic display came is read
    /// as automatic, once.
    @Test func storedDisplaysMapOneToOneButTheOldDefault() {
        #expect(MenuBarDisplay.stored("fiveHour", marked: false) == .automatic)
        #expect(MenuBarDisplay.stored("fiveHour", marked: true) == .fiveHour)
        for raw in ["icon", "both", "bars", "automatic", "weekly"] {
            #expect(MenuBarDisplay.stored(raw, marked: false)?.rawValue == raw)
            #expect(MenuBarDisplay.stored(raw, marked: true)?.rawValue == raw)
        }
        #expect(MenuBarDisplay.stored(nil, marked: false) == nil && MenuBarDisplay.stored("sparkline", marked: true) == nil)
        #expect(MenuBarDisplay.formerStandard == .fiveHour && MenuBarDisplay.standard == .automatic)
    }

    /// The panel's "Show account name" switch sits under the display choice and tells the app; the link hands the setting
    /// to the item and the panel.
    @Test func thePanelSwitchesTheName() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(42, 17))
        let view = AccountsPanelView(service: service, theme: .dark)
        view.now = { t0 }
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.layoutSubtreeIfNeeded()
        var told: [Bool] = []
        view.onShowsName = { told.append($0) }
        // Beside the caption over the display choice, or on its own line under it; close to it either way.
        let sw = view.nameSwitch.frame, seg = view.displaySegments.frame
        #expect(!view.nameSwitch.isHidden && !view.nameSwitch.isOn && !sw.isEmpty)
        #expect((sw.maxY <= seg.minY && seg.minY - sw.maxY < 12) || (sw.minY >= seg.maxY && sw.minY - seg.maxY < 12), "\(sw) \(seg)")
        #expect(view.nameSwitch.accessibilityLabel() == AccountStrings.showAccountName)
        _ = view.nameSwitch.accessibilityPerformPress()
        #expect(told == [true] && view.showsName && view.describe().contains("+ name"))
        view.showsName = false
        #expect(!view.nameSwitch.isOn && told == [true])

        let link = AccountsLink(service: service, mayRun: true)
        let bar = FakeStatusBar()
        link.statusBar = bar
        link.applyMenuBar(on: true, display: .weekly, showsName: true)
        link.apply(switchOn: true)
        #expect(link.statusItem?.showsName == true && link.statusItem?.display == .weekly)
        #expect(link.panel?.view.showsName == true)
        link.applyMenuBar(on: true, display: .weekly, showsName: false)
        #expect(link.statusItem?.showsName == false && link.panel?.view.showsName == false)
        link.panel?.close(animated: false)
        link.apply(switchOn: false)
        service.stop()
    }
}

/// fix/v2-accounts-menubar: a window the account does not have reads as a quiet line everywhere: the cards, the hero, the
/// island's line, the menu, the forecast and the rules page say so in plain words, never with an empty bar or 0 %.
@Suite("Accounts: missing windows in the views", .serialized)
@MainActor
struct MissingWindowViewTests {
    @Test func cardsSayWhichLimitIsNotThere() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(nil, 63))
        service.setUsageForTesting(ids[1], reading(37, nil))
        service.setUsageForTesting(ids[2], reading(nil, nil))
        func card(_ i: Int) throws -> AccountCardModel {
            AccountCardModel.make(try #require(service.state.account(ids[i])), activeID: ids[0], activity: .idle, canSwitch: true, settings: service.settings, now: t0)
        }
        let work = try card(0), personal = try card(1), spare = try card(2)
        #expect(work.windows.map(\.kind) == [.fiveHour, .weekly] && work.windows.map(\.hasLimit) == [false, true])
        #expect(work.windows[0].label == AccountStrings.noFiveHourLimit && work.windows[0].percentText.isEmpty && work.windows[0].fraction == nil)
        #expect(work.windows[0].caption.isEmpty)
        #expect(personal.windows[1].label == AccountStrings.noWeeklyLimit && !personal.windows[1].hasLimit)
        #expect(spare.windows.allSatisfy { !$0.hasLimit })
        #expect(work.accessibility.contains(AccountStrings.noLimitShort) && !work.accessibility.contains(AccountStrings.unknownShort))
        // An account not read yet still shows both windows as "–": nothing is known to be missing.
        var state = service.state
        state.accounts[2].usage = nil
        service.setStateForTesting(state)
        let unread = try card(2)
        #expect(unread.windows.allSatisfy { $0.hasLimit && $0.percentText == "–" })

        // The dashboard's card: the quiet line, no bar, no figure.
        let view = AccountCardView(model: personal, theme: .dark)
        view.frame = NSRect(x: 0, y: 0, width: 360, height: AccountCardView.height)
        view.apply(personal, animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(view.describe().contains("  " + AccountStrings.noWeeklyLimit + "\n") || view.describe().hasSuffix("  " + AccountStrings.noWeeklyLimit))
    }

    @Test func theHeroAndTheListSayItToo() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(nil, 63))
        service.setUsageForTesting(ids[1], reading(37, nil))
        let hero = try #require(PanelHero.make(service, now: t0))
        #expect(hero.meters.map(\.hasLimit) == [false, true] && hero.meters[0].label == AccountStrings.noFiveHourLimit && hero.meters[0].caption.isEmpty)
        let view = AccountsPanelView(service: service, theme: .dark)
        view.now = { t0 }
        view.stillGlass = true
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        // The quiet line shows; the bar and the figure of that meter do not.
        let meters = view.hero.subviews.compactMap { $0 as? Meter }
        let missing = try #require(meters.first { !$0.hasLimit })
        #expect(!missing.quiet.isHidden && missing.quiet.stringValue == AccountStrings.noFiveHourLimit)
        #expect(missing.bar.isHidden && missing.figure.isHidden && missing.caption.isHidden)
        // The list's one-line card says "no limit" quietly in the week's row; opened, its week is the quiet line.
        let row = try #require(view.rowView(ids[1]))
        #expect(row.usage.rowTexts == ["\(AccountStrings.captionFiveHour) \(AccountFormat.percent(37))", "\(AccountStrings.captionWeek) \(AccountStrings.noLimitShort)"])
        #expect(row.accessibilityLabel()?.contains(AccountStrings.noWeeklyLimit) == true)
        view.setExpanded(ids[1], animated: false)
        view.frame.size.height = view.preferredHeight()
        view.layoutSubtreeIfNeeded()
        let rowMeters = row.meters
        #expect(rowMeters.contains { !$0.hasLimit && $0.quiet.stringValue == AccountStrings.noWeeklyLimit && !$0.quiet.isHiddenOrHasHiddenAncestor })
        #expect(rowMeters.contains { $0.hasLimit && $0.bar.isHidden == false && !$0.amount.stringValue.isEmpty })
        #expect(!showsZeroPercent(view.describe()))
    }

    @Test func theIslandLineShowsWhatTheAccountHas() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(nil, 63))
        let week = try #require(AccountIslandLine.make(service, now: t0))
        #expect(week.kind == .weekly && week.percent == 63 && week.text == AccountStrings.islandLineWeekly("Work", AccountFormat.percent(63)))
        #expect(week.line == service.settings.weeklyLine && !week.warn)
        service.setUsageForTesting(ids[0], reading(nil, nil))
        let none = try #require(AccountIslandLine.make(service, now: t0))
        #expect(none.kind == nil && none.percent == nil && none.text == AccountStrings.islandLineNoLimit("Work") && !none.warn)
        let view = AccountIslandLineView(theme: .dark)
        view.frame = NSRect(x: 0, y: 0, width: 220, height: 18)
        view.apply(none, theme: .dark, animated: false)
        view.layoutSubtreeIfNeeded()
        #expect(view.accessibilityLabel() == none.text)
        let bars = view.subviews.compactMap { $0 as? UsageBar }
        #expect(!bars.isEmpty && bars.allSatisfy { $0.isHidden })
        service.setUsageForTesting(ids[0], reading(81, nil))
        let five = try #require(AccountIslandLine.make(service, now: t0))
        #expect(five.kind == .fiveHour && five.text == AccountStrings.islandLine("Work", AccountFormat.percent(81)) && five.warn)
    }

    @Test func theMenuAndTheForecastSayNoLimit() throws {
        let (service, ids) = panelService()
        service.setActiveForTesting(ids[0])
        service.setUsageForTesting(ids[0], reading(nil, nil))
        service.setUsageForTesting(ids[1], reading(42, nil))
        let rows = AccountMenu.rows(service, now: t0)
        #expect(rows[0].usage == AccountStrings.menuUsage(AccountStrings.noLimitShort, AccountStrings.noLimitShort) && rows[0].isRead)
        #expect(rows[1].usage == AccountStrings.menuUsage(AccountFormat.percent(42), AccountStrings.noLimitShort))
        #expect(rows[2].usage == AccountStrings.menuUsage("–", "–") && !rows[2].isRead)
        #expect(PanelForecast.make(service, now: t0).prediction == AccountStrings.forecastNoLimit)
        #expect(!PanelForecast.make(service, now: t0).warns)
    }
}
