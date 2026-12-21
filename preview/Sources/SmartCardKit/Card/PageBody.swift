import AppKit
import Network
import PanelKit
import WebKit

/// An HTML file in the card as the page it is, drawn by WebKit in a view of our own, so its buttons, forms and films work
/// although Zembil is never active.
///
/// The page is not trusted. It reads its own folder and nothing else, keeps nothing, and the network is closed until the
/// person asks for it (`openNetwork`). It has no camera, place, windows, downloads, file pickers or dialogs, takes the
/// keyboard only by a click (`CardWebView`), and never leaves by itself (`PageStep`).
@MainActor
final class PageBody: NSView, CardBody {
    let url: URL
    private(set) var web: CardWebView?
    private let still = PassiveImageView()
    private var isStill = false
    private var style: CardStyle
    private var watcher: FileWatcher?
    private var loading: Task<Void, Never>?
    private(set) var networkIsOpen: Bool
    /// The part of the page the link that led here named.
    private var anchor: String?
    /// Where the page was before it is loaded again.
    private var place: CGPoint?
    private var told = false, crashes = 0
    /// The address of the link under the last real click or Return, and when.
    private var clicked: (address: String, at: TimeInterval)?

    /// The page is shown for the first time.
    var onReady: (() -> Void)?
    /// The file's text refers to the internet and the network is closed, or not any more.
    var onInternet: ((Bool) -> Void)?
    /// A link to another file on this Mac was clicked; with its anchor.
    var onFile: ((URL, String?) -> Void)?
    var onBrowser: ((URL) -> Void)?
    var onGone: (() -> Void)?
    /// WebKit cannot show it, or the network cannot be closed for it.
    var onFailure: (() -> Void)?

    /// Where a closed page's connections go: a port of this Mac nobody listens on. WebKit connects to the host of a link a
    /// script "clicks" before it asks whether the page may follow it, and no block list stops that; a proxy does, the
    /// look-up of the host's name included.
    static var deadEnd = NWEndpoint.hostPort(host: "127.0.0.1", port: 9)

    /// Free at the foot while the card's note is there, so that it covers nothing of the page.
    var footRoom: CGFloat = 0 { didSet { if footRoom != oldValue { needsLayout = true } } }

