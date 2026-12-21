import AppKit
import LocaleKit
import MarkKit
import ToolKit
import ToolMarks

// MARK: - What a tab shows

/// A tab as the capsule shows it.
///
/// The title comes from programs: pass it through `StatusText.sanitize` before it gets here.
public struct TabItem: Sendable, Equatable {
    public enum Accessory: Sendable, Equatable {
        case none
        /// Progress as text, for example "%66" (a ring that fills), or "…" (a ring that turns).
        case text(String)
        /// Progress 0…1, nil while its end is unknown.
        case progress(Double?)
        /// Something happened here that the user has not seen.
        case unread
        case done
        case failed
        case waiting(String)
    }

    /// Stable identity. Without it tabs are told apart by position, and opening or closing one does not slide the others.
    public var id: String
    public var title: String
    public var accessory: Accessory
    /// Panes inside the tab; more than one shows a small glyph next to the title.
    public var paneCount: Int
    /// Shown at the right in the list of all tabs, for example how long a command has been running.
    public var detail: String?
    /// The same title for less room, each shorter than the one before. Without them a long title fades out at its end.
    public var shorter: [String] = []
    /// What the tab would be called without a name of its own; nil while it has none.
    public var automatic: String?
    /// For the tip: the whole folder, and the whole command while one runs.
    public var path: String?
    public var command: String?
    /// The first line of the tip where the shortest title would leave out what the tab is; nil: the shortest title.
    public var tipTitle: String?
    /// The tool at work in the tab (`ToolKit`): its mark takes the prompt's place while no state mark is shown.
    public var tool: ToolMark?
    /// The agent whose topic the title is ("Claude Code"): its mark shows it, VoiceOver says it before the title. Where the
    /// topic is longer than its room it ends in an ellipsis.
    public var agent: String?

    public init(_ title: String, accessory: Accessory = .none, id: String = "", paneCount: Int = 1, detail: String? = nil) {
        self.id = id
        self.title = title
        self.accessory = accessory
        self.paneCount = paneCount
        self.detail = detail
    }
}

/// The icon at the left of a tab.
enum TabStatus: Equatable, Sendable {
    case idle, running(Double?), waiting, done, failed
}

extension TabItem {
    var status: TabStatus {
        switch accessory {
        case .none, .unread: .idle
        case let .progress(value): .running(value.map { min(1, max(0, $0)) })
        case let .text(text): .running(Self.fraction(in: text))
        case .done: .done
        case .failed: .failed
        case .waiting: .waiting
        }
    }

    var isUnread: Bool { accessory == .unread }

    /// The title for VoiceOver, which cannot see the agent's mark.
    var spokenTitle: String { agent.map { $0 + " · " + title } ?? title }

    /// The words at the right of a tab.
    var trailing: String {
        switch accessory {
        case let .progress(value?): LocaleFormat.percent(min(1, max(0, value)))
        case let .text(text): text == "…" ? "" : text
        case let .waiting(text): text
        case .none, .progress(nil), .unread, .done, .failed: ""
        }
    }

    /// "%66" and "66%" → 0.66.
    static func fraction(in text: String) -> Double? {
        guard text.contains("%") else { return nil }
        let number = text.filter { $0.isNumber || $0 == "," || $0 == "." }.replacingOccurrences(of: ",", with: ".")
        return Double(number).map { min(1, max(0, $0 / 100)) }
    }
}

// MARK: - Where tabs sit (pure)

/// Widths and slots of the strip. Points from the left edge of the capsule; "content" points add the scroll offset.
struct TabStripLayout: Equatable, Sendable {
    static let minTab: CGFloat = 128
    static let maxTab: CGFloat = 212
    /// Between the capsule's edge and the first tab.
    static let edge: CGFloat = 3
    static let gap: CGFloat = 8
    static let plusWidth: CGFloat = 36
    static let counterWidth: CGFloat = 54
    /// The strip never gets narrower than this; a surface that needs the room lies over it instead.
    static let minimumRoom: CGFloat = minTab + 2 * edge + 2 * gap + plusWidth + counterWidth

    let count: Int
    let tabWidth: CGFloat
    let capsuleWidth: CGFloat
    /// The tabs do not fit at their smallest width: the strip scrolls and the counter appears.
    let overflows: Bool

    /// - Parameters:
    ///   - room: from the capsule's left edge to the right edge of the + button.
    ///   - held: tab width to keep while the pointer closes one tab after another.
    init(count: Int, room: CGFloat, held: CGFloat? = nil) {
        self.count = count
        let n = CGFloat(max(1, count))
        let plain = max(Self.minimumRoom, room) - Self.gap - Self.plusWidth
        overflows = n * Self.minTab + 2 * Self.edge > plain
        if overflows {
            let available = plain - Self.gap - Self.counterWidth
            tabWidth = max(Self.minTab, min(Self.minTab + 10, (available / 5).rounded(.down)))
            capsuleWidth = available
        } else {
            let natural = min(Self.maxTab, max(Self.minTab, ((plain - 2 * Self.edge) / n).rounded(.down)))
            tabWidth = held.map { min($0, natural) } ?? natural
            capsuleWidth = tabWidth * n + 2 * Self.edge
        }
    }

    var contentWidth: CGFloat { CGFloat(max(1, count)) * tabWidth + 2 * Self.edge }
    var maxScroll: CGFloat { max(0, contentWidth - capsuleWidth) }

    func slotX(_ index: Int) -> CGFloat { Self.edge + CGFloat(index) * tabWidth }

    func slot(atContentX x: CGFloat) -> Int? {
        let i = Int(((x - Self.edge) / tabWidth).rounded(.down))
        return i >= 0 && i < count ? i : nil
    }

    /// Slot a dragged tab belongs to, from the middle of the tab.
    func dropSlot(draggedMidX x: CGFloat) -> Int {
        min(max(0, count - 1), max(0, Int(((x - Self.edge) / tabWidth).rounded(.down))))
    }

    /// Where something new would go: the slot under the pointer, in a layout that already counts the newcomer.
    func insertionIndex(atContentX x: CGFloat) -> Int { dropSlot(draggedMidX: x) }

    /// Smallest scroll change that shows the slot with a part of its neighbours.
    func scrollRevealing(_ index: Int, from scroll: CGFloat) -> CGFloat {
        let pad = tabWidth * 0.55, x = slotX(index)
        var s = min(maxScroll, max(0, scroll))
        if x - pad < s { s = x - pad }
        if x + tabWidth + pad > s + capsuleWidth { s = x + tabWidth + pad - capsuleWidth }
        return min(maxScroll, max(0, s))
    }

    /// How strongly the two edges fade, 0…1.
    func fades(scroll: CGFloat) -> (left: CGFloat, right: CGFloat) {
        guard overflows else { return (0, 0) }
        return (clamp01(scroll / 24), clamp01((maxScroll - scroll) / 24))
    }

    /// Points per second while something dragged is held near an edge, negative to the left. The pointer counts from 44 pt
    /// inside the edge; `tab`, the span the dragged tab would have if the strip did not hold it back, once it is pushed
    /// 12 pt past it.
    func autoScrollSpeed(pointerX x: CGFloat, tab: ClosedRange<CGFloat>? = nil, scroll: CGFloat) -> CGFloat {
        guard overflows else { return 0 }
        let zone: CGFloat = 44, slack: CGFloat = 12, top: CGFloat = 900
        let left = max(zone - x, (tab.map { -$0.lowerBound } ?? 0) - slack)
        let right = max(x - capsuleWidth + zone, (tab.map { $0.upperBound - capsuleWidth } ?? 0) - slack)
        if left > 0, left >= right, scroll > 0 { return -top * min(1, left / zone) }
        if right > 0, right > left, scroll < maxScroll { return top * min(1, right / zone) }
        return 0
    }

    /// The order after the item at `from` was taken out and put back as number `to`.
    static func moved<T>(_ items: [T], from: Int, to: Int) -> [T] {
        guard items.indices.contains(from) else { return items }
        var out = items
        let item = out.remove(at: from)
        out.insert(item, at: min(out.count, max(0, to)))
        return out
    }
}

// MARK: - Drag state machine (pure)

/// A drag, from the press to its end. Points are in the strip's own coordinates.
struct TabDragMachine: Equatable, Sendable {
    enum State: Equatable, Sendable {
        case idle, pressed, reordering, outside
        /// Dropped outside; waiting to hear whether someone took the tab.
        case resolving
    }
    enum Step: Equatable, Sendable {
        case lifted, moved, left, returned, clicked, dropped, droppedOutside
        case cancelled(wasOutside: Bool)
    }

    static let startDistance: CGFloat = 5
    static let leaveDistance: CGFloat = 24
    /// Coming back needs to be nearer than leaving, so that the tab does not flicker at the border.
    static let returnDistance: CGFloat = 8
    /// Sideways the row still belongs to the strip for a while: a flick to the last place must not take the tab out.
    static let sideSlack: CGFloat = 80

    private(set) var state = State.idle
    private(set) var origin = CGPoint.zero
    /// false while nobody takes tabs. A lone tab may leave too: dropped at an edge it opens a new shell there.
    var canLeave = true

    mutating func press(at point: CGPoint) {
        state = .pressed
        origin = point
    }

    /// One event can do two things: a fast pull lifts the tab and takes it out.
    mutating func move(to p: CGPoint, strip: CGRect) -> [Step] {
        let dx = max(0, strip.minX - p.x, p.x - strip.maxX), dy = max(0, strip.minY - p.y, p.y - strip.maxY)
        let isOut = dy >= Self.leaveDistance || dx >= Self.sideSlack
        switch state {
        case .idle, .resolving: return []
        case .pressed:
            guard hypot(p.x - origin.x, p.y - origin.y) >= Self.startDistance else { return [] }
            guard isOut, canLeave else { state = .reordering; return [.lifted] }
            state = .outside
            return [.lifted, .left]
        case .reordering:
            guard isOut, canLeave else { return [.moved] }
            state = .outside
            return [.left]
        case .outside:
            guard dy <= Self.returnDistance, dx <= Self.sideSlack / 2 else { return [.moved] }
            state = .reordering
            return [.returned]
        }
    }

    mutating func release() -> Step? {
        defer { state = state == .outside ? .resolving : .idle }
        switch state {
        case .idle, .resolving: return nil
        case .pressed: return .clicked
        case .reordering: return .dropped
        case .outside: return .droppedOutside
        }
    }

    mutating func cancel() -> Step? {
        defer { state = .idle }
        switch state {
        case .idle: return nil
        case .pressed, .reordering: return .cancelled(wasOutside: false)
        case .outside, .resolving: return .cancelled(wasOutside: true)
        }
    }

    /// The answer to a drop outside. false when nothing was waiting for one.
    mutating func resolve() -> Bool {
        guard state == .resolving else { return false }
        state = .idle
        return true
    }
}

/// A tab pulled out of the strip, for whoever can take it.
public enum DragPhase: Sendable { case began, moved, ended, cancelled }

