import AppKit
import LocaleKit
import PanelKit
import QuickLookUI
import SmartKit
import Testing
import TestWaits
import WebKit
@testable import SmartCardKit

extension PageRig {
    /// A wheel or a trackpad over the middle of the card's body, given to the window as the window server would: made here,
    /// never posted, so no other window hears of it. Negative: further down.
    func wheel(_ points: Int32, sideways: Int32 = 0, times: Int = 10) async {
        #expect(!NSApp.isActive && !r.window.isKeyWindow)
        let body = r.card.bodyHost
        // An event of no window has its place in the screen's figures, and the window takes them for its own.
        let place = body.convert(CGPoint(x: body.bounds.midX, y: body.bounds.midY), to: nil)
        for _ in 0 ..< times {
            let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: points, wheel2: sideways, wheel3: 0)!
            event.location = CGPoint(x: place.x, y: (NSScreen.screens.first?.frame.height ?? 0) - place.y)
            r.window.sendEvent(NSEvent(cgEvent: event)!)
            await r.settle(16)
        }
    }

    /// Turned on until the page says so. What comes before WebKit has told us how long the page is goes nowhere, and on a busy
    /// machine that is more than one turn.
    func wheel(_ points: Int32, sideways: Int32 = 0, until expression: String) async -> Bool {
        var limit = Patience()
        while !limit.isOver() {
            await wheel(points, sideways: sideways, times: 1)
            if await js(expression) == "true" { return true }
        }
        return false
    }

    /// Where the page is once the wheel's turns have all arrived and its glide has ended.
    func atRest() async -> String {
        var before = "", now = await js("scrollY")
        while before != now { before = now; await r.settle(120); now = await js("scrollY") }
        return now
    }

    /// Where some words of the page's text stand, from the top of the view.
    func top(_ words: String) async -> Double {
        let find = "(() => { const w = document.createTreeWalker(document.querySelector('main'), 4), r = document.createRange(); for (let n; n = w.nextNode();) { const i = n.data.indexOf('\(words)'); if (i >= 0) { r.setStart(n, i); r.setEnd(n, i + 1); return r.getBoundingClientRect().top } } })()"
        return Double(await js(find)) ?? .nan
    }

    /// The first character in sight of the long paragraph the reader is in: the numbered word before it, and how far after it.
    func firstInSight() async -> String {
        await js("(() => { const p = [...document.querySelectorAll('main p')].find(n => n.getBoundingClientRect().bottom > 1), c = document.caretRangeFromPoint(p.getBoundingClientRect().left + 20, 1), t = c.startContainer.data, i = t.lastIndexOf('satir', c.startOffset); return t.slice(i, t.indexOf(' ', i) + 1) + '|' + (c.startOffset - i) })()")
    }

    /// Where such a character stands; the space at which a line breaks stands nowhere, and the one after it counts.
    func top(ofCharacter place: String) async -> Double {
        let parts = place.split(separator: "|")
        guard parts.count == 2 else { return .nan }
        let find = "(() => { const w = document.createTreeWalker(document.querySelector('main'), 4), r = document.createRange(); for (let n; n = w.nextNode();) { let i = n.data.indexOf('\(parts[0])'); if (i < 0) continue; for (i += \(parts[1]); i < n.length; i++) { r.setStart(n, i); r.setEnd(n, i + 1); const b = r.getBoundingClientRect(); if (b.height) return b.top } } })()"
        return Double(await js(find)) ?? .nan
    }

    /// A click on the first thing of a kind.
    func click(on selector: String) async {
        let at = await js("(r => [r.x + 20, r.y + r.height / 2].join())(document.querySelector('\(selector)').getBoundingClientRect())").split(separator: ",").compactMap { Double($0) }
        await click(at.first ?? 0, at.last ?? 0)
    }

    /// The header clicked: the card has the keys, the page has not.
    func clickHeader() { _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25))) }
}

/// Markdown in the card, drawn by us in the card's own process (the owner, 2026-12-24: with a Quick Look extension for
/// Markdown installed the preview could not be scrolled).
@MainActor
@Suite("Smart card: Markdown", .serialized)
struct MarkdownCardTests {
    static let long = "# Notlar\n\n" + (1 ... 200).map { "Satır \($0), biraz uzunca bir cümleyle.\n\n" }.joined()

    // MARK: scrolling

    @Test func theWheelScrollsItInAPanelThatIsNeverKey() async {
        let p = PageRig()
        await p.open(Self.long, "notlar.md")
        #expect(await p.wheel(-40, until: "scrollY > 100"), "\(p.r.presenter.describe)")
    }

