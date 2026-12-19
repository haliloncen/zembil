import AgentKit
import AgentPanelKit
import AppKit
import PanelKit
import SplitKit

/// Made-up numbers for pictures and checks: none of them come from this Mac. Each agent gets numbers of its own; the
/// summary is their sum, made by the same `AgentSummarizer.merge` as the app's.
enum Synthetic {
    /// "1", "2", "5" or a list of agents ("claude,gemini").
    static func kinds(_ text: String?) -> [AgentKind] {
        switch text {
        case nil, "5": AgentKind.allCases
        case "1": [.claude]
        case "2": [.claude, .codex]
        case "3": [.claude, .codex, .gemini]
        case let list?: list.split(separator: ",").compactMap { AgentKind(rawValue: String($0)) }
        }
    }

    static func snapshot(now: Date = Date(), calendar: Calendar = .current, scanning: Bool = false, kinds: [AgentKind] = AgentKind.allCases) -> AgentSnapshot {
        let progress = scanning ? ScanProgress(filesDone: 1240, filesTotal: 2850, bytesRead: 5 << 30, seconds: 1.1) : ScanProgress(filesDone: 2850, filesTotal: 2850, isFinished: true)
        var tools: [AgentKind: AgentSnapshot] = [:]
        for kind in kinds { tools[kind] = tool(kind, now: now, calendar: calendar, progress: progress) }
        return AgentSummarizer.merge(tools, now: now, calendar: calendar, progress: progress)
    }

    private struct Shape {
        var scale: Double
        var fresh: [Double]
        var cacheShare: Double
        var models: [(String, Double)]
        var projects: [(String, Double, Int)]
        var sessions: (today: Int, window: Int, total: Int)
        var active: (today: Double, window: Double, allTime: Double)
        /// All time against the chart's days.
        var allTime: Double
        var running: [(String, Double, Int64)]
    }

    private static func shape(_ kind: AgentKind) -> Shape {
        switch kind {
        case .claude:
            Shape(scale: 1, fresh: [3.1, 4.4, 2.2, 0, 5.8, 6.3, 4.9, 7.6, 3.3, 0.9, 6.8, 8.4, 7.1, 5.2], cacheShare: 0.95,
                  models: [("claude-opus-5-5", 0.72), ("claude-sonnet-5-5", 0.21), ("claude-haiku-5-5", 0.07)],
                  projects: [("aurora", 0.46, 14), ("orbit-api", 0.27, 9), ("pebble-app", 0.19, 11), ("dotfiles", 0.08, 4)],
                  sessions: (5, 81, 342), active: (5.4 * 3600, 128 * 3600, 517 * 3600), allTime: 4.3,
                  running: [("aurora", 42 * 60, 38_400_000), ("pebble-app", 2 * 3600 + 13 * 60, 51_900_000)])
        case .codex:
            Shape(scale: 0.24, fresh: [0, 1.1, 2.4, 0, 0.8, 3.1, 2.2, 0, 1.4, 0.6, 2.8, 3.3, 1.9, 2.6], cacheShare: 0.82,
                  models: [("gpt-5-codex", 0.86), ("gpt-5.1-codex-max", 0.14)], projects: [("orbit-api", 0.7, 6), ("dotfiles", 0.3, 3)],
                  sessions: (2, 19, 64), active: (1.6 * 3600, 29 * 3600, 96 * 3600), allTime: 3.1, running: [("orbit-api", 8 * 60, 2_100_000)])
        case .gemini:
            Shape(scale: 0.06, fresh: [0, 0, 1.2, 0, 0, 0.4, 0, 0, 2.1, 0, 0, 0.9, 0, 1.4], cacheShare: 0.64,
                  models: [("gemini-2.5-pro", 0.8), ("gemini-2.5-flash", 0.2)], projects: [("field-notes", 1, 3)],
                  sessions: (1, 6, 9), active: (0.7 * 3600, 6.4 * 3600, 9.1 * 3600), allTime: 1.4, running: [])
        case .opencode:
            Shape(scale: 0.05, fresh: [0.4, 0, 0, 0.9, 0, 0, 0.3, 0, 0, 1.2, 0, 0, 0.6, 0.8], cacheShare: 0.9,
                  models: [("anthropic/claude-sonnet-5-5", 1)], projects: [("aurora", 1, 4)],
                  sessions: (1, 7, 11), active: (0.5 * 3600, 5.1 * 3600, 7.9 * 3600), allTime: 1.5, running: [])
        case .cursor:
            Shape(scale: 0, fresh: [], cacheShare: 0, models: [], projects: [], sessions: (2, 11, 23), active: (1.3 * 3600, 13 * 3600, 31 * 3600), allTime: 1, running: [])
        }
    }

