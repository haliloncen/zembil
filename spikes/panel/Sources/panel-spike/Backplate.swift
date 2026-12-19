import AppKit

/// Our own known backdrop behind the sheet (white / black / checker / image), so captures do not
/// depend on the owner's desktop. Never key, ignores the mouse, ordered directly below the sheet.
final class BackplatePanel: NSPanel {
    enum Kind: String { case off, white, black, checker, stripes, image }

    private let view = BackplateView()

    init() {
        super.init(contentRect: CGRect(x: 0, y: 0, width: 100, height: 100),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = true
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        level = .floating
        isReleasedWhenClosed = false
        contentView = view
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    func set(kind: Kind, imagePath: String?, cover: CGRect, below panel: NSWindow) {
        if kind == .off {
            orderOut(nil)
            return
        }
        view.kind = kind
        if kind == .image, let p = imagePath { view.image = NSImage(contentsOfFile: p) }
        view.needsDisplay = true
        setFrame(cover, display: true)
        if panel.isVisible {
            order(.below, relativeTo: panel.windowNumber)
        } else {
            orderFrontRegardless()
        }
    }
}

final class BackplateView: NSView {
    var kind: BackplatePanel.Kind = .white
    var image: NSImage?

    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        switch kind {
        case .white, .off:
            NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1).setFill()
            bounds.fill()
        case .black:
            NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 1).setFill()
            bounds.fill()
        case .checker:
            NSColor.white.setFill()
            bounds.fill()
            NSColor.black.setFill()
            let s: CGFloat = 12
            var y: CGFloat = 0
            var row = 0
            while y < bounds.height {
                var x: CGFloat = row % 2 == 0 ? 0 : s
                while x < bounds.width {
                    CGRect(x: x, y: y, width: s, height: s).fill()
                    x += 2 * s
                }
                y += s
                row += 1
            }
        case .stripes:
            NSColor.white.setFill()
            bounds.fill()
            let colors: [NSColor] = [.black, .systemRed, .black, .systemBlue]
            var x: CGFloat = 0
            var i = 0
            while x < bounds.width {
                colors[i % colors.count].setFill()
                CGRect(x: x, y: 0, width: 8, height: bounds.height).fill()
                x += 16
                i += 1
            }
        case .image:
            if let img = image {
                img.draw(in: bounds, from: .zero, operation: .copy, fraction: 1)
            } else {
                NSColor.gray.setFill()
                bounds.fill()
            }
        }
    }
}