    init(url: URL, anchor: String? = nil, networkIsOpen: Bool = false, style: CardStyle) {
        // Read access is to the page's own folder: of a link to a file elsewhere, that file's.
        let isLink = (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink ?? false
        self.url = isLink ? url.resolvingSymlinksInPath() : url
        self.anchor = anchor
        self.networkIsOpen = networkIsOpen
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        still.isHidden = true
        addSubview(still)
        load()
        watcher = FileWatcher(url: url) { [weak self] in self?.changed() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    // MARK: loading

    /// The file's text off the main thread, for what it says about the internet; then the page.
    private func load() {
        loading?.cancel()
        loading = Task { [weak self, url] in
            async let read = Self.read(url)
            let rules = await PageRules.closed()
            let text = await read
            // Not from a version that is still coming in: its place is not the reader's.
            if self?.place == nil, let place = await self?.scrollPlace() { self?.place = place }
            guard !Task.isCancelled, let self else { return }
            guard let web = self.web ?? self.makeWeb(rules) else { onFailure?(); return }
            onInternet?(!networkIsOpen && text.refers)
            if networkIsOpen, let fixed = text.withSchemes {
                // `//host/x` means this Mac in a page read from a file: `https:` is put in front, the address stays the file's.
                let response = URLResponse(url: address, mimeType: PageScript.mimeType(url), expectedContentLength: fixed.utf8.count, textEncodingName: "utf-8")
                web.loadSimulatedRequest(URLRequest(url: address), response: response, responseData: Data(fixed.utf8))
            } else {
                web.loadFileURL(address, allowingReadAccessTo: url.deletingLastPathComponent())
            }
        }
    }

    private nonisolated static func read(_ url: URL) async -> (refers: Bool, withSchemes: String?) {
        guard let text = try? TextFile.read(url, limit: 64 << 20).file.text else { return (false, nil) }
        return (PageSource.refersToInternet(text), PageSource.withSchemes(text))
    }

    private var address: URL {
        guard let anchor, var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        parts.percentEncodedFragment = anchor
        return parts.url ?? url
    }

    /// Without the rules there is no page: closed is closed.
    private func makeWeb(_ rules: WKContentRuleList?) -> CardWebView? {
        guard rules != nil || networkIsOpen else { return nil }
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.preferences.isElementFullscreenEnabled = false
        c.mediaTypesRequiringUserActionForPlayback = .all
        c.allowsAirPlayForMediaPlayback = false
        let web = CardWebView(frame: bounds.width > 40 ? bounds : CGRect(x: 0, y: 0, width: 480, height: 360), configuration: c)
        web.allowsLinkPreview = false
        web.allowsBackForwardNavigationGestures = false
        web.navigationDelegate = self
        web.uiDelegate = self
        web.appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
        // The card's colour until the page has something to show, not a white flash.
        web.isHidden = true
        let controller = web.configuration.userContentController
        controller.add(Messenger(self), contentWorld: PageScript.world, name: PageScript.name)
        fence(web, rules)
        addSubview(web, positioned: .below, relativeTo: still)
        self.web = web
        needsLayout = true
        return web
    }

    private func fence(_ web: WKWebView, _ rules: WKContentRuleList?) {
        let controller = web.configuration.userContentController
        web.configuration.websiteDataStore.proxyConfigurations = networkIsOpen ? [] : [ProxyConfiguration(socksv5Proxy: Self.deadEnd)]
        controller.removeAllContentRuleLists()
        controller.removeAllUserScripts()
        controller.addUserScript(WKUserScript(source: PageScript.card, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: PageScript.world))
        guard !networkIsOpen, let rules else { return }
        controller.add(rules)
        controller.addUserScript(WKUserScript(source: PageScript.closed, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .page))
    }

    /// "Load": the page again, with everything it asks for.
    func openNetwork() {
        guard !networkIsOpen else { return }
        networkIsOpen = true
        if let web { fence(web, nil) }
        load()
    }

    private func changed() {
        guard access(url.path, F_OK) == 0 else { onGone?(); return }
        crashes = 0
        load()
    }

    // MARK: scrolling

    private func scrollPlace() async -> CGPoint? {
        guard let web, told, let p = try? await web.callAsyncJavaScript(PageScript.place, contentWorld: PageScript.world) as? [Double], p.count == 2 else { return nil }
        return CGPoint(x: p[0], y: p[1])
    }

    private func run(_ script: String, _ arguments: [String: Any]) {
        web?.callAsyncJavaScript(script, arguments: arguments, in: nil, in: PageScript.world, completionHandler: nil)
    }

    func scroll(rows: Int) -> Bool {
        run(PageScript.by, ["y": Double(rows) * 20])
        return true
    }

    var pageRows: Int { max(4, Int((bounds.height - footRoom - 40) / 20)) }

    // MARK: CardBody

    var opensLater: Bool { true }
    var takesTyping: Bool { (window?.firstResponder as? NSView).map { v in web.map { v.isDescendant(of: $0) } ?? false } ?? false }
    var keysHint: String? { takesTyping ? Strings.escCloses : nil }

    func apply(_ style: CardStyle) {
        self.style = style
        web?.appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
    }

    /// Paused first: what is only suspended would play on by itself afterwards. Nothing in the page can start again until it
    /// is clicked or typed into (`CardWebView.wake`).
    func stopPlaying() {
        guard let web else { return }
        web.isAsleep = true
        web.pauseAllMediaPlayback { [weak web] in
            guard let web, web.isAsleep else { return }
            web.setAllMediaPlaybackSuspended(true)
        }
        web.closeAllMediaPresentations(completionHandler: nil)
    }

    func close() {
        loading?.cancel()
        loading = nil
        watcher = nil
        guard let web else { return }
        self.web = nil
        web.stopLoading()
        web.pauseAllMediaPlayback(completionHandler: nil)
        web.closeAllMediaPresentations(completionHandler: nil)
        web.navigationDelegate = nil
        web.uiDelegate = nil
        let controller = web.configuration.userContentController
        controller.removeAllScriptMessageHandlers()
        controller.removeAllUserScripts()
        controller.removeAllContentRuleLists()
        web.removeFromSuperview()
    }

    /// WebKit draws in other processes: a picture made without a screen gets its own snapshot of the page.
    func showStill(_ on: Bool) {
        isStill = on
        if !on { still.isHidden = true }
        guard on, told else { return }
        Task { [weak self] in await self?.drawStill() }
    }

    func drawStill() async {
        guard let web, let image = try? await web.takeSnapshot(configuration: nil), isStill else { return }
        still.image = image
        still.isHidden = false
    }

    override func layout() {
        super.layout()
        let page = CGRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - footRoom))
        web?.frame = page
        still.frame = page
    }

    /// What the page made no use of ends here: no beep, and nothing for the card or the program.
    override func keyDown(with _: NSEvent) {}
    override func keyUp(with _: NSEvent) {}
}

// MARK: - Steps out of the page

extension PageBody: WKNavigationDelegate, WKUIDelegate {
    /// True once, within a moment of the click.
    private func wasClicked(_ url: URL) -> Bool {
        guard let c = clicked, CACurrentMediaTime() - c.at < 1.5, c.address == url.absoluteString else { return false }
        clicked = nil
        return true
    }

