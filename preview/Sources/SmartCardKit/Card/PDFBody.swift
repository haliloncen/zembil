import AppKit
import PDFKit

/// A PDF in the card, drawn by PDFKit in our own process: Quick Look's controls live in another one and do not answer in a
/// panel that is never active. Pages under each other, as wide as the card; a newer file under the same name keeps the
/// page. What PDFKit cannot read goes back to Quick Look (`onUnreadable`).
@MainActor
final class PDFBody: NSView, CardBody, @MainActor PDFViewDelegate {
    let url: URL
    let pdf = CardPDFView()
    private let still = PassiveImageView()
    private var isStill = false
    private var watcher: FileWatcher?
    private var loading: Task<Void, Never>?
    /// The document is shown for the first time.
    var onReady: (() -> Void)?
    var onUnreadable: (() -> Void)?
    var onBrowser: ((URL) -> Void)?
    /// The password was right and its field is gone, and with it the keys.
    var onUnlocked: (() -> Void)?

    init(url: URL, style: CardStyle) {
        self.url = url
        super.init(frame: .zero)
        wantsLayer = true
        pdf.displayMode = .singlePageContinuous
        pdf.displaysPageBreaks = true
        pdf.autoScales = true
        pdf.acceptsDraggedFiles = false
        pdf.delegate = self
        pdf.onLink = { [weak self] in self?.follow($0) }
        addSubview(pdf)
        still.isHidden = true
        addSubview(still)
        NotificationCenter.default.addObserver(self, selector: #selector(unlocked), name: .PDFDocumentDidUnlock, object: nil)
        load()
        watcher = FileWatcher(url: url) { [weak self] in self?.load() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    // MARK: the file

    /// Nil when it is no PDF, or not a whole one.
    nonisolated static func read(_ url: URL) async -> Handover<PDFDocument>? {
        PDFDocument(url: url).flatMap { $0.isLocked || $0.pageCount > 0 ? Handover(value: $0) : nil }
    }

    private func load() {
        loading?.cancel()
        loading = Task { [weak self, url] in
            let read = await Self.read(url)
            guard !Task.isCancelled else { return }
            self?.take(read?.value)
        }
    }

    private func take(_ new: PDFDocument?) {
        guard let new else {
            // Deleted, or half written: what is open stays.
            if pdf.document == nil { onUnreadable?() }
            return
        }
        let first = pdf.document == nil, place = place
        pdf.document = new
        layoutSubtreeIfNeeded()
        pdf.layoutDocumentView()
        if let point = place.point, let page = new.page(at: min(place.page, new.pageCount - 1)) {
            pdf.go(to: PDFDestination(page: page, at: point))
        } else {
            _ = scroll(rows: -1_000_000)
        }
        if first { onReady?() }
        if isStill { drawStill() }
    }

    /// The page at the top edge and the point of it there.
    private var place: (page: Int, point: CGPoint?) {
        let corner = CGPoint(x: pdf.bounds.minX, y: pdf.isFlipped ? pdf.bounds.minY : pdf.bounds.maxY)
        guard let document = pdf.document, !document.isLocked, let page = pdf.page(for: corner, nearest: true) else { return (0, nil) }
        return (document.index(for: page), pdf.convert(corner, to: page))
    }

    @objc private func unlocked(_ note: Notification) {
        guard note.object as? PDFDocument === pdf.document else { return }
        // PDFKit takes its field away after telling.
        DispatchQueue.main.async { [weak self] in self?.onUnlocked?() }
    }

    // MARK: links

    /// Only the web's addresses lead out of a document, and those to the browser.
    private func follow(_ url: URL) {
        // l10n-scan: off (schemes, not UI)
        guard ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return }
        // l10n-scan: on
        onBrowser?(url)
    }

    // A click on a link is this view's: PDFKit does not tell of every one (macOS 27.0.1). It cannot be the PDF view's own,
    // which gives up all its gestures, the selection too, when a subclass takes `mouseDown`. So what a document asks for
    // goes through `CardPDFView.perform` and nowhere else. No selection starts on a link, as in a browser.
    // The count is the press's: the release of a slow press says 0.
    private var pressed: (link: PDFAnnotation, count: Int)?

    private func link(at point: CGPoint) -> PDFAnnotation? {
        // l10n-scan: off (the PDF's own word, not UI)
        guard let page = pdf.page(for: point, nearest: false), let note = page.annotation(at: pdf.convert(point, to: page)), note.type == "Link" else { return nil }
        // l10n-scan: on
        return note
    }

    /// The wheel, the pinch, the menu and the pointer's shape are the PDF view's over a link too.
    private static let passed: Set<NSEvent.EventType> = [.scrollWheel, .magnify, .smartMagnify, .rotate, .swipe, .gesture, .beginGesture, .endGesture, .pressure, .quickLook,
                                                         .rightMouseDown, .otherMouseDown, .mouseMoved, .mouseEntered, .mouseExited, .cursorUpdate]
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if let now = NSApp.currentEvent, Self.passed.contains(now.type) || now.modifierFlags.contains(.control) { return hit }
        guard let hit, hit.isDescendant(of: pdf), !(hit is NSControl), !(hit is NSText), link(at: pdf.convert(point, from: superview)) != nil else { return hit }
        return self
    }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        pressed = link(at: pdf.convert(event.locationInWindow, from: nil)).map { ($0, event.clickCount) }
        // As a click beside a link: ⌘A and ⌘C are the document's, a field that was typed into is done.
        window?.makeFirstResponder(pdf)
    }
    override func mouseDragged(with _: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        guard let (link, count) = pressed else { return }
        pressed = nil
        guard self.link(at: pdf.convert(event.locationInWindow, from: nil)) === link else { return }
        // A double-click opens a page in the browser once. In the document every click counts ("next", on slide after slide).
        if count > 1, link.action.map({ $0 is PDFActionURL }) ?? (link.url != nil) { return }
        pdf.follow(link)
    }