public struct TabDrag: Sendable {
    public var tabID: String
    public var phase: DragPhase
    public var windowPoint: CGPoint
    public init(tabID: String, phase: DragPhase, windowPoint: CGPoint) {
        self.tabID = tabID
        self.phase = phase
        self.windowPoint = windowPoint
    }
}

// MARK: - Motion

/// Switches for tests and captures.
@MainActor public enum ChromeMotion {
    /// 0.1 runs every chrome spring ten times slower.
    public static var timeScale = 1.0
    public static var reducedOverride: Bool?
    /// Increase Contrast; nil follows the system. Takes effect with the next `ChromeView.refreshStyle()`.
    public static var contrastOverride: Bool?
    /// Set to get one line of frame intervals per run of the display link.
    public static var report: ((String) -> Void)?
    static var isReduced: Bool { reducedOverride ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    /// Windows whose chrome moves only when a test says so (`advanceFrames`), also while they are never shown: what lies under
    /// a pointer at rest while the glass grows can then be looked at frame by frame. Per window, so tests that run beside
    /// each other keep their own clocks; other windows keep their display links.
    private static var clocks: [HandClock] = []

    @MainActor private final class HandClock {
        weak var window: NSWindow?
        var running: [Motion] = []
        /// Reduce Motion for this window's chrome; nil follows `reducedOverride` and the system.
        var reduced: Bool?
        init(_ window: NSWindow) { self.window = window }
    }

    /// `reduceMotion` pins Reduce Motion for the chrome of this window alone, whatever the system says: a test of the glass
    /// growing frame by frame runs the same on a Mac with Reduce Motion on (hosted CI runners have it on), and its twin with
    /// Reduce Motion runs beside it. nil follows `reducedOverride` and the system.
    static func framesByHand(in window: NSWindow, reduceMotion: Bool? = nil) {
        clocks.removeAll { $0.window == nil }
        let hand = clock(of: window) ?? HandClock(window)
        if !clocks.contains(where: { $0 === hand }) { clocks.append(hand) }
        hand.reduced = reduceMotion
    }

    /// Reduce Motion for the chrome in `window`: as its hand clock pins it, else as everywhere.
    static func isReduced(in window: NSWindow?) -> Bool { clock(of: window)?.reduced ?? isReduced }

    /// Steps every chrome spring of `window` by `seconds`, in frames of 1/120 s, as the display link would.
    static func advanceFrames(_ seconds: Double, in window: NSWindow) {
        guard let clock = clock(of: window) else { return }
        var left = seconds
        while left > 1e-9, !clock.running.isEmpty {
            let dt = min(left, 1.0 / 120)
            left -= dt
            for motion in clock.running { motion.tickByHand(dt) }
        }
    }

    private static func clock(of window: NSWindow?) -> HandClock? { window.flatMap { w in clocks.first { $0.window === w } } }

    fileprivate static func adopt(_ motion: Motion, window: NSWindow?) -> Bool {
        guard let clock = clock(of: window) else { return false }
        if !clock.running.contains(where: { $0 === motion }) { clock.running.append(motion) }
        return true
    }

    fileprivate static func release(_ motion: Motion) {
        for clock in clocks { clock.running.removeAll { $0 === motion } }
    }
}

/// A display link that exists only while something moves.
@MainActor final class Motion: NSObject {
    private weak var view: NSView?
    private let label: String
    private let step: (Double) -> Bool
    private var link: CADisplayLink?
    private var last: CFTimeInterval?
    private var stats: FrameStats?

    /// `step` advances by the given seconds and returns whether anything still moves.
    init(_ label: String, view: NSView, step: @escaping (Double) -> Bool) {
        self.label = label
        self.view = view
        self.step = step
    }

    var isRunning: Bool { link != nil || byHand }
    /// Stepped by a test (`ChromeMotion.advanceFrames`) instead of the display.
    private var byHand = false

    /// Off screen, or with Reduce Motion, everything arrives at once.
    func start() {
        guard link == nil, !byHand else { return }
        let reduced = ChromeMotion.isReduced(in: view?.window)
        if !reduced, ChromeMotion.adopt(self, window: view?.window) { byHand = true; return }
        guard let view, view.window?.isVisible == true, !reduced else { return finish() }
        let l = view.displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
        last = nil
        if ChromeMotion.report != nil {
            stats = FrameStats(label: label, expectedMs: 1000 / Double(max(1, view.window?.screen?.maximumFramesPerSecond ?? 60)))
        }
    }

    func finish() {
        stop()
        for _ in 0..<4 where !step(5) { break } // a step may start another movement, for example the fade after a landing
    }

    func stop() {
        if byHand { byHand = false; ChromeMotion.release(self) }
        link?.invalidate()
        link = nil
        if var stats {
            stats.durationMs = (CACurrentMediaTime() - stats.startedAt) * 1000
            ChromeMotion.report?(stats.line)
        }
        stats = nil
    }

    @objc private func tick(_ l: CADisplayLink) {
        if let last { stats?.add((l.targetTimestamp - last) * 1000) }
        let dt = last.map { min(0.034, max(0.001, l.targetTimestamp - $0)) } ?? l.duration
        last = l.targetTimestamp
        // One commit per frame, whatever the step touches.
        CATransaction.begin()
        let live = step(dt * ChromeMotion.timeScale)
        CATransaction.commit()
        if !live { stop() }
    }

    fileprivate func tickByHand(_ dt: Double) {
        guard byHand else { return }
        CATransaction.begin()
        let live = step(dt)
        CATransaction.commit()
        if !live { stop() }
    }
}

extension CALayer {
    /// A short spring for small things (icons). Starts from what is on screen, so it can be interrupted.
    func spring(_ keyPath: String, to value: Any, response: Double = 0.28, bounce: Double = 0.22) {
        let from = presentation()?.value(forKeyPath: keyPath) ?? self.value(forKeyPath: keyPath)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        setValue(value, forKeyPath: keyPath)
        CATransaction.commit()
        guard !MainActor.assumeIsolated({ ChromeMotion.isReduced }) else { return }
        let a = CASpringAnimation(perceptualDuration: response, bounce: bounce)
        a.keyPath = keyPath
        a.fromValue = from
        a.toValue = value
        a.duration = a.settlingDuration
        add(a, forKey: keyPath)
    }
}

// MARK: - Colours

/// Colours and weights of the glass controls (design B `#sheet` and `#sheet.lt`).
struct ChromeStyle {
    let dark: Bool
    let palette: ChromePalette
    let label: NSColor, label2: NSColor, label3: NSColor, separator: NSColor
    let fill: NSColor, fill2: NSColor
    let accent: NSColor, orange: NSColor, orangeText: NSColor, green: NSColor, red: NSColor
    /// On top of the orange, green and red marks.
    let onMark: NSColor
    /// Inside the lens, under its glass.
    let lensFill: NSColor
    /// The same on a large surface: light glass is already white there, so the chosen tile is darker, not brighter.
    let tileFill: NSColor
    /// Glass of the lifted tab and of the large surfaces.
    let liftTint: NSColor?, surfaceTint: NSColor?
    let liftFill: NSColor, chipFill: NSColor
    let shadow: Float

    @MainActor init(dark: Bool) {
        self.init(dark: dark, increaseContrast: ChromeMotion.contrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast)
    }

    init(dark: Bool, increaseContrast: Bool) {
        let p = ChromePalette.forDark(dark)
        let ink: CGFloat = dark ? 1 : 0
        self.dark = dark
        palette = p
        label = increaseContrast ? NSColor(white: ink, alpha: 1) : p.label
        label2 = increaseContrast ? NSColor(white: ink, alpha: 0.9) : p.label2
        label3 = NSColor(white: ink, alpha: increaseContrast ? 0.8 : 0.52)
        separator = increaseContrast ? NSColor(white: ink, alpha: 0.45) : p.separator
        fill = increaseContrast ? NSColor(white: ink, alpha: 0.18) : p.fill
        fill2 = NSColor(white: ink, alpha: (dark ? 0.17 : 0.11) + (increaseContrast ? 0.12 : 0))
        accent = p.accent
        orange = NSColor(hex: dark ? 0xFF9F0A : 0xFF9500)
        orangeText = p.orange
        green = NSColor(hex: dark ? 0x30D158 : 0x34C759)
        red = NSColor(hex: dark ? 0xFF453A : 0xFF3B30)
        onMark = NSColor(hex: 0x1B1000)
        lensFill = dark ? NSColor(white: 1, alpha: increaseContrast ? 0.26 : 0.07) : NSColor(white: 1, alpha: 0.82)
        liftTint = dark ? NSColor(white: 1, alpha: 0.07) : NSColor(white: 1, alpha: 0.55)
        surfaceTint = dark ? NSColor(white: 0.16, alpha: 0.16) : NSColor(white: 0.90, alpha: 0.10)
        tileFill = dark ? lensFill : NSColor(white: 0, alpha: increaseContrast ? 0.16 : 0.07)
        liftFill = dark ? NSColor(white: 0.5, alpha: 0.20) : NSColor(white: 1, alpha: 0.75)
        chipFill = dark ? NSColor(white: 0.26, alpha: 0.62) : NSColor(white: 1, alpha: 0.80)
        shadow = dark ? 0.5 : 0.26
    }
}

// MARK: - Icons

/// Outlines on an 18 x 18 grid, y down, as in the design. `CGPath` is immutable, only not marked `Sendable`.
enum GlyphPath {
    static func lines(_ points: [[CGPoint]]) -> CGPath {
        let p = CGMutablePath()
        for line in points { p.addLines(between: line) }
        return p
    }
    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    nonisolated(unsafe) static let cross = lines([[pt(5.2, 5.2), pt(12.8, 12.8)], [pt(12.8, 5.2), pt(5.2, 12.8)]])
    nonisolated(unsafe) static let plus = lines([[pt(9, 3.5), pt(9, 14.5)], [pt(3.5, 9), pt(14.5, 9)]])
    nonisolated(unsafe) static let chevron = lines([[pt(5, 7.2), pt(9, 11.2), pt(13, 7.2)]])
    nonisolated(unsafe) static let screen = CGPath(roundedRect: CGRect(x: 2, y: 3.5, width: 14, height: 11), cornerWidth: 2.6, cornerHeight: 2.6, transform: nil)

    nonisolated(unsafe) static let gear: CGPath = {
        let p = CGMutablePath()
        let teeth = 8, outer: CGFloat = 7.1, inner: CGFloat = 5.5, s: CGFloat = 0.785
        func at(_ a: CGFloat, _ r: CGFloat) -> CGPoint { CGPoint(x: 9 + cos(a) * r, y: 9 + sin(a) * r) }
        for i in 0..<teeth {
            let a = CGFloat(i) / CGFloat(teeth) * 2 * .pi - .pi / 2
            if i == 0 { p.move(to: at(a - s * 0.25, outer)) } else { p.addLine(to: at(a - s * 0.25, outer)) }
            p.addQuadCurve(to: at(a + s * 0.25, outer), control: at(a, outer + 0.35))
            p.addLine(to: at(a + s * 0.37, inner))
            p.addQuadCurve(to: at(a + s * 0.63, inner), control: at(a + s * 0.5, inner - 0.1))
        }
        p.closeSubpath()
        p.addEllipse(in: CGRect(x: 6.6, y: 6.6, width: 4.8, height: 4.8))
        return p
    }()

