import Foundation
import SideChannel
import Testing
@testable import ToolKit

@Suite("What a tool is doing")
struct SenseTests {
    private func start(_ sense: inout ToolSense, _ line: String?) { sense.handle(.semanticPrompt(.commandStart(commandLine: line))) }
    private func report(_ state: ProgramStatusReport.State, id: String? = nil, app: String? = "claude-code") -> SideChannelEvent {
        .programStatus(ProgramStatusReport(state: state, id: id, app: app))
    }

    @Test func claudeWithProgramStatus() {
        var s = ToolSense()
        start(&s, "claude")
        #expect(s.current?.tool.id == "claude-code")
        #expect(s.current?.activity == .idle)
        s.handle(report(.working))
        #expect(s.current?.activity == .working)
        // A subagent that finishes is not the end while the main record still works.
        s.handle(report(.working, id: "main"))
        s.handle(report(.done, id: "main/sub"))
        #expect(s.current?.activity == .working)
        s.handle(report(.blocked))
        #expect(s.current?.activity == .waiting)
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Claude Code"))
        s.handle(report(.clear))
        s.handle(report(.done))
        #expect(s.current?.activity == .done)
        // Its title's signs say nothing while it reports.
        s.handle(.title("✶ Fix the login form"))
        #expect(s.current?.activity == .done)
        #expect(s.current?.topic == "Fix the login form")
        #expect(s.current?.titles(programTitle: "✶ Fix the login form") == ["Claude Code"])
        s.seen()
        #expect(s.current?.activity == .idle)
        s.handle(.semanticPrompt(.promptStart))
        #expect(s.current == nil)
        #expect(s.finished == nil, "an agent that ends leaves no result behind")
    }

    @Test func claudeWithProgressAndNotifications() {
        var s = ToolSense()
        start(&s, "claude --continue")
        s.handle(.title("✳ Claude Code"))
        #expect(s.current?.topic == nil)
        s.handle(.progress(.indeterminate, percent: nil))
        #expect(s.current?.activity == .working)
        s.handle(.notification(title: "Claude Code", body: "Claude needs your permission to use Bash"))
        #expect(s.current?.activity == .waiting)
        // Looking at the tab: the question is the user's now.
        s.seen()
        #expect(s.current?.activity == .idle)
        s.handle(.progress(.set, percent: 40))
        #expect(s.current?.activity == .working)
        s.handle(.progress(.remove, percent: nil))
        #expect(s.current?.activity == .done)
        #expect(s.current?.stateWords == ToolKitStrings.done)
    }

    @Test func agentKnownOnlyByItsTitle() {
        // An alias the catalog does not know; the title gives the agent away, and its signs drive the state.
        var s = ToolSense()
        start(&s, "cc")
        #expect(s.current == nil)
        #expect(s.wantsProbe)
        s.handle(.title("✳ Claude Code"))
        #expect(s.current?.tool.id == "claude-code")
        s.handle(.title("✶ Reading the tests"))
        #expect(s.current?.activity == .working)
        #expect(s.current?.topic == "Reading the tests")
        s.handle(.title("✳ Reading the tests"))
        #expect(s.current?.activity == .done)
        s.handle(.notification(title: nil, body: "Claude is waiting for your input"))
        #expect(s.current?.activity == .done, "a finished turn is not a question")
    }

    @Test func agentKnownByItsProcess() {
        var s = ToolSense()
        start(&s, "cx")
        s.observe(ForegroundProcess(name: "node", arguments: ["node", "/opt/homebrew/lib/node_modules/@openai/codex/bin/codex.js"]))
        #expect(s.current?.tool.id == "codex")
        #expect(s.current?.mark == .codex)
        // At most three looks per command.
        s.observe(nil)
        s.observe(nil)
        #expect(!s.wantsProbe)
        // A named command is not overruled by its process.
        start(&s, "pnpm test")
        #expect(!s.wantsProbe)
        s.observe(ForegroundProcess(name: "node", arguments: ["node", "/x/node_modules/.bin/vitest"]))
        #expect(s.current?.tool.id == "pnpm")
    }

