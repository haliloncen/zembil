import AppKit
import LocaleKit
import Network
import PanelKit
import SmartKit
import Testing
import TestWaits
import WebKit
@testable import SmartCardKit

/// A server on 127.0.0.1 that counts who comes: "the network is blocked" means nobody even connects.
final class Loopback: @unchecked Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "loopback")
    private var asked: [String] = []
    private var connected = 0
    /// The answers a slow server owes, until `answer()`.
    private var owed: [() -> Void]?
    private(set) var port: UInt16 = 0

    /// `slow`: takes every question and answers none before it is told to.
    init(slow: Bool = false) async throws {
        owed = slow ? [] : nil
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] in self?.serve($0) }
        listener.start(queue: queue)
        await until { listener.state == .ready }
        port = listener.port?.rawValue ?? 0
    }

    deinit { listener.cancel() }

    /// The paths asked for, and the connections (a preconnect asks for nothing).
    var requests: [String] { queue.sync { asked } }
    var connections: Int { queue.sync { connected } }

    func answer() {
        queue.sync {
            owed?.forEach { $0() }
            owed = nil
        }
    }

    private func serve(_ c: NWConnection) {
        connected += 1
        c.start(queue: queue)
        c.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, _ in
            let path = String(decoding: data ?? Data(), as: UTF8.self).split(separator: " ").dropFirst().first.map(String.init) ?? "?"
            self?.asked.append(path)
            let (type, body) = path.hasSuffix(".js") ? ("text/javascript", "window.fromNet = (window.fromNet || 0) + 1")
                : path.hasSuffix(".css") ? ("text/css", "body { color: rgb(1, 2, 3) }")
                : path == "/high.svg" ? ("image/svg+xml", "<svg xmlns='http://www.w3.org/2000/svg' width='60' height='300'/>") : ("text/html", "<p>net")
            let head = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(body.utf8.count)\r\nAccess-Control-Allow-Origin: *\r\nConnection: close\r\n\r\n"
            let answer = { c.send(content: Data((head + body).utf8), completion: .contentProcessed { _ in c.cancel() }) }
            if self?.owed?.append(answer) == nil { answer() }
        }
    }
}

/// The same for datagrams, which is what WebTransport sends.
final class LoopbackDatagrams: @unchecked Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "loopback-datagrams")
    private var senders = 0
    private(set) var port: UInt16 = 0

    init() async throws {
        let parameters = NWParameters.udp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] in
            self?.senders += 1
            $0.cancel()
        }
        listener.start(queue: queue)
        await until { listener.state == .ready }
        port = listener.port?.rawValue ?? 0
    }

    deinit { listener.cancel() }

    var count: Int { queue.sync { senders } }
}

extension NSView {
    /// The first view of a kind inside this one.
    func first<V: NSView>(_ kind: V.Type) -> V? {
        if let v = self as? V { return v }
        for s in subviews { if let v = s.first(kind) { return v } }
        return nil
    }
}

/// The app's panel for tests that click: it can never become the key window, or it would take what the person at this Mac
/// types meanwhile. Like `BodyPanel` it asks a guest first.
@MainActor
final class QuietPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override func makeFirstResponder(_ responder: NSResponder?) -> Bool {
        if let guest = responder as? any KeyboardGuest, !guest.mayTakeKeys { return false }
        return super.makeFirstResponder(responder)
    }
}

/// The card in a panel like the app's: non-activating, never key, never active, off every screen.
@MainActor
final class PageRig {
    let r: Rig
    var acted: [String] = []

    /// `panel`: only for tests that never click.
    init(panel: NSPanel? = nil) {
        r = Rig(window: panel ?? QuietPanel(contentRect: CGRect(x: -30000, y: 0, width: 1200, height: 700), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false))
        r.window.orderFrontRegardless()
        r.presenter.onAction = { [weak self] action, target in
            self?.acted.append("\(action.rawValue) \(target.url.isFileURL ? target.url.lastPathComponent : target.url.absoluteString)")
        }
    }

    isolated deinit {
        r.presenter.discardAndClose()
        r.window.close()
    }

    var web: WKWebView? { r.presenter.card?.first(WKWebView.self) }
    var shown: String { r.presenter.target?.url.lastPathComponent ?? "-" }

    /// "?" without an answer. WebKit loses the one to a question asked while the page moves to another process (Load), and a
    /// test that waits for it never ends.
    func js(_ expression: String) async -> String {
        guard let web else { return "?" }
        return await withCheckedContinuation { continuation in
            var waiting: CheckedContinuation<String, Never>? = continuation
            func answer(_ words: String?) {
                waiting?.resume(returning: words ?? "?")
                waiting = nil
            }
            web.callAsyncJavaScript("return String(\(expression))", in: nil, in: .page) { answer((try? $0.get()) as? String) }
            Task {
                try? await Task.sleep(for: .seconds(patience))
                answer(nil)
            }
        }
    }

    /// Waits for something in the page; WebKit's processes may take a while to start.
    @discardableResult
    func until(_ expression: String, is wanted: String = "true") async -> Bool {
        var limit = Patience()
        while !limit.isOver(), r.presenter.card?.body is PageBody {
            if await js(expression) == wanted { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return false
    }

    /// A page opened from a mention, loaded and in sight.
    @discardableResult
    func open(_ html: String, _ name: String = "sayfa.html", when ready: String = "document.readyState == 'complete'") async -> URL {
        let url = r.scratch.put(name, html)
        await r.open(url)
        r.card.layoutSubtreeIfNeeded()
        #expect(await until(ready), "\(r.presenter.describe)")
        await inSight()
        return url
    }

    /// The card keeps a page hidden until WebKit has finished with it, a moment after its own scripts call it complete (a
    /// long one on a busy machine): a click before that meets the empty card.
    func inSight() async {
        await r.until { web?.isHidden == false }
        #expect(web?.isHidden == false, "\(r.presenter.describe)")
    }

    /// What the card was asked for so far, once it is `count` things: a clicked link is told a turn or more later.
    func asked(_ count: Int) async -> [String] {
        await r.until { acted.count >= count }
        return acted
    }

    /// A click at a place of the page, as the window server's: the presenter's monitor sees it first, then the window.
    func click(_ x: CGFloat, _ y: CGFloat) async {
        await inSight()
        send(click: x, y)
        _ = await js("1")
        // The page's own messages, and a release WebKit holds back until the press is answered.
        await r.settle(120)
    }

    /// The same without waiting for the page: one that is stuck never answers.
    func send(click x: CGFloat, _ y: CGFloat) {
        guard let web, !r.window.canBecomeKey else { return }
        #expect(!NSApp.isActive && !r.window.isKeyWindow)
        let p = r.host.convert(CGPoint(x: x, y: web.isFlipped ? y : web.bounds.height - y), from: web)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let e = r.mouse(type, at: p)
            if type == .leftMouseDown {
                let hit = r.host.hitTest(r.host.superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow)
                #expect(hit?.acceptsFirstMouse(for: e) == true, "\(String(describing: hit))")
            }
            if !r.presenter.handle(mouse: e) { r.window.sendEvent(e) }
        }
    }

    /// A key, pressed and let go; true when the card used it up. A script's answer comes after the events before it.
    @discardableResult
    func press(_ chars: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) async -> Bool {
        var used = false
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            let e = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: r.window.windowNumber,
                                     context: nil, characters: chars, charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code)!
            if r.presenter.handle(key: e) { used = used || type == .keyDown } else { r.window.sendEvent(e) }
        }
        _ = await js("1")
        return used
    }

    /// Something at a fixed place of a page: 200 × 40 points, row by row from the top.
    static func at(_ row: Int) -> String { "position:absolute;left:0;top:\(row * 50)px;width:200px;height:40px;display:block" }
}