    /// A block that scrolls sideways takes that part of the wheel and leaves the page the other.
    @Test func theWheelOverCodeAndTablesMovesThePageAndWhatIsWide() async {
        let p = PageRig(), wide = String(repeating: "uzun ", count: 100)
        for (name, block, box) in [("kod.md", "```\n" + String(repeating: wide + "\n", count: 60) + "```\n", "pre"),
                                   ("tablo.md", "| a | b |\n|---|---|\n" + String(repeating: "| \(wide) | `\(wide)` |\n", count: 60), ".wide"),
                                   ("html.md", "<table>\n" + String(repeating: "<tr><td><code>\(String(repeating: "uzun_ad_", count: 100))</code><td>bir</tr>\n", count: 60) + "</table>\n", ".wide")] {
            await p.open(block + "\n" + Self.long, name)
            #expect(await p.wheel(-20, until: "scrollY > 30"), "\(name)")
            #expect(await p.js("document.querySelector('\(box)').scrollLeft") == "0", "\(name)")
            #expect(await p.wheel(0, sideways: -20, until: "document.querySelector('\(box)').scrollLeft > 30"), "\(name)")
            #expect(await p.js("scrollX") == "0", "\(name)")
        }
    }

    /// Also after a click into the text, which is there to be read and not to be typed in.
    @Test func theCardsArrowsAndPagesScrollItAndItsKeysCloseIt() async {
        let p = PageRig()
        await p.open(Self.long, "notlar.md")
        p.clickHeader()
        #expect(await p.press("\u{F701}", 125))
        #expect(await p.until("scrollY > 20 && scrollY < 200"), "\(p.r.presenter.describe)")
        await p.click(120, 100)
        #expect(p.r.window.firstResponder === p.web && p.r.presenter.bodyState?.contains("typing=false") == true, "\(p.r.presenter.describe)")
        #expect(await p.press("\u{F72D}", 121)) // Page Down
        #expect(await p.until("scrollY > 300"))
        #expect(await p.press("\u{F72B}", 119)) // End
        #expect(await p.until("scrollY + innerHeight > document.documentElement.scrollHeight - 2"))
        #expect(await p.press("\u{F729}", 115)) // Home
        #expect(await p.until("scrollY == 0"))
        #expect(await p.press(" ", 49))
        #expect(!p.r.presenter.isCardOpen && p.r.window.firstResponder === p.r.pane)
    }

