import AppKit
import SmartKit
import Testing
@testable import SmartCardKit

extension Rig {
    /// Keys as the demo types them: the presenter's monitor first, then the window.
    func type(_ text: String) {
        for ch in text {
            let e = key(String(ch), code: ch == " " ? 49 : 0)
            if !presenter.handle(key: e) { window.sendEvent(e) }
        }
    }

    var commandS: NSEvent { key("s", code: 1, .command) }
    var commandZ: NSEvent { key("z", code: 6, .command) }
    var commandShiftZ: NSEvent { key("z", code: 6, [.command, .shift]) }
    var disk: String { (try? String(contentsOf: file, encoding: .utf8)) ?? "" }
    var body: CodeBody? { presenter.codeBody }

    /// What was typed or reloaded so far is a step of ⌘Z of its own: the event it belongs to has ended.
    func endUndoStep() async { await until { presenter.codeView?.undoManager?.groupingLevel == 0 } }

    func edit() async {
        await open(keys: true)
        _ = presenter.press("edit")
        await until { presenter.isEditing }
    }

    /// The colour of a pixel of a view, drawn without a screen at 1×.
    func pixel(_ view: NSView, x: Int, y: Int) -> (r: Int, g: Int, b: Int) {
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        let w = Int(view.bounds.width), h = Int(view.bounds.height)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let layer = view.layer else { return (0, 0, 0) }
        CATransaction.flush()
        layer.render(in: ctx)
        guard let data = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return (0, 0, 0) }
        let i = (h - 1 - y) * w * 4 + x * 4
        return (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
    }
}

@MainActor
@Suite("Smart card: saving never loses the newer file", .serialized)
struct SaveSafetyTests {
    /// The morning check: edit, Claude rewrites the file, ⌘S refuses, Reload, ⌘Z, ⌘S. Claude's change must survive, and
    /// ⌘Z must bring back what was typed.
    @Test func undoingAReloadKeepsTheRefusal() async throws {
        let r = Rig()
        await r.edit()
        r.type("XYZ")
        await r.endUndoStep()
        let typed = try #require(r.presenter.codeView?.string)
        #expect(typed.contains("XYZ"))
        #expect(r.presenter.isShowingUnsaved)

        let claude = r.disk.replacingOccurrences(of: "const satir38 = 38", with: "// claude")
        r.scratch.replace(r.file, with: claude)
        await r.until { r.body?.isStale == true }
        #expect(r.presenter.describe.contains("note=Changed on disk"))
        #expect(r.presenter.handle(key: r.commandS))
        #expect(r.disk == claude)
        #expect(r.presenter.describe.contains("note=Not saved"))

        #expect(r.presenter.press("reload"))
        #expect(r.presenter.codeView?.string == claude)
        #expect(!r.presenter.isShowingUnsaved)
        await r.endUndoStep()

        // ⌘Z takes the reload back: the typing returns, and with it the older base and the stale mark.
        #expect(r.presenter.handle(key: r.commandZ))
        #expect(r.presenter.codeView?.string == typed)
        #expect(r.body?.isStale == true)
        #expect(r.presenter.isShowingUnsaved)
        #expect(r.presenter.describe.contains("note=Changed on disk"))
        // The header follows: the unsaved dot and an enabled Save.
        #expect(r.presenter.cardView.map { ($0 as? SmartCardView)?.header.isDirty } == true)

        // ⌘S, and Save from the header, refuse; the disk keeps Claude's change.
        #expect(r.presenter.handle(key: r.commandS))
        #expect(r.disk == claude)
        #expect(r.presenter.describe.contains("note=Not saved"))
        #expect(r.presenter.press("save"))
        #expect(r.disk == claude)

        // ⇧⌘Z: the reload again, and the base with it.
        #expect(r.presenter.handle(key: r.commandShiftZ))
        #expect(r.presenter.codeView?.string == claude)
        #expect(r.body?.isStale == false)
        #expect(!r.presenter.isShowingUnsaved)
    }

