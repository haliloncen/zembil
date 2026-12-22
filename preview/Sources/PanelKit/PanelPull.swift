import CoreGraphics

/// One direction of a rectangle: from where to where.
struct Span: Equatable, Sendable {
    var low: CGFloat
    var high: CGFloat
    var length: CGFloat { high - low }
    var middle: CGFloat { (low + high) / 2 }

    init(low: CGFloat, high: CGFloat) {
        self.low = low
        self.high = high
    }

    init(middle: CGFloat, length: CGFloat) { self.init(low: middle - length / 2, high: middle + length / 2) }
}

/// A hand on the panel in one direction of the display, from side to side or up and down. A side that is pulled moves alone,
/// as in a macOS window; with ⌥ the other one mirrors it.
struct PullWay: Equatable, Sendable {
    enum Part { case low, high, all } // the left or lower side, the right or upper one, the panel as it is

    let part: Part
    let start: Span
    /// It is an arrangement: a hand that goes nowhere much leaves it as it is.
    let hasHome: Bool
    /// What the pointer asks for: of a side the length, of the panel where its middle stands.
    private(set) var asked: CGFloat
    /// It stands at a magnet because the pointer is near it.
    private(set) var isCaught = false
    private var bothSides = false
    /// What begins at a magnet leaves it without a jerk: it is caught only on the way back.
    private var catches = false

    init(_ part: Part, from start: Span, hasHome: Bool) {
        self.part = part
        self.start = start
        self.hasHome = hasHome
        asked = part == .all ? start.middle : start.length
    }

    /// - Parameters:
    ///   - by: how far the pointer has gone since the start.
    ///   - least: the shortest a pulled panel can be.
    ///   - centres: the middle of the display catches a pulled side too.
    ///   - stops: lengths that catch a pulled side.
    mutating func follow(_ by: CGFloat, bothSides: Bool, in usable: Span, least: CGFloat, centres: Bool, stops: [CGFloat], reach: CGFloat) {
        self.bothSides = bothSides
        isCaught = false
        var magnets: [CGFloat] = []
        if part == .all {
            asked = start.middle + by
            if usable.length - start.length > 2 * reach { magnets = [usable.middle] }
        } else {
            asked = start.length + (part == .high ? by : -by) * (bothSides ? 2 : 1)
            // As far from the middle as what is held. The full length is in the middle whatever the pointer does.
            let centred = 2 * (part == .high ? usable.middle - start.low : start.high - usable.middle)
            if centres, !bothSides, centred < usable.length { magnets = [centred] }
            // Nothing catches where the panel cannot be.
            magnets = (magnets + stops).filter { $0 >= least && $0 <= room(in: usable) }
        }
        guard !isHome(reach: reach) else { return }
        guard let magnet = magnets.first(where: { abs(asked - $0) <= reach }) else {
            catches = true
            return
        }
        guard catches || abs((part == .all ? start.middle : start.length) - magnet) > reach else { return }
        asked = magnet
        isCaught = true
    }

    /// Nobody meant to move it: carried only a little, or an edge pressed with a slip.
    func isHome(reach: CGFloat) -> Bool {
        hasHome && abs(asked - (part == .all ? start.middle : start.length)) <= (part == .all ? reach : reach / 2)
    }

    /// The longest there is room for while what is held stays.
    func room(in usable: Span) -> CGFloat {
        if bothSides {
            // A sheet in the middle stands on a whole point, up to half a one beside it: it still has all the room there is.
            let free = 2 * min(start.middle - usable.low, usable.high - start.middle)
            return usable.length - free <= 1 ? usable.length : free
        }
        return part == .low ? start.high - usable.low : usable.high - start.low
    }

    /// A pulled panel of this length.
    func span(_ length: CGFloat) -> Span {
        if bothSides { return Span(middle: start.middle, length: length) }
        return part == .low ? Span(low: start.high - length, high: start.high) : Span(low: start.low, high: start.low + length)
    }

    /// Where the middle of a carried panel may stand.
    func middles(in usable: Span) -> ClosedRange<CGFloat> {
        let low = usable.low + start.length / 2
        return low ... max(low, usable.high - start.length / 2)
    }

    /// Let go, a carried panel stands inside the display. So near a side or the middle it means that.
    func landing(in usable: Span, reach: CGFloat) -> Span {
        let middles = middles(in: usable)
        // The nearest: a panel that almost fills the display has all three within reach.
        let near = [usable.middle, middles.lowerBound, middles.upperBound].min { abs(asked - $0) < abs(asked - $1) }
        return Span(middle: near.flatMap { abs(asked - $0) <= reach ? $0 : nil } ?? min(middles.upperBound, max(middles.lowerBound, asked)), length: start.length)
    }
}

/// One hold on the panel, from the press on: at an edge to pull it, or at the panel to carry it. The controller hands it the
/// pointer and draws what it says; the settings' small screen does the same. Pure, so it is tested without a window.
public struct PanelPull: Sendable {
    public let grip: PanelGrip
    /// The sheet when it was taken.
    public let start: CGRect
    private let from: CGPoint
    /// How it stood then.
    private let preset: PanelPreset
    private let before: PanelSize
    /// So near the pointer catches a magnet. A fifth of it is no movement yet.
    private let reach: CGFloat
    /// Shares of the display that catch a pulled side.
    private let stops: [CGFloat]
    private(set) var x: PullWay?
    private(set) var y: PullWay?
    public private(set) var moved = false

