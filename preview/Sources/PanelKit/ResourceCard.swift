import AppKit
import ResourceKit
import ToolKit
import ToolMarks

/// Everything the card of a tab shows. Titles and commands come from programs: sanitize them first.
public struct TabResources: Sendable, Equatable {
    public struct Command: Sendable, Equatable {
        public var text: String
        public var seconds: Double
        public init(_ text: String, seconds: Double) {
            self.text = text
            self.seconds = seconds
        }
    }

    public struct Pane: Sendable, Equatable {
        public var title: String
        /// Its place in the tab, 0…1 from the top left corner.
        public var frame: CGRect
        public init(_ title: String, frame: CGRect) {
            self.title = title
            self.frame = frame
        }
    }

    public var title: String
    /// How long the tab has been open.
    public var openSeconds: Double
    public var command: Command?
    /// The panes of a split tab, in the order of `use.panes`. A tab with one pane leaves them out.
    public var panes: [Pane]
    public var use: TabUse
    /// The tool at work (`ToolKit`): its mark before the title, its state before how long the tab has been open.
    public var tool: ToolMark?
    public var toolWords: String?

    public init(title: String, openSeconds: Double, command: Command? = nil, panes: [Pane] = [], use: TabUse) {
        self.title = title
        self.openSeconds = openSeconds
        self.command = command
        self.panes = panes
        self.use = use
    }
}

// MARK: - What goes into the card (pure)

/// The parts of the card and its height. While a card is open it only grows: a process that ends must not make it jump.
struct CardPlan: Equatable {
    static let width: CGFloat = 280, pad: CGFloat = 16, row: CGFloat = 22
    static let mostPanes = 6

    var hasCommand = false
    var panes = 0
    /// Panes that share the last line of the list.
    var morePanes = 0
    var processes = 0
    var hasNote = false

    /// - Parameter room: height there is; the last parts go first.
    init(_ r: TabResources, room: CGFloat = .infinity, before: CardPlan? = nil) {
        hasCommand = r.command != nil && r.panes.count < 2
        if r.panes.count > 1 {
            panes = min(r.panes.count, Self.mostPanes)
            if r.panes.count > panes { panes -= 1; morePanes = r.panes.count - panes }
        }
        // A shell that waits has nothing to list.
        let use = r.use.total
        let listed = use.processes > 1 || (ResourceWords.percent(use.cpu) != nil && use.processes > 0 && r.panes.count < 2) ? min(3, use.top.count) : 0
        processes = max(listed, before?.processes ?? 0)
        hasNote = use.unreadable > 0
        while height > room, processes > 0 { processes -= 1 }
        while height > room, panes > 1 { panes -= 1; morePanes += 1 }
        if height > room { hasCommand = false }
    }

    static let figuresBottom: CGFloat = 152
    var commandTop: CGFloat { Self.figuresBottom + 13 }
    var panesTop: CGFloat { hasCommand ? commandTop + 30 + 8 : Self.figuresBottom + 9 }
    var paneRows: Int { panes + (morePanes > 0 ? 1 : 0) }
    var processesTop: CGFloat { panesTop + CGFloat(paneRows) * Self.row + (paneRows > 0 && processes > 0 ? 13 : 0) }
    var noteTop: CGFloat { processesTop + CGFloat(processes) * Self.row + 4 }
    var height: CGFloat {
        if hasNote { return noteTop + 30 + 10 }
        if processes > 0 || paneRows > 0 { return processesTop + CGFloat(processes) * Self.row + 10 }
        return hasCommand ? commandTop + 30 + 12 : Self.figuresBottom + 14
    }
}

/// Keeps two processes of about the same weight from changing places every second.
enum ProcessOrder {
    static func settle(_ new: [ProcessUse], after old: [pid_t]) -> [ProcessUse] {
        var out = new
        guard out.count > 1 else { return out }
        for _ in out.indices {
            for i in out.indices.dropLast() {
                let a = out[i], b = out[i + 1]
                guard let wasA = old.firstIndex(of: a.pid), let wasB = old.firstIndex(of: b.pid), wasB < wasA else { continue }
                let x = ResourceLoad.level(cpu: a.cpu, memory: a.memory), y = ResourceLoad.level(cpu: b.cpu, memory: b.memory)
                if x < y * 1.2 + 0.005 { out.swapAt(i, i + 1) }
            }
        }
        return out
    }
}

