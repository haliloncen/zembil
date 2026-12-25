import AppKit
import QuickLookUI
import UniformTypeIdentifiers

/// The system's preview of one file inside the card (`QLPreviewView`, public). It follows the file on disk through our
/// watcher: a bare QLPreviewView misses atomic replacement, which is how Claude Code writes (spike/smart-view).
@MainActor
final class QuickLookBody: NSView, CardBody {
    private(set) var preview: QLPreviewView?
    private var watcher: FileWatcher?
    private(set) var url: URL?
    /// Pictures without a screen: Quick Look draws in another process, so a capture made without one gets this instead.
    private let still = NSImageView()
    var onRefresh: (() -> Void)?
    /// The wheel was turned over a preview that another process draws. Once: the next turn says nothing new.
    var onLostWheel: (() -> Void)?
    private var turned: CGFloat = 0
    /// Whether a view stands for another process: such a view comes from ViewBridge.
    static var isRemote: (NSView) -> Bool = { Bundle(for: type(of: $0)).bundleIdentifier == "com.apple.ViewBridge" }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        still.imageScaling = .scaleProportionallyDown
        still.isHidden = true
        addSubview(still)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func apply(_ style: CardStyle) {
        preview?.appearance = NSAppearance(named: style.dark ? .darkAqua : .aqua)
    }

    func show(_ url: URL) {
        self.url = url
        // A frame of some size: an empty one makes Quick Look's own constraints complain.
        let frame = bounds.width > 40 && bounds.height > 40 ? bounds : CGRect(x: 0, y: 0, width: 480, height: 360)
        if preview == nil, let view = QLPreviewView(frame: frame, style: .normal) {
            view.shouldCloseWithWindow = false
            view.autostarts = false
            view.autoresizingMask = [.width, .height]
            addSubview(view, positioned: .below, relativeTo: still)
            preview = view
        }
        preview?.previewItem = url as NSURL
        watcher = FileWatcher(url: url) { [weak self] in
            self?.preview?.refreshPreviewItem()
            self?.onRefresh?()
        }
    }

    /// For pictures made without a screen: the file drawn by ourselves where we can.
    func showStill(_ on: Bool) {
        guard let url else { return }
        if on, let image = NSImage(contentsOf: url) {
            still.image = image
            still.frame = bounds.insetBy(dx: 14, dy: 14)
            still.isHidden = false
            preview?.isHidden = true
        } else {
            still.isHidden = true
            preview?.isHidden = false
        }
    }

    override func layout() {
        super.layout()
        preview?.frame = bounds
        if !still.isHidden { still.frame = bounds.insetBy(dx: 14, dy: 14) }
    }

    /// Quick Look draws some kinds in the process of an extension. The wheel comes to ours, QLPreviewView keeps it from the
    /// view that stands for the other process, and there is no public way to hand it on: it ends up here. A preview drawn
    /// in this process (Word, plain text) uses its wheel itself, and it never comes this far.
    override func scrollWheel(with event: NSEvent) {
        super.scrollWheel(with: event)
        guard let onLostWheel, abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) else { return }
        // A brush of the trackpad is no wish to scroll.
        turned += abs(event.scrollingDeltaY) * (event.hasPreciseScrollingDeltas ? 1 : 12)
        guard turned >= 24, isDrawnElsewhere else { return }
        self.onLostWheel = nil
        onLostWheel()
    }

    /// An icon with the file's name and size, which is what Quick Look draws here for a kind it does not know, has nothing
    /// to scroll.
    private var isDrawnElsewhere: Bool {
        func holds(_ view: NSView) -> Bool { Self.isRemote(view) || view.subviews.contains(where: holds) }
        return preview.map(holds) ?? false
    }

    /// A QLPreviewView that is not closed leaks (its header says so).
    func close() {
        watcher = nil
        preview?.close()
        preview?.removeFromSuperview()
        preview = nil
    }
}

