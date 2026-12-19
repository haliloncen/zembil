// What one tab has to say outside its grid: in the notch, in the tab capsule and in the status item.
// Pure state, fed with the side channel's events and the time; no windows, so it can be tested.

import Foundation
import LocaleKit
import SideChannel

public struct TabActivity: Sendable {
    public enum Display: Equatable, Sendable {
        case quiet
        /// `progress` is 0...1, nil when the program does not know.
        case busy(progress: Double?, headline: String?, text: String)
        case waiting(headline: String, text: String)
        case done(headline: String, text: String)
        case failed(headline: String, text: String)
    }

    /// Commands shorter than this never reach the notch.
    public static let minimumCommandSeconds: TimeInterval = 5
    /// The same for this tab, when the user chose another length.
    public var minimumCommandSeconds = Self.minimumCommandSeconds
    /// A command name replaces the folder in the tab title only after this long, so `ls` does not flicker.
    public static let titleDelay: TimeInterval = 0.4
    /// Programs repeat "done" (Claude Code sends it twice); repeats inside this window are one event.
    static let repeatWindow: TimeInterval = 5

    private struct Command: Sendable {
        var line: String?
        var started: TimeInterval
    }

    private struct Outcome: Sendable, Equatable {
        var failed: Bool
        var fromAgent: Bool
        var headline: String
        var text: String
        var what: String? = nil
        var took: TimeInterval? = nil
    }

    private struct LastDone: Sendable {
        var text: String
        var at: TimeInterval
        var workedSince = false
    }

    private let home: String
    private var store = ProgramStatusStore()
    private var reportedThisCommand = false
    private var command: Command?
    private var programTitle: String?
    private var folder: String?
    private var progress: Double??
    private var outcome: Outcome?
    private var lastDone: LastDone?
    /// When the agent's present work began: its first working or waiting report since it was last idle.
    private var agentSince: TimeInterval?
    /// Something happened while nobody was looking at this tab.
    public private(set) var unread = false

    public init(home: String = NSHomeDirectory()) { self.home = home }

    // MARK: - Input

    /// `visible` means the user is looking at this tab now: results that arrive then are not announced.
    public mutating func handle(_ event: SideChannelEvent, now: TimeInterval, visible: Bool) {
        switch event {
        case let .programStatus(report):
            reportedThisCommand = true
            progress = nil // OSC 7501 replaces OSC 9;4 for programs that speak both
            handle(report, now: now, visible: visible)

        case let .semanticPrompt(.commandStart(line)):
            command = Command(line: line, started: now)
            programTitle = nil
            progress = nil
            reportedThisCommand = false
            outcome = nil

        case let .semanticPrompt(.commandEnd(exitCode)):
            finishCommand(exitCode: exitCode, now: now, visible: visible)

        case .semanticPrompt(.promptStart):
            store.promptStarted()
            if !agentWorks { agentSince = nil }
            command = nil
            programTitle = nil
            progress = nil
            reportedThisCommand = false

        case let .progress(state, percent):
            guard !reportedThisCommand else { break }
            let value = percent.map { Double($0) / 100 }
            switch state {
            case .remove: progress = nil
            case .set: progress = .some(value ?? 0)
            case .indeterminate: progress = .some(nil)
            case .pause: progress = .some(value)
            case .error:
                progress = nil
                announce(Outcome(failed: true, fromAgent: false, headline: SessionKitStrings.commandReportedError, text: command?.line ?? "", what: command?.line,
                                 took: command.map { now - $0.started }), visible: visible)
            }

        case let .workingDirectory(_, path): folder = path
        case let .title(text): if command != nil { programTitle = text.isEmpty ? nil : text }
        case .bell, .notification: if !visible { unread = true }
        case .fullReset:
            store.fullReset()
            progress = nil
            outcome = nil
            agentSince = nil
        case .semanticPrompt, .programStatusQuery, .programStatusRejected: break
        }
    }

    /// The user opened this tab.
    public mutating func seen() {
        outcome = nil
        unread = false
    }

    // MARK: - Output

    /// A command is running: the shell said it started one and has not shown a prompt since.
    public var isRunning: Bool { command != nil }
    /// The running command as the shell reported it, and when it started on the clock of `handle`.
    public var runningCommand: (line: String?, started: TimeInterval)? { command.map { ($0.line, $0.started) } }

    public var display: Display {
        if let blocked = newest(.blocked) {
            return .waiting(headline: SessionKitStrings.waiting(appName(blocked), for: blocked.kind), text: blocked.message ?? blocked.title ?? "")
        }
        if let outcome {
            return outcome.failed
                ? .failed(headline: outcome.headline, text: outcome.text)
                : .done(headline: outcome.headline, text: outcome.text)
        }
        if let working = newest(.working) {
            return .busy(progress: working.progress.map { Double($0) / 100 }, headline: SessionKitStrings.working(appName(working)), text: working.message ?? working.title ?? "")
        }
        if let progress { return .busy(progress: progress, headline: nil, text: command?.line ?? "") }
        return .quiet
    }