    /// Panes of a split tab in a 13 x 10 frame.
    static func panes(_ count: Int) -> CGPath {
        let p = CGMutablePath()
        p.addPath(CGPath(roundedRect: CGRect(x: 0.5, y: 0.5, width: 12, height: 9), cornerWidth: 2.2, cornerHeight: 2.2, transform: nil))
        func line(_ a: CGPoint, _ b: CGPoint) { p.move(to: a); p.addLine(to: b) }
        line(pt(6.5, 0.5), pt(6.5, 9.5))
        if count == 3 { line(pt(6.5, 5), pt(12.5, 5)) }
        if count >= 4 { line(pt(0.5, 5), pt(12.5, 5)) }
        return p
    }
}

/// An 18 x 18 canvas for `GlyphPath` outlines.
class GlyphLayer: CALayer {
    override init() {
        super.init()
        bounds = CGRect(x: 0, y: 0, width: 18, height: 18)
        isGeometryFlipped = true
    }
    override init(layer: Any) { super.init(layer: layer) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func shape(_ path: CGPath, stroke: CGFloat? = 1.5) -> CAShapeLayer {
        let s = CAShapeLayer()
        s.frame = CGRect(x: 0, y: 0, width: 18, height: 18)
        s.path = path
        s.lineCap = .round
        s.lineJoin = .round
        s.fillColor = nil
        s.lineWidth = stroke ?? 0
        addSublayer(s)
        return s
    }
}

/// Status icon of a tab: prompt, ring of light, or a filled mark. The island shows the same ones.
extension MarkLayer {
    func show(_ status: TabStatus, style: ChromeStyle, ink: NSColor) {
        let shape: MarkShape = switch status {
        case .idle: .prompt
        case .running(nil): .working
        case let .running(value?): .progress(value)
        case .waiting: .waiting
        case .done: .done
        case .failed: .failed
        }
        show(shape, colors: MarkColors(ink: ink, waiting: style.orange, done: style.green, failed: style.red,
                                       onWaiting: style.onMark, onDone: NSColor(hex: 0x04210C), onFailed: .white))
    }
}

// MARK: - One tab

/// Icon, title, pane glyph, words or dot, and the close mark. Draws no background: the lens and the glass do that.
final class TabCell: NSView {
    struct Look: Equatable {
        var selected = false, hovered = false, closeHovered = false, pressed = false
        var separator = false
        /// The chip of a tab on its way somewhere else: icon, title and panes only.
        var compact = false
        /// The name is being edited: only the icon stays.
        var naming = false
        /// The pointer is on the gauge, or the gauge's card is open.
        var gaugeHovered = false, gaugeActive = false
    }

    static let iconX: CGFloat = 9, titleX: CGFloat = 34
    static let closeZone: CGFloat = 28

    var x = Spring(0, response: 0.28, damping: 0.86)
    var w = Spring(0, response: 0.28, damping: 0.90)
    var alpha = Spring(1, response: 0.22, damping: 1)
    private(set) var item = TabItem("")
    private(set) var look = Look()
    var onPress: (() -> Void)?

    let glyph = MarkLayer(side: 18)
    /// The tool's mark, in the prompt's place.
    let toolMark = ToolMarkLayer(side: 18)
    private let gauge = LoadGauge()
    /// What the processes of the tab use; nil while nobody has looked.
    private(set) var load: TabLoad?
    private(set) var gaugePlace: GaugePlace?
    private let separator = CALayer(), pressedFill = CALayer()
    private let title = CATextLayer(), titleMask = CAGradientLayer()
    private let panes = CAShapeLayer(), paneNumber = CATextLayer()
    private let words = CATextLayer()
    private let dot = CALayer()
    private let closeDisc = CALayer(), closeMark = GlyphLayer()
    private lazy var closeShape = closeMark.shape(GlyphPath.cross, stroke: 1.9)
    private var titleWidth: CGFloat = 0, wordsWidth: CGFloat = 0
    /// Width of the tab once the strip is at rest. The text is chosen for it, so that it does not change on the way.
    var restWidth: CGFloat = 0
    /// What the title has now, after the close mark, the words, the dot or the gauge took theirs.
    private(set) var titleRoom: CGFloat = 0
    private var fit = TabTitleFit()
    private var style = ChromeStyle(dark: true, increaseContrast: false)

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        pressedFill.cornerCurve = .continuous
        title.truncationMode = .none
        title.fontSize = 13
        words.fontSize = 12
        words.alignmentMode = .right
        paneNumber.fontSize = 8
        paneNumber.alignmentMode = .center
        paneNumber.font = NSFont.systemFont(ofSize: 8, weight: .bold)
        panes.fillColor = nil
        panes.lineWidth = 1.1
        panes.isGeometryFlipped = true
        dot.cornerRadius = 3.5
        closeDisc.cornerRadius = 10
        titleMask.startPoint = CGPoint(x: 0, y: 0.5)
        titleMask.endPoint = CGPoint(x: 1, y: 0.5)
        titleMask.colors = [NSColor.black.cgColor, NSColor.black.cgColor, NSColor.clear.cgColor]
        _ = closeShape
        closeDisc.addSublayer(closeMark)
        for l in [pressedFill, separator, glyph, toolMark, title, panes, paneNumber, words, dot, gauge, closeDisc] { layer?.addSublayer(l) }
        glyph.view = self
        setAccessibilityElement(true)
        setAccessibilityRole(.radioButton)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func accessibilityPerformPress() -> Bool { onPress?(); return onPress != nil }

    func setScale(_ scale: CGFloat) {
        for l in [title, words, paneNumber] { l.contentsScale = scale }
        toolMark.setScale(scale)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        glyph.placed()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        glyph.placed()
    }

    func show(_ item: TabItem, look: Look, style: ChromeStyle, animated: Bool) {
        let first = self.item.title.isEmpty && self.item.id.isEmpty
        let toolBefore = showsTool
        self.item = item
        self.look = look
        self.style = style
        let bright = look.selected || look.hovered || item.isUnread || look.compact
        let ink = bright ? style.label : style.label2
        let titleFont = NSFont.systemFont(ofSize: 13, weight: look.selected || look.compact ? .semibold : .medium)
        let wordsFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: item.status == .waiting ? .semibold : .medium)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        words.string = item.trailing
        words.font = wordsFont
        wordsWidth = item.trailing.isEmpty ? 0 : ceil((item.trailing as NSString).size(withAttributes: [.font: wordsFont]).width) + 1
        let text = fit.text(of: item, room: restRoom)
        title.string = text
        title.font = titleFont
        titleWidth = ceil((text as NSString).size(withAttributes: [.font: titleFont]).width) + 1
        panes.path = GlyphPath.panes(item.paneCount)
        panes.isHidden = item.paneCount < 2
        paneNumber.isHidden = true
        CATransaction.commit()

        CATransaction.begin()
        if animated, !first { CATransaction.setAnimationDuration(0.16) } else { CATransaction.setDisableActions(true) }
        title.foregroundColor = ink.cgColor
        words.foregroundColor = (item.status == .waiting ? style.orangeText : style.label2).cgColor
        panes.strokeColor = style.label2.cgColor
        dot.backgroundColor = style.accent.cgColor
        separator.backgroundColor = style.separator.cgColor
        separator.opacity = look.separator ? 1 : 0
        pressedFill.backgroundColor = style.fill.cgColor
        pressedFill.opacity = look.selected || look.compact ? 0 : (look.pressed ? 1 : (look.hovered ? 0.55 : 0))
        closeShape.strokeColor = (look.closeHovered ? style.label : style.label2).cgColor
        closeDisc.backgroundColor = look.closeHovered ? style.fill2.cgColor : NSColor.clear.cgColor
        CATransaction.commit()
        glyph.show(item.status, style: style, ink: ink)
        toolMark.show(item.tool, ink: ink, animated: animated && !first)
        if animated, !first, toolBefore != showsTool { crossfadeIcon() }
        if let load { gauge.show(load, isPointedAt: look.gaugeHovered || look.gaugeActive, style: style) }

        setAccessibilityLabel(item.spokenTitle)
        setAccessibilityValue(look.selected ? 1 : 0)
        setAccessibilityHelp([item.trailing, item.isUnread ? PanelKitStrings.unread : "", item.status == .failed ? PanelKitStrings.failed : ""]
            .filter { !$0.isEmpty }.joined(separator: ", "))
        arrange()
    }

    /// The tool's mark stands in for the prompt; a ring or a disc says more and wins.
    var showsTool: Bool { item.tool != nil && item.status == .idle && toolMark.mark != nil }

    private func crossfadeIcon() {
        for l in [glyph, toolMark] as [CALayer] {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = l.presentation()?.opacity ?? l.opacity
            fade.duration = 0.2
            l.add(fade, forKey: "swap")
        }
    }

    func show(load: TabLoad?) {
        guard load != self.load else { return }
        // The title is chosen for the room the gauge may take (`restRoom`), which changes with a load coming or going and
        // with its heaviness, not with its level.
        let refit = load?.isHeavy != self.load?.isHeavy
        self.load = load
        if refit, !item.title.isEmpty || !item.id.isEmpty { return show(item, look: look, style: style, animated: false) }
        if let load { gauge.show(load, isPointedAt: look.gaugeHovered || look.gaugeActive, style: style) }
        arrange()
    }

    /// Room for the title that is there with and without the close mark and the gauge, so that the text stays the same under
    /// the pointer and when the tab is chosen.
    var restRoom: CGFloat {
        let panes: CGFloat = item.paneCount > 1 ? 20 : 0
        if look.compact { return Self.widestChip - Self.titleX - panes - 15 }
        let width = restWidth > 0 ? restWidth : bounds.width
        let words = wordsWidth > 0 && width >= 158 ? wordsWidth + 18 : 0
        let gauge = GaugePlace.restTrailing(width: width, load: load, wordsWidth: width >= 158 ? wordsWidth : 0, isWaiting: item.status == .waiting)
        return width - Self.titleX - panes - max(Self.closeZone, words, gauge)
    }

    /// The title in the length that is written now.
    var shownTitle: String { title.string as? String ?? "" }

    func crossfadeTitle() {
        let fade = CATransition()
        fade.duration = 0.22
        title.add(fade, forKey: "words")
    }

    private static let widestChip: CGFloat = 236
    /// Width of the compact chip.
    var chipWidth: CGFloat { min(Self.widestChip, Self.titleX + titleWidth + (item.paneCount > 1 ? 20 : 0) + 15) }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        arrange()
    }

