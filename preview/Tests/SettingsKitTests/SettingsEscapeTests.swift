import AppKit
import LocaleKit
import Testing
@testable import SettingsKit

/// The owner, 2026-12-18: holding Esc closed the language list and then, as the key repeated, the settings too. The
/// settings close on a press of Esc, never on its repeats. Since feat/v2-settings-window the settings are a window of their
/// own (the panel's surface and the chrome's part in it are retired): these are the window's side.
@MainActor @Suite struct SettingsEscapeTests {
    func esc(held: Bool) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                         characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: held, keyCode: 53)!
    }

    @Test func onlyAPressCloses() {
        let view = SettingsWindowView(model: SettingsModel(), context: SettingsContext(fontFamilies: ["Menlo"], mascots: []))
        var closed = 0
        view.onClose = { closed += 1 }
        for _ in 0 ..< 10 { view.keyDown(with: esc(held: true)) }
        #expect(closed == 0)
        view.keyDown(with: esc(held: false))
        #expect(closed == 1)
        // cancelOperation (Esc through a control's own key handling) when no key is being held: closes.
        view.cancelOperation(nil)
        #expect(closed == 2)
    }

    /// The owner's case end to end, in the window (it was the chrome's surface until feat/v2-settings-window): the
    /// language list open, Esc held for 30 repeats, every key handed to the window as AppKit would (`SettingsWindow`
    /// sends it to the list's button, which has the keyboard). The press closes the list, the window stays; the next
    /// press closes the window, once, whatever its repeats.
    @Test func aHeldEscapeClosesOnlyTheListThenTheWindow() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en-US"]), running: "en")
        let (view, holder) = SettingsLanguageTests.general(preference)
        defer { holder.close() }
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view)
        let window = controller.window
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        SettingsLanguageTests.settle(view)
        let button = try SettingsLanguageTests.button(view)
        button.takeFocus(byKeyboard: true)
        #expect(window.firstResponder === button)
        func send(_ event: NSEvent) {
            window.sendEvent(event)
            SettingsLanguageTests.settle(view)
        }

        try SettingsLanguageTests.open(view)
        #expect(view.state.popUp != nil && view.wantsEveryKey)
        send(esc(held: false))
        #expect(view.state.popUp == nil, "the press closes the list")
        for _ in 0 ..< 30 { send(esc(held: true)) }
        #expect(closed == 0, "the window stays")
        #expect(preference.choice == .system)
        // The second press closes the window; its repeats close nothing more.
        send(esc(held: false))
        #expect(closed == 1)
        for _ in 0 ..< 30 { send(esc(held: true)) }
        #expect(closed == 1)
    }

    /// The list's own side, for a host that sends the repeats on: a repeat of Esc closes no list (and no settings); the
    /// press closes the list only.
    @Test func theListClosesOnAPressOnly() throws {
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en-US"]), running: "en")
        let (view, window) = SettingsLanguageTests.general(preference)
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        try SettingsLanguageTests.open(view)
        let button = try SettingsLanguageTests.button(view)
        for _ in 0 ..< 10 {
            button.keyDown(with: esc(held: true))
            SettingsLanguageTests.settle(view)
        }
        #expect(view.state.popUp != nil && closed == 0)
        button.keyDown(with: esc(held: false))
        SettingsLanguageTests.settle(view)
        #expect(view.state.popUp == nil && closed == 0)
        for _ in 0 ..< 10 { button.keyDown(with: esc(held: true)) }
        #expect(closed == 0)
    }
}