/// HTML in the card: the page itself, with controls that work although Zembil is never active (the owner, 2026-12-21).
@MainActor
@Suite("Smart card: a page", .serialized)
struct PageTests {
    // MARK: which body

    @Test func htmlOpensAsAPageUnlessALineIsNamed() async throws {
        let p = PageRig(), r = p.r
        for name in ["a.html", "b.htm", "c.xhtml", "D.HTML"] {
            await r.open(r.scratch.put(name, "<html xmlns='http://www.w3.org/1999/xhtml'><head><title>t</title></head><body><p>bir</p></body></html>"))
            await r.until { p.web != nil }
            #expect(p.web != nil && r.presenter.codeView == nil, "\(name): \(r.presenter.describe)")
            #expect(r.presenter.describe.contains("kind=page"), "\(name): \(r.presenter.describe)")
            #expect(r.buttons == ["mode", "browser", "finder", "close"], "\(name): \(r.buttons)")
        }
        // A mention with a line is about the text.
        await r.open(r.scratch.put("uzun.html", String(repeating: "<p>satir</p>\n", count: 80)), line: 42)
        #expect(p.web == nil && r.presenter.codeView != nil)
        #expect(r.card.header.line == "42")
        #expect(r.buttons == ["mode", "edit", "editor", "wrap", "finder", "close"])
        // Not text, whatever its name says.
        await r.open(r.scratch.put("ikili.html", Data([0, 1, 2, 3, 0, 255])))
        #expect(p.web == nil && r.presenter.describe.contains("kind=other"))
    }

    @Test func viewAndSourceSwitch() async {
        let p = PageRig(), r = p.r
        await p.open("<title>t</title><p>bir")
        #expect(r.presenter.press("source"))
        await r.until { r.presenter.codeView?.string.isEmpty == false }
        #expect(p.web == nil && r.presenter.codeView?.string == "<title>t</title><p>bir")
        #expect(r.presenter.press("view"))
        #expect(await p.until("document.title", is: "t"))
        #expect(r.presenter.codeView == nil)
        #expect(r.presenter.press("browser"))
        #expect(p.acted == ["openInBrowser sayfa.html"])
    }

    // MARK: controls

    @Test func theFirstClickOnAButtonRunsItsScript() async {
        let p = PageRig()
        await p.open("<button style='\(PageRig.at(0))' onclick='window.hits = (window.hits || 0) + 1'>x</button>")
        await p.click(50, 20)
        #expect(await p.until("window.hits", is: "1"))
        await p.click(50, 20)
        #expect(await p.until("window.hits", is: "2"))
    }

