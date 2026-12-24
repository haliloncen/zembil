import Foundation
import Testing
@testable import PanelKit

/// When the panel goes because the keyboard went to another app (`FocusAway`): what macOS tells, in the order it tells it,
/// and what comes of it. Finder is the app in front, Safari another one.
@Suite struct FocusAwayTests {
    static let finder = FocusAway.Front.regular(10), safari = FocusAway.Front.regular(20)

    struct Case: CustomTestStringConvertible, Sendable {
        var testDescription: String
        /// From the panel at rest with the keyboard, at 10 s.
        var events: [(TimeInterval, FocusAway.Event)]
        var hides: Bool

        init(_ name: String, hides: Bool, _ events: [(TimeInterval, FocusAway.Event)]) {
            testDescription = name
            self.events = events
            self.hides = hides
        }
    }

    static let cases: [Case] = [
        // The app that was in front all along gets the keyboard back: macOS tells of no activation.
        Case("a click in the window behind, told after the loss", hides: true,
             [(10, .keyboardLost(closed: false)), (10.01, .pressed(on: .regularApp)), (10.08, .released(intoZembil: false))]),
        Case("a click in the window behind, told before the loss", hides: true,
             [(10, .pressed(on: .regularApp)), (10.05, .released(intoZembil: false)), (10.06, .keyboardLost(closed: false))]),
        Case("⌘-Tab to the same app, its row gone at the second look", hides: true,
             [(10, .keyboardLost(closed: false)), (10.15, .looked(.switching)), (10.4, .looked(.nothing))]),
        // Another app comes to the front.
        Case("⌘-Tab to another app", hides: true, [(10, .activated(safari)), (10.02, .keyboardLost(closed: false))]),
        Case("the Dock", hides: true,
             [(10, .pressed(on: .other)), (10.1, .released(intoZembil: false)), (10.2, .keyboardLost(closed: false)), (10.21, .activated(safari))]),
        Case("an app that opens behind the panel and leaves it the keyboard", hides: false, [(10, .activated(safari))]),

        // Something that is no app has the keyboard for a moment.
        Case("Spotlight or a password prompt", hides: false, [(10, .keyboardLost(closed: false)), (10.15, .looked(.helper))]),
        Case("Spotlight opens an app", hides: true, [(10, .keyboardLost(closed: false)), (10.15, .looked(.helper)), (14, .activated(safari))]),
        Case("the Mac is locked and unlocked", hides: false,
             [(10, .activated(.helper)), (10.02, .keyboardLost(closed: false)), (10.17, .looked(.nothing)), (900, .activated(finder))]),
        Case("after Spotlight, the keyboard back with the panel, a click elsewhere", hides: true,
             [(10, .keyboardLost(closed: false)), (10.15, .looked(.helper)), (12, .keyboardTaken), (15, .pressed(on: .regularApp)),
              (15, .keyboardLost(closed: false)), (15.1, .released(intoZembil: false))]),

        // A click in a helper's window: a banner's reply field, the character viewer, a launcher that was open already.
        Case("a click in a helper's window, told after the loss", hides: false,
             [(10, .keyboardLost(closed: false)), (10.01, .pressed(on: .helper)), (10.08, .released(intoZembil: false)), (10.23, .looked(.nothing))]),
        Case("a click in a helper's window, told before the loss", hides: false,
             [(10, .pressed(on: .helper)), (10.05, .released(intoZembil: false)), (10.06, .keyboardLost(closed: false)), (10.21, .looked(.nothing))]),
        Case("from a helper's window on to an app", hides: true,
             [(10, .pressed(on: .helper)), (10, .keyboardLost(closed: false)), (10.1, .released(intoZembil: false)),
              (15, .pressed(on: .regularApp)), (15.1, .released(intoZembil: false))]),
        Case("a click on a banner that opens its app", hides: true,
             [(10, .pressed(on: .helper)), (10.1, .released(intoZembil: false)), (10.3, .activated(safari)), (10.32, .keyboardLost(closed: false))]),

        // Zembil's own windows.
        Case("another window of Zembil takes it before the look", hides: false,
             [(10, .keyboardLost(closed: false)), (10.05, .keyboardTaken), (10.15, .looked(.nothing))]),
        Case("Zembil's menu bar panel closes and nobody takes the keyboard", hides: false, [(10, .keyboardLost(closed: true))]),
        Case("from the settings window on to an app", hides: true,
             [(10, .activated(.zembil)), (12, .keyboardLost(closed: false)), (12.01, .activated(finder))]),

        // The button is still down.
        Case("the button is held on a file in Finder", hides: false, [(10, .keyboardLost(closed: false)), (10, .pressed(on: .regularApp)), (10.1, .activated(safari))]),
        Case("a file dropped into the panel, its app in front afterwards", hides: false,
             [(10, .keyboardLost(closed: false)), (10, .pressed(on: .regularApp)), (12, .released(intoZembil: true)), (12.1, .activated(safari))]),
        Case("a click in Finder after a drop", hides: true,
             [(10, .keyboardLost(closed: false)), (10, .pressed(on: .regularApp)), (12, .released(intoZembil: true)),
              (14, .pressed(on: .regularApp)), (14.1, .released(intoZembil: false))]),
        Case("a file dropped somewhere else", hides: true,
             [(10, .keyboardLost(closed: false)), (10, .pressed(on: .regularApp)), (12, .released(intoZembil: false))]),
        Case("a file dropped into the panel out of a stack of the Dock or a helper's shelf", hides: false,
             [(10, .pressed(on: .other)), (10, .keyboardLost(closed: false)), (12, .released(intoZembil: true)), (12.15, .looked(.nothing))]),
        Case("the same file dropped somewhere else", hides: true,
             [(10, .pressed(on: .other)), (10, .keyboardLost(closed: false)), (12, .released(intoZembil: false)), (12.15, .looked(.nothing))]),
        Case("⌘-Tab while a hand holds the panel", hides: false, [(10, .pressed(on: .zembil)), (10.1, .keyboardLost(closed: false)), (10.1, .activated(safari))]),
        Case("the hand lets go of it", hides: true,
             [(10, .pressed(on: .zembil)), (10.1, .keyboardLost(closed: false)), (10.1, .activated(safari)), (12, .released(intoZembil: true))]),
        Case("a click in the menu bar", hides: false, [(10, .pressed(on: .other)), (10.1, .released(intoZembil: false))]),
    ]

