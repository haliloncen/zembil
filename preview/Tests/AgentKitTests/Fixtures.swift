import Foundation
@testable import AgentKit

/// A made-up home folder with the agents' files. Every line is written here; nothing comes from the real Mac.
final class FakeHome {
    let root: URL
    static let secret = "sk-ant-api03-TOPSECRET-do-not-leak-4242 and my password is hunter2"

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("agentkit-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    var places: AgentPlaces { AgentPlaces(home: root.path) }

    @discardableResult
    func write(_ relative: String, _ text: String) throws -> URL {
        let url = root.appendingPathComponent(relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: false, encoding: .utf8)
        return url
    }

    func append(_ relative: String, _ text: String) throws {
        let handle = try FileHandle(forWritingTo: root.appendingPathComponent(relative))
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
        try handle.close()
    }

    // MARK: Claude Code lines

    static func claudeUser(session: String, cwd: String, time: String, text: String = "hello") -> String {
        #"{"parentUuid":null,"isSidechain":false,"type":"user","message":{"role":"user","content":"\#(text)"},"uuid":"u1","timestamp":"\#(time)","cwd":"\#(cwd)","sessionId":"\#(session)"}"#
    }

    static func claudeAssistant(session: String, cwd: String, time: String, id: String, request: String = "req_1", model: String = "claude-opus-5-5",
                                input: Int = 10, output: Int = 20, write: Int = 300, write1h: Int = 0, read: Int = 4000, text: String = "answer", forked: Bool = false) -> String {
        let fork = forked ? #","forkedFrom":{"sessionId":"older","messageUuid":"m0"}"# : ""
        return #"{"parentUuid":"u1","isSidechain":false,"cwd":"\#(cwd)","sessionId":"\#(session)","message":{"id":"\#(id)","type":"message","role":"assistant","model":"\#(model)","content":[{"type":"text","text":"\#(text)"},{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"echo \"usage\": {\"model\":\"fake\"}","model":"not-this"}}],"stop_reason":"end_turn","usage":{"input_tokens":\#(input),"cache_creation_input_tokens":\#(write),"cache_read_input_tokens":\#(read),"cache_creation":{"ephemeral_5m_input_tokens":\#(write - write1h),"ephemeral_1h_input_tokens":\#(write1h)},"output_tokens":\#(output),"service_tier":"standard"}},"requestId":"\#(request)","type":"assistant","uuid":"a-\#(id)","timestamp":"\#(time)"\#(fork)}"#
    }

    /// A tool result that carries a subagent's usage: not an answer of this session.
    static func claudeToolResult(session: String, time: String) -> String {
        #"{"type":"user","message":{"role":"user","content":[{"type":"tool_result","content":"done"}]},"toolUseResult":{"totalTokens":999,"usage":{"input_tokens":999,"output_tokens":999,"cache_read_input_tokens":999}},"timestamp":"\#(time)","sessionId":"\#(session)","cwd":"/tmp"}"#
    }

    // MARK: Codex lines

    static func codexMeta(id: String, cwd: String, time: String) -> String {
        #"{"timestamp":"\#(time)","type":"session_meta","payload":{"id":"\#(id)","timestamp":"\#(time)","cwd":"\#(cwd)","originator":"codex_cli_rs","cli_version":"0.50.0","instructions":"\#(secret)"}}"#
    }

    static func codexTurn(model: String, cwd: String, time: String) -> String {
        #"{"timestamp":"\#(time)","type":"turn_context","payload":{"cwd":"\#(cwd)","approval_policy":"on-request","model":"\#(model)","summary":"auto"}}"#
    }

    static func codexTokens(time: String, input: Int, cached: Int, output: Int, lastInput: Int, lastCached: Int, lastOutput: Int) -> String {
        #"{"timestamp":"\#(time)","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":\#(input),"cached_input_tokens":\#(cached),"output_tokens":\#(output),"reasoning_output_tokens":0,"total_tokens":\#(input + output)},"last_token_usage":{"input_tokens":\#(lastInput),"cached_input_tokens":\#(lastCached),"output_tokens":\#(lastOutput),"reasoning_output_tokens":0,"total_tokens":\#(lastInput + lastOutput)},"model_context_window":272000},"rate_limits":{"primary":{"used_percent":12.0}}}}"#
    }

    static func codexMessage(time: String, text: String) -> String {
        #"{"timestamp":"\#(time)","type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"\#(text)"}]}}"#
    }
}

/// Times relative to a fixed "now" so day buckets are predictable.
enum When {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    /// 2026-12-18 12:00 UTC, 15:00 in Istanbul.
    static let now = Date(timeIntervalSince1970: 1_797_595_200)

    static func iso(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: date)
    }

    static func ago(hours: Double) -> String { iso(now.addingTimeInterval(-hours * 3600)) }
}
