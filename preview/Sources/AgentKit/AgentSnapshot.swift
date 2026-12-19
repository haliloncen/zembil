import Foundation

/// Everything the dashboard shows, computed from the ledgers and the running processes. Numbers, times, model names and
/// folder names only.
public struct AgentSnapshot: Sendable, Equatable {
    public var date: Date
    /// The agents found on this Mac (files or a running process), in `AgentKind` order.
    public var agents: [AgentPresence] = []
    public var today = TokenCounts()
    /// The last `days.count` days, today included.
    public var window = TokenCounts()
    public var days: [DayUsage] = []
    /// Every session ever scanned (the ledgers keep them all), summed: the summary's "All time".
    public var allTime = TokenCounts()
    public var models: [ModelUsage] = []
    public var projects: [ProjectUsage] = []
    /// Every session ever scanned: the all-time count.
    public var sessionsTotal = 0
    public var sessionsToday = 0
    /// Sessions with something in the window (their last answer or mark in it).
    public var sessionsWindow = 0
    /// Time at work: for each session the hours in which its model answered, never more than its span in the period;
    /// sessions that ran side by side add up. A session without token counts (Cursor) counts its span.
    public var activeToday: TimeInterval = 0
    public var activeWindow: TimeInterval = 0
    public var activeAllTime: TimeInterval = 0
    public var running: [RunningSession] = []
    public var longest: [SessionDigest] = []
    public var costToday = CostEstimate()
    public var costWindow = CostEstimate()
    public var costAllTime = CostEstimate()
    public var progress = ScanProgress()
    /// The same numbers for each agent alone. The fields above are their sums (projects of the same folder merged), so the
    /// summary and the agents' own tabs always agree. Empty in an agent's own snapshot.
    public var tools: [AgentKind: AgentSnapshot] = [:]

    public init(date: Date = Date()) { self.date = date }

    /// The chart's days and the summary's middle range: a month (the owner's choice, 2026-12-18; it was 14).
    public static let windowDays = 30

    /// The agents that get a tab of their own, in `AgentKind` order: something in the window, or a process running now.
    /// An agent whose sessions are all older has nothing to show there and no tab.
    public var tabs: [AgentKind] {
        agents.map(\.kind).filter { kind in
            guard let tool = tools[kind] else { return false }
            return tool.sessionsWindow > 0 || !tool.running.isEmpty
        }
    }

    /// Tokens per session in the window; nil without sessions or without token counts.
    public var tokensPerSession: Int64? {
        sessionsWindow > 0 && window.total > 0 ? window.total / Int64(sessionsWindow) : nil
    }
}

public struct AgentPresence: Sendable, Equatable, Identifiable {
    public var kind: AgentKind
    public var sessions: Int
    public var windowTokens: Int64
    public var running: Int
    /// False for agents that keep no token counts on disk (Cursor).
    public var hasTokens: Bool
    public var id: AgentKind { kind }

    public init(kind: AgentKind, sessions: Int, windowTokens: Int64, running: Int, hasTokens: Bool) {
        self.kind = kind
        self.sessions = sessions
        self.windowTokens = windowTokens
        self.running = running
        self.hasTokens = hasTokens
    }
}

public struct DayUsage: Sendable, Equatable, Identifiable {
    public var start: Date
    public var tokens: TokenCounts
    public var byAgent: [AgentKind: Int64]
    public var id: Date { start }

    public init(start: Date, tokens: TokenCounts, byAgent: [AgentKind: Int64] = [:]) {
        self.start = start
        self.tokens = tokens
        self.byAgent = byAgent
    }
}

public struct ModelUsage: Sendable, Equatable, Identifiable {
    public var model: String
    public var agent: AgentKind
    public var tokens: TokenCounts
    /// nil when the price table does not know the model.
    public var cost: Double?
    public var id: String { agent.rawValue + "/" + model }

    public init(model: String, agent: AgentKind, tokens: TokenCounts, cost: Double?) {
        self.model = model
        self.agent = agent
        self.tokens = tokens
        self.cost = cost
    }

    /// "claude-opus-5-5" → "Opus 5.5"; other ids as they are.
    public var displayName: String { ModelName.display(model) }
}

public struct ProjectUsage: Sendable, Equatable, Identifiable {
    /// The folder's name, never its path.
    public var name: String
    public var tokens: TokenCounts
    public var sessions: Int
    public var last: Date
    public var agents: [AgentKind]
    public var id: String { name }

    public init(name: String, tokens: TokenCounts, sessions: Int, last: Date, agents: [AgentKind]) {
        self.name = name
        self.tokens = tokens
        self.sessions = sessions
        self.last = last
        self.agents = agents
    }
}