    // What PDFKit still tells by itself (VoiceOver).
    func pdfViewWillClick(onLink _: PDFView, with url: URL) { follow(url) }
    func pdfViewOpenPDF(_: PDFView, forRemoteGoToAction _: PDFActionRemoteGoTo) {}
    func pdfViewPerformPrint(_: PDFView) {}

    // MARK: CardBody

    var opensLater: Bool { true }
    /// The password field, or a field of a form in the document.
    var takesTyping: Bool { (window?.firstResponder as? NSText)?.isDescendant(of: self) ?? false }
    var keysHint: String? { takesTyping ? Strings.escCloses : nil }

    func apply(_ style: CardStyle) {
        pdf.appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
        pdf.backgroundColor = style.background
        if isStill { drawStill() }
    }

    var pageRows: Int { max(4, Int((bounds.height - 40) / 20)) }

    func scroll(rows: Int) -> Bool {
        guard let document = pdf.documentView, let scroll = document.enclosingScrollView else { return true }
        let clip = scroll.contentView, step = CGFloat(rows) * 20 / max(0.01, scroll.magnification)
        let end = max(0, document.frame.height - clip.bounds.height)
        let y = min(max(0, clip.bounds.minY + (document.isFlipped ? step : -step)), end)
        clip.scroll(to: CGPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
        if isStill { drawStill() }
        return true
    }

    /// PDFKit fills its pages a moment later and by itself: a picture made without a screen gets the pages in sight at once.
    func showStill(_ on: Bool) {
        isStill = on
        still.isHidden = !on
        if on { drawStill() }
    }

    private func drawStill() {
        guard let document = pdf.document, !document.isLocked, !bounds.isEmpty else { still.image = nil; return }
        let size = pdf.bounds.size, pages = pdf.visiblePages.map { page in
            var r = pdf.convert(page.bounds(for: pdf.displayBox), from: page)
            if pdf.isFlipped { r.origin.y = size.height - r.maxY }
            return (page, r)
        }
        still.image = NSImage(size: size, flipped: false) { [box = pdf.displayBox] _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            for (page, r) in pages {
                context.saveGState()
                context.setFillColor(.white)
                context.fill(r)
                context.translateBy(x: r.minX, y: r.minY)
                context.scaleBy(x: r.width / page.bounds(for: box).width, y: r.height / page.bounds(for: box).height)
                page.draw(with: box, to: context)
                context.restoreGState()
            }
            return true
        }
    }

    override func layout() {
        super.layout()
        pdf.frame = bounds
        still.frame = bounds
    }

    func close() {
        loading?.cancel()
        loading = nil
        watcher = nil
        pdf.delegate = nil
        pdf.document = nil
    }
}

/// PDFKit's view, for a panel that may not be the key window, and with the actions of a document kept inside it.
@MainActor
final class CardPDFView: PDFView {
    var onLink: ((URL) -> Void)?

    /// Moving about in the document; an address goes to its owner; printing, searching, other files and programs do nothing.
    override func perform(_ action: PDFAction) {
        switch action {
        case let link as PDFActionURL: if let url = link.url { onLink?(url) }
        case is PDFActionGoTo, is PDFActionResetForm: super.perform(action)
        case let named as PDFActionNamed:
            if [.nextPage, .previousPage, .firstPage, .lastPage, .goBack, .goForward].contains(named.name) { super.perform(named) }
        default: break
        }
    }

    /// A link that was clicked (`PDFBody`).
    func follow(_ link: PDFAnnotation) {
        if let action = link.action { perform(action) } else if let url = link.url { onLink?(url) } else if let place = link.destination { go(to: place) }
    }

    // PDFKit's page views do not take the first click of a window that is not key. This view does, in their place.
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        guard window?.isKeyWindow == false, let hit, let documentView, hit.isDescendant(of: documentView), !(hit is NSControl), !(hit is NSText) else { return hit }
        return self
    }

    // Then the wheel and the pinch come here too, and belong to the pages' scroll view.
    private var passing = false
    private func pass(_ event: NSEvent, _ to: (NSScrollView) -> Void, _ own: () -> Void) {
        guard !passing, window?.isKeyWindow == false, let scroll = documentView?.enclosingScrollView else { return own() }
        passing = true
        to(scroll)
        passing = false
    }
    override func scrollWheel(with event: NSEvent) { pass(event, { $0.scrollWheel(with: event) }, { super.scrollWheel(with: event) }) }
    override func magnify(with event: NSEvent) { pass(event, { $0.magnify(with: event) }, { super.magnify(with: event) }) }
}
