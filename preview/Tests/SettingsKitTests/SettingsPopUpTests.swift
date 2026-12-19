import AppKit
import LocaleKit
import SmartKit
import Testing
@testable import SettingsKit

/// The glass pop-up of the language row (feat/v2-langpicker): keyboard, type to select, pointer, the click outside, and
/// where the list hangs. Events are made by hand and handed to the test's own window, which is never shown. Since
/// feat/v2-settings-window in the settings window's General section (the panel's surface is retired).
@MainActor @Suite struct SettingsPopUpTests {
    private let settle = SettingsLanguageTests.settle

    private func keyEvent(_ code: UInt16, _ characters: String = "", at time: TimeInterval = 0, repeat isARepeat: Bool = false) throws -> NSEvent {
        try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: time, windowNumber: 0, context: nil,
                                      characters: characters, charactersIgnoringModifiers: characters, isARepeat: isARepeat, keyCode: code))
    }

    /// A key to the button, then the surface settles. `settles: false` for what happens before a fade is over.
    private func key(_ code: UInt16, _ characters: String = "", at time: TimeInterval = 0, repeat isARepeat: Bool = false, to view: SettingsWindowView,
                     settles: Bool = true) throws {
        try SettingsLanguageTests.button(view).keyDown(with: keyEvent(code, characters, at: time, repeat: isARepeat))
        if settles { settle(view) }
    }

    private func type(_ text: String, at time: TimeInterval, to view: SettingsWindowView) throws {
        for (offset, character) in text.enumerated() {
            try key(character == " " ? 49 : 0, String(character), at: time + Double(offset) * 0.1, to: view)
        }
    }

    private func session(_ view: SettingsWindowView) throws -> PopUpSession { try #require(view.state.popUp) }

    /// The view that took the last mouse down: drags and the release go to it, as AppKit sends them.
    private let pressed = Pressed()
    final class Pressed { var view: NSView? }

    /// A mouse event at a point of the settings view (top left origin), handed as the window would: a press to the view
    /// the window's hit test finds there (the window is never shown, so it does not dispatch by itself).
    private func mouse(_ type: NSEvent.EventType, at point: CGPoint, in view: SettingsWindowView) throws {
        let window = try #require(view.window)
        let location = view.convert(CGPoint(x: point.x, y: view.bounds.height - point.y), to: nil)
        let event = try #require(NSEvent.mouseEvent(with: type, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
                                                    pressure: type == .leftMouseUp ? 0 : 1))
        switch type {
        case .leftMouseDown:
            let content = try #require(window.contentView)
            let hit = try #require(content.hitTest(content.convert(location, from: nil)))
            pressed.view = hit
            hit.mouseDown(with: event)
        case .leftMouseDragged: pressed.view?.mouseDragged(with: event)
        default:
            pressed.view?.mouseUp(with: event)
            pressed.view = nil
        }
    }

    private func click(at point: CGPoint, in view: SettingsWindowView) throws {
        try mouse(.leftMouseDown, at: point, in: view)
        try mouse(.leftMouseUp, at: point, in: view)
        settle(view)
    }

    /// What the window's hit test finds at a point of the settings view (top left origin).
    private func hit(at point: CGPoint, in view: SettingsWindowView) throws -> NSView? {
        let window = try #require(view.window), content = try #require(window.contentView)
        return content.hitTest(content.convert(view.convert(CGPoint(x: point.x, y: view.bounds.height - point.y), to: nil), from: nil))
    }

    /// A right (or middle) click at a point, handed to the view the window's hit test finds there.
    private func otherClick(_ type: NSEvent.EventType, at point: CGPoint, in view: SettingsWindowView) throws {
        let window = try #require(view.window)
        let location = view.convert(CGPoint(x: point.x, y: view.bounds.height - point.y), to: nil)
        let event = try #require(NSEvent.mouseEvent(with: type, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        let target = try #require(try hit(at: point, in: view))
        if type == .rightMouseDown { target.rightMouseDown(with: event) } else { target.otherMouseDown(with: event) }
        settle(view)
    }

    /// The list's frame in the settings view, top left origin.
    private func listFrame(_ view: SettingsWindowView) throws -> CGRect {
        let list = try #require(view.openListForTesting())
        let frame = list.convert(list.bounds, to: view)
        return CGRect(x: frame.minX, y: view.bounds.height - frame.maxY, width: frame.width, height: frame.height)
    }

    private func buttonFrame(_ view: SettingsWindowView) throws -> CGRect {
        let button = try SettingsLanguageTests.button(view)
        let frame = button.convert(button.bounds, to: view)
        return CGRect(x: frame.minX, y: view.bounds.height - frame.maxY, width: frame.width, height: frame.height)
    }

    /// The first row of the sidebar (Appearance), top left origin: outside the list, a control of its own.
    private func sidebarRow(_ view: SettingsWindowView) throws -> CGPoint {
        let sidebar = try #require(view.focusOrder().first { $0.surface.voice.role == .tabGroup })
        let frame = sidebar.convert(sidebar.bounds, to: view)
        return CGPoint(x: frame.midX, y: view.bounds.height - frame.maxY + 20)
    }

    // MARK: keyboard

    @Test func arrowsMoveTheHighlightAndReturnChooses() throws {
        let store = MemoryLanguageStore(system: ["en-US"])
        let preference = LanguagePreference(store: store, running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)
        var closes = 0
        view.onClose = { closes += 1 }

        // ↓ on the closed button opens the list on the current choice; nothing is chosen yet.
        try key(125, to: view)
        #expect(try session(view).highlighted == 0)
        #expect(view.wantsEveryKey, "Escape and the app's keys belong to the open list")
        try key(125, to: view)
        try key(125, to: view)
        #expect(try session(view).highlighted == 2)
        #expect(store.stored == nil && preference.choice == .system)
        // ← and → do nothing in a list.
        try key(124, to: view)
        #expect(try session(view).highlighted == 2)

        try key(36, to: view) // Return
        #expect(preference.choice == .language("tr") && store.stored == ["tr"])
        #expect(view.state.popUp == nil && !view.wantsEveryKey)

        // Space opens on the chosen one; ↑ stops at the top; End and Home; Page Down.
        try key(49, " ", to: view)
        #expect(try session(view).highlighted == 2)
        for _ in 0 ..< 4 { try key(126, to: view) }
        #expect(try session(view).highlighted == 0)
        try key(119, to: view) // End
        #expect(try session(view).highlighted == 20)
        try key(115, to: view) // Home
        #expect(try session(view).highlighted == 0)
        try key(121, to: view) // Page Down
        let paged = try session(view).highlighted
        #expect(paged >= 5 && paged <= 12, "a page: \(paged)")
        try key(49, " ", to: view) // Space chooses
        #expect(preference.choice == LanguageRow.choices[paged])
        #expect(view.state.popUp == nil)

        // Escape closes the list without a change, and only the list; a second one closes the settings.
        try key(36, to: view)
        try key(125, to: view)
        try key(53, to: view)
        #expect(view.state.popUp == nil && preference.choice == LanguageRow.choices[paged])
        #expect(closes == 0)
        try key(53, to: view)
        #expect(closes == 1)
    }

    /// The highlighted row stays in sight while the keys move it through a list that scrolls.
    @Test func theHighlightStaysInSight() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, _) = SettingsLanguageTests.general(preference, size: SettingsWindowMetrics.minimumSize)
        try key(49, " ", to: view)
        let open = try session(view)
        #expect(open.maxScroll > 0, "21 rows do not fit under the button of the smallest window")
        for _ in 0 ..< 20 {
            try key(125, to: view)
            let row = open.rowFrame(open.highlighted)
            #expect(row.minY >= open.scroll - 0.5 && row.maxY <= open.scroll + open.placement.frame.height + 0.5, "\(open.summary)")
        }
        #expect(open.highlighted == 20 && abs(open.scroll - open.maxScroll) < 0.5)
    }

    /// ctl's `popup press` (pack7 smoke run): the section's pop-up button, pressed as VoiceOver does, opens the list and
    /// closes it again without a change, and the keyboard stays where it was. A section without one says so.
    @Test func ctlPressOpensAndClosesWithoutTheKeyboard() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, window) = SettingsLanguageTests.general(preference)
        let before = window.firstResponder
        #expect(view.popUpSummary == "closed")
        #expect(view.pressPopUpForTesting())
        settle(view)
        #expect(view.openListForTesting() != nil)
        #expect(view.popUpSummary != "closed")
        #expect(window.firstResponder === before)
        #expect(view.pressPopUpForTesting())
        settle(view)
        #expect(view.openListForTesting() == nil)
        #expect(view.popUpSummary == "closed")
        #expect(window.firstResponder === before)
        #expect(preference.choice == .system)
        view.section = .panel
        settle(view)
        #expect(!view.pressPopUpForTesting())
    }

    /// Tab moves on to the next control, and the list closes as the button loses the keyboard.
    @Test func tabClosesTheList() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, window) = SettingsLanguageTests.general(preference)
        let button = try SettingsLanguageTests.button(view)
        button.takeFocus(byKeyboard: true)
        try key(49, " ", to: view)
        #expect(view.state.popUp != nil)
        try key(48, "\t", to: view)
        #expect(view.state.popUp == nil)
        #expect(window.firstResponder !== button)
        #expect(preference.choice == .system)
    }

    /// Holding Space or Return: only the first press acts. The key's repeats neither choose nor close the open list,
    /// nor open it again after a choice; the arrows repeat as they should, and a space held among typed letters is one
    /// of the letters.
    @Test func heldSpaceOrReturnDoesNotGoRound() throws {
        let store = MemoryLanguageStore(system: ["en"])
        let preference = LanguagePreference(store: store, running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)

        try key(49, " ", at: 10, to: view)
        #expect(view.state.popUp != nil)
        for (code, characters) in [(49, " "), (36, "\r"), (76, "\u{3}"), (49, " ")] as [(UInt16, String)] {
            try key(code, characters, at: 10.5, repeat: true, to: view)
            #expect(view.state.popUp != nil, "a repeat of \(code) closed the list")
        }
        #expect(store.stored == nil && preference.choice == .system)
        // The arrows repeat.
        try key(125, at: 11, repeat: true, to: view)
        try key(125, at: 11.1, repeat: true, to: view)
        #expect(try session(view).highlighted == 2)

        // Return chooses and closes; held, it does not open the list again, nor does a held Space.
        try key(36, "\r", at: 12, to: view)
        #expect(view.state.popUp == nil && store.stored == ["tr"])
        for (code, characters) in [(36, "\r"), (36, "\r"), (76, "\u{3}"), (49, " ")] as [(UInt16, String)] {
            try key(code, characters, at: 12.5, repeat: true, to: view)
            #expect(view.state.popUp == nil, "a repeat of \(code) opened the list again")
        }
        #expect(store.stored == ["tr"])

        // A space held while letters are typed stays a letter: "Bahasa", Space, Space, "i".
        try type("bahasa", at: 20, to: view)
        try key(49, " ", at: 20.6, to: view)
        try key(49, " ", at: 20.65, repeat: true, to: view)
        #expect(view.state.popUp != nil && store.stored == ["tr"])
        #expect(try session(view).highlighted == LanguageRow.choices.firstIndex(of: .language("id")))
    }

    /// On the closed button a letter or a digit opens the list only when a name starts with it; punctuation goes on to
    /// the next responder, as it does from any other control. In the open list punctuation is typed as usual.
    @Test func aLetterOpensTheListOnlyOnAMatch() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)
        let button = try SettingsLanguageTests.button(view)
        // Asked of the control itself: a key it gives back would go up to the window, which beeps.
        func press(_ code: UInt16, _ characters: String, at time: TimeInterval) throws -> Bool? {
            let handled = button.surface.onKey?(try keyEvent(code, characters, at: time))
            settle(view)
            return handled
        }
        #expect(try press(12, "q", at: 1) == true, "a letter is the control's, matched or not")
        #expect(view.state.popUp == nil, "no name starts with q")
        #expect(try press(18, "1", at: 3) == true)
        #expect(view.state.popUp == nil)
        #expect(try press(44, "/", at: 5) == false)
        #expect(view.state.popUp == nil)
        // "d" for Deutsch, after a pause.
        #expect(try press(2, "d", at: 7) == true)
        #expect(try session(view).highlighted == LanguageRow.choices.firstIndex(of: .language("de")))
        // Open, punctuation is the list's.
        #expect(try press(44, "/", at: 7.2) == true)
        #expect(view.state.popUp != nil)
    }

    // MARK: type to select

    /// Letters find a row by its own name, its name in the language shown or its English name, without regard to case or
    /// accents; the same letter again steps on; a pause starts afresh; a space belongs to the letters being typed.
    @Test(.turkish) func typingFindsALanguageByItsNames() throws {
        let store = MemoryLanguageStore(system: ["tr"])
        let preference = LanguagePreference(store: store, running: "tr")
        let (view, _) = SettingsLanguageTests.general(preference)
        let index = { (code: String) in LanguageRow.choices.firstIndex(of: .language(code))! }

        // A letter on the closed button opens the list on the first name that starts with it: "Almanca".
        try type("a", at: 0, to: view)
        #expect(try session(view).highlighted == index("de"))
        try type("l", at: 0.3, to: view)
        #expect(try session(view).highlighted == index("de"), "\"al\" stays on Almanca")
        try type("ru", at: 2, to: view)
        #expect(try session(view).highlighted == index("ru"), "Rusça, Русский")
        try type("j", at: 4, to: view)
        #expect(try session(view).highlighted == index("ja"), "Japonca, 日本語")
        // "ç" is "c" here: 简体中文 by its English name (Chinese, Simplified), again 繁體中文, again Čeština (Çekçe).
        try type("ç", at: 6, to: view)
        #expect(try session(view).highlighted == index("zh-Hans"))
        try type("ç", at: 6.3, to: view)
        #expect(try session(view).highlighted == index("zh-Hant"))
        try type("ç", at: 6.6, to: view)
        #expect(try session(view).highlighted == index("cs"))
        // Nothing starts with "x": the highlight stays.
        try type("x", at: 9, to: view)
        #expect(try session(view).highlighted == index("cs"))
        #expect(store.stored == nil, "typing only moves the highlight")

        // A space inside the letters is a letter: "Bahasa I" stays on Indonesian instead of choosing it.
        try type("bahasa i", at: 12, to: view)
        #expect(try session(view).highlighted == index("id"))
        #expect(view.state.popUp != nil && store.stored == nil)
        try key(36, at: 13, to: view)
        #expect(store.stored == ["id"])

        // By its English name too: "ger" in a Turkish list.
        try type("ger", at: 20, to: view)
        #expect(try session(view).highlighted == index("de"))
        try key(53, at: 21, to: view)
        #expect(store.stored == ["id"])
    }

    @Test func typeSelectByItself() {
        let keys = [["System"], ["English", "İngilizce"], ["Türkçe", "Turkish"], ["Deutsch", "Almanca", "German"], ["Italiano", "İtalyanca"]]
        var select = TypeSelect()
        #expect(select.type("i", at: 0, from: 0, keys: keys) == 1, "i finds İngilizce")
        #expect(select.type("i", at: 0.2, from: 1, keys: keys) == 4, "and again Italiano")
        #expect(select.type("i", at: 0.4, from: 4, keys: keys) == 1, "and round again")
        #expect(select.isTyping(at: 0.9))
        #expect(!select.isTyping(at: 1.5))
        #expect(select.type("t", at: 2, from: 1, keys: keys) == 2, "a pause starts afresh: Türkçe")
        #expect(select.type("u", at: 2.1, from: 2, keys: keys) == 2, "tu stays")
        #expect(select.type("RK", at: 2.2, from: 2, keys: keys) == 2, "case does not count")
        #expect(select.type("q", at: 5, from: 2, keys: keys) == nil)
    }

    // MARK: pointer

    /// A click outside the list closes it and does nothing else: a section of the sidebar does not change (the list's
    /// layer covers the whole window, the sidebar and its foot included); a click in another window of ours (the panel,
    /// the accounts' menu bar item or panel, the island) closes it too, without a change, and the window stays.
    @Test(.turkish) func aClickOutsideClosesWithoutAChange() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["tr"]), running: "tr")
        let (view, window) = SettingsLanguageTests.general(preference)
        var closes = 0
        view.onClose = { closes += 1 }

        try SettingsLanguageTests.open(view)
        // Appearance, at the top of the sidebar.
        let row = try sidebarRow(view)
        #expect(!(try listFrame(view)).contains(row))
        try click(at: row, in: view)
        #expect(view.state.popUp == nil)
        #expect(view.section == .general)
        #expect(preference.choice == .system && closes == 0)

        // Our own event monitor, there only while a list is open, closes it for a click in another window of ours.
        // (Handed to the monitor's handler: the test process has no event loop to run it.)
        settle(view)
        #expect(!view.watchesClicksOutside)
        try SettingsLanguageTests.open(view)
        #expect(view.state.popUp != nil && view.watchesClicksOutside)
        view.clickedInAnotherWindow()
        settle(view)
        #expect(view.state.popUp == nil && !view.watchesClicksOutside)
        #expect(preference.choice == .system && closes == 0)
        _ = window
    }

    /// A right or middle click outside the list closes it as a left click does, and does nothing else.
    @Test func anyButtonOutsideTheListClosesIt() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)
        var closes = 0
        view.onClose = { closes += 1 }
        for type in [NSEvent.EventType.rightMouseDown, .otherMouseDown] {
            try SettingsLanguageTests.open(view)
            try otherClick(type, at: try sidebarRow(view), in: view)
            #expect(view.state.popUp == nil, "\(type)")
            #expect(view.section == .general && preference.choice == .system && closes == 0)
        }
    }

    /// The list that is closing chooses nothing more. With Reduce Motion it fades out for 0.12 s and can still be
    /// clicked: Escape (or a click outside), then at once a click where a row was, leaves the choice as it was; so does
    /// a second click after a choice, and VoiceOver's press on one of its rows.
    @Test func aClosingListChoosesNothing() throws {
        let store = MemoryLanguageStore(system: ["en"])
        let preference = LanguagePreference(store: store, running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)
        #expect(view.reduceMotionOverride == true)

        // Escape, then a click on the sixth row (Español) while the list fades.
        let list = try SettingsLanguageTests.open(view)
        var open = try session(view)
        var frame = try listFrame(view)
        var row = open.rowFrame(5).offsetBy(dx: frame.minX, dy: frame.minY - open.scroll)
        try key(53, to: view, settles: false)
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        view.layoutSubtreeIfNeeded()
        #expect(view.state.popUp == nil && open.isOver)
        let fading = try hit(at: CGPoint(x: row.midX, y: row.midY), in: view)
        #expect(fading === list, "the fading list is still under the pointer: \(String(describing: fading))")
        try mouse(.leftMouseDown, at: CGPoint(x: row.midX, y: row.midY), in: view)
        try mouse(.leftMouseUp, at: CGPoint(x: row.midX, y: row.midY), in: view)
        let rows = try #require(list.accessibilityChildren() as? [NSAccessibilityElement])
        _ = rows[7].accessibilityPerformPress()
        open.choose(8)
        settle(view)
        #expect(store.stored == nil && preference.choice == .system)
        #expect(view.state.popUp == nil && !view.wantsEveryKey)

        // A click on a row chooses it; a second click at once, on another row of the fading list, does not.
        try SettingsLanguageTests.open(view)
        open = try session(view)
        frame = try listFrame(view)
        row = open.rowFrame(3).offsetBy(dx: frame.minX, dy: frame.minY - open.scroll)
        let other = open.rowFrame(6).offsetBy(dx: frame.minX, dy: frame.minY - open.scroll)
        try mouse(.leftMouseDown, at: CGPoint(x: row.midX, y: row.midY), in: view)
        try mouse(.leftMouseUp, at: CGPoint(x: row.midX, y: row.midY), in: view)
        #expect(store.stored == ["de"])
        try mouse(.leftMouseDown, at: CGPoint(x: other.midX, y: other.midY), in: view)
        try mouse(.leftMouseUp, at: CGPoint(x: other.midX, y: other.midY), in: view)
        settle(view)
        #expect(store.stored == ["de"] && preference.choice == .language("de"))
        // The highlight of a list that is over stays where it was.
        let highlighted = open.highlighted
        open.highlight(10)
        open.hover(12)
        #expect(open.highlighted == highlighted)
    }

    /// The pointer lights the row it is over; a click on a row chooses it. Pressing the button, sliding to a row and
    /// letting go chooses too.
    @Test func thePointerChoosesARow() throws {
        let store = MemoryLanguageStore(system: ["en"])
        let preference = LanguagePreference(store: store, running: "en")
        let (view, window) = SettingsLanguageTests.general(preference)

        let button = try buttonFrame(view)
        try click(at: CGPoint(x: button.midX, y: button.midY), in: view)
        let open = try session(view)
        let list = try listFrame(view)
        #expect(abs(list.minY - (button.maxY + PopUpMetrics.gap)) < 1 && abs(list.minX - button.minX) < 1, "hangs from the button: \(list) \(button)")
        // Hover over the fourth row (Deutsch).
        let row = open.rowFrame(3).offsetBy(dx: list.minX, dy: list.minY - open.scroll)
        view.hoverForTesting(atWindowPoint: view.convert(CGPoint(x: row.midX, y: view.bounds.height - row.midY), to: nil))
        settle(view)
        #expect(open.highlighted == 3)
        try click(at: CGPoint(x: row.midX, y: row.midY), in: view)
        #expect(store.stored == ["de"] && view.state.popUp == nil)

        // Press, slide, let go.
        try mouse(.leftMouseDown, at: CGPoint(x: button.midX, y: button.midY), in: view)
        settle(view)
        let again = try session(view)
        let target = again.rowFrame(1).offsetBy(dx: list.minX, dy: list.minY - again.scroll)
        try mouse(.leftMouseDragged, at: CGPoint(x: target.midX, y: (button.midY + target.midY) / 2), in: view)
        try mouse(.leftMouseDragged, at: CGPoint(x: target.midX, y: target.midY), in: view)
        #expect(again.highlighted == 1)
        try mouse(.leftMouseUp, at: CGPoint(x: target.midX, y: target.midY), in: view)
        settle(view)
        #expect(store.stored == ["en"] && view.state.popUp == nil)
        _ = window
    }

    /// While the list is open the controls under it do not light up under the pointer (their tracking areas would
    /// still hear it); the list does. Closed, they do again.
    @Test func controlsUnderTheListStayDark() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, _) = SettingsLanguageTests.general(preference)
        let controls = view.focusOrder()
        #expect(controls.count >= 5 && controls.allSatisfy { $0.hearsPointer })
        let list = try SettingsLanguageTests.open(view)
        #expect(list.hearsPointer)
        #expect(!view.focusOrder().contains { $0.hearsPointer })
        try key(53, to: view)
        #expect(view.focusOrder().allSatisfy { $0.hearsPointer })
    }

    /// The wheel scrolls the list, not the page below it, and stops at both ends.
    @Test func theWheelScrollsTheList() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en"]), running: "en")
        let (view, _) = SettingsLanguageTests.general(preference, size: SettingsWindowMetrics.minimumSize)
        let list = try SettingsLanguageTests.open(view)
        let open = try session(view)
        #expect(open.scroll == 0, "System is chosen: the top of the list")
        func wheel(_ dy: Int32) throws {
            let source = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: dy, wheel2: 0, wheel3: 0))
            source.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            list.scrollWheel(with: try #require(NSEvent(cgEvent: source)))
            settle(view)
        }
        try wheel(-60)
        #expect(open.scroll > 30)
        try wheel(-5000)
        #expect(abs(open.scroll - open.maxScroll) < 0.5)
        try wheel(5000)
        #expect(open.scroll == 0)
    }

    // MARK: VoiceOver

    /// VoiceOver follows the list. Opened from the keyboard, the list is announced and VoiceOver's focus moves to the
    /// highlighted row (the button keeps the keyboard, but reports that row as the focused element); the list reports
    /// that row as its selected child; the arrows move both and say so; closing puts the focus back on the button.
    @Test(.turkish) func voiceOverFollowsTheHighlight() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(stored: ["de"], system: ["tr"]), running: "tr")
        let (view, window) = SettingsLanguageTests.general(preference)
        let button = try SettingsLanguageTests.button(view)
        button.takeFocus(byKeyboard: true)
        #expect(window.firstResponder === button)
        #expect(!(button.accessibilityFocusedUIElement is ChoiceElement))

        var heard: [(element: AnyObject, notification: NSAccessibility.Notification)] = []
        VoicePost.listener = { element, notification in heard.append((element as AnyObject, notification)) }
        defer { VoicePost.listener = nil }

        try key(49, " ", to: view)
        let list = try #require(view.openListForTesting())
        let rows = try #require(list.accessibilityChildren() as? [NSAccessibilityElement])
        #expect(rows.count == 21)
        let german = try #require(LanguageRow.choices.firstIndex(of: .language("de")))
        // Only what concerns this surface (other tests may post while this one waits).
        func ours() -> [(AnyObject, NSAccessibility.Notification)] {
            heard.filter { item in item.element === list || item.element === button || rows.contains { $0 === item.element } }.map { ($0.element, $0.notification) }
        }
        func focus(_ element: AnyObject) {
            #expect((button.accessibilityFocusedUIElement as AnyObject?) === element)
        }

        #expect(ours().contains { $0.0 === list && $0.1 == .created })
        #expect(ours().last.map { $0.0 === rows[german] && $0.1 == .focusedUIElementChanged } == true, "\(ours())")
        focus(rows[german])
        #expect((list.accessibilitySelectedChildren() as? [NSAccessibilityElement])?.map { ObjectIdentifier($0) } == [ObjectIdentifier(rows[german])])
        #expect(rows[german].isAccessibilityFocused() && rows[german].isAccessibilitySelected())
        #expect(rows.filter { $0.isAccessibilitySelected() }.count == 1)
        let again = (list.accessibilityChildren() ?? []).map { ObjectIdentifier($0 as AnyObject) }
        #expect(again == rows.map { ObjectIdentifier($0) }, "the same elements, asked again")

        // ↓: the next row, told as the list's selected child and VoiceOver's focus.
        heard.removeAll()
        try key(125, to: view)
        #expect(ours().contains { $0.0 === list && $0.1 == .selectedChildrenChanged })
        #expect(ours().last.map { $0.0 === rows[german + 1] && $0.1 == .focusedUIElementChanged } == true, "\(ours())")
        focus(rows[german + 1])
        #expect((list.accessibilitySelectedChildren() as? [NSAccessibilityElement])?.map { ObjectIdentifier($0) } == [ObjectIdentifier(rows[german + 1])])
        // The chosen one is still the chosen one: the radio button's value.
        #expect(rows[german].accessibilityValue() as? Int == 1 && rows[german + 1].accessibilityValue() as? Int == 0)

        // Escape: the focus goes back to the button, which says the list is closed.
        heard.removeAll()
        try key(53, to: view)
        #expect(ours().contains { $0.0 === button && $0.1 == .focusedUIElementChanged }, "\(ours())")
        #expect(!button.isAccessibilityExpanded())
        #expect(!(button.accessibilityFocusedUIElement is ChoiceElement))
        #expect(!ours().contains { item in rows.contains { $0 === item.0 } }, "a closing list tells nothing more")
    }

    // MARK: where the list hangs

    /// At the size the window opens at and at its smallest, in three languages, the open list lies inside the window
    /// with the margin, hanging below the button; it scrolls when the rows do not fit.
    @Test(arguments: ["en", "tr", "de"]) func theListIsNeverCutByTheWindow(language code: String) throws {
        try LanguageScope.$code.withValue(code) {
            for size in [SettingsWindowMetrics.defaultSize, SettingsWindowMetrics.minimumSize] {
                let preference = LanguagePreference(store: MemoryLanguageStore(stored: ["de"], system: ["tr"]), running: "tr")
                let (view, _) = SettingsLanguageTests.general(preference, size: size)
                try SettingsLanguageTests.open(view)
                let list = try listFrame(view)
                let note: Comment = "\(code) \(size): \(list) in \(view.bounds.size)"
                let inside = view.bounds.insetBy(dx: PopUpMetrics.margin - 0.5, dy: PopUpMetrics.margin - 0.5)
                #expect(inside.contains(list), note)
                #expect(list.minY > (try buttonFrame(view)).maxY, note)
                let open = try session(view)
                #expect(list.height <= PopUpMetrics.mostHeight(open.items) + 0.5, note)
                // The chosen row is in sight.
                let chosen = open.rowFrame(open.selected)
                #expect(chosen.minY >= open.scroll && chosen.maxY <= open.scroll + list.height, note)
            }
        }
    }

    @Test func placementOpensUpwardOnlyWithoutRoomBelow() {
        let room = CGSize(width: 372, height: 688)
        let wanted: CGFloat = 340
        // Room below.
        let down = PopUpPlacement.make(anchor: CGRect(x: 16, y: 80, width: 340, height: 34), wanted: wanted, room: room)
        #expect(!down.upward && down.frame.minY == 120 && down.frame.height == wanted)
        // Near the bottom: above.
        let up = PopUpPlacement.make(anchor: CGRect(x: 16, y: 600, width: 340, height: 34), wanted: wanted, room: room)
        #expect(up.upward && up.frame.maxY == 594 && up.frame.height == wanted)
        // Room for neither: the larger side, scrolling there, inside the margin.
        let small = CGSize(width: 372, height: 360)
        for y: CGFloat in [40, 100, 160, 220, 300] {
            let placed = PopUpPlacement.make(anchor: CGRect(x: 16, y: y, width: 340, height: 34), wanted: wanted, room: small)
            let below = small.height - PopUpMetrics.margin - (y + 34 + PopUpMetrics.gap), above = y - PopUpMetrics.gap - PopUpMetrics.margin
            #expect(placed.upward == (above > below), "\(y)")
            #expect(placed.frame.minY >= PopUpMetrics.margin - 0.5 && placed.frame.maxY <= small.height - PopUpMetrics.margin + 0.5, "\(y): \(placed.frame)")
            #expect(abs(placed.frame.height - min(wanted, max(above, below))) < 0.5)
        }
        // Never wider than the surface allows.
        let wide = PopUpPlacement.make(anchor: CGRect(x: -20, y: 80, width: 500, height: 34), wanted: wanted, room: room)
        #expect(wide.frame.minX >= PopUpMetrics.margin && wide.frame.maxX <= room.width - PopUpMetrics.margin)
    }

    // MARK: pictures

    /// With `ZEMBIL_SETTINGS_PICTURES=<folder>`: Genel in English, Turkish and German, dark and light, closed and open,
    /// at the default height and in a small panel, and with Increase Contrast and Reduce Transparency. Drawn off screen
    /// into a bitmap; the system's glass is not drawn that way, our own wash and rims are.
    /// As `Pictures.write` draws the settings (out of the window, into a bitmap, so that the scrolling section is drawn
    /// too), with the list opened again once the view is there: leaving the window closes it, as it should.
    private func picture(_ view: SettingsWindowView, name: String, open: Bool) throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty else { return }
        let frame = NSView(frame: view.bounds.insetBy(dx: -12, dy: -12).offsetBy(dx: 12, dy: 12))
        frame.wantsLayer = true
        frame.layer?.backgroundColor = NSColor(white: 0.13, alpha: 1).cgColor
        let superview = view.superview
        frame.addSubview(view)
        view.setFrameOrigin(CGPoint(x: 12, y: 12))
        defer {
            superview?.addSubview(view)
            view.setFrameOrigin(.zero)
        }
        settle(view)
        if open {
            #expect(try SettingsLanguageTests.button(view).accessibilityPerformPress())
            settle(view)
            try key(125, to: view)
            #expect(view.state.popUp != nil)
        }
        frame.layoutSubtreeIfNeeded()
        let rep = try #require(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        frame.cacheDisplay(in: frame.bounds, to: rep)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }

    @Test func pictures() throws {
        guard ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"]?.isEmpty == false else { return }
        let first = SettingsWindowMetrics.defaultSize, least = SettingsWindowMetrics.minimumSize
        var cases: [(code: String, theme: String, open: Bool, room: CGSize, ic: Bool, rt: Bool)] = []
        for code in ["en", "tr", "de"] {
            for theme in ["wombat", "gun"] {
                for open in [false, true] { cases.append((code, theme, open, first, false, false)) }
            }
        }
        cases += [("tr", "wombat", true, least, false, false), ("de", "gun", true, least, false, false),
                  ("tr", "wombat", true, first, true, false), ("tr", "gun", true, first, true, true),
                  ("tr", "wombat", true, first, false, true)]
        for item in cases {
            try LanguageScope.$code.withValue(item.code) {
                let preference = LanguagePreference(store: MemoryLanguageStore(stored: ["de"], system: ["tr"]), running: "tr")
                let (view, _) = SettingsLanguageTests.general(preference, size: item.room, theme: item.theme) { context in
                    if ProcessInfo.processInfo.environment["ZEMBIL_PICTURE_EDITORS"] != nil { context.smartEditors = Array(SmartEditors.all.prefix(4)) }
                    context.showTour = {}
                }
                view.increaseContrastOverride = item.ic
                view.reduceTransparencyOverride = item.rt
                settle(view)
                let name = "lang-\(item.code)-\(item.theme)-\(item.open ? "open" : "closed")-\(Int(item.room.height))\(item.ic ? "-ic" : "")\(item.rt ? "-rt" : "")"
                try picture(view, name: name, open: item.open)
            }
        }
    }
}
