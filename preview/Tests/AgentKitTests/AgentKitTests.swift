import Foundation
import SQLite3
import Synchronization
@testable import AgentKit
import Testing
import TestWaits

/// Reads a unit fresh, as the index does.
private func read(_ reader: any AgentReader, _ path: String, into ledger: FileLedger? = nil) throws -> FileLedger {
    let unit = try #require(reader.unit(for: path))
    let index = AgentIndex(readers: [reader])
    if let ledger { index.store(ledger) }
    return index.read(.init(reader: reader, unit: unit)).0
}

private func total(_ ledger: FileLedger) -> TokenCounts { ledger.buckets.values.reduce(TokenCounts(), +) }

@Suite struct SkimTests {
    private func skim(_ text: String, _ body: (inout JSONSkim) -> Void) {
        var bytes = Array(text.utf8)
        bytes.withUnsafeMutableBufferPointer { b in
            var s = JSONSkim(UnsafeBufferPointer(b))
            body(&s)
        }
    }

    @Test func readsWantedFieldsAndStepsOverTheRest() {
        var name: String?, count: Int64?, flag: Bool?
        skim(#"{"big":{"a":[1,2,{"b":"}]\""}],"c":"x\"y"},"name":"caf\u00e9 \ud83d\ude00\n","count":1234,"flag":true,"tail":null}"#) { s in
            let ok = s.object { s, key in
                if key.is("name") { name = s.string(); return true }
                if key.is("count") { count = s.int(); return true }
                if key.is("flag") { flag = s.bool(); return true }
                return s.skip() != nil
            }
            #expect(ok)
        }
        #expect(name == "café 😀\n")
        #expect(count == 1234)
        #expect(flag == true)
    }

    @Test func damagedInputIsRefusedNotCrashed() {
        for text in [#"{"a":"#, #"{"a":1,"#, #"{"a":"unterminated"#, "{", "", "[1,2]", #"{"a" 1}"#, #"{"a":tru}"#, String(repeating: "{", count: 5000)] {
            skim(text) { s in
                #expect(!s.object { s, _ in s.skip() != nil })
            }
        }
    }

    @Test func numbersInOtherShapes() {
        var values: [Double] = []
        skim(#"{"a":-12,"b":1.5e3,"c":"7","d":0}"#) { s in
            _ = s.object { s, _ in
                if let n = s.number() { values.append(n) }
                return true
            }
        }
        #expect(values == [-12, 1500, 0])
    }

    @Test func timestamps() {
        #expect(Timestamp.parse("1970-01-01T00:00:00Z") == 0)
        #expect(Timestamp.parse("2026-12-18T12:00:00.500Z") == 1_797_595_200.5)
        #expect(Timestamp.parse("2026-12-18T15:00:00+03:00") == 1_797_595_200)
        #expect(Timestamp.parse("2026-12-18T15:00:00.000+0300") == 1_797_595_200)
        #expect(Timestamp.parse("garbage") == nil)
        #expect(Timestamp.parse("2026-13-01T00:00:00Z") == nil)
    }
}

@Suite struct ClaudeCodeTests {
    let home: FakeHome
    let reader: ClaudeCodeReader
    let path: String

    init() throws {
        home = try FakeHome()
        reader = ClaudeCodeReader(root: home.places.claude)
        path = home.root.appendingPathComponent(".claude/projects/-Users-me-zembil/s1.jsonl").path
    }

