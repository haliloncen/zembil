import AppKit

/// A view whose origin is at the top left. Never the target of a click by itself.
class FlippedView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        let view = super.hitTest(point)
        return view === self ? nil : view
    }
}

/// One tile with its terminal. The tile can move and change size on every frame; the terminal gets its new size once,
/// at the start, and the tile uncovers or covers it. So the text stays sharp, nothing is stretched, and the shell hears
/// of one new size instead of thirty.
final class PaneFrameView: NSView {
    let pane: PaneID
    private(set) var content: NSView?

    var edges: GlideRect
    /// Opacity of the text: less without the focus.
    var dim = Glide(1, response: 0.22, damping: 1, precision: 0.004)
    /// Opacity of the whole tile.
    var appear = Glide(1, response: 0.20, damping: 1, precision: 0.004)
    /// 1 while it flies above the others: its own ground and rounded corners.
    var lift = Glide(0, response: 0.16, damping: 1, precision: 0.004)
    /// It is on its way out and no longer in the tree.
    var isLeaving = false
    /// The text goes with this side of the tile.
    var glue: PaneEdge = .left

    private var insets = NSEdgeInsets()
    private var tileSize = CGSize.zero
    private(set) var contentSize = CGSize.zero
    /// The text has to travel this far down (up when negative) while the height goes from `heightAtStart` to the end.
    private var shift: CGFloat = 0
    private var heightAtStart: CGFloat = 0

    private let backing = CALayer()
    private var picture: Picture?

    /// What the terminal showed before it got its new size.
    private struct Picture {
        let clip = CALayer()
        let image = CALayer()
        var size: CGSize
        var reflows: Bool
        /// The terminal itself is gone.
        var isLast = false
        var age = 0.0
    }

    /// The new contents need a frame or two to arrive; until then the picture stands in.
    private static let pictureHold = 0.034
    private static let pictureFade = 0.09

