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

    /// The owner's case end to end, in the window: the language list open, Esc held, every key handed to the window as
    /// AppKit would (`SettingsWindow` sends it to the list's button, which has the keyboard). A repeat closes no list, the
    /// press closes the list and the window stays; the next press closes the window, once, whatever its repeats.
    @Test func aHeldEscapeClosesOnlyTheListThenTheWindow() throws {
        _ = NSApplication.shared
        let preference = LanguagePreference(store: MemoryLanguageStore(system: ["en-US"]), running: "en")
        let (view, holder) = SettingsLanguageTests.general(preference)
        defer { holder.close() }
        view.removeFromSuperview()
        let controller = SettingsWindowController(view: view)
        let window = controller.window
        defer { window.close() }
        var closed = 0
        view.onClose = { closed += 1 }
        settle(view)
        let button = try SettingsLanguageTests.button(view)
        button.takeFocus(byKeyboard: true)
        #expect(window.firstResponder === button)
        func send(_ event: NSEvent) {
            window.sendEvent(event)
            settle(view)
        }

        try SettingsLanguageTests.open(view)
        #expect(view.state.popUp != nil && view.wantsEveryKey)
        send(esc(held: true))
        #expect(view.state.popUp != nil && closed == 0, "a repeat closes nothing")
        send(esc(held: false))
        #expect(view.state.popUp == nil, "the press closes the list")
        for _ in 0 ..< 3 { send(esc(held: true)) }
        #expect(closed == 0, "the window stays")
        #expect(preference.choice == .system)
        // The second press closes the window; its repeats close nothing more.
        send(esc(held: false))
        #expect(closed == 1)
        for _ in 0 ..< 3 { send(esc(held: true)) }
        #expect(closed == 1)
        // cancelOperation (Esc through a control's own key handling) when no key is being held: closes.
        view.cancelOperation(nil)
        #expect(closed == 2)
    }
}
