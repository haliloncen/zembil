import AccountKit
@testable import AccountViewKit
import AppKit
import LocaleKit
import Testing
@testable import SettingsKit

/// feat/acct-settings (the owner, 2026-12-19: the account cards belong in the settings window's Claude accounts section,
/// not in the agents dashboard): the section hosts AccountViewKit's own cards right under its switch while the feature is
/// on, sized by width and measured again when the cards or the banner change; Tab walks into them after the switch and on
/// to the menu bar rows; Esc, ⌘W and ⌘1–9 work while one of their controls has the keyboard; they take the window's light
/// or dark, not the terminal's; at the size the window opens at, the switch, three cards in two columns and the ways to
/// add an account are in sight without scrolling. The window is never shown; the service is in memory.
@MainActor @Suite(.english, .serialized) struct SettingsAccountCardsTests {
    private func window(size: CGSize = SettingsWindowMetrics.defaultSize, service: AccountService?, section: SettingsWindowSection = .accounts,
                        model configure: (SettingsModel) -> Void = { $0.claudeAccounts = true }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: SettingsRig.mascots)
        context.showTour = {}
        context.screen = { SettingsRig.screen }
        context.accountService = service
        context.signInAccount = { _ in }
        context.openAccountsPanel = { _ in }
        let model = SettingsModel()
        configure(model)
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = section
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        settleNew(view)
        return (view, window)
    }

    private func surface(_ view: SettingsWindowView, _ label: String) throws -> PointerSurfaceView {
        try #require(view.focusOrder().first { $0.accessibilityLabel() == label }, "\(label)")
    }

    private func key(_ characters: String, _ code: UInt16, _ modifiers: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0, context: nil,
                                      characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
    }

    /// The cards show while the switch is on and the service runs, with one card per account; none while the switch is
    /// off, without a service (demos), while the service does not run (an agent run), or on another section.
    @Test func theSectionHostsTheCardsWhileOn() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service)
        defer { holder.close() }
        let cards = try #require(view.accountCards)
        #expect(cards.presentation == .settingsWindow)
        #expect(cards.cardFramesForTesting.count == 3)
        #expect(cards.window === holder)
        view.model.claudeAccounts = false
        settle(view) { view.accountCards == nil }
        #expect(view.accountCards == nil, "the switch off")
        let (none, h2) = window(service: nil)
        defer { h2.close() }
        #expect(none.accountCards == nil, "no service")
        let (off, _) = SettingsWindowSectionsBTests.accountService()
        var state = off.state
        state.settings.enabled = false
        off.setStateForTesting(state)
        let (quiet, h3) = window(service: off)
        defer { h3.close() }
        #expect(quiet.accountCards == nil, "the service does not run")
        let (elsewhere, h4) = window(service: service, section: .general)
        defer { h4.close() }
        #expect(elsewhere.accountCards == nil, "another section")
    }

    /// The slot is as tall as the cards ask at the pane's width, and grows when an account comes and when the banner
    /// shows; the cards stand right under the switch, the menu bar rows under them. (At the narrowest window: one column,
    /// so that a fourth account is a row of its own.)
    @Test func theHeightFollowsTheCardsAndTheBanner() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(size: SettingsWindowMetrics.minimumSize, service: service)
        defer { holder.close() }
        let cards = try #require(view.accountCards)
        let width = SettingsWindowMetrics.contentWidth(window: SettingsWindowMetrics.minimumSize.width)
        #expect(abs(cards.frame.width - width) < 1, "\(cards.frame.width) vs \(width)")
        #expect(abs(cards.frame.height - cards.preferredHeight(width: width)) < 1)
        let frame = { cards.convert(cards.bounds, to: view.host) }
        let toggle = try surface(view, AccountStrings.switchingTitle).convert(try surface(view, AccountStrings.switchingTitle).bounds, to: view.host)
        let menuBar = try surface(view, AccountStrings.menuBarTitle)
        #expect(frame().minY > toggle.maxY && frame().minY - toggle.maxY < 24, "\(toggle) \(frame())")
        #expect(menuBar.convert(menuBar.bounds, to: view.host).minY > frame().maxY)
        let before = cards.frame.height
        var state = service.state
        state.accounts.append(Account(id: AccountID("side"), name: "Side", identity: AccountIdentity(email: "d@example.com"), plan: Plan(kind: .pro)))
        service.setStateForTesting(state)
        // The section follows the service on the main queue's next turn, which a test on the main actor does not give
        // (AccountViewKit's own tests refresh it the same way); what is tested here is the slot following the section.
        cards.refresh(animated: false)
        settle(view) { cards.frame.height > before + 100 && abs(cards.frame.height - cards.preferredHeight(width: width)) < 1 }
        #expect(cards.frame.height > before + 100, "a fourth account: \(before) → \(cards.frame.height)")
        #expect(abs(cards.frame.height - cards.preferredHeight(width: width)) < 1)
        #expect(menuBar.convert(menuBar.bounds, to: view.host).minY > frame().maxY, "the rows below moved down")
        let four = cards.frame.height
        service.setSwapToolForTesting(true)
        cards.refresh(animated: false)
        settle(view) { cards.frame.height > four && abs(cards.frame.height - cards.preferredHeight(width: width)) < 1 }
        #expect(cards.frame.height > four, "the banner: \(four) → \(cards.frame.height)")
        #expect(abs(cards.frame.height - cards.preferredHeight(width: width)) < 1)
    }

    /// At the size the window opens at, the switch, three cards in two columns and "Save current login" / "Sign in another
    /// account" are in sight without scrolling.
    @Test func theCardsAreInSightAtTheFirstSize() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service)
        defer { holder.close() }
        let cards = try #require(view.accountCards)
        let frames = cards.cardFramesForTesting
        #expect(frames.count == 3 && frames[0].minY == frames[1].minY, "two columns: \(frames)")
        let add = cards.addButton.convert(cards.addButton.bounds, to: view.host)
        let bottom = SettingsWindowMetrics.defaultSize.height - SettingsWindowMetrics.inset - SettingsWindowMetrics.fade
        #expect(add.maxY <= bottom, "the add buttons at \(add.maxY), the page's sight ends at \(bottom)")
        // One column at the narrowest window.
        let (narrow, h2) = window(size: SettingsWindowMetrics.minimumSize, service: service)
        defer { h2.close() }
        let one = try #require(narrow.accountCards).cardFramesForTesting
        #expect(Set(one.map(\.minX)).count == 1, "\(one)")
    }

    /// Tab: the switch, then each card's switch and button row by row, the ways to add, "Change order…", then the menu bar
    /// item's switches; Shift-Tab back. From a card's control Tab goes on through the window's order, not the system's.
    @Test func tabWalksThroughTheCardsBetweenTheSwitchAndTheMenuBarRows() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service) { $0.claudeAccounts = true; $0.accountsMenuBar = true }
        defer { holder.close() }
        let cards = try #require(view.accountCards)
        let stops = cards.keyViews
        #expect(stops.count == 1 + 2 + 2 + 3, "Work: its switch; Personal and Spare: switch and Switch; add, sign in, order")
        let order = view.keyOrder()
        let toggle = try surface(view, AccountStrings.switchingTitle), menuBar = try surface(view, AccountStrings.menuBarTitle)
        let at = { (v: NSView) in order.firstIndex { $0 === v } ?? -1 }
        #expect(at(stops[0]) == at(toggle) + 1, "the first card's switch right after the section's switch")
        #expect(zip(stops, stops.dropFirst()).allSatisfy { at($1) == at($0) + 1 }, "the cards' stops in their own order")
        #expect(at(menuBar) == at(stops[stops.count - 1]) + 1, "the menu bar row right after Change order…")
        // focusOrder keeps the window's own controls only.
        #expect(!view.focusOrder().contains { v in stops.contains { $0 === v } })
        // The keys, as they go.
        let tab = try key("\t", 48), back = try key("\u{19}", 48, .shift)
        toggle.takeFocus(byKeyboard: true)
        #expect(holder.firstResponder === toggle)
        toggle.keyDown(with: tab)
        #expect(holder.firstResponder === stops[0])
        stops[0].keyDown(with: tab)
        #expect(holder.firstResponder === stops[1])
        stops[1].keyDown(with: back)
        #expect(holder.firstResponder === stops[0])
        stops[0].keyDown(with: back)
        #expect(holder.firstResponder === toggle)
        let last = try #require(stops.last)
        #expect(holder.makeFirstResponder(last))
        last.keyDown(with: tab)
        #expect(holder.firstResponder === menuBar)
        menuBar.keyDown(with: back)
        #expect(holder.firstResponder === last)
    }

    /// A card's control that hides with the keyboard on it hands it to the stop that reads next, with its ring (AppKit's
    /// own key view loop sent it back to the first card's switch, or to the window, where Tab did nothing); Tab and
    /// Shift-Tab go on from a control that is no stop any more but still has the keyboard (hidden, or dimmed) from its
    /// place (review of feat/acct-settings). Personal's "Switch" once Personal is the active account, "Sign in another
    /// account" while a sign-in runs, "Keep" once pressed.
    @Test func theKeyboardGoesOnFromAStopThatHidOrWentDim() throws {
        let (service, ids) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service) { $0.claudeAccounts = true; $0.accountsMenuBar = true }
        defer { holder.close() }
        let cards = try #require(view.accountCards)
        let personal = try #require(cards.card(ids[1])), spare = try #require(cards.card(ids[2]))
        let tab = try key("\t", 48), back = try key("\u{19}", 48, .shift), space = try key(" ", 49)
        func focused() -> NSView? { holder.firstResponder as? NSView }
        func isStop(_ v: NSView?) -> Bool { v.map { v in view.keyOrder().contains { $0 === v } } ?? false }
        func update() {
            cards.refresh(animated: false)
            settle(view)
        }

        // (a) Personal's "Switch" with the keyboard on it, then Personal is the active account: the button hides and the
        // keyboard goes to Spare's switch, the stop that reads next, with its ring.
        let stops = cards.keyViews
        #expect(stops.count == 8, "Work: its switch; Personal and Spare: switch and Switch; add, sign in, order")
        let hidden = stops[2]
        #expect(hidden.isDescendant(of: personal) && hidden is PillButton)
        #expect(holder.makeFirstResponder(hidden))
        service.setActiveForTesting(ids[1])
        update()
        #expect(hidden.isHidden, "the active card has no Switch")
        #expect(focused()?.isDescendant(of: spare) == true && focused() is GlassSwitch, "the next stop: \(String(describing: focused()))")
        #expect((focused() as? FocusableControl)?.showsFocusRing == true, "with its ring")
        // Should the hidden button still have the keyboard, Tab and Shift-Tab go on from its place.
        #expect(holder.makeFirstResponder(hidden))
        hidden.keyDown(with: tab)
        #expect(focused()?.isDescendant(of: spare) == true && focused() is GlassSwitch, "Tab: Spare's switch, \(String(describing: focused()))")
        #expect(holder.makeFirstResponder(hidden))
        hidden.keyDown(with: back)
        #expect(focused()?.isDescendant(of: personal) == true && focused() is GlassSwitch, "Shift-Tab: Personal's own switch")

        // (b) "Sign in another account" with the keyboard on it, then a sign-in runs: dimmed, as "Save current login" is.
        func dimSignIn() {
            service.setActivityForTesting(.idle)
            update()
            #expect(holder.makeFirstResponder(cards.signInButton))
            service.setActivityForTesting(.signingIn)
            update()
            #expect(!cards.signInButton.isEnabled && !cards.addButton.isEnabled && focused() === cards.signInButton)
        }
        dimSignIn()
        cards.signInButton.keyDown(with: tab)
        #expect(focused() === cards.rulesButton, "Tab: Change order…, \(String(describing: focused()))")
        dimSignIn()
        cards.signInButton.keyDown(with: back)
        #expect(focused()?.isDescendant(of: spare) == true && isStop(focused()), "Shift-Tab: past the dimmed Save, the last card's last stop")
        service.setActivityForTesting(.idle)
        update()

        // (c) The removal question on Spare: "Keep" pressed from the keyboard hides it, and Remove with it; the keyboard
        // goes on to a stop that shows.
        func keepFromTheKeyboard() throws -> NSView {
            spare.askRemoveForTesting()
            settle(view)
            let keep = try #require(spare.keyViews.first { $0 is PillButton }, "Keep, then Remove")
            #expect(holder.makeFirstResponder(keep))
            keep.keyDown(with: space)
            settle(view)
            #expect(keep.isHidden)
            return keep
        }
        var keep = try keepFromTheKeyboard()
        #expect(focused() !== keep && isStop(focused()) && focused()?.isHiddenOrHasHiddenAncestor == false, "went on: \(String(describing: focused()))")
        #expect(holder.makeFirstResponder(keep))
        keep.keyDown(with: tab)
        #expect(focused() !== keep && isStop(focused()), "Tab went on: \(String(describing: focused()))")
        keep = try keepFromTheKeyboard()
        #expect(holder.makeFirstResponder(keep))
        keep.keyDown(with: back)
        #expect(focused() !== keep && isStop(focused()), "Shift-Tab went back: \(String(describing: focused()))")
    }

    /// Esc, ⌘W and ⌘1–9 while a card's control has the keyboard: the window closes, or goes to the section, as from any of
    /// its own controls. The events go through the window, as the app sends them.
    @Test func theWindowsKeysWorkFromACardsControl() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service)
        holder.close()
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view)
        let window = controller.window
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        settle(view)
        let cards = try #require(view.accountCards)
        for stop in cards.keyViews {
            #expect(window.makeFirstResponder(stop))
            window.sendEvent(try key("\u{1b}", 53))
        }
        #expect(closed == cards.keyViews.count, "Esc from each of the cards' stops")
        let stop = try #require(cards.keyViews.dropFirst().first)
        #expect(window.makeFirstResponder(stop))
        window.sendEvent(try key("w", 13, .command))
        #expect(closed == cards.keyViews.count + 1, "⌘W")
        #expect(window.makeFirstResponder(stop))
        window.sendEvent(try key("1", 18, .command))
        #expect(view.section == .appearance, "⌘1")
    }

    /// The cards take the window's light or dark (the system's appearance, which the window follows), its accent and its
    /// shape, and change with it.
    @Test func theThemeFollowsTheWindowsAppearance() throws {
        let (service, _) = SettingsWindowSectionsBTests.accountService()
        defer { service.stop() }
        let (view, holder) = window(service: service)
        defer { holder.close() }
        holder.appearance = NSAppearance(named: .darkAqua)
        settle(view) { view.accountCards?.theme.isDark == true }
        let cards = try #require(view.accountCards)
        #expect(cards.theme.isDark && cards.theme.surface == .settingsWindow)
        #expect(cards.superview?.appearance?.name == .darkAqua)
        holder.appearance = NSAppearance(named: .aqua)
        settle(view) { view.accountCards?.theme.isDark == false }
        let light = try #require(view.accountCards)
        #expect(light === cards, "the same cards, restyled")
        #expect(!light.theme.isDark)
        #expect(light.superview?.appearance?.name == .aqua)
        #expect(light.theme.background != AccountTheme.dark.background)
    }
}