    /// From `PageScript.card`: a real click or Return; the address is empty when it was on no link.
    fileprivate func click(_ address: String) {
        clicked = address.isEmpty ? nil : (address, CACurrentMediaTime())
    }

    private func take(_ step: PageStep) -> Bool {
        switch step {
        case .stay: return true
        case .nothing: break
        case let .browser(url): onBrowser?(url)
        case let .show(url):
            var file = URLComponents(url: url, resolvingAgainstBaseURL: false)
            file?.fragment = nil
            file?.query = nil
            let plain = file?.url ?? url
            // The web view goes with this body: not from inside its own question.
            DispatchQueue.main.async { [weak self] in self?.onFile?(plain, url.fragment(percentEncoded: true)) }
        }
        return false
    }

    func webView(_: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let to = action.request.url, !action.shouldPerformDownload else { return .cancel }
        let real = action.navigationType == .linkActivated && wasClicked(to)
        let step = PageStep.to(to, from: url, clicked: real, inFrame: action.targetFrame?.isMainFrame == false, network: networkIsOpen)
        // A new window: its content is no part of this card, whatever it is.
        if action.targetFrame == nil, step == .stay { return .cancel }
        return take(step) ? .allow : .cancel
    }

    func webView(_: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        response.canShowMIMEType ? .allow : .cancel
    }

    /// A file outside the page's folder: WebKit refuses it without asking. A person's click on it is still a click.
    private func followRefused() -> Bool {
        guard let c = clicked, let to = URL(string: c.address), to.isFileURL, wasClicked(to) else { return false }
        return !take(PageStep.to(to, from: url, clicked: true, inFrame: false, network: networkIsOpen))
    }

    func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError _: any Error) {
        if !followRefused(), !told { shown() }
    }

    /// Also what WebKit does when a page asks for such a file in a new window. Once more, then the text of the file.
    func webViewWebContentProcessDidTerminate(_: WKWebView) {
        if followRefused() { return }
        crashes += 1
        if crashes < 3 { load() } else { onFailure?() }
    }

    func webView(_: WKWebView, didCommit _: WKNavigation!) { web?.isHidden = false }

    func webView(_: WKWebView, didFinish _: WKNavigation!) {
        if let place { run(PageScript.put, ["x": place.x, "y": place.y]) }
        place = nil
        // A click on an anchor later moves it; the next version stays where the reader is.
        anchor = nil
        shown()
    }

    func webView(_: WKWebView, didFail _: WKNavigation!, withError _: any Error) { shown() }

    private func shown() {
        web?.isHidden = false
        if !told { told = true; onReady?() }
        if isStill { Task { [weak self] in await self?.drawStill() } }
    }

    func webView(_: WKWebView, decideMediaCapturePermissionsFor _: WKSecurityOrigin, initiatedBy _: WKFrameInfo, type _: WKMediaCaptureType) async -> WKPermissionDecision { .deny }

    @available(macOS 27.0, *)
    func webView(_: WKWebView, requestGeolocationPermissionFor _: WKSecurityOrigin, initiatedByFrame _: WKFrameInfo, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) {
        decisionHandler(.deny)
    }
    // New windows, script dialogs, file pickers: without the delegate's methods WebKit answers no.
}

/// The user content controller holds its handlers strongly: this one holds the body weakly.
@MainActor
private final class Messenger: NSObject, WKScriptMessageHandler {
    private weak var body: PageBody?
    init(_ body: PageBody) { self.body = body }
    func userContentController(_: WKUserContentController, didReceive message: WKScriptMessage) {
        if let address = message.body as? String { body?.click(address) }
    }
}

/// The web view of a page in the card.
@MainActor
final class CardWebView: WKWebView, KeyboardGuest {
    /// Media is suspended because the card is out of sight (`PageBody.stopPlaying`).
    var isAsleep = false
    private var pressed = false

    // A page's script can ask for the keyboard at any time (`focus()`); it is the terminal's until the person clicks here.
    var mayTakeKeys: Bool { pressed || window?.firstResponder === self }
    // No, rather than a refusal at the press: AppKit asks before it delivers one, and drops the click when it is refused.
    override var acceptsFirstResponder: Bool { mayTakeKeys }
    override func becomeFirstResponder() -> Bool { mayTakeKeys && super.becomeFirstResponder() }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    private func press(_ then: () -> Void) {
        wake()
        pressed = true
        window?.makeFirstResponder(self)
        then()
        pressed = false
    }
    override func mouseDown(with event: NSEvent) { press { super.mouseDown(with: event) } }
    override func rightMouseDown(with event: NSEvent) { press { super.rightMouseDown(with: event) } }
    override func keyDown(with event: NSEvent) {
        wake()
        super.keyDown(with: event)
    }

