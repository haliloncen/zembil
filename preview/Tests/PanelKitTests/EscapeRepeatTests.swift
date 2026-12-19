import AppKit
import Testing
@testable import PanelKit

/// The owner, 2026-12-18: holding Esc closed the language list and then, as the key repeated, the settings too. A held Esc
/// closes only what was on top at its first press; its repeats close nothing. When that press found something of the chrome
/// open, none of its repeats reach the terminal either, also after nothing is open any more (the checker: Claude Code takes
/// one Esc as "interrupt" and a second as "rewind"); it ends when Esc is released or another key is pressed. A press that
/// found nothing open is the terminal's, repeats and all, as before.
@MainActor @Suite struct EscapeRepeatTests {
    func esc(_ r: TabStripViewTests.Rig, held: Bool, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        esc(r.window, held: held, flags)
    }

    func esc(_ window: NSWindow, held: Bool, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: held, keyCode: 53)!
    }

    func release(_ window: NSWindow, _ code: UInt16 = 53) -> NSEvent {
        NSEvent.keyEvent(with: .keyUp, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: code)!
    }

    func letter(_ window: NSWindow, held: Bool = false) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: "a", charactersIgnoringModifiers: "a", isARepeat: held, keyCode: 0)!
    }

    /// The app's way with a key: the chrome's monitor first; what it does not use goes on to the terminal (logged here).
    @MainActor final class Route {
        let chrome: ChromeView
        var terminal: [String] = []
        init(_ chrome: ChromeView) { self.chrome = chrome }
        func send(_ e: NSEvent) {
            if e.type == .keyUp { chrome.releaseKey(e); return }
            if !chrome.handleKey(e) { terminal.append(e.isARepeat ? "esc…" : e.keyCode == 53 ? "esc" : e.characters ?? "?") }
        }
    }

    @Test func aHeldEscapeClosesTheListAndNotTheSettings() {
        let r = TabStripViewTests.Rig(5)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        // Something inside the settings holds the keys (the language list, an entry being typed): the first press is its.
        var listOpen = true
        r.chrome.mayDismissSurface = { !listOpen }
        #expect(!r.chrome.handleKey(esc(r, held: false)))
        #expect(r.chrome.isSurfaceOpen)
        listOpen = false // the list closed itself with that press
        // The key repeats: kept here, the settings stay.
        for _ in 0 ..< 30 { #expect(r.chrome.handleKey(esc(r, held: true))) }
        #expect(r.chrome.isSurfaceOpen)
        r.chrome.releaseKey(release(r.window))
        // A new press closes the settings.
        #expect(r.chrome.handleKey(esc(r, held: false)))
        #expect(!r.chrome.isSurfaceOpen)
        // Nothing open any more, and still the repeats of that press stay here: the program never saw it begin.
        for _ in 0 ..< 30 { #expect(r.chrome.handleKey(esc(r, held: true))) }
        #expect(!r.chrome.holdsEscape && r.chrome.isEscapeSpent)
        // Released: the next press is the terminal's, repeats and all.
        r.chrome.releaseKey(release(r.window))
        #expect(!r.chrome.isEscapeSpent)
        #expect(!r.chrome.handleKey(esc(r, held: false)))
        for _ in 0 ..< 5 { #expect(!r.chrome.handleKey(esc(r, held: true))) }
    }

    /// The checker's case: the settings open, Esc held for 30 repeats. Every repeat is the chrome's, the terminal gets
    /// nothing at all; the settings went with the press.
    @Test func aHeldEscapeThatClosesTheSettingsSendsTheTerminalNothing() {
        let r = TabStripViewTests.Rig(5)
        let route = Route(r.chrome)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        r.chrome.mayDismissSurface = nil
        route.send(esc(r, held: false))
        #expect(!r.chrome.isSurfaceOpen)
        for _ in 0 ..< 30 { route.send(esc(r, held: true)) }
        route.send(release(r.window))
        #expect(route.terminal.isEmpty)
        // A press with nothing open: the terminal's, as before.
        route.send(esc(r, held: false))
        for _ in 0 ..< 3 { route.send(esc(r, held: true)) }
        route.send(release(r.window))
        #expect(route.terminal == ["esc", "esc…", "esc…", "esc…"])
    }

    @Test func theMenusAndTheResourceCardCloseOneAtATime() {
        let r = TabStripViewTests.Rig(14)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        r.chrome.mayDismissSurface = nil
        for open in [{ r.chrome.setPositionMenu(open: true) }, { r.chrome.setTabList(open: true) }] {
            open()
            #expect(r.chrome.holdsEscape)
            #expect(r.chrome.handleKey(esc(r, held: false)))
            #expect(!r.chrome.isPositionMenuOpen && !r.chrome.isTabListOpen && !r.chrome.isResourceCardOpen)
            for _ in 0 ..< 10 { #expect(r.chrome.handleKey(esc(r, held: true))) }
            #expect(r.chrome.isSurfaceOpen, "the settings under it stay")
            r.chrome.releaseKey(release(r.window))
        }
        // Without the settings: the menu goes with the first press, its repeats are swallowed to the end of the press.
        r.chrome.dismissSurface(animated: false)
        r.chrome.setPositionMenu(open: true)
        #expect(r.chrome.handleKey(esc(r, held: true)), "a repeat while it is open closes nothing")
        #expect(r.chrome.isPositionMenuOpen)
        #expect(r.chrome.handleKey(esc(r, held: false)))
        #expect(!r.chrome.isPositionMenuOpen)
        for _ in 0 ..< 10 { #expect(r.chrome.handleKey(esc(r, held: true))) }
        // The tab list the same.
        r.chrome.releaseKey(release(r.window))
        r.chrome.setTabList(open: true)
        #expect(r.chrome.handleKey(esc(r, held: false)))
        #expect(!r.chrome.isTabListOpen)
        for _ in 0 ..< 10 { #expect(r.chrome.handleKey(esc(r, held: true))) }
    }

    /// The resource card asked to stay (`showResources`): a repeat while it is open closes nothing, the press does, and the
    /// repeats after that stay here too, to the end of the press.
    @Test func theResourceCardClosesOnceToo() {
        let r = ResourceCardTests.Rig()
        r.chrome.showResources(of: "t1")
        #expect(r.chrome.isResourceCardOpen && r.chrome.holdsEscape)
        #expect(r.chrome.handleKey(esc(r.window, held: true)))
        #expect(r.chrome.isResourceCardOpen)
        #expect(r.chrome.handleKey(esc(r.window, held: false)))
        #expect(!r.chrome.isResourceCardOpen)
        for _ in 0 ..< 10 { #expect(r.chrome.handleKey(esc(r.window, held: true))) }
        r.chrome.releaseKey(release(r.window))
        #expect(!r.chrome.handleKey(esc(r.window, held: true)))
    }

    /// A press of another key ends the held Esc too (macOS repeats only the newest key), and only Esc's own release does.
    @Test func anotherKeyOrEscsReleaseEndsIt() {
        let r = TabStripViewTests.Rig(5)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        r.chrome.mayDismissSurface = nil
        #expect(r.chrome.handleKey(esc(r, held: false)))
        r.chrome.releaseKey(release(r.window, 0)) // the release of another key
        #expect(r.chrome.isEscapeSpent)
        #expect(!r.chrome.handleKey(letter(r.window)), "a letter is the terminal's")
        #expect(!r.chrome.isEscapeSpent)
        #expect(!r.chrome.handleKey(letter(r.window, held: true)))
    }

    /// A tab being named takes the press (the name field cancels); the repeats do not follow it into the terminal once the
    /// field is gone.
    @Test func aTabBeingNamedTakesThePressAndItsRepeats() {
        let r = TabNameTests.Rig(4)
        let route = Route(r.chrome)
        r.strip.beginRename(at: 2)
        #expect(r.strip.isRenaming)
        #expect(!r.chrome.handleKey(esc(r.window, held: false)), "the press is the name field's")
        r.editor?.doCommand(by: #selector(NSResponder.cancelOperation(_:)))
        #expect(!r.strip.isRenaming && r.window.firstResponder === r.terminal)
        for _ in 0 ..< 10 { route.send(esc(r.window, held: true)) }
        #expect(route.terminal.isEmpty)
    }

    @Test func modifiedEscapeAndOtherKeysAreUnchanged() {
        let r = TabStripViewTests.Rig(5)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        // ⌥Esc, ⌘Esc and ⌃Esc are not Esc here, held or not.
        for flags: NSEvent.ModifierFlags in [.option, .command, .control] {
            #expect(!r.chrome.handleKey(esc(r, held: true, flags)))
            #expect(!r.chrome.handleKey(esc(r, held: false, flags)))
            #expect(!r.chrome.isEscapeSpent)
        }
        #expect(r.chrome.isSurfaceOpen)
        // The arrows still repeat in the tab list.
        r.chrome.dismissSurface(animated: false)
        r.chrome.setTabList(open: true)
        let down = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                                    characters: "\u{F701}", charactersIgnoringModifiers: "\u{F701}", isARepeat: true, keyCode: 125)!
        #expect(r.chrome.handleKey(down))
        #expect(r.chrome.isTabListOpen)
    }
}