    @Test func geminiTitles() {
        var s = ToolSense()
        start(&s, "gemini")
        s.handle(.title("Gemini - web"))
        #expect(s.current?.topic == nil)
        s.handle(.title("✦  Working… (web)"))
        #expect(s.current?.activity == .working)
        s.handle(.title("✋  Action Required (web)"))
        #expect(s.current?.activity == .waiting)
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Gemini CLI"))
    }

    /// What the tab is named after: an agent in ~/src/web sets a title of its own form. (command line, title, topic)
    static let titles: [(String, String, String?)] = [
        // Claude Code: before the first prompt, at work and at rest, after /rename; an older version's number.
        ("claude", "✳ Claude Code", nil), ("claude", "⠂ Fix the login form", "Fix the login form"), ("claude", "✳ Fix the login form", "Fix the login form"),
        ("claude", "✳ Release 1.1", "Release 1.1"), ("claude", "2.1.132", nil), ("claude", "✳ v2.1.132", nil), ("claude", "Claude Code v2.1.132", nil),
        ("claude", "claude", nil), ("claude", "✳ ", nil), ("claude", "", nil),
        // A shell that writes the command line into the title before the agent has one.
        ("claude --continue", "claude --continue", nil),
        // Its own name is part of what it works on.
        ("claude", "✳ Claude Code hooks for the tests", "Claude Code hooks for the tests"), ("claude", "✳ Web server", "Web server"),
        ("claude", "✳ 2.0 release notes", "2.0 release notes"), ("claude", "✳ Waiting. Then what?", "Waiting. Then what?"),
        // The name its user gave with /rename is whole, whatever it looks like: a folder above, a part, a word for a state.
        ("claude", "✳ src", "src"), ("claude", "⠂ me", "me"), ("claude", "✳ ~/src", "~/src"), ("claude", "✳ api | web", "api | web"), ("claude", "✳ web | api", "web | api"),
        ("claude", "✳ Working", "Working"), ("claude", "✳ web", nil), ("claude", "✳ ~/src/web", nil), ("claude", "✳ /Users/me/src/web/", nil), ("claude", "✳ ~", nil),
        // Codex: the project's folder, or one above; a question.
        ("codex", "web", nil), ("codex", "⠋ web", nil), ("codex", "Web", nil), ("codex", "src", nil), ("codex", "~/src/web", nil), ("codex", "/Users/me/src/web/", nil), ("codex", "~", nil),
        ("codex", "…/src/web", nil), ("codex", "[ ! ] Action Required | web", nil), ("codex", "⠋ Fix login | web", "Fix login"), ("codex", "Website", "Website"),
        // Gemini CLI: its state and the folder in brackets.
        ("gemini", "◇  Ready (web)", nil), ("gemini", "✦  Working… (web)", nil), ("gemini", "✋  Action Required (web)", nil), ("gemini", "Gemini - web", nil),
        ("gemini", "✦  Reading the tests (web)", "Reading the tests"),
        ("opencode", "OpenCode", nil), ("opencode", "OC | Refactor the parser", "Refactor the parser"), ("cursor-agent", "Cursor Agent", nil),
        ("copilot", "GitHub Copilot", nil), ("aider", "aider", nil), ("amp", "amp - Fix login", "Fix login"), ("crush", "crush ~/src/web", nil),
    ]

    @Test(arguments: titles)
    func aTitleThatSaysNothingIsNoTopic(_ sample: (String, String, String?)) {
        var s = ToolSense()
        s.handle(.workingDirectory(host: nil, path: "/Users/me/src/web"))
        s.handle(.semanticPrompt(.promptStart))
        start(&s, sample.0)
        s.handle(.title(sample.1))
        #expect(s.current?.topic == sample.2, "\(sample.1)")
    }