    init(pane: PaneID, edges: GlideRect) {
        self.pane = pane
        self.edges = edges
        super.init(frame: edges.rect)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.cornerCurve = .continuous
        backing.opacity = 0
        backing.zPosition = -1
        layer?.addSublayer(backing)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// The margin around the text belongs to the pane too.
    override func mouseDown(with event: NSEvent) {
        if let content { window?.makeFirstResponder(content) }
    }

    var isLive: Bool { edges.isLive || dim.isLive || appear.isLive || lift.isLive || picture.map { !$0.isLast } == true }

    // MARK: - Content

    func adopt(_ view: NSView) {
        guard view !== content || view.superview !== self else { return }
        releaseContent()
        view.autoresizingMask = []
        view.wantsLayer = true
        if contentSize != .zero, view.frame.size != contentSize { view.setFrameSize(contentSize) }
        addSubview(view) // straight from the old parent: the surface, its shell and the scrollback stay
        content = view
    }

    func releaseContent() {
        let view = content
        content = nil
        if let view, view.superview === self { view.removeFromSuperview() }
        dropPicture()
    }

    /// Somebody took the terminal: another tab, or it was closed. Its last picture stays until the tile is gone.
    override func willRemoveSubview(_ subview: NSView) {
        super.willRemoveSubview(subview)
        guard subview === content else { return }
        takePicture(reflows: false)
        picture?.isLast = true
        content = nil
    }

    private func takePicture(reflows: Bool) {
        guard let view = content, let contents = view.layer?.contents, contentSize.width > 0, contentSize.height > 0 else { return }
        dropPicture()
        let new = Picture(size: contentSize, reflows: reflows)
        new.image.contents = contents
        new.image.contentsScale = view.layer?.contentsScale ?? 1
        new.image.contentsGravity = .topLeft
        new.image.masksToBounds = true
        new.image.opacity = Float(view.alphaValue)
        new.clip.masksToBounds = true
        new.clip.zPosition = 1
        new.clip.addSublayer(new.image)
        layer?.addSublayer(new.clip)
        picture = new
    }

    private func dropPicture() {
        picture?.clip.removeFromSuperlayer()
        picture = nil
    }

    /// Sets the size the terminal will have in a tile of `size`.
    /// - Parameters:
    ///   - live: the user is dragging: the grid follows right away, without a picture in between.
    ///   - cell: size of one character. The terminal gets whole cells only: redrawing it for a part of a cell changes
    ///     nothing that can be seen, and costs two waits for the graphics processor.
    func prepare(for size: CGSize, insets: NSEdgeInsets, live: Bool, cell: CGSize) {
        func whole(_ room: CGFloat, _ cell: CGFloat) -> CGFloat { cell > 0 && room >= cell ? ((room + 0.01) / cell).rounded(.down) * cell : max(0, room) }
        let row = cell.height
        let new = CGSize(width: whole(size.width - insets.left - insets.right, cell.width), height: whole(size.height - insets.top - insets.bottom, row))
        self.insets = insets
        tileSize = size
        heightAtStart = edges.rect.height
        shift = 0
        glue = .left
        guard new != contentSize, new.width > 1, new.height > 1 else { return }
        let old = contentSize
        if !live, old != .zero, content?.superview === self {
            shift = scroll(from: old.height, to: new.height, row: row)
            takePicture(reflows: abs(old.width - new.width) >= 1)
        }
        contentSize = new
        content?.setFrameSize(new)
    }

    /// The tile folds away or comes back; the terminal keeps its size meanwhile.
    func hold(glue: PaneEdge) {
        self.glue = glue
        shift = 0
        heightAtStart = tileSize.height
    }

    /// How far the lines will move when the terminal changes its height: it keeps the cursor in view, so lines above it go
    /// into the scrollback when the space gets short, and come back when the cursor was at the bottom and space is added.
    private func scroll(from old: CGFloat, to new: CGFloat, row: CGFloat) -> CGFloat {
        guard row > 0, let cursor = cursorBottom() else { return 0 }
        let rows = (old / row).rounded(.down) - (new / row).rounded(.down)
        if new < old { return min(max(0, ((cursor - new) / row).rounded(.up)), rows) * row }
        return cursor > (old / row).rounded(.down) * row - row * 0.5 ? rows * row : 0
    }

    /// From the top of the terminal. Every text view tells input methods where its cursor is.
    private func cursorBottom() -> CGFloat? {
        guard let view = content, let window = view.window, let client = view as? any NSTextInputClient else { return nil }
        let screen = client.firstRect(forCharacterRange: NSRange(location: NSNotFound, length: 0), actualRange: nil)
        guard screen != .zero else { return nil }
        let local = convert(window.convertFromScreen(screen), from: nil)
        return local.maxY - view.frame.minY
    }

    // MARK: - Drawing one moment

    func step(_ dt: Double) -> Bool {
        edges.step(dt)
        dim.step(dt)
        appear.step(dt)
        if lift.target > 0, remaining < 0.12 { lift.animate(to: 0, response: 0.22) } // sets down just before it arrives
        lift.step(dt)
        if let picture, !picture.isLast {
            let age = picture.age + dt
            self.picture?.age = age
            let isDone = picture.reflows ? age > Self.pictureHold + Self.pictureFade : age > Self.pictureHold && (shift <= 0 || !edges.isLive)
            if isDone { dropPicture() }
        }
        return isLive
    }

    private var distanceAtLift: CGFloat = 1
    private var remaining: CGFloat { distance / max(1, distanceAtLift) }
    private var distance: CGFloat {
        let now = edges.rect, then = edges.targetRect
        return abs(now.midX - then.midX) + abs(now.midY - then.midY)
    }

    /// Ends everything but the way of the tile.
    func settle() {
        dim.jump(to: dim.target)
        appear.jump(to: appear.target)
        lift.jump(to: 0)
        if picture?.isLast == false { dropPicture() }
    }

    func liftOff() {
        distanceAtLift = distance
        lift.animate(to: 1, response: 0.10)
    }

    /// The text waits behind the picture until its first frame in the new size. Then, in a pane that stays in its
    /// place, it is there at once: most lines are the same in both, and those must not blink. A pane in flight shows both
    /// in turn, because in a tile of another width hardly any line stays the same.
    private var textPresence: Double {
        guard let picture, !picture.isLast else { return 1 }
        if picture.age < Self.pictureHold { return 0 }
        return picture.reflows && lift.isLive ? min(1, (picture.age - Self.pictureHold) / Self.pictureFade) : 1
    }

    func apply(scale: CGFloat, style: SplitStyle) {
        guard let layer else { return }
        let tile = edges.rect.aligned(to: scale)
        if frame != tile { frame = tile }
        let lifted = CGFloat(lift.value)
        alphaValue = min(1, max(0, CGFloat(appear.value)))
        layer.cornerRadius = SplitStyle.liftedRadius * lifted
        backing.frame = bounds
        backing.backgroundColor = style.background.cgColor
        backing.opacity = Float(lifted * 0.94)
        layer.borderWidth = lifted > 0.01 ? 1 : 0
        layer.borderColor = style.line.withAlphaComponent(style.line.alphaComponent * lifted).cgColor

        // Where the text is in this moment.
        let spanned = heightAtStart - tileSize.height
        let left = abs(spanned) > 0.5 ? (tile.height - tileSize.height) / spanned : 0
        let x = insets.left + (glue == .right ? tile.width - tileSize.width : 0)
        let y = insets.top + (glue == .bottom ? tile.height - tileSize.height : 0) + shift * left
        let origin = CGPoint(x: (x * scale).rounded() / scale, y: (y * scale).rounded() / scale)
        if let content, content.superview === self {
            if content.frame.origin != origin { content.setFrameOrigin(origin) }
            let alpha = CGFloat(dim.value * textPresence)
            if content.alphaValue != alpha { content.alphaValue = alpha }
        }
        if let picture {
            let top = origin.y - ((shift * scale).rounded() / scale)
            let opacity: Double
            var height = tile.height
            if picture.isLast || picture.age < Self.pictureHold {
                opacity = 1
            } else if picture.reflows {
                let left = max(0, 1 - (picture.age - Self.pictureHold) / Self.pictureFade)
                opacity = lift.target > 0 || lift.isLive ? left : left * left
            } else {
                opacity = 1
                height = max(0, origin.y) // the lines that are on their way into the scrollback
            }
            picture.clip.frame = CGRect(x: 0, y: 0, width: tile.width, height: height)
            picture.image.frame = CGRect(x: origin.x, y: top, width: picture.size.width, height: picture.size.height)
            picture.image.opacity = Float(opacity * dim.value)
        }
    }
}

extension CGRect {
    /// Edges on whole pixels. Every edge is rounded by itself, so tiles that touch go on touching.
    func aligned(to scale: CGFloat) -> CGRect {
        func snap(_ value: CGFloat) -> CGFloat { (value * scale).rounded() / scale }
        let x = snap(minX), y = snap(minY)
        return CGRect(x: x, y: y, width: max(0, snap(maxX) - x), height: max(0, snap(maxY) - y))
    }
}