    /// What the tab's work is, in as few words as there are: the agent ("Claude Code") or the command line. Untrusted text.
    public var workName: String? {
        if let report = newest(.blocked) ?? newest(.working) { return appName(report) }
        if let outcome { return outcome.what }
        if progress != nil { return command?.line }
        return nil
    }

    /// Seconds since the work that shows began, or how long it took once it has a result; nil when nobody saw it begin.
    public func workSeconds(now: TimeInterval) -> TimeInterval? {
        if agentWorks { return agentSince.map { max(0, now - $0) } }
        if let outcome { return outcome.took }
        if progress != nil { return command.map { max(0, now - $0.started) } }
        return nil
    }

    private var agentWorks: Bool { newest(.blocked) != nil || newest(.working) != nil }

    /// The last folder the shell reported, as a short name.
    public var folderName: String {
        guard let folder, folder != home else { return "~" }
        let last = (folder as NSString).lastPathComponent
        return last.isEmpty ? "/" : last
    }

    /// The tab's title: what runs in it, else its folder.
    public func title(now: TimeInterval) -> String { facts(now: now).running ?? folderName }

    /// What the titles of `TabTitles` are made of.
    public func facts(now: TimeInterval, name: String? = nil) -> TabFacts {
        let shown = command.flatMap { now - $0.started >= Self.titleDelay ? $0 : nil }
        return TabFacts(home: home, folder: folder, isRunning: shown != nil, command: shown?.line, programTitle: programTitle, name: name)
    }

    // MARK: - Rules

    private mutating func handle(_ report: ProgramStatusReport, now: TimeInterval, visible: Bool) {
        store.apply(report)
        switch report.state {
        case .working, .blocked:
            outcome = nil
            lastDone?.workedSince = true
            if agentSince == nil { agentSince = now }
        case .done, .error:
            // A finished part (a subagent) is not news while something else in this tab still runs.
            guard newest(.working) == nil, newest(.blocked) == nil else { return }
            let text = report.message ?? report.title ?? ""
            if report.state == .done {
                if let last = lastDone, !last.workedSince, last.text == text || now - last.at < Self.repeatWindow { return }
                lastDone = LastDone(text: text, at: now)
            }
            let failed = report.state == .error, took = agentSince.map { now - $0 }
            agentSince = nil
            announce(Outcome(failed: failed, fromAgent: true, headline: failed ? SessionKitStrings.ranIntoError(appName(report)) : SessionKitStrings.finished(appName(report)), text: text,
                             what: appName(report), took: took), visible: visible)
        case .clear:
            if outcome?.fromAgent == true { outcome = nil }
            if !agentWorks { agentSince = nil }
        case .idle:
            if !agentWorks { agentSince = nil }
        }
    }

    private mutating func finishCommand(exitCode: Int?, now: TimeInterval, visible: Bool) {
        defer { command = nil; progress = nil }
        guard let command, now - command.started >= minimumCommandSeconds else { return }
        let failed = (exitCode ?? 0) != 0
        // The agent already said it was done; its process ending right after is the same event.
        if !failed, outcome?.fromAgent == true { return }
        var parts = [command.line, Self.duration(now - command.started)].compactMap(\.self)
        if failed, let exitCode { parts.append(SessionKitStrings.exitCode(exitCode)) }
        announce(Outcome(failed: failed, fromAgent: false, headline: failed ? SessionKitStrings.commandFailed : SessionKitStrings.commandFinished, text: parts.joined(separator: " · "),
                         what: command.line, took: now - command.started), visible: visible)
    }

    private mutating func announce(_ new: Outcome, visible: Bool) {
        guard !visible else { return }
        outcome = new
        unread = true
    }

    private func newest(_ state: ProgramStatusReport.State) -> ProgramStatusReport? {
        store.records.values.filter { $0.report.state == state }.max { $0.updated < $1.updated }?.report
    }

    private func appName(_ report: ProgramStatusReport) -> String {
        switch report.app ?? store.effectiveApp(for: report.id) {
        case nil: SessionKitStrings.agent
        // l10n-scan: off (a product name)
        case "claude-code": "Claude Code"
        // l10n-scan: on
        case let name?: name
        }
    }

    /// "6 sec", "4 min 12 sec", "1 hr 4 min", in the language shown.
    static func duration(_ seconds: TimeInterval) -> String {
        LocaleFormat.duration(seconds)
    }
}
