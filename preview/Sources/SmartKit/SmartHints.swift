// Hints without ⌘. When the pointer rests on something ⌘ could open, a quiet dashed underline says so, and the first few
// times a small glass tip near the pointer says how. Visual only: no event is taken, changed or held back, the pointer
// keeps its shape, and nothing is looked up while the pointer moves.
import AppKit

/// "Hints on hover" in the settings.
public enum SmartHoverHints: String, CaseIterable, Codable, Sendable {
    case off
    case underline
    case underlineAndTip

    public var label: String {
        switch self {
        case .off: SmartKitStrings.hintsOff
        case .underline: SmartKitStrings.hintsUnderline
        case .underlineAndTip: SmartKitStrings.hintsTip
        }
    }
}

/// What a tip speaks about, by what ⌘-click does with the target (`SmartRouter.outcome`); each kind is counted on its own.
public enum HintKind: String, CaseIterable, Codable, Sendable {
    /// The card shows the folder's contents.
    case folder
    /// The card shows a preview of the file.
    case file
    /// An image or PDF opens in Preview.
    case picture
    case link
    /// Only shown in Finder: an app, a binary, or a package that runs code (`.xcodeproj` and the like). The stored name
    /// stays "app".
    case app
    /// A folder of this Mac that opens in Finder ("⌘-click on a folder", the default). Its own kind: whoever learnt that
    /// ⌘-click looks inside a folder has not learnt that it opens Finder now.
    case folderInFinder

    init(_ outcome: SmartRouter.Outcome) {
        switch outcome {
        case .web: self = .link
        case .previewApp: self = .picture
        case let .card(folder): self = folder ? .folder : .file
        case .reveal: self = .app
        case .finder: self = .folderInFinder
        }
    }

    /// Reads the file system for a path (what kind of file it is, its executable bit), as the click does; `folders` and
    /// `remote` as `SmartRouter.outcome`, with no defaults: a view's tip comes from `SmartTerminalView.outcome(of:)`, which
    /// has both.
    init(_ found: SmartFound, folders: SmartFolderAction, remote: Bool) {
        self.init(SmartRouter.outcome(of: found, folders: folders, remote: remote))
    }

    var icon: ChipView.Content.Icon {
        switch self {
        case .folder, .folderInFinder: .folder
        case .file: .file
        case .picture: .image
        case .link: .web
        case .app: .app
        }
    }
}

/// How often each kind's tip was read, and which kinds were opened with ⌘-click. The first five times of a kind it shows,
/// after that once a day, and never again once that kind has been opened with ⌘-click: whoever did that knows.
/// A tip counts as read when it stayed on screen at least `readSeconds` (long enough to be seen; a skimming pointer still
/// uses up its five); one that the pointer swept past does not.
public struct HintTipLedger: Codable, Equatable, Sendable {
    public static let firstTimes = 5
    public static let readSeconds: TimeInterval = 0.4

    /// By `HintKind.rawValue`, so that the stored form stays readable and a later kind does not break an older file.
    public var seen: [String: Int] = [:]
    public var lastSeen: [String: Date] = [:]
    public var opened: Set<String> = []

    public init() {}

    public func allows(_ kind: HintKind, now: Date, calendar: Calendar = .current) -> Bool {
        if opened.contains(kind.rawValue) { return false }
        if (seen[kind.rawValue] ?? 0) < Self.firstTimes { return true }
        guard let last = lastSeen[kind.rawValue] else { return true }
        return !calendar.isDate(last, inSameDayAs: now)
    }

    public mutating func read(_ kind: HintKind, at date: Date) {
        seen[kind.rawValue, default: 0] += 1
        lastSeen[kind.rawValue] = date
    }

    public mutating func open(_ kind: HintKind) {
        opened.insert(kind.rawValue)
    }
}

/// One ledger for every pane of the app. The app stores it (agent runs keep it in memory).
@MainActor
public final class HintTipBook {
    public private(set) var ledger: HintTipLedger
    /// After every change, to store it.
    public var onChange: ((HintTipLedger) -> Void)?
    /// The clock; tests set their own.
    public var now: () -> Date = { Date() }
    public var calendar = Calendar.current

    public init(ledger: HintTipLedger = HintTipLedger()) {
        self.ledger = ledger
    }

    func allows(_ kind: HintKind) -> Bool { ledger.allows(kind, now: now(), calendar: calendar) }

    func read(_ kind: HintKind) {
        ledger.read(kind, at: now())
        onChange?(ledger)
    }