    /// Typing and Reload in one undo group (no event between them, as in a ctl run with `events off`): ⌘Z takes both
    /// back, and ⌘S still writes nothing over the newer file.
    @Test func oneGroupStillWritesNothingOver() async throws {
        let r = Rig()
        await r.edit()
        let undo = try #require(r.presenter.codeView?.undoManager)
        undo.beginUndoGrouping()
        r.type("Q")
        let claude = r.disk.replacingOccurrences(of: "const satir41 = 41", with: "// claude 41")
        r.scratch.replace(r.file, with: claude)
        await r.until { r.body?.isStale == true }
        #expect(r.presenter.press("reload"))
        undo.endUndoGrouping()
        #expect(r.presenter.handle(key: r.commandZ))
        #expect(r.body?.isStale == true)
        _ = r.presenter.handle(key: r.commandS)
        _ = r.presenter.press("save")
        #expect(r.disk == claude)
    }
}

@MainActor
@Suite("Smart card: the app's question about unsaved edits", .serialized)
struct ConfirmTests {
    func unsaved() async -> Rig {
        let r = Rig()
        await r.edit()
        r.presenter.codeView?.insertText("Y", replacementRange: NSRange(location: NSNotFound, length: 0))
        return r
    }

    @Test func aClickOutsideAndCommandWKeepTheQuestion() async {
        let r = await unsaved()
        var answer: Bool?
        r.presenter.confirmUnsaved(.quit) { answer = $0 }
        // A plain click outside is swallowed; the question and its Cancel stay.
        #expect(r.click(CGPoint(x: 40, y: 40)))
        #expect(answer == nil && r.presenter.isCardOpen)
        #expect(r.presenter.describe.contains("[save,discard,cancel]"))
        #expect(r.presenter.handle(key: r.key("w", code: 13, .command)))
        #expect(answer == nil && r.presenter.isCardOpen)
        #expect(r.presenter.describe.contains("[save,discard,cancel]"))
        #expect(r.presenter.press("save"))
        #expect(answer == true && !r.presenter.isCardOpen)
        #expect(r.disk.contains("Y"))
    }

    /// Hiding the panel keeps the card and its edits as they are, without asking.
    @Test func hidingThePanelAsksNothing() async {
        let r = await unsaved()
        var answer: Bool?
        r.presenter.confirmUnsaved(.hidePanel) { answer = $0 }
        #expect(answer == true)
        #expect(r.presenter.isCardOpen && r.presenter.isShowingUnsaved && r.card.noteText == nil)
    }

    @Test func everyCallerGetsAnAnswer() async {
        let r = await unsaved()
        var a: Bool?, b: Bool?
        r.presenter.confirmUnsaved(.closePane) { a = $0 }
        r.presenter.confirmUnsaved(.quit) { b = $0 }
        #expect(r.presenter.press("cancel"))
        #expect(a == false)
        #expect(b == false)
        #expect(r.presenter.isCardOpen)
        #expect(r.presenter.isShowingUnsaved)
    }

    @Test func droppingTheEditsAnswersYes() async {
        let r = await unsaved()
        var answer: Bool?
        r.presenter.confirmUnsaved(.closeTab) { answer = $0 }
        r.presenter.discardAndClose()
        #expect(answer == true)
        #expect(!r.presenter.isCardOpen)
    }

    /// close() asks, as ✕ and ⌘W do, whether or not the list is open.
    @Test func closeAsksBeforeDroppingEdits() async {
        let r = await unsaved()
        r.presenter.close()
        #expect(r.presenter.isCardOpen)
        #expect(r.presenter.isShowingUnsaved)
        #expect(r.presenter.describe.contains("note=Unsaved changes"))
    }
}

@MainActor
@Suite("Smart card: where it stands and how it looks", .serialized)
struct PlacementTests {
    /// A narrow panel: the card stays beside the mention, narrower, instead of covering it.
    @Test func neverCoversTheMention() async {
        let r = Rig(size: CGSize(width: 760, height: 420))
        let mention = CGRect(x: 130, y: 200, width: 181, height: 18)
        var ready = false
        r.presenter.onReady = { _, _ in ready = true }
        r.presenter.show(target: r.target, from: mention, in: r.host, keysToCard: false)
        await r.until { ready }
        let frame = r.presenter.cardView?.frame ?? .zero
        #expect(!frame.intersects(mention))
        #expect(frame.width >= SmartCardPresenter.narrowest)
        #expect(frame.minX >= mention.maxX)
    }

