import AppKit
import ResourceKit

/// What the gauge of a tab shows. Changes too small to see make no new value, so nothing is drawn for them.
public struct TabLoad: Sendable, Equatable {
    /// 0…1, in steps of a fiftieth.
    public let level: Double
    /// Heavy for a while: amber, and shown on every tab.
    public let isHeavy: Bool
    /// "CPU yüzde 42, bellek 1,8 gigabayt"
    public let spoken: String

    public init(level: Double, isHeavy: Bool = false, spoken: String = "") {
        self.level = (min(1, max(0, level)) * 50).rounded() / 50
        self.isHeavy = isHeavy
        self.spoken = spoken
    }

    public init(_ use: TabUse) {
        self.init(level: ResourceLoad.level(cpu: use.total.cpu ?? 0, memory: use.total.memory), isHeavy: use.isHeavy, spoken: ResourceWords.spoken(use.total))
    }
}

/// Where the gauge stands in a tab, if it does. Pure.
///
/// On a roomy tab it keeps one place, left of the close mark, whether that is there or not: something one points at must
/// not move when the pointer comes. On a narrow tab only a heavy load is worth the room; it then stands where the unread
/// dot would, and gives way to the close mark.
struct GaugePlace: Equatable {
    static let roomy: CGFloat = 168
    /// From the tab's right edge: the part that belongs to the gauge, right after the close mark's (`TabCell.closeZone`).
    static let zone: ClosedRange<CGFloat> = 28 ... 52
    /// Width the gauge takes from the title on a roomy tab, the close mark included.
    static let room = zone.upperBound
    /// Where a click opens the card instead of choosing the tab: around the dial only, not the whole zone. From the tab's
    /// right edge, and from the tab's middle up and down.
    static let target: ClosedRange<CGFloat> = 30 ... 48
    static let targetHalfHeight: CGFloat = 12
    /// Where words beside the gauge ("bekliyor", "%66") end, from the tab's right edge: clear of the disc the dial gets under
    /// the pointer and while its card is open, and the same with or without it, so that nothing moves when the pointer comes.
    static let wordsEnd = room + 4

    /// Its middle, from the tab's right edge.
    var fromRight: CGFloat
    /// What the title gives up.
    var trailing: CGFloat
    /// The words ("%66") give way; the ring at the left still shows the progress.
    var hidesWords = false
    /// Less than this for the title, and a heavy gauge takes the place of the words.
    static let titleRoom: CGFloat = 72

    /// What the title gives up for the gauge and the words beside it: the words end at `wordsEnd`, and the title keeps 8 pt
    /// from them. The one measure for the place itself (`find`) and for the room the title is chosen for (`restTrailing`).
    static func besideWords(_ wordsWidth: CGFloat) -> CGFloat { wordsWidth > 0 ? wordsEnd + wordsWidth + 8 : room }

    /// Where the dial stands on a tab this wide, from its right edge: also while it does not show, for VoiceOver and the menu.
    static func middle(width: CGFloat) -> CGFloat { width >= roomy ? (zone.lowerBound + zone.upperBound) / 2 - 1 : 18 }

    static func find(width: CGFloat, look: TabCell.Look, load: TabLoad?, wordsWidth: CGFloat, isWaiting: Bool, hasDot: Bool) -> GaugePlace? {
        // While the tab is being named only its icon stays, as with the words and the dot.
        guard let load, !look.compact, !look.naming else { return nil }
        let wanted = load.isHeavy || look.gaugeActive
        guard width >= roomy else {
            guard wanted, !look.hovered, !hasDot, wordsWidth == 0, width >= 96 else { return nil }
            return GaugePlace(fromRight: middle(width: width), trailing: 30)
        }
        let at = middle(width: width)
        // Beside the words ("%66") while the title keeps enough room, else in their place.
        func beside() -> GaugePlace {
            let both = besideWords(wordsWidth)
            let fits = width - TabCell.titleX - both >= titleRoom
            return GaugePlace(fromRight: at, trailing: fits ? both : room, hidesWords: !fits)
        }
        if look.hovered || look.gaugeActive { return beside() }
        // "bekliyor" says more than any load.
        if load.isHeavy, !isWaiting { return beside() }
        return look.selected && wordsWidth == 0 && !hasDot ? GaugePlace(fromRight: at, trailing: room) : nil
    }

    /// What the title leaves for the gauge at rest, so that its words stay the same when the pointer comes and when the tab
    /// is chosen: on a roomy tab the gauge comes with both. A heavy load is no pointer's doing; while it lasts the title also
    /// leaves the room beside the words. An open card beside the words is not counted: it opens under the pointer, and the
    /// words then must not change; the title fades at its end instead.
    static func restTrailing(width: CGFloat, load: TabLoad?, wordsWidth: CGFloat, isWaiting: Bool) -> CGFloat {
        guard let load else { return 0 }
        let heavy = load.isHeavy && !isWaiting
        guard width >= roomy else { return load.isHeavy && width >= 96 ? 30 : 0 }
        guard heavy, wordsWidth > 0 else { return room }
        let both = besideWords(wordsWidth)
        return width - TabCell.titleX - both >= titleRoom ? both : room
    }
}