    private func arrange() {
        let h = bounds.height, width = bounds.width
        guard h > 0 else { return }
        let showsClose = look.hovered && !look.compact && width >= 80
        // Below this width only the icon speaks (design `.nar`).
        var showsWords = wordsWidth > 0 && width >= 158 && !look.compact && !showsClose && !look.naming
        let showsDot = item.isUnread && !look.compact && !showsClose && !look.naming
        gaugePlace = GaugePlace.find(width: width, look: look, load: load, wordsWidth: showsWords ? wordsWidth : 0, isWaiting: item.status == .waiting, hasDot: showsDot)
        if gaugePlace?.hidesWords == true { showsWords = false }
        let trailing: CGFloat = gaugePlace?.trailing ?? (showsClose ? Self.closeZone : (showsDot ? 22 : (showsWords ? wordsWidth + 18 : 11)))
        let paneRoom: CGFloat = item.paneCount > 1 ? 20 : 0
        let room = max(0, width - Self.titleX - trailing - paneRoom)
        titleRoom = room
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        separator.frame = CGRect(x: 0, y: (h - 14) / 2, width: 1, height: 14)
        pressedFill.frame = bounds.insetBy(dx: 0.5, dy: 0)
        pressedFill.cornerRadius = h / 2
        glyph.position = CGPoint(x: Self.iconX + 9, y: h / 2)
        toolMark.position = glyph.position
        let icon = Float(clamp01((width - 12) / 20))
        glyph.opacity = showsTool ? 0 : icon
        toolMark.opacity = showsTool ? icon : 0
        title.frame = CGRect(x: Self.titleX, y: ((h - 16) / 2).rounded(), width: room, height: 16)
        if titleWidth > room, room > 1 {
            titleMask.frame = CGRect(x: 0, y: 0, width: room, height: 16)
            titleMask.locations = [0, NSNumber(value: Double(max(0, 1 - 16 / room))), 1]
            title.mask = titleMask
        } else {
            title.mask = nil
        }
        panes.frame = CGRect(x: Self.titleX + min(titleWidth, room) + 6, y: (h - 10) / 2, width: 13, height: 10)
        words.frame = CGRect(x: width - (gaugePlace == nil ? 11 : GaugePlace.wordsEnd) - wordsWidth, y: ((h - 15) / 2).rounded(), width: wordsWidth, height: 15)
        dot.frame = CGRect(x: width - 19, y: (h - 7) / 2, width: 7, height: 7)
        closeDisc.frame = CGRect(x: width - 25, y: (h - 20) / 2, width: 20, height: 20)
        closeMark.bounds = CGRect(x: 0, y: 0, width: 18, height: 18)
        closeMark.position = CGPoint(x: 10, y: 10)
        closeMark.setAffineTransform(CGAffineTransform(scaleX: 14.0 / 18, y: 14.0 / 18))
        title.opacity = look.naming ? 0 : 1
        panes.opacity = look.naming ? 0 : 1
        words.opacity = showsWords ? 1 : 0
        dot.opacity = showsDot ? 1 : 0
        closeDisc.opacity = showsClose ? 1 : 0
        if let gaugePlace { gauge.position = CGPoint(x: width - gaugePlace.fromRight, y: h / 2) }
        CATransaction.commit()
        let gaugeOpacity: Float = gaugePlace == nil ? 0 : 1
        if gauge.opacity != gaugeOpacity { gauge.opacity = gaugeOpacity } // fades on its own
    }
}

// MARK: - The tab in the hand

/// The tab under the pointer: glass that stands above the strip, and the compact chip once it has left it.
/// Its centre is the pointer's place plus an offset that springs to zero, so it never lags and never jumps.
final class LiftedTab: NSView {
    let key: String
    let cell = TabCell()
    private let glass = NSGlassEffectView()
    private let fill = ColorView()
    private let shadowLayer = CALayer(), shadowCut = CAShapeLayer()
    static let margin: CGFloat = 46

    /// Where the centre belongs, in the overlay's coordinates.
    var target = CGPoint.zero
    private var ox = Spring(0, response: 0.26, damping: 0.78), oy = Spring(0, response: 0.26, damping: 0.78)
    private var w: Spring, h: Spring
    private(set) var lift = Spring(0, response: 0.22, damping: 0.72)
    private(set) var fade = Spring(1, response: 0.16, damping: 1)

    init(key: String, size: CGSize, style: ChromeStyle) {
        self.key = key
        w = Spring(size.width, response: 0.28, damping: 0.80)
        h = Spring(size.height, response: 0.26, damping: 0.78)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(shadowLayer)
        shadowLayer.mask = shadowCut
        shadowCut.fillRule = .evenOdd
        shadowLayer.shadowColor = NSColor.black.cgColor
        shadowLayer.shadowRadius = 15
        shadowLayer.shadowOffset = CGSize(width: 0, height: -7)
        glass.style = .clear // the brightest edge; `fill` gives it the body to read a title on
        let content = NSView()
        content.addSubview(fill)
        content.addSubview(cell)
        glass.contentView = content
        addSubview(glass)
        apply(style)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Out in the panel there is text behind the title, so the chip needs more body than the tab above the strip.
    var isChip = false { didSet { if isChip != oldValue { paintFill() } } }
    private var style: ChromeStyle?

    private func paintFill() {
        guard let style else { return }
        fill.color = isChip ? style.chipFill : style.liftFill
    }

    func apply(_ style: ChromeStyle) {
        self.style = style
        glass.tintColor = style.liftTint
        paintFill()
        shadowLayer.shadowOpacity = style.shadow
    }

    var center: CGPoint { CGPoint(x: target.x + ox.value, y: target.y + oy.value) }

    /// Changes what the tab follows, without moving it: the difference becomes the offset that springs away.
    func retarget(_ point: CGPoint, response: Double = 0.26, damping: Double = 0.78) {
        let c = center
        target = point
        ox.jump(to: c.x - point.x)
        oy.jump(to: c.y - point.y)
        ox.animate(to: 0, response: response, damping: damping)
        oy.animate(to: 0, response: response, damping: damping)
    }

    func resize(to size: CGSize, lift l: Double) {
        w.animate(to: size.width)
        h.animate(to: size.height)
        lift.animate(to: l)
    }

    func dissolve() { fade.animate(to: 0) }
    var isGone: Bool { fade.target == 0 && fade.value < 0.02 }
    var isAtRest: Bool { !(ox.isLive || oy.isLive || w.isLive || h.isLive || lift.isLive) }
    /// Near enough to its slot to hand over to the lens.
    var isHome: Bool { abs(ox.value) < 0.4 && abs(oy.value) < 0.4 && abs(ox.velocity) < 12 && lift.value < 0.03 }

    func step(_ dt: Double) -> Bool {
        let live = [ox.step(dt), oy.step(dt), w.step(dt), h.step(dt), lift.step(dt), fade.step(dt)].contains(true)
        paint()
        return live
    }

    func paint() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let m = Self.margin, c = center
        let gone = 1 - CGFloat(1 - fade.value) * 0.12
        let size = CGSize(width: CGFloat(max(40, w.value)) * gone, height: CGFloat(max(20, h.value)) * gone)
        frame = CGRect(x: c.x - size.width / 2 - m, y: c.y - size.height / 2 - m, width: size.width + 2 * m, height: size.height + 2 * m)
        let g = CGRect(x: m, y: m, width: size.width, height: size.height)
        glass.frame = g
        glass.cornerRadius = size.height / 2
        glass.contentView?.frame = glass.bounds
        fill.frame = glass.bounds
        fill.cornerRadius = size.height / 2
        cell.frame = glass.bounds
        alphaValue = clamp01(CGFloat(fade.value))
        shadowLayer.frame = bounds
        let shape = CGPath(roundedRect: g, cornerWidth: size.height / 2, cornerHeight: size.height / 2, transform: nil)
        shadowLayer.shadowPath = shape
        shadowLayer.opacity = Float(clamp01(CGFloat(lift.value)))
        // The shadow only outside the glass: under it, it would grey the glass.
        let cut = CGMutablePath()
        cut.addRect(bounds)
        cut.addPath(shape)
        shadowCut.path = cut
        CATransaction.commit()
    }
}

// MARK: - The strip

/// Tabs inside the glass capsule: a lens whose two edges travel on different springs, tabs that can be dragged to
/// another place or out of the strip, and scrolling with faded edges when they do not all fit.
public final class TabStripView: NSView {
    public private(set) var tabs: [TabItem] = []
    public private(set) var selected = 0
    /// A click on a tab. Fires on release, so that a drag does not change what is on screen.
    public var onSelect: ((Int) -> Void)?
    public var onClose: ((Int) -> Void)?
    /// Once, on drop. `to` is the tab's index in the new order.
    public var onMove: ((_ from: Int, _ to: Int) -> Void)?
    /// A tab outside the strip. After `.ended`, answer with `completeDragOut(accepted:)`; without an answer it goes back.
    public var onDragOut: ((TabDrag) -> Void)?
    /// Another name for a tab, as it was typed; nil takes its name away. Without a listener tabs cannot be renamed.
    public var onRename: ((_ tabID: String, _ name: String?) -> Void)?
    /// The name field had the keyboard and is gone: it belongs to the terminal again.
    public var onRenameEnd: (() -> Void)?
    /// The menu for a right click (or ⌃ click) on a tab.
    public var menuForTab: ((Int) -> NSMenu?)?
    private(set) var layoutInfo = TabStripLayout(count: 0, room: 0)

    /// The glass around the strip follows these; the chrome reads them on every frame.
    private(set) var capsuleWidth = Spring(134, response: 0.28, damping: 0.90)
    private(set) var counter = Spring(0, response: 0.26, damping: 0.90)
    var onGeometry: (() -> Void)?
    /// Tabs, states or scrolling changed: counter, badge and list.
    var onContent: (() -> Void)?
    /// The tab under the pointer, with its rectangle in this view, for the tip.
    var onHover: ((_ index: Int, _ rect: CGRect) -> Void)?
    var onHoverEnd: (() -> Void)?
    var onPress: (() -> Void)?
    var onGauge: ((GaugeEvent) -> Void)?
    /// The tab whose card is open.
    var gaugeCard: String? { didSet { if gaugeCard != oldValue { refreshGauges() } } }
    private var loads: [String: TabLoad] = [:]
    private var hoveredGauge = false
    private var pressedGauge: String?
    /// VoiceOver's gauge buttons by cell key, kept while their tab is there.
    private var gaugeElements: [String: GaugeElement] = [:]
    /// Where the lifted tab is drawn: above everything.
    weak var overlay: NSView?

    private(set) var style: ChromeStyle
    private var room: CGFloat = 600
    private var held: CGFloat?

    private struct Drag {
        let key: String
        /// Where the pointer took the tab, 0…1 of its width.
        let grab: CGFloat
        var slot: Int?
        var windowPoint: CGPoint
        var pointer: CGPoint
    }

