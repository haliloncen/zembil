import AppKit
import MarkKit
import QuartzCore

/// Status marks of design B (`glyph()` in the mock): shape plus colour, never colour alone.
public enum GlyphKind: Equatable, Sendable {
    /// Determinate ring (0...1) or, with nil, an indeterminate spinner.
    case ring(Double?)
    case wait
    case done
    case fail
    case term

    public init(_ item: NotchItem) {
        switch item.state {
        case .busy: self = .ring(item.progress)
        case .waiting: self = .wait
        case .done: self = .done
        case .failed: self = .fail
        case .idle: self = .term
        }
    }
}

enum Palette {
    static let orange = NSColor(srgbRed: 1, green: 0x9f / 255, blue: 0x0a / 255, alpha: 1)
    static let green = NSColor(srgbRed: 0x30 / 255, green: 0xd1 / 255, blue: 0x58 / 255, alpha: 1)
    static let red = NSColor(srgbRed: 1, green: 0x45 / 255, blue: 0x3a / 255, alpha: 1)
    static let waitMark = NSColor(srgbRed: 0x1b / 255, green: 0x10 / 255, blue: 0, alpha: 1)
    static let doneMark = NSColor(srgbRed: 0x04 / 255, green: 0x21 / 255, blue: 0x0c / 255, alpha: 1)
}

extension GlyphKind {
    var shape: MarkShape {
        switch self {
        case .ring(nil): .working
        case .ring(let p?): .progress(p)
        case .wait: .waiting
        case .done: .done
        case .fail: .failed
        case .term: .prompt
        }
    }
}

extension MarkColors {
    static func island(_ ink: NSColor) -> MarkColors {
        MarkColors(ink: ink, waiting: Palette.orange, done: Palette.green, failed: Palette.red,
                   onWaiting: Palette.waitMark, onDone: Palette.doneMark, onFailed: .white)
    }
}

/// How the mark of work without a known end moves. Overrides the system's settings; `.automatic` follows them.
public enum SpinnerStyle: Equatable, Sendable {
    case automatic
    case normal, lowPower
    /// As with Reduce Motion: it stands and its brightness changes slowly.
    case still
}

/// The view around one mark (`MarkKit`). Nothing ticks unless its ring moves and can be seen.
///
/// The island rebuilds its content for every new state, so a mark that replaces another one in the same view takes over
/// its look and changes from there.
final class GlyphView: NSView {
    static var spinner: SpinnerStyle = .automatic {
        didSet {
            MarkClock.shared.paceForTesting = switch spinner {
            case .automatic: nil
            case .normal: .normal
            case .lowPower: .lowPower
            case .still: .reducedMotion
            }
        }
    }

    private let mark: MarkLayer
    private var kind: GlyphKind = .term
    private var color = NSColor.white
    /// A black ring around the mark, where it sits on the mascot as a badge.
    var halo = false { didSet { mark.halo = halo } }

    init(size: CGFloat) {
        mark = MarkLayer(side: size)
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        layer = mark
        wantsLayer = true
        mark.view = self
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// `animated` false: the new state stands at once, without the change between the two.
    func set(_ kind: GlyphKind, color: NSColor = .white, animated: Bool = true) {
        self.kind = kind
        self.color = color
        mark.show(kind.shape, colors: .island(color), animated: animated)
    }

    /// What the mark shows now; nil before the first `set`.
    var shape: MarkShape? { mark.shape }
    /// A sign or the ring is popping in (`MarkLayer`'s own spring).
    var isPopping: Bool { mark.sublayers?.contains { $0.animation(forKey: "pop") != nil } ?? false }

    /// Puts a ring that stands back on whole device pixels after its parent moved it; a move of its own frame does that by
    /// itself (`MarkLayer.realign`).
    func realign() { mark.realign() }

    /// Updates only the progress of a determinate ring. Steps of less than a device pixel are set, longer ones glide
    /// for about a third of a second.
    func setProgress(_ p: Double) {
        guard case .ring(let old?) = kind, old != p else { return }
        set(.ring(p), color: color)
    }

    // MARK: place

    private struct Leaving { weak var parent: NSView?; var mark: MarkLayer; var time: CFTimeInterval }
    private static var leaving: Leaving?

    override func viewWillMove(toSuperview new: NSView?) {
        super.viewWillMove(toSuperview: new)
        if new == nil, let superview, window != nil { Self.leaving = Leaving(parent: superview, mark: mark, time: CACurrentMediaTime()) }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil, let last = Self.leaving, last.parent === superview, last.mark !== mark {
            Self.leaving = nil
            if CACurrentMediaTime() - last.time < 0.1 {
                mark.adopt(last.mark)
                mark.show(kind.shape, colors: .island(color))
            }
        }
        mark.placed()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        mark.placed()
    }

    override func viewDidHide() { super.viewDidHide(); MarkClock.shared.look() }
    override func viewDidUnhide() { super.viewDidUnhide(); MarkClock.shared.look() }
}

/// The same glyph as an NSImage, for the status item.
public enum GlyphImage {
    public static func make(_ kind: GlyphKind, size: CGFloat = 16) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            MarkLayer.draw(kind.shape, colors: .island(.black), in: ctx, rect: rect)
            return true
        }
        // Ring and terminal follow the menu bar's appearance; coloured marks keep their colours.
        switch kind {
        case .ring, .term: img.isTemplate = true
        default: img.isTemplate = false
        }
        return img
    }
}
