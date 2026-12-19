@testable import SessionKit
import SideChannel
import Testing

/// Asserts the Turkish words, so it runs in Turkish; `TabActivityEnglishTests` checks the English ones.
@Suite("Tab activity", .language("tr"))
struct TabActivityTests {
    private func start(_ activity: inout TabActivity, _ line: String? = "pnpm test", at now: Double = 0) {
        activity.handle(.semanticPrompt(.commandStart(commandLine: line)), now: now, visible: false)
    }

    private func report(_ state: ProgramStatusReport.State, id: String? = nil, kind: ProgramStatusReport.Kind? = nil, progress: Int? = nil, message: String? = nil) -> SideChannelEvent {
        .programStatus(ProgramStatusReport(state: state, id: id, kind: kind, progress: progress, app: "claude-code", message: message))
    }

    @Test func longCommandsAreAnnouncedShortOnesAreNot() {
        var a = TabActivity()
        start(&a, "ls")
        a.handle(.semanticPrompt(.commandEnd(exitCode: 1)), now: 4.9, visible: false)
        #expect(a.display == .quiet)

        start(&a, "sleep 6; false", at: 10)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 1)), now: 16, visible: false)
        #expect(a.display == .failed(headline: "Komut başarısız", text: "sleep 6; false · 6\u{202F}sn. · çıkış 1"))
        #expect(a.unread)
        // The prompt that follows does not take the result away; opening the tab does.
        a.handle(.semanticPrompt(.promptStart), now: 16, visible: false)
        #expect(a.display != .quiet)
        a.seen()
        #expect(a.display == .quiet)
        #expect(!a.unread)

        start(&a, "make", at: 20)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 0)), now: 122, visible: false)
        #expect(a.display == .done(headline: "Komut bitti", text: "make · 1\u{202F}dk. 42\u{202F}sn."))
    }

    @Test func resultsTheUserSeesAreNotAnnounced() {
        var a = TabActivity()
        start(&a)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 1)), now: 60, visible: true)
        #expect(a.display == .quiet)
        #expect(!a.unread)
    }

    @Test func progressFollowsTheCommand() {
        var a = TabActivity()
        start(&a)
        a.handle(.progress(.set, percent: 66), now: 1, visible: false)
        #expect(a.display == .busy(progress: 0.66, headline: nil, text: "pnpm test"))
        a.handle(.progress(.indeterminate, percent: nil), now: 2, visible: false)
        #expect(a.display == .busy(progress: nil, headline: nil, text: "pnpm test"))
        a.handle(.progress(.remove, percent: nil), now: 3, visible: false)
        #expect(a.display == .quiet)
        // A program killed in the middle leaves its progress behind; the next prompt clears it.
        a.handle(.progress(.set, percent: 10), now: 3, visible: false)
        a.handle(.semanticPrompt(.promptStart), now: 4, visible: false)
        #expect(a.display == .quiet)
    }

    @Test func agentAsksThenWorksThenFinishes() {
        var a = TabActivity()
        start(&a, "claude")
        a.handle(report(.blocked, kind: .permission, message: "rm -rf build"), now: 1, visible: false)
        #expect(a.display == .waiting(headline: "Claude Code onay bekliyor", text: "rm -rf build"))
        a.seen()
        #expect(a.display != .quiet) // looking at the question does not answer it
        a.handle(report(.working, message: "Building"), now: 2, visible: false)
        #expect(a.display == .busy(progress: nil, headline: "Claude Code çalışıyor", text: "Building"))
        a.handle(report(.done), now: 30, visible: false)
        #expect(a.display == .done(headline: "Claude Code bitirdi", text: ""))
        a.handle(report(.idle), now: 31, visible: false)
        #expect(a.display == .done(headline: "Claude Code bitirdi", text: ""))
        a.handle(report(.clear), now: 32, visible: false)
        #expect(a.display == .quiet)
    }

    @Test func repeatedDoneIsOneEvent() {
        var a = TabActivity()
        a.handle(report(.working), now: 0, visible: false)
        a.handle(report(.done, message: "ok"), now: 10, visible: false)
        a.seen()
        a.handle(report(.done, message: "ok"), now: 10.3, visible: false)
        #expect(a.display == .quiet)
        a.handle(report(.done, message: "ok"), now: 500, visible: false) // same text, no work in between
        #expect(a.display == .quiet)
        a.handle(report(.working), now: 600, visible: false)
        a.handle(report(.done, message: "ok"), now: 601, visible: false)
        #expect(a.display == .done(headline: "Claude Code bitirdi", text: "ok"))
    }

    @Test func doneSeenInThePanelStaysQuietWhenRepeatedAfterHiding() {
        var a = TabActivity()
        a.handle(report(.working), now: 0, visible: true)
        a.handle(report(.done), now: 1, visible: true)
        a.handle(report(.done), now: 1.5, visible: false)
        #expect(a.display == .quiet)
    }

    @Test func subagentsDoNotAnnounceWhileTheAgentWorks() {
        var a = TabActivity()
        a.handle(report(.working), now: 0, visible: false)
        a.handle(report(.working, id: "a"), now: 1, visible: false)
        a.handle(report(.done, id: "a"), now: 2, visible: false)
        guard case .busy = a.display else { Issue.record("expected busy, got \(a.display)"); return }
        a.handle(report(.done), now: 3, visible: false)
        guard case .done = a.display else { Issue.record("expected done, got \(a.display)"); return }
    }

    @Test func agentExitIsNotAnnouncedTwice() {
        var a = TabActivity()
        start(&a, "claude -p x")
        a.handle(report(.working), now: 1, visible: false)
        a.handle(report(.done), now: 20, visible: false)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 0)), now: 20.1, visible: false)
        #expect(a.display == .done(headline: "Claude Code bitirdi", text: ""))
    }

    @Test func crashedAgentLeavesNothingWaiting() {
        var a = TabActivity()
        start(&a, "claude")
        a.handle(report(.blocked, kind: .question), now: 1, visible: false)
        a.handle(.semanticPrompt(.promptStart), now: 2, visible: false)
        #expect(a.display == .quiet)
    }

    @Test func oscProgressIsIgnoredOnlyForTheProgramThatSpeaks7501() {
        var a = TabActivity()
        start(&a, "claude")
        a.handle(report(.idle), now: 1, visible: false)
        a.handle(.progress(.indeterminate, percent: nil), now: 2, visible: false)
        #expect(a.display == .quiet)
        a.handle(.semanticPrompt(.promptStart), now: 3, visible: false)
        start(&a, at: 4)
        a.handle(.progress(.set, percent: 5), now: 5, visible: false)
        #expect(a.display == .busy(progress: 0.05, headline: nil, text: "pnpm test"))
    }

    @Test func whatRunsAndSinceWhen() {
        var a = TabActivity()
        #expect(a.workName == nil && a.workSeconds(now: 5) == nil)
        // A command shows only with a bar; its start is the command's.
        start(&a, "pnpm build", at: 10)
        #expect(a.workName == nil)
        a.handle(.progress(.set, percent: 30), now: 40, visible: false)
        #expect(a.workName == "pnpm build" && a.workSeconds(now: 42) == 32)
        a.handle(.progress(.set, percent: 60), now: 50, visible: false)
        #expect(a.workSeconds(now: 52) == 42)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 0)), now: 112, visible: false)
        #expect(a.workName == "pnpm build" && a.workSeconds(now: 500) == 102)

        // An agent's work begins with its first report and keeps that start through a question.
        a.seen()
        start(&a, "claude", at: 200)
        a.handle(report(.working, id: "main"), now: 210, visible: false)
        #expect(a.workName == "Claude Code" && a.workSeconds(now: 252) == 42)
        a.handle(report(.working, id: "main", message: "Dosyaları okuyor"), now: 230, visible: false)
        a.handle(report(.blocked, id: "main", kind: .permission), now: 240, visible: false)
        #expect(a.workSeconds(now: 252) == 42)
        a.handle(report(.working, id: "main"), now: 260, visible: false)
        #expect(a.workSeconds(now: 270) == 60)
        a.handle(report(.done, id: "main", message: "Bitti"), now: 290, visible: false)
        #expect(a.workName == "Claude Code" && a.workSeconds(now: 400) == 80)
        // The next turn is new work.
        a.handle(report(.working, id: "main"), now: 400, visible: false)
        #expect(a.workSeconds(now: 405) == 5)
    }

    @Test func titles() {
        var a = TabActivity(home: "/Users/h")
        #expect(a.title(now: 0) == "~")
        a.handle(.workingDirectory(host: nil, path: "/Users/h"), now: 0, visible: true)
        #expect(a.title(now: 0) == "~")
        a.handle(.workingDirectory(host: nil, path: "/Users/h/işler/katalog"), now: 0, visible: true)
        a.handle(.title("h@mac:~/işler/katalog"), now: 0, visible: true) // set by a prompt theme
        #expect(a.title(now: 0) == "katalog")
        start(&a, at: 1)
        #expect(a.title(now: 1.1) == "katalog")
        #expect(a.title(now: 2) == "pnpm test")
        a.handle(.title("✳ Claude Code"), now: 2, visible: true)
        #expect(a.title(now: 2) == "✳ Claude Code")
        a.handle(.semanticPrompt(.promptStart), now: 3, visible: true)
        #expect(a.title(now: 3) == "katalog")
    }

    @Test func bellMarksAHiddenTab() {
        var a = TabActivity()
        a.handle(.bell, now: 0, visible: true)
        #expect(!a.unread)
        a.handle(.bell, now: 0, visible: false)
        #expect(a.unread)
        #expect(a.display == .quiet)
    }
}

@Suite("Tab activity in English", .language("en"))
struct TabActivityEnglishTests {
    @Test func headlinesAndResultsSpeakEnglish() {
        var a = TabActivity()
        a.handle(.semanticPrompt(.commandStart(commandLine: "sleep 6; false")), now: 10, visible: false)
        a.handle(.semanticPrompt(.commandEnd(exitCode: 1)), now: 16, visible: false)
        #expect(a.display == .failed(headline: "Command failed", text: "sleep 6; false · 6 sec · exit 1"))
        a.seen()
        a.handle(.programStatus(ProgramStatusReport(state: .blocked, kind: .permission, app: "claude-code", message: "Edit main.swift?")), now: 20, visible: false)
        #expect(a.display == .waiting(headline: "Claude Code needs approval", text: "Edit main.swift?"))
        var b = TabActivity()
        b.handle(.programStatus(ProgramStatusReport(state: .working, message: "Reading")), now: 0, visible: false)
        #expect(b.display == .busy(progress: nil, headline: "Agent is working", text: "Reading"))
    }
}