    @Test func countsEachAnswerOnceAndSkipsCopiesResultsAndDamage() throws {
        let s = "s1", cwd = "/Users/me/zembil", t = When.ago(hours: 2)
        let lines = [
            FakeHome.claudeUser(session: s, cwd: cwd, time: t, text: FakeHome.secret),
            // One answer, written once per content block.
            FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_1", text: FakeHome.secret),
            FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_1"),
            FakeHome.claudeToolResult(session: s, time: t),
            FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_1"),
            // A second answer, with an hour-long cache write.
            FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_2", request: "req_2", input: 5, output: 7, write: 100, write1h: 60, read: 1000),
            // Copied into this session from another one.
            FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_0", request: "req_0", forked: true),
            // Damaged: cut in the middle, and not JSON at all.
            String(FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_9", request: "req_9").prefix(180)),
            "this is not json \"usage\" at all",
        ]
        try home.write(".claude/projects/-Users-me-zembil/s1.jsonl", lines.joined(separator: "\n") + "\n")
        let ledger = try read(reader, path)
        let sum = total(ledger)
        #expect(sum.messages == 2)
        #expect(sum.input == 15)
        #expect(sum.output == 27)
        #expect(sum.cacheWrite == 400)
        #expect(sum.cacheWrite1h == 60)
        #expect(sum.cacheRead == 5000)
        #expect(ledger.sessions["s1"]?.project == cwd)
        #expect(Set(ledger.buckets.keys.map(\.model)) == ["claude-opus-5-5"])
    }

    @Test func aLineStillBeingWrittenWaitsForItsNewline() throws {
        let s = "s1", cwd = "/Users/me/zembil", t = When.ago(hours: 1)
        let whole = FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_1")
        let second = FakeHome.claudeAssistant(session: s, cwd: cwd, time: t, id: "msg_2", request: "req_2")
        let cut = second.index(second.startIndex, offsetBy: 200)
        try home.write(".claude/projects/-Users-me-zembil/s1.jsonl", whole + "\n" + second[..<cut])
        var ledger = try read(reader, path)
        #expect(total(ledger).messages == 1)
        #expect(ledger.offset == Int64(whole.utf8.count + 1))

        // The rest arrives, and a copy of the first answer after it.
        try home.append(".claude/projects/-Users-me-zembil/s1.jsonl", String(second[cut...]) + "\n" + whole + "\n")
        ledger = try read(reader, path, into: ledger)
        #expect(total(ledger).messages == 2)
        #expect(total(ledger).output == 40)
    }

    @Test func aReplacedFileIsReadAgainFromTheStart() throws {
        let t = When.ago(hours: 1)
        try home.write(".claude/projects/-Users-me-zembil/s1.jsonl", FakeHome.claudeAssistant(session: "s1", cwd: "/a", time: t, id: "m1") + "\n" + FakeHome.claudeAssistant(session: "s1", cwd: "/a", time: t, id: "m2") + "\n")
        let first = try read(reader, path)
        #expect(total(first).messages == 2)
        try FileManager.default.removeItem(atPath: path)
        try home.write(".claude/projects/-Users-me-zembil/s1.jsonl", FakeHome.claudeAssistant(session: "s1", cwd: "/a", time: t, id: "m3") + "\n")
        let again = try read(reader, path, into: first)
        #expect(total(again).messages == 1)
    }
}

@Suite struct CodexTests {
    @Test func countsTheGrowthOfTheTotals() throws {
        let home = try FakeHome()
        let reader = CodexReader(root: home.places.codex)
        let relative = ".codex/sessions/2026/12/18/rollout-2026-12-18T10-00-00-0199a213-81c0-7800-8aa1-bbab2a035a53.jsonl"
        let lines = [
            FakeHome.codexMeta(id: "0199a213-81c0-7800-8aa1-bbab2a035a53", cwd: "/Users/me/site", time: When.ago(hours: 3)),
            FakeHome.codexTurn(model: "gpt-5-codex", cwd: "/Users/me/site", time: When.ago(hours: 3)),
            FakeHome.codexMessage(time: When.ago(hours: 3), text: FakeHome.secret),
            #"{"timestamp":"\#(When.ago(hours: 3))","type":"event_msg","payload":{"type":"token_count","info":null,"rate_limits":null}}"#,
            FakeHome.codexTokens(time: When.ago(hours: 3), input: 1000, cached: 600, output: 50, lastInput: 1000, lastCached: 600, lastOutput: 50),
            // Written twice: adds nothing.
            FakeHome.codexTokens(time: When.ago(hours: 3), input: 1000, cached: 600, output: 50, lastInput: 1000, lastCached: 600, lastOutput: 50),
            "{\"timestamp\":\"broken",
            FakeHome.codexTokens(time: When.ago(hours: 2), input: 2500, cached: 1800, output: 80, lastInput: 1500, lastCached: 1200, lastOutput: 30),
        ]
        try home.write(relative, lines.joined(separator: "\n") + "\n")
        let ledger = try read(reader, home.root.appendingPathComponent(relative).path)
        let sum = total(ledger)
        #expect(sum.cacheRead == 1800)
        #expect(sum.input == 700)
        #expect(sum.output == 80)
        #expect(sum.messages == 2)
        #expect(ledger.sessions.keys.first == "0199a213-81c0-7800-8aa1-bbab2a035a53")
        #expect(ledger.sessions.values.first?.project == "/Users/me/site")
        #expect(ledger.buckets.keys.first?.model == "gpt-5-codex")
    }
}

@Suite struct OtherReaderTests {
    @Test func gemini() throws {
        let home = try FakeHome()
        let reader = GeminiReader(root: home.places.gemini)
        let chat = """
        {"sessionId":"g1","projectHash":"abc","startTime":"\(When.ago(hours: 5))","lastUpdated":"\(When.ago(hours: 4))","messages":[
          {"id":"1","timestamp":"\(When.ago(hours: 5))","type":"user","content":"\(FakeHome.secret)"},
          {"id":"2","timestamp":"\(When.ago(hours: 4.5))","type":"gemini","content":"ok","model":"gemini-2.5-pro","thoughts":[],
           "tokens":{"input":1200,"output":40,"cached":1000,"thoughts":10,"tool":5,"total":1255}}]}
        """
        try home.write(".gemini/tmp/abc/chats/session-2026-12-18T09-00-g1.json", chat)
        try home.write(".gemini/tmp/abc/.project_root", "/Users/me/garden\n")
        try home.write(".gemini/tmp/abc/chats/session-broken.json", "{\"sessionId\":")
        let ledger = try read(reader, home.root.appendingPathComponent(".gemini/tmp/abc/chats/session-2026-12-18T09-00-g1.json").path)
        let sum = total(ledger)
        #expect(sum.input == 205)
        #expect(sum.cacheRead == 1000)
        #expect(sum.output == 50)
        #expect(ledger.sessions["g1"]?.project == "/Users/me/garden")
        let broken = try read(reader, home.root.appendingPathComponent(".gemini/tmp/abc/chats/session-broken.json").path)
        #expect(broken.buckets.isEmpty)
        #expect(reader.units().count == 2)
    }

