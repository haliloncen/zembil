import AppKit
import Testing
@testable import PanelKit

/// The panel's ⌘ shortcuts on every layout Zembil speaks: Latin where the key types it, the key's place where it types none.
@MainActor
struct ShortcutKeyTests {
    private func key(_ characters: String, alone: String, code: UInt16, _ flags: NSEvent.ModifierFlags = .command) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
                         characters: characters, charactersIgnoringModifiers: alone, isARepeat: false, keyCode: code)!
    }

    @Test func latinLayoutsGoByWhatTheKeyTypes() {
        #expect(ShortcutKey.character(key("w", alone: "w", code: 13)) == "w")
        #expect(ShortcutKey.character(key("t", alone: "t", code: 17)) == "t")
        #expect(ShortcutKey.character(key(",", alone: ",", code: 43)) == ",")
        // Dvorak: ⌘W sits where QWERTY has the comma and stays ⌘W.
        #expect(ShortcutKey.character(key("w", alone: "w", code: 43)) == "w")
        // ⌥ changes what the key types, not the shortcut: ⌘⌥W types ∑ on US.
        #expect(ShortcutKey.character(key("∑", alone: "w", code: 13, [.command, .option])) == "w")
        // ⌃ types a control character.
        #expect(ShortcutKey.character(key("\u{17}", alone: "w", code: 13, [.command, .control])) == "w")
        #expect(ShortcutKey.character(key("W", alone: "w", code: 13, [.command, .shift])) == "w")
    }

    @Test func cyrillicLayoutsGoByTheKeysPlace() {
        // Russian without a ⌘ map: ⌘W types ц, ⌘T е, ⌘D в, ⌘, б.
        #expect(ShortcutKey.character(key("ц", alone: "ц", code: 13)) == "w")
        #expect(ShortcutKey.character(key("е", alone: "е", code: 17)) == "t")
        #expect(ShortcutKey.character(key("в", alone: "в", code: 2)) == "d")
        #expect(ShortcutKey.character(key("б", alone: "б", code: 43)) == ",")
        #expect(ShortcutKey.character(key("Ф", alone: "ф", code: 0, [.command, .shift])) == "a")
        // A layout with its own ⌘ map gives the Latin letter itself.
        #expect(ShortcutKey.character(key("w", alone: "ц", code: 13)) == "w")
    }

    @Test func aKeyWithoutAShortcutLetterHasNone() {
        #expect(ShortcutKey.character(key("ж", alone: "ж", code: 41)) == nil)
    }
}
