import AppKit
import Testing
@testable import PanelKit

/// A web page's script can ask for the keyboard at any time: the panel refuses before the view that has it lets go, so the
/// terminal loses no key.
@MainActor
@Suite("The panel's keyboard and its guests")
struct KeyboardGuestTests {
    final class Guest: NSView, KeyboardGuest {
        var mayTakeKeys = false
        override var acceptsFirstResponder: Bool { true }
    }
    final class Terminal: NSView {
        var letGo = 0
        override var acceptsFirstResponder: Bool { true }
        override func resignFirstResponder() -> Bool { letGo += 1; return true }
    }

    @Test func aGuestGetsTheKeysOnlyWhenItMay() {
        _ = NSApplication.shared
        let panel = BodyPanel(contentRect: CGRect(x: -30000, y: 0, width: 300, height: 200))
        let guest = Guest(), terminal = Terminal()
        panel.contentView?.addSubview(guest)
        panel.contentView?.addSubview(terminal)
        #expect(panel.makeFirstResponder(terminal))
        #expect(!panel.makeFirstResponder(guest))
        #expect(panel.firstResponder === terminal && terminal.letGo == 0)
        guest.mayTakeKeys = true
        #expect(panel.makeFirstResponder(guest))
        #expect(panel.firstResponder === guest && terminal.letGo == 1)
        #expect(panel.makeFirstResponder(terminal) && panel.firstResponder === terminal)
    }
}