    /// With the pointer and with ⌘A. ⌘C goes the same way, and would write the general pasteboard: that it finds the page is
    /// enough here.
    @Test func wordsCanBeSelected() async {
        let p = PageRig()
        await p.open("Kelimeler\n\nseçilir\n", "secim.md")
        let box = await p.js("(r => [r.x + 20, r.y + r.height / 2].join())(document.querySelector('p').getBoundingClientRect())").split(separator: ",").compactMap { Double($0) }
        await p.inSight()
        let at = p.r.host.convert(CGPoint(x: box.first ?? 0, y: box.last ?? 0), from: p.web)
        for count in 1 ... 2 {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let e = p.r.mouse(type, at: at, count: count)
                if !p.r.presenter.handle(mouse: e) { p.r.window.sendEvent(e) }
            }
        }
        #expect(await p.until("getSelection().toString().trim()", is: "Kelimeler"))
        #expect(await p.press("a", 0, .command))
        #expect(await p.until("getSelection().toString().replace(/\\s+/g, ' ').trim()", is: "Kelimeler seçilir"))
        #expect(p.r.window.firstResponder === p.web && p.web?.responds(to: #selector(NSText.copy(_:))) == true)
    }

    // MARK: links

    @Test func linksStayInTheCardOrGoToTheBrowser() async {
        let p = PageRig()
        p.r.scratch.put("docs/kurulum.md", Self.long + "## Son bölüm\n\nburada\n\n" + Self.long)
        p.r.scratch.put("docs/betik.sh", "echo merhaba\n")
        func click(_ link: String) async {
            let box = await p.js("(r => [r.x + r.width / 2, r.y + r.height / 2].join())([...document.links].find(a => a.textContent == '\(link)').getBoundingClientRect())")
            let at = box.split(separator: ",").compactMap { Double($0) }
            await p.click(at.first ?? 0, at.last ?? 0)
        }
        let start = "[web](https://example.com/a) [betik](docs/betik.sh) [aşağı](#son-başlık) [kurulum](docs/kurulum.md#son-bölüm) [kötü](javascript:document.title='x')\n\n"
        let url = await p.open(start + Self.long + "## Son başlık\n\n" + Self.long, "README.md")
        await click("web")
        #expect(await p.asked(1) == ["openInBrowser https://example.com/a"] && p.shown == "README.md")
        await click("aşağı")
        #expect(await p.until("scrollY > 1000 && Math.abs(document.getElementById('son-başlık').getBoundingClientRect().top) < 40"))
        await p.r.open(url)
        #expect(await p.until("document.links.length", is: "4"))
        await click("kurulum")
        await p.r.until { p.shown == "kurulum.md" }
        #expect(await p.until("scrollY > 1000 && Math.abs(document.getElementById('son-bölüm').getBoundingClientRect().top) < 40"), "\(p.r.presenter.describe)")
        await p.r.open(url)
        #expect(await p.until("document.links.length", is: "4"))
        await click("betik")
        await p.r.until { p.r.presenter.codeView?.string == "echo merhaba\n" }
        #expect(p.shown == "betik.sh" && p.r.presenter.codeView?.string == "echo merhaba\n")
        #expect(p.acted.count == 1 && p.r.presenter.isCardOpen)
    }

    // MARK: what the text may reach

    /// Nobody even connects before Load; after it the pictures come, and still no script runs.
    @Test func picturesFromTheInternetWaitForLoad() async throws {
        let server = try await Loopback(), p = PageRig(), r = p.r, host = "http://127.0.0.1:\(server.port)"
        await p.open("""
        ![Rozet](\(host)/a.svg) <img src="\(host)/b.png" alt="Afiş"> <link rel="stylesheet" href="\(host)/c.css">
        <script src="\(host)/d.js"></script><script>document.title = "ran"</script><img src="x" onerror="document.title = 'ran'">

        """ + Self.long, "README.md")
        await r.until { r.card.noteText == Strings.internet }
        #expect(r.card.noteText == Strings.internet && r.card.noteButtons.map(\.name) == ["load"])
        let words = await p.js("document.images.length + document.body.innerText")
        #expect(words.hasPrefix("0Rozet Afiş"), "\(words.prefix(60).debugDescription)")
        #expect(server.connections == 0)
        #expect(await p.wheel(-40, until: "scrollY > 100"))
        let place = await p.atRest()
        #expect(r.presenter.press("load"))
        await r.until { server.requests.count >= 2 }
        #expect(Set(server.requests) == ["/a.svg", "/b.png"])
        #expect(await p.until("document.images.length", is: "2"))
        #expect(await p.until("Math.abs(scrollY - \(place)) < 40"))
        #expect(await p.js("document.title") == "README.md" && r.card.noteText == nil)
    }

    /// The server takes its time: the text is back where it was at once, stays there when a high picture above it comes at
    /// last, and what the reader did meanwhile is not undone.
    @Test(arguments: [false, true]) func loadKeepsThePlaceWhileItsPicturesAreOnTheirWay(_ scrolls: Bool) async throws {
        let server = try await Loopback(slow: true), p = PageRig(), r = p.r
        await p.open("<details><summary>Rozetler</summary>\n\n![Rozet](http://127.0.0.1:\(server.port)/high.svg)\n\n</details>\n\n" + Self.long, "README.md")
        await p.click(on: "summary")
        #expect(await p.until("document.querySelector('details').open"))
        #expect(await p.wheel(-60, until: "scrollY > 900"))
        _ = await p.atRest()
        let words = await p.js("[...document.querySelectorAll('main>p')].find(n => n.getBoundingClientRect().top > 0).textContent.trim()"), place = await p.top(words)
        #expect(r.presenter.press("load"))
        await r.until { !server.requests.isEmpty }
        #expect(await p.until("document.images.length", is: "1"))
        var limit = Patience(), at = Double.nan
        while !limit.isOver(), !(abs(at - place) < 2) { at = await p.top(words); await r.settle(10) }
        #expect(abs(at - place) < 2, "\(words) at \(at), was at \(place)")
        #expect(await p.js("document.readyState + document.querySelector('details').open") == "interactivetrue")
        if scrolls {
            #expect(await p.wheel(60, until: "scrollY < 500"))
            _ = await p.atRest()
        }
        let now = await p.top(words), page = await p.js("scrollY")
        server.answer()
        #expect(await p.until("document.images[0].naturalHeight", is: "300"))
        await r.settle(800)
        // Once the reader has scrolled, a picture that comes above the text is WebKit's business: a new one holds the line, an
        // older one the page.
        let after = await p.top(words), isHeld = await p.js("CSS.supports('overflow-anchor', 'auto')") == "true"
        if !scrolls || isHeld { #expect(abs(after - now) < 2, "\(words) at \(after), was at \(now)") } else { #expect(await p.js("scrollY") == page) }
    }

    /// Its folder and what the text names beside it, by way of the shelf; nothing that is no picture.
    @Test func picturesOnThisMacAreShownAndOtherFilesAreNot() async {
        let p = PageRig(), scratch = p.r.scratch
        scratch.put("resimler/ilk resim.png", MarkdownPictureTests.picture())
        scratch.put("gizli.txt", "gizli")
        let page = scratch.put("docs/oku.md", "")
        #expect(PictureShelf.place("../resimler/ilk resim.png?raw=true", beside: page)?.file.lastPathComponent == "ilk resim.png")
        for other in ["../gizli.txt", "yok.png", "//example.com/a.png", "file://example.com/a.png", "/dev/null", "../resimler", ""] {
            #expect(PictureShelf.place(other, beside: page) == nil, "\(other)")
        }
        await p.open("![bir](<../resimler/ilk resim.png>) ![iki](../gizli.txt) <img src='\(scratch.put("gizli.png", Data()).path)' width=20>", "docs/oku.md")
        #expect(await p.until("document.images[0].naturalWidth > 0"))
        #expect(await p.js("document.images.length + document.body.innerText.trim()") == "2iki")
        #expect(p.r.card.noteText == nil)
        // The page's own process asks for a file its text does not name.
        #expect(await p.js("await new Promise(done => { const i = new Image(); i.onload = () => done('shown'); i.onerror = () => done('refused'); i.src = 'file://\(scratch.put("baska.png", MarkdownPictureTests.picture()).path)' })") == "refused")
    }

    /// As on GitHub: a logo is as high as its writer says, whatever its own size; one too wide for the text keeps its shape.
    @Test func aPictureHasTheSizeItsWriterGivesIt() async {
        let p = PageRig()
        p.r.scratch.put("logo.png", MarkdownPictureTests.picture())
        await p.open("<img src=logo.png height=30> <img src=logo.png width=104> <img src=logo.png width=5200 height=1500>", "logo.md")
        #expect(await p.until("[...document.images].every(i => i.naturalWidth == 520)"))
        let sizes = await p.js("[...document.images].map(i => i.getBoundingClientRect()).map(r => [r.width, r.height].map(Math.round)).join(' ')").split(separator: " ")
        #expect(sizes.prefix(2) == ["104,30", "104,30"], "\(sizes)")
        let wide = sizes.last?.split(separator: ",").compactMap { Double($0) } ?? []
        #expect(wide.count == 2 && wide[0] > 300 && abs(wide[0] / wide[1] - 520 / 150) < 0.05, "\(sizes)")
    }

    /// WebKit does not draw these in Lockdown Mode, so the system makes them into others; by their bytes, not by their name.
    /// Its thumbnails have not been measured on a hosted Mac.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CI"] == nil))
    func picturesOfOtherKindsAreShownToo() async {
        let p = PageRig(), picture = NSBitmapImageRep(data: MarkdownPictureTests.picture())!
        for (name, kind) in [("a.tiff", NSBitmapImageRep.FileType.tiff), ("b.bmp", .bmp), ("c.png", .tiff)] {
            p.r.scratch.put(name, picture.representation(using: kind, properties: [:])!)
        }
        await p.open("![a](a.tiff) ![b](b.bmp) ![c](c.png)", "turler.md")
        #expect(await p.until("[...document.images].map(i => i.naturalWidth)", is: "520,520,520"))
    }

    // MARK: the file changes

    /// Claude Code writes the file while it is read: the reader's line stays where it is, in a text and in a long list.
    @Test func aNewVersionKeepsThePlace() async {
        let p = PageRig()
        let text = Self.long, more = String(repeating: "Eklenen satır.\n\n", count: 12)
        let list = (1 ... 300).map { "- [ ] iş \($0)\n" }.joined()
        let versions = [
            ("notlar.md", text, [more + text, "# Yeni başlık\n\n" + more + text + "Son.\n"]),
            ("liste.md", list, [list.replacingOccurrences(of: "[ ] iş 3\n", with: "[x] iş 3\n  - ayrıntı\n  - bir ayrıntı daha\n"),
                                list.replacingOccurrences(of: "[ ] iş 3\n", with: "[x] iş 3\n\n      boş satırlı\n"),
                                "- [ ] iş 0\n" + list + "- [ ] son iş\n"]),
        ]
        for (name, first, next) in versions {
            let url = await p.open(first, name)
            #expect(await p.wheel(-60, until: "scrollY > 400"))
            _ = await p.atRest()
            let words = await p.js("(window.stays = [...document.querySelectorAll('main>p,li')].find(n => n.getBoundingClientRect().top > 0)).textContent.trim()")
            let top = Double(await p.js("(getSelection().selectAllChildren(stays), stays.getBoundingClientRect().top)")) ?? 999
            for (i, text) in next.enumerated() {
                p.r.scratch.replace(url, with: text)
                let count = await p.js("document.body.textContent.length")
                #expect(await p.until("document.body.textContent.length != \(count)"))
                let at = Double(await p.js("[...document.querySelectorAll('main>p,li')].find(n => n.textContent.trim() == '\(words)').getBoundingClientRect().top")) ?? -999
                // An item between blank lines has other margins: a few points of a line's twenty-odd.
                #expect(abs(at - top) < 4, "\(name) \(i): \(words) at \(at), was at \(top)")
                // One change leaves the rest of the page as it is, and with it what is selected.
                if i == 0 { #expect(await p.js("getSelection()").contains(words), "\(name)") }
            }
        }
    }

    /// The reader is inside one block taller than the card, and that block is what changes: at its end, above the lines being
    /// read, in both places, and with other blocks around it changing too. A paragraph wraps anew then, and where depends on
    /// how wide the text is (a Mac with a mouse has a scroller beside it): its first line in sight is what stays, at any width.
    @Test(arguments: [(true, 0), (false, 0), (false, 17), (false, 24), (false, 45)])
    func aBlockThatGrowsKeepsTheLinesBeingRead(_ isCode: Bool, narrower: Int) async {
        let p = PageRig()
        func text(_ lines: ClosedRange<Int>, before: String = "", after: String = "") -> String {
            let words = lines.map { "let satir\($0) = \($0)\n" }.joined()
            return "# Kod\n\n" + before + (isCode ? "```swift\n\(words)```\n" : words.replacingOccurrences(of: " = ", with: String(repeating: " uzunca ", count: 8))) + "\nsonra\n\n" + after + Self.long
        }
        let url = await p.open(text(100 ... 300), "kod.md")
        #expect(await p.js("(document.documentElement.style.paddingRight = '\(narrower)px')") == "\(narrower)px")
        #expect(await p.wheel(-60, until: "document.querySelector('\(isCode ? "pre" : "p")').getBoundingClientRect().top < -900"))
        _ = await p.atRest()
        var number = 100, top = await p.top("satir100")
        while number < 300, !(top > 40) { number += 1; top = await p.top("satir\(number)") }
        var words = "satir\(number)"
        for (i, next) in [text(100 ... 330), text(90 ... 330), text(80 ... 340), text(80 ... 350, before: "Önce\n\n", after: "Bir satır daha\n\n")].enumerated() {
            if !isCode {
                words = await p.firstInSight()
                top = await p.top(ofCharacter: words)
                #expect(top < 5, "\(words) at \(top)")
            }
            let count = await p.js("document.body.textContent.length")
            p.r.scratch.replace(url, with: next)
            #expect(await p.until("document.body.textContent.length != \(count)"))
            let at = isCode ? await p.top(words) : await p.top(ofCharacter: words)
            #expect(abs(at - top) < 2, "\(i): \(words) at \(at), was at \(top)")
        }
    }

    /// Counted and not timed: taken out one by one, the items of a list this long kept WebKit busy for minutes.
    @Test func aLongListThatChangesEverywhereGoesInAsAWhole() async {
        let p = PageRig()
        func text(_ end: String) -> String { (1 ... 3000).map { "1. satır \($0)\(end)\n" }.joined() }
        let url = await p.open(text(""), "liste.md")
        #expect(await p.wheel(-60, until: "scrollY > 400"))
        #expect(await p.js("(window.steps = 0, new MutationObserver(all => { steps += all.length }).observe(document.querySelector('main'), { childList: true, subtree: true }), steps)") == "0")
        p.r.scratch.replace(url, with: text(", yapıldı"))
        #expect(await p.until("document.querySelector('li').textContent", is: "satır 1, yapıldı"))
        let steps = Int(await p.js("steps")) ?? 0
        #expect((1 ... 4).contains(steps), "\(steps) steps")
        #expect(await p.js("scrollY > 400") == "true")
    }

    /// An agent writes hundreds of times: what a step leaves over does not add up.
    @Test func manyVersionsDoNotMoveTheLine() async {
        let p = PageRig()
        var text = Self.long
        let url = await p.open(text, "notlar.md")
        #expect(await p.wheel(-60, until: "scrollY > 900"))
        _ = await p.atRest()
        let words = await p.js("[...document.querySelectorAll('main>p')].find(n => n.getBoundingClientRect().top > 0).textContent.trim()"), top = await p.top(words)
        for i in 1 ... 12 {
            text = "Eklenen \(i)\n\n" + text
            p.r.scratch.replace(url, with: text)
            #expect(await p.until("document.querySelector('p').textContent", is: "Eklenen \(i)"))
        }
        let at = await p.top(words)
        #expect(abs(at - top) < 1, "\(words) at \(at), was at \(top)")
    }

    /// Folded sections: what the reader opened stays open, whatever else changes; the others are as the writer has them.
    @Test func aSectionTheReaderOpenedStaysOpen() async {
        let p = PageRig(), end = "\n\nmetin\n\n</details>\n\n"
        let url = await p.open("<details><summary>bir</summary>\(end)<details><summary>iki</summary>\(end)", "bolumler.md")
        await p.click(on: "summary")
        #expect(await p.until("[...document.querySelectorAll('details')].map(d => d.open)", is: "true,false"))
        p.r.scratch.replace(url, with: "<details><summary>yeni</summary>\(end)<details><summary>bir</summary>\(end)Son\n\n<details open><summary>iki</summary>\(end)")
        #expect(await p.until("document.querySelectorAll('details').length", is: "3"))
        #expect(await p.js("[...document.querySelectorAll('details')].map(d => d.open)") == "false,true,true")
        // Closed by the reader, one of them against the writer's word.
        for left in ["false,false,true", "false,false,false"] {
            await p.click(on: "details[open] summary")
            #expect(await p.until("[...document.querySelectorAll('details')].map(d => d.open)", is: left))
        }
        p.r.scratch.replace(url, with: "<details><summary>bir</summary>\(end)Son satır\n\n<details open><summary>iki</summary>\(end)")
        #expect(await p.until("document.querySelectorAll('details').length", is: "2"))
        #expect(await p.js("[...document.querySelectorAll('details')].map(d => d.open)") == "false,false")
    }

    /// Named like Markdown and no text: Quick Look's, as every other file it is, until it is text.
    @Test func whatIsNoTextIsQuickLooks() async {
        let p = PageRig(), r = p.r, url = r.scratch.put("notlar.md", Data([0, 1, 2, 3, 0, 255]))
        await r.open(url)
        #expect(r.card.body is QuickLookBody && !r.buttons.contains("mode"), "\(r.presenter.describe)")
        r.scratch.replace(url, with: "# Metin\n")
        await r.until { p.web != nil }
        #expect(await p.until("document.querySelector('h1')?.textContent", is: "Metin"))
        r.scratch.replace(url, with: Data([0, 1, 2, 3, 0, 255]))
        await r.until { r.card.body is QuickLookBody }
        #expect(r.card.body is QuickLookBody && !r.buttons.contains("mode"), "\(r.presenter.describe)")
    }

    @Test func aHalfWrittenFileLeavesThePageAsItIs() async {
        let patience = PageBody.unfinished
        PageBody.unfinished = .seconds(600)
        defer { PageBody.unfinished = patience }
        let p = PageRig()
        let url = await p.open("# Önce\n", "notlar.md")
        for half in [Data(), Data("# Sonra: öğle".utf8.dropLast(3))] {
            p.r.scratch.replace(url, with: half)
            await p.r.settle(400)
            #expect(await p.js("document.querySelector('h1').textContent") == "Önce")
            #expect(p.r.presenter.codeView == nil)
        }
        p.r.scratch.replace(url, with: "# Sonra: öğle\n")
        #expect(await p.until("document.querySelector('h1').textContent", is: "Sonra: öğle"))
    }

    /// The same page in other colours: nothing is loaded again.
    @Test func anotherThemePaintsThePageThatIsThere() async {
        let p = PageRig()
        await p.open("# Başlık\n\n```swift\nlet a = 1\n```\n", "notlar.md")
        let colours = "[document.documentElement, document.querySelector('.c5')].map((n, i) => getComputedStyle(n)[i ? 'color' : 'backgroundColor']).join()"
        #expect(await p.js("(window.same = 'same', \(colours))") == "rgb(23, 23, 23),rgb(232, 106, 255)")
        p.r.presenter.theme = .gun
        #expect(await p.until(colours, is: "rgb(251, 251, 253),rgb(146, 41, 166)"))
        #expect(await p.js("same") == "same")
    }

    // MARK: view and source

    @Test func viewSourceAndTheMentionedLine() async {
        let p = PageRig(), r = p.r
        await r.open(r.scratch.put("notlar.md", Self.long), line: 120)
        #expect(await p.until("document.querySelectorAll('p').length", is: "200"))
        #expect(r.buttons == ["mode", "edit", "editor", "finder", "close"] && r.card.header.line == "120")
        #expect(r.presenter.press("source"))
        await r.until { r.presenter.codeView?.string.isEmpty == false && r.presenter.describe.contains("caret=120") }
        #expect(p.web == nil && r.presenter.describe.contains("caret=120"), "\(r.presenter.describe)")
        #expect(r.presenter.press("view"))
        #expect(await p.until("document.querySelectorAll('p').length", is: "200"))
        #expect(r.presenter.press("edit"))
        await r.until { r.presenter.isEditing }
        #expect(r.presenter.isEditing && p.web == nil)
    }

    /// Longer than a page of ours may be: the text, as before, and it can be edited.
    @Test func aVeryLongOneOpensAsText() async {
        let p = PageRig(), r = p.r
        await r.open(r.scratch.put("kitap.md", String(repeating: "satır\n", count: MarkdownPage.limit / 7 + 1)))
        #expect(p.web == nil && r.presenter.codeView != nil && r.buttons.first == "edit", "\(r.presenter.describe)")
    }
}

/// Kinds that another process draws: the wheel is lost there, and the card says so once.
@MainActor
@Suite("Smart card: a preview that cannot be scrolled", .serialized)
struct LostWheelTests {
    /// A kind Quick Look does not know is an icon, drawn here: nothing to scroll and nothing to say, until the icon counts as
    /// another process's.
    @Test func saysOnceThatItCannotBeScrolledAndGoesWithTheNextKey() async {
        let isRemote = QuickLookBody.isRemote
        defer { QuickLookBody.isRemote = isRemote }
        let p = PageRig(), r = p.r
        await r.open(r.scratch.put("veri.bin", Data([0, 1, 2])))
        await p.wheel(-30)
        #expect(r.card.body is QuickLookBody && r.card.noteText == nil)
        QuickLookBody.isRemote = { $0 is QLPreviewView }
        await p.wheel(0, sideways: -30)
        #expect(r.card.noteText == nil)
        await p.wheel(-30, times: 2)
        #expect(r.card.noteText == Strings.cannotScroll(Strings.showInFinder), "\(r.presenter.describe)")
        // Any key, also one that is the terminal's.
        await p.press("a", 0)
        #expect(r.presenter.isCardOpen && r.card.noteText == nil)
        await p.wheel(-30)
        #expect(r.card.noteText == nil, "once per card")
    }

    /// The system's own: it draws a font in another process, and we see that it does. On a busy Mac Quick Look now and then
    /// gives its extension up and draws an icon; then the font is opened again. Not measured on a hosted Mac.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CI"] == nil))
    func aFontIsDrawnByAnotherProcess() async {
        let p = PageRig(), r = p.r
        var limit = Patience()
        while !limit.isOver(), r.presenter.card?.noteText == nil {
            r.presenter.close()
            await r.open(URL(fileURLWithPath: "/System/Library/Fonts/Geneva.ttf"))
            for _ in 0 ..< 100 where r.card.noteText == nil { await p.wheel(-30, times: 2) }
        }
        #expect(r.card.noteText == Strings.cannotScroll(Strings.showInFinder), "\(r.presenter.describe)")
    }

    @Test func aPictureSaysNothing() async {
        let p = PageRig(), r = p.r
        await r.open(r.scratch.put("resim.png", MarkdownPictureTests.picture()))
        r.presenter.stillGlass = false
        await p.wheel(-30, times: 40)
        #expect(r.card.body is QuickLookBody && r.card.noteText == nil)
    }

    @Test func theNoteFitsInEveryLanguage() async {
        let p = PageRig(), r = p.r
        await r.open(r.scratch.put("bos.bin", Data([0, 1])))
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for action in [Strings.showInFinder, Strings.openInPreview] {
                    r.card.note(Strings.cannotScroll(action))
                    r.card.setFrameSize(NSSize(width: SmartCardPresenter.narrowest, height: 400))
                    r.card.layoutSubtreeIfNeeded()
                    r.card.capsule.layoutSubtreeIfNeeded()
                    let label = r.card.capsule.subviews.compactMap { $0 as? NSTextField }.first
                    #expect((label?.frame.width ?? 0) >= (label?.attributedStringValue.size().width ?? 999), "\(code): \(label?.stringValue ?? "-") \(label?.frame ?? .zero)")
                }
            }
        }
    }
}