    private func wake() {
        guard isAsleep else { return }
        isAsleep = false
        setAllMediaPlaybackSuspended(false)
    }

    // l10n-scan: off (WebKit's identifiers, not UI)
    /// What a page in the card can do from its menu: copy, paste, look a word up. Windows, downloads and sharing are not its.
    private static let menuItems: Set<String> = [
        "WKMenuItemIdentifierCopy", "WKMenuItemIdentifierCopyLink", "WKMenuItemIdentifierCopyImage", "WKMenuItemIdentifierPaste",
        "WKMenuItemIdentifierLookUp", "WKMenuItemIdentifierTranslate",
    ]
    // l10n-scan: on

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        for item in menu.items where !Self.menuItems.contains(item.identifier?.rawValue ?? "") { menu.removeItem(item) }
    }
}

/// A picture that lets every click through.
@MainActor
final class PassiveImageView: NSImageView {
    override func hitTest(_: NSPoint) -> NSView? { nil }
}

// MARK: - What goes into the page

/// The rule list that closes the network for a page. Compiled once, in a folder of our own, at the first page.
@MainActor
private enum PageRules {
    private static var made: Task<WKContentRuleList?, Never>?

    static func closed() async -> WKContentRuleList? {
        if made == nil {
            made = Task {
                // l10n-scan: off (rules, not UI)
                // No alternatives inside one pattern: WebKit's compiler does not take them.
                let rules = ["^https?:", "^wss?:", "^ftp:"].map { #"{"trigger":{"url-filter":"\#($0)"},"action":{"type":"block"}}"# }.joined(separator: ",")
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-page-rules", isDirectory: true)
                return try? await WKContentRuleListStore(url: folder)?.compileContentRuleList(forIdentifier: "closed", encodedContentRuleList: "[\(rules)]")
                // l10n-scan: on
            }
        }
        let list = await made?.value
        if list == nil { made = nil }
        return list
    }
}

private enum PageScript {
    // l10n-scan: off (scripts, not UI)
    static let name = "card"
    static let place = "return card.place()", by = "card.by(y)", put = "card.put(x, y)"
    static func mimeType(_ url: URL) -> String { url.pathExtension.lowercased() == "xhtml" ? "application/xhtml+xml" : "text/html" }
    /// A world of our own: the page neither sees nor changes what runs here.
    @MainActor static let world = WKContentWorld.world(name: "zembil-card")

    /// Which link a real click or Return was on, and the card's arrows. A click made by a script is not trusted and says
    /// nothing. The arrows move the page, or the box in its middle when the page itself does not scroll.
    static let card = """
    (() => {
      const link = e => {
        for (const n of e.composedPath()) {
          if (n.localName !== 'a' && n.localName !== 'area') continue
          const h = typeof n.href === 'string' ? n.href : n.href && n.href.baseVal
          try { return h ? new URL(h, n.baseURI).href : '' } catch { return '' }
        }
        return ''
      }
      const tell = e => { if (e.isTrusted) webkit.messageHandlers.card.postMessage(link(e)) }
      addEventListener('click', tell, true)
      addEventListener('auxclick', tell, true)
      addEventListener('keydown', e => { if (e.key === 'Enter') tell(e) }, true)
      if (window !== top) return
      const box = () => {
        const page = document.scrollingElement || document.documentElement
        if (page.scrollHeight > innerHeight + 1) return page
        for (let n = document.elementFromPoint(innerWidth / 2, innerHeight / 2); n; n = n.parentElement)
          if (n.scrollHeight > n.clientHeight + 1 && /auto|scroll/.test(getComputedStyle(n).overflowY)) return n
        return page
      }
      let turn = 0
      for (const k of ['wheel', 'mousedown', 'keydown']) addEventListener(k, e => { if (e.isTrusted) turn++ }, { capture: true, passive: true })
      window.card = {
        by: y => { turn++; box().scrollBy({ top: y, behavior: 'instant' }) },
        place: () => { const b = box(); return [b.scrollLeft, b.scrollTop] },
        // Held for half a second: a field that takes the focus scrolls to itself a moment after the page has loaded, and
        // what the page adds then may make it long enough only later. The reader's own scrolling ends it.
        put: (x, y) => {
          const mine = ++turn
          let left = 10
          const step = () => {
            if (mine !== turn) return
            const b = box()
            if (Math.abs(b.scrollTop - y) > 1) b.scrollTo({ left: x, top: y, behavior: 'instant' })
            if (left-- > 0) setTimeout(step, 50)
          }
          step()
        }
      }
    })()
    """

    /// Ways to the network the rule list does not know.
    static let closed = "for (const n of ['RTCPeerConnection', 'webkitRTCPeerConnection', 'WebTransport']) delete window[n]"
    // l10n-scan: on
}