/// A small dial: the arc fills and the needle turns with the load. Not a ring, because a ring at the left says "progress".
final class LoadGauge: GlyphLayer {
    private static let middle = CGPoint(x: 9, y: 10.2)
    private static let discInCanvas: CGFloat = 13
    private lazy var disc = shape(CGPath(ellipseIn: CGRect(x: 9 - Self.discInCanvas, y: 9 - Self.discInCanvas, width: 2 * Self.discInCanvas, height: 2 * Self.discInCanvas), transform: nil), stroke: nil)
    private lazy var track = shape(Self.arc, stroke: 1.7)
    private lazy var filled = shape(Self.arc, stroke: 1.7)
    private lazy var needle: CAShapeLayer = {
        let n = shape(GlyphPath.lines([[Self.middle, CGPoint(x: Self.middle.x + 5.1, y: Self.middle.y)]]), stroke: 1.5)
        n.anchorPoint = CGPoint(x: Self.middle.x / 18, y: Self.middle.y / 18)
        n.position = Self.middle
        return n
    }()
    private lazy var hub = shape(CGPath(ellipseIn: CGRect(x: Self.middle.x - 1.6, y: Self.middle.y - 1.6, width: 3.2, height: 3.2), transform: nil), stroke: nil)
    private var shown: (level: Double, isHeavy: Bool)?

    private static let start = 0.75 * CGFloat.pi, sweep = 1.5 * CGFloat.pi
    nonisolated(unsafe) private static let arc: CGPath = {
        let p = CGMutablePath()
        p.addArc(center: middle, radius: 7.4, startAngle: start, endAngle: start + sweep, clockwise: false)
        return p
    }()

    /// `size` points instead of the canvas's 18.
    static let size: CGFloat = 14
    /// The disc under the pointer, in points around the dial's middle.
    static var discRadius: CGFloat { discInCanvas * size / 18 }

    override init() {
        super.init()
        _ = (disc, track, filled, needle, hub)
        setValue(Self.size / 18, forKeyPath: "transform.scale")
        opacity = 0
    }
    override init(layer: Any) { super.init(layer: layer) }

    func show(_ load: TabLoad, isPointedAt: Bool, style: ChromeStyle) {
        let ink = load.isHeavy ? style.gaugeHeavy : (isPointedAt ? style.label : style.label2)
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.2)
        disc.fillColor = isPointedAt ? style.fill2.cgColor : NSColor.clear.cgColor
        track.strokeColor = ink.withAlphaComponent(ink.alphaComponent * 0.3).cgColor
        filled.strokeColor = ink.cgColor
        needle.strokeColor = ink.cgColor
        hub.fillColor = ink.cgColor
        CATransaction.commit()
        guard shown?.level != load.level else { shown?.isHeavy = load.isHeavy; return }
        let angle = Self.start + Self.sweep * load.level
        if shown == nil || opacity == 0 {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            filled.strokeEnd = load.level
            needle.setValue(angle, forKeyPath: "transform.rotation.z")
            CATransaction.commit()
        } else {
            filled.spring("strokeEnd", to: CGFloat(load.level), response: 0.5, bounce: 0.1)
            needle.spring("transform.rotation.z", to: angle, response: 0.5, bounce: 0.18)
        }
        shown = (load.level, load.isHeavy)
    }
}

extension ChromeStyle {
    /// Amber for a heavy load. On light glass the mark's own orange is too pale for lines this thin.
    var gaugeHeavy: NSColor { dark ? orange : NSColor(hex: 0xD97200) }
}

/// The gauge for VoiceOver: a button beside its tab, because a tab itself is one element without parts.
///
/// The strip keeps one for each tab as long as the tab is there. A client such as VoiceOver asks for the children first and
/// for their role, label and value afterwards: an element made anew at every question is gone by then (kAXErrorInvalidUIElement).
/// What it says and where it stands is asked of the strip each time, because tabs are renamed, measured and scrolled.
final class GaugeElement: NSAccessibilityElement {
    struct Reading: Equatable {
        var label: String
        var value: String
        /// Screen coordinates.
        var frame: CGRect
    }

    var read: (() -> Reading?)?
    /// False when its tab has gone or has no numbers.
    var onPress: (() -> Bool)?

    override init() {
        super.init()
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    override func accessibilityLabel() -> String? { read?()?.label }
    override func accessibilityValue() -> Any? { read?()?.value }
    override func accessibilityFrame() -> NSRect { read?()?.frame ?? .zero }
    override func accessibilityPerformPress() -> Bool { onPress?() ?? false }
}

/// What the pointer does with the gauges.
enum GaugeEvent: Equatable {
    /// The pointer is on the gauge of this tab.
    case over(String)
    case off
    case clicked(String)
    /// Tabs are dragged or scrolled: whatever hangs on a gauge goes away.
    case disturbed
}
