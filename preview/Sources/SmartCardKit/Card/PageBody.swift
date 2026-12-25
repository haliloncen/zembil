import AppKit
import Network
import PanelKit
import WebKit

/// An HTML file in the card as the page it is, drawn by WebKit in a view of our own, so its buttons, forms and films work
/// although Zembil is never active. A Markdown file too, as a page of ours made from its text (`MarkdownPage`).
///
/// The page is not trusted. It reads its own folder and nothing else, keeps nothing, and the network is closed until the
/// person asks for it (`openNetwork`); until then it runs in WebKit's Lockdown Mode, which has no WebRTC. It has no camera,
/// place, windows, downloads, file pickers or dialogs, takes the keyboard only by a click (`CardWebView`), and never leaves
/// by itself (`PageStep`). A Markdown page needs less and gets less: no scripts and Lockdown Mode also with the network
/// open, no reading of its folder, and no typing, so every key stays the card's.
@MainActor
final class PageBody: NSView, CardBody {
    enum Source { case html, markdown }

    let url: URL
    private let source: Source
    private(set) var web: CardWebView?
    private let still = PassiveImageView()
    private var isStill = false
    private var style: CardStyle
    private var watcher: FileWatcher?
    private var loading: Task<Void, Never>?
    private(set) var networkIsOpen: Bool
    /// The part of the page the link that led here named.
    private var anchor: String?
    /// Where the page was before it is loaded again, as `PageScript.card` says and reads it.
    private var place: [Double]?
    /// Shown for the first time, as `onReady` said.
    private(set) var told = false
    private var crashes = 0
    /// The WebKit process at work has taken in the file itself: it may read the folder from then on, and it runs.
    private var hasLoaded = false
    /// That process is a closed page's. The open page gets another one, with the right to the folder still to come.
    private var runsClosed = false
    /// The first of two steps (`show`): the file itself, for the right to its folder, and the text that follows it.
    private var opening: (navigation: WKNavigation?, then: String?)?
    /// The address of the link under the last real click or Return, and when.
    private var clicked: (address: String, at: TimeInterval)?
    /// Markdown: the files its pictures come from, and what the page there was made with.
    private let shelf = PictureShelf()
    private var drawn: (css: String, encoding: TextFile.Encoding)?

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
    /// A Markdown file by its name, and no text.
    var onNoText: (() -> Void)?
    /// A script of the page never ends: its next version needs a web view, and a process, of its own.
    var onStuck: (() -> Void)?

    /// Where a closed page's connections go: a port of this Mac nobody listens on. WebKit connects to the host of a link a
    /// script "clicks" before it asks whether the page may follow it, and no block list stops that; a proxy does, the
    /// look-up of the host's name included.
    static var deadEnd = NWEndpoint.hostPort(host: "127.0.0.1", port: 9)

    /// How long an empty or broken Markdown file is held for one that is being written.
    static var unfinished: Duration = .milliseconds(400)

    /// Free at the foot while the card's note is there, so that it covers nothing of the page.
    var footRoom: CGFloat = 0 { didSet { if footRoom != oldValue { needsLayout = true } } }

