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
    }

    public override var canBecomeKey: Bool { true }
    public override var canBecomeMain: Bool { false }

    /// The window may start above the visible frame (drop animation, window fallback); never let AppKit move it.
    public override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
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
