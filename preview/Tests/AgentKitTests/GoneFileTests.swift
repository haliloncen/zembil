import Foundation
@testable import AgentKit
import Testing

/// Claude Code deletes its transcripts after `cleanupPeriodDays` (30 by default); all time must not shrink with them.
/// Every line here is made up.
@Suite(.serialized) struct GoneFileTests {
    let home: FakeHome
    let cwd = "/Users/me/zembil"
    let top = ".claude/projects/-Users-me-zembil/s1.jsonl"
    let subagent = ".claude/projects/-Users-me-zembil/s1/subagents/agent-a1.jsonl"
    let workflow = ".claude/projects/-Users-me-zembil/s1/subagents/workflows/wf_1a2b-3c/agent-b2.jsonl"
    let journal = ".claude/projects/-Users-me-zembil/s1/subagents/workflows/wf_1a2b-3c/journal.jsonl"
    let codex = ".codex/sessions/2026/12/18/rollout-x-0199a213-81c0-7800-8aa1-bbab2a035a53.jsonl"

    init() throws { home = try FakeHome() }

    /// A session with a subagent and a workflow agent below it, each answering once (the workflow's answer written twice,
    /// once per content block), and a Codex session.
    private func writeFiles(at time: String) throws {
        try home.write(top, FakeHome.claudeAssistant(session: "s1", cwd: cwd, time: time, id: "m1", input: 1, output: 2, write: 3, read: 4) + "\n")
        try home.write(subagent, FakeHome.claudeAssistant(session: "s1", cwd: cwd, time: time, id: "m2", request: "r2", input: 10, output: 20, write: 30, read: 40) + "\n")
        let answer = FakeHome.claudeAssistant(session: "s1", cwd: cwd, time: time, id: "m3", request: "r3", input: 100, output: 200, write: 300, read: 400)
        try home.write(workflow, answer + "\n" + answer + "\n")
        try home.write(journal, #"{"type":"workflow_started","runId":"wf_1a2b-3c"}"# + "\n")
        try home.write(codex, [
            FakeHome.codexMeta(id: "c1", cwd: cwd, time: time),
            FakeHome.codexTokens(time: time, input: 10, cached: 0, output: 5, lastInput: 10, lastCached: 0, lastOutput: 5),
        ].joined(separator: "\n") + "\n")
    }

    private func scan(_ index: AgentIndex) {
        let found = index.changes()
        for path in found.gone { index.remove(path) }
        for item in found.work { index.store(index.read(item).0) }
    }

    private func summary(_ index: AgentIndex) -> AgentSnapshot {
        AgentSummarizer.snapshot(index.all, running: [], now: When.now, calendar: When.calendar)
    }

    private func delete(_ relative: String) throws { try FileManager.default.removeItem(at: home.root.appendingPathComponent(relative)) }

    @Test func subagentAndWorkflowTranscriptsCountOnce() throws {
        try writeFiles(at: When.ago(hours: 2))
        let index = AgentIndex(readers: home.places.readers([.claude]))
        scan(index)
        #expect(index.ledgers.count == 4)
        let claude = summary(index).allTime
        #expect(claude.messages == 3)
        #expect(claude.total == 10 + 100 + 1000)
    }

    @Test func aDeletedClaudeTranscriptStaysCountedACodexFileDoesNot() throws {
        try writeFiles(at: When.ago(hours: 2))
        let index = AgentIndex(readers: home.places.readers([.claude, .codex]))
        scan(index)
        let before = summary(index)
        let claude = try #require(before.tools[.claude]), codexTotal = try #require(before.tools[.codex]).allTime.total
        #expect(claude.allTime.total == 1110)
        #expect(codexTotal == 15)

        // Claude Code's cleanup takes the session and everything below it; Codex's file goes too.
        try FileManager.default.removeItem(at: home.root.appendingPathComponent(".claude/projects/-Users-me-zembil/s1"))
        try delete(top)
        try delete(codex)
        scan(index)
        #expect(index.ledgers.isEmpty)
        let after = summary(index)
        let kept = try #require(after.tools[.claude])
        #expect(kept.allTime == claude.allTime)
        #expect(kept.today == claude.today)
        #expect(kept.sessionsTotal == 1)
        #expect(kept.activeAllTime == claude.activeAllTime)
        #expect(after.tools[.codex] == nil)

        // Through the index on disk.
        let url = home.root.appendingPathComponent("index.plist")
        try index.save(to: url)
        let again = AgentIndex(readers: home.places.readers([.claude, .codex]))
        #expect(again.load(from: url))
        #expect(summary(again).tools[.claude]?.allTime == claude.allTime)

        // A new transcript of the same session adds to what was kept.
        try home.write(top, FakeHome.claudeAssistant(session: "s1", cwd: cwd, time: When.ago(hours: 1), id: "m4", request: "r4", input: 5, output: 0, write: 0, read: 0) + "\n")
        scan(again)
        let grown = try #require(summary(again).tools[.claude])
        #expect(grown.allTime.total == 1115)
        #expect(grown.sessionsTotal == 1)
    }

    @Test func aMissingFolderIsNotTakenAsGoneSoNothingCountsTwice() throws {
        try writeFiles(at: When.ago(hours: 2))
        let index = AgentIndex(readers: home.places.readers([.claude]))
        scan(index)
        let projects = home.root.appendingPathComponent(".claude/projects")
        let aside = home.root.appendingPathComponent("projects-aside")
        try FileManager.default.moveItem(at: projects, to: aside)
        #expect(index.changes().gone.isEmpty)
        scan(index)
        #expect(summary(index).allTime.total == 1110)

        // Back again, copied (new inodes): read again in place of the old ledgers, not on top of them.
        try FileManager.default.copyItem(at: aside, to: projects)
        scan(index)
        #expect(summary(index).allTime.total == 1110)
        #expect(index.history.isEmpty)
    }

    @Test func anIndexWrittenBeforeTheHistoryStillLoads() throws {
        struct Older: Codable {
            var version: Int
            var files: [FileLedger]
        }
        try writeFiles(at: When.ago(hours: 2))
        let index = AgentIndex(readers: home.places.readers([.claude]))
        scan(index)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let url = home.root.appendingPathComponent("older.plist")
        try encoder.encode(Older(version: AgentIndex.Saved.version, files: Array(index.ledgers.values))).write(to: url)
        let again = AgentIndex(readers: home.places.readers([.claude]))
        #expect(again.load(from: url))
        #expect(again.ledgers.count == 4)
        #expect(again.history.isEmpty)
    }
}

@Suite(.serialized) struct GoneFileMonitorTests {
    /// The app's path: a first scan, Claude Code deletes an old transcript, the next look keeps all time as it was, and
    /// so does the next launch from the index.
    @Test func allTimeDoesNotShrinkWhenClaudeCodeCleansUp() async throws {
        let home = try FakeHome()
        let cwd = "/Users/me/zembil"
        let old = ".claude/projects/-Users-me-zembil/old.jsonl", recent = ".claude/projects/-Users-me-zembil/new.jsonl"
        let longAgo = When.iso(Date().addingTimeInterval(-40 * 86400)), now = When.iso(Date())
        try home.write(old, FakeHome.claudeAssistant(session: "old", cwd: cwd, time: longAgo, id: "m1", input: 1, output: 2, write: 3, read: 4) + "\n")
        try home.write(recent, FakeHome.claudeAssistant(session: "new", cwd: cwd, time: now, id: "m2", request: "r2", input: 10, output: 20, write: 30, read: 40) + "\n")
        let indexURL = home.root.appendingPathComponent("Zembil/agents-index.plist")

        func snapshot(_ monitor: AgentMonitor) async -> AgentSnapshot {
            await withCheckedContinuation { done in monitor.current { done.resume(returning: $0) } }
        }
        func firstScan(_ monitor: AgentMonitor) async -> AgentSnapshot {
            await withCheckedContinuation { (done: CheckedContinuation<AgentSnapshot, Never>) in
                nonisolated(unsafe) var resumed = false
                monitor.onSnapshot = { snapshot in
                    guard !resumed, snapshot.progress.isFinished else { return }
                    resumed = true
                    done.resume(returning: snapshot)
                }
                monitor.setActive(true)
            }
        }

        let monitor = AgentMonitor(options: .init(places: home.places, agents: [.claude], indexURL: indexURL, watchProcesses: false, interval: 0.05))
        let first = await firstScan(monitor)
        #expect(first.allTime.total == 110)
        #expect(first.window.total == 100)
        #expect(first.sessionsTotal == 2)

        try FileManager.default.removeItem(at: home.root.appendingPathComponent(old))
        monitor.refresh()
        let cleaned = await snapshot(monitor)
        #expect(cleaned.allTime.total == 110)
        #expect(cleaned.window.total == 100)
        #expect(cleaned.sessionsTotal == 2)
        monitor.setActive(false)
        try await Task.sleep(for: .milliseconds(200))

        let again = AgentMonitor(options: .init(places: home.places, agents: [.claude], indexURL: indexURL, watchProcesses: false, interval: 0.05))
        let second = await firstScan(again)
        #expect(second.allTime.total == 110)
        #expect(second.sessionsTotal == 2)
        again.setActive(false)
    }
}