    /// The title of an agent on another machine: the sign goes, unless it asks. Any other title is left as it is.
    @Test func aTitleFromAnotherMachineStandsStill() {
        var s = ToolSense()
        start(&s, "ssh build-01")
        let reading = try! #require(s.current)
        for (title, still) in [("⠂ Fix login", "Fix login"), ("✳  Fix login", "Fix login"), ("✳ ⠂ Fix login", "Fix login"), ("✋  Action Required", "✋  Action Required"),
                               ("me@build-01: ~/src", "me@build-01: ~/src"), (" spaced", " spaced"), ("⠂", ""), ("", "")] {
            #expect(reading.still(title) == still, "\(title)")
        }
        start(&s, "pnpm test")
        #expect(s.current?.still("⠂ 12 of 40") == "⠂ 12 of 40")
    }

    @Test func onlyAgentsWearAnAgentsMark() {
        for tool in ToolCatalog.all { #expect(tool.mark.isAgent == tool.isAgent, "\(tool.id)") }
    }

    @Test func aNewTopicTakesOverAtOnce() {
        var s = ToolSense()
        start(&s, "claude")
        s.handle(.title("✳ Fix login"))
        s.handle(.title("✳ Release"))
        #expect(s.current?.topic == "Release")
        // After /clear the agent says its own name again.
        s.handle(.title("✳ Claude Code"))
        #expect(s.current?.topic == nil)
    }

    @Test func testRunPassesWithCounts() {
        var s = ToolSense()
        start(&s, "pnpm test")
        #expect(s.current?.activity == .working)
        #expect(s.current?.sentence == "pnpm test")
        #expect(s.current?.stateWords == nil)
        s.handle(.semanticPrompt(.commandEnd(exitCode: 0)))
        #expect(s.current == nil)
        #expect(s.finished?.activity == .done)
        #expect(s.wantsCounts)
        s.count(TestCounts.read("      Tests  214 passed (214)\n   Start at  12:00:01\n   Duration  3.21s"))
        #expect(!s.wantsCounts)
        #expect(s.finished?.sentence == "pnpm test · " + ToolKitStrings.passed(214))
        #expect(s.finished?.mark == .tests)
        s.handle(.semanticPrompt(.promptStart))
        #expect(s.finished != nil, "the result stays until the next command")
        start(&s, "ls")
        #expect(s.finished == nil)
    }

    @Test func testRunFailsWithCounts() {
        var s = ToolSense()
        start(&s, "cargo test")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 101)))
        s.count(TestCounts(passed: 211, failed: 3))
        #expect(s.finished?.activity == .failed)
        #expect(s.finished?.sentence == "cargo test · " + ToolKitStrings.failedTests(3))
    }

    @Test func onlyThisRunIsCounted() {
        // The first run's summary is still on the screen; the second ends without one.
        let screen = "~/web ❯ pnpm test\n      Tests  214 passed (214)\n   Duration  3.21s\n~/web ❯ pnpm test\n ELIFECYCLE  Test failed.\n~/web ❯ "
        var s = ToolSense()
        start(&s, "pnpm test")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 1)))
        s.count(screen: screen)
        #expect(!s.wantsCounts)
        #expect(s.finished?.activity == .failed)
        #expect(s.finished?.sentence == "pnpm test · " + ToolKitStrings.failed)
        // The same with the first run only: its numbers are this run's.
        start(&s, "pnpm test")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 0)))
        s.count(screen: "~/web ❯ ls\nREADME.md\n~/web ❯ pnpm test\n      Tests  214 passed (214)\n~/web ❯ ")
        #expect(s.finished?.sentence == "pnpm test · " + ToolKitStrings.passed(214))
    }

    @Test func aRunStoppedWithoutFailuresIsNotPassed() {
        // Ctrl-C after a watch run printed its summary: 130, no failed test.
        var s = ToolSense()
        start(&s, "pnpm vitest")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 130)))
        s.count(screen: "❯ pnpm vitest\n      Tests  214 passed (214)\n   Duration  3.21s\n^C\n❯ ")
        #expect(s.finished?.activity == .failed)
        #expect(s.finished?.sentence == "pnpm vitest · " + ToolKitStrings.failed)
        // Failed tests are still told.
        start(&s, "cargo test")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 101)))
        s.count(screen: "❯ cargo test\ntest result: FAILED. 211 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.40s\n❯ ")
        #expect(s.finished?.sentence == "cargo test · " + ToolKitStrings.failedTests(3))
    }

    @Test func cargoRunsAreNotAdded() {
        let one = "running 200 tests\ntest result: ok. 200 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.12s"
        var s = ToolSense()
        start(&s, "cargo test")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 0)))
        s.count(screen: "❯ cargo test\n\(one)\n❯ cargo test\n\(one)\n❯ ")
        #expect(s.finished?.counts?.passed == 200)
    }

    @Test func buildsSayDoneOrFailed() {
        var s = ToolSense()
        start(&s, "pnpm build")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 1)))
        #expect(!s.wantsCounts)
        #expect(s.finished?.sentence == "pnpm build · " + ToolKitStrings.failed)
        start(&s, "docker compose up -d")
        s.handle(.semanticPrompt(.commandEnd(exitCode: 0)))
        #expect(s.finished?.sentence == "docker compose up · " + ToolKitStrings.done)
    }

    @Test func editorsAndRemotesRest() {
        var s = ToolSense()
        start(&s, "nvim README.md")
        #expect(s.current?.activity == .idle)
        #expect(s.current?.label == "nvim · README.md")
        #expect(s.current?.sentence == "nvim · README.md")
        // Titles of other programs are not topics.
        s.handle(.title("README.md - NVIM"))
        #expect(s.current?.topic == nil)
        start(&s, "ssh build-01")
        #expect(s.current?.mark == .remote)
        s.handle(.bell)
        #expect(s.current?.activity == .idle)
    }

    @Test func agentStatusWithoutACommandLine() {
        // A shell without our integration: the agent's own reports are enough.
        var s = ToolSense()
        s.handle(report(.working, app: "codex"))
        #expect(s.current?.tool.id == "codex")
        #expect(s.current?.activity == .working)
    }

    @Test func aQuestionIsKeptWhileItWaits() {
        var sense = ToolSense()
        sense.handle(.semanticPrompt(.commandStart(commandLine: "claude")))
        sense.handle(.title("⠋ Fix login"))
        sense.handle(.notification(title: nil, body: "Claude needs your permission to use Bash"))
        #expect(sense.current?.activity == .waiting)
        #expect(sense.current?.question == "Claude needs your permission to use Bash")
        // Working again: the question is answered.
        sense.handle(.title("⠙ Fix login"))
        #expect(sense.current?.activity == .working && sense.current?.question == nil)
        // A long one is cut.
        sense.handle(.notification(title: nil, body: "Approve " + String(repeating: "x", count: 400)))
        #expect(sense.current?.question?.count == 160)
        sense.seen()
        #expect(sense.current?.activity == .idle && sense.current?.question == nil)
    }

    @Test func doneIsNothingToTellWhoLooks() {
        var sense = ToolSense()
        sense.handle(.semanticPrompt(.commandStart(commandLine: "gemini")))
        sense.handle(.title("⠋ Gemini"))
        sense.handle(.title("◇ Ready"))
        #expect(sense.current?.activity == .done)
        sense.seenWhileDone()
        #expect(sense.current?.activity == .idle)
        // A question stays for whoever looks.
        sense.handle(.notification(title: nil, body: "Action required: allow edit?"))
        sense.seenWhileDone()
        #expect(sense.current?.activity == .waiting)
    }

    @Test func noticeKinds() {
        #expect(ToolSense.asks(title: "Claude Code", body: "Claude needs your permission to use Bash"))
        #expect(ToolSense.asks(title: nil, body: "Approval needed: run `rm -rf build`?"))
        #expect(!ToolSense.asks(title: "Claude Code", body: "Claude is waiting for your input"))
        #expect(!ToolSense.asks(title: "Codex", body: "Agent turn complete"))
        // Questions in the shapes agents ask in.
        for body in ["Codex wants to run `ls -la`", "Do you want to proceed?", "Allow edit to Tool.swift?", "Action required: allow edit?",
                     "Approve the change to Package.swift", "Can I proceed with the migration?", "Gemini needs your input"] {
            #expect(ToolSense.asks(title: nil, body: body), "\(body)")
        }
        // A turn's summary that only holds the words is not a question.
        for body in ["All tests passed, allowing merge", "Fixed file permissions", "Confirmed the fix works", "Updated the approval workflow docs",
                     "Permission denied while reading config", "The user wants to refactor the parser, so I split it in two.", "Disallowed hosts removed"] {
            #expect(!ToolSense.asks(title: "Claude Code", body: body), "\(body)")
        }
        #expect(ToolSense.ask(title: nil, body: "Claude needs your permission to use Bash") == .approval)
        #expect(ToolSense.ask(title: nil, body: "Action required") == .other)
    }

    @Test func aSummaryIsNotAQuestion() {
        var s = ToolSense()
        start(&s, "claude")
        s.handle(.title("⠋ Merge the branch"))
        s.handle(.notification(title: "Claude Code", body: "All tests passed, allowing merge"))
        #expect(s.current?.activity == .done)
        #expect(s.current?.question == nil)
    }

    @Test func whatAnAgentWaitsFor() {
        var s = ToolSense()
        start(&s, "claude")
        s.handle(.programStatus(ProgramStatusReport(state: .blocked, kind: .permission, app: "claude-code")))
        #expect(s.current?.asks == .permission)
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Claude Code", for: .permission))
        #expect(s.current?.stateWords == ToolKitStrings.waiting(for: .permission))
        s.handle(.programStatus(ProgramStatusReport(state: .blocked, kind: .question, app: "claude-code")))
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Claude Code", for: .question))
        s.handle(.programStatus(ProgramStatusReport(state: .working, app: "claude-code")))
        #expect(s.current?.activity == .working && s.current?.asks == nil)
        // A notice that asks for approval says so too; one that asks something else only waits.
        start(&s, "gemini")
        s.handle(.title("⠋ Gemini"))
        s.handle(.notification(title: nil, body: "Gemini needs your permission to edit README.md"))
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Gemini CLI", for: .permission))
        s.handle(.title("⠙ Gemini"))
        s.handle(.notification(title: nil, body: "Action required"))
        #expect(s.current?.sentence == ToolKitStrings.agentWaiting("Gemini CLI"))
        #expect(ToolKitStrings.agentWaiting("Claude Code", for: .auth).contains("Claude Code"))
    }

    @Test func aResultDoesNotRepeatItsCommand() {
        let tests = ToolReading(match: ToolRecognizer.match(commandLine: "pnpm test")!, activity: .done, counts: TestCounts(passed: 214, failed: 0))
        #expect(tests.detail("pnpm test") == "")
        #expect(tests.detail("pnpm test · 12 s") == "12 s")
        #expect(tests.detail("pnpm test --watch · 12 s") == "pnpm test --watch · 12 s")
        let claude = ToolReading(match: ToolRecognizer.match(commandLine: "claude")!, activity: .done)
        #expect(claude.detail("Claude Code") == "Claude Code")
    }

    @Test func aRemoteShellKeepsItsOwnTitle() {
        let ssh = ToolReading(match: ToolRecognizer.match(commandLine: "ssh me@build-01")!, activity: .idle)
        #expect(ssh.titles(programTitle: "me@build-01: ~/src/web") == ["me@build-01: ~/src/web", "ssh · build-01"])
        #expect(ssh.titles(programTitle: nil) == ["ssh · build-01"])
        let vim = ToolReading(match: ToolRecognizer.match(commandLine: "nvim README.md")!, activity: .idle)
        #expect(vim.titles(programTitle: "README.md - NVIM") == ["nvim · README.md"])
    }
}