    @Test(arguments: cases) func theKeyboardGoes(_ c: Case) {
        var rule = Self.resting()
        let actions = c.events.map { rule.handle($0.1, at: $0.0) }
        #expect(actions.contains(.hide) == c.hides, "\(actions)")
        #expect(rule.isOut != c.hides)
    }

    /// Opened by the hotkey while an app is coming to the front, or as the keyboard is on its way: what belongs to the time
    /// before does not send it away again. A click beside it while it comes down does, once it stands.
    @Test func comingDown() {
        for (events, hides) in [([.activated(Self.safari)], false),
                                ([.keyboardTaken, .keyboardLost(closed: false), .activated(Self.safari)], false),
                                ([.keyboardTaken, .keyboardLost(closed: false), .pressed(on: .regularApp), .released(intoZembil: false)], true)] as [([FocusAway.Event], Bool)] {
            var rule = FocusAway()
            _ = rule.handle(.willShow(front: Self.finder), at: 0)
            for event in events { #expect(rule.handle(event, at: 0.1) == .nothing, "\(event)") }
            #expect((rule.handle(.rests, at: 0.4) == .hide) == hides, "\(events)")
        }
    }

    /// The keyboard was with the panel while it came down and is gone for good, without a click (⌘-Tab, an app that was just
    /// starting): asked about once it stands. Back by then, it was the show's own to and fro.
    @Test func goneBeforeItStands() {
        for (standing, hides) in [(.nothing, true), (.helper, false)] as [(FocusAway.Standing, Bool)] {
            var rule = FocusAway()
            _ = rule.handle(.willShow(front: Self.finder), at: 0)
            _ = rule.handle(.keyboardTaken, at: 0)
            _ = rule.handle(.keyboardLost(closed: false), at: 0.2)
            _ = rule.handle(.activated(Self.safari), at: 0.2)
            #expect(rule.handle(.rests, at: 0.4) == .look(after: FocusAway.settle))
            #expect((rule.handle(.looked(standing), at: 0.55) == .hide) == hides, "\(standing)")
        }
        var rule = FocusAway()
        for event in [.willShow(front: Self.finder), .keyboardTaken, .keyboardLost(closed: false), .activated(Self.safari), .keyboardTaken] as [FocusAway.Event] {
            _ = rule.handle(event, at: 0.1)
        }
        #expect(rule.handle(.rests, at: 0.4) == .nothing)
    }

    /// The hotkey pressed as the panel goes by itself does not bring it back; pressed later it does, and after a hide of the
    /// person's own at once.
    @Test func theHotkeyAtThatMoment() {
        var rule = Self.resting()
        _ = rule.handle(.activated(Self.safari), at: 10)
        #expect(rule.handle(.keyboardLost(closed: false), at: 10) == .hide)
        _ = rule.handle(.willHide, at: 10)
        #expect(rule.swallowsToggle(at: 10.2))
        #expect(!rule.swallowsToggle(at: 10.4))

        rule = Self.resting()
        _ = rule.handle(.willHide, at: 10)
        #expect(!rule.swallowsToggle(at: 10.01))
    }

    /// Gone by itself while the settings window was open, it comes back with that window, once; not after a hide by hand, nor
    /// when the settings window was closed or the panel shown meanwhile.
    @Test func backWithTheSettingsWindow() {
        func left(settingsOpen: Bool) -> FocusAway {
            var rule = Self.resting()
            _ = rule.handle(.activated(Self.safari), at: 10)
            _ = rule.handle(.keyboardLost(closed: false), at: 10)
            _ = rule.handle(.left(settingsOpen: settingsOpen), at: 10)
            return rule
        }
        var rule = left(settingsOpen: true)
        #expect(rule.handle(.settingsTaken, at: 60) == .comeBack)
        #expect(rule.handle(.settingsTaken, at: 61) == .nothing)
        rule = left(settingsOpen: false)
        #expect(rule.handle(.settingsTaken, at: 60) == .nothing)
        rule = left(settingsOpen: true)
        _ = rule.handle(.settingsClosed, at: 20)
        #expect(rule.handle(.settingsTaken, at: 60) == .nothing)
        rule = left(settingsOpen: true)
        _ = rule.handle(.willShow(front: Self.finder), at: 20)
        _ = rule.handle(.willHide, at: 30)
        #expect(rule.handle(.settingsTaken, at: 60) == .nothing)
        rule = Self.resting()
        _ = rule.handle(.willHide, at: 10)
        #expect(rule.handle(.settingsTaken, at: 60) == .nothing)
    }

    static func resting() -> FocusAway {
        var rule = FocusAway()
        _ = rule.handle(.willShow(front: finder), at: 0)
        _ = rule.handle(.keyboardTaken, at: 0)
        _ = rule.handle(.rests, at: 0.4)
        return rule
    }
}
