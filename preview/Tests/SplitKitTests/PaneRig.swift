import AppKit
@testable import PanelKit
@testable import SplitKit

/// A stand-in for a terminal: lines of text, and a tracking area like the engine's view (`.inVisibleRect`, moves,
/// entries and exits, whatever lies on top). It counts the moves it gets and can set a shape of its own on each of them,
/// as a terminal that follows its program's pointer shape would.
final class TextPane: NSView {
    weak var pointer: PanePointer?
    /// Set on every move it gets; nil leaves the pointer alone (today's terminal view).
    var ownCursor: NSCursor?
    /// Asked before a move is taken: the pane's chrome may own that point.
    var isClaimed: ((CGPoint) -> Bool)?
    private(set) var moves: [CGPoint] = []
    private(set) var claimedMoves = 0
    let dark: Bool

    init(dark: Bool) {
        self.dark = dark
        super.init(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
        wantsLayer = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .inVisibleRect, .activeAlways], owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseMoved(with event: NSEvent) {
        if isClaimed?(event.locationInWindow) == true { claimedMoves += 1; return }
        moves.append(convert(event.locationInWindow, from: nil))
        if let ownCursor { pointer?.set(ownCursor, by: "content") }
    }

    override func draw(_ dirtyRect: NSRect) {
        let ink = dark ? NSColor(white: 0.86, alpha: 1) : NSColor(white: 0.16, alpha: 1)
        let faint = dark ? NSColor(white: 0.55, alpha: 1) : NSColor(white: 0.45, alpha: 1)
        let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        let lines = ["~/proje  main  ❯ swift build", "Building for debugging...", "[412/418] Compiling SplitKit PaneChrome.swift",
                     "Build complete! (3.21s)", "~/proje  main  ❯ git status", "On branch fix/v2-pane-chrome", "nothing to commit, working tree clean",
                     "~/proje  main  ❯ ▌"]
        for (index, line) in lines.enumerated() {
            let y = CGFloat(index) * 20 + 2
            guard y < bounds.height - 16 else { break }
            (line as NSString).draw(at: CGPoint(x: 0, y: y), withAttributes: [.font: font, .foregroundColor: index % 4 == 1 ? faint : ink])
        }
    }
}

/// The app's `TabHostView`: holds a tab's host at the grid's size, and lets its handles and dividers take presses in the
/// sheet's margins beyond it.
final class GridView: NSView {
    override func layout() {
        super.layout()
        subviews.forEach { $0.frame = bounds }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview else { return nil }
        let inside = convert(point, from: superview)
        for view in subviews.reversed() where !view.isHidden {
            if let hit = view.hitTest(inside) { return hit }
        }
        return nil
    }
}

/// A split as the app holds it: a sheet with the tab capsule's band above, the grid below it with the sheet's margins as
/// the host's bleed, real panes, never shown, frames stepped by hand.
///
/// `sheet: true` builds the app's own chain around it: the real `SheetView` (its terminal container with the hole, the tab
/// capsule's `ChromeView` and the resize grips' `ResizeOverlay` on top), a `GridView` as the grid, the host in it.
@MainActor final class PaneRig {
    nonisolated enum Layout: String, Sendable { case pair, stacked, trio }

    let window: CursorWindow
    let root: NSView
    let host: SplitHostView
    let pointer: PanePointer
    /// The real sheet around the grid, with `sheet: true`.
    private(set) var sheet: SheetView?
    var panes: [PaneID: NSView] = [:]
    let a = PaneID("a"), b = PaneID("b"), c = PaneID("c")
    static let size = CGSize(width: 900, height: 560)
    static let grid = CGSize(width: size.width - 36, height: size.height - 52 - 12)