    func open(_ kind: HintKind) {
        guard !ledger.opened.contains(kind.rawValue) else { return }
        ledger.open(kind)
        onChange?(ledger)
    }

    /// In UserDefaults under `key`, as JSON. A damaged or missing value is a fresh ledger.
    public static func stored(in defaults: UserDefaults, key: String = HintTipBook.defaultsKey) -> HintTipBook {
        let ledger = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(HintTipLedger.self, from: $0) } ?? HintTipLedger()
        let book = HintTipBook(ledger: ledger)
        book.onChange = { ledger in
            if let data = try? JSONEncoder().encode(ledger) { defaults.set(data, forKey: key) }
        }
        return book
    }

    public nonisolated static let defaultsKey = "smartHintTips"
}

/// The dashed underline under a hinted target. Never takes a click; it fades in once and goes at once.
@MainActor
final class HintLineView: NSView {
    override var isFlipped: Bool { false }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    private(set) var frames: [NSRect] = []
    var theme = SmartTheme.dark { didSet { if theme != oldValue, !frames.isEmpty { let f = frames; frames = []; show(f, fade: false) } } }
    /// Tests: Increase Contrast without changing the system setting.
    static var increaseContrastOverride: Bool?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError() }

    /// The accent, quieter than the ⌘ mark's solid line: this one only says "there is something here".
    static func stroke(_ theme: SmartTheme, strong: Bool) -> NSColor {
        theme.accent.withAlphaComponent(strong ? 0.9 : theme.dark ? 0.55 : 0.6)
    }

    func show(_ rects: [NSRect], fade: Bool = true) {
        guard rects != frames else { return }
        frames = rects
        let strong = Self.increaseContrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.sublayers = rects.map { r in
            let line = CAShapeLayer()
            let width: CGFloat = strong ? 1.5 : 1
            let y = r.minY + 1.5
            let path = CGMutablePath()
            path.move(to: CGPoint(x: r.minX + 0.5, y: y))
            path.addLine(to: CGPoint(x: r.maxX - 0.5, y: y))
            line.path = path
            line.lineWidth = width
            line.lineDashPattern = [3, 2.5]
            line.lineCap = .butt
            line.strokeColor = Self.stroke(theme, strong: strong).cgColor
            line.fillColor = nil
            return line
        }
        if fade, !rects.isEmpty {
            let appear = CABasicAnimation(keyPath: "opacity")
            appear.fromValue = 0
            appear.toValue = 1
            appear.duration = 0.12
            layer?.add(appear, forKey: "appear")
        }
        CATransaction.commit()
    }

    func clear() {
        guard !frames.isEmpty else { return }
        frames = []
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.removeAllAnimations()
        layer?.sublayers = nil
        CATransaction.commit()
    }
}

enum HintPlacement {
    static let gap: CGFloat = 4, margin: CGFloat = 8, beside: CGFloat = 12, after: CGFloat = 14

    /// Never over the target. First, as the ⌘ chip stands: on the target's last row, 14 pt after the row's text (`rowEnd`,
    /// where that text ends), so that the rows above and below stay free (Claude's tooltip, the next line of a list or a
    /// log). Where that row has no room: near the pointer, under the target's last row, starting just right of the arrow
    /// (whose body hangs about 11 pt right of its tip), or above the first row where there is no room below.
    static func tip(width: CGFloat, height: CGFloat, pointer: NSPoint, target: [NSRect], rowEnd: CGFloat? = nil, in bounds: NSRect) -> NSRect {
        let around = target.reduce(NSRect.null) { $0.union($1) }
        let w = min(width, max(0, bounds.width - 2 * margin))
        if let rowEnd, let last = target.last {
            let x = max(rowEnd + after, pointer.x + beside)
            let onRow = NSRect(x: x.rounded(), y: (last.midY - height / 2).rounded(), width: w.rounded(.down), height: height)
            if onRow.maxX <= bounds.maxX - margin, onRow.minY >= bounds.minY, onRow.maxY <= bounds.maxY, !target.contains(where: { $0.intersects(onRow) }) {
                return onRow
            }
        }
        var x = pointer.x + beside
        x = min(x, bounds.maxX - margin - w)
        x = max(bounds.minX + margin, x)
        let below = (around.isNull ? pointer.y : around.minY) - gap - height
        let above = (around.isNull ? pointer.y : around.maxY) + gap
        let y: CGFloat
        if below >= bounds.minY + gap { y = below } else if above + height <= bounds.maxY - gap { y = above } else { y = max(bounds.minY, below) }
        return NSRect(x: x.rounded(), y: y.rounded(), width: w.rounded(.down), height: height)
    }
}