@Suite("Test counts from the last lines")
struct CountTests {
    /// (what the runner printed last, passed, failed)
    static let samples: [(String, Int?, Int?)] = [
        // jest
        ("Test Suites: 1 failed, 11 passed, 12 total\nTests:       3 failed, 1 skipped, 211 passed, 215 total\nSnapshots:   0 total\nTime:        4.2 s\nRan all test suites.", 211, 3),
        ("Tests:       214 passed, 214 total", 214, nil),
        // vitest
        (" Test Files  12 passed (12)\n      Tests  214 passed (214)\n   Start at  12:00:01\n   Duration  3.21s (transform 1ms)", 214, nil),
        (" Test Files  1 failed | 11 passed (12)\n      Tests  3 failed | 211 passed (214)\n   Duration  3.21s", 211, 3),
        // pytest
        ("tests/test_api.py ....F\n=================== 1 failed, 212 passed, 3 skipped in 3.10s ===================", 212, 1),
        ("214 passed in 2.34s", 214, nil),
        ("======= 2 passed, 1 error in 0.51s =======", 2, 1),
        // cargo: one result per crate, summed
        ("running 200 tests\ntest result: ok. 200 passed; 0 failed; 1 ignored; 0 measured; 0 filtered out; finished in 0.12s\n\nrunning 14 tests\ntest result: ok. 14 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s", 214, 0),
        ("test result: FAILED. 211 passed; 3 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.40s\n\nerror: test failed, to rerun pass `--lib`", 211, 3),
        // XCTest, then an empty Swift Testing run after it
        ("Test Suite 'All tests' passed at 2026-12-18 02:00:00.000.\n\t Executed 214 tests, with 0 failures (0 unexpected) in 1.204 (1.210) seconds\n◇ Test run started.\n✔ Test run with 0 tests in 0 suites passed after 0.001 seconds.", 214, 0),
        ("\t Executed 214 tests, with 3 failures (0 unexpected) in 1.204 (1.210) seconds", 211, 3),
        // Swift Testing
        ("✔ Test run with 214 tests in 12 suites passed after 0.512 seconds.", 214, 0),
        ("✘ Test run with 214 tests in 12 suites failed after 0.512 seconds with 3 issues.", nil, 3),
        // bun
        (" 214 pass\n 3 fail\n 1 skip\n 500 expect() calls\nRan 218 tests across 12 files. [1.20s]", 214, 3),
        // deno
        ("ok | 214 passed | 0 failed (1s)", 214, 0),
        ("FAILED | 211 passed | 3 failed (1s)", 211, 3),
        // mocha
        ("  214 passing (2s)\n  3 failing\n\n  1) parser\n       reads a line:\n     AssertionError", 214, 3),
        // gradle
        ("214 tests completed, 3 failed, 1 skipped\n\nFAILURE: Build failed with an exception.", 210, 3),
    ]