    @Test func openCodeDatabaseAndOlderFiles() throws {
        let home = try FakeHome()
        let reader = OpenCodeReader(root: home.places.opencode)
        try FileManager.default.createDirectory(at: home.root.appendingPathComponent(".local/share/opencode"), withIntermediateDirectories: true)
        var db: OpaquePointer?
        #expect(sqlite3_open(reader.database, &db) == SQLITE_OK)
        let created = Int64(When.now.timeIntervalSince1970 * 1000) - 3_600_000
        let sql = """
            CREATE TABLE session_v2 (id text PRIMARY KEY, project_id text, directory text NOT NULL, title text, model text, cost real,
              tokens_input integer, tokens_output integer, tokens_reasoning integer, tokens_cache_read integer, tokens_cache_write integer,
              time_created integer NOT NULL, time_updated integer NOT NULL);
            CREATE TABLE account (id text, access_token text);
            INSERT INTO account VALUES ('a', 'never-read-this-token');
            INSERT INTO session_v2 VALUES ('ses_1', 'p', '/Users/me/notes', '\(FakeHome.secret)', 'anthropic/claude-sonnet-5-5', 0.1, 100, 20, 5, 3000, 400, \(created), \(created + 600_000));
            INSERT INTO session_v2 VALUES ('ses_2', 'p', '/Users/me/notes', 'idle', '{"providerID":"x","modelID":"m-2"}', 0, 0, 0, 0, 0, 0, \(created), \(created));
            """
        #expect(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
        sqlite3_close(db)
        let ledger = try read(reader, reader.database)
        let sum = total(ledger)
        #expect(sum.input == 100)
        #expect(sum.output == 25)
        #expect(sum.cacheRead == 3000)
        #expect(sum.cacheWrite == 400)
        #expect(ledger.sessions.count == 2)
        #expect(ledger.buckets.keys.first?.model == "claude-sonnet-5-5")

        let message = #"{"id":"msg_1","sessionID":"ses_old","role":"assistant","modelID":"claude-haiku-5-5","providerID":"anthropic","time":{"created":\#(created),"completed":\#(created + 2000)},"path":{"cwd":"/Users/me/old","root":"/Users/me/old"},"tokens":{"input":7,"output":3,"reasoning":1,"cache":{"read":50,"write":9}}}"#
        try home.write(".local/share/opencode/storage/message/ses_old/msg_1.json", message)
        try home.write(".local/share/opencode/storage/message/ses_old/msg_2.json", #"{"id":"msg_2","sessionID":"ses_old","role":"user","content":"\#(FakeHome.secret)"}"#)
        #expect(reader.units().count == 2)
        let old = try read(reader, home.root.appendingPathComponent(".local/share/opencode/storage/message/ses_old/msg_1.json").path)
        #expect(total(old) == TokenCounts(input: 7, output: 4, cacheRead: 50, cacheWrite: 9, messages: 1))
    }

    @Test func cursorChatsAreSessionsWithoutTokens() throws {
        let home = try FakeHome()
        let reader = CursorReader(root: home.places.cursor)
        try home.write(".cursor/chats/ws1/chat-a/store.db", "x")
        try home.write(".cursor/chats/ws1/chat-b/store.db", "y")
        try home.write(".cursor/chats/ws1/chat-b/other.txt", "z")
        #expect(reader.units().count == 2)
        let ledger = try read(reader, home.root.appendingPathComponent(".cursor/chats/ws1/chat-a/store.db").path)
        #expect(ledger.sessions.keys.first == "chat-a")
        #expect(ledger.buckets.isEmpty)
    }
}

@Suite struct SummaryTests {
    private func ledger(_ agent: AgentKind, _ events: [UsageEvent]) -> FileLedger {
        var ledger = FileLedger(path: "/x/\(UUID().uuidString)", agent: agent)
        events.forEach { ledger.add($0) }
        return ledger
    }