    public init(_ grip: PanelGrip, at pointer: CGPoint, sheet: CGRect, before: PanelSize, preset: PanelPreset, reach: CGFloat = 10, stops: [CGFloat] = []) {
        self.grip = grip
        self.preset = preset
        self.before = preset.placed(before)
        self.reach = reach
        self.stops = stops
        start = sheet
        from = pointer
        let across = Span(low: sheet.minX, high: sheet.maxX), up = Span(low: sheet.minY, high: sheet.maxY)
        let hasHome = preset != .free
        switch grip {
        case .body:
            x = PullWay(.all, from: across, hasHome: hasHome)
            y = PullWay(.all, from: up, hasHome: hasHome)
        case let .edge(edge):
            if edge.movesWidth { x = PullWay(edge.isLeft ? .low : .high, from: across, hasHome: hasHome) }
            if edge.movesHeight { y = PullWay(edge.isTop ? .high : .low, from: up, hasHome: hasHome) }
        }
    }

    /// false while the pointer has not really moved yet.
    @discardableResult
    public mutating func follow(_ pointer: CGPoint, bothSides: Bool, in area: PanelArea) -> Bool {
        let dx = pointer.x - from.x, dy = pointer.y - from.y
        if !moved {
            guard x != nil && abs(dx) > reach / 5 || y != nil && abs(dy) > reach / 5 else { return false }
            moved = true
        }
        let across = area.across, up = area.up, least = area.minimumSize
        x?.follow(dx, bothSides: bothSides, in: across, least: least.width, centres: true, stops: stops.map { $0 * across.length }, reach: reach)
        // Whole rows seldom end where the middle would want them.
        y?.follow(dy, bothSides: bothSides, in: up, least: least.height, centres: false, stops: stops.map { $0 * up.length }, reach: reach)
        return true
    }

    /// How many magnets hold it.
    public var caught: Int { [x, y].count { $0?.isCaught == true } }

    /// The sheet if it were let go now.
    public func settled(in area: PanelArea) -> CGRect {
        frame(x: x.map { way in settle(way, in: area.across) { area.width($0, room: way.room(in: area.across)) } },
              y: y.map { way in settle(way, in: area.up) { area.height($0, room: way.room(in: area.up)) } })
    }

    private func settle(_ way: PullWay, in usable: Span, fitted: (CGFloat) -> CGFloat) -> Span {
        if way.isHome(reach: reach) { return way.start }
        return way.part == .all ? way.landing(in: usable, reach: reach) : way.span(fitted(way.asked))
    }

    /// The sheet while it is held: it follows the pointer exactly, the height from row to row. Past a limit it gives a little.
    func drawn(in area: PanelArea) -> CGRect {
        let least = area.minimumSize
        return frame(
            x: x.map { way in
                if way.part == .all { return Span(middle: Self.rubber(way.asked, way.middles(in: area.across)), length: start.width) }
                return way.span(Self.rubber(way.asked, least.width ... max(least.width, way.room(in: area.across))))
            },
            y: y.map { way in
                if way.part == .all { return Span(middle: Self.rubber(way.asked, way.middles(in: area.up)), length: start.height) }
                let room = way.room(in: area.up), tallest = area.height(room, room: room)
                let isInside = way.asked >= least.height && way.asked <= tallest
                return way.span(isInside ? area.height(way.asked, room: room) : Self.rubber(way.asked, least.height ... tallest))
            })
    }

    private func frame(x: Span?, y: Span?) -> CGRect {
        let x = x ?? Span(low: start.minX, high: start.maxX), y = y ?? Span(low: start.minY, high: start.maxY)
        return CGRect(x: x.low, y: y.low, width: x.length, height: y.length)
    }

    /// How the panel stands if it were let go now, and what is stored: free, or as before when it is back where it was taken.
    public func result(in area: PanelArea) -> (preset: PanelPreset, size: PanelSize) {
        let sheet = settled(in: area), usable = area.usable
        guard sheet != start else { return (preset, before) }
        // What was not pulled keeps its percent: rounding it to the rows of this display would take a row away on another one.
        var size = before
        if let x {
            if x.part != .all { size.width = sheet.width / usable.width * 100 }
            size.place = PanelSize.share(sheet.minX - usable.minX, of: usable.width - sheet.width, was: before.place)
        }
        if let y {
            if y.part != .all { size.height = sheet.height / usable.height * 100 }
            size.drop = PanelSize.share(usable.maxY - sheet.maxY, of: usable.height - sheet.height, was: before.drop)
        }
        return (.free, size.clamped)
    }

    /// Past a limit the sheet gives a little and holds: at most `give` points, however far the pointer goes.
    static func rubber(_ value: CGFloat, _ range: ClosedRange<CGFloat>, give: CGFloat = 10) -> CGFloat {
        func bend(_ over: CGFloat) -> CGFloat { give * (1 - 1 / (over * 0.5 / give + 1)) }
        if value < range.lowerBound { return range.lowerBound - bend(range.lowerBound - value) }
        if value > range.upperBound { return range.upperBound + bend(value - range.upperBound) }
        return value
    }
}

extension PanelArea {
    var across: Span { Span(low: usable.minX, high: usable.maxX) }
    var up: Span { Span(low: usable.minY, high: usable.maxY) }
}
