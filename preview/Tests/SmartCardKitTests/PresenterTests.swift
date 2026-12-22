import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

/// A pane that keeps the keys it gets, as the terminal would.
@MainActor
final class Pane: NSView {
    var keys: [String] = []
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) { keys.append(event.charactersIgnoringModifiers ?? "?") }
}

/// A window that is never shown, a host, a pane in it and a presenter, as the app wires them.
@MainActor
final class Rig {
    let window: NSWindow
    let host: NSView
    let pane = Pane()
    let presenter = SmartCardPresenter()
    let scratch = Scratch()
    let file: URL

    init(text: String = (1 ... 80).map { "const satir\($0) = \($0)" }.joined(separator: "\n") + "\n", size: CGSize = CGSize(width: 1200, height: 700),
         window given: NSWindow? = nil) {
        _ = NSApplication.shared
        window = given ?? NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        host = NSView(frame: CGRect(origin: .zero, size: size))
        window.contentView = host
        pane.frame = host.bounds
        host.addSubview(pane)
        window.makeFirstResponder(pane)
        presenter.paneView = { [pane] _ in pane }
        presenter.listHost = { [host] in host }
        presenter.stillGlass = true
        file = scratch.put("src/dizin.ts", text)
    }

    var target: SmartTarget { SmartTarget(url: file, line: 40, sourcePaneID: "p1") }

    func open(keys: Bool = false) async {
        var ready = false
        presenter.onReady = { _, _ in ready = true }
        presenter.show(target: target, from: CGRect(x: 100, y: 300, width: 120, height: 20), in: host, keysToCard: keys)
        await until { ready }
    }

    func key(_ chars: String, code: UInt16 = 0, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                         characters: chars, charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code)!
    }
    var space: NSEvent { key(" ", code: 49) }
    var escape: NSEvent { key("\u{1b}", code: 53) }

    func mouse(_ type: NSEvent.EventType, at p: CGPoint, _ flags: NSEvent.ModifierFlags = [], count: Int = 1) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: host.convert(p, to: nil), modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber,
                           context: nil, eventNumber: 0, clickCount: count, pressure: 1)!
    }

    /// A click as the app's monitor sees it; true when the presenter used it up.
    @discardableResult
    func click(_ p: CGPoint, _ flags: NSEvent.ModifierFlags = []) -> Bool {
        let down = presenter.handle(mouse: mouse(.leftMouseDown, at: p, flags))
        let up = presenter.handle(mouse: mouse(.leftMouseUp, at: p, flags))
        return down && up
    }

    var cardCentre: CGPoint { let f = presenter.cardView!.frame; return CGPoint(x: f.midX, y: f.midY) }

    /// Lets the main queue run (the read happens off it, the watcher reports on it). It ends as soon as it is `done`; the
    /// limit is for a slow, busy machine: on GitHub's, 3 s were not always enough to read a film.
    func until(_ seconds: Double = 15, _ done: () -> Bool) async {
        let end = Date().addingTimeInterval(seconds)
        while !done(), Date() < end { try? await Task.sleep(for: .milliseconds(20)) }
    }

    func settle(_ ms: Int = 60) async { try? await Task.sleep(for: .milliseconds(ms)) }
}

@MainActor
@Suite("Smart card: keys and clicks", .serialized)
struct PresenterTests {
    @Test func takesNoKeysUntilClickedInto() async {
        let r = Rig()
        await r.open()
        #expect(r.presenter.isCardOpen)
        #expect(!r.presenter.hasKeys)
        // The golden rule: while the terminal has the focus every key is its own, Space and Esc included.
        #expect(!r.presenter.handle(key: r.space))
        #expect(!r.presenter.handle(key: r.escape))
        #expect(!r.presenter.handle(key: r.key("x")))
        #expect(r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        // A click into the card gives it the keys, and the click itself still reaches the card.
        #expect(!r.click(r.cardCentre))
        #expect(r.presenter.hasKeys)
    }

    @Test func spaceAndEscapeCloseAndGiveTheFocusBack() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.hasKeys)
        #expect(r.presenter.handle(key: r.space))
        #expect(!r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        #expect(r.pane.keys.isEmpty)

        await r.open(keys: true)
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isCardOpen)
        #expect(r.pane.keys.isEmpty)
    }

    @Test func aLetterClosesTheCardAndGoesToTheProgram() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.handle(key: r.key("q")))
        #expect(!r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        #expect(r.pane.keys == ["q"])
    }

    @Test func commandWClosesTheCardFirst() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.handle(key: r.key("w", code: 13, .command)))
        #expect(!r.presenter.isCardOpen)
        #expect(r.pane.keys.isEmpty)
    }

    @Test func arrowsScrollTheCard() async {
        let r = Rig()
        await r.open(keys: true)
        let before = r.presenter.codeView?.enclosingScrollView?.contentView.bounds.minY ?? -1
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        await r.settle()
        let after = r.presenter.codeView?.enclosingScrollView?.contentView.bounds.minY ?? -1
        #expect(after > before)
        #expect(r.presenter.isCardOpen)
    }

    @Test func aPlainClickOutsideClosesAndIsSwallowedWhole() async {
        let r = Rig()
        await r.open()
        let outside = CGPoint(x: 40, y: 40)
        #expect(r.click(outside))
        #expect(!r.presenter.isCardOpen)
        // With nothing open, clicks are the program's.
        #expect(!r.click(outside))
    }

    @Test func aCommandClickOutsideIsNotOurs() async {
        let r = Rig()
        await r.open()
        #expect(!r.click(CGPoint(x: 40, y: 40), .command))
        #expect(r.presenter.isCardOpen)
    }

    @Test func switchesToAnotherTarget() async {
        let r = Rig()
        await r.open()
        let other = r.scratch.put("README.md", "# Katalog\n")
        r.presenter.switchTo(target: SmartTarget(url: other, sourcePaneID: "p1"))
        await r.settle()
        #expect(r.presenter.describe.contains("card=README.md"))
        #expect(!r.presenter.hasKeys)
    }
}