    private let clip = NSView()
    private let fadeMask = CAGradientLayer()
    private let lensGlass = NSGlassEffectView()
    private let lensFill = ColorView(cornerRadius: PanelMetrics.lensRadius)
    private let well = ColorView(cornerRadius: PanelMetrics.lensRadius)
    private let focusRing = ColorView(cornerRadius: PanelMetrics.lensRadius + 1)
    private var keys: [String] = []
    private var nextKey = 0
    private var cells: [String: TabCell] = [:]
    private var leaving: [TabCell] = []
    private var left = Spring(3, response: 0.28, damping: 0.86), right = Spring(131, response: 0.28, damping: 0.86)
    private var lensAlpha = Spring(1, response: 0.18, damping: 1)
    private var lensKey: String?
    private var scroll = Spring(0, response: 0.30, damping: 0.95)
    private var overscroll: CGFloat = 0
    private var wellAlpha = Spring(0, response: 0.2, damping: 1), wellX = Spring(3, response: 0.28, damping: 0.86)

    private var machine = TabDragMachine()
    private var drag: Drag?
    private var lifted: LiftedTab?
    /// Taken by someone else; hidden until the next `update` says what became of it.
    private var taken: String?
    private var insertion: Int?
    private var insertionPointer: CGPoint?
    private var pressedKey: String?
    private var hoveredKey: String?, hoveredClose = false
    /// The tab whose tip was shown or skipped; a new one needs a new tab.
    private var tipKey: String?
    private var pressedClose: String?
    private var pointer: CGPoint?
    private var lastClicked: String?
    private var naming: TabNameField?
    private var escapeMonitor: Any?
    private lazy var motion = Motion("tabs", view: self) { [weak self] in self?.step($0) ?? false }

