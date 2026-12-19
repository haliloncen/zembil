import AppKit
import QuartzCore
import ToolKit
import ToolMarks

/// Everything drawn on a display without a notch, in stage coordinates: black like the housing around the mascot, flowing
/// into dark glass to the right. While it moves, what it contains is placed for every frame from the shape alone, so a
/// movement can turn round at any moment and no word is ever cut by the edge.
@MainActor
final class CapsuleView: FlippedView {
    /// The content of a card; the presenter fills it. Its size is the card's.
    let card = FlippedView(frame: .zero)
    /// The mascot lives in here; x = 0 is the capsule's left end.
    let mascotHost = FlippedView(frame: .zero)
    var onRest: (() -> Void)?

    private let clip = FlippedView(frame: .zero)
    private let outline = CAShapeLayer()
    private let glass = NSGlassEffectView()
    private let ink: CapsuleInk
    let mark = GlyphView(size: CapsuleFit.mark)
    private var lines: [CapsuleLine] = []
    private var motion: CapsuleMotion
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    static var slowness = 1.0
    struct Options { var contrast, transparency, motion: Bool? }
    static var options = Options()
    static var reduceMotion: Bool { options.motion ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private var content = CapsuleContent()
    private var fit = CapsuleFit()
    /// Somebody can see it: the mark may turn.
    private(set) var isLive = false

    init(shape: CapsuleShape) {
        motion = CapsuleMotion(shape)
        ink = CapsuleInk()
        super.init(frame: CGRect(origin: .zero, size: IslandRootView.stageSize))
        clip.layer?.masksToBounds = true
        glass.style = .regular
        glass.autoresizingMask = [.width, .height]
        glass.contentView = ink
        clip.addSubview(glass)
        for v in [mascotHost, card] { clip.addSubview(v) }
        mascotHost.frame.size = IslandRootView.stageSize
        clip.layer?.addSublayer(ink.rim)
        ink.rim.zPosition = 10
        addSubview(clip)
        matchSettings()
        place()
    }

    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? {
        // Only a card has anything to press.
        motion.goal.openness > 0.5 ? super.hitTest(point) : nil
    }

    /// Increase Contrast and Reduce Transparency.
    func matchSettings() {
        let w = NSWorkspace.shared
        ink.contrast = Self.options.contrast ?? w.accessibilityDisplayShouldIncreaseContrast
        ink.solid = Self.options.transparency ?? w.accessibilityDisplayShouldReduceTransparency || ink.contrast
        glass.tintColor = NSColor(srgbRed: 24 / 255, green: 24 / 255, blue: 26 / 255, alpha: ink.solid ? 1 : 0.6)
        // Switched on or off while something is on show: the words and the rim follow at once.
        for line in lines { line.paint(strong: ink.contrast) }
        place()
    }

    // MARK: what it shows

    var shape: CapsuleShape { motion.shape }
    var isMoving: Bool { link != nil }

    /// Goes to `goal`, saying `content`. Without `animate` it is there at once; with Reduce Motion it fades out as it is
    /// and fades in changed.
    func show(_ new: CapsuleContent, _ newFit: CapsuleFit, goal: CapsuleShape, now: Double, animate: Bool) {
        if !animate {
            change = nil
            dim = 1
        } else if Self.reduceMotion, fades(to: Change(content: new, fit: newFit, goal: goal, now: now)) {
            return
        }
        let moves = animate && !Self.reduceMotion
        let old = content
        content = new
        // Only a new value or another width: the same line goes on.
        if let line = lines.last, !line.isLeaving, line.says(newFit, new) {
            line.update(newFit)
        } else {
            lines.last?.leave(moves)
            if !newFit.isCompact || newFit.hasValue {
                let line = CapsuleLine(newFit, new, ink: ink.contrast)
                line.arrive(moves)
                clip.addSubview(line, positioned: .below, relativeTo: card)
                lines.append(line)
            }
        }
        fit = newFit
        // With Reduce Motion a change that reaches here happens in place (`fades`): the capsule does not fade, so the mark
        // changes as `MarkLayer` does it then, by a cross-fade. After a fade of the whole capsule `animate` is false.
        if new.state != old.state || new.progress == nil || old.progress == nil { setMark(animated: animate && old.state != .idle) } else { mark.setProgress(new.progress ?? 0) }
        ink.show(new, was: old, width: newFit.width, animate: moves)
        refresh(now: now)
        if moves { motion.go(to: goal) } else { motion.jump(to: goal) }
        place()
        if moves && (motion.isMoving || lines.contains(where: \.isFading)) || dim < 1 { run() } else { rest() }
    }

    // MARK: Reduce Motion

    /// With Reduce Motion the whole capsule fades out as it is, changes while nobody can see it and fades in: no word is
    /// cut by a shape that jumped, and the old shape never shows through the new one.
    private struct Change {
        var content: CapsuleContent, fit: CapsuleFit, goal: CapsuleShape
        /// The caller's clock when it was asked for, and the moment on the media clock.
        var now: Double, asked = CACurrentMediaTime()
    }
    private var change: Change?
    /// How much of the capsule shows during such a fade.
    private var dim: CGFloat = 1
    static let fadeOut = 0.1, fadeIn = 0.15

    /// True: the change waits until the capsule has faded out. Only a new value, on the same words and shape, changes in place.
    private func fades(to new: Change) -> Bool {
        let same = lines.last.map { !$0.isLeaving && $0.says(new.fit, new.content) } ?? (new.fit.isCompact && !new.fit.hasValue)
        guard new.goal != motion.goal || new.content.state != content.state || !same else {
            // A fade that was on its way out turns back.
            change = nil
            return false
        }
        change = new
        if motion.shape.alpha * dim < 0.01 { makeChange() } else { run() }
        return true
    }

    private func makeChange() {
        guard let c = change else { return }
        show(c.content, c.fit, goal: c.goal, now: c.now + max(0, CACurrentMediaTime() - c.asked), animate: false)
        guard c.goal.alpha > 0 else { return }
        dim = 0
        place()
        run()
    }

    /// The running time, when it is on show.
    var showsTime: Bool {
        guard case .running = content.value, let line = lines.last, !line.isLeaving else { return false }
        return line.fit.hasValue
    }

    /// Sets the time on show. True: it has outgrown the width it was laid out for ("59:59" → "1 sa", "9 sa 59 dk" →
    /// "10 sa"), and the capsule needs a new fit to make room for it.
    @discardableResult
    func refresh(now: Double) -> Bool {
        guard let line = lines.last, !line.isLeaving else { return false }
        line.setValue(content.value.text(now: now))
        return line.fit.hasValue && content.value.widest(now: now) != line.fit.valueRoom
    }

    func setLive(_ on: Bool) {
        guard on != isLive else { return }
        isLive = on
        setMark(animated: false)
    }

    /// Out of sight the mark leaves the window, and its clock stops with that. A new sign pops by itself (`MarkLayer`):
    /// the capsule adds no spring of its own. Coming back, or from idle, it shows the present state without a change.
    private func setMark(animated: Bool) {
        guard fit.hasMark, content.state != .idle, isLive else { mark.removeFromSuperview(); return }
        if mark.superview == nil { clip.addSubview(mark, positioned: .below, relativeTo: card) }
        let item = NotchItem(tab: "", name: "", state: content.state, text: "", progress: content.progress, seq: 0)
        mark.set(GlyphKind(item), animated: animated)
    }

    // MARK: motion

    private func run() {
        guard link == nil else { return }
        let l = displayLink(target: self, selector: #selector(tick(_:)))
        last = CACurrentMediaTime()
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        let dt = min(0.05, max(0, l.targetTimestamp - last)) / Self.slowness
        last = l.targetTimestamp
        advance(dt)
    }

    /// One frame of every movement; `dt` in seconds.
    func advance(_ dt: Double) {
        if change != nil {
            dim = max(0, dim - dt / Self.fadeOut)
            if dim == 0 { return makeChange() }
        } else if dim < 1 {
            dim = min(1, dim + dt / Self.fadeIn)
        }
        motion.step(dt)
        lines.forEach { $0.step(dt) }
        place()
        if !motion.isMoving, !lines.contains(where: \.isFading), change == nil, dim == 1 { rest() }
    }

    private func rest() {
        link?.invalidate()
        link = nil
        lines.removeAll { line in
            if line.isLeaving { line.removeFromSuperview() }
            return line.isLeaving
        }
        onRest?()
    }

    func stop() {
        link?.invalidate()
        link = nil
        setLive(false)
    }

    private func place() {
        let s = motion.shape, w = s.width, h = s.height
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        alphaValue = s.alpha * CapsuleShape.smooth(dim)
        clip.frame = CGRect(x: bounds.midX - w / 2, y: s.top, width: w, height: h)
        let plain = s.isPlain, corner = plain ? s.corner : CapsuleShape.cardRadius
        let path = s.path()
        if plain {
            clip.layer?.mask = nil
            clip.layer?.cornerRadius = corner
        } else {
            outline.frame = clip.bounds
            outline.path = path
            clip.layer?.mask = outline
            clip.layer?.cornerRadius = 0
        }
        glass.cornerRadius = corner
        let left = (w - s.head) / 2, open = s.openness
        ink.place(s, path: path, fit: fit)
        mascotHost.frame.origin = CGPoint(x: left, y: 0)
        mark.frame.origin = CGPoint(x: left + (fit.markX > fit.width / 2 ? s.head - (fit.width - fit.markX) : fit.markX), y: (fit.height - CapsuleFit.mark) / 2)
        for line in lines { line.place(x: left, width: s.head, openness: open) }
        let c = card.frame.size
        card.frame.origin = CGPoint(x: (w - c.width) / 2, y: s.shoulder - s.top)
        // The last part of the way brings the words, once no edge can cut them.
        card.alphaValue = c.width > 0 ? CapsuleShape.smooth((open - 0.7) / 0.28) * CapsuleShape.smooth((w - c.width + 36) / 34) : 0
        card.isHidden = card.alphaValue == 0
        CATransaction.commit()
        // The clip moved, and with it the mark, often without a change of the mark's own frame (it opens the line when
        // there is no mascot): a ring that stands goes back on whole pixels.
        mark.realign()
    }

    /// Every line, the one on its way out first: its words, how much of them can be seen, the folder's brightness. Tests.
    var linesForTesting: [(lead: String, value: String, valueRoom: CGFloat, alpha: CGFloat, color: CGFloat)] { lines.map(\.wordsForTesting) }
    var toolsForTesting: [(mark: ToolMark?, frame: CGRect?, lead: CGRect, value: CGRect, ink: CGFloat)] { lines.map(\.toolForTesting) }
    var rimTopForTesting: CGFloat { ink.rimTopForTesting }

    /// Takes out what a card held, once it is gone; the next card starts empty.
    func emptyCard() {
        card.subviews.forEach { $0.removeFromSuperview() }
        card.frame.size = .zero
        place()
    }

    /// Pictures without a window on screen (`CapsuleSheet`): the window server draws the glass, so a flat layer of its tint
    /// stands in for it.
    func standInForGlass() {
        guard glass.superview != nil else { return }
        let tint = glass.tintColor
        glass.contentView = nil
        ink.frame = glass.frame
        ink.autoresizingMask = [.width, .height]
        ink.removeFromSuperview()
        clip.replaceSubview(glass, with: ink)
        ink.layer?.backgroundColor = tint?.cgColor
        ink.standIn()
    }
}

/// One wording of the capsule: what runs, the folder, the count and the value.
private final class CapsuleLine: FlippedView {
    private(set) var fit: CapsuleFit
    private let state: NotchState
    private let lead: NSTextField, sub: NSTextField, value: NSTextField, more: NSTextField
    private let chip = CALayer()
    /// Increase Contrast: every word nearly white.
    private var strong: Bool
    /// The tool's mark before the words.
    private let tool = ToolMarkView(side: CapsuleFit.tool)
    private var fade: CGFloat = 1
    private var wait: Double = 0
    private(set) var isLeaving = false
    /// The width it was laid out for when it began to leave: it fades where it is.
    private var held: CGFloat?
    /// Width of the value on show; less than its place while the clock has made room for the next text.
    private var shown: CGFloat?

    init(_ fit: CapsuleFit, _ c: CapsuleContent, ink strong: Bool) {
        self.fit = fit
        self.strong = strong
        state = c.state
        func label(_ s: String, _ style: CapsuleText.Style) -> NSTextField { makeLabel(attr(s, CapsuleText.font(style), .white)) }
        lead = label(fit.lead, .lead)
        sub = label(fit.sub, .sub)
        value = label("0", .value)
        more = label(fit.more, .more)
        super.init(frame: CGRect(x: 0, y: 0, width: fit.width, height: fit.height))
        paint(strong: strong)
        chip.cornerRadius = 7
        chip.isHidden = fit.more.isEmpty
        layer?.addSublayer(chip)
        value.isHidden = !fit.hasValue
        for v in [lead, sub, value, more] where !v.stringValue.isEmpty { addSubview(v) }
        if fit.toolX != nil, let mark = c.mark {
            tool.show(mark, ink: Self.toolInk(strong: strong))
            addSubview(tool)
        }
        update(fit)
    }

    required init?(coder: NSCoder) { fatalError() }

    func says(_ f: CapsuleFit, _ c: CapsuleContent) -> Bool {
        c.state == state && f.lead == fit.lead && f.sub == fit.sub && f.more == fit.more && f.isCompact == fit.isCompact && f.hasValue == fit.hasValue
            && f.toolX == fit.toolX && (f.toolX == nil ? nil : c.mark) == tool.mark.mark
    }

    func update(_ f: CapsuleFit) {
        fit = f
        // A label draws its text 2 pt inside its frame.
        func put(_ l: NSTextField, x: CGFloat, width: CGFloat, style: CapsuleText.Style) {
            let h = ceil(l.intrinsicContentSize.height), font = CapsuleText.font(style)
            let middle = l.firstBaselineOffsetFromTop - font.capHeight / 2
            l.frame = CGRect(x: x - 2, y: (f.height / 2 - middle).rounded(), width: width + 4, height: h)
        }
        put(lead, x: f.leadX, width: CapsuleText.width(f.lead, .lead), style: .lead)
        put(sub, x: f.subX, width: CapsuleText.width(f.sub, .sub), style: .sub)
        put(value, x: 0, width: f.valueWidth, style: .value)
        put(more, x: 0, width: f.moreWidth, style: .more)
        if let x = f.toolX { tool.frame.origin = CGPoint(x: x, y: ((f.height - CapsuleFit.tool) / 2).rounded()) }
    }

    func setValue(_ text: String) {
        guard fit.hasValue, value.stringValue != text else { return }
        write(value, text, .value)
        shown = CapsuleText.width(text, .value)
    }

    /// The colours of the words, with Increase Contrast or without.
    func paint(strong new: Bool) {
        strong = new
        for (l, style) in [(lead, CapsuleText.Style.lead), (sub, .sub), (value, .value), (more, .more)] { write(l, l.stringValue, style) }
        chip.backgroundColor = NSColor.white.withAlphaComponent(strong ? 0.35 : 0.17).cgColor
        // The tool's mark follows the words when Increase Contrast changes while it is on show.
        if tool.superview != nil, let mark = tool.mark.mark { tool.show(mark, ink: Self.toolInk(strong: strong)) }
    }

    /// The tool mark's colour: a little softer than the name, full white with Increase Contrast.
    static func toolInk(strong: Bool) -> NSColor { NSColor.white.withAlphaComponent(strong ? 1 : 0.86) }

    private func write(_ l: NSTextField, _ text: String, _ style: CapsuleText.Style) {
        let alpha: CGFloat = switch style {
        case .lead: 1
        case .sub: 0.68
        case .value: 0.88
        case .more: 0.9
        }
        let color = NSColor.white.withAlphaComponent(strong ? (style == .value ? 1 : max(0.9, alpha)) : alpha)
        l.attributedStringValue = attr(text, CapsuleText.font(style), color, align: style == .value ? .right : .natural)
    }

    /// The words on show, the room of the value, how much of them can be seen and the folder's brightness: tests.
    var wordsForTesting: (lead: String, value: String, valueRoom: CGFloat, alpha: CGFloat, color: CGFloat) {
        let a = sub.attributedStringValue
        let color = a.length > 0 ? (a.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor)?.alphaComponent ?? 0 : 0
        return (lead.stringValue, value.stringValue, value.frame.width - 4, alphaValue, color)
    }

    /// The tool's mark (nil frame: not shown), the frames of the name and the value, and the mark's ink alpha: tests.
    var toolForTesting: (mark: ToolMark?, frame: CGRect?, lead: CGRect, value: CGRect, ink: CGFloat) {
        let ink = tool.mark.ink?.alpha ?? 0
        return (tool.mark.mark, tool.superview == nil ? nil : tool.frame, lead.frame.insetBy(dx: 2, dy: 0), value.frame.insetBy(dx: 2, dy: 0), ink)
    }

    func arrive(_ moves: Bool) { if moves { fade = 0; wait = 0.06 } }
    func leave(_ moves: Bool) {
        isLeaving = true
        held = frame.width > 0 ? frame.width : fit.width
        wait = 0
        if !moves { fade = 0 }
    }
    var isFading: Bool { isLeaving ? fade > 0 : fade < 1 }

    func step(_ dt: Double) {
        guard isFading else { return }
        if wait > 0 { wait -= dt; return }
        fade = isLeaving ? max(0, fade - dt / 0.11) : min(1, fade + dt / 0.2)
    }

    /// The words show when there is room for all of them.
    func place(x: CGFloat, width now: CGFloat, openness: CGFloat) {
        let width = held ?? now
        frame = CGRect(x: x, y: 0, width: width, height: fit.height)
        value.frame.origin.x = width - fit.valueRight - value.frame.width + 2
        more.frame.origin.x = width - fit.moreRight - fit.moreWidth + 4 - 2
        chip.frame = CGRect(x: width - fit.moreRight - fit.moreWidth, y: fit.height / 2 - 7, width: fit.moreWidth, height: 14)
        // The value keeps to the mark and the name to the mascot: below the width they need they would meet. A time
        // whose place was made for its next, wider text needs less, so it stays while the capsule grows.
        let need = fit.width - (fit.hasValue ? max(0, fit.valueWidth - (shown ?? fit.valueWidth)) : 0)
        let room = fit.isCompact ? 1 : CapsuleShape.smooth((now - need + 10) / 8)
        alphaValue = fade * room * (1 - openness)
    }
}

/// The glass's own colouring: black around the mascot, dark to the right, the progress behind the words and the light of a state.
final class CapsuleInk: FlippedView {
    var contrast = false { didSet { if contrast != oldValue { paintRim() } } }
    var solid = false
    let rim = CAGradientLayer()
    private let edge = CAShapeLayer()
    private let base = CALayer(), well = CAGradientLayer(), fill = CAGradientLayer(), light = CAGradientLayer()
    private var progress: CGFloat?
    private var lit: NotchState = .idle
    private static let wellSize = CGSize(width: 230, height: 190), lightSize = CGSize(width: 400, height: 260)
    private static let soft: CGFloat = 7

    init() {
        super.init(frame: .zero)
        for l in [well, light] {
            l.type = .radial
            l.startPoint = CGPoint(x: 0.5, y: 0.5)
            l.endPoint = CGPoint(x: 1, y: 1)
        }
        well.bounds.size = Self.wellSize
        light.bounds.size = Self.lightSize
        light.opacity = 0
        fill.startPoint = CGPoint(x: 0, y: 0.5)
        fill.endPoint = CGPoint(x: 1, y: 0.5)
        fill.opacity = 0
        for l in [base, well, fill, light] { layer?.addSublayer(l) }
        rim.startPoint = CGPoint(x: 0.5, y: 0)
        rim.endPoint = CGPoint(x: 0.5, y: 1)
        edge.fillColor = nil
        edge.strokeColor = .black
        edge.lineWidth = 2
        rim.mask = edge
        paintRim()
    }

    required init?(coder: NSCoder) { fatalError() }

    func show(_ c: CapsuleContent, was old: CapsuleContent, width: CGFloat, animate: Bool) {
        if let p = c.progress {
            // One percent is two points: that is not worth a movement.
            let jump = abs(CGFloat(p) - (progress ?? 0)) * width > 5
            progress = CGFloat(p)
            fade(fill, to: 1, animate: animate)
            if jump, animate, old.progress != nil {
                let a = CABasicAnimation(keyPath: "bounds.size.width")
                a.fromValue = fill.presentation()?.bounds.width ?? fill.bounds.width
                a.duration = 0.35
                a.timingFunction = CAMediaTimingFunction(name: .easeOut)
                fill.add(a, forKey: "grow")
            }
        } else {
            progress = nil
            fade(fill, to: 0, animate: animate)
        }
        guard c.state != lit else { return }
        lit = c.state
        let (color, strength): (NSColor, CGFloat) = switch c.state {
        case .waiting: (Palette.orange, 0.56)
        case .failed: (Palette.red, 0.26)
        case .done: (Palette.green, 0.15)
        case .idle, .busy: (.clear, 0)
        }
        if strength > 0 {
            light.colors = [strength, strength * 0.5, strength * 0.16, 0].map { color.withAlphaComponent($0).cgColor }
            light.locations = [0, 0.3, 0.7, 1]
        }
        fade(light, to: strength > 0 ? 1 : 0, animate: animate)
        paintRim()
    }

    /// The rim: warm while a question waits, strong with Increase Contrast.
    private func paintRim() {
        let edge: NSColor = lit == .waiting ? NSColor(srgbRed: 1, green: 0.80, blue: 0.52, alpha: 1) : .white
        let top: CGFloat = contrast ? 0.85 : lit == .waiting ? 0.42 : 0.32, low: CGFloat = contrast ? 0.85 : 0.10
        rim.colors = [edge.withAlphaComponent(top).cgColor, edge.withAlphaComponent(low).cgColor, edge.withAlphaComponent(low * 1.3).cgColor]
        rim.locations = [0, 0.6, 1]
    }

    /// The rim's brightness at its top: tests.
    var rimTopForTesting: CGFloat { (rim.colors?.first).map { CGFloat(($0 as! CGColor).alpha) } ?? 0 }

    private func fade(_ l: CALayer, to opacity: Float, animate: Bool) {
        guard l.opacity != opacity else { return }
        if animate {
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = l.presentation()?.opacity ?? l.opacity
            a.duration = 0.3
            l.add(a, forKey: "fade")
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        l.opacity = opacity
        CATransaction.commit()
    }

    /// Pictures drawn in the process cannot use masks: the rim becomes a plain line of its middle brightness.
    func standIn() {
        rim.mask = nil
        rim.isHidden = true
        edge.strokeColor = NSColor.white.withAlphaComponent(contrast ? 0.85 : 0.2).cgColor
        edge.zPosition = 10
        layer?.addSublayer(edge)
    }

    /// Called for every frame, inside a transaction without implicit animations.
    func place(_ s: CapsuleShape, path: CGPath, fit: CapsuleFit) {
        let w = s.width, h = s.height, left = (w - s.head) / 2, open = s.openness
        let all = CGRect(x: 0, y: 0, width: w, height: h)
        base.frame = all
        base.backgroundColor = NSColor(white: 0.05, alpha: solid ? 1 : 0.70 + 0.12 * open).cgColor
        well.colors = [1, 0.97, 0.55, 0].map { NSColor.black.withAlphaComponent($0).cgColor }
        well.locations = [0, 0.2, 0.55, 1]
        well.position = CGPoint(x: left + fit.mascotX, y: fit.height / 2)
        // Below, the card is one even dark glass; the black stays with the mascot.
        well.opacity = Float(1 - 0.75 * open)
        light.position = CGPoint(x: left + s.head - fit.height / 2, y: fit.height / 2)
        if let p = progress {
            let width = p * s.head + Self.soft / 2
            fill.anchorPoint = .zero
            fill.bounds = CGRect(x: 0, y: 0, width: width, height: fit.height)
            fill.position = CGPoint(x: left, y: 0)
            let cut = NSNumber(value: Double(max(0, 1 - Self.soft / max(width, 1))))
            fill.locations = [0, cut, 1]
            let strong: CGFloat = (contrast ? 0.36 : 0.24) * (1 - open)
            fill.colors = [strong * 0.3, strong, 0].map { NSColor.white.withAlphaComponent($0).cgColor }
        }
        rim.frame = all
        edge.frame = all
        edge.path = path
    }
}
