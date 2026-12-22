import AppKit
import PDFKit
import SmartKit
import Testing
import TestWaits
@testable import SmartCardKit

/// PDFs drawn here with CoreGraphics: numbered pages of 400 × 500 points.
enum TestPDF {
    /// `links`: addresses of the first page, each a band of 50 points over the whole width, from the top. `jumps`: the same,
    /// to the top of a page of the document; 0 leaves the band free.
    static func make(_ pages: Int, title: String = "Sayfa", links: [String] = [], jumps: [Int] = [], password: String? = nil) -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 400, height: 500)
        var info: [CFString: Any] = [:]
        if let password { info = [kCGPDFContextUserPassword: password, kCGPDFContextOwnerPassword: password] }
        let context = CGContext(consumer: CGDataConsumer(data: data)!, mediaBox: &box, info as CFDictionary)!
        for page in 1 ... pages {
            context.beginPDFPage(nil)
            context.textPosition = CGPoint(x: 40, y: 440)
            CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "\(title) \(page)", attributes: [.font: NSFont.systemFont(ofSize: 36)])), context)
            func band(_ i: Int) -> CGRect { CGRect(x: 0, y: 500 - CGFloat(i + 1) * 50, width: 400, height: 50) }
            if page == 1 {
                for (i, link) in links.enumerated() { context.setURL(URL(string: link)! as CFURL, for: band(i)) }
                for (i, target) in jumps.enumerated() where target > 0 { context.setDestination("sayfa\(target)" as CFString, for: band(i)) }
            }
            if jumps.contains(page) { context.addDestination("sayfa\(page)" as CFString, at: CGPoint(x: 0, y: 500)) }
            context.endPDFPage()
        }
        context.closePDF()
        return data as Data
    }
}

/// PDFs in the card, drawn in the app's own process (Quick Look's controls live in another one and do not answer in a
/// panel that is never active).
@MainActor
@Suite("Smart card: a PDF", .serialized)
struct PDFTests {
    func open(_ p: PageRig, _ data: Data, _ name: String = "belge.pdf", keys: Bool = false) async -> URL {
        let url = p.r.scratch.put(name, data)
        await p.r.open(url)
        p.r.card.layoutSubtreeIfNeeded()
        if keys { _ = p.r.presenter.handle(mouse: p.r.mouse(.leftMouseDown, at: p.r.onCard(80, 25))) }
        return url
    }

    func view(_ p: PageRig) -> PDFView? { p.r.presenter.card?.first(PDFView.self) }

    /// The page at the top edge, from 1.
    func page(_ v: PDFView) -> Int {
        let top = CGPoint(x: v.bounds.midX, y: v.isFlipped ? 8 : v.bounds.height - 8)
        return v.page(for: top, nearest: true).flatMap { v.document?.index(for: $0) }.map { $0 + 1 } ?? 0
    }

    /// Through the window, as AppKit would. (Never `postEvent`: it stops the main run loop, and the test process ends there
    /// with status 0.)
    func click(_ p: PageRig, _ v: PDFView, page index: Int, _ point: CGPoint) throws {
        try #require(!p.r.window.canBecomeKey)
        let page = try #require(v.document?.page(at: index))
        let at = p.r.host.convert(v.convert(point, from: page), from: v)
        let down = p.r.mouse(.leftMouseDown, at: at), up = p.r.mouse(.leftMouseUp, at: at)
        let hit = p.r.host.hitTest(p.r.host.superview?.convert(down.locationInWindow, from: nil) ?? down.locationInWindow)
        #expect(hit?.acceptsFirstMouse(for: down) == true, "\(String(describing: hit))")
        #expect(!p.r.presenter.handle(mouse: down))
        p.r.window.sendEvent(down)
        p.r.window.sendEvent(up)
    }