/// The line of the last minute. Pure.
enum LoadCurve {
    static let seconds = 60.0

    /// Full height in cores: one, and then the next power of two, so that a quiet tab looks quiet.
    static func ceiling(_ history: [LoadPoint], now: Double) -> Double {
        let top = history.filter { $0.time > now - seconds }.map(\.cpu).max() ?? 0
        var c = 1.0
        while c < top * 1.02 { c *= 2 }
        return c
    }

    /// Left to right, y up. Every point is the mean of the time before it; a long time nobody looked is a flat piece.
    static func points(_ history: [LoadPoint], now: Double, size: CGSize, ceiling: Double) -> [CGPoint] {
        func at(_ time: Double, _ cpu: Double) -> CGPoint {
            CGPoint(x: size.width * CGFloat(1 - (now - time) / seconds), y: size.height * CGFloat(min(1, max(0, cpu / ceiling))))
        }
        var out: [CGPoint] = []
        for (i, p) in history.enumerated() {
            if i == 0 || p.seconds > 12 { out.append(at(p.time - max(0.5, p.seconds) + (i == 0 ? 0 : 0.5), p.cpu)) }
            out.append(at(p.time, p.cpu))
        }
        // One point left of the edge is enough.
        while out.count > 2, out[1].x < 0 { out.removeFirst() }
        return out
    }

    /// Round, but never above or below what was measured (Fritsch and Carlson).
    static func path(_ p: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard let first = p.first else { return path }
        path.move(to: first)
        guard p.count > 2 else { p.dropFirst().forEach { path.addLine(to: $0) }; return path }
        let slopes = zip(p, p.dropFirst()).map { ($1.y - $0.y) / max(0.001, $1.x - $0.x) }
        var m = [slopes[0]]
        for i in 1 ..< slopes.count { m.append(slopes[i - 1] * slopes[i] <= 0 ? 0 : (slopes[i - 1] + slopes[i]) / 2) }
        m.append(slopes[slopes.count - 1])
        for (i, s) in slopes.enumerated() {
            guard s != 0 else { m[i] = 0; m[i + 1] = 0; continue }
            let a = m[i] / s, b = m[i + 1] / s, r = a * a + b * b
            if r > 9 { m[i] = 3 / r.squareRoot() * a * s; m[i + 1] = 3 / r.squareRoot() * b * s }
        }
        for i in 0 ..< p.count - 1 {
            let w = (p[i + 1].x - p[i].x) / 3
            path.addCurve(to: p[i + 1], control1: CGPoint(x: p[i].x + w, y: p[i].y + m[i] * w), control2: CGPoint(x: p[i + 1].x - w, y: p[i + 1].y - m[i + 1] * w))
        }
        return path
    }
}

// MARK: - Views