    init(_ layout: Layout = .pair, dark: Bool = true, clip: PanePointer.Clip = .asReported, order: PanePointer.Order = .appKitLast,
         contents: [PaneID: NSView] = [:], sheet withSheet: Bool = false) {
        window = CursorWindow(contentRect: CGRect(origin: CGPoint(x: -30000, y: 0), size: Self.size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        root = NSView(frame: CGRect(origin: .zero, size: Self.size))
        root.wantsLayer = true
        window.contentView = root
        // The grid starts 52 pt below the sheet's top (8 + 36 + 8); 18 pt at the sides, 12 at the bottom, as PanelMetrics.
        host = SplitHostView(frame: CGRect(x: 18, y: 12, width: Self.grid.width, height: Self.grid.height))
        host.bleed = NSEdgeInsets(top: 8, left: 18, bottom: 12, right: 18)
        var style = SplitStyle()
        style.isDark = dark
        style.background = dark ? NSColor(hex: 0x171717) : NSColor(hex: 0xF7F7F5)
        host.style = style
        host.cellSize = CGSize(width: 8.5, height: 20)
        host.framesByHand = true
        host.reduceMotionOverride = false
        if withSheet {
            let grid = GridView(frame: CGRect(origin: .zero, size: Self.grid))
            let sheet = SheetView(content: grid, theme: PanelTheme(background: dark ? 0x171717 : 0xF7F7F5, isDark: dark))
            sheet.frame = root.bounds
            root.addSubview(sheet)
            grid.addSubview(host)
            host.frame = grid.bounds
            sheet.place(grid: Self.grid, shift: 0, progress: 1, cut: false, inkTop: nil)
            sheet.chrome.tabStrip.update([TabItem("zsh", id: "t0", paneCount: 2), TabItem("vim", id: "t1")], selected: 0, animated: false)
            sheet.layoutSubtreeIfNeeded()
            self.sheet = sheet
        } else {
            root.addSubview(host)
        }
        pointer = PanePointer(window, clip: clip, order: order)
        host.controls.setCursor = { [weak pointer] in pointer?.set($0, by: "controls") }
        host.controls.currentCursor = { [weak pointer] in PanePointer.cursor(named: pointer?.cursor ?? "arrow") }

        var tree = SplitTree(a)
        switch layout {
        case .pair: _ = tree.insert(b, at: .pane(a, .right))
        case .stacked: _ = tree.insert(b, at: .pane(a, .bottom))
        case .trio:
            _ = tree.insert(b, at: .pane(a, .right))
            _ = tree.insert(c, at: .pane(b, .bottom))
        }
        _ = tree.focus(a)
        for pane in tree.panes {
            let view = contents[pane] ?? TextPane(dark: dark)
            (view as? TextPane)?.pointer = pointer
            panes[pane] = view
        }
        host.show(tree, views: panes, animated: false)
        root.layoutSubtreeIfNeeded()
        host.layoutSubtreeIfNeeded()
        pointer.settle()
    }

    func text(_ pane: PaneID) -> TextPane { panes[pane] as! TextPane }

    /// The pane's tile, in the host's coordinates.
    func tile(_ pane: PaneID) -> CGRect { host.frames[pane]!.frame }

    /// A point relative to the top centre of a pane (the middle of its handle's top edge), in window coordinates.
    func at(_ pane: PaneID, _ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
        let tile = tile(pane)
        return host.convert(CGPoint(x: tile.midX + dx, y: tile.minY + dy), to: nil)
    }

    /// The middle of the open handle and of the close mark, from the top centre.
    static let handle = CGPoint(x: 0, y: 10)
    static let close = CGPoint(x: -41.5, y: 10)

    func step(_ seconds: Double) { host.advanceFrames(seconds) }

    /// The pointer moves to `to` in `steps` moves, one frame of 1/60 s apart.
    func glide(_ pane: PaneID, from: CGPoint, to: CGPoint, steps: Int, each: (Int) -> Void = { _ in }) {
        for index in 1 ... steps {
            let t = CGFloat(index) / CGFloat(steps)
            pointer.move(to: at(pane, from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t))
            step(1.0 / 60)
            each(index)
        }
    }

    /// Points inside `reach` where two answers about places can differ: just inside and just outside every edge of the
    /// rectangles, and a coarse grid for all the rest. 0.75 pt from the edge, because a divider takes a press up to half a
    /// point beyond its ends (`dividers(at:)`), where no rectangle is: a quarter would land there, above the grid's top.
    static func probes(_ rects: [CGRect], in reach: CGRect) -> [CGPoint] {
        func line(_ from: CGFloat, _ to: CGFloat, _ edges: [CGFloat]) -> [CGFloat] {
            let near = edges.flatMap { [$0 - 0.75, $0 + 0.75] }.filter { $0 > from && $0 < to }
            return Set(Array(stride(from: from + 0.25, to: to, by: 16)) + near).sorted()
        }
        let ys = line(reach.minY, reach.maxY, rects.flatMap { [$0.minY, $0.maxY] })
        return line(reach.minX, reach.maxX, rects.flatMap { [$0.minX, $0.maxX] }).flatMap { x in ys.map { CGPoint(x: x, y: $0) } }
    }

    func chrome(_ pane: PaneID) -> (handle: CGFloat, close: CGFloat) { host.controls.chromeAlpha(of: pane) }

    /// Moves the keyboard's pane as a click there would.
    func focus(_ pane: PaneID) {
        guard var tree = host.tree else { return }
        _ = tree.focus(pane)
        host.show(tree, views: [:], animated: false)
    }

    /// Every terminal stand-in asks the split before it takes a move, as the app wires its terminals.
    func wireClaims() {
        for view in panes.values {
            guard let text = view as? TextPane else { continue }
            text.isClaimed = { [weak text] point in text.map { SplitHostView.claimsPointer(over: $0, atWindowPoint: point) } ?? false }
        }
    }
}