    /// Too narrow on both sides: above or below it.
    @Test func goesAboveOrBelowWhenNothingFitsBeside() async {
        let r = Rig(size: CGSize(width: 600, height: 700))
        let mention = CGRect(x: 200, y: 560, width: 200, height: 18)
        var ready = false
        r.presenter.onReady = { _, _ in ready = true }
        r.presenter.show(target: r.target, from: mention, in: r.host, keysToCard: false)
        await r.until { ready }
        let frame = r.presenter.cardView?.frame ?? .zero
        #expect(!frame.intersects(mention))
        #expect(frame.height >= SmartCardPresenter.lowest)
    }

    /// The mint ring lies above the glass and the body, on the card and on the list.
    @Test func theKeyRingIsOnTop() async throws {
        let r = Rig()
        await r.open()
        let card = try #require(r.presenter.cardView as? SmartCardView)
        #expect(card.subviews.last === card.ring)
        let mid = Int(card.bounds.height / 2)
        let without = r.pixel(card, x: 0, y: mid)
        #expect(abs(without.g - without.r) < 24)
        #expect(!r.click(r.cardCentre))
        #expect(r.presenter.hasKeys)
        let with = r.pixel(card, x: 0, y: mid)
        #expect(with.g > with.r + 60)

        r.presenter.close()
        r.presenter.showList(targets: [r.target])
        let list = try #require(r.presenter.listView as? SmartListView)
        #expect(list.subviews.last === list.ring)
        let edge = r.pixel(list, x: 0, y: Int(list.bounds.height / 2))
        #expect(edge.g > edge.r + 60)
    }

    @Test func wrappedRowsKeepTheIndentation() async throws {
        #expect(CodeTextView.indentColumns("    return x", width: 40) == 4)
        #expect(CodeTextView.indentColumns("\t  x", width: 40) == 6)
        #expect(CodeTextView.indentColumns("        x", width: 5) == 5)
        let long = "      " + Array(repeating: "kelime", count: 60).joined(separator: " ")
        let r = Rig(text: "a\n" + long + "\nb\n")
        await r.open()
        let code = try #require(r.presenter.codeView as? CodeTextView)
        let content = try #require(code.textContentStorage)
        var indent: CGFloat?
        content.enumerateTextElements(from: content.documentRange.location, options: []) { element in
            guard let p = element as? NSTextParagraph, p.attributedString.string.hasPrefix("      ") else { return true }
            indent = (p.attributedString.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.headIndent
            return false
        }
        #expect(indent == 6 * code.colors.column)
    }

    /// The gutter is as wide as the last line number needs, also when it is known only after the text arrived.
    @Test func gutterFitsLongNumbers() async throws {
        let r = Rig(text: (1 ... 12000).map { "x\($0)" }.joined(separator: "\n") + "\n")
        await r.open()
        let pane = try #require(r.body?.pane)
        let digit = ("0" as NSString).size(withAttributes: [.font: pane.style.codeFont]).width
        await r.until { pane.gutter.frame.maxX >= 5 * digit + 12 }
        #expect(pane.gutter.frame.maxX >= 5 * digit + 12)
    }

    @Test func narrowTablesSpreadAndNumberTitlesAlignRight() async throws {
        let r = Rig()
        let csv = r.scratch.put("fiyat.csv", "ad,fiyat\nkalem,12\ndefter,40\n")
        await r.open(csv)
        let table = try #require(r.presenter.cardView.flatMap { ($0 as? SmartCardView)?.body as? TableBody })
        let sheet = try #require(table.sheetForTests)
        let room = (sheet.superview?.bounds.width ?? 0) - 8
        #expect(sheet.widths.reduce(0, +) > room - CGFloat(sheet.widths.count) - 1)
        #expect(table.table.numeric == [false, true])
    }
}