@MainActor
@Suite("Smart card: editing", .serialized)
struct EditingTests {
    func edit(_ r: Rig) async {
        await r.open(keys: true)
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        #expect(r.presenter.isEditing)
        // The caret goes to the mentioned line.
        #expect(r.presenter.describe.contains("caret=40:"))
    }

    @Test func savesWithCommandS() async {
        let r = Rig()
        await edit(r)
        r.presenter.codeView?.insertText("// not ", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(r.presenter.isShowingUnsaved)
        #expect(r.presenter.handle(key: r.key("s", code: 1, .command)))
        #expect(!r.presenter.isShowingUnsaved)
        let text = (try? String(contentsOf: r.file, encoding: .utf8)) ?? ""
        #expect(text.contains("// not const satir40"))
    }

    @Test func refusesToSaveOverAChangeOnDisk() async {
        let r = Rig()
        await edit(r)
        r.presenter.codeView?.insertText("X", replacementRange: NSRange(location: NSNotFound, length: 0))
        r.scratch.replace(r.file, with: "Claude yazdı\n")
        await r.until { r.presenter.describe.contains("stale=true") }
        #expect(r.presenter.describe.contains("note=Changed on disk"))
        #expect(r.presenter.handle(key: r.key("s", code: 1, .command)))
        // Nothing of ours went to disk.
        #expect((try? String(contentsOf: r.file, encoding: .utf8)) == "Claude yazdı\n")
        #expect(r.presenter.isShowingUnsaved)
        // Reload brings the disk's text, and ⌘Z would bring ours back.
        #expect(r.presenter.press("reload"))
        #expect(r.presenter.codeView?.string == "Claude yazdı\n")
        #expect(r.presenter.codeView?.undoManager?.canUndo == true)
    }

    @Test func followsTheDiskWhenNothingIsUnsaved() async {
        let r = Rig()
        await r.open()
        r.scratch.replace(r.file, with: "yeni\nmetin\n")
        await r.until { r.presenter.codeView?.string == "yeni\nmetin\n" }
        #expect(r.presenter.codeView?.string == "yeni\nmetin\n")
    }

    @Test func unsavedEditsHoldTheClose() async {
        let r = Rig()
        await edit(r)
        r.presenter.codeView?.insertText("Y", replacementRange: NSRange(location: NSNotFound, length: 0))
        // Hiding the panel keeps the card and its edits as they are, without asking.
        var hid: Bool?
        r.presenter.confirmUnsaved(.hidePanel) { hid = $0 }
        #expect(hid == true)
        #expect(r.presenter.isShowingUnsaved)

        var answer: Bool?
        r.presenter.confirmUnsaved(.closeTab) { answer = $0 }
        #expect(answer == nil)
        #expect(r.presenter.describe.contains("note=Unsaved changes"))
        #expect(r.presenter.press("cancel"))
        #expect(answer == false)
        #expect(r.presenter.isCardOpen)

        answer = nil
        r.presenter.confirmUnsaved(.quit) { answer = $0 }
        #expect(r.presenter.press("discard"))
        #expect(answer == true)
        #expect(!r.presenter.isShowingUnsaved)
        #expect(!r.presenter.isCardOpen)
    }

    @Test func spaceTypesWhileEditing() async {
        let r = Rig()
        await edit(r)
        // Space is text while editing; Esc leaves editing and keeps the card.
        #expect(!r.presenter.handle(key: r.space))
        #expect(r.presenter.isCardOpen)
        _ = r.presenter.handle(key: r.escape)
        #expect(!r.presenter.isEditing)
        #expect(r.presenter.isCardOpen)
    }
}

@MainActor
@Suite("Smart card: the list", .serialized)
struct ListTests {
    @Test func listTakesKeysAndLettersGoToTheProgram() async {
        let r = Rig()
        let other = r.scratch.put("README.md", "# x\n")
        r.presenter.showList(targets: [r.target, SmartTarget(url: other, sourcePaneID: "p1")])
        #expect(r.presenter.isListOpen)
        #expect(r.presenter.hasKeys)
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        #expect(r.presenter.describe.contains("selected=1"))
        // Space shows the selected one beside the list; the list keeps the keys.
        #expect(r.presenter.handle(key: r.space))
        await r.settle(120)
        #expect(r.presenter.describe.contains("card=README.md"))
        #expect(r.presenter.describe.contains("keys=list"))
        // A letter closes both and goes to the program.
        #expect(r.presenter.handle(key: r.key("k")))
        #expect(!r.presenter.isListOpen)
        #expect(!r.presenter.isCardOpen)
        #expect(r.pane.keys == ["k"])
        #expect(r.window.firstResponder === r.pane)
    }
}