    private func event(_ hoursAgo: Double, session: String, model: String = "claude-opus-5-5", project: String? = "/Users/me/zembil", input: Int64 = 1_000_000, read: Int64 = 3_000_000) -> UsageEvent {
        UsageEvent(time: When.now.timeIntervalSince1970 - hoursAgo * 3600, session: session, model: model, project: project,
                   tokens: TokenCounts(input: input, output: 100_000, cacheRead: read, cacheWrite: 0, messages: 1))
    }

    @Test func daysModelsProjectsCostAndRunning() {
        // "old" is older than the chart's 30 days: in all time only.
        let claude = ledger(.claude, [event(1, session: "a"), event(2, session: "a"), event(30, session: "b", project: "/Users/me/site"), event(24 * 40, session: "old")])
        let codex = ledger(.codex, [event(3, session: "c", model: "gpt-5-codex", project: "/Users/me/site")])
        let running = [RunningProcess(kind: .claude, pid: 42, parent: 1000, cwd: "/Users/me/zembil", started: When.now.addingTimeInterval(-600)),
                       RunningProcess(kind: .codex, pid: 43, parent: 1000, cwd: "/Users/me/elsewhere", started: When.now.addingTimeInterval(-60))]
        let s = AgentSummarizer.snapshot([claude, codex], running: running, now: When.now, calendar: When.calendar)
        #expect(s.days.count == 30 && AgentSnapshot.windowDays == 30)
        #expect(s.today.messages == 3)
        #expect(s.days.dropLast().last?.tokens.messages == 1)
        #expect(s.window.messages == 4)
        #expect(s.today.cacheHitRatio == 0.75)
        #expect(s.models.first?.model == "claude-opus-5-5")
        #expect(s.models.first?.displayName == "Opus 5.5")
        // 3 answers of Opus 5.5 in the window: 3M input at $4, 0.3M output at $20, 9M cache reads at $0.20.
        #expect(abs((s.costWindow.dollars) - (12 + 6 + 1.8)) < 0.0001)
        #expect(s.costWindow.unpricedTokens == 4_100_000)
        // All time adds the old session: 4 answers of Opus 5.5 (4M input, 0.4M output, 12M cache reads) and Codex's.
        #expect(s.allTime.messages == 5 && s.allTime.total == s.window.total + 4_100_000)
        #expect(abs(s.costAllTime.dollars - (16 + 8 + 2.4)) < 0.0001)
        #expect(s.costAllTime.unpricedTokens == 4_100_000)
        #expect(s.projects.map(\.name) == ["zembil", "site"])
        #expect(s.projects.last?.agents == [.claude, .codex])
        #expect(s.sessionsTotal == 4)
        #expect(s.sessionsToday == 2)
        #expect(s.running.count == 2)
        #expect(s.running.last?.folder == "zembil")
        #expect(s.running.last?.tokensToday == 8_200_000)
        #expect(s.running.first?.tokensToday == nil)
        #expect(s.agents.map(\.kind) == [.claude, .codex])
    }