    static func tool(_ kind: AgentKind, now: Date, calendar: Calendar, progress: ScanProgress) -> AgentSnapshot {
        let shape = shape(kind)
        var s = AgentSnapshot(date: now)
        s.progress = progress
        let today = calendar.startOfDay(for: now)
        let count = AgentSnapshot.windowDays
        s.days = (0 ..< count).map { i in
            let start = calendar.date(byAdding: .day, value: i - (count - 1), to: today)!
            // The fortnight's pattern, the days before it a little quieter.
            let back = count - 1 - i, pattern = shape.fresh.isEmpty ? 0 : shape.fresh[(shape.fresh.count - 1 - back % shape.fresh.count)]
            let fresh = Int64(pattern * (back < shape.fresh.count ? 1 : 0.7) * 1_000_000 * shape.scale)
            let cache = shape.cacheShare > 0 ? Int64(Double(fresh) * shape.cacheShare / (1 - shape.cacheShare)) : 0
            let t = TokenCounts(input: fresh / 9, output: fresh - fresh / 9, cacheRead: cache * 93 / 100, cacheWrite: cache * 7 / 100, messages: fresh / 9000)
            return DayUsage(start: start, tokens: t, byAgent: t.total > 0 ? [kind: t.total] : [:])
        }
        s.today = s.days.last!.tokens
        s.window = s.days.map(\.tokens).reduce(TokenCounts(), +)
        let table = PriceTable.standard
        func part(_ share: Double, of total: TokenCounts) -> TokenCounts {
            TokenCounts(input: Int64(Double(total.input) * share), output: Int64(Double(total.output) * share), cacheRead: Int64(Double(total.cacheRead) * share),
                        cacheWrite: Int64(Double(total.cacheWrite) * share), messages: Int64(Double(total.messages) * share))
        }
        s.allTime = part(shape.allTime, of: s.window)
        s.models = shape.models.map { ModelUsage(model: $0.0, agent: kind, tokens: part($0.1, of: s.window), cost: table.cost(part($0.1, of: s.window), model: $0.0)) }
        s.projects = shape.projects.map { ProjectUsage(name: $0.0, tokens: part($0.1, of: s.window), sessions: $0.2, last: now.addingTimeInterval(-3600), agents: [kind]) }
        s.sessionsToday = shape.sessions.today
        s.sessionsWindow = shape.sessions.window
        s.sessionsTotal = shape.sessions.total
        s.activeToday = shape.active.today
        s.activeWindow = shape.active.window
        s.activeAllTime = shape.active.allTime
        s.running = shape.running.enumerated().map { i, r in
            RunningSession(kind: kind, pid: Int32(100 + (AgentKind.allCases.firstIndex(of: kind) ?? 0) * 10 + i), folder: r.0, since: now.addingTimeInterval(-r.1), tokensToday: r.2, model: shape.models.first?.0)
        }
        s.longest = shape.projects.prefix(3).enumerated().map { i, p in
            SessionDigest(kind: kind, session: "\(kind.rawValue)-\(i)", project: p.0, start: now.addingTimeInterval(-Double(3 - i) * 86400 / 2),
                          end: now.addingTimeInterval(-Double(i + 1) * 600), activeSeconds: shape.active.window / Double(4 + i * 2), tokens: part(p.1 / 2, of: s.window))
        }
        let costs = s.models.compactMap(\.cost).reduce(0, +)
        let todayCost = shape.models.compactMap { table.cost(part($0.1, of: s.today), model: $0.0) }.reduce(0, +)
        s.costWindow = CostEstimate(dollars: costs, unpricedTokens: s.models.filter { $0.cost == nil }.map(\.tokens.total).reduce(0, +))
        s.costAllTime = CostEstimate(dollars: costs * shape.allTime, unpricedTokens: s.costWindow.unpricedTokens * Int64(shape.allTime.rounded(.up)))
        s.costToday = CostEstimate(dollars: todayCost, unpricedTokens: shape.models.filter { table.price(for: $0.0) == nil }.map { part($0.1, of: s.today).total }.reduce(0, +))
        s.agents = [AgentPresence(kind: kind, sessions: shape.sessions.total, windowTokens: s.window.total, running: s.running.count, hasTokens: kind != .cursor)]
        return s
    }
}