    @Test func aFormTakesTyping() async {
        let p = PageRig()
        await p.open("<input id=a style='\(PageRig.at(0))'><input id=b style='\(PageRig.at(1))'><input id=c type=checkbox style='\(PageRig.at(2))'>")
        await p.click(50, 20)
        for (c, code) in [("e", 14), ("s", 1), (" ", 49), ("k", 40)] as [(String, UInt16)] { #expect(await !p.press(c, code)) }
        await p.press("\t", 48)
        await p.press("i", 34)
        // WebKit keeps clicks and keys in two lines: the click must not overtake the letter.
        #expect(await p.until("b.value", is: "i"))
        // (Tab stops at a tick box only where the Mac's "Keyboard navigation" is on.)
        await p.click(8, 110)
        let form = "a.value + '|' + b.value + '|' + c.checked"
        let typed = await p.until(form, is: "es k|i|true"), there = await p.js(form)
        #expect(typed, "\(there)")
        #expect(p.r.pane.keys.isEmpty && p.r.presenter.isCardOpen)
    }

    // MARK: keys

    @Test func beforeAClickIntoItThePageIsACardLikeAnyOther() async {
        let p = PageRig(), r = p.r
        let tall = "<body style='height:5000px'><script>addEventListener('keydown', e => { window.keys = (window.keys || '') + e.key })</script>"
        await p.open(tall)
        // The terminal has the keys.
        #expect(await !p.press(" ", 49))
        #expect(r.pane.keys == [" "] && r.presenter.isCardOpen)
        // The header was clicked: the card has them.
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        #expect(r.card.header.status == Strings.spaceEscCloses)
        #expect(await p.press("\u{F701}", 125))
        #expect(await p.until("scrollY > 20 && scrollY < 200"))
        let line = await p.js("scrollY")
        #expect(await p.press("\u{F72D}", 121))
        #expect(await p.until("scrollY > \(line) + 200"))
        #expect(await p.press("\u{F72B}", 119))
        #expect(await p.until("scrollY + innerHeight >= 4990"))
        #expect(await p.press("\u{F729}", 115))
        #expect(await p.until("scrollY", is: "0"))
        #expect(await p.js("window.keys") == "undefined", "the page hears none of them")
        #expect(await p.press(" ", 49))
        #expect(!r.presenter.isCardOpen)
        await p.open(tall)
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        #expect(await p.press("\u{1b}", 53))
        #expect(!r.presenter.isCardOpen)
    }

    @Test func afterAClickIntoItThePageHasTheKeys() async {
        let p = PageRig(), r = p.r
        let page = "<body style='height:5000px'><script>addEventListener('keydown', e => { window.keys = (window.keys || '') + e.key + ',' })</script>"
        await p.open(page)
        await p.click(300, 300)
        await r.until { r.card.header.status != Strings.spaceEscCloses }
        #expect(r.presenter.hasKeys && r.card.header.status != Strings.spaceEscCloses, "\(r.presenter.describe)")
        for (c, code) in [("q", 12), (" ", 49), ("\u{F701}", 125), ("\t", 48)] as [(String, UInt16)] { #expect(await !p.press(c, code)) }
        #expect(await p.until("window.keys", is: "q, ,ArrowDown,Tab,"))
        // What the page made no use of does not come back to the card or the program.
        await r.settle(120)
        #expect(r.presenter.isCardOpen && r.presenter.hasKeys && r.pane.keys.isEmpty)
        // The card's own stay the card's.
        #expect(await p.press("o", 31, .command))
        #expect(await p.press("r", 15, [.command, .option]))
        #expect(p.acted == ["openInEditor sayfa.html", "revealInFinder sayfa.html"])
        #expect(await p.press("\u{1b}", 53))
        #expect(!r.presenter.isCardOpen && r.window.firstResponder === r.pane)
        await p.open(page)
        await p.click(300, 300)
        #expect(await p.press("w", 13, .command))
        #expect(!r.presenter.isCardOpen)
    }

    @Test func theEditKeysWorkInThePage() async throws {
        let p = PageRig()
        await p.open("<input id=a value='bir iki' style='\(PageRig.at(0))'>")
        await p.click(50, 20)
        #expect(await p.press("a", 0, .command))
        #expect(await p.until("a.selectionStart + '-' + a.selectionEnd", is: "0-7"))
        // ⌘C, ⌘X and ⌘V would touch the general pasteboard: that they find the page is enough here.
        let web = try #require(p.web)
        #expect(p.r.window.firstResponder === web)
        for edit in [#selector(NSText.copy(_:)), #selector(NSText.cut(_:)), #selector(NSText.paste(_:))] { #expect(web.responds(to: edit)) }
        await p.press("z", 6)
        #expect(await p.until("a.value", is: "z"))
        #expect(await p.press("z", 6, .command))
        #expect(await p.until("a.value", is: "bir iki"))
    }

    @Test func aScriptCannotTakeTheKeys() async {
        let p = PageRig(panel: BodyPanel(contentRect: CGRect(x: -30000, y: 0, width: 1200, height: 700))), r = p.r
        await p.open("<input id=a autofocus><script>window.focus(); a.focus(); setInterval(() => { a.blur(); a.focus(); window.tries = (window.tries || 0) + 1 }, 30)</script>")
        #expect(await p.until("window.tries > 1"))
        await r.settle(200)
        #expect(r.window.firstResponder === r.pane && !r.presenter.hasKeys && !r.window.isKeyWindow, "\(r.presenter.describe)")
        #expect(await !p.press("x", 7))
        #expect(r.pane.keys == ["x"])
        #expect(await p.js("a.value") == "")
    }

    // MARK: the network

    /// Everything a page can ask for, from this computer only.
    static func hungry(_ port: UInt16) -> String {
        let net = "http://127.0.0.1:\(port)"
        return """
        <link rel=preconnect href="\(net)"><link rel=stylesheet href="\(net)/a.css"><script src="\(net)/a.js"></script>
        <style>@import url(\(net)/b.css); p { background: url("\(net)/bg.png") }</style><p>bir</p>
        <img src="\(net)/i.png"><video src="\(net)/v.mp4" autoplay muted></video><iframe src="\(net)/frame"></iframe>
        <script>
        fetch('\(net)/fetch').catch(() => 0); navigator.sendBeacon('\(net)/beacon', 'x'); new EventSource('\(net)/events');
        try { new WebSocket('ws://127.0.0.1:\(port)/socket') } catch (e) {}
        try { new Worker(URL.createObjectURL(new Blob(["fetch('\(net)/worker')"]))) } catch (e) {}
        </script>
        """
    }

    @Test func theNetworkIsClosedUntilLoadIsPressed() async throws {
        let server = try await Loopback(), p = PageRig(), r = p.r
        await p.open(Self.hungry(server.port))
        await r.until { r.card.noteText != nil }
        await r.settle(700)
        #expect(server.connections == 0, "\(server.requests)")
        #expect(await p.js("typeof RTCPeerConnection") == "undefined", "its way out is not one the block list knows")
        #expect(r.card.noteText == "This page loads content from the internet")
        #expect(r.card.noteButtons.map(\.title) == ["Load"])
        // The note is no question: the keys of the card stay what they are.
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        r.card.noteButtons.first?.fire()
        #expect(await p.until("window.fromNet >= 1"))
        #expect(await p.until("getComputedStyle(document.body).color", is: "rgb(1, 2, 3)"))
        #expect(server.requests.contains("/a.js") && server.requests.contains("/a.css"))
        #expect(r.card.noteText == nil)
        // Another card asks again.
        #expect(await p.press("\u{1b}", 53))
        #expect(!r.presenter.isCardOpen)
        await r.settle(500)
        let before = server.connections
        await p.open(Self.hungry(server.port), "ikinci.html")
        await r.until { r.card.noteText != nil }
        await r.settle(700)
        #expect(server.connections == before && r.card.noteText != nil, "\(before) \(server.requests)")
        // Esc closes the card, not only its note.
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        #expect(await p.press("\u{1b}", 53))
        #expect(!r.presenter.isCardOpen)
    }

    /// A worker keeps `WebTransport`: the script that takes it out of the page does not run there, and the block list does not
    /// know it. The dead end stops it.
    @Test func aWorkerOfAClosedPageReachesNobody() async throws {
        let server = try await Loopback(), datagrams = try await LoopbackDatagrams(), p = PageRig(), r = p.r
        await p.open("""
        <p>bir</p><script>
        const code = `
          fetch('http://127.0.0.1:\(server.port)/fetch').catch(() => 0)
          try { new WebSocket('ws://127.0.0.1:\(server.port)/socket') } catch (e) {}
          try { new EventSource('http://127.0.0.1:\(server.port)/events') } catch (e) {}
          let sent = 'no WebTransport'
          if (typeof WebTransport === 'function') {
            const t = new WebTransport('https://127.0.0.1:\(datagrams.port)/x')
            for (const end of [t.ready, t.closed]) end.catch(() => 0)
            sent = 'sent'
          }
          postMessage(sent)`
        new Worker(URL.createObjectURL(new Blob([code]))).onmessage = e => { window.worker = e.data }
        </script>
        """)
        #expect(await p.until("typeof window.worker", is: "string"))
        await r.settle(1500)
        #expect(server.connections == 0 && datagrams.count == 0, "\(server.requests) \(datagrams.count)")
        // The same worker gets through once the person asks for it: the counters count.
        await r.until { r.card.noteText != nil }
        r.card.noteButtons.first?.fire()
        await r.until { server.requests.contains("/fetch") }
        #expect(server.requests.contains("/fetch"))
        #expect(await p.until("typeof window.worker", is: "string"))
        guard await p.js("window.worker") == "sent" else { return }
        await r.until { datagrams.count > 0 }
        #expect(datagrams.count > 0)
    }

    /// WebRTC knows neither the block list nor the dead end, and the window a new frame has before its content comes is one
    /// no script of ours has been in: a page could take the constructor from there. In Lockdown Mode there is none.
    @Test func noFrameOfAClosedPageReachesAnybody() async throws {
        let server = try await Loopback(), datagrams = try await LoopbackDatagrams(), p = PageRig(), r = p.r
        r.scratch.put("yan.html", "<p>yan")
        await p.open("""
        <iframe id=m src="javascript:1"></iframe><iframe src="javascript:parent.call(window, 'itself')"></iframe><script>
        const found = {}, kept = []
        function call(w, name) {
          let C
          try { C = w.RTCPeerConnection || w.webkitRTCPeerConnection } catch (e) { return }
          found[name] = typeof C
          if (!C) return
          const c = new C({ iceServers: [{ urls: 'stun:127.0.0.1:\(datagrams.port)' }, { urls: 'turn:127.0.0.1:\(server.port)?transport=tcp', username: 'a', credential: 'b' }] })
          kept.push(c)
          c.createDataChannel('x')
          c.createOffer().then(o => c.setLocalDescription(o))
        }
        function frame(name, set) {
          const f = document.createElement('iframe')
          set(f)
          f.onload = () => call(f.contentWindow, name + ' later')
          document.body.append(f)
          call(f.contentWindow, name)
        }
        call(window, 'top')
        call(m.contentWindow, 'markup')
        frame('empty', f => 0)
        frame('script', f => { f.src = 'javascript:1' })
        frame('file', f => { f.src = 'yan.html' })
        frame('srcdoc', f => { f.srcdoc = '<p>x' })
        frame('blob', f => { f.src = URL.createObjectURL(new Blob(['<p>x'], { type: 'text/html' })) })
        </script>
        """)
        let ways = "['top', 'markup', 'empty', 'script', 'file', 'srcdoc', 'blob'].filter(n => found[n] === 'undefined').length"
        #expect(await p.until("found.itself", is: "undefined"))
        await p.until(ways, is: "7")
        await r.settle(1500)
        let none = await p.js(ways), found = await p.js("JSON.stringify(found)")
        #expect(none == "7", "\(found)")
        #expect(server.connections == 0 && datagrams.count == 0, "\(server.connections) \(datagrams.count)")
        // The open page is a page like in a browser: there the same way leads out, and the counters count.
        r.presenter.close()
        await p.open("<script src='http://127.0.0.1:\(server.port)/a.js'></script><script>\(Self.stun(datagrams.port))</script>", "acik.html")
        await r.until { r.card.noteText != nil }
        #expect(await p.js("way") == "undefined")
        r.card.noteButtons.first?.fire()
        #expect(await p.until("way", is: "function"))
        // A virtual machine may have no network interface WebRTC would use.
        guard ProcessInfo.processInfo.environment["CI"] == nil else { return }
        await r.until { datagrams.count > 0 }
        #expect(datagrams.count > 0)
    }

    /// The open page runs in another process than the closed one, without Lockdown Mode, and that process has to be given the
    /// page's folder again.
    @Test func loadGivesThePageEverythingWhereItIs() async throws {
        let server = try await Loopback(), p = PageRig()
        p.r.scratch.put("kod.js", "window.ran = (window.ran || 0) + 1")
        await p.open("<script src='http://127.0.0.1:\(server.port)/a.js'></script><script src=kod.js></script><body style='height:6000px'>")
        #expect(await p.js("typeof AudioContext + typeof WebAssembly") == "undefinedundefined")
        _ = await p.js("scrollTo(0, 2500)")
        #expect(await p.until("scrollY", is: "2500"))
        let body = p.r.card.body
        await p.r.until { p.r.card.noteText != nil }
        let asked = ProcessInfo.processInfo.systemUptime
        p.r.card.noteButtons.first?.fire()
        #expect(await p.until("typeof AudioContext + typeof WebAssembly", is: "functionobject"))
        #expect(await p.until("fromNet", is: "1"))
        #expect(await p.js("ran") == "1")
        // A page that did not say within two seconds where it was counts as stuck and gets a new body, without the place.
        if p.r.card.body === body {
            #expect(await p.until("scrollY", is: "2500"))
        } else {
            #expect(ProcessInfo.processInfo.systemUptime - asked > 1.9, "a page that answers keeps its body")
        }
    }

    static func stun(_ port: UInt16) -> String {
        """
        const way = typeof RTCPeerConnection
        if (way === 'function') {
          window.c = new RTCPeerConnection({ iceServers: [{ urls: 'stun:127.0.0.1:\(port)' }] })
          c.createDataChannel('x')
          c.createOffer().then(o => c.setLocalDescription(o))
        }
        """
    }

    @Test func aPageOfThisMacAloneSaysNothing() async {
        let p = PageRig()
        p.r.scratch.put("stil.css", "p { color: rgb(4, 5, 6) }")
        p.r.scratch.put("kod.js", "window.here = 'evet'")
        await p.open("""
        <link rel=stylesheet href="stil.css"><script src="./kod.js"></script><link rel=canonical href="https://example.com/">
        <svg xmlns="http://www.w3.org/2000/svg"></svg><p id=t>bir <a href="https://example.com">bag</a></p>
        """)
        #expect(await p.until("window.here", is: "evet"))
        #expect(await p.js("getComputedStyle(t).color") == "rgb(4, 5, 6)")
        await p.r.settle(200)
        #expect(p.r.card.noteText == nil)
    }

    /// 16 MB of script take the note about a second to read; the page is on its way before.
    @Test(.enabled(if: measuresSpeed)) func aLargePageDoesNotWaitForItsNote() async {
        let p = PageRig(), r = p.r
        await p.open("<p>bir")
        r.presenter.close()
        let unit = "function f(a,b){return a.map(function(c){return c*b+1})}var o={x:[1,2,3],y:'metin',src:f};"
        let url = r.scratch.put("buyuk.html", "<title>buyuk</title><script>" + String(repeating: unit, count: (16 << 20) / unit.utf8.count) + "fetch('https://example.com/x')</script>")
        r.show(url)
        await r.until { p.web != nil }
        #expect(p.web != nil && r.card.noteText == nil)
        await r.until { r.card.noteText != nil && p.web?.title == "buyuk" }
        #expect(r.card.noteText == Strings.internet && p.web?.title == "buyuk")
    }

    // MARK: leaving the page

    @Test func aScriptCannotLeaveThePageOrOpenTheBrowser() async throws {
        let server = try await Loopback(), p = PageRig()
        p.r.scratch.put("baska.html", "<title>baska</title>")
        let net = "http://127.0.0.1:\(server.port)/out"
        let url = await p.open("""
        <title>ilk</title><meta http-equiv=refresh content="0;url=\(net)"><a id=web href="\(net)">w</a><a id=file href="baska.html">f</a>
        <a id=blank target=_blank href="\(net)">b</a><form id=form action="\(net)"><input name=a></form>
        <button style='\(PageRig.at(3))'>x</button>
        <script>
        function go() {
          window.went = (window.went || 0) + 1
          for (const id of ['web', 'file', 'blank']) document.getElementById(id).click()
          window.open('\(net)'); form.submit(); location.href = '\(net)'
        }
        go()
        </script>
        """, when: "document.title == 'ilk'") // WebKit never calls a page complete that sends itself away
        await p.r.settle(500)
        // Not even while the person clicks something else. (A form sent while the page loads is the page's end for WebKit,
        // which takes its listeners away; so the button gets its listener now.)
        _ = await p.js("document.querySelector('button').addEventListener('click', go)")
        await p.click(50, 170)
        #expect(await p.until("window.went", is: "2"))
        await p.r.settle(500)
        // (WebKit itself may connect to a server on this Mac for a script's click, and asks it for nothing: see the next test.)
        #expect(p.acted.isEmpty && !server.requests.contains { $0 != "?" }, "\(p.acted) \(server.requests)")
        #expect(p.shown == "sayfa.html")
        #expect(p.web?.url?.path == url.path)
        #expect(await p.js("document.title") == "ilk")
        #expect(await p.js("[alert('a'), confirm('b'), prompt('c')].join()") == ",false,", "script dialogs do nothing")
    }

    /// WebKit connects to the host of a link a script clicks before it asks whether the page may go there, past the block
    /// list. A closed page's connections end on this Mac, their hosts' names with them.
    @Test func whatWebKitConnectsBeforeItAsksGoesNowhere() async throws {
        let server = try await Loopback(), p = PageRig(), before = PageBody.deadEnd
        PageBody.deadEnd = .hostPort(host: "127.0.0.1", port: .init(rawValue: server.port)!)
        defer { PageBody.deadEnd = before }
        await p.open("<script>const a = document.createElement('a'); a.href = 'https://zembil-test.invalid/x'; a.click()</script>")
        await p.r.until { server.connections > 0 }
        #expect(server.connections > 0 && p.acted.isEmpty, "\(server.connections) \(p.acted)")
        #expect("\(before)" == "127.0.0.1:9")
    }

    @Test func linksGoWhereTheirKindGoes() async {
        let p = PageRig(), r = p.r
        r.scratch.put("alt/index.html", "<title>alt</title>")
        r.scratch.put("notlar.txt", "bir\n")
        let page = """
        <title>ilk</title><body style='margin:0;height:4000px'>
        <a style='\(PageRig.at(0))' href='#derin'>0</a><a style='\(PageRig.at(1))' href='https://example.com/a?b=1'>1</a>
        <a style='\(PageRig.at(2))' href='mailto:a@example.com'>2</a><a style='\(PageRig.at(3))' href='zembil-test://x'>3</a>
        <a style='\(PageRig.at(4))' href='yok.html'>4</a><a style='\(PageRig.at(5))' href='https://example.com/' onclick='return false'>5</a>
        <a style='\(PageRig.at(6))' target=_blank href='https://example.com/yeni'>6</a>
        <a style='\(PageRig.at(7))' href='notlar.txt'>7</a><p id=derin style='position:absolute;top:2000px'>x
        """
        await p.open(page, "alt/ana.html")
        // Nothing to open, a missing file, a click the page keeps for itself.
        for row in [2, 3, 4, 5] { await p.click(50, CGFloat(row * 50 + 20)) }
        #expect(p.acted.isEmpty && p.shown == "ana.html")
        await p.click(50, 70)
        #expect(await p.asked(1) == ["openInBrowser https://example.com/a?b=1"])
        await p.click(50, 320)
        #expect(await p.asked(2) == ["openInBrowser https://example.com/a?b=1", "openInBrowser https://example.com/yeni"])
        #expect(p.shown == "ana.html" && r.presenter.isCardOpen)
        // An anchor scrolls.
        await p.click(50, 20)
        #expect(await p.until("scrollY > 1500"))
        #expect(p.shown == "ana.html")
    }

    /// Characters a page's own address keeps as they are and Foundation writes in percent: it is the same link.
    @Test func aLinkIsTheSameHoweverItsAddressIsSpelled() async {
        let p = PageRig(), r = p.r
        let web = [("a?x=a|b", "a?x=a%7Cb"), ("d?left={&quot;a&quot;:[1]}", "d?left=%7B%22a%22:%5B1%5D%7D"), ("[x]", "%5Bx%5D"), ("a?q=x^2", "a?q=x%5E2"),
                   ("a?x=`b`", "a?x=%60b%60"), ("a?x=%7C|", "a?x=%7C%7C"), ("ç?ş=ğ", "%C3%A7?%C5%9F=%C4%9F")]
        await p.open("<meta charset=utf-8><body style='margin:0'>" + web.enumerated().map { "<a style='\(PageRig.at($0))' href=\"https://example.com/\($1.0)\">\($0)</a>" }.joined())
        for (row, address) in web.enumerated() {
            await p.click(50, CGFloat(row * 50 + 20))
            let asked = await p.asked(row + 1)
            #expect(asked.last == "openInBrowser https://example.com/\(address.1)" && asked.count == row + 1, "\(address.0): \(asked.last ?? "-")")
        }
        // Files too, beside the page and in the folder above, where WebKit itself refuses to go.
        for name in ["rapor [1].html", "a{b}|c.html"] {
            for folder in ["", "../"] {
                r.scratch.put(folder.isEmpty ? "alt/\(name)" : name, "<title>\(folder)\(name)</title>")
                await p.open("<title>ana</title><a style='\(PageRig.at(0))' href='\(folder)\(name)'>0</a>", "alt/ana.html")
                await p.click(50, 20)
                #expect(await p.until("document.title", is: folder + name), "\(folder)\(name): \(r.presenter.describe)")
                #expect(p.shown == name)
            }
        }
        // An anchor of the page itself.
        await p.open("<meta charset=utf-8><title>ana</title><body style='height:4000px'><a style='\(PageRig.at(0))' href='düz.html#böl|üm'>0</a><p id='böl|üm' style='position:absolute;top:2000px'>x", "düz.html")
        await p.click(50, 20)
        #expect(await p.until("scrollY > 1500"))
        #expect(p.shown == "düz.html")
    }

    @Test func aLinkToAFileShowsItInTheCard() async throws {
        let p = PageRig(), r = p.r
        r.scratch.put("alt/index.html", "<title>alt</title>")
        r.scratch.put("ust.html", "<title>ust</title>")
        r.scratch.put("notlar.txt", "bir\n")
        await p.open("<a style='\(PageRig.at(0))' href='alt/index.html#x'>0</a>")
        await p.click(50, 20)
        #expect(await p.until("document.title", is: "alt"))
        #expect(p.shown == "index.html" && r.card.header.name.stringValue == "index.html")
        #expect(r.card.header.folder.stringValue.hasSuffix("/alt"), "\(r.card.header.folder.stringValue)")
        // The keys were the page's: they are the card's now, not nobody's.
        #expect(r.presenter.hasKeys)
        // Outside the page's own folder, where WebKit itself refuses to go; also into a new window.
        for target in ["", "target=_blank"] {
            await p.open("<a style='\(PageRig.at(0))' \(target) href='../ust.html'>0</a>", "alt/ana.html")
            await p.click(50, 20)
            #expect(await p.until("document.title", is: "ust"), "\(target): \(r.presenter.describe)")
            #expect(p.shown == "ust.html")
        }
        await p.open("<a style='\(PageRig.at(0))' href='notlar.txt'>0</a>")
        await p.click(50, 20)
        await r.until { r.presenter.codeView != nil }
        #expect(p.shown == "notlar.txt" && r.presenter.codeView != nil)
    }

    // MARK: the file changes

    @Test func aNewVersionKeepsTheScrollPosition() async {
        let p = PageRig()
        // Its own script takes the page to the top, as a focus() in it would.
        func page(_ title: String) -> String { "<title>\(title)</title><body style='height:6000px'><input id=a><script>a.focus()</script>" }
        let url = await p.open(page("ilk")), body = p.r.card.body
        // Until it stays there: the field scrolls to itself some time after it got the focus.
        let there = "(scrollY == 2500 || scrollTo(0, 2500), scrollY)"
        for _ in 0 ..< 3 {
            #expect(await p.until(there, is: "2500"))
            await p.r.settle(250)
        }
        #expect(await p.js("scrollY") == "2500")
        let asked = ProcessInfo.processInfo.systemUptime
        p.r.scratch.replace(url, with: page("yeni"))
        #expect(await p.until("document.title", is: "yeni"))
        // A page that did not say within two seconds where it was counts as stuck and gets a new body, without the place.
        guard p.r.card.body === body else {
            #expect(ProcessInfo.processInfo.systemUptime - asked > 1.9, "a page that answers keeps its body")
            return
        }
        let kept = await p.until("scrollY", is: "2500"), at = await p.js("scrollY + ' of ' + document.scrollingElement.scrollHeight")
        #expect(kept, "\(at)")
        // Shorter than that: as far down as it goes.
        p.r.scratch.replace(url, with: "<title>kisa</title><p>bir")
        #expect(await p.until("document.title", is: "kisa"))
        #expect(await p.until("scrollY", is: "0"))
    }

    /// An agent's page with an endless loop, at once or behind a button; then the agent mends it.
    @Test(arguments: [false, true]) func aPageThatNeverAnswersMakesRoomForItsNextVersion(_ atOnce: Bool) async throws {
        let p = PageRig(), r = p.r
        let url = r.scratch.put("sayfa.html", "<title>eski</title><button style='\(PageRig.at(0))' onclick='for (;;);'>x</button>" + (atOnce ? "<script>for (;;);</script>" : ""))
        // One that loops at once is never ready.
        if atOnce { r.show(url) } else { await r.open(url) }
        r.card.layoutSubtreeIfNeeded()
        if atOnce {
            await r.until { p.web?.url != nil && p.web?.isHidden == false }
            _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        } else {
            #expect(await p.until("document.title", is: "eski"))
            await p.inSight()
            p.send(click: 50, 20)
        }
        #expect(r.presenter.hasKeys)
        // The loop runs once the page leaves a question unanswered.
        for _ in 0 ..< 50 {
            let answered = Flag()
            p.web?.callAsyncJavaScript("return 1", in: nil, in: .page) { _ in answered.isSet = true }
            await r.settle(300)
            if !answered.isSet { break }
        }
        r.scratch.replace(url, with: "<title>yeni</title><p>bir")
        // Never by a script: the stuck page would not answer, and this test neither.
        await r.until { p.web?.title == "yeni" }
        #expect(p.web?.title == "yeni", "\(r.presenter.describe)")
        // The keys were the stuck page's: they are the card's now, not nobody's.
        #expect(r.presenter.hasKeys && r.card.header.status == Strings.spaceEscCloses)
        #expect(r.presenter.handle(key: r.escape) && !r.presenter.isCardOpen)
    }

    // MARK: editing

    @Test func editingFromTheViewGoesToTheSourceAndBackToTheNewPage() async throws {
        let p = PageRig(), r = p.r
        let url = await p.open("<title>ilk</title><p>bir")
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        // One step, although the text is read off the main thread.
        r.presenter.edit(atLine: nil)
        await r.until { r.presenter.isEditing }
        #expect(r.presenter.isEditing && p.web == nil && r.window.firstResponder === r.presenter.codeView)
        let code = try #require(r.presenter.codeView)
        code.insertText("yeni", replacementRange: (code.string as NSString).range(of: "ilk"))
        // Unsaved: Esc asks, and the page waits for the answer.
        #expect(await p.press("\u{1b}", 53))
        #expect(r.presenter.isEditing && r.card.noteButtons.map(\.name) == ["save", "discard"])
        #expect(r.presenter.press("save"))
        #expect(await p.until("document.title", is: "yeni"))
        #expect((try? String(contentsOf: url, encoding: .utf8)) == "<title>yeni</title><p>bir")
        #expect(!r.presenter.isEditing && r.presenter.hasKeys && r.buttons.contains("browser"))
        // Saved already: Esc shows the page, the next one closes the card.
        r.presenter.edit(atLine: nil)
        await r.until { r.presenter.isEditing }
        #expect(await p.press("\u{1b}", 53))
        #expect(await p.until("document.title", is: "yeni"))
        #expect(r.presenter.hasKeys)
        #expect(await p.press("\u{1b}", 53))
        #expect(!r.presenter.isCardOpen && r.window.firstResponder === r.pane)
    }

    // MARK: the note

    /// The page leaves the note its strip, and in every language the button stays inside, also in the narrowest card.
    @Test func theNoteAboutTheInternetFits() async throws {
        let p = PageRig(), r = p.r
        await p.open("<script src='https://example.com/a.js'></script><p>bir")
        let web = try #require(p.web)
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                let load = PillButton("load", title: Strings.load, primary: true)
                r.card.note(Strings.internet, buttons: [load])
                for width in [520, SmartCardPresenter.narrowest, SmartCardPresenter.smallest.width] {
                    r.card.setFrameSize(NSSize(width: width, height: 400))
                    r.card.layoutSubtreeIfNeeded()
                    r.card.capsule.layoutSubtreeIfNeeded()
                    let label = r.card.capsule.subviews.compactMap { $0 as? NSTextField }.first
                    let words = label?.frame ?? .zero
                    #expect(words.maxX <= load.frame.minX && load.frame.maxX <= r.card.capsule.bounds.maxX - 4, "\(code) \(width): \(words) \(load.frame) in \(r.card.capsule.bounds)")
                    #expect(r.card.convert(web.bounds, from: web).maxY <= r.card.capsule.frame.minY, "\(code) \(width)")
                    if width == 520 { #expect(words.width >= (label?.attributedStringValue.size().width ?? 999), "\(code): \(words)") }
                }
            }
        }
    }

    /// A web view may read the page's folder only once it has loaded the file itself, and `//host` needs a changed text.
    @Test func afterLoadThePageShownAgainStillHasItsOwnFiles() async throws {
        let server = try await Loopback(), p = PageRig(), r = p.r
        r.scratch.put("stil.css", "p { color: rgb(4, 5, 6) }")
        r.scratch.put("kod.js", "window.here = 'evet'")
        r.scratch.put("resim.svg", "<svg xmlns='http://www.w3.org/2000/svg' width='30' height='20'></svg>")
        let whole = "[getComputedStyle(t).color, window.here, i.naturalWidth, document.scripts[2].src].join()"
        let wanted = "rgb(4, 5, 6),evet,30,https://127.0.0.1:\(server.port)/a.js"
        let url = await p.open("""
        <script>navigator.sendBeacon('http://127.0.0.1:\(server.port)/bir', 'x')</script><link rel=stylesheet href='stil.css'><script src='kod.js'></script>
        <p id=t>bir</p><img id=i src='resim.svg'><script src='//127.0.0.1:\(server.port)/a.js'></script>
        """)
        await r.until { r.card.noteText != nil }
        await r.settle(300)
        #expect(server.connections == 0 && r.card.noteText != nil, "\(server.requests)")
        r.card.noteButtons.first?.fire()
        #expect(await p.until(whole, is: wanted))
        var shown = 1
        func again(_ how: String) async {
            shown += 1
            let came = await p.until(whole, is: wanted), found = await p.js(whole)
            #expect(came, "\(how): \(found)")
            await r.until { server.requests.count { $0 == "/bir" } >= shown }
            await r.settle(200)
            // The step before it runs nothing: the page's scripts run once each time.
            #expect(server.requests.count { $0 == "/bir" } == shown, "\(how): \(server.requests)")
            #expect(r.card.noteText == nil)
        }
        #expect(r.presenter.press("source") && p.web == nil)
        #expect(r.presenter.press("view"))
        await again("Source, View")
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        r.presenter.edit(atLine: nil)
        await r.until { r.presenter.isEditing }
        #expect(await p.press("\u{1b}", 53))
        await again("Edit, Esc")
        // Pressed before the closed page has even come in.
        r.presenter.close()
        r.show(url)
        await r.until { p.web != nil && r.card.noteText != nil }
        r.card.noteButtons.first?.fire()
        await again("Load at once")
    }

    // MARK: never unseen

    /// Real films start helper processes that a virtual machine without a graphics card may not have (docs/ci.md).
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CI"] == nil))
    func outOfSightAFilmInThePageStops() async throws {
        let p = PageRig()
        p.r.scratch.put("film.mp4", try Data(contentsOf: Rig.fixture("silent.mp4")))
        await p.open("""
        <button style='\(PageRig.at(0))' onclick='v.play()'>x</button><button style='\(PageRig.at(1))' onclick='1'>y</button>
        <video id=v loop muted autoplay src=film.mp4 style='position:absolute;top:150px;width:200px'></video>
        <script>v.play().catch(e => { window.no = e.name })</script>
        """)
        #expect(await p.until("window.no", is: "NotAllowedError"))
        #expect(await p.js("v.paused") == "true", "nothing starts by itself")
        await p.click(50, 20)
        #expect(await p.until("v.currentTime > 0.1 && !v.paused"))
        p.r.presenter.stopPlaying()
        #expect(await p.until("v.paused"))
        // Nor by a script while nobody sees it, nor by itself afterwards.
        await p.r.settle(200)
        #expect(await p.js("(v.play().catch(() => 0), 1)") == "1")
        await p.r.settle(400)
        #expect(await p.js("v.paused") == "true")
        await p.click(50, 70)
        await p.r.settle(400)
        #expect(await p.js("v.paused") == "true")
        await p.click(50, 20)
        #expect(await p.until("!v.paused"), "back in sight, a click plays it")
    }

    /// By the names WebKit calls: under another name it never asks the card, and shows its own question.
    @Test func cameraMicrophoneAndLocationAreAnsweredByTheCard() async throws {
        let p = PageRig()
        await p.open("<p>x</p>")
        let delegate = try #require(p.web?.uiDelegate as? NSObject)
        #expect(delegate.responds(to: Selector(("webView:requestMediaCapturePermissionForOrigin:initiatedByFrame:type:decisionHandler:"))))
        if #available(macOS 27.0, *) {
            #expect(delegate.responds(to: Selector(("webView:requestGeolocationPermissionForOrigin:initiatedByFrame:decisionHandler:"))))
        }
    }

    @Test func closingLetsThePageGo() async {
        let p = PageRig()
        weak var web: WKWebView?
        await p.open("<p>bir")
        web = p.web
        #expect(web != nil)
        p.r.presenter.close()
        await p.r.until { web == nil }
        #expect(web == nil)
    }
}

/// What an HTML file's text says about the internet, and where a step out of a page leads: no web view needed.
@Suite("Smart card: a page's addresses")
struct PageSourceTests {
    @Test(arguments: [
        "<script src=\"https://cdn.example.com/x.js\"></script>", "<SCRIPT SRC=http://example.com/x.js></SCRIPT>", "<img src='//example.com/a.png'>",
        "<img srcset='a.png 1x, https://example.com/b.png 2x'>", "<video poster=\"https://example.com/p.jpg\"></video>", "<object data='https://example.com/x'></object>",
        "<link href='https://fonts.example.com/css' rel='stylesheet'>", "<link rel=\"icon\" href=\"//example.com/i.png\">", "<svg><image href='https://example.com/a.png'/></svg>",
        "<style>@import \"https://example.com/a.css\";</style>", "<style>@import url(//example.com/a.css);</style>", "<p style='background: url( \"https://example.com/a.png\" )'>",
        "<script type=module>import { a, b } from 'https://esm.example.com/x'</script>", "<script type=module>import('https://esm.example.com/x')</script>",
        "<script type=module>import \"https://esm.example.com/x\"</script>", "<script type=\"importmap\">{ \"imports\": { \"x\": \"https://esm.example.com/x\" } }</script>",
        "<script type=module>import{a as b,c}from\"https://esm.example.com/x\";import d from'./d.js'</script>", "<script type=module>import * as d3 from \"//esm.example.com/d3\"</script>",
        "<script type=module>import d, {\n  a,\n  b,\n} from 'https://esm.example.com/x'</script>", "<script>const d = await import( `https://esm.example.com/x` )</script>",
        "<script>fetch('https://api.example.com/x')</script>", "<script>new WebSocket(\"wss://example.com\")</script>",
    ]) func theInternet(_ html: String) { #expect(PageSource.refersToInternet("<!doctype html><title>t</title>\n" + html + "\n<p>son"), "\(html)") }

    /// The word import far from any import: a key, a name, then a string that happens to start with two slashes.
    static let minified = "<script>var m={import:1,x:[1,2,3]};var q=\"//# sourceMappingURL\";e.import=t,n(\"//x\");export{a as import};let s='https://example.com'</script>"

    @Test(arguments: [
        "<a href='https://example.com'>bag</a>", "<link rel=canonical href='https://example.com/'>", "<html xmlns='http://www.w3.org/1999/xhtml'>",
        "<script src='a.js'></script><img src='../resim.png'><img src='data:image/png;base64,AA//BB'>", "<!-- <script src='https://example.com/x.js'></script> -->",
        "<script>// src nedir\nlet a = 1 // https://example.com</script>", "<p>https://example.com adresine bak", "<style>p { background: url(resim.png) }</style>",
        "<script type=module>import a from './a.js' // https://example.com</script>", "<form action='https://example.com/x'></form>",
        minified,
    ]) func thisMacAlone(_ html: String) { #expect(!PageSource.refersToInternet(html), "\(html)") }

    @Test func addressesGetTheirScheme() {
        #expect(PageSource.withSchemes("<img src=\"//a.example/x.png\"><a href='//b.example'>b</a><p>a // b") == "<img src=\"https://a.example/x.png\"><a href='https://b.example'>b</a><p>a // b")
        #expect(PageSource.withSchemes("<img src='https://a.example/x.png'><img src='a//b.png'>") == nil)
        #expect(PageSource.withSchemes("<script>import{a}from'//a.example/x';import '//b.example/y'; import(\"//c.example/z\")</script>")
            == "<script>import{a}from'https://a.example/x';import 'https://b.example/y'; import(\"https://c.example/z\")</script>")
        #expect(PageSource.withSchemes(Self.minified) == nil)
    }

    @Test func stepsOutOfAPage() throws {
        let scratch = Scratch()
        let page = scratch.put("a/sayfa.html", "x"), other = scratch.put("b/öteki sayfa.html", "x")
        func step(_ url: String, clicked: Bool = true, inFrame: Bool = false, network: Bool = false) throws -> PageStep {
            PageStep.to(try #require(URL(string: url)), from: page, clicked: clicked, inFrame: inFrame, network: network)
        }
        let here = page.absoluteString, there = other.absoluteString
        // The page itself, whoever asks.
        for clicked in [true, false] { for url in [here, here + "#alt", here + "?a=1"] { #expect(try step(url, clicked: clicked) == .stay) } }
        #expect(try step(there) == .show(other) && step(there, clicked: false) == .nothing)
        #expect(try step(there + "yok") == .nothing)
        let folder = scratch.url.appendingPathComponent("b", isDirectory: true)
        #expect(try step(folder.absoluteString) == .show(folder))
        // Another computer, by whatever name.
        #expect(try step("file://sunucu/pay/a.html") == .nothing)
        for network in [true, false] {
            #expect(try step("https://example.com/", network: network) == .browser(URL(string: "https://example.com/")!))
            #expect(try step("HTTP://example.com/", clicked: false, network: network) == .nothing)
            #expect(try step("https://example.com/", clicked: false, inFrame: true, network: network) == (network ? .stay : .nothing))
        }
        for url in ["mailto:a@example.com", "zembil-test://x", "javascript:alert(1)", "ftp://example.com/a", "x-apple.systempreferences:", "about:blank", "data:text/html,x"] {
            #expect(try step(url) == .nothing, "\(url)")
        }
        for url in ["about:srcdoc", "data:text/html,x", "blob:null/1", there] { #expect(try step(url, clicked: false, inFrame: true) == .stay, "\(url)") }
        #expect(try step("zembil-test://x", clicked: false, inFrame: true, network: true) == .nothing)
    }
}

/// Pictures, when asked for (ZEMBIL_CARD_PICTURES=DIR), in Turkish: a page with a button, a form and a chart in View and in
/// Source, the note about the internet, and a PDF.
@MainActor
@Suite("Smart card: page and PDF pictures", .serialized)
struct PagePictureTests {
    static let page = """
    <!doctype html>
    <html lang="tr">
    <head>
      <meta charset="utf-8">
      <title>Haftalık satışlar</title>
      <style>
        body { font: 15px -apple-system; margin: 26px 30px; color: #23211d; background: #fbf8f1 }
        h1 { font-size: 24px; margin: 0 0 2px } p { margin: 0 0 18px; color: #6b665c }
        svg { width: 100%; height: 190px } text { font: 12px -apple-system; fill: #6b665c; text-anchor: middle }
        .satir { display: flex; gap: 10px; margin-top: 18px; align-items: center }
        input, select, button { font: inherit; padding: 7px 11px; border: 1px solid #d5cfc0; border-radius: 8px; background: #fff }
        button { background: #1f6f5c; color: #fff; border: 0 } input[type=text] { flex: 1 }
      </style>
    </head>
    <body>
      <h1>Haftalık satışlar</h1>
      <p>Kahve ve çay, kilogram</p>
      <svg viewBox="0 0 560 190"></svg>
      <div class="satir"><button onclick="ciz(1.2)">Yeniden hesapla</button><label><input type="checkbox" checked> İadeleri düş</label></div>
      <div class="satir"><input type="text" value="Şubat sayımı"><select><option>İstanbul</option><option>Çorum</option></select><button>Kaydet</button></div>
      <script>
        const gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'], kilo = [42, 55, 38, 61, 74, 96, 83]
        function ciz(kat) {
          document.querySelector('svg').innerHTML = kilo.map((k, i) => {
            const b = k * kat * 1.25, x = 20 + i * 76
            return `<rect x="${x}" y="${165 - b}" width="52" height="${b}" rx="5" fill="#1f6f5c"/><text x="${x + 26}" y="${157 - b}">${Math.round(k * kat)}</text><text x="${x + 26}" y="184">${gunler[i]}</text>`
          }).join('')
        }
        ciz(1)
      </script>
    </body>
    </html>
    """

    static func report() -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        let context = CGContext(consumer: CGDataConsumer(data: data)!, mediaBox: &box, nil)!
        for page in 1 ... 3 {
            context.beginPDFPage(nil)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            NSAttributedString(string: page == 1 ? "Yıllık değerlendirme" : "Bölüm \(page)", attributes: [.font: NSFont.systemFont(ofSize: 28, weight: .bold)]).draw(at: CGPoint(x: 56, y: 750))
            let words = String(repeating: "Bu yıl üç yeni şube açıldı; İzmir ve Çanakkale'deki satışlar beklenenin üzerinde gerçekleşti. Ağustos ayındaki düşüş, tatil dönemine denk geldiği için olağan karşılandı. ", count: 5)
            NSAttributedString(string: words, attributes: [.font: NSFont.systemFont(ofSize: 13.5)]).draw(in: CGRect(x: 56, y: 470, width: 483, height: 260))
            NSColor(srgbRed: 0.12, green: 0.44, blue: 0.36, alpha: 1).setFill()
            for i in 0 ..< 9 { CGRect(x: 60 + CGFloat(i) * 53, y: 260, width: 36, height: 50 + CGFloat(i * 41 % 130)).fill() }
            NSGraphicsContext.restoreGraphicsState()
            context.endPDFPage()
        }
        context.closePDF()
        return data as Data
    }

    @Test func pictures() async throws {
        guard let dir = ProcessInfo.processInfo.environment["ZEMBIL_CARD_PICTURES"] else { return }
        for dark in [true, false] {
            let p = PageRig(), r = p.r
            r.presenter.theme = dark ? .wombat : .gun
            r.window.setContentSize(NSSize(width: 1640, height: 900)) // a card of 656 pt, where the keys pill has room
            r.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            func write(_ name: String) async throws {
                await r.settle(400)
                await (r.presenter.card?.body as? PageBody)?.drawStill()
                try LanguageScope.$code.withValue("tr") {
                    r.presenter.refreshStyle()
                    // The note's words were taken when it was shown.
                    if !r.card.noteButtons.isEmpty { r.card.note(Strings.internet, buttons: [PillButton("load", title: Strings.load, primary: true)]) }
                    r.card.layoutSubtreeIfNeeded()
                    r.card.header.layoutSubtreeIfNeeded()
                    r.card.capsule.layoutSubtreeIfNeeded()
                    try FolderCardTests().write(r, to: URL(fileURLWithPath: dir).appendingPathComponent("card-\(name)-tr-\(dark ? "dark" : "light").png"), dark: dark)
                }
            }
            await p.open(Self.page, "satislar.html")
            await p.click(300, 30)
            try await write("page-view")
            #expect(r.presenter.press("source"))
            await r.until { r.presenter.codeView?.string.isEmpty == false }
            try await write("page-source")
            await p.open(Self.page.replacingOccurrences(of: "<style>", with: "<link rel=\"stylesheet\" href=\"https://example.com/tema.css\">\n  <style>"), "tema.html")
            try await write("page-internet")
            await r.open(r.scratch.put("degerlendirme.pdf", Self.report()))
            _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
            try await write("pdf")
        }
    }
}
