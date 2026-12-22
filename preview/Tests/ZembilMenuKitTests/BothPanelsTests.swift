import AccountKit
import AppKit
import Testing
import TestWaits
@testable import AccountViewKit
@testable import ZembilMenuKit

// Zembil's own menu bar panel and the Claude accounts' panel are two menu bar extras of one app (pack8 integration). They
// follow one rule (`MenuBarClicks`): a click on the other item closes this panel and opens that one, and the keyboard ends
// where it was before either opened. Everything runs off the screen on one counted keyboard: no window here takes the
// owner's keyboard, and the accounts run on a made-up service (no keychain, no Claude file, no network).

@Suite("Both menu bar panels", .serialized)
@MainActor
struct BothPanelsTests {
    final class KeyableWindow: NSWindow { override var canBecomeKey: Bool { true } }

    /// The accounts' panel on the rig's counted keyboard, its item in a window of an off-screen menu bar.
    @MainActor
    final class Accounts {
        let controller: AccountsPanelController
        let itemWindow = barWindow(x: -29000)
        private(set) var givenBack: [NSWindow] = []

        init(keyboard: FakeKeyboard) {
            controller = AccountsPanelController(view: AccountsPanelView(service: fakeService(), theme: .dark))
            controller.present = { panel in
                panel.setFrameOrigin(NSPoint(x: -30000, y: 900))
                panel.orderBack(nil)
            }
            controller.watchesOtherApps = false
            // The pointer stays put, off every screen (the owner's is never read).
            controller.pointer = { NSPoint(x: -50000, y: -50000) }
            controller.takeKey = { keyboard.key = $0 }
            controller.giveKeyBack = { [unowned self] w in
                givenBack.append(w)
                keyboard.key = w
            }
            controller.keyWindow = { keyboard.key }
            controller.isKey = { keyboard.key === $0 }
        }

        var window: NSWindow? { controller.windowForTesting }

        /// Waits until the panel's fade has ended and it is ordered out.
        func waitUntilGone() async { await until { window?.isVisible != true } }
    }

    /// The terminal panel, which has the keyboard before either panel opens.
    private func terminal() -> NSWindow {
        let w = KeyableWindow(contentRect: NSRect(x: -24000, y: 400, width: 80, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.orderBack(nil)
        return w
    }

    /// A click on the accounts' item as the system delivers it: every open panel's mouse-down monitor sees the press
    /// first, then the item's button toggles its panel.
    private func clickAccountsItem(_ rig: Rig, _ accounts: Accounts) {
        let event = press(in: accounts.itemWindow)
        rig.controller.mouseDown(event, in: accounts.itemWindow)
        if accounts.controller.isOpen { accounts.controller.clickedElsewhere(event, inOtherApp: false) }
        accounts.controller.currentEvent = { event }
        accounts.controller.toggle(event: event) { accounts.controller.open(at: accounts.itemWindow.frame, screen: nil) }
        accounts.controller.currentEvent = { nil }
    }

    /// A click on Zembil's item, the same way.
    private func clickZembilItem(_ rig: Rig, _ accounts: Accounts) {
        let event = press(in: rig.buttonWindow)
        if accounts.controller.isOpen { accounts.controller.clickedElsewhere(event, inOtherApp: false) }
        rig.controller.currentEvent = { event }
        rig.controller.mouseDown(event, in: rig.buttonWindow)
        rig.item.click(event)
        rig.controller.currentEvent = { nil }
    }

    @Test func zembilsPanelThenTheAccountsItem() async {
        let rig = Rig()
        let accounts = Accounts(keyboard: rig.keyboard)
        let term = terminal()
        defer {
            term.orderOut(nil)
            accounts.window?.orderOut(nil)
            rig.controller.windowForTesting?.orderOut(nil)
        }
        rig.keyboard.key = term
        clickZembilItem(rig, accounts)
        #expect(rig.controller.isOpen && rig.keyboard.key === rig.controller.windowForTesting)
        clickAccountsItem(rig, accounts)
        #expect(!rig.controller.isOpen, "the other item's press closes Zembil's panel")
        #expect(accounts.controller.isOpen, "and its own click opens the accounts' panel, once")
        #expect(rig.keyboard.key === accounts.window)
        // Esc in the accounts' panel: the keyboard goes back to the terminal, not to Zembil's closed panel.
        accounts.controller.escape()
        await accounts.waitUntilGone()
        #expect(!accounts.controller.isOpen)
        #expect(rig.keyboard.key === term)
        // The same item again opens it again (nothing remembered from the switch keeps it closed).
        clickAccountsItem(rig, accounts)
        #expect(accounts.controller.isOpen)
        accounts.controller.close(animated: false)
    }

    @Test func theAccountsPanelThenZembilsItem() async {
        let rig = Rig()
        let accounts = Accounts(keyboard: rig.keyboard)
        let term = terminal()
        defer {
            term.orderOut(nil)
            accounts.window?.orderOut(nil)
            rig.controller.windowForTesting?.orderOut(nil)
        }
        rig.keyboard.key = term
        clickAccountsItem(rig, accounts)
        #expect(accounts.controller.isOpen && rig.keyboard.key === accounts.window)
        clickZembilItem(rig, accounts)
        #expect(!accounts.controller.isOpen, "Zembil's item's press closes the accounts' panel")
        #expect(rig.controller.isOpen && rig.controller.openCount == 1, "and opens Zembil's, once")
        #expect(rig.keyboard.key === rig.controller.windowForTesting)
        // The accounts' panel fades out meanwhile; it no longer has the keyboard, so it gives nothing back.
        await accounts.waitUntilGone()
        #expect(accounts.window?.isVisible == false && accounts.givenBack.isEmpty)
        // Zembil's panel closes: the keyboard goes back to the terminal, where it was before either opened (it took it from
        // the accounts' panel on its way out).
        rig.controller.close(animated: false)
        #expect(rig.keyboard.key === term)
        // And back again: the accounts' item opens its panel at once.
        clickAccountsItem(rig, accounts)
        #expect(accounts.controller.isOpen)
        accounts.controller.close(animated: false)
    }
}