    @Test(arguments: samples)
    func reads(_ sample: (String, Int?, Int?)) {
        let counts = TestCounts.read(sample.0)
        #expect(counts?.passed == sample.1, "\(sample.0)")
        #expect(counts?.failed == sample.2, "\(sample.0)")
    }

    @Test func onlyBelowTheCommandsEcho() {
        // An earlier run above the echo does not count, nor does a run that printed nothing.
        let stale = "~/web ❯ pnpm test\n      Tests  214 passed (214)\n~/web ❯ pnpm test\n ELIFECYCLE  Command failed.\n~/web ❯ "
        #expect(TestCounts.read(stale, after: "pnpm test") == nil)
        #expect(TestCounts.read(stale)?.passed == 214, "without a line, all of the screen")
        // A right prompt after the echo, and a line wrapped over three rows (cut at a space).
        #expect(TestCounts.read("❯ ls\n      Tests  9 passed (9)\n❯ pytest -q                 10:42:01\n214 passed in 2.34s", after: "pytest -q")?.passed == 214)
        let long = "pytest tests/test_api.py tests/test_cli.py -k login"
        let wrapped = "      Tests  9 passed (9)\n~/api ❯ pytest tests/test_api.py\ntests/test_cli.py -k\nlogin\n.....\n5 passed in 0.10s"
        #expect(TestCounts.read(wrapped, after: long)?.passed == 5)
        // The echo scrolled away: the whole screen is this run's.
        #expect(TestCounts.read("....\n=== 3 failed, 211 passed in 3.10s ===", after: "pytest")?.failed == 3)
    }

    @Test func noSummaryNoCounts() {
        for text in ["", "hello\nworld", "BUILD SUCCESSFUL in 3s", "ok  \tgithub.com/me/web\t0.120s", "E   AssertionError: assert 1 in [2]"] {
            #expect(TestCounts.read(text) == nil, "\(text)")
        }
    }
}
