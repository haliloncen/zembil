import Carbon.HIToolbox
import Foundation
@testable import HotKeyKit
import LocaleKit
import Testing

@Suite("Hot key")
struct HotKeyTests {
    @Test func functionKeysAreFineAlone() {
        #expect(HotKeyCombo.f2.problem == nil)
        #expect(HotKeyCombo(keyCode: kVK_F12, modifiers: .shift).problem == nil)
    }

    @Test func typingKeysNeedARealModifier() {
        #expect(HotKeyCombo(keyCode: kVK_ANSI_A).problem == .needsModifier)
        #expect(HotKeyCombo(keyCode: kVK_ANSI_A, modifiers: .shift).problem == .needsModifier)
        #expect(HotKeyCombo(keyCode: kVK_Space).problem == .needsModifier)
        #expect(HotKeyCombo(keyCode: kVK_ANSI_A, modifiers: .option).problem == nil)
        #expect(HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .shift]).problem == nil)
    }

    @Test func escapeAndModifiersAreNotKeys() {
        #expect(HotKeyCombo(keyCode: kVK_Escape).problem == .notAKey)
        #expect(HotKeyCombo(keyCode: kVK_Command, modifiers: .command).problem == .notAKey)
    }

    @Test func storedFormRoundTripsAndRejectsJunk() {
        let combo = HotKeyCombo(keyCode: kVK_ANSI_T, modifiers: [.command, .option])
        #expect(HotKeyCombo(stored: combo.stored) == combo)
        #expect(HotKeyCombo(stored: nil) == nil)
        #expect(HotKeyCombo(stored: "F2") == nil)
        #expect(HotKeyCombo(stored: ["keyCode": 900, "modifiers": 1]) == nil)
        #expect(HotKeyCombo(stored: ["keyCode": kVK_ANSI_T, "modifiers": 0]) == nil) // edited by hand into a typing key
    }

    @Test func carbonModifiers() {
        #expect(HotKeyCombo(keyCode: kVK_F2, modifiers: [.command, .shift]).carbonModifiers == UInt32(cmdKey | shiftKey))
    }

    @Test @MainActor func labels() {
        #expect(HotKeyCombo.f2.label == "F2")
        LanguageScope.$code.withValue("tr") {
            #expect(HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option]).label == "⌃⌥Boşluk")
        }
        LanguageScope.$code.withValue("en") {
            #expect(HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option]).label == "⌃⌥Space")
        }
        #expect(HotKeyCombo(keyCode: kVK_ANSI_T, modifiers: .command).label.hasPrefix("⌘"))
    }

    @Test func survivesUserDefaults() throws {
        let name = "works.halil.terminal.tests.hotkey"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let combo = HotKeyCombo(keyCode: kVK_ANSI_T, modifiers: [.command, .option])
        defaults.set(combo.stored, forKey: "hotKey")
        #expect(HotKeyCombo(stored: defaults.dictionary(forKey: "hotKey")) == combo)
    }

    /// The Carbon event the system sends for a registered key, made by hand and sent to our own event target only.
    @Test @MainActor func handlerReactsToOurEventOnly() throws {
        let key = GlobalHotKey()
        var presses = 0
        key.onPress = { presses += 1 }
        try key.installHandler()
        func send(signature: OSType) {
            var event: EventRef?
            CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, EventAttributes(kEventAttributeNone), &event)
            guard let event else { return }
            var id = EventHotKeyID(signature: signature, id: 1)
            SetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &id)
            SendEventToEventTarget(event, GetApplicationEventTarget())
            ReleaseEvent(event)
        }
        send(signature: GlobalHotKey.signature)
        #expect(presses == 1)
        send(signature: 0)
        #expect(presses == 1)
    }

    @Test @MainActor func capsAreOneKeyEach() {
        #expect(HotKeyCombo.f2.caps == ["F2"])
        LanguageScope.$code.withValue("tr") {
            #expect(HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option]).caps == ["⌃", "⌥", "Boşluk"])
        }
        LanguageScope.$code.withValue("en") {
            #expect(HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option]).caps == ["⌃", "⌥", "Space"])
        }
        #expect(HotKeyCombo.Modifiers([.command, .shift]).caps == ["⇧", "⌘"])
    }

    @Test @MainActor func captureTakesRefusesAndLeaves() {
        var capture = HotKeyCapture()
        var asked: [HotKeyCombo] = []
        let take: (HotKeyCombo) -> String? = { asked.append($0); return nil }
        #expect(capture.press(.f2, register: take) == .ignored) // not listening yet
        capture.hold(.command)
        #expect(capture.held.isEmpty)

        capture.begin()
        capture.hold([.control, .option])
        #expect(capture.held == [.control, .option] && capture.state == .listening)
        let space = HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option])
        #expect(capture.press(space, register: take) == .accepted(space))
        #expect(!capture.isActive && asked == [space])

        capture.begin()
        #expect(capture.press(HotKeyCombo(keyCode: kVK_Escape), register: take) == .cancelled)
        #expect(!capture.isActive && asked.count == 1)
    }

    @Test @MainActor func captureKeepsListeningAfterARefusal() {
        var capture = HotKeyCapture()
        capture.begin()
        let plain = HotKeyCombo(keyCode: kVK_F5, modifiers: [])
        #expect(capture.press(plain) { _ in "dolu" } == .refused)
        #expect(capture.state == .refused(plain, "dolu") && capture.isActive)
        capture.hold(.command)
        #expect(capture.state == .listening) // a new try
        let bare = HotKeyCombo(keyCode: kVK_Space)
        #expect(LanguageScope.$code.withValue("tr") { capture.press(bare) { _ in nil } } == .refused)
        guard case let .refused(_, reason) = capture.state else { Issue.record("no reason"); return }
        #expect(reason == "Boşluk tek başına olmaz; ⌘, ⌥ ya da ⌃ ekle")
        LanguageScope.$code.withValue("en") {
            var english = HotKeyCapture()
            english.begin()
            #expect(english.press(bare) { _ in nil } == .refused)
            #expect(english.state == .refused(bare, "Space won’t work alone; add ⌘, ⌥ or ⌃"))
        }
        #expect(capture.press(.f2) { _ in nil } == .accepted(.f2))
    }

    // Registration itself is never exercised here: agent runs must not take a global key.
}