/// A folder as a short list, newest first; the newest has a mint dot. A double click opens an entry in the card.
@MainActor
final class FolderBody: NSView, CardBody {
    static let rowHeight: CGFloat = 34
    static let limit = 12
    private(set) var entries: [FolderEntry] = []
    private(set) var total = 0
    private var style: CardStyle
    private var hover: Int?
    var onOpen: ((URL) -> Void)?
    private(set) var url: URL?
    private var watcher: FileWatcher?
    var now = Date()

    init(style: CardStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func apply(_ style: CardStyle) { self.style = style; needsDisplay = true }

    func show(_ url: URL) {
        self.url = url
        reload()
        watcher = FileWatcher(url: url) { [weak self] in self?.reload() }
    }

    private func reload() {
        guard let url else { return }
        let listed = FolderEntry.list(url, limit: Self.limit)
        entries = listed?.entries ?? []
        total = listed?.total ?? 0
        now = Date()
        needsDisplay = true
        setAccessibilityElement(true)
        setAccessibilityRole(.list)
        setAccessibilityLabel(url.lastPathComponent)
    }

    /// Height the body wants: one row per entry, one for "more", padding.
    var preferredHeight: CGFloat {
        let rows = max(1, entries.count + (total > entries.count ? 1 : 0))
        return CGFloat(rows) * Self.rowHeight + 16
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    private func row(at point: CGPoint) -> Int? {
        let i = Int((point.y - 8) / Self.rowHeight)
        return point.y >= 8 && entries.indices.contains(i) ? i : nil
    }

    override func mouseMoved(with event: NSEvent) {
        let r = row(at: convert(event.locationInWindow, from: nil))
        if r != hover { hover = r; needsDisplay = true }
    }
    override func mouseExited(with _: NSEvent) { hover = nil; needsDisplay = true }

    override func mouseDown(with event: NSEvent) {
        guard event.clickCount == 2, let url, let i = row(at: convert(event.locationInWindow, from: nil)) else { return }
        onOpen?(url.appendingPathComponent(entries[i].name))
    }

    override func draw(_: NSRect) {
        let ink = style.foreground
        let grey = style.dark ? NSColor(white: 0.56, alpha: 1) : NSColor(white: 0.45, alpha: 1)
        let nameFont = style.mono(12.5), small = NSFont.systemFont(ofSize: 12)
        if entries.isEmpty {
            let t = NSAttributedString(string: Strings.emptyFolder, attributes: [.font: small, .foregroundColor: grey])
            t.draw(at: CGPoint(x: 20, y: 8 + (Self.rowHeight - t.size().height) / 2))
            return
        }
        let newest = entries.first.map(\.modified)
        for (i, e) in entries.enumerated() {
            let r = CGRect(x: 8, y: 8 + CGFloat(i) * Self.rowHeight, width: bounds.width - 16, height: Self.rowHeight)
            if hover == i {
                NSColor(white: style.dark ? 1 : 0, alpha: style.dark ? 0.05 : 0.04).setFill()
                NSBezierPath(roundedRect: r, xRadius: 9, yRadius: 9).fill()
            }
            let symbol = e.isFolder ? "folder" : "doc"
            if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 13, weight: .regular)) {
                let t = image.tinted(grey), s = t.size
                t.draw(in: CGRect(x: r.minX + 12, y: r.midY - s.height / 2, width: s.width, height: s.height))
            }
            let timeW: CGFloat = 116, sizeW: CGFloat = 74
            let nameX = r.minX + 38, nameW = max(40, r.width - 38 - timeW - sizeW - 16)
            let name = NSAttributedString(string: e.name, attributes: [.font: nameFont, .foregroundColor: ink, .paragraphStyle: Self.truncating])
            let nh = name.size().height
            let drawn = min(name.size().width, nameW - (e.modified == newest && i == 0 ? 14 : 0))
            name.draw(with: CGRect(x: nameX, y: r.midY - nh / 2, width: drawn, height: nh), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
            if i == 0 {
                style.mint.setFill()
                NSBezierPath(ovalIn: CGRect(x: nameX + drawn + 8, y: r.midY - 3, width: 6, height: 6)).fill()
            }
            let right = NSMutableParagraphStyle()
            right.alignment = .right
            if !e.isFolder {
                let size = NSAttributedString(string: Strings.bytes(e.size), attributes: [.font: small, .foregroundColor: grey, .paragraphStyle: right])
                size.draw(in: CGRect(x: r.maxX - timeW - sizeW - 12, y: r.midY - size.size().height / 2, width: sizeW, height: size.size().height))
            }
            let time = NSAttributedString(string: Strings.ago(e.modified, now: now), attributes: [.font: small, .foregroundColor: grey, .paragraphStyle: right])
            time.draw(in: CGRect(x: r.maxX - timeW - 12, y: r.midY - time.size().height / 2, width: timeW, height: time.size().height))
        }
        if total > entries.count {
            let y = 8 + CGFloat(entries.count) * Self.rowHeight
            let t = NSAttributedString(string: Strings.more(total - entries.count), attributes: [.font: small, .foregroundColor: grey])
            t.draw(at: CGPoint(x: 8 + 38, y: y + (Self.rowHeight - t.size().height) / 2))
        }
    }

    private static let truncating: NSParagraphStyle = {
        let p = NSMutableParagraphStyle()
        p.lineBreakMode = .byTruncatingMiddle
        return p
    }()

    func close() { watcher = nil }
}

/// A web address: its host large, the rest under it. Nothing is fetched.
@MainActor
final class WebBody: NSView, CardBody {
    let url: URL
    private var style: CardStyle
    init(url: URL, style: CardStyle) {
        self.url = url
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    func apply(_ style: CardStyle) { self.style = style; needsDisplay = true }

    override func draw(_: NSRect) {
        let host = url.host(percentEncoded: false) ?? url.absoluteString
        var rest = url.path(percentEncoded: false)
        if let q = url.query(percentEncoded: false) { rest += "?" + q }
        if rest == "/" { rest = "" }
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        center.lineBreakMode = .byTruncatingMiddle
        let big = NSMutableAttributedString(string: host, attributes: [.font: NSFont.systemFont(ofSize: 24, weight: .semibold), .foregroundColor: style.foreground, .paragraphStyle: center])
        big.append(NSAttributedString(string: rest, attributes: [.font: NSFont.systemFont(ofSize: 24, weight: .medium), .foregroundColor: style.foreground.withAlphaComponent(0.5), .paragraphStyle: center]))
        let line = NSAttributedString(string: url.absoluteString, attributes: [.font: style.mono(12.5), .foregroundColor: style.foreground.withAlphaComponent(0.7), .paragraphStyle: center])
        let bh = big.size().height, lh = line.size().height
        let icon = NSImage(systemSymbolName: "globe", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 30, weight: .light))?.tinted(style.foreground.withAlphaComponent(0.55))
        let ih = icon?.size.height ?? 0
        let total = ih + 14 + bh + 8 + lh
        var y = (bounds.height - total) / 2
        if let icon { icon.draw(in: CGRect(x: (bounds.width - icon.size.width) / 2, y: y, width: icon.size.width, height: ih)); y += ih + 14 }
        big.draw(with: CGRect(x: 24, y: y, width: bounds.width - 48, height: bh), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        y += bh + 8
        line.draw(with: CGRect(x: 24, y: y, width: bounds.width - 48, height: lh), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }
}

/// A short note in place of a body: the file is gone, or cannot be read.
@MainActor
final class NoteBody: NSView, CardBody {
    var text: String { didSet { needsDisplay = true } }
    var symbol: String
    private var style: CardStyle
    init(text: String, symbol: String, style: CardStyle) {
        self.text = text
        self.symbol = symbol
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    func apply(_ style: CardStyle) { self.style = style; needsDisplay = true }
    override func draw(_: NSRect) {
        let grey = style.foreground.withAlphaComponent(0.6)
        let t = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: grey])
        let icon = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 26, weight: .light))?.tinted(grey)
        let ih = icon?.size.height ?? 0
        var y = (bounds.height - ih - 12 - t.size().height) / 2
        if let icon { icon.draw(in: CGRect(x: (bounds.width - icon.size.width) / 2, y: y, width: icon.size.width, height: ih)); y += ih + 12 }
        t.draw(at: CGPoint(x: (bounds.width - t.size().width) / 2, y: y))
    }
}