    @Test func longestByActiveHoursNotBySpan() {
        // Resumed after three days: active two hours. The other worked five hours in a row.
        let resumed = ledger(.claude, [event(80, session: "resumed"), event(1, session: "resumed")])
        let steady = ledger(.claude, (0 ..< 5).map { event(Double(10 + $0), session: "steady") })
        let s = AgentSummarizer.snapshot([resumed, steady], running: [], now: When.now, calendar: When.calendar)
        #expect(s.longest.first?.session == "steady")
        #expect(s.longest.first?.activeSeconds == TimeInterval(14400))
        #expect(s.longest.last?.activeSeconds == TimeInterval(7200))
    }

    @Test func modelNamesAndPrices() {
        #expect(ModelName.display("claude-haiku-4-5-20251001") == "Haiku 4.5")
        #expect(ModelName.display("claude-fable-5-2") == "Fable 5.2")
        #expect(ModelName.display("anthropic/claude-sonnet-5-5") == "Sonnet 5.5")
        #expect(ModelName.display("gpt-5-codex") == "GPT-5 Codex")
        #expect(ModelName.display("gpt-5.1-codex-max") == "GPT-5.1 Codex Max")
        #expect(ModelName.display("gpt-5-2025-08-07") == "GPT-5")
        #expect(ModelName.display("openai/gpt-4o-mini") == "GPT-4o Mini")
        #expect(ModelName.display("gemini-2.5-pro") == "Gemini 2.5 Pro")
        #expect(ModelName.display("gemini-2.5-flash-lite-preview-06-17") == "Gemini 2.5 Flash Lite Preview")
        #expect(ModelName.display("o3") == "o3")
        #expect(ModelName.display("qwen3-coder") == "qwen3-coder")
        let table = PriceTable.standard
        #expect(table.price(for: "claude-opus-5-5")?.input == 4)
        #expect(table.price(for: "claude-opus-5")?.input == 5)
        #expect(table.price(for: "claude-opus-5-20260101")?.input == 5)
        #expect(table.price(for: "us.anthropic.claude-sonnet-5-5")?.cacheRead == 0.10)
        #expect(table.price(for: "claude-haiku-5-5[1m]")?.output == 0.5)
        #expect(table.price(for: "gpt-5") == nil)
        let oneHour = table.cost(TokenCounts(cacheWrite: 1_000_000, cacheWrite1h: 1_000_000), model: "claude-opus-5-5")
        #expect(oneHour == 8)
    }
}

/// Message text never leaves a reader: not in the numbers, not in the index on disk.
@Suite struct PrivacyTests {
    @Test func aSecretInAMessageAppearsNowhere() async throws {
        let home = try FakeHome()
        let cwd = "/Users/me/private-folder/zembil"
        let t = When.ago(hours: 1)
        try home.write(".claude/projects/-Users-me-zembil/s1.jsonl", [
            FakeHome.claudeUser(session: "s1", cwd: cwd, time: t, text: FakeHome.secret),
            FakeHome.claudeAssistant(session: "s1", cwd: cwd, time: t, id: "m1", text: FakeHome.secret),
        ].joined(separator: "\n") + "\n")
        try home.write(".codex/sessions/2026/12/18/rollout-x-0199a213-81c0-7800-8aa1-bbab2a035a53.jsonl", [
            FakeHome.codexMeta(id: "c1", cwd: cwd, time: t),
            FakeHome.codexMessage(time: t, text: FakeHome.secret),
            FakeHome.codexTokens(time: t, input: 10, cached: 0, output: 5, lastInput: 10, lastCached: 0, lastOutput: 5),
        ].joined(separator: "\n") + "\n")
        let index = AgentIndex(readers: home.places.readers())
        for item in index.changes().work { index.store(index.read(item).0) }
        let snapshot = AgentSummarizer.snapshot(Array(index.ledgers.values), running: [], now: When.now, calendar: When.calendar)
        #expect(snapshot.window.messages == 2)

        let saved = home.root.appendingPathComponent("index.plist")
        try index.save(to: saved)
        let indexText = String(decoding: try Data(contentsOf: saved), as: UTF8.self)
        let snapshotText = String(reflecting: snapshot)
        for needle in ["TOPSECRET", "hunter2", "sk-ant"] {
            #expect(!snapshotText.contains(needle))
            #expect(!indexText.contains(needle))
            #expect(!String(reflecting: index.ledgers).contains(needle))
        }
        // Folders are shown by name only.
        #expect(snapshot.projects.map(\.name) == ["zembil"])
        #expect(!snapshotText.contains("private-folder"))
    }
}

@Suite(.serialized) struct MonitorTests {
    @Test func firstScanThenAppendedLinesThroughTheIndex() async throws {
        let home = try FakeHome()
        let file = ".claude/projects/-Users-me-zembil/s1.jsonl"
        let now = When.iso(Date())
        try home.write(file, FakeHome.claudeAssistant(session: "s1", cwd: "/Users/me/zembil", time: now, id: "m1") + "\n")
        let indexURL = home.root.appendingPathComponent("Zembil/agents-index.plist")
        let monitor = AgentMonitor(options: .init(places: home.places, indexURL: indexURL, watchProcesses: false, interval: 0.05))
        let first = await withCheckedContinuation { (done: CheckedContinuation<AgentSnapshot, Never>) in
            nonisolated(unsafe) var resumed = false
            monitor.onSnapshot = { snapshot in
                guard !resumed, snapshot.progress.isFinished else { return }
                resumed = true
                done.resume(returning: snapshot)
            }
            monitor.setActive(true)
        }
        #expect(first.today.messages == 1)
        monitor.setActive(false)
        await until { FileManager.default.fileExists(atPath: indexURL.path) } // written in one step, so there means whole
        #expect(FileManager.default.fileExists(atPath: indexURL.path))

        // A new monitor starts from the index and reads only the appended line.
        try home.append(file, FakeHome.claudeAssistant(session: "s1", cwd: "/Users/me/zembil", time: now, id: "m2", request: "r2") + "\n")
        let again = AgentMonitor(options: .init(places: home.places, indexURL: indexURL, watchProcesses: false, interval: 0.05))
        let lines = LogLines()
        again.onLog = { lines.add($0) }
        let second = await withCheckedContinuation { (done: CheckedContinuation<AgentSnapshot, Never>) in
            nonisolated(unsafe) var resumed = false
            again.onSnapshot = { snapshot in
                guard !resumed, snapshot.progress.isFinished, snapshot.today.messages == 2 else { return }
                resumed = true
                done.resume(returning: snapshot)
            }
            again.setActive(true)
        }
        #expect(second.today.messages == 2)
        #expect(lines.all.contains { $0.contains("index loaded: 1 files") })
        again.setActive(false)
    }
}

final class LogLines: @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [String] = []
    func add(_ line: String) { lock.withLock { lines.append(line) } }
    var all: [String] { lock.withLock { lines } }
}

/// Reading leaves no big buffers behind: they come from the system, a few are reused during a scan, then given back.
@Suite struct ReadBufferTests {
    @Test func aLineLongerThanTheBufferIsReadWholeAndNothingStaysPooled() throws {
        let home = try FakeHome()
        let pool = LineBuffers()
        let long = String(repeating: "x", count: LineReader.chunk * 2 + 17)
        let url = try home.write("long.jsonl", "first\n" + long + "\nlast\npartial")
        var lengths: [Int] = []
        let result = try #require(LineReader.read(path: url.path, from: 0, pool: pool) { lengths.append($0.count) })
        #expect(lengths == [5, long.utf8.count, 4])
        #expect(result.offset == Int64(6 + long.utf8.count + 1 + 5))
        // The grown buffer is not kept; a normal one is, until the scan ends.
        #expect(pool.pooled == 0)
        let short = try home.write("short.jsonl", "a\nb\n")
        _ = LineReader.read(path: short.path, from: 0, pool: pool) { _ in }
        #expect(pool.pooled == 1)
        pool.drain()
        #expect(pool.pooled == 0)
    }