/// A few lines that look like a shell, for the pane beside the dashboard.
final class FakeTerminal: NSView {
    var theme: AgentPanelTheme { didSet { needsDisplay = true } }
    init(theme: AgentPanelTheme) {
        self.theme = theme
        super.init(frame: .zero)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        func color(_ hex: UInt32) -> NSColor { NSColor(hex: hex) }
        let ink = color(theme.foreground), dim = color(theme.foreground).withAlphaComponent(0.55)
        let prompt = color(theme.ansi[theme.isDark ? 12 : 4]), ok = color(theme.ansi[theme.isDark ? 10 : 2])
        let lines: [[(String, NSColor)]] = [
            [("aurora ", prompt), ("❯ ", ok), ("git status", ink)],
            [("On branch main", ink)],
            [("nothing to commit, working tree clean", dim)],
            [("aurora ", prompt), ("❯ ", ok), ("swift test", ink)],
            [("Building for debugging...", dim)],
            [("✔ Test run with 128 tests passed after 2.31 seconds.", ok)],
            [("aurora ", prompt), ("❯ ", ok), ("ls Sources", ink)],
            [("Aurora      AuroraCLI   AuroraKit   Resources", ink)],
            [("aurora ", prompt), ("❯ ", ok)],
        ]
        var y: CGFloat = 2
        for line in lines {
            var x: CGFloat = 0
            for (text, colour) in line {
                let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: colour])
                s.draw(at: CGPoint(x: x, y: y))
                x += s.size().width
            }
            y += 20
        }
    }
}

/// A sheet like the panel's: the theme's ground, a split with a terminal and the dashboard.
@MainActor
final class DemoSheet: NSView {
    let host = SplitHostView(frame: .zero)
    let dashboard: AgentDashboardView
    let terminal: FakeTerminal
    let terminalID = PaneID("term"), agentsID = PaneID("agents")
    var theme: AgentPanelTheme { didSet { apply() } }
    var showsTerminal = true { didSet { arrange() } }

    init(theme: AgentPanelTheme) {
        self.theme = theme
        dashboard = AgentDashboardView(theme: theme)
        terminal = FakeTerminal(theme: theme)
        super.init(frame: .zero)
        wantsLayer = true
        host.reduceMotionOverride = true
        host.bleed = NSEdgeInsets(top: 10, left: 18, bottom: 14, right: 18)
        addSubview(host)
        apply()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        host.frame = bounds.insetBy(dx: 18, dy: 0).inset(top: 52, bottom: 14)
        arrange()
    }

    func apply() {
        layer?.backgroundColor = NSColor(hex: theme.background).cgColor
        var style = SplitStyle()
        style.isDark = theme.isDark
        style.background = NSColor(hex: theme.background)
        host.style = style
        dashboard.theme = theme
        terminal.theme = theme
        appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
    }

    func arrange() {
        guard bounds.width > 0 else { return }
        var tree = SplitTree(showsTerminal ? terminalID : agentsID)
        if showsTerminal {
            tree.insert(agentsID, at: .root(.right))
            let share = min(0.62, max(0.42, 1 - 400 / Double(host.bounds.width + 36)))
            tree.setRatio(share, at: .root)
            tree.focus(terminalID)
        }
        host.show(tree, views: showsTerminal ? [terminalID: terminal, agentsID: dashboard] : [agentsID: dashboard], animated: false)
    }
}

extension CGRect {
    func inset(top: CGFloat, bottom: CGFloat) -> CGRect { CGRect(x: minX, y: minY + top, width: width, height: height - top - bottom) }
}

enum Themes {
    static let dark = AgentPanelTheme.standard
    static let light = AgentPanelTheme(
        background: 0xFAFAF7, foreground: 0x1F2328,
        ansi: [0x24292F, 0xCF222E, 0x116329, 0x9A6700, 0x0969DA, 0x8250DF, 0x1B7C83, 0x6E7781,
               0x57606A, 0xA40E26, 0x1A7F37, 0x633C01, 0x218BFF, 0xA475F9, 0x3192AA, 0x8C959F],
        isDark: false)
}