    init(url: URL, as source: Source = .html, anchor: String? = nil, networkIsOpen: Bool = false, style: CardStyle) {
        // Read access is to the page's own folder: of a link to a file elsewhere, that file's.
        let isLink = (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink ?? false
        self.url = isLink ? url.resolvingSymlinksInPath() : url
        self.source = source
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

    /// What the file's text says about the internet is worked out off the main thread. A closed page does not wait for it:
    /// only its note needs the answer.
    private func load() {
        loading?.cancel()
        if source == .markdown { return draw() }
        loading = Task { [weak self, url, networkIsOpen] in
            async let refers = networkIsOpen ? nil : Self.ask(url, PageSource.refersToInternet)
            async let fixed = networkIsOpen ? Self.ask(url, PageSource.withSchemes) : nil
            let rules = await PageRules.closed()
            let text = await fixed
            let place = await self?.scrollPlace()
            guard !Task.isCancelled, self?.show(text, rules, place) == true else { return }
            let internet = await refers
            if !Task.isCancelled { self?.onInternet?(internet ?? false) }
        }
    }

    /// `fixed`: the text with `https:` in front of its `//host/x`, which means this Mac in a page read from a file. The
    /// address stays the file's. WebKit gives a process the right to the folder only with the file itself, so that goes
    /// first where it has not been yet, without its scripts (`decidePolicyFor`): they run once.
    private func show(_ fixed: String?, _ rules: WKContentRuleList?, _ place: Place?) -> Bool {
        if place == .stuck { onStuck?(); return false }
        // Not from a version that is still coming in: its place is not the reader's.
        if self.place == nil, told, case let .at(place) = place { self.place = place }
        guard let web = web ?? makeWeb(rules) else { onFailure?(); return false }
        opening = nil
        if let fixed, hasLoaded, !runsClosed {
            simulate(fixed, web)
        } else {
            let navigation = web.loadFileURL(address, allowingReadAccessTo: url.deletingLastPathComponent())
            if let fixed { opening = (navigation, fixed) }
        }
        return true
    }

    private func simulate(_ text: String, _ web: WKWebView) {
        let response = URLResponse(url: address, mimeType: PageScript.mimeType(url), expectedContentLength: text.utf8.count, textEncodingName: "utf-8")
        web.loadSimulatedRequest(URLRequest(url: address), response: response, responseData: Data(text.utf8))
    }

    /// Markdown: read and drawn off the main thread.
    private func draw() {
        loading = Task { [weak self, url, networkIsOpen, before = drawn?.encoding] in
            async let first = MarkdownPage.attempt(url, online: networkIsOpen)
            let rules = await PageRules.closed()
            var page = await first
            // Half written: empty, cut inside a letter, or gone for a moment. The next change comes at once and cancels
            // this; when none does, the file is what it is.
            if let before, (try? page.get()).map({ $0.body.isEmpty || $0.encoding != before }) ?? true {
                try? await Task.sleep(for: Self.unfinished)
                guard !Task.isCancelled else { return }
                page = await MarkdownPage.attempt(url, online: networkIsOpen)
            }
            let place = await self?.scrollPlace()
            guard !Task.isCancelled else { return }
            self?.show(page, rules, place)
        }
    }

    private func show(_ made: Result<MarkdownPage, TextFile.Problem>, _ rules: WKContentRuleList?, _ place: Place?) {
        guard case let .success(page) = made else {
            // Gone: what was read stays (`onGone`). Too long now, or not to be read: the code view knows what to say.
            if made == .failure(.binary) { onNoText?() } else if made != .failure(.missing) || !told { onFailure?() }
            return
        }
        shelf.files = page.pictures
        // Into the page that is there: nothing blinks, what is selected stays, and so does the reader's place.
        if hasLoaded, drawn != nil, runsClosed == !networkIsOpen {
            run(PageScript.draw, ["html": page.body])
            drawn?.encoding = page.encoding
        } else {
            if self.place == nil, told, case let .at(place) = place { self.place = place }
            guard let web = web ?? makeWeb(rules) else { onFailure?(); return }
            let css = MarkdownPage.css(style)
            drawn = (css, page.encoding)
            simulate(MarkdownPage.whole(page.body, title: url.lastPathComponent, css: css, online: networkIsOpen), web)
        }
        onInternet?(page.refersToInternet && !networkIsOpen)
    }

    /// Another theme, or one that came while the page was on its way.
    private func paint() {
        guard source == .markdown, let web else { return }
        web.underPageBackgroundColor = style.background
        let css = MarkdownPage.css(style)
        guard hasLoaded, let drawn, drawn.css != css else { return }
        self.drawn?.css = css
        run(PageScript.paint, ["css": css])
    }

    private nonisolated static func ask<Answer>(_ url: URL, _ question: @Sendable (String) -> Answer?) async -> Answer? {
        (try? TextFile.read(url, limit: 64 << 20).file.text).flatMap(question)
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
        // Said before the first page: WebKit would start a process that it then has to change.
        c.defaultWebpagePreferences.isLockdownModeEnabled = isLockedDown(networkIsOpen)
        c.websiteDataStore = .nonPersistent()
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.preferences.isElementFullscreenEnabled = false
        c.mediaTypesRequiringUserActionForPlayback = .all
        c.allowsAirPlayForMediaPlayback = false
        if source == .markdown { c.setURLSchemeHandler(shelf, forURLScheme: PictureShelf.scheme) }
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
        paint()
        needsLayout = true
        return web
    }

    /// WebRTC goes past the rule list and the dead end. A script of ours can take it out of a page, but not out of the window
    /// a new frame has before its content comes; WebKit has no other public switch for it. Open: as the Mac's owner has it.
    private func isLockedDown(_ open: Bool) -> Bool { !open || source == .markdown || WKWebpagePreferences().isLockdownModeEnabled }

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

    private enum Place: Equatable { case at([Double]), unknown, stuck }

    /// How long a page may take to say where it is, before it counts as stuck.
    private static let patience: Duration = .seconds(2)

    private func scrollPlace() async -> Place {
        guard let web, hasLoaded else { return .unknown }
        return await withCheckedContinuation { continuation in
            let answer = Once(continuation)
            web.callAsyncJavaScript(PageScript.place, arguments: ["ours": source == .markdown], in: nil, in: PageScript.world) { result in
                answer(((try? result.get()) as? [Double]).map { .at($0) } ?? .unknown)
            }
            Task {
                try? await Task.sleep(for: Self.patience)
                answer(.stuck)
            }
        }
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
    var takesTyping: Bool { source == .html && (window?.firstResponder as? NSView).map { v in web.map { v.isDescendant(of: $0) } ?? false } ?? false }
    var keysHint: String? { takesTyping ? Strings.escCloses : nil }

    func apply(_ style: CardStyle) {
        self.style = style
        web?.appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
        paint()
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

    /// From `PageScript.card`: a real click or Return; the address is empty when it was on no link. A page leaves `|`, `{`
    /// or `[` in it as they are; Foundation, which spells the address WebKit asks about, writes them in percent.
    fileprivate func click(_ address: String) {
        let url = URL(dataRepresentation: Data(address.utf8), relativeTo: nil)
        clicked = address.isEmpty ? nil : (url?.absoluteString ?? address, CACurrentMediaTime())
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

    func webView(_: WKWebView, decidePolicyFor action: WKNavigationAction, preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
        if opening?.then != nil || source == .markdown { preferences.allowsContentJavaScript = false }
        preferences.isLockdownModeEnabled = isLockedDown(networkIsOpen)
        return (policy(action), preferences)
    }

    private func policy(_ action: WKNavigationAction) -> WKNavigationActionPolicy {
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

    /// The first step's, whose end nobody waits for.
    private func isOpening(_ navigation: WKNavigation?) -> Bool { opening != nil && opening?.navigation === navigation }

    func webView(_: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError _: any Error) {
        if isOpening(navigation) { opening = nil }
        if !followRefused(), !told { shown() }
    }

    /// Also what WebKit does when a page asks for such a file in a new window. Once more, then the text of the file.
    func webViewWebContentProcessDidTerminate(_: WKWebView) {
        hasLoaded = false
        if followRefused() { return }
        crashes += 1
        if crashes < 3 { load() } else { onFailure?() }
    }

    func webView(_ web: WKWebView, didCommit navigation: WKNavigation!) {
        hasLoaded = true
        runsClosed = !networkIsOpen
        paint()
        guard isOpening(navigation), let text = opening?.then else {
            // Not when all is loaded: a picture on a slow server would keep the reader at the top until then.
            if let place { run(PageScript.put, ["place": place]) }
            place = nil
            web.isHidden = false
            return
        }
        opening?.then = nil
        simulate(text, web)
    }

    func webView(_: WKWebView, didFinish navigation: WKNavigation!) {
        if isOpening(navigation) { return }
        // A click on an anchor later moves it; the next version stays where the reader is.
        anchor = nil
        shown()
    }

    func webView(_: WKWebView, didFail navigation: WKNavigation!, withError _: any Error) {
        if !isOpening(navigation) { shown() }
    }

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

/// Answers a waiting task with the first of what comes.
@MainActor
private final class Once<Value: Sendable> {
    private var waiting: CheckedContinuation<Value, Never>?
    init(_ continuation: CheckedContinuation<Value, Never>) { waiting = continuation }
    func callAsFunction(_ value: Value) {
        waiting?.resume(returning: value)
        waiting = nil
    }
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
    static let place = "return card.place(ours)", by = "card.by(y)", put = "card.put(...place)"
    static let draw = "card.draw(html)", paint = "card.paint(css)"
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
      // Counts what moves the page: whoever holds a place lets go when it has gone on.
      let turn = 0
      for (const k of ['wheel', 'mousedown', 'keydown']) addEventListener(k, e => { if (e.isTrusted) turn++ }, { capture: true, passive: true })
      const ready = new Promise(go => { if (document.readyState === 'loading') addEventListener('DOMContentLoaded', go); else go() })
      const topOf = n => n.getBoundingClientRect().top
      const move = y => scrollBy({ top: y, behavior: 'instant' })

      // Ours (Markdown): the blocks of the text, those inside a list or a table one by one.
      const holds = n => n.querySelector(':scope>:is(ul,ol,li,p,pre,h1,h2,h3,h4,h5,h6,blockquote,div,table,tbody,tr,section)')
      const blocks = n => n.nodeType !== 1 ? [] : holds(n) ? [...n.children].flatMap(blocks) : [n]
      const text = () => document.querySelector('main')
      const inSight = () => {
        const seen = []
        const look = n => {
          for (const c of n.children) {
            if (seen.length > 40 || c.getBoundingClientRect().bottom <= 1) continue
            if (holds(c)) look(c); else seen.push(c)
          }
        }
        look(text())
        return seen
      }

      // The folded sections, and whether the writer has them open: the others are as the reader left them.
      const folds = n => [...n.querySelectorAll('details')], title = d => d.querySelector('summary')?.textContent
      let written = []
      ready.then(() => { written = folds(document).map(d => d.open) })
      const turned = () => folds(document).flatMap((d, i) => d.open === written[i] ? [] : [i])
      const unfold = page => {
        const old = folds(document), now = folds(page), mine = turned()
        written = now.map(d => d.open)
        for (const i of mine) {
          const same = all => all.filter(d => title(d) === title(old[i]))
          const d = same(now)[same(old).indexOf(old[i])] || (old.length === now.length && now[i])
          if (d) d.open = old[i].open
        }
      }

      // One range for every question: WebKit keeps a range up to date, for as long as it lives, with each node that goes.
      const range = document.createRange(), lay = r => r.selectNode(document.documentElement)
      // Where a character of a block stands.
      const line = (n, k) => {
        const words = document.createTreeWalker(n, NodeFilter.SHOW_TEXT)
        for (let t; (t = words.nextNode()); k = Math.max(0, k - t.length)) {
          // A space at which a line breaks stands nowhere.
          for (; k < t.length; k++) {
            range.setStart(t, k)
            range.setEnd(t, k + 1)
            const box = range.getBoundingClientRect()
            if (box.height) return box.top
          }
        }
        return topOf(n)
      }
      // Which character of the block is the first in sight.
      const first = n => {
        const box = n.getBoundingClientRect(), caret = box.top < 0 && document.caretRangeFromPoint(Math.max(box.left, 0) + 20, 1)
        if (!caret || !n.contains(caret.startContainer)) return -1
        range.setStart(n, 0)
        range.setEnd(caret.startContainer, caret.startOffset)
        lay(caret)
        return range.toString().length
      }
      // The first line in sight that the next version still has, as two questions: where it stands, and where it will.
      const keep = (gone, come) => {
        const old = gone.flatMap(blocks), now = come.flatMap(blocks), seen = inSight()
        let i = old.indexOf(seen[0])
        if (i >= 0) {
          // The words of what goes and of what comes, a mark between the blocks. From the reader's line on, a piece of the
          // first that is once in the second is the same place. One that is there more often could be any of them.
          const sheet = all => {
            const at = []
            let words = '\\0'
            for (const n of all) { at.push(words.length); words += n.textContent + '\\0' }
            return { at, words }
          }
          const a = sheet(old), b = sheet(now)
          let q = a.at[i] + first(seen[0])
          for (let steps = 40; steps > 0 && q < a.words.length - 1; steps--) {
            const isStart = a.words[q] === '\\0'
            if (isStart && q >= a.at[i]) i++
            for (const piece of [a.words.slice(q, q + 60), a.words.slice(q, a.words.indexOf('\\0', q + 1) + 1)]) {
              const j = piece.length > (isStart ? 2 : 12) ? b.words.indexOf(piece) : -1
              if (j < 0 || b.words.indexOf(piece, j + 1) >= 0) continue
              const m = b.at.findLastIndex(start => start - 1 <= j), was = old[i], is = now[m], k = q - a.at[i]
              const pair = isStart ? [() => topOf(was), () => topOf(is)] : [() => line(was, k), () => line(is, j - b.at[m])]
              return pair[0]() < innerHeight && pair
            }
            const next = a.words.slice(q + 1, q + 41).search(/[\\0\\n]/)
            q += next < 0 ? 40 : a.words[q + 1 + next] === '\\n' ? next + 2 : next + 1
          }
        }
        const stays = seen.find(n => !old.includes(n) && topOf(n) < innerHeight)
        return stays && [() => topOf(stays), () => topOf(stays)]
      }

      let wish = null, owed = 0, owedAt = 0
      window.card = {
        by: y => { turn++; box().scrollBy({ top: y, behavior: 'instant' }) },
        // Of a page of ours also which block is the first in sight, where it stands, and which sections the reader turned.
        place: ours => {
          if (wish && wish.turn === turn) return wish.place
          const b = box(), n = ours && scrollY > 0 && inSight()[0]
          return [b.scrollLeft, b.scrollTop, ...ours ? [n ? blocks(text()).indexOf(n) : -1, n ? topOf(n) : 0, ...turned()] : []]
        },
        // As soon as the text is there, and until its last picture is and half a second more: a field that takes the focus
        // scrolls to itself a moment after the page has loaded, and what comes late may make it long enough only then. The
        // reader's own scrolling ends it.
        put: (x, y, block = -1, was = 0, ...open) => {
          const mine = ++turn
          wish = { turn, place: [x, y, block, was, ...open] }
          let n, left = 10
          const hold = () => {
            if (mine !== turn) return
            const b = box(), off = n ? topOf(n) - was : y - b.scrollTop
            if (Math.abs(off) > 1) n ? move(off) : b.scrollTo({ left: x, top: y, behavior: 'instant' })
            if (document.readyState !== 'complete') left = 10
            if (left-- > 0) setTimeout(hold, 50); else wish = null
          }
          ready.then(() => {
            for (const d of folds(document).filter((_, i) => open.includes(i))) d.open = !d.open
            if (block >= 0) n = blocks(text())[block]
            hold()
          })
        },
        // The next version of the text. What did not change stays as it is, by its blocks from both ends, also inside a list
        // or a table that is one long block; the reader's line keeps its place (`keep`).
        draw: html => ready.then(() => {
          const page = document.createElement('template')
          page.innerHTML = html
          unfold(page.content)
          let to, gone = [text()], come = [page.content], rest
          for (;;) {
            const inner = gone[0], old = [...inner.childNodes], now = [...come[0].childNodes], least = Math.min(old.length, now.length)
            let a = 0, b = 0
            while (a < least && old[a].isEqualNode(now[a])) a++
            while (b < least - a && old[old.length - 1 - b].isEqualNode(now[now.length - 1 - b])) b++
            const out = old.slice(a, old.length - b)
            // For each item that goes WebKit numbers those after it anew, bullets too: minutes in a list of thousands. Such a
            // list goes as a whole.
            if (to && out.length * (old.length - a) > 1e6) break
            to = inner
            gone = out
            come = now.slice(a, now.length - b)
            rest = old[old.length - b] || null
            if (gone.length !== 1 || come.length !== 1 || gone[0].nodeType !== 1 || !holds(gone[0]) || !gone[0].cloneNode().isEqualNode(come[0].cloneNode())) break
          }
          if (!gone.length && !come.length) return
          const kept = scrollY > 0 && keep(gone, come), was = kept && kept[0]()
          lay(range)
          // Not both of us: WebKit's own hold on the text goes by what is still the same element.
          const root = document.documentElement
          root.style.overflowAnchor = 'none'
          for (const n of gone) n.remove()
          for (const n of come) to.insertBefore(n, rest)
          if (kept) {
            // The page moves by whole points only. What is left over is made good with the next version.
            const wanted = was - (turn === owedAt ? owed : 0)
            move(Math.round(kept[1]() - wanted))
            const off = kept[1]() - wanted
            owed = Math.abs(off) < 1 ? off : 0
            owedAt = ++turn
          }
          root.style.overflowAnchor = ''
        }),
        paint: css => ready.then(() => { document.querySelector('style').textContent = css })
      }
    })()
    """

    /// Ways to the network the rule list does not know.
    static let closed = "for (const n of ['RTCPeerConnection', 'webkitRTCPeerConnection', 'WebTransport']) delete window[n]"
    // l10n-scan: on
}
