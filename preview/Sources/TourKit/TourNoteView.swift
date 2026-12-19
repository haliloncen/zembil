import AppKit
import NotchKit
import QuartzCore

/// The small glass note the mascot carries: one task, a quiet row of dots, "Later" and "Don't show again".
/// It never takes the keyboard; the host places it and tells it to come and go.
@MainActor
public final class TourNoteView: NSView {
    public enum Metrics {
        public static let width: CGFloat = 364
        /// Narrower than this the note does not come (beside the settings on a narrow panel).
        public static let minimumWidth: CGFloat = 280
        public static let radius: CGFloat = 18
        static let side: CGFloat = 16
        /// The column a hanging mascot hangs in.
        static let column: CGFloat = 56
        /// Room above the glass for a mascot that sits on it.
        static let perch: CGFloat = 30
        static let scale: CGFloat = 1.5
        static let rowHeight: CGFloat = NoteButton.height
    }

    public var look: TourLook { didSet { if look != oldValue { lookChanged() } } }
    /// The user's character; nil: none.
    public var mascot: MascotKind? { didSet { if mascot != oldValue { makeFigure() } } }
    /// Pictures made without a screen: the system draws real glass only on screen, so a still stand-in takes its place.
    public var stillGlass = false { didSet { if stillGlass != oldValue { makeBackdrop() } } }
    /// Under the pointer of a drag: the note gets out of the way without leaving.
    public var isDimmed = false { didSet { if isDimmed != oldValue { applyDim() } } }
    /// False while the screens sleep or another user has the Mac: the mascot rests even with the note present.
    public var canBeSeen = true { didSet { if canBeSeen != oldValue { updateSeen() } } }
    public var onLater: (() -> Void)?
    public var onNever: (() -> Void)?
    public var onClose: (() -> Void)?

    public private(set) var note: TourGuide.Note?
    public private(set) var context = TourContext()
    /// False while it is gone or on its way out.
    public private(set) var isPresent = false

    private var backdrop: NSView?
    private let rim = PaintedLayerView()
    private let check = CheckView()
    private let title = NSTextField(labelWithString: "")
    private let detail = NSTextField(wrappingLabelWithString: "")
    private let dots = DotsView()
    private let laterButton = NoteButton(title: TourStrings.later)
    private let neverButton = NoteButton(title: TourStrings.never)
    private let closeButton = NoteButton(title: TourStrings.close)
    private var figure: MascotFigureView?
    private var motion = 0
    private var glanceWork: DispatchWorkItem?
    private var heldDetailHeight: CGFloat?

    public init(look: TourLook = .dark, mascot: MascotKind? = .bat) {
        self.look = look
        self.mascot = mascot
        super.init(frame: CGRect(x: 0, y: 0, width: Metrics.width, height: 96))
        wantsLayer = true
        isHidden = true
        layer?.opacity = 0
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.lineBreakMode = .byTruncatingTail
        title.maximumNumberOfLines = 1
        detail.maximumNumberOfLines = 4
        detail.isSelectable = false
        for field in [title, detail] {
            field.wantsLayer = true
            field.drawsBackground = false
            field.isBezeled = false
            field.refusesFirstResponder = true
            field.setAccessibilityElement(false)
        }
        laterButton.action = { [weak self] in self?.onLater?() }
        neverButton.action = { [weak self] in self?.onNever?() }
        closeButton.action = { [weak self] in self?.onClose?() }
        closeButton.emphasized = true
        makeBackdrop()
        for view in [rim, check, title, detail, dots, laterButton, neverButton, closeButton] as [NSView] { addSubview(view) }
        makeFigure()
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(TourStrings.tourName)
        lookChanged()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    public override var isFlipped: Bool { true }
    public override var acceptsFirstResponder: Bool { false }
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    /// The note keeps its clicks; outside its glass (the perch above it) they go through.
    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard !isHidden, isPresent, let local = superview.map({ convert(point, from: $0) }), glassFrame.contains(local) else { return nil }
        return super.hitTest(point) ?? self
    }

    public override func mouseDown(with event: NSEvent) {}

    // MARK: content

