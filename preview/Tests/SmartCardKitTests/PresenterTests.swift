import AppKit
import SmartKit
import Testing
import TestWaits
@testable import SmartCardKit

/// A pane that keeps the keys it gets, as the terminal would.
@MainActor
final class Pane: NSView {
    var keys: [String] = []
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) { keys.append(event.charactersIgnoringModifiers ?? "?") }
}

/// Something a callback on the main queue has done.
@MainActor
final class Flag { var isSet = false }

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

    /// Lets the main queue run (the read happens off it, the watcher reports on it) until it is `done`.
    func until(_ done: () -> Bool) async { await TestWaits.until { done() } }

    /// Only before a check that something did not happen: what is expected is waited for with `until`.
    func settle(_ ms: Int) async { try? await Task.sleep(for: .milliseconds(ms)) }

    /// Another file in the open card, once the card shows it.
    func switchCard(to url: URL) async {
        var ready = false
        presenter.onReady = { _, _ in ready = true }
        presenter.switchTo(target: SmartTarget(url: url, sourcePaneID: "p1"))
        await until { ready }
    }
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
        #expect(!r.presenter.handle(key: CardEscapeRepeatTests().held(r)))
        #expect(!r.presenter.handle(key: r.key("x")))
        #expect(r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        // A click into the card gives it the keys, and the click itself still reaches the card.
        #expect(!r.click(r.cardCentre))
        #expect(r.presenter.hasKeys)
    }

    @Test func spaceEscapeAndCommandWCloseAndGiveTheFocusBack() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.hasKeys)
        #expect(r.presenter.handle(key: r.space))
        #expect(!r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        #expect(r.pane.keys.isEmpty)

        for key in [r.escape, r.key("w", code: 13, .command)] {
            await r.open(keys: true)
            #expect(r.presenter.handle(key: key))
            #expect(!r.presenter.isCardOpen)
            #expect(r.pane.keys.isEmpty)
        }
    }

    @Test func aLetterClosesTheCardAndGoesToTheProgram() async {
        let r = Rig()
        await r.open(keys: true)
        #expect(r.presenter.handle(key: r.key("q")))
        #expect(!r.presenter.isCardOpen)
        #expect(r.window.firstResponder === r.pane)
        #expect(r.pane.keys == ["q"])
    }

    @Test func arrowsScrollTheCard() async {
        let r = Rig()
        await r.open(keys: true)
        let before = r.presenter.codeView?.enclosingScrollView?.contentView.bounds.minY ?? -1
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        #expect(r.presenter.handle(key: r.key("\u{F701}", code: 125)))
        let after = r.presenter.codeView?.enclosingScrollView?.contentView.bounds.minY ?? -1
        #expect(after > before)
        #expect(r.presenter.isCardOpen)
    }

    @Test func aPlainClickOutsideClosesAndIsSwallowedWhole() async {
        let r = Rig()
        await r.open()
        let outside = CGPoint(x: 40, y: 40)
        // A ⌘-click is SmartKit's.
        #expect(!r.click(outside, .command))
        #expect(r.presenter.isCardOpen)
        #expect(r.click(outside))
        #expect(!r.presenter.isCardOpen)
        // With nothing open, clicks are the program's.
        #expect(!r.click(outside))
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

    @Test func followsTheDiskWhenNothingIsUnsaved() async {
        let r = Rig()
        await r.open()
        r.scratch.replace(r.file, with: "yeni\nmetin\n")
        await r.until { r.presenter.codeView?.string == "yeni\nmetin\n" }
        #expect(r.presenter.codeView?.string == "yeni\nmetin\n")
    }

    @Test func spaceTypesWhileEditing() async {
        let r = Rig()
        await edit(r)
        #expect(!r.presenter.handle(key: r.space))
        #expect(r.presenter.isCardOpen && r.presenter.isEditing)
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