/// Pictures, when asked for (ZEMBIL_CARD_PICTURES=DIR), in Turkish: a Markdown file with one of everything, narrow, as it
/// opens and wide, dark and light, each as high as its text; and the note over a preview that cannot be scrolled.
@MainActor
@Suite("Smart card: Markdown pictures", .serialized)
struct MarkdownPictureTests {
    static let sample = """
    ---
    name: kart-notları
    description: "Kartın içinde okunan bir dosya: başlıklar, listeler, tablolar ve kod."
    tags: [swift, önizleme]
    ---
    # Akıllı kart

    Terminalde geçen bir dosya adına **⌘ ile tıklayınca** kart açılır. Metin *rahat okunur*, ~~kaymaz~~ kayar; `Space` ya da <kbd>Esc</kbd> kapatır. Ayrıntılar [Kurulum](#kurulum) bölümünde, kaynak [example.com](https://example.com/zembil) adresinde.[^1]

    ![Kart çizimi](resimler/kart.png)

    ## Kurulum

    1. Depoyu klonla
    2. `make kur` çalıştır
       - sorun olursa günlüğe bak
       - yine olmazsa sor
    3. Terminali yeniden aç

    - [x] Tekerlek kaydırıyor
    - [x] Ok tuşları kaydırıyor
    - [ ] Uzun ve iki satıra taşan bir madde, hizasını koruyor mu diye buraya biraz fazla söz yazılmış

    ```swift
    /// Bir satır kod, kartın renkleriyle.
    func merhaba(_ ad: String) -> String {
        let sayi = 42
        return "Merhaba \\(ad), \\(sayi) yeni satır var" // bu satır bloğun içinde yana kayar, çünkü karttan daha uzundur
    }
    ```

    ```sh
    git clone https://example.com/zembil.git && cd zembil
    make kur PREFIX="$HOME/.local"   # bir kez
    ```

    ### Ölçümler

    | Dosya | Tür | Boyut | Açılış | Kaydırma | Bellek | Not |
    |:--|:-:|--:|--:|--:|--:|:--|
    | `notlar.md` | metin | 12 KB | 38 ms | 60 kare/sn | 41 MB | Her gün açılan dosya; en çok bunun hızlı olması gerekir |
    | `kitap.md` | metin | 2,1 MB | 410 ms | 60 kare/sn | 180 MB | Kaynak görünümünde açılır |
    | `film.mp4` | film | 84 MB | 95 ms | – | 60 MB | |

    > [!NOTE]
    > Kart hiçbir zaman öne geçmez; klavye terminalde kalır.

    > [!WARNING]
    > İnternetteki resimler ancak sen isteyince yüklenir: ![Rozet](https://example.com/rozet.svg)

    > Alıntı: “Araç, elinin altında durduğu kadar iyidir.”
    >
    > > İç içe bir alıntı.

    <details open><summary>日本語の見本</summary>

    ターミナルのパスをクリックすると、カードの中でファイルが開きます。**太字**と`コード`も読めます。

    </details>

    ---

    #### Küçük başlık

    $$
    E = mc^2
    $$

    [^1]: Dipnot, metnin sonunda durur ve geri döner.
    """

