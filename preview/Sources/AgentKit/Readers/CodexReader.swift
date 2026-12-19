import Foundation

/// Running token totals of a Codex session, as its `token_count` events carry them.
struct CodexUsage: Codable, Sendable, Equatable {
    var input: Int64 = 0
    var cached: Int64 = 0
    var output: Int64 = 0

    var isZero: Bool { input == 0 && cached == 0 && output == 0 }

    func covers(_ other: CodexUsage) -> Bool { input >= other.input && cached >= other.cached && output >= other.output }

    static func - (a: CodexUsage, b: CodexUsage) -> CodexUsage {
        CodexUsage(input: a.input - b.input, cached: a.cached - b.cached, output: a.output - b.output)
    }

    /// OpenAI counts the cached part inside `input_tokens`.
    var tokens: TokenCounts {
        TokenCounts(input: max(0, input - cached), output: max(0, output), cacheRead: max(0, min(cached, input)), messages: 1)
    }
}

/// Codex CLI: `~/.codex/sessions/YYYY/MM/DD/rollout-<time>-<uuid>.jsonl`. Each line `{"timestamp", "type", "payload"}`:
/// `session_meta` (payload `id`, `cwd`), `turn_context` (payload `model`, `cwd`) and `event_msg` with payload
/// `type: "token_count"` whose `info.total_token_usage` is the running total (`input_tokens` including
/// `cached_input_tokens`, `output_tokens`) and `info.last_token_usage` the last turn. We count the growth of the total, so
/// an event written twice adds nothing.
struct CodexReader: AgentReader {
    let root: String
    var agent: AgentKind { .codex }
    var roots: [String] { [root] }
    var appends: Bool { true }

    func units() -> [FileStat] { Folder.files(under: root) { Self.isRollout($0) } }

    func unit(for path: String) -> FileStat? {
        guard Folder.isInside(path, root), Self.isRollout(path) else { return nil }
        return FileStat.of(path)
    }

    static func isRollout(_ path: String) -> Bool {
        let name = (path as NSString).lastPathComponent
        return name.hasPrefix("rollout-") && name.hasSuffix(".jsonl")
    }

    /// The uuid at the end of the file name.
    static func session(fromName path: String) -> String {
        let stem = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        return stem.count > 36 ? String(stem.suffix(36)) : stem
    }

    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64 {
        var state = ledger.codex ?? CodexState()
        var events: [UsageEvent] = []
        let fallback = Self.session(fromName: unit.path)
        guard let result = LineReader.read(path: unit.path, from: ledger.offset, line: { line in
            Self.handle(line, state: &state, fallback: fallback).map { events.append($0) }
        }) else { return 0 }
        for event in events { ledger.add(event) }
        // A session that has not spent anything yet is still a session.
        if events.isEmpty, let session = state.session, ledger.sessions[session] == nil, ledger.offset == 0, result.offset > 0 {
            ledger.mark(session: session, at: unit.modified, project: state.project)
        }
        ledger.codex = state
        ledger.offset = result.offset
        return result.bytes
    }

    static func handle(_ line: UnsafeBufferPointer<UInt8>, state: inout CodexState, fallback: String) -> UsageEvent? {
        var type: String?, time: Double?
        var payloadType: String?, id: String?, cwd: String?, model: String?
        var total: CodexUsage?, last: CodexUsage?
        func usage(_ s: inout JSONSkim) -> CodexUsage? {
            var u = CodexUsage()
            let ok = s.object { s, key in
                if key.is("input_tokens") { u.input = s.int() ?? 0; return true }
                if key.is("cached_input_tokens") { u.cached = s.int() ?? 0; return true }
                if key.is("output_tokens") { u.output = s.int() ?? 0; return true }
                return s.skip() != nil
            }
            return ok ? u : nil
        }
        var skim = JSONSkim(line)
        let ok = skim.object { s, key in
            if key.is("type") { type = s.string(limit: 64); return true }
            if key.is("timestamp") { time = s.string(limit: 64).flatMap(Timestamp.parse); return true }
            if key.is("payload") {
                return s.object { s, key in
                    if key.is("type") { payloadType = s.string(limit: 64); return true }
                    if key.is("id") { id = s.string(limit: 128); return true }
                    if key.is("cwd") { cwd = s.string(limit: 2048); return true }
                    if key.is("model") { model = s.string(limit: 128); return true }
                    if key.is("info") {
                        if s.skipNull() { return true }
                        return s.object { s, key in
                            if key.is("total_token_usage") { total = usage(&s); return true }
                            if key.is("last_token_usage") { last = usage(&s); return true }
                            return s.skip() != nil
                        }
                    }
                    return s.skip() != nil
                }
            }
            return s.skip() != nil
        }
        guard ok else { return nil }
        switch type {
        case "session_meta":
            if let id { state.session = id }
            if let cwd { state.project = cwd }
            return nil
        case "turn_context":
            if let model { state.model = model }
            if let cwd { state.project = cwd }
            return nil
        case "event_msg" where payloadType == "token_count":
            var delta: CodexUsage?
            if let total {
                if let before = state.last, total.covers(before) { delta = total - before } else if state.last == nil { delta = total } else { delta = last ?? total }
                state.last = total
            } else {
                delta = last
            }
            guard let delta, !delta.isZero, let time else { return nil }
            return UsageEvent(time: time, session: state.session ?? fallback, model: state.model ?? "unknown", project: state.project, tokens: delta.tokens)
        default:
            return nil
        }
    }
}

extension JSONSkim {
    /// Steps over a `null` and says so; leaves anything else.
    mutating func skipNull() -> Bool {
        var probe = self
        if probe.skip() == .null {
            self = probe
            return true
        }
        return false
    }
}
