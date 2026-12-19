import AccountViewKit
import AppKit
import Testing
@testable import ZembilMenuKit

/// A key whose press closes the panel keeps the keyboard with the panel, out of sight, until the key comes up: its repeats
/// and its release never reach the terminal behind it (in Claude Code a held Esc would stop the turn).
@Suite("Zembil menu: a held key", .serialized)
@MainActor
struct HoldTests {
    let esc: UInt16 = 53, ret: UInt16 = 36

    @Test func aHeldEscGivesTheKeyboardBackOnlyWhenItComesUp() throws {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting)
        let view = rig.controller.view
        // Esc goes down in the panel's view and on to the window, which closes the panel.
        view.keyDown(with: key(esc, "\u{1b}"))
        #expect(!rig.controller.isOpen)
        #expect(rig.keyboard.givenBack.isEmpty, "the keyboard went back while Esc was still down")
        #expect(rig.keyboard.key === panel && rig.controller.holdingKey == esc)
        #expect(panel.ignoresMouseEvents, "out of the pointer's way while it waits")
        // Its repeats stay in the panel and do nothing; another key coming up changes nothing.
        for _ in 0 ..< 3 { view.keyDown(with: key(esc, "\u{1b}", repeat: true)) }
        view.keyUp(with: keyUp(0, "a"))
        #expect(rig.keyboard.givenBack.isEmpty && rig.chosen.isEmpty)
        view.keyUp(with: keyUp(esc, "\u{1b}"))
        #expect(rig.keyboard.givenBack.count == 1 && rig.keyboard.givenBack.first === terminal)
        #expect(rig.controller.holdingKey == nil && !rig.controller.tookKey)
        view.keyUp(with: keyUp(esc, "\u{1b}"))
        #expect(rig.keyboard.givenBack.count == 1, "given back exactly once")
    }

    /// The same for a Return that chooses: its repeats would type into the terminal.
    @Test func aReturnThatChoosesHoldsTheKeyboardUntilItComesUp() {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.clickItem()
        let view = rig.controller.view
        view.keyDown(with: key(125))
        view.keyDown(with: key(ret, "\r"))
        #expect(rig.chosen == [.toggle] && !rig.controller.isOpen)
        #expect(rig.keyboard.givenBack.isEmpty && rig.controller.holdingKey == ret)
        view.keyDown(with: key(ret, "\r", repeat: true))
        #expect(rig.chosen == [.toggle], "a repeat in the closed panel chooses nothing")
        view.keyUp(with: keyUp(ret, "\r"))
        #expect(rig.keyboard.givenBack.count == 1 && rig.keyboard.givenBack.first === terminal)
    }

    /// A choice by the pointer has no key to wait for: the keyboard goes back at once, before the choice runs.
    @Test func aClickThatChoosesGivesItBackAtOnce() {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        var givenBackFirst = false
        rig.controller.onAction = { [unowned rig] _ in givenBackFirst = rig.keyboard.givenBack.count == 1 }
        rig.clickItem()
        #expect(rig.controller.view.press(.settings))
        #expect(givenBackFirst && rig.controller.holdingKey == nil)
    }

    /// Something else took the keyboard while Esc was down (the choice showed the terminal, another app came forward): it
    /// is not taken back from there.
    @Test func whatTookTheKeyboardMeanwhileKeepsIt() {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        let other = terminalPanel()
        defer { other.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.clickItem()
        rig.controller.view.keyDown(with: key(esc, "\u{1b}"))
        rig.keyboard.key = other
        rig.controller.view.keyUp(with: keyUp(esc, "\u{1b}"))
        #expect(rig.keyboard.givenBack.isEmpty && rig.keyboard.key === other)
    }

    /// A key-up that never comes (it went to another window): the keyboard goes back after a moment anyway.
    ///
    /// Waited for rather than timed: the limit is a run loop timer, and with every suite of the target sharing the main
    /// thread (pack9 with fix/v2-menubar-real-clicks) a 0.05 s timer fired 0.3 to 0.5 s late, after a fixed 0.25 s sleep.
    @Test func aKeyUpThatNeverComesLetsGoAfterALimit() async throws {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.controller.keyHoldLimit = 0.05
        rig.clickItem()
        rig.controller.view.keyDown(with: key(esc, "\u{1b}"))
        #expect(rig.keyboard.givenBack.isEmpty && rig.controller.holdingKey == esc, "held, not given back at once")
        for _ in 0 ..< 100 where rig.keyboard.givenBack.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        #expect(rig.keyboard.givenBack.count == 1 && rig.controller.holdingKey == nil)
        #expect(rig.keyboard.givenBack.first === terminal && rig.keyboard.key === terminal, "back to the terminal")
    }

    /// The item clicked again while Esc is still down: the panel opens again and still knows where the keyboard goes back.
    @Test func openedAgainWhileTheKeyIsDown() {
        let rig = Rig()
        let terminal = terminalPanel()
        defer { terminal.orderOut(nil) }
        rig.keyboard.key = terminal
        rig.clickItem()
        rig.controller.view.keyDown(with: key(esc, "\u{1b}"))
        rig.clickItem()
        #expect(rig.controller.isOpen && rig.controller.holdingKey == nil)
        #expect(rig.controller.windowForTesting?.ignoresMouseEvents == false)
        rig.controller.view.keyUp(with: keyUp(esc, "\u{1b}"))
        #expect(rig.controller.isOpen && rig.keyboard.givenBack.isEmpty, "the old Esc's release closes nothing")
        rig.clickItem()
        #expect(rig.keyboard.givenBack.count == 1 && rig.keyboard.givenBack.first === terminal)
    }

    /// A script's panel holds no keyboard: Esc closes it and nothing waits.
    @Test func aScriptsPanelWaitsForNothing() throws {
        let rig = Rig()
        rig.controller.open(below: NSRect(x: -30000, y: 900, width: 30, height: 22), screen: nil, takeKey: false)
        let panel = try #require(rig.controller.windowForTesting)
        panel.keyDown(with: key(esc, "\u{1b}"))
        #expect(!rig.controller.isOpen && rig.controller.holdingKey == nil && rig.keyboard.givenBack.isEmpty)
    }
}

/// A panel on its way out (it fades for 0.14 s) takes no clicks and chooses nothing.
@Suite("Zembil menu: fading out", .serialized)
@MainActor
struct FadingTests {
    @Test func aFadingPanelChoosesNothing() throws {
        let rig = Rig(reducedMotion: false)
        rig.clickItem()
        let panel = try #require(rig.controller.windowForTesting)
        let view = rig.controller.view
        view.keyDown(with: key(125))
        #expect(view.press(.newTab))
        #expect(rig.chosen == [.newTab] && !rig.controller.isOpen)
        #expect(panel.ignoresMouseEvents)
        // A quick second click on the tile, Return, ⌘Q: all on the fading panel.
        _ = view.press(.newTab)
        view.keyDown(with: key(36, "\r"))
        _ = view.handleKey(key(12, "q", flags: .command))
        #expect(rig.chosen == [.newTab], "the fading panel chose \(rig.chosen.dropFirst())")
        // Opened again, it takes clicks again.
        rig.clickItem()
        #expect(!panel.ignoresMouseEvents)
        #expect(view.press(.about))
        #expect(rig.chosen == [.newTab, .about])
    }
}
