import Foundation

/// Claude Code: `~/.claude/projects/<folder>/<session>.jsonl`, and the subagents' files below `<session>/subagents/`.
/// One JSON object per line. An answer of the model is a line with `"type":"assistant"` and `message.usage`:
/// `input_tokens`, `output_tokens`, `cache_creation_input_tokens` (split by `cache_creation.ephemeral_1h_input_tokens`),
/// `cache_read_input_tokens`, plus `message.model`, `message.id`, `requestId`, `sessionId`, `cwd`, `timestamp`.
/// One answer is written once per content block, with the same id and the same usage: it counts once. Lines copied
/// into a forked session carry `forkedFrom` and are not counted again.
/// Workflow agents write below `<session>/subagents/workflows/<run>/`; they are read like the rest (the walk goes 8 deep).
/// Claude Code deletes transcripts older than `cleanupPeriodDays` (30 by default) on its own: their numbers stay.
struct ClaudeCodeReader: AgentReader {
    let root: String
    var agent: AgentKind { .claude }
    var roots: [String] { [root] }
    var appends: Bool { true }
    var keepsGone: Bool { true }

    func units() -> [FileStat] { Folder.files(under: root) { $0.hasSuffix(".jsonl") } }

    func unit(for path: String) -> FileStat? {
        guard Folder.isInside(path, root), path.hasSuffix(".jsonl") else { return nil }
        return FileStat.of(path)
    }

    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64 {
        let fallbackSession = ((unit.path as NSString).lastPathComponent as NSString).deletingPathExtension
        var found: [Parsed] = []
        guard let result = LineReader.read(path: unit.path, from: ledger.offset, line: { line in
            guard Bytes.contains(line, "\"usage\"") else { return }
            if let parsed = Self.parse(line, fallbackSession: fallbackSession) { found.append(parsed) }
        }) else { return 0 }
        for parsed in found where ledger.remember(parsed.key) { ledger.add(parsed.event) }
        ledger.offset = result.offset
        return result.bytes
    }

    struct Parsed {
        var event: UsageEvent
        var key: String
    }

    /// One line, or nil when it is not a counted answer of the model.
    static func parse(_ line: UnsafeBufferPointer<UInt8>, fallbackSession: String) -> Parsed? {
        var type: String?, session: String?, cwd: String?, time: Double?, request: String?, forked = false
        var id: String?, model: String?, tokens = TokenCounts(), hasUsage = false
        var skim = JSONSkim(line)
        let ok = skim.object { s, key in
            if key.is("type") { type = s.string(limit: 64); return true }
            if key.is("sessionId") { session = s.string(limit: 128); return true }
            if key.is("cwd") { cwd = s.string(limit: 2048); return true }
            if key.is("timestamp") { time = s.string(limit: 64).flatMap(Timestamp.parse); return true }
            if key.is("requestId") { request = s.string(limit: 128); return true }
            if key.is("forkedFrom") { forked = s.skip() != .null; return true }
            if key.is("message") {
                return s.object { s, key in
                    if key.is("id") { id = s.string(limit: 128); return true }
                    if key.is("model") { model = s.string(limit: 128); return true }
                    if key.is("usage") {
                        hasUsage = true
                        return s.object { s, key in
                            if key.is("input_tokens") { tokens.input = max(0, s.int() ?? 0); return true }
                            if key.is("output_tokens") { tokens.output = max(0, s.int() ?? 0); return true }
                            if key.is("cache_creation_input_tokens") { tokens.cacheWrite = max(0, s.int() ?? 0); return true }
                            if key.is("cache_read_input_tokens") { tokens.cacheRead = max(0, s.int() ?? 0); return true }
                            if key.is("cache_creation") {
                                return s.object { s, key in
                                    if key.is("ephemeral_1h_input_tokens") { tokens.cacheWrite1h = max(0, s.int() ?? 0); return true }
                                    return s.skip() != nil
                                }
                            }
                            return s.skip() != nil
                        }
                    }
                    return s.skip() != nil
                }
            }
            return s.skip() != nil
        }
        guard ok, type == "assistant", hasUsage, !forked, let time else { return nil }
        let name = model ?? "unknown"
        guard tokens.total > 0 || name != "<synthetic>" else { return nil }
        tokens.cacheWrite1h = min(tokens.cacheWrite1h, tokens.cacheWrite)
        tokens.messages = 1
        let sessionID = session ?? fallbackSession
        let key = id.map { "\($0):\(request ?? "")" } ?? "\(sessionID):\(time)"
        return Parsed(event: UsageEvent(time: time, session: sessionID, model: name, project: cwd, tokens: tokens), key: key)
    }
}
