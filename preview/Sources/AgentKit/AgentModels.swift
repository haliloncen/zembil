import Foundation

/// The command-line agents whose local files we read.
public enum AgentKind: String, CaseIterable, Codable, Sendable, Comparable {
    case claude, codex, opencode, gemini, cursor

    /// Product names; not translated.
    // Product names stay in every language. l10n-scan: off
    public var name: String {
        switch self {
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .opencode: "OpenCode"
        case .gemini: "Gemini CLI"
        case .cursor: "Cursor"
    // l10n-scan: on
        }
    }

    public static func < (a: AgentKind, b: AgentKind) -> Bool { allCases.firstIndex(of: a)! < allCases.firstIndex(of: b)! }
}

/// Tokens of some messages. `input` is what was sent fresh, without the cached part; the four parts add up to everything
/// the model read and wrote.
public struct TokenCounts: Codable, Sendable, Equatable, Hashable {
    public var input: Int64 = 0
    public var output: Int64 = 0
    public var cacheRead: Int64 = 0
    /// Every cache write; `cacheWrite1h` is the part kept for an hour (priced higher).
    public var cacheWrite: Int64 = 0
    public var cacheWrite1h: Int64 = 0
    public var messages: Int64 = 0

    public init(input: Int64 = 0, output: Int64 = 0, cacheRead: Int64 = 0, cacheWrite: Int64 = 0, cacheWrite1h: Int64 = 0, messages: Int64 = 0) {
        self.input = input
        self.output = output
        self.cacheRead = cacheRead
        self.cacheWrite = cacheWrite
        self.cacheWrite1h = cacheWrite1h
        self.messages = messages
    }

    public var total: Int64 { input + output + cacheRead + cacheWrite }
    /// Fresh input and output, without the cache.
    public var fresh: Int64 { input + output }
    public var cache: Int64 { cacheRead + cacheWrite }

    /// The part of the input that came from the cache. nil when nothing was read.
    public var cacheHitRatio: Double? {
        let read = input + cacheRead + cacheWrite
        return read > 0 ? Double(cacheRead) / Double(read) : nil
    }

    public static func + (a: TokenCounts, b: TokenCounts) -> TokenCounts {
        TokenCounts(input: a.input + b.input, output: a.output + b.output, cacheRead: a.cacheRead + b.cacheRead,
                    cacheWrite: a.cacheWrite + b.cacheWrite, cacheWrite1h: a.cacheWrite1h + b.cacheWrite1h, messages: a.messages + b.messages)
    }

    public static func += (a: inout TokenCounts, b: TokenCounts) { a = a + b }

    // Six numbers in a row: the index holds tens of thousands of these.
    public init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        input = try c.decode(Int64.self)
        output = try c.decode(Int64.self)
        cacheRead = try c.decode(Int64.self)
        cacheWrite = try c.decode(Int64.self)
        cacheWrite1h = try c.decode(Int64.self)
        messages = try c.decode(Int64.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        for v in [input, output, cacheRead, cacheWrite, cacheWrite1h, messages] { try c.encode(v) }
    }

    public var isEmpty: Bool { total == 0 && messages == 0 }
}

/// One answer of a model, as a reader hands it over: numbers, a time, names. Never text.
struct UsageEvent: Sendable, Equatable {
    var time: Double
    var session: String
    var model: String
    var project: String?
    var tokens: TokenCounts
}

/// Usage in one hour (UTC) of one session with one model.
struct BucketKey: Hashable, Codable, Sendable {
    var hour: Int32
    var model: String
    var session: String

    init(hour: Int32, model: String, session: String) {
        self.hour = hour
        self.model = model
        self.session = session
    }

    init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        hour = try c.decode(Int32.self)
        model = try c.decode(String.self)
        session = try c.decode(String.self)
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(hour)
        try c.encode(model)
        try c.encode(session)
    }
}

struct Bucket: Codable, Sendable {
    var key: BucketKey
    var tokens: TokenCounts
}

/// What a file says about a session: where it ran and when.
struct SessionMark: Codable, Sendable, Equatable {
    var project: String?
    var first: Double
    var last: Double

    mutating func extend(_ time: Double, project: String?) {
        first = min(first, time)
        last = max(last, time)
        if self.project == nil, let project { self.project = project }
    }
}

/// Text from outside, for a single line: control characters and direction marks out, length limited.
public enum CleanText {
    public static func line(_ s: String, limit: Int = 80) -> String {
        var out = ""
        for scalar in s.unicodeScalars {
            switch scalar.properties.generalCategory {
            case .control, .format, .lineSeparator, .paragraphSeparator, .surrogate, .privateUse, .unassigned: continue
            default: out.unicodeScalars.append(scalar)
            }
            if out.count >= limit { return out + "…" }
        }
        return out
    }

    /// The last component of a folder, which is all the dashboard shows of it.
    public static func folderName(_ path: String) -> String {
        let trimmed = path.hasSuffix("/") && path.count > 1 ? String(path.dropLast()) : path
        let name = (trimmed as NSString).lastPathComponent
        return line(name.isEmpty ? trimmed : name, limit: 48)
    }
}