    @Test func manyFilesAtOnceKeepAtMostOneBufferPerCore() throws {
        let home = try FakeHome()
        let pool = LineBuffers()
        let urls = try (0 ..< 64).map { try home.write("f\($0).jsonl", String(repeating: "line\n", count: 100)) }
        let counts = Mutex([Int](repeating: 0, count: urls.count))
        DispatchQueue.concurrentPerform(iterations: urls.count) { i in
            var n = 0
            _ = LineReader.read(path: urls[i].path, from: 0, pool: pool) { _ in n += 1 }
            counts.withLock { $0[i] = n }
        }
        #expect(counts.withLock { $0 }.allSatisfy { $0 == 100 })
        #expect(pool.pooled >= 1 && pool.pooled <= pool.limit)
        pool.drain()
        #expect(pool.pooled == 0)
    }

    @Test func runningSessionsRefreshOnceAMinute() {
        #expect(AgentMonitor.wantsSnapshot(runningChanged: true, dayChanged: false, running: false, sinceLast: 1))
        #expect(AgentMonitor.wantsSnapshot(runningChanged: false, dayChanged: true, running: false, sinceLast: 1))
        #expect(!AgentMonitor.wantsSnapshot(runningChanged: false, dayChanged: false, running: true, sinceLast: 30))
        #expect(AgentMonitor.wantsSnapshot(runningChanged: false, dayChanged: false, running: true, sinceLast: 61))
        // Nothing runs: nothing to move on, no snapshot.
        #expect(!AgentMonitor.wantsSnapshot(runningChanged: false, dayChanged: false, running: false, sinceLast: 600))
    }
}