public struct RunningSession: Sendable, Equatable, Identifiable {
    public var kind: AgentKind
    public var pid: Int32
    /// Folder name of the process's working directory.
    public var folder: String
    public var since: Date
    /// Tokens of the matching session today, when one was found.
    public var tokensToday: Int64?
    public var model: String?
    public var id: Int32 { pid }

    public init(kind: AgentKind, pid: Int32, folder: String, since: Date, tokensToday: Int64? = nil, model: String? = nil) {
        self.kind = kind
        self.pid = pid
        self.folder = folder
        self.since = since
        self.tokensToday = tokensToday
        self.model = model
    }
}

public struct SessionDigest: Sendable, Equatable, Identifiable {
    public var kind: AgentKind
    public var session: String
    public var project: String?
    public var start: Date
    public var end: Date
    /// Hours in which the model answered, at most the span: what "long" means here.
    public var activeSeconds: TimeInterval
    public var tokens: TokenCounts
    public var id: String { kind.rawValue + "/" + session }
    public var seconds: TimeInterval { end.timeIntervalSince(start) }

    public init(kind: AgentKind, session: String, project: String?, start: Date, end: Date, activeSeconds: TimeInterval? = nil, tokens: TokenCounts) {
        self.kind = kind
        self.session = session
        self.project = project
        self.start = start
        self.end = end
        self.activeSeconds = activeSeconds ?? end.timeIntervalSince(start)
        self.tokens = tokens
    }
}

public struct CostEstimate: Sendable, Equatable {
    public var dollars: Double = 0
    /// Tokens of models the table has no price for.
    public var unpricedTokens: Int64 = 0
    public var tableDate: String = PriceTable.standard.date

    public init(dollars: Double = 0, unpricedTokens: Int64 = 0, tableDate: String = PriceTable.standard.date) {
        self.dollars = dollars
        self.unpricedTokens = unpricedTokens
        self.tableDate = tableDate
    }
}

public struct ScanProgress: Sendable, Equatable {
    public var filesDone = 0
    public var filesTotal = 0
    public var bytesRead: Int64 = 0
    public var seconds: Double = 0
    public var isFinished = false

    public init(filesDone: Int = 0, filesTotal: Int = 0, bytesRead: Int64 = 0, seconds: Double = 0, isFinished: Bool = false) {
        self.filesDone = filesDone
        self.filesTotal = filesTotal
        self.bytesRead = bytesRead
        self.seconds = seconds
        self.isFinished = isFinished
    }

    public var fraction: Double { filesTotal > 0 ? Double(filesDone) / Double(filesTotal) : (isFinished ? 1 : 0) }
}

public enum ModelName {
    /// "claude-opus-5-5" → "Opus 5.5", "claude-haiku-4-5-20251001" → "Haiku 4.5", "gpt-5-codex" → "GPT-5 Codex",
    /// "gemini-2.5-pro" → "Gemini 2.5 Pro"; other names unchanged.
    public static func display(_ id: String) -> String {
        var rest = id
        if let slash = rest.lastIndex(of: "/") { rest = String(rest[rest.index(after: slash)...]) }
        let lower = rest.lowercased()
        if lower.hasPrefix("gpt-") || lower.hasPrefix("gemini-") { return CleanText.line(words(lower), limit: 40) }
        guard let range = rest.range(of: "claude-") else { return CleanText.line(rest, limit: 40) }
        let parts = rest[range.upperBound...].split(separator: "-").map(String.init)
        guard let family = parts.first, family.allSatisfy(\.isLetter) else { return CleanText.line(rest, limit: 40) }
        let version = parts.dropFirst().prefix { $0.count <= 2 && $0.allSatisfy(\.isNumber) }
        let name = family.prefix(1).uppercased() + family.dropFirst()
        return version.isEmpty ? name : name + " " + version.joined(separator: ".")
    }

    /// "gpt-5.1-codex-max-2025-08-07" → "GPT-5.1 Codex Max": dates at the end go, words get a capital.
    private static func words(_ id: String) -> String {
        var parts = id.split(separator: "-").map(String.init)
        while parts.count > 2, let last = parts.last, last.count >= 2, last.allSatisfy(\.isNumber) { parts.removeLast() }
        guard let first = parts.first else { return id }
        var out: [String] = []
        var rest = parts.dropFirst()
        if first == "gpt" {
            out.append("GPT" + (rest.first.map { "-" + $0 } ?? ""))
            rest = rest.dropFirst()
        } else {
            out.append(first.prefix(1).uppercased() + first.dropFirst())
        }
        out += rest.map { $0.first?.isLetter == true ? $0.prefix(1).uppercased() + $0.dropFirst() : $0 }
        return out.joined(separator: " ")
    }
}