    static func picture() -> Data {
        let image = NSImage(size: NSSize(width: 520, height: 150), flipped: false) { box in
            NSColor(srgbRed: 0.12, green: 0.44, blue: 0.36, alpha: 1).setFill()
            box.fill()
            NSColor(white: 1, alpha: 0.9).setFill()
            NSBezierPath(roundedRect: box.insetBy(dx: 150, dy: 34), xRadius: 14, yRadius: 14).fill()
            return true
        }
        return NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
    }

    @Test func pictures() async throws {
        guard let dir = ProcessInfo.processInfo.environment["ZEMBIL_CARD_PICTURES"] else { return }
        for dark in [true, false] {
            let p = PageRig(), r = p.r
            r.presenter.theme = dark ? .wombat : .gun
            r.window.setContentSize(NSSize(width: 1640, height: 2600))
            r.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            _ = r.scratch.put("resimler/kart.png", Self.picture())
            await p.open(Self.sample, "notlar.md")
            p.clickHeader()
            #expect(await p.until("document.images[0].naturalWidth > 0"))
            for (name, width) in [("380", SmartCardPresenter.narrowest), ("656", 656), ("1100", 1100)] {
                r.card.setFrameSize(NSSize(width: width, height: 2400))
                r.card.layoutSubtreeIfNeeded()
                await r.settle(300)
                let height = Double(await p.js("document.documentElement.getBoundingClientRect().height")) ?? 800
                r.card.setFrameSize(NSSize(width: width, height: min(2560, height + 56)))
                r.card.layoutSubtreeIfNeeded()
                await r.settle(300)
                await (r.presenter.card?.body as? PageBody)?.drawStill()
                try LanguageScope.$code.withValue("tr") {
                    r.presenter.refreshStyle()
                    if !r.card.noteButtons.isEmpty { r.card.note(Strings.internet, buttons: [PillButton("load", title: Strings.load, primary: true)]) }
                    r.card.layoutSubtreeIfNeeded()
                    r.card.header.layoutSubtreeIfNeeded()
                    r.card.capsule.layoutSubtreeIfNeeded()
                    try FolderCardTests().write(r, to: URL(fileURLWithPath: dir).appendingPathComponent("card-markdown-\(name)-tr-\(dark ? "dark" : "light").png"), dark: dark)
                }
            }
            await r.open(r.scratch.put("arşiv.zip", Data([0x50, 0x4B, 5, 6] + [UInt8](repeating: 0, count: 18))))
            r.card.setFrameSize(NSSize(width: SmartCardPresenter.narrowest, height: 320))
            try LanguageScope.$code.withValue("tr") {
                r.presenter.refreshStyle()
                r.card.note(Strings.cannotScroll(Strings.showInFinder))
                r.card.layoutSubtreeIfNeeded()
                r.card.header.layoutSubtreeIfNeeded()
                r.card.capsule.layoutSubtreeIfNeeded()
                try FolderCardTests().write(r, to: URL(fileURLWithPath: dir).appendingPathComponent("card-cannot-scroll-380-tr-\(dark ? "dark" : "light").png"), dark: dark)
            }
        }
    }
}