    /// Shows this note, in place: a new task cross-fades, a done task ticks its ring and its dot, and the mascot is glad.
    public func show(_ new: TourGuide.Note, context: TourContext, animated: Bool) {
        let old = note
        note = new
        self.context = context
        let sameCard = old?.card == new.card
        let celebrates = new.mood == .done && (old?.mood != .done || !sameCard)
        // The praise is shorter than the task: the note keeps its height, so that the title the user reads stays put.
        if new.mood == .done, sameCard, old?.mood == .asking { heldDetailHeight = detail.frame.height } else if !sameCard { heldDetailHeight = nil }
        if animated, old != nil, !sameCard || old?.mood != new.mood {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = look.reduceMotion ? 0.2 : 0.24
            title.layer?.add(fade, forKey: "text")
            detail.layer?.add(fade, forKey: "text")
        }
        fillText()
        let doneIndex = new.task.flatMap { context.offeredTasks.firstIndex(of: $0) }
        dots.show(new.dots, pop: celebrates ? doneIndex : nil, animated: animated && isPresent, reduceMotion: look.reduceMotion)
        check.isHidden = new.card == .farewell
        check.set(done: new.mood == .done, accent: look.accentColor, mark: look.onAccent, animated: animated && celebrates, reduceMotion: look.reduceMotion)
        laterButton.isHidden = new.card == .farewell
        neverButton.isHidden = new.card == .farewell
        closeButton.isHidden = new.card != .farewell
        layoutNote()
        if celebrates, isPresent { figure?.celebrate() } else if !sameCard, isPresent { lookToTask(after: 0.5) }
        setAccessibilityValue(spoken)
        if isPresent, !sameCard || celebrates { announce() }
    }

    private func fillText() {
        guard let note else { return }
        let keys = KeyCaps.tokens(keyLabel: context.keyLabel)
        let font = NSFont.systemFont(ofSize: 12.5)
        title.stringValue = headline
        detail.attributedStringValue = KeyCaps.text(body, keys: keys, font: font, color: note.mood == .done ? look.label : look.secondary, look: look)
    }

    private var headline: String {
        guard let note else { return "" }
        switch note.card {
        case .farewell: return TourStrings.farewellTitle
        case let .task(task): return note.greets ? TourStrings.welcome : TourStrings.title(task, context: context)
        }
    }

    private var body: String {
        guard let note else { return "" }
        switch note.card {
        case .farewell: return TourStrings.farewellDetail
        case let .task(task): return note.mood == .done ? TourStrings.praise(task) : TourStrings.detail(task, context: context)
        }
    }

    /// What VoiceOver reads.
    var spoken: String {
        guard let note else { return "" }
        var parts = [headline, body]
        if let step = note.step { parts.append(TourStrings.step(step + 1, of: note.dots.count)) }
        if note.card != .farewell { parts.append(TourStrings.left(note.left)) }
        return parts.joined(separator: ". ")
    }