    init(style: ChromeStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        clip.wantsLayer = true
        clip.clipsToBounds = true
        clip.layer?.cornerRadius = PanelMetrics.capsuleRadius
        fadeMask.startPoint = CGPoint(x: 0, y: 0.5)
        fadeMask.endPoint = CGPoint(x: 1, y: 0.5)
        lensGlass.style = .clear
        lensGlass.cornerRadius = PanelMetrics.lensRadius
        lensGlass.contentView = lensFill
        for v in [lensGlass, well, clip, focusRing] as [NSView] { addSubview(v) }
        well.borderWidth = 1
        well.alphaValue = 0
        focusRing.borderWidth = 2
        focusRing.isHidden = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.tabGroup)
        setAccessibilityLabel(PanelKitStrings.tabs)
        applyStyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard frame.contains(point), !isHidden else { return nil }
        return superview.flatMap { naming?.hitTest(convert(point, from: $0)) } ?? self
    }

    // MARK: content

    /// Shows `items`. The lens slides to `selected`, closed tabs shrink away and new ones grow, unless `animated` is false.
    /// Safe to call at any time, also in the middle of a drag.
    public func update(_ items: [TabItem], selected sel: Int, animated: Bool = true) {
        let newSelection = min(max(0, sel), max(0, items.count - 1))
        guard items != tabs || newSelection != selected || taken != nil else { return }
        let oldKey = selectedKey, oldCount = tabs.count
        let known = Set(keys)
        keys = Self.keys(for: items, reusing: keys) { nextKey += 1; return "#\(nextKey)" }
        tabs = items
        selected = newSelection
        taken = nil
        let current = Set(keys)
        for key in known.subtracting(current) { retire(key) }
        if let key = drag?.key ?? pressedKey, !current.contains(key) {
            // Dropped outside and already gone from the tabs: whoever took it says so this way.
            if machine.state == .resolving { completeDragOut(accepted: true) } else { abandonDrag() }
        }
        let added = keys.filter { cells[$0] == nil }
        for key in added {
            let cell = TabCell()
            cell.setScale(window?.backingScaleFactor ?? 2)
            cell.onPress = { [weak self] in
                guard let self, let i = self.keys.firstIndex(of: key) else { return }
                self.onSelect?(i)
            }
            cells[key] = cell
            clip.addSubview(cell)
        }
        relayout(animated: animated && !known.isEmpty, travel: selectedKey != oldKey, added: Set(added))
        if selectedKey != oldKey || items.count > oldCount { reveal(animated: animated) }
        refreshHover()
        onContent?()
        motion.start()
    }

    /// Keeps every named tab's key; unnamed tabs keep the key of their position.
    static func keys(for items: [TabItem], reusing old: [String], fresh: () -> String) -> [String] {
        var used = Set<String>()
        return items.enumerated().map { i, item in
            var key = item.id
            if key.isEmpty { key = old.indices.contains(i) && old[i].hasPrefix("#") ? old[i] : fresh() }
            while !used.insert(key).inserted { key = fresh() } // two tabs with one id must not share a cell
            return key
        }
    }

    /// The lifted tab, unless it is only fading away.
    private var inHand: LiftedTab? { lifted.flatMap { $0.fade.target == 0 ? nil : $0 } }
    private var selectedKey: String? { keys.indices.contains(selected) ? keys[selected] : nil }
    private func tabID(_ key: String) -> String {
        guard let i = keys.firstIndex(of: key) else { return key }
        return tabs[i].id.isEmpty ? String(i) : tabs[i].id
    }

    /// Slots from left to right; nil is the gap for something that is being dragged here.
    private var order: [String?] {
        var o: [String?] = keys.filter { $0 != taken && $0 != drag?.key }
        if let drag, let slot = drag.slot { o.insert(drag.key, at: min(slot, o.count)) }
        if let insertion { o.insert(nil, at: min(insertion, o.count)) }
        return o
    }

    private func retire(_ key: String) {
        if naming?.key == key { endRename(keep: false) }
        gaugeElements[key] = nil
        guard let cell = cells.removeValue(forKey: key) else { return }
        cell.w.animate(to: 0)
        cell.alpha.animate(to: 0)
        leaving.append(cell)
        if lifted?.key == key { lifted?.dissolve() }
    }

    /// Room from the capsule's left edge to the right edge of the + button.
    func setRoom(_ room: CGFloat, animated: Bool) {
        guard room != self.room || !animated else { return }
        self.room = room
        relayout(animated: animated, travel: false)
        reveal(animated: animated)
        if animated { motion.start() } else if !motion.isRunning { paint() }
    }

    private func relayout(animated: Bool, travel: Bool, added: Set<String> = []) {
        let order = order
        let old = layoutInfo
        let l = TabStripLayout(count: order.count, room: room, held: held)
        layoutInfo = l
        func set(_ s: inout Spring, _ v: CGFloat) { if animated { s.animate(to: v) } else { s.jump(to: v) } }
        var previous: String?
        for (i, key) in order.enumerated() {
            let x = l.slotX(i)
            guard let key else { set(&wellX, x); previous = nil; continue }
            guard let cell = cells[key] else { continue }
            if added.contains(key), animated {
                cell.x.jump(to: x)
                cell.w.jump(to: 0)
                cell.alpha.jump(to: 0)
            }
            if cell.w.value == 0, animated { cell.x.jump(to: x) }
            if key == drag?.key { cell.x.jump(to: x); cell.w.jump(to: l.tabWidth) } else {
                set(&cell.x, x)
                set(&cell.w, l.tabWidth)
            }
            cell.alpha.animate(to: 1)
            let separated = i > 0 && key != selectedKey && previous != nil && previous != selectedKey
                && key != inHand?.key && previous != inHand?.key
            show(key, separator: separated)
            previous = key
        }
        for (key, cell) in cells where !order.contains(key) { cell.alpha.jump(to: 0); cell.w.jump(to: 0) } // pulled out of the strip
        for cell in leaving where cell.w.target == 0 { // shrinks towards the tab that takes its place
            let i = min(order.count, max(0, Int(((cell.x.value - TabStripLayout.edge) / max(1, old.tabWidth)).rounded())))
            cell.x.animate(to: l.slotX(i))
        }
        set(&capsuleWidth, l.capsuleWidth)
        set(&counter, l.overflows ? 1 : 0)
        if scroll.target > l.maxScroll { set(&scroll, l.maxScroll) }
        wellAlpha.animate(to: insertion == nil ? 0 : 1)
        moveLens(order: order, animated: animated, travel: travel)
    }

    private func show(_ key: String, separator: Bool? = nil) {
        guard let cell = cells[key], let i = keys.firstIndex(of: key) else { return }
        var look = TabCell.Look()
        look.selected = key == selectedKey
        look.naming = naming?.key == key && isRenaming
        look.hovered = key == hoveredKey && drag == nil && !look.naming
        look.closeHovered = look.hovered && hoveredClose
        look.gaugeHovered = look.hovered && hoveredGauge
        look.gaugeActive = gaugeCard == tabs[i].id && gaugeCard != nil
        look.pressed = key == pressedKey && key != pressedGauge
        look.separator = separator ?? cell.look.separator
        cell.restWidth = layoutInfo.tabWidth
        cell.show(load: loads[tabs[i].id])
        cell.show(tabs[i], look: look, style: style, animated: true)
        if let lifted, lifted.key == key {
            look.hovered = false
            look.separator = false
            look.pressed = false
            look.compact = drag?.key == key && drag?.slot == nil
            lifted.cell.restWidth = layoutInfo.tabWidth
            lifted.cell.show(tabs[i], look: look, style: style, animated: true)
        }
    }

    private func moveLens(order: [String?], animated: Bool, travel: Bool) {
        let key = selectedKey.flatMap { $0 == inHand?.key || !order.contains($0) ? nil : $0 }
        guard let key, let i = order.firstIndex(of: key) else {
            lensKey = nil
            lensAlpha.jump(to: 0) // the lifted tab is the lens now
            return
        }
        let x = layoutInfo.slotX(i), end = x + layoutInfo.tabWidth
        if !animated || lensKey == nil {
            if lensKey == nil, animated { lensAlpha.jump(to: 0) }
            left.jump(to: x)
            right.jump(to: end)
        } else if travel {
            // The edge in front runs ahead, the other one follows: the lens stretches and closes up again.
            let movingRight = x > left.value
            left.animate(to: x, response: movingRight ? 0.30 : 0.20, damping: 0.82)
            right.animate(to: end, response: movingRight ? 0.20 : 0.30, damping: 0.82)
        } else if left.target != x || right.target != end {
            left.animate(to: x, response: 0.28, damping: 0.86)
            right.animate(to: end, response: 0.28, damping: 0.86)
        }
        lensKey = key
        lensAlpha.animate(to: 1)
        if !animated { lensAlpha.jump(to: 1) }
    }

    private func reveal(animated: Bool) {
        guard drag == nil, let key = selectedKey, let i = order.firstIndex(of: key) else { return }
        let s = layoutInfo.scrollRevealing(i, from: scroll.target)
        if animated { scroll.animate(to: s, response: 0.30, damping: 0.95) } else { scroll.jump(to: s) }
    }

    // MARK: frames

    private func step(_ dt: Double) -> Bool {
        var live = [left.step(dt), right.step(dt), lensAlpha.step(dt), scroll.step(dt), capsuleWidth.step(dt),
                    counter.step(dt), wellAlpha.step(dt), wellX.step(dt)].contains(true)
        for cell in cells.values { if [cell.x.step(dt), cell.w.step(dt), cell.alpha.step(dt)].contains(true) { live = true } }
        leaving.removeAll { cell in
            let moving = [cell.x.step(dt), cell.w.step(dt), cell.alpha.step(dt)].contains(true)
            if moving, cell.w.value > 1 { live = true; return false }
            cell.removeFromSuperview()
            return true
        }
        if autoScroll(dt) { live = true }
        if let naming {
            if naming.step(dt) { live = true }
            if naming.isGone { naming.remove(); self.naming = nil }
        }
        if let lifted {
            if drag == nil, taken != lifted.key, let home = home(of: lifted.key) { lifted.target = home }
            if lifted.step(dt) { live = true }
            if drag == nil, inHand != nil, lifted.isHome { land(lifted); live = true }
            if lifted.isGone { lifted.removeFromSuperview(); self.lifted = nil; live = true }
        }
        paint()
        return live
    }

    private func paint() {
        place()
        onGeometry?()
    }

    private func place() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let h = bounds.height > 0 ? bounds.height : PanelMetrics.chromeHeight
        let inset = PanelMetrics.lensInset, s = CGFloat(scroll.value) + overscroll
        let width = CGFloat(capsuleWidth.value)
        clip.frame = CGRect(x: 0, y: 0, width: width, height: h)
        for cell in leaving + Array(cells.values) {
            cell.frame = CGRect(x: cell.x.value - s, y: inset, width: max(0, cell.w.value), height: h - 2 * inset)
            cell.alphaValue = clamp01(cell.alpha.value)
        }
        if let inHand, let cell = cells[inHand.key] { cell.alphaValue = 0 }
        // Scrolled to the edge, the lens is pressed flat against it instead of being cut off.
        let a = max(inset, CGFloat(left.value) - s), b = min(width - inset, CGFloat(right.value) - s)
        let lw = max(0, b - a)
        lensGlass.frame = CGRect(x: min(a, width - inset - lw), y: inset, width: lw, height: h - 2 * inset)
        lensFill.frame = lensGlass.bounds
        lensGlass.alphaValue = clamp01(lensAlpha.value) * clamp01((lw - 8) / 22)
        lensGlass.isHidden = lensKey == nil || tabs.isEmpty
        well.frame = CGRect(x: wellX.value - s + 1, y: inset + 1, width: layoutInfo.tabWidth - 2, height: h - 2 * inset - 2)
        well.alphaValue = clamp01(wellAlpha.value)
        focusRing.frame = lensGlass.frame.insetBy(dx: -1, dy: -1)
        if let naming, let cell = cells[naming.key] {
            // Held inside the capsule, as the lens is.
            let x = min(max(inset, cell.frame.minX), max(inset, width - inset - cell.frame.width))
            naming.place(CGRect(x: x, y: inset, width: cell.frame.width, height: h - 2 * inset))
            if naming.key == lensKey { lensGlass.alphaValue *= 1 - naming.presence }
        }
        paintFades(width: width, scroll: s)
        CATransaction.commit()
        MarkClock.shared.look() // a ring may have been scrolled into sight
    }

    private func paintFades(width: CGFloat, scroll s: CGFloat) {
        let f = layoutInfo.fades(scroll: s)
        guard f.left > 0 || f.right > 0, width > 80 else { clip.layer?.mask = nil; return }
        fadeMask.frame = CGRect(x: 0, y: 0, width: width, height: max(1, clip.bounds.height))
        let solid = NSColor.black.cgColor
        fadeMask.colors = [NSColor.black.withAlphaComponent(1 - f.left).cgColor, solid, solid, NSColor.black.withAlphaComponent(1 - f.right).cgColor]
        fadeMask.locations = [2 / width, 36 / width, 1 - 36 / width, 1 - 2 / width].map { NSNumber(value: Double($0)) }
        if clip.layer?.mask !== fadeMask { clip.layer?.mask = fadeMask }
    }

    public override func layout() {
        super.layout()
        place() // not `paint`: the glass around us is laid out by the chrome, and must not be touched from in here
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        let s = window?.backingScaleFactor ?? 2
        cells.values.forEach { $0.setScale(s) }
        lifted?.cell.setScale(s)
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { abandonDrag(); motion.stop() }
    }

    func apply(_ style: ChromeStyle) {
        self.style = style
        applyStyle()
        for key in keys { show(key) }
        lifted?.apply(style)
        naming?.apply(style)
    }

    private func applyStyle() {
        lensFill.color = style.lensFill
        lensGlass.tintColor = style.dark ? nil : NSColor(white: 1, alpha: 0.5)
        well.color = style.fill
        well.borderColor = style.separator
        focusRing.borderColor = style.accent
    }

    // MARK: hidden tabs that want attention

    /// The most urgent state among tabs that are scrolled out of sight.
    var hiddenAttention: TabStatus? {
        guard layoutInfo.overflows else { return nil }
        let s = CGFloat(scroll.target), w = layoutInfo.tabWidth
        let hidden = order.enumerated().compactMap { i, key -> TabStatus? in
            let mid = layoutInfo.slotX(i) + w / 2 - s
            guard let key, mid < 0 || mid > layoutInfo.capsuleWidth, let t = keys.firstIndex(of: key) else { return nil }
            return tabs[t].status
        }
        return hidden.contains(.waiting) ? .waiting : (hidden.contains(.failed) ? .failed : nil)
    }

    // MARK: hover

    private func tab(at p: CGPoint) -> (key: String, close: Bool, gauge: Bool)? {
        guard p.x >= 0, p.x <= CGFloat(capsuleWidth.value), p.y >= 0, p.y <= bounds.height else { return nil }
        let order = order
        guard let i = layoutInfo.slot(atContentX: p.x + CGFloat(scroll.value)), i < order.count, let key = order[i] else { return nil }
        let fromRight = layoutInfo.slotX(i + 1) - CGFloat(scroll.value) - p.x
        // Only around the dial (`GaugePlace.target`), clear of the close mark. The tab being named shows no gauge: that place
        // belongs to the name field.
        let gauge = layoutInfo.tabWidth >= GaugePlace.roomy && fromRight > TabCell.closeZone && GaugePlace.target.contains(fromRight)
            && abs(p.y - bounds.midY) <= GaugePlace.targetHalfHeight && cells[key]?.load != nil && !(isRenaming && naming?.key == key)
        return (key, layoutInfo.tabWidth >= 80 && fromRight <= TabCell.closeZone, gauge)
    }

    private func refreshHover() {
        let hit = drag == nil ? pointer.flatMap { tab(at: $0) } : nil
        let oldKey = hoveredKey
        let gauge = hit?.gauge ?? false
        guard hit?.key != hoveredKey || (hit?.close ?? false) != hoveredClose || gauge != hoveredGauge else { return }
        defer { onGauge?(gauge ? hit.map { .over(tabID($0.key)) } ?? .off : .off) }
        hoveredKey = hit?.key
        hoveredClose = hit?.close ?? false
        hoveredGauge = gauge
        for key in Set([oldKey, hoveredKey].compactMap { $0 }) { show(key) }
        if hoveredKey == nil { tipKey = nil; onHoverEnd?() }
    }

    /// A tip is asked for only by the pointer moving onto a tab, not by tabs that slide under a pointer at rest.
    private func offerTip() {
        guard !isRenaming, let key = hoveredKey, key != tipKey, let i = keys.firstIndex(of: key), let slot = order.firstIndex(of: key) else { return }
        tipKey = key
        guard !hoveredGauge else { return } // the gauge has a card of its own
        onHover?(i, CGRect(x: layoutInfo.slotX(slot) - CGFloat(scroll.value), y: 0, width: layoutInfo.tabWidth, height: bounds.height))
    }

    private func point(_ event: NSEvent) -> CGPoint { convert(event.locationInWindow, from: nil) }

    public override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }
    public override func mouseMoved(with event: NSEvent) {
        pointer = point(event)
        refreshHover()
        offerTip()
    }
    public override func mouseExited(with event: NSEvent) {
        pointer = nil
        refreshHover()
        if held != nil { // the pointer is done closing tabs: the rest may use the room
            held = nil
            relayout(animated: true, travel: false)
            motion.start()
        }
    }

    // MARK: mouse

    public override func menu(for event: NSEvent) -> NSMenu? {
        guard drag == nil, let hit = tab(at: point(event)), let index = keys.firstIndex(of: hit.key) else { return nil }
        return menuForTab?(index)
    }

    public override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control), let menu = menu(for: event) { return NSMenu.popUpContextMenu(menu, with: event, for: self) }
        onPress?()
        pointer = point(event)
        refreshHover()
        tipKey = hoveredKey
        pressedClose = nil
        guard machine.state == .idle, let p = pointer, let hit = tab(at: p) else { return }
        // The close mark is visible only under the pointer, so a click there always means "close".
        if hit.close, hoveredKey == hit.key { pressedClose = hit.key; return }
        machine.canLeave = onDragOut != nil
        machine.press(at: p)
        pressedKey = hit.key
        pressedGauge = hit.gauge ? hit.key : nil
        show(hit.key)
    }

    public override func mouseDragged(with event: NSEvent) {
        guard pressedKey != nil || drag != nil else { return }
        let p = point(event)
        pointer = p
        for s in machine.move(to: p, strip: CGRect(x: 0, y: 0, width: capsuleWidth.value, height: bounds.height)) {
            switch s {
            case .lifted: lift(at: p, windowPoint: event.locationInWindow)
            case .moved: follow(p, windowPoint: event.locationInWindow)
            case .left: leave(p, windowPoint: event.locationInWindow)
            case .returned: comeBack(p, windowPoint: event.locationInWindow)
            case .clicked, .dropped, .droppedOutside, .cancelled: break
            }
        }
    }

    public override func mouseUp(with event: NSEvent) {
        pointer = point(event)
        if let key = pressedClose {
            pressedClose = nil
            guard let p = pointer, let hit = tab(at: p), hit.close, hit.key == key, let i = keys.firstIndex(of: key) else { return }
            if !layoutInfo.overflows { held = layoutInfo.tabWidth }
            onClose?(i)
            return
        }
        guard let step = machine.release() else { return }
        switch step {
        case .clicked:
            let key = pressedKey, onGaugeMark = pressedGauge != nil
            pressedKey = nil
            pressedGauge = nil
            guard let key, let i = keys.firstIndex(of: key) else { return }
            show(key)
            // A click on the gauge is the card's, also as half of a double click: it names nothing.
            if onGaugeMark { lastClicked = nil; onGauge?(.clicked(tabID(key))); return }
            onSelect?(i)
            // Two quick clicks can also mean two tabs.
            let isSecond = event.clickCount == 2 && lastClicked == key
            lastClicked = event.clickCount == 1 ? key : nil
            if isSecond, let i = keys.firstIndex(of: key) { beginRename(at: i) }
        case .dropped: drop()
        case .droppedOutside:
            guard let drag else { return }
            stopEscapeMonitor()
            let id = tabID(drag.key)
            onDragOut?(TabDrag(tabID: id, phase: .ended, windowPoint: event.locationInWindow))
            if onDragOut == nil { completeDragOut(accepted: false) }
            // Nobody answered: the tab must not stay in the air.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(1))
                if self?.drag?.key == drag.key { self?.completeDragOut(accepted: false) }
            }
        case .lifted, .moved, .left, .returned, .cancelled: break
        }
    }

    public override func otherMouseUp(with event: NSEvent) {
        if event.buttonNumber == 2, drag == nil, let hit = tab(at: point(event)), let i = keys.firstIndex(of: hit.key) {
            if !layoutInfo.overflows { held = layoutInfo.tabWidth }
            onClose?(i)
        }
    }

    // MARK: names

    public var isRenaming: Bool { naming.map { !$0.isOver } ?? false }

    /// Edits the title of a tab in its place.
    public func beginRename(at index: Int) {
        guard tabs.indices.contains(index), drag == nil, let window, onRename != nil else { return }
        endRename(keep: true)
        naming?.remove()
        let field = TabNameField(key: keys[index], item: tabs[index], shown: cells[keys[index]]?.shownTitle ?? tabs[index].title, style: style)
        field.onEnd = { [weak self] keep, hasKeyboard in self?.endRename(keep: keep, hasKeyboard: hasKeyboard) }
        naming = field
        // The gauge gives way to the name field, and its card with it.
        onGauge?(.disturbed)
        addSubview(field.glass, positioned: .below, relativeTo: clip)
        addSubview(field.text, positioned: .above, relativeTo: clip)
        show(field.key)
        onHoverEnd?()
        if let slot = order.firstIndex(of: field.key) { scroll.animate(to: layoutInfo.scrollRevealing(slot, from: scroll.target)) }
        place()
        window.makeFirstResponder(field.text)
        field.text.currentEditor()?.selectAll(nil)
        field.paintEditor()
        motion.start()
    }

    /// Ends the editing of a name; `keep: false` leaves the tab as it was.
    public func endRename(keep: Bool) { endRename(keep: keep, hasKeyboard: naming?.hasKeyboard ?? false) }

    private func endRename(keep: Bool, hasKeyboard: Bool) {
        guard isRenaming, let naming else { return }
        let typed = naming.finish()
        if hasKeyboard { window?.makeFirstResponder(nil) }
        show(naming.key)
        if keep, typed != naming.old, keys.contains(naming.key) {
            cells[naming.key]?.crossfadeTitle()
            onRename?(tabID(naming.key), typed.allSatisfy(\.isWhitespace) ? nil : typed)
        }
        if hasKeyboard { onRenameEnd?() }
        motion.start()
    }

    /// Whether a click at this point of the window belongs to the name that is being edited.
    func isInName(_ windowPoint: CGPoint) -> Bool { isRenaming && naming?.hitTest(convert(windowPoint, from: nil)) != nil }

    /// The next `update` changes the words of many tabs at once, on purpose.
    public func crossfadeTitles() { cells.values.forEach { $0.crossfadeTitle() } }

    // MARK: drag

    private func overlayPoint(_ windowPoint: CGPoint) -> CGPoint { (overlay ?? self).convert(windowPoint, from: nil) }

    private func lift(at p: CGPoint, windowPoint: CGPoint) {
        guard let key = pressedKey, let cell = cells[key], let overlay = overlay ?? Optional(self) else { return }
        pressedKey = nil
        pressedGauge = nil
        onHoverEnd?()
        onGauge?(.disturbed)
        let shown = cell.frame
        let fraction = min(1, max(0, (machine.origin.x - shown.minX) / max(1, shown.width)))
        let tab: LiftedTab
        if let old = lifted, old.key == key, old.fade.target != 0 {
            tab = old // caught again before it had settled
        } else {
            lifted?.removeFromSuperview()
            tab = LiftedTab(key: key, size: shown.size, style: style)
            tab.cell.setScale(window?.backingScaleFactor ?? 2)
            tab.target = convert(CGPoint(x: shown.midX, y: shown.midY), to: overlay)
            overlay.addSubview(tab)
        }
        lifted = tab
        let slot = order.firstIndex(of: key) ?? 0
        drag = Drag(key: key, grab: fraction, slot: slot, windowPoint: windowPoint, pointer: p)
        hoveredKey = nil
        startEscapeMonitor()
        tab.resize(to: liftedSize, lift: 1)
        tab.retarget(stripTarget(p, grab: fraction))
        relayout(animated: true, travel: false)
        motion.start()
        follow(p, windowPoint: windowPoint)
    }

    /// Above the strip: a little larger than its slot, taller than the capsule.
    private var liftedSize: CGSize { CGSize(width: layoutInfo.tabWidth + 8, height: 40) }

    /// Centre of the lifted tab while it belongs to the strip: along the strip with the pointer, up and down only a little.
    private func stripTarget(_ p: CGPoint, grab: CGFloat) -> CGPoint {
        let w = layoutInfo.tabWidth, width = layoutInfo.capsuleWidth
        let low = TabStripLayout.edge + w / 2, high = max(low, min(width, layoutInfo.contentWidth) - TabStripLayout.edge - w / 2)
        let free = p.x + (0.5 - grab) * w
        // At most 5 pt past the ends: more would touch the edge of the panel.
        let x = free < low ? low - Self.rubber(low - free) * 0.22 : (free > high ? high + Self.rubber(free - high) * 0.22 : free)
        let away = p.y - machine.origin.y
        let y = bounds.midY + (away < 0 ? -1 : 1) * Self.rubber(abs(away) * 0.7)
        return convert(CGPoint(x: x, y: y), to: overlay ?? self)
    }

    /// Gives way less and less.
    static func rubber(_ d: CGFloat) -> CGFloat { 22 * (1 - 1 / (d / 40 + 1)) }

    /// The compact chip hangs on the pointer where the tab was taken, and stays inside the panel.
    private func chipTarget(_ windowPoint: CGPoint, grab: CGFloat) -> CGPoint {
        let area = (overlay ?? self).bounds.insetBy(dx: 10, dy: 10), p = overlayPoint(windowPoint)
        let w = lifted?.cell.chipWidth ?? 160
        return CGPoint(x: min(area.maxX - w / 2, max(area.minX + w / 2, p.x + (0.5 - grab) * w)),
                       y: min(area.maxY - 17, max(area.minY + 17, p.y)))
    }

    private func follow(_ p: CGPoint, windowPoint: CGPoint) {
        guard var d = drag, let lifted else { return }
        d.pointer = p
        d.windowPoint = windowPoint
        if d.slot == nil {
            drag = d
            lifted.target = chipTarget(windowPoint, grab: d.grab)
            lifted.paint()
            onDragOut?(TabDrag(tabID: tabID(d.key), phase: .moved, windowPoint: windowPoint))
            return
        }
        drag = d
        lifted.target = stripTarget(p, grab: d.grab)
        lifted.paint()
        updateSlot()
        if dragScrollSpeed != 0 { motion.start() }
    }

    /// How fast the thing that is dragged right now wants the strip to scroll.
    private var dragScrollSpeed: CGFloat {
        if let d = drag, d.slot != nil {
            let w = layoutInfo.tabWidth, x = d.pointer.x - d.grab * w
            return layoutInfo.autoScrollSpeed(pointerX: d.pointer.x, tab: x...(x + w), scroll: scroll.value)
        }
        if drag == nil, insertion != nil, let p = insertionPointer { return layoutInfo.autoScrollSpeed(pointerX: p.x, scroll: scroll.value) }
        return 0
    }

    private func updateSlot() {
        guard var d = drag, let old = d.slot else { return }
        let mid = d.pointer.x + (0.5 - d.grab) * layoutInfo.tabWidth + CGFloat(scroll.value)
        let slot = layoutInfo.dropSlot(draggedMidX: mid)
        guard slot != old else { return }
        d.slot = slot
        drag = d
        relayout(animated: true, travel: false)
        motion.start()
    }

    private func leave(_ p: CGPoint, windowPoint: CGPoint) {
        guard let lifted, let key = drag?.key else { return }
        drag?.slot = nil
        drag?.pointer = p
        drag?.windowPoint = windowPoint
        relayout(animated: true, travel: false)
        show(key)
        lifted.isChip = true
        lifted.resize(to: CGSize(width: lifted.cell.chipWidth, height: 34), lift: 1)
        lifted.retarget(chipTarget(windowPoint, grab: drag?.grab ?? 0.5))
        reveal(animated: true)
        motion.start()
        onDragOut?(TabDrag(tabID: tabID(key), phase: .began, windowPoint: windowPoint))
    }

    private func comeBack(_ p: CGPoint, windowPoint: CGPoint) {
        guard let key = drag?.key, let lifted else { return }
        // Back first: the owner of the panes may put the previous tab on screen again.
        onDragOut?(TabDrag(tabID: tabID(key), phase: .cancelled, windowPoint: windowPoint))
        guard drag != nil else { return }
        let count = keys.count, l = TabStripLayout(count: count, room: room)
        let grab = drag?.grab ?? 0.5
        drag?.slot = l.dropSlot(draggedMidX: p.x + (0.5 - grab) * l.tabWidth + CGFloat(scroll.value))
        relayout(animated: true, travel: false)
        show(key)
        lifted.isChip = false
        lifted.resize(to: liftedSize, lift: 1)
        lifted.retarget(stripTarget(p, grab: grab))
        motion.start()
    }

    private func drop() {
        stopEscapeMonitor()
        guard let d = drag, let slot = d.slot, let from = keys.firstIndex(of: d.key) else { return abandonDrag() }
        let chosen = selectedKey
        if slot != from {
            keys = TabStripLayout.moved(keys, from: from, to: slot)
            tabs = TabStripLayout.moved(tabs, from: from, to: slot)
            selected = chosen.flatMap { keys.firstIndex(of: $0) } ?? selected
        }
        drag = nil
        settle()
        if slot != from {
            onMove?(from, slot)
            onContent?()
        }
    }

    /// Sends the lifted tab to its slot, with a small overshoot.
    private func settle() {
        relayout(animated: true, travel: false)
        if let lifted {
            show(lifted.key)
            lifted.isChip = false
            lifted.resize(to: CGSize(width: layoutInfo.tabWidth, height: bounds.height - 2 * PanelMetrics.lensInset), lift: 0)
            lifted.retarget(home(of: lifted.key) ?? lifted.center, response: 0.32, damping: 0.70)
        }
        refreshHover()
        motion.start()
    }

    private func home(of key: String) -> CGPoint? {
        guard let i = order.firstIndex(of: key) else { return nil }
        let x = layoutInfo.slotX(i) + layoutInfo.tabWidth / 2 - CGFloat(scroll.value)
        return convert(CGPoint(x: x, y: bounds.midY), to: overlay ?? self)
    }

    /// The tab is in its slot: the lens and the cell take over while the glass fades out above them.
    private func land(_ tab: LiftedTab) {
        tab.dissolve()
        relayout(animated: true, travel: false)
        lensAlpha.jump(to: 1)
    }

    /// Answers a drop outside the strip. Accepted: the chip dissolves where it is. Refused: it flies back into its slot.
    public func completeDragOut(accepted: Bool) {
        guard let d = drag, machine.resolve() else { return }
        drag = nil
        if accepted {
            lifted?.dissolve()
            // The owner of the tabs may have removed it already.
            if keys.contains(d.key) { taken = d.key }
            relayout(animated: true, travel: false)
            motion.start()
        } else {
            settle()
        }
    }

    /// Puts a tab that is being dragged back where it was.
    public func cancelDrag() {
        guard let d = drag else { machine = TabDragMachine(); pressedKey = nil; return }
        let wasOutside = d.slot == nil
        _ = machine.cancel()
        stopEscapeMonitor()
        drag = nil
        settle()
        if wasOutside { onDragOut?(TabDrag(tabID: tabID(d.key), phase: .cancelled, windowPoint: d.windowPoint)) }
    }

    /// The tab ended, or the window went away, under the pointer.
    private func abandonDrag() {
        stopEscapeMonitor()
        _ = machine.cancel()
        pressedKey = nil
        guard let d = drag else { return }
        drag = nil
        lifted?.dissolve()
        if d.slot == nil { onDragOut?(TabDrag(tabID: d.key, phase: .cancelled, windowPoint: d.windowPoint)) }
    }

    public var isDragging: Bool { drag != nil }

    private func startEscapeMonitor() {
        guard escapeMonitor == nil else { return }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return event }
            let used = MainActor.assumeIsolated { () -> Bool in
                guard let self, self.drag != nil else { return false }
                self.cancelDrag()
                return true
            }
            return used ? nil : event
        }
    }

    private func stopEscapeMonitor() {
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
        escapeMonitor = nil
    }

    // MARK: scrolling

    private func autoScroll(_ dt: Double) -> Bool {
        let speed = dragScrollSpeed
        guard speed != 0 else { return false }
        scroll.jump(to: min(layoutInfo.maxScroll, max(0, scroll.value + Double(speed) * min(dt, 0.05))))
        updateSlot()
        return true
    }

    public override func scrollWheel(with event: NSEvent) {
        guard layoutInfo.overflows, drag == nil, !isRenaming else { return }
        onHoverEnd?()
        onGauge?(.disturbed)
        let d = abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
        let top = layoutInfo.maxScroll
        if event.hasPreciseScrollingDeltas {
            let wanted = CGFloat(scroll.value) + overscroll * 3 - d
            let inside = min(top, max(0, wanted))
            scroll.jump(to: inside)
            // Under the fingers the strip gives a little past its end; momentum just stops there.
            overscroll = event.momentumPhase.isEmpty && !event.phase.isEmpty ? (wanted - inside) / 3 : 0
            if event.phase.contains(.ended) || event.phase.contains(.cancelled), overscroll != 0 {
                scroll.jump(to: Double(inside + overscroll))
                overscroll = 0
                scroll.animate(to: inside, response: 0.35, damping: 0.9)
                motion.start()
            }
            if !motion.isRunning { paint() }
        } else {
            scroll.animate(to: min(top, max(0, CGFloat(scroll.target) - d * 40)), response: 0.28, damping: 0.95)
            motion.start()
        }
        refreshHover()
        onContent?()
    }

    // MARK: gauges

    /// What each tab uses, by tab id. Costs nothing for a tab whose gauge would look the same.
    public func show(loads: [String: TabLoad]) {
        self.loads = loads
        for (key, item) in zip(keys, tabs) { cells[key]?.show(load: loads[item.id]) }
    }

    private func refreshGauges() { for key in keys { show(key) } }

    /// The gauge of a tab, in this view. Its place even while it does not show: the card can be opened from the menu.
    func gaugeRect(of id: String) -> CGRect? {
        guard let i = tabs.firstIndex(where: { $0.id == id }), let cell = cells[keys[i]] else { return nil }
        let fromRight = cell.gaugePlace?.fromRight ?? GaugePlace.middle(width: cell.bounds.width), s = LoadGauge.size
        let x = min(CGFloat(capsuleWidth.value) - 18, max(18, cell.frame.maxX - fromRight))
        return CGRect(x: x - s / 2, y: bounds.midY - s / 2, width: s, height: s)
    }

    public override func accessibilityChildren() -> [Any]? {
        gaugeElements = gaugeElements.filter { cells[$0.key] != nil }
        return order.compactMap(\.self).flatMap { key -> [Any] in
            guard let cell = cells[key] else { return [] }
            // The tab being named has its field where the gauge was: that is what VoiceOver reads and edits there.
            if isRenaming, let naming, naming.key == key { return [cell, naming.text] }
            // Also where the gauge gives way to the title: a voice needs no room.
            guard gaugeReading(key) != nil else { return [cell] }
            return [cell, gaugeElement(key)]
        }
    }

    /// The same element for a tab every time it is asked for: clients keep it and read it later.
    private func gaugeElement(_ key: String) -> GaugeElement {
        if let known = gaugeElements[key] { return known }
        let element = GaugeElement()
        element.setAccessibilityParent(self)
        element.read = { [weak self] in self?.gaugeReading(key) }
        element.onPress = { [weak self] in
            guard let self, self.gaugeReading(key) != nil, let onGauge = self.onGauge else { return false }
            onGauge(.clicked(self.tabID(key)))
            return true
        }
        gaugeElements[key] = element
        return element
    }

    /// What the gauge of a tab says now, nil while the tab has no numbers, is scrolled out of the strip or is being named
    /// (its gauge gives way to the name field, and no card opens over it).
    private func gaugeReading(_ key: String) -> GaugeElement.Reading? {
        guard !(isRenaming && naming?.key == key) else { return nil }
        guard let cell = cells[key], let load = cell.load, let i = keys.firstIndex(of: key), let rect = gaugeRect(of: tabs[i].id) else { return nil }
        let overflow = CGRect(x: 0, y: 0, width: CGFloat(capsuleWidth.value), height: bounds.height)
        guard overflow.intersects(rect) else { return nil }
        return GaugeElement.Reading(label: PanelKitStrings.resources(of: tabs[i].title), value: load.spoken,
                                    frame: window.map { $0.convertToScreen(convert(rect, to: nil)) } ?? .zero)
    }

    // MARK: something dragged here from outside

    /// Where a pane dropped at this point would go, or nil when the point is not on the strip. The row up to and
    /// including the + button counts as the end of the strip.
    public func insertionIndex(atWindowPoint windowPoint: CGPoint) -> Int? {
        let p = convert(windowPoint, from: nil)
        let end = layoutInfo.capsuleWidth + (layoutInfo.overflows ? TabStripLayout.counterWidth + TabStripLayout.gap : 0)
            + TabStripLayout.gap + TabStripLayout.plusWidth
        guard p.x >= -8, p.x <= end, p.y >= -8, p.y <= bounds.height + 8 else { insertionPointer = nil; return nil }
        insertionPointer = p
        if dragScrollSpeed != 0 { motion.start() }
        let l = TabStripLayout(count: keys.count + 1, room: room)
        return l.insertionIndex(atContentX: min(p.x, layoutInfo.capsuleWidth) + CGFloat(scroll.value))
    }

    /// Opens a gap for something that is dragged here; nil closes it.
    public func showInsertion(at index: Int?) {
        let index = index.map { min(keys.count, max(0, $0)) }
        guard index != insertion else { return }
        if insertion == nil, let index { wellX.jump(to: layoutInfo.slotX(index)) }
        insertion = index
        if index == nil { insertionPointer = nil }
        relayout(animated: true, travel: false)
        motion.start()
    }

    // MARK: keyboard (Full Keyboard Access)

    public override var acceptsFirstResponder: Bool { ChromeFocus.mayTakeFocus }
    public override func becomeFirstResponder() -> Bool { focusRing.isHidden = false; return super.becomeFirstResponder() }
    public override func resignFirstResponder() -> Bool { focusRing.isHidden = true; return super.resignFirstResponder() }

    public override func keyDown(with event: NSEvent) {
        let moves = event.modifierFlags.contains(.option)
        switch event.keyCode {
        case 123, 124: // ← →, with ⌥ the tab moves along
            let to = selected + (event.keyCode == 124 ? 1 : -1)
            guard tabs.indices.contains(to) else { return }
            guard moves else { onSelect?(to); return }
            let from = selected
            keys = TabStripLayout.moved(keys, from: from, to: to)
            tabs = TabStripLayout.moved(tabs, from: from, to: to)
            selected = to
            relayout(animated: true, travel: false)
            reveal(animated: true)
            motion.start()
            onMove?(from, to)
            onContent?()
        default: super.keyDown(with: event)
        }
    }

    // MARK: for tools

    /// State in one dictionary, for the control channel of the demo.
    public var debugState: [String: Any] {
        ["tabWidth": Double(layoutInfo.tabWidth), "capsule": Double(capsuleWidth.value), "overflows": layoutInfo.overflows,
         "scroll": Double(scroll.value), "maxScroll": Double(layoutInfo.maxScroll), "selected": selected,
         "tabs": tabs.map { "\($0.id)|\($0.title)" }, "drag": "\(machine.state)", "slot": drag?.slot ?? -1,
         "moving": motion.isRunning, "lifted": lifted != nil, "hidden": hiddenAttention.map { "\($0)" } ?? "-",
         "insertion": insertion ?? -1, "renaming": isRenaming ? naming?.text.stringValue ?? "" : "-",
         "shown": keys.map { cells[$0]?.shownTitle ?? "" },
         "gauges": keys.map { key in cells[key].flatMap { c in c.gaugePlace == nil ? nil : c.load.map { "\($0.level)\($0.isHeavy ? "!" : "")" } } ?? "-" },
         "marks": keys.map { key in cells[key].flatMap { $0.showsTool && $0.toolMark.opacity > 0 ? $0.toolMark.mark?.rawValue : nil } ?? "-" },
         "slots": order.map { $0.flatMap { cells[$0] }.map { (Double($0.x.value) * 10).rounded() / 10 } ?? -1 }]
    }
}

/// Controls of the panel take the keyboard only for someone who works by keyboard; a click must leave it with the terminal.
@MainActor enum ChromeFocus {
    static var override: Bool?
    static var mayTakeFocus: Bool {
        if let override { return override }
        switch NSApp.currentEvent?.type {
        case .leftMouseDown, .leftMouseUp, .rightMouseDown, .otherMouseDown: return false
        default: return NSApp.isFullKeyboardAccessEnabled
        }
    }
}