/// The last minute of CPU as a line that steps on with every look, as Activity Monitor's do. Gliding it each second cost
/// the window server about 5 % of a core (docs/v2/resources.md).
final class LoadLine: NSView {
    private let window60 = CALayer(), moving = CALayer(), line = CAShapeLayer(), ground = CALayer()
    private let wash = CAGradientLayer(), washShape = CAShapeLayer(), dot = CALayer()
    private static let margin: CGFloat = 4

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        window60.masksToBounds = true
        line.fillColor = nil
        line.lineWidth = 1.5
        line.lineJoin = .round
        line.lineCap = .round
        wash.startPoint = CGPoint(x: 0.5, y: 1)
        wash.endPoint = CGPoint(x: 0.5, y: 0)
        wash.mask = washShape
        dot.bounds = CGRect(x: 0, y: 0, width: 5, height: 5)
        dot.cornerRadius = 2.5
        for l in [wash, line] as [CALayer] { moving.addSublayer(l) }
        window60.addSublayer(moving)
        for l in [ground, window60, dot] { layer?.addSublayer(l) }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func show(_ use: TabUse, style: ChromeStyle) {
        let area = CGSize(width: bounds.width - Self.margin, height: bounds.height - 2 * Self.margin), now = use.time
        guard area.width > 0, area.height > 0 else { return }
        let ink = use.isHeavy ? style.gaugeHeavy : style.label
        let points = LoadCurve.points(use.history, now: now, size: area, ceiling: LoadCurve.ceiling(use.history, now: now))
        let path = LoadCurve.path(points)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Room above and below, so that the line is not cut at its highest and lowest.
        window60.frame = CGRect(x: 0, y: 0, width: area.width, height: bounds.height)
        for l in [moving, wash, line, washShape] { l.frame = CGRect(x: 0, y: l === moving ? Self.margin : 0, width: area.width, height: area.height) }
        wash.masksToBounds = false
        line.path = path
        line.strokeColor = ink.withAlphaComponent(ink.alphaComponent * 0.9).cgColor
        let filled = CGMutablePath()
        if let a = points.first, let b = points.last {
            filled.addPath(path)
            filled.addLine(to: CGPoint(x: b.x, y: 0))
            filled.addLine(to: CGPoint(x: a.x, y: 0))
            filled.closeSubpath()
        }
        washShape.path = filled
        wash.colors = [ink.withAlphaComponent(style.dark ? 0.26 : 0.18).cgColor, ink.withAlphaComponent(0.02).cgColor]
        ground.frame = CGRect(x: 0, y: Self.margin - 1, width: area.width, height: 1)
        ground.backgroundColor = style.separator.cgColor
        dot.backgroundColor = ink.cgColor
        dot.isHidden = points.isEmpty
        if let end = points.last { dot.position = CGPoint(x: end.x, y: end.y + Self.margin) }
        CATransaction.commit()

    }
}

/// The tab in small, with one of its panes filled.
private final class PaneMark: NSView {
    var pane = CGRect(x: 0, y: 0, width: 1, height: 1) { didSet { needsLayout = true } }
    private let outline = CALayer(), fill = CALayer()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        outline.borderWidth = 1
        outline.cornerRadius = 2.5
        fill.cornerRadius = 1
        layer?.addSublayer(outline)
        layer?.addSublayer(fill)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func apply(_ style: ChromeStyle) {
        outline.borderColor = style.label3.cgColor
        fill.backgroundColor = style.label2.cgColor
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        outline.frame = bounds
        let inner = bounds.insetBy(dx: 2, dy: 2)
        fill.frame = CGRect(x: inner.minX + pane.minX * inner.width, y: inner.maxY - pane.maxY * inner.height,
                            width: max(1.5, pane.width * inner.width - (pane.maxX < 0.99 ? 0.5 : 0)), height: max(1.5, pane.height * inner.height - (pane.maxY < 0.99 ? 0.5 : 0)))
        CATransaction.commit()
    }
}

/// The contents of the card, from top to bottom: whose it is, how hard it works now and in the last minute, what it holds,
/// what runs, and who in it is the dearest.
final class ResourceCardView: NSView {
    @MainActor private final class Row {
        let mark = PaneMark()
        let name: NSTextField, memory: NSTextField, cpu: NSTextField
        init() {
            name = ResourceCardView.label(.systemFont(ofSize: 12.5))
            memory = ResourceCardView.label(.monospacedDigitSystemFont(ofSize: 12, weight: .regular), .right)
            cpu = ResourceCardView.label(.monospacedDigitSystemFont(ofSize: 12, weight: .medium), .right)
        }
        var views: [NSView] { [mark, name, memory, cpu] }
    }