    @Test func itFillsTheCardsWidthFromTheTopOfItsFirstPage() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(12))
        let v = try #require(view(p), "\(p.r.presenter.describe)")
        #expect(p.r.buttons == ["preview", "finder", "close"])
        #expect(v.displayMode == .singlePageContinuous && page(v) == 1)
        let first = try #require(v.document?.page(at: 0))
        let r = v.convert(first.bounds(for: .cropBox), from: first)
        #expect(r.width > v.bounds.width * 0.9 && r.width <= v.bounds.width)
        #expect(abs((v.isFlipped ? r.minY : v.bounds.height - r.maxY)) < 24, "\(r) in \(v.bounds)")
        #expect(v.first(NSScrollView.self) != nil)
    }

    @Test func theKeysScrollAndClose() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(12))
        // The terminal has the keys until the card is clicked.
        #expect(await !p.press("\u{F72D}", 121))
        _ = p.r.presenter.handle(mouse: p.r.mouse(.leftMouseDown, at: p.r.onCard(80, 25)))
        let v = try #require(view(p)), clip = try #require(v.documentView?.enclosingScrollView?.contentView)
        func y() -> CGFloat { clip.bounds.minY }
        let top = y()
        #expect(page(v) == 1)
        #expect(await p.press("\u{F701}", 125))
        await p.r.until { y() > top }
        let line = y()
        #expect(line > top && line - top < v.bounds.height / 2)
        #expect(await p.press("\u{F72D}", 121))
        await p.r.until { y() - line > (line - top) * 2 }
        #expect(y() - line > (line - top) * 2)
        #expect(await p.press("\u{F72B}", 119))
        await p.r.until { page(v) >= 11 }
        #expect(page(v) >= 11)
        #expect(await p.press("\u{F72C}", 116))
        #expect(await p.press("\u{F700}", 126))
        #expect(await p.press("\u{F729}", 115))
        await p.r.until { page(v) == 1 && abs(y() - top) < 2 }
        #expect(page(v) == 1 && abs(y() - top) < 2)
        // The same after a click into the document.
        try click(p, v, page: 0, CGPoint(x: 200, y: 300))
        #expect(p.r.presenter.hasKeys)
        #expect(await p.press("\u{F72B}", 119))
        await p.r.until { page(v) >= 11 }
        #expect(page(v) >= 11)
        #expect(await p.press(" ", 49))
        #expect(!p.r.presenter.isCardOpen && p.r.window.firstResponder === p.r.pane)
        _ = await open(p, TestPDF.make(2), keys: true)
        #expect(await p.press("\u{1b}", 53))
        #expect(!p.r.presenter.isCardOpen)
    }

    @Test func textCanBeSelectedAndCopied() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(2), keys: true)
        let v = try #require(view(p))
        try click(p, v, page: 0, CGPoint(x: 200, y: 300))
        #expect(await p.press("a", 0, .command))
        await p.r.until { v.currentSelection?.string?.contains("Sayfa 2") == true }
        #expect(v.currentSelection?.string?.contains("Sayfa 2") == true)
        // ⌘C would write the general pasteboard: that it finds the document is enough here.
        let responder = try #require(p.r.window.firstResponder as? NSView)
        #expect(responder.isDescendant(of: v) && responder.responds(to: #selector(NSText.copy(_:))))
    }

    /// One after another in the same document, and all of them again. The card takes these clicks itself: PDFKit does not
    /// tell of every one (macOS 27.0.1, docs/ci.md).
    @Test func onlyWebLinksOpen() async throws {
        let p = PageRig()
        let other = p.r.scratch.put("baska.txt", "x")
        let links = [other.absoluteString, "zembil-test://x", "mailto:a@example.com", "https://example.com/a?b=1", "http://example.com/"]
        _ = await open(p, TestPDF.make(2, links: links))
        let v = try #require(view(p))
        var wanted: [String] = []
        for i in Array(links.indices) + Array(links.indices) {
            try click(p, v, page: 0, CGPoint(x: 200, y: 475 - CGFloat(i) * 50))
            if i >= 3 { wanted.append("openInBrowser \(links[i])") }
            await p.r.until { p.acted.count >= wanted.count }
            #expect(p.acted == wanted, "\(links[i])")
        }
        // Nothing of the others comes later either.
        await p.r.settle(150)
        #expect(p.acted == wanted && p.shown == "belge.pdf" && p.r.presenter.isCardOpen)
        // What a document may ask for without an address.
        for action in [PDFActionNamed(name: .print), PDFActionNamed(name: .find), PDFActionRemoteGoTo(pageIndex: 0, at: .zero, fileURL: other)] as [PDFAction] { v.perform(action) }
        #expect(p.acted == wanted && p.shown == "belge.pdf")
        v.perform(PDFActionNamed(name: .lastPage))
        #expect(v.currentPage.flatMap { v.document?.index(for: $0) } == 1)
    }

    /// Only over a link does the card stand in for PDFKit, whose gestures stay whole. A press that is let go somewhere else
    /// opens nothing; a hand that shakes a little still clicks.
    @Test func aLinkIsFollowedWhereItWasPressed() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(2, links: ["https://example.com/0", "https://example.com/1"]))
        let v = try #require(view(p)), page = try #require(v.document?.page(at: 0)), body = try #require(p.r.presenter.card?.body as? PDFBody)
        func at(_ y: CGFloat) -> CGPoint { p.r.host.convert(v.convert(CGPoint(x: 200, y: y), from: page), from: v) }
        func hit(_ y: CGFloat) -> NSView? { p.r.host.hitTest(p.r.host.superview?.convert(at(y), from: p.r.host) ?? at(y)) }
        #expect(hit(475) === body && hit(425) === body && hit(200) === v)
        #expect(!v.gestureRecognizers.isEmpty)
        func send(_ steps: [(NSEvent.EventType, CGFloat)]) { for (type, y) in steps { p.r.window.sendEvent(p.r.mouse(type, at: at(y))) } }
        send([(.leftMouseDown, 475), (.leftMouseUp, 425)])
        send([(.leftMouseDown, 475), (.leftMouseDragged, 300), (.leftMouseUp, 200)])
        #expect(p.acted.isEmpty)
        send([(.leftMouseDown, 475), (.leftMouseDragged, 474), (.leftMouseUp, 474)])
        send([(.leftMouseDown, 425), (.leftMouseUp, 425)])
        #expect(p.acted == ["openInBrowser https://example.com/0", "openInBrowser https://example.com/1"])
        // As a click beside it: the keys for a selection are the document's.
        #expect(p.r.window.firstResponder === v)
    }

    /// The release of a press held longer than a click's time counts 0, the second click of a double-click 2.
    @Test func aSlowPressIsAClickAndADoubleClickOpensOnePage() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(12, links: ["https://example.com/0"], jumps: [0, 9]))
        let v = try #require(view(p)), first = try #require(v.document?.page(at: 0))
        func press(_ y: CGFloat, _ down: Int, _ up: Int) {
            let at = p.r.host.convert(v.convert(CGPoint(x: 200, y: y), from: first), from: v)
            p.r.window.sendEvent(p.r.mouse(.leftMouseDown, at: at, count: down))
            p.r.window.sendEvent(p.r.mouse(.leftMouseUp, at: at, count: up))
        }
        press(475, 1, 0)
        #expect(p.acted == ["openInBrowser https://example.com/0"])
        press(475, 1, 1)
        press(475, 2, 2)
        #expect(p.acted.count == 2)
        // In the document every quick click counts.
        for (down, up) in [(1, 0), (2, 2), (3, 3)] {
            v.go(to: first)
            await p.r.until { page(v) == 1 }
            press(425, down, up)
            await p.r.until { page(v) == 9 }
            #expect(page(v) == 9, "\(down) \(up)")
        }
        #expect(p.acted.count == 2)
    }

    @Test func aLinkInsideTheDocumentMovesInIt() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(12, jumps: [9, 5]))
        let v = try #require(view(p))
        for (i, target) in [9, 5].enumerated() {
            v.go(to: try #require(v.document?.page(at: 0)))
            await p.r.until { page(v) == 1 }
            try click(p, v, page: 0, CGPoint(x: 200, y: 475 - CGFloat(i) * 50))
            await p.r.until { page(v) == target }
            #expect(page(v) == target)
        }
        #expect(p.acted.isEmpty && p.shown == "belge.pdf")
    }

    @Test func aNewVersionKeepsThePage() async throws {
        let p = PageRig()
        let url = await open(p, TestPDF.make(12))
        let v = try #require(view(p))
        v.go(to: PDFDestination(page: try #require(v.document?.page(at: 6)), at: CGPoint(x: 0, y: 380)))
        await p.r.until { page(v) == 7 }
        #expect(page(v) == 7)
        /// Where the reader's place on page 7 is in the view.
        func place() -> CGFloat { v.document?.page(at: 6).map { v.convert(CGPoint(x: 0, y: 380), from: $0).y } ?? -1000 }
        let before = place()
        p.r.scratch.replace(url, with: TestPDF.make(14, title: "Yeni"))
        await p.r.until { v.document?.pageCount == 14 && v.document?.page(at: 6)?.string?.contains("Yeni 7") == true }
        #expect(v.document?.pageCount == 14 && v.document?.page(at: 6)?.string?.contains("Yeni 7") == true)
        await p.r.until { page(v) == 7 && abs(place() - before) < 3 }
        #expect(page(v) == 7 && abs(place() - before) < 3, "\(before) → \(place())")
        // Half of a file: the last whole one stays.
        p.r.scratch.replace(url, with: Data(TestPDF.make(3).prefix(300)))
        await p.r.settle(400)
        #expect(v.document?.pageCount == 14 && page(v) == 7 && abs(place() - before) < 3, "\(before) → \(place())")
        // Fewer pages than that: the last one.
        p.r.scratch.replace(url, with: TestPDF.make(3))
        await p.r.until { v.document?.pageCount == 3 && page(v) >= 2 }
        #expect(v.document?.pageCount == 3 && page(v) >= 2)
    }

    @Test func aLockedOneTakesItsPassword() async throws {
        let p = PageRig()
        _ = await open(p, TestPDF.make(3, password: "gizli"))
        let v = try #require(view(p)), field = try #require(v.first(NSSecureTextField.self))
        #expect(v.document?.isLocked == true)
        let e = p.r.mouse(.leftMouseDown, at: p.r.host.convert(CGPoint(x: field.bounds.midX, y: field.bounds.midY), from: field))
        #expect(!p.r.presenter.handle(mouse: e))
        p.r.window.makeFirstResponder(field)
        // Letters, a space and the arrows are the field's; nothing closes the card.
        for (c, code) in [("x", 7), (" ", 49), ("\u{7f}", 51), ("\u{7f}", 51), ("g", 5), ("i", 34), ("z", 6), ("l", 37), ("i", 34)] as [(String, UInt16)] { #expect(await !p.press(c, code)) }
        await p.r.until { field.stringValue == "gizli" }
        #expect(field.stringValue == "gizli" && p.r.presenter.isCardOpen)
        await p.press("\r", 36)
        await p.r.until { v.document?.isLocked == false }
        #expect(v.document?.isLocked == false && p.r.pane.keys.isEmpty)
        await p.r.until { p.r.presenter.hasKeys }
        #expect(p.r.presenter.hasKeys, "\(p.r.presenter.describe)")
        #expect(await p.press("\u{1b}", 53))
        #expect(!p.r.presenter.isCardOpen)
    }

    @Test func aBrokenOneIsQuickLooksUntilItIsWhole() async {
        let p = PageRig()
        let url = await open(p, Data("%PDF-1.4\nyarim".utf8))
        await p.r.until { p.r.presenter.card?.body is QuickLookBody }
        #expect(view(p) == nil && p.r.presenter.card?.body is QuickLookBody)
        p.r.scratch.replace(url, with: TestPDF.make(3))
        await p.r.until { view(p)?.document != nil }
        #expect(view(p)?.document?.pageCount == 3)
    }

    @Test(.enabled(if: measuresSpeed)) func openingALargeOneKeepsTheMainThreadFree() async throws {
        let p = PageRig()
        let url = p.r.scratch.put("buyuk.pdf", TestPDF.make(3000))
        await p.r.open(url)
        #expect(view(p)?.document?.pageCount == 3000)
        #expect(p.r.presenter.lastShowMs < 250, "\(p.r.presenter.lastShowMs)")
    }
}
