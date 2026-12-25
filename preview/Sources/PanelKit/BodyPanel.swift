import AppKit

/// The terminal body window: a borderless, non-activating panel.
///
/// Recipe (Q4): the style mask must contain `.nonactivatingPanel` at init time (changing it later
/// does not update the window server tag). The panel can become key, so keystrokes reach our view,
/// while the previously frontmost app stays active and keeps its menu bar.
/// Show it with `makeKeyAndOrderFront(_:)`; never call `NSApp.activate`.
public final class BodyPanel: NSPanel {
    public init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false  // turned on once the sheet has settled (shadow follows the alpha shape)
        hidesOnDeactivate = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        level = .floating
        isMovable = false
        isReleasedWhenClosed = false
        becomesKeyOnlyIfNeeded = false
        isExcludedFromWindowsMenu = true
        allowsToolTipsWhenApplicationIsInactive = true  // we are never the active app
    }

    /// The panel's own shortcuts (tabs). Return true when the event was used.
    public var onShortcut: ((NSEvent) -> Bool)?

    /// The left button went down on the panel. True when it was leaving by itself: the press turned it round and is used.
    /// Else the panel would take the keyboard and be gone a moment later.
    var onPressWhileLeaving: (() -> Bool)?
    /// The rest of that click is used with it: the view under it has seen no button go down.
    private var isPressUsed = false

    // Command keys arrive here first, before the terminal view can send them to the engine.
    public override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, onShortcut?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }

    // Control-Tab is not a key equivalent: AppKit hands it to the window as an ordinary key.
    public override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            isPressUsed = onPressWhileLeaving?() == true
            if isPressUsed { return }
        case .leftMouseDragged where isPressUsed: return
        case .leftMouseUp where isPressUsed:
            isPressUsed = false
            return
        default: break
        }
        if event.type == .keyDown, event.modifierFlags.contains(.control), onShortcut?(event) == true { return }
        super.sendEvent(event)
    }

    /// A guest that asks for the keyboard by itself is refused before whoever has it lets go.
    public override func makeFirstResponder(_ responder: NSResponder?) -> Bool {
        if let guest = responder as? any KeyboardGuest, !guest.mayTakeKeys { return false }
        return super.makeFirstResponder(responder)
    }

    public override var canBecomeKey: Bool { true }
    public override var canBecomeMain: Bool { false }

    /// The window may start above the visible frame (drop animation, window fallback); never let AppKit move it.
    public override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// A view whose content can ask for the keyboard without the person (a script in a web page): the panel asks it first.
@MainActor
public protocol KeyboardGuest: NSView {
    var mayTakeKeys: Bool { get }
}

/// Root content view of the body panel. Transparent; only its subviews draw.
final class PanelRootView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isOpaque: Bool { false }

    // Clicks on the empty strip above the sheet (the notch path) fall through.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let v = super.hitTest(point)
        return v === self ? nil : v
    }
}

/// The window behind the panel that holds only its shadow. It never takes a click and never becomes key.
final class ShadowPanel: NSPanel {
    private let view = SliceView()
    private let closeView = SliceView()

    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        level = .floating
        isMovable = false
        isReleasedWhenClosed = false
        isExcludedFromWindowsMenu = true
        let root = NSView()
        root.wantsLayer = true
        contentView = root
        root.addSubview(view)
        root.addSubview(closeView)
    }

    /// The whole shadow.
    var slice: SheetArt.Slice? { didSet { view.slice = slice } }
    /// The one of a sheet of which only the edge is left.
    var close: SheetArt.Slice? { didSet { closeView.slice = close } }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    func follow(_ panel: NSPanel, shown: Bool) {
        if shown {
            guard parent == nil else { return }
            panel.addChildWindow(self, ordered: .below)
        } else {
            parent?.removeChildWindow(self)
            orderOut(nil)
        }
    }

    /// `rect` is global. The window covers the display once, so only the image inside moves. `closed`: how far the whole shadow
    /// has turned into the close one.
    func place(around rect: CGRect, on screen: CGRect, alpha: CGFloat, closed: CGFloat = 0) {
        if frame != screen { setFrame(screen, display: false) }
        func put(_ view: SliceView, _ slice: SheetArt.Slice?, _ alpha: CGFloat) {
            view.isHidden = slice == nil || alpha <= 0
            guard let slice else { return }
            view.alphaValue = alpha
            view.frame = rect.offsetBy(dx: -screen.minX, dy: -screen.minY).insetBy(dx: -slice.outset, dy: -slice.outset)
        }
        put(view, slice, alpha * (1 - closed))
        put(closeView, close, alpha * closed)
    }
}