    var onPointer: ((Bool) -> Void)?
    var onPress: (() -> Void)?
    private(set) var plan: CardPlan
    private(set) var shown: TabResources
    private let title = label(.systemFont(ofSize: 13, weight: .semibold)), opened = label(.systemFont(ofSize: 11.5))
    private let toolMark = ToolMarkView(side: 15)
    private let cpu = label(.monospacedDigitSystemFont(ofSize: 28, weight: .medium)), cpuCaption = label(.systemFont(ofSize: 11.5))
    private let figures = (0 ..< 3).map { _ in label(.monospacedDigitSystemFont(ofSize: 15, weight: .medium)) }
    private let captions = (0 ..< 3).map { _ in label(.systemFont(ofSize: 11.5)) }
    private let line = LoadLine(frame: .zero)
    private let plate = ColorView(cornerRadius: 10)
    private let command = label(.monospacedSystemFont(ofSize: 11.5, weight: .regular)), running = label(.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular), .right)
    private let rule = ColorView(), note = NSTextField(wrappingLabelWithString: "")
    private var paneRows: [Row] = [], processRows: [Row] = []
    private var order: [pid_t] = []
    private var style: ChromeStyle
    /// Columns: the figures and the line stand on the same two edges.
    private static let second: CGFloat = 112, third: CGFloat = 196
    /// Under the big figure, left of the line.
    static let cpuCaptionRoom = second - CardPlan.pad - 2

    /// The caption's font: a little smaller where it would be cut, as "CPU · 12 çekirdek" would be on a busy Mac.
    static func captionFont(_ text: String, room: CGFloat, size: CGFloat = 11.5, least: CGFloat = 9.5) -> NSFont {
        var size = size
        while size > least, ceil((text as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: size)]).width) > room { size -= 0.25 }
        return .systemFont(ofSize: size)
    }

    /// Left edge and width of the three figures under the big one (memory, processes, GPU), and of their captions.
    static var columns: [(x: CGFloat, width: CGFloat)] {
        let left = CardPlan.pad, right = CardPlan.width - CardPlan.pad
        return [(left, second - 6 - left), (second, third - 6 - second), (third, right - third)]
    }

    /// The note's font: smaller where a long language would need a third line in its two-line place.
    static func noteFont(_ text: String, width: CGFloat) -> NSFont {
        var size: CGFloat = 11.5
        func height(_ size: CGFloat) -> CGFloat {
            ceil((text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin],
                                                 attributes: [.font: NSFont.systemFont(ofSize: size)]).height)
        }
        while size > 9.5, height(size) > 30 { size -= 0.25 }
        return .systemFont(ofSize: size)
    }

    static func label(_ font: NSFont, _ alignment: NSTextAlignment = .left) -> NSTextField {
        let l = NSTextField(labelWithString: "")
        l.font = font
        l.alignment = alignment
        l.lineBreakMode = .byTruncatingTail
        l.setAccessibilityElement(false) // the card reads itself out as one sentence
        return l
    }

    init(_ resources: TabResources, style: ChromeStyle, room: CGFloat) {
        shown = resources
        self.style = style
        plan = CardPlan(resources, room: room)
        super.init(frame: CGRect(x: 0, y: 0, width: CardPlan.width, height: plan.height))
        wantsLayer = true
        note.font = .systemFont(ofSize: 11.5)
        note.isSelectable = false
        note.setAccessibilityElement(false)
        for v in [title, opened, cpu, cpuCaption, line, plate, command, running, rule, note, toolMark] + figures + captions as [NSView] { addSubview(v) }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        fill(isNew: true)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func mouseEntered(with event: NSEvent) { onPointer?(true) }
    override func mouseExited(with event: NSEvent) { onPointer?(false) }
    override func mouseDown(with event: NSEvent) { onPress?() }
    /// It reads itself out as one sentence. Its labels say they are no elements, but their cells still answer as static texts
    /// (seen through the AX API of tabs-demo), so VoiceOver would read every number twice.
    override func accessibilityChildren() -> [Any]? { [] }

    /// New numbers for the same tab, or another tab.
    func show(_ resources: TabResources, isNew: Bool, room: CGFloat) {
        plan = CardPlan(resources, room: room, before: isNew ? nil : plan)
        shown = resources
        if isNew {
            order = []
            let fade = CATransition()
            fade.duration = 0.18
            layer?.add(fade, forKey: "words")
        }
        fill(isNew: isNew)
    }

    func apply(_ style: ChromeStyle) {
        self.style = style
        fill(isNew: true)
    }

    // MARK: filling

    /// The digits large, the sign small, in the order the language writes them ("%42", "42%", "1,8 GB").
    private func figure(_ f: ResourceWords.Figure, size: CGFloat, weight: NSFont.Weight, ink: NSColor) -> NSAttributedString {
        let number = NSAttributedString(string: f.number, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight), .foregroundColor: ink])
        let unit: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: (size * 0.6).rounded() + 2, weight: weight), .foregroundColor: style.label2]
        let (before, after) = f.sign
        let out = NSMutableAttributedString()
        if !before.isEmpty { out.append(NSAttributedString(string: before, attributes: unit.merging([.kern: 1]) { $1 })) }
        out.append(number)
        if !after.isEmpty { out.append(NSAttributedString(string: after, attributes: unit)) }
        return out
    }

    private func fill(isNew: Bool) {
        let use = shown.use.total
        for l in [title] + figures { l.textColor = style.label }
        for l in [opened, cpuCaption, running, note] + captions { l.textColor = style.label2 }
        title.stringValue = shown.title
        opened.stringValue = ([shown.toolWords].compactMap(\.self) + [ResourceWords.opened(shown.openSeconds)]).joined(separator: " · ")
        toolMark.show(shown.tool, ink: style.label)
        toolMark.isHidden = shown.tool == nil

        if let percent = ResourceWords.percent(use.cpu) {
            // Measured: "1,240%" and "%1.240" are wider than the "%1240" this place was drawn for; they get smaller digits.
            var size: CGFloat = 28, big = figure(percent, size: size, weight: .medium, ink: shown.use.isHeavy ? style.gaugeHeavy : style.label)
            while size > 18, ceil(big.size().width) > Self.second - CardPlan.pad - 6 {
                size -= 1
                big = figure(percent, size: size, weight: .medium, ink: shown.use.isHeavy ? style.gaugeHeavy : style.label)
            }
            cpu.attributedStringValue = big
        } else {
            // A shell that waits is not a zero.
            let idle = use.cpu == nil ? "–" : PanelKitStrings.idle
            let font = Self.captionFont(idle, room: Self.second - CardPlan.pad - 6, size: 21, least: 14)
            cpu.attributedStringValue = NSAttributedString(string: idle, attributes: [.font: font, .foregroundColor: style.label2])
        }
        let cores = use.cpu ?? 0
        cpuCaption.stringValue = cores >= 1.95 ? PanelKitStrings.cpuCores(Int(cores.rounded())) : PanelKitStrings.cpu
        // Long languages may go half a point further down than Turkish ever needs.
        cpuCaption.font = Self.captionFont(cpuCaption.stringValue, room: Self.cpuCaptionRoom, least: 9)

        let memory = figure(ResourceWords.memory(use.memory), size: 15, weight: .medium, ink: style.label)
        let gpu = ResourceWords.percent(use.gpu).map { figure($0, size: 15, weight: .medium, ink: style.label) }
        let count = use.processes > 1 ? NSAttributedString(string: String(use.processes)) : nil
        for (i, (value, words)) in zip([memory, count, gpu], [PanelKitStrings.memory, PanelKitStrings.processes, PanelKitStrings.gpu]).enumerated() {
            if let value { figures[i].attributedStringValue = value } else { figures[i].stringValue = "" }
            captions[i].stringValue = value == nil ? "" : words
            // Measured, not fixed: "Arbeitsspeicher" is wider than "Bellek".
            captions[i].font = Self.captionFont(captions[i].stringValue, room: Self.columns[i].width)
        }
        figures[1].font = .monospacedDigitSystemFont(ofSize: 15, weight: .medium)
        figures[1].textColor = style.label

        plate.color = style.fill
        command.textColor = style.label
        command.stringValue = shown.command?.text ?? ""
        running.stringValue = shown.command.map { ResourceWords.duration($0.seconds) } ?? ""
        rule.color = style.separator
        note.stringValue = PanelKitStrings.unreadable(use.unreadable)
        note.font = Self.noteFont(note.stringValue, width: CardPlan.width - 2 * CardPlan.pad)

        fillRows(&paneRows, count: plan.paneRows) { row, i in
            row.mark.isHidden = i >= plan.panes
            row.mark.apply(style)
            guard i < plan.panes else {
                let rest = shown.use.panes.dropFirst(plan.panes)
                return (PanelKitStrings.morePanes(plan.morePanes), rest.reduce(0) { $0 + ($1.cpu ?? 0) }, rest.reduce(0) { $0 + $1.memory })
            }
            row.mark.pane = shown.panes[i].frame
            let part = shown.use.panes.indices.contains(i) ? shown.use.panes[i] : ResourceUse()
            return (shown.panes[i].title, part.cpu, part.memory)
        }
        let dearest = ProcessOrder.settle(use.top, after: order)
        order = dearest.map(\.pid)
        fillRows(&processRows, count: plan.processes) { row, i in
            row.mark.isHidden = true
            return dearest.indices.contains(i) ? (dearest[i].name, dearest[i].cpu, dearest[i].memory) : ("", nil, 0)
        }
        place()
        line.show(shown.use, style: style)
        setAccessibilityLabel("\(shown.title), \(opened.stringValue)")
        setAccessibilityValue(([ResourceWords.spoken(use)] + (shown.command.map { ["\($0.text), \(ResourceWords.duration($0.seconds))"] } ?? [])
            + dearest.prefix(plan.processes).map { "\($0.name) \((ResourceWords.percent($0.cpu) ?? ResourceWords.memory($0.memory)).text)" }).joined(separator: ". "))
    }

    private func fillRows(_ rows: inout [Row], count: Int, _ values: (Row, Int) -> (String, Double?, UInt64)) {
        while rows.count < count {
            let row = Row()
            row.views.forEach(addSubview)
            rows.append(row)
        }
        while rows.count > count { rows.removeLast().views.forEach { $0.removeFromSuperview() } }
        for (i, row) in rows.enumerated() {
            let (name, cpu, memory) = values(row, i)
            row.name.stringValue = name
            row.memory.stringValue = memory > 0 ? ResourceWords.memory(memory).text : ""
            row.cpu.stringValue = ResourceWords.percent(cpu)?.text ?? ""
            row.name.textColor = style.label
            row.memory.textColor = style.label2
            row.cpu.textColor = style.label
        }
    }

    private func place() {
        // A label draws its text 2 pt inside its frame.
        func put(_ v: NSView, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) { v.frame = CGRect(x: x - 2, y: y, width: width + 4, height: height) }
        let left = CardPlan.pad, right = CardPlan.width - CardPlan.pad, width = right - left
        let indent: CGFloat = shown.tool == nil ? 0 : 21
        toolMark.frame = CGRect(x: left, y: 15, width: 15, height: 15)
        put(title, left + indent, 14, width - indent, 17)
        put(opened, left, 32, width, 15)
        // "Boşta" stands on the line the digits would stand on.
        put(cpu, left, ResourceWords.percent(shown.use.total.cpu) == nil ? 64 : 58, Self.second - left - 6, 35)
        put(cpuCaption, left, 93, Self.cpuCaptionRoom, 15)
        line.frame = CGRect(x: Self.second, y: 60, width: right - Self.second + 4, height: 48)
        for (i, column) in Self.columns.enumerated() {
            put(figures[i], column.x, 118, column.width, 19)
            put(captions[i], column.x, 137, column.width, 15)
        }
        for v in [plate, command, running] as [NSView] { v.isHidden = !plan.hasCommand }
        if plan.hasCommand {
            let y = plan.commandTop
            plate.frame = CGRect(x: left - 6, y: y, width: width + 12, height: 30)
            // In steps, so that the command does not move with every digit.
            let w = (ceil(running.intrinsicContentSize.width) / 12).rounded(.up) * 12
            put(running, right - 4 - w, y + 7.5, w, 15)
            put(command, left + 4, y + 7.5, width - 8 - w - 10, 15)
        }
        func place(_ rows: [Row], top: CGFloat) {
            for (i, row) in rows.enumerated() {
                let y = top + CGFloat(i) * CardPlan.row
                let indent: CGFloat = row.mark.isHidden ? 0 : 23
                row.mark.frame = CGRect(x: left, y: y + 5.5, width: 15, height: 11)
                put(row.cpu, right - 46, y + 3, 46, 16)
                put(row.memory, right - 46 - 60, y + 3, 60, 16)
                put(row.name, left + indent, y + 3, width - indent - 46 - 60 - 4, 16)
            }
        }
        place(paneRows, top: plan.panesTop)
        place(processRows, top: plan.processesTop)
        rule.isHidden = plan.paneRows == 0 || plan.processes == 0
        rule.frame = CGRect(x: left, y: plan.processesTop - 7, width: width, height: 1)
        note.isHidden = !plan.hasNote
        put(note, left, plan.noteTop, width, 30)
    }
}