    private func announce() {
        guard let note else { return }
        let text = note.mood == .done ? TourStrings.done(headline) : spoken
        NSAccessibility.post(element: self, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.medium.rawValue])
    }

    // MARK: layout

    private enum Stance { case none, hang, perch }

    private var stance: Stance {
        guard let mascot else { return .none }
        return [.bat, .zembil, .drop].contains(mascot) ? .hang : .perch
    }

    private var top: CGFloat { stance == .perch ? Metrics.perch : 0 }
    private var textLeft: CGFloat { stance == .hang ? Metrics.column : Metrics.side }
    var glassFrame: CGRect { CGRect(x: 0, y: top, width: bounds.width, height: bounds.height - top) }

    private struct Plan {
        var size: CGSize
        var check: CGRect, title: CGRect, detail: CGRect, dots: CGRect
        var buttons: [(NoteButton, CGRect)]
    }

    private func plan(width: CGFloat) -> Plan {
        let x0 = textLeft, right = width - Metrics.side
        let hasCheck = note?.card != .farewell
        let titleY = top + 13
        let checkRect = CGRect(x: x0, y: titleY + 1.5, width: CheckView.size, height: CheckView.size)
        let titleX = hasCheck ? checkRect.maxX + 7 : x0
        let titleRect = CGRect(x: titleX, y: titleY, width: max(40, right - titleX), height: 17)
        let detailWidth = max(60, right - titleX)
        let detailHeight = max(heldDetailHeight ?? 0, ceil(detail.cell?.cellSize(forBounds: CGRect(x: 0, y: 0, width: detailWidth, height: 1000)).height ?? 16))
        let detailRect = CGRect(x: titleX, y: titleRect.maxY + 3, width: detailWidth, height: detailHeight)
        let shown = note?.card == .farewell ? [closeButton] : [laterButton, neverButton]
        let widths = shown.map(\.intrinsicContentSize.width)
        let buttonsWidth = widths.reduce(0, +) + CGFloat(max(0, shown.count - 1)) * 2
        let dotsWidth = DotsView.width(for: note?.dots.count ?? 0)
        var y = detailRect.maxY + 9
        let rightEdge = width - 9
        let dotsX = titleX - (DotsView.ring - DotsView.size) / 2
        var dotsRect = CGRect(x: dotsX, y: y + (Metrics.rowHeight - DotsView.ring) / 2, width: dotsWidth, height: DotsView.ring)
        if dotsX + dotsWidth + 14 > rightEdge - buttonsWidth {
            // Too narrow for one row: the dots go above the buttons.
            dotsRect.origin.y = y
            y += DotsView.ring + 6
        }
        var x = rightEdge - buttonsWidth
        var buttons: [(NoteButton, CGRect)] = []
        for (button, w) in zip(shown, widths) {
            buttons.append((button, CGRect(x: x, y: y, width: w, height: Metrics.rowHeight)))
            x += w + 2
        }
        let height = y + Metrics.rowHeight + 9
        return Plan(size: CGSize(width: width, height: height), check: checkRect, title: titleRect, detail: detailRect, dots: dotsRect, buttons: buttons)
    }

    /// The size the note wants at this width.
    public func preferredSize(width: CGFloat = Metrics.width) -> CGSize {
        let saved = frame.size
        if abs(saved.width - width) > 0.5 { setFrameSize(CGSize(width: width, height: saved.height)) }
        let size = plan(width: width).size
        if abs(saved.width - width) > 0.5 { setFrameSize(saved) }
        return size
    }

    public override func layout() {
        super.layout()
        layoutNote()
    }

    public override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        layoutNote()
    }

    private func layoutNote() {
        let p = plan(width: bounds.width)
        backdrop?.frame = glassFrame
        rim.frame = glassFrame
        check.frame = p.check
        title.frame = p.title
        detail.frame = p.detail
        dots.frame = p.dots
        for (button, rect) in p.buttons { button.frame = rect }
        placeFigure()
    }

    // MARK: looks

    private func makeBackdrop() {
        backdrop?.removeFromSuperview()
        let view: NSView
        if stillGlass || look.reduceTransparency {
            view = PaintedLayerView()
        } else {
            let glass = NSGlassEffectView()
            glass.cornerRadius = Metrics.radius
            view = glass
        }
        view.frame = glassFrame
        addSubview(view, positioned: .below, relativeTo: subviews.first)
        backdrop = view
        lookChanged()
    }

    private func lookChanged() {
        let solid = stillGlass || look.reduceTransparency
        if solid != !(backdrop is NSGlassEffectView) { return makeBackdrop() }
        if let glass = backdrop as? NSGlassEffectView {
            glass.tintColor = look.isDark ? NSColor.tour(look.background, alpha: 0.42) : NSColor(white: 1, alpha: 0.42)
            glass.cornerRadius = Metrics.radius
        } else if let solid = backdrop as? PaintedLayerView {
            solid.fill = look.solid.withAlphaComponent(look.reduceTransparency ? 1 : 0.94)
            solid.radius = Metrics.radius
            solid.shadowOpacity = look.isDark ? 0.4 : 0.16
        }
        rim.radius = Metrics.radius
        rim.borderWidth = look.increaseContrast ? 1 : 0.5
        rim.border = solid ? look.solidRim : look.rim
        title.textColor = look.label
        dots.accent = look.accentColor
        dots.faint = look.tertiary
        for button in [laterButton, neverButton] {
            button.color = look.tertiary
            button.hoverColor = look.label
            button.wash = look.hoverWash
        }
        closeButton.color = look.accentColor
        closeButton.hoverColor = look.accentColor
        closeButton.wash = look.hoverWash
        if let note {
            fillText()
            dots.show(note.dots, pop: nil, animated: false, reduceMotion: true)
            check.set(done: note.mood == .done, accent: look.accentColor, mark: look.onAccent, animated: false, reduceMotion: true)
        }
        figure?.setReduceMotion(look.reduceMotion)
        placeFigure()
        applyDim()
    }

    private func applyDim() {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            for view in subviews { view.animator().alphaValue = isDimmed ? 0.3 : 1 }
        }
    }

    // MARK: the mascot

    private func makeFigure() {
        figure?.removeFromSuperview()
        figure = nil
        if let mascot {
            let view = MascotFigureView(kind: mascot, scale: Metrics.scale, energy: .calm)
            view.isSeen = !isHidden && canBeSeen
            view.setReduceMotion(look.reduceMotion)
            addSubview(view)
            figure = view
        }
        layoutNote()
    }

    private func placeFigure() {
        guard let figure else { return }
        switch stance {
        case .hang:
            // The basket's rope is clipped at the glass's top edge, so that it comes out of the note, not out of the terminal
            // above; the bat may swing over the edge when it is glad.
            figure.frame = CGRect(x: 0, y: top, width: Metrics.column, height: 64)
            figure.layer?.masksToBounds = mascot != .bat
            figure.place(at: CGPoint(x: Metrics.column / 2 + 1, y: 0), onDark: look.isDark)
        case .perch:
            let width: CGFloat = 64
            figure.layer?.masksToBounds = false
            figure.frame = CGRect(x: bounds.width - width - 18, y: 0, width: width, height: top + 22)
            figure.place(at: CGPoint(x: width / 2, y: top), onDark: look.isDark)
        case .none: break
        }
    }

    private func lookToTask(after delay: TimeInterval) {
        glanceWork?.cancel()
        guard let task = note?.task, note?.mood == .asking, !look.reduceMotion else { return }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isPresent, self.note?.task == task else { return }
                let g = task.glance
                self.figure?.glance(x: g.x, y: g.y)
            }
        }
        glanceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: coming and going

    /// The panel's window never reports itself visible, so the note tells the figure: alive while the note is up and
    /// somebody can see the screen, paused otherwise.
    private func updateSeen() {
        figure?.isSeen = !isHidden && canBeSeen
    }

    /// Down is toward the bottom of the screen, whichever way the parent counts.
    private var down: CGFloat { superview?.isFlipped == true ? 1 : -1 }

    /// Rises a few points into place on a spring; under Reduce Motion it only fades in.
    public func appear(animated: Bool) {
        guard let layer else { return }
        let wasGone = !isPresent && (isHidden || (layer.presentation()?.opacity ?? layer.opacity) < 0.01)
        let fromOpacity = isHidden ? 0 : (layer.presentation()?.opacity ?? layer.opacity)
        let fromY = wasGone ? 14 * down : ((layer.presentation()?.value(forKeyPath: "transform.translation.y") as? CGFloat) ?? 0)
        motion += 1
        isPresent = true
        isHidden = false
        layer.removeAnimation(forKey: "leave.opacity")
        layer.removeAnimation(forKey: "leave.y")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = 1
        layer.transform = CATransform3DIdentity
        CATransaction.commit()
        updateSeen()
        if animated {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = fromOpacity
            fade.toValue = 1
            fade.duration = 0.22
            layer.add(fade, forKey: "appear.opacity")
            if !look.reduceMotion {
                let rise = CASpringAnimation(keyPath: "transform.translation.y")
                rise.fromValue = fromY
                rise.toValue = 0
                rise.mass = 1
                rise.stiffness = 240
                rise.damping = 25
                rise.duration = rise.settlingDuration
                layer.add(rise, forKey: "appear.y")
            }
        }
        if wasGone {
            if note?.mood == .done { figure?.celebrate() } else { figure?.hello() }
            lookToTask(after: 0.9)
            announce()
        }
    }

    /// Steps aside: a quick fall and fade. Interrupting it with `appear` brings it back from where it is.
    public func leave(animated: Bool, quickly: Bool = false) {
        guard isPresent, let layer else { return }
        isPresent = false
        motion += 1
        let ticket = motion
        glanceWork?.cancel()
        let fromOpacity = layer.presentation()?.opacity ?? layer.opacity
        let fromY = (layer.presentation()?.value(forKeyPath: "transform.translation.y") as? CGFloat) ?? 0
        layer.removeAnimation(forKey: "appear.opacity")
        layer.removeAnimation(forKey: "appear.y")
        let done = { [weak self] in
            guard let self, self.motion == ticket else { return }
            self.isHidden = true
            self.updateSeen()
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = 0
        if !look.reduceMotion { layer.transform = CATransform3DMakeTranslation(0, 10 * down, 0) }
        CATransaction.commit()
        guard animated else { return done() }
        CATransaction.begin()
        CATransaction.setCompletionBlock { MainActor.assumeIsolated { done() } }
        let duration = quickly ? 0.16 : 0.24
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = fromOpacity
        fade.toValue = 0
        fade.duration = duration
        fade.timingFunction = CAMediaTimingFunction(name: .easeIn)
        layer.add(fade, forKey: "leave.opacity")
        if !look.reduceMotion {
            let fall = CABasicAnimation(keyPath: "transform.translation.y")
            fall.fromValue = fromY
            fall.toValue = 10 * down
            fall.duration = duration
            fall.timingFunction = CAMediaTimingFunction(name: .easeIn)
            layer.add(fall, forKey: "leave.y")
        }
        CATransaction.commit()
    }

    // MARK: for tests and pictures

    /// Whether the mascot may move now (nil: no mascot).
    var figureIsSeenForTesting: Bool? { figure?.isSeen }

    public var describeForTesting: String {
        "present=\(isPresent) hidden=\(isHidden) title=\(title.stringValue) detail=\(detail.stringValue) frame=\(frame) dots=\(dots.dots)"
    }

    /// The figure's gestures, for the demo's log.
    public var onGesture: ((String) -> Void)? {
        get { figure?.onGesture }
        set { figure?.onGesture = newValue }
    }

    /// Presses a button the way a click does: the hit test at its middle, then its own mouse down and up.
    /// Returns whether the hit test found it. For `ctl tour press`.
    public func pressForTesting(_ name: String) -> Bool {
        let buttons = ["later": laterButton, "never": neverButton, "close": closeButton]
        guard let button = buttons[name], let superview, !button.isHidden, let window else { return false }
        let middle = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        let found = hitTest(superview.convert(middle, from: nil)) === button
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            guard let event = NSEvent.mouseEvent(with: type, location: middle, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) else { continue }
            if type == .leftMouseDown { button.mouseDown(with: event) } else { button.mouseUp(with: event) }
        }
        return found
    }

    /// The note drawn into a picture from its layers, at twice its size; with the still glass, as pictures need.
    public func picture() -> CGImage? {
        let saved = stillGlass
        stillGlass = true
        defer { stillGlass = saved }
        layoutSubtreeIfNeeded()
        // updateLayer runs in the display pass.
        displayIfNeeded()
        backdrop?.display()
        let scale: CGFloat = 2
        guard let layer, let ctx = CGContext(data: nil, width: Int(bounds.width * scale), height: Int(bounds.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // The view is flipped, the bitmap is not.
        ctx.translateBy(x: 0, y: bounds.height * scale)
        ctx.scaleBy(x: scale, y: -scale)
        CATransaction.flush()
        layer.render(in: ctx)
        return ctx.makeImage()
    }

    /// Holds the mascot still for a picture.
    public func settleForPicture() {
        figure?.isSeen = false
    }
}

extension TourContext {
    /// The tasks offered here, in order.
    var offeredTasks: [TourTask] { TourTask.allCases.filter { $0.isOffered(in: self) } }
}
