// What the tool in one pane is doing, from what Zembil already sees: the command line of OSC 133, the program's
// OSC 7501 reports, OSC 9;4 progress, its title and notifications, and the foreground process when asked.
// Nothing is asked of the tool itself. Pure apart from the clock the caller brings.

import SideChannel

public enum ToolActivity: String, Sendable, CaseIterable {
    /// Open and at rest: an agent waiting for a prompt, an editor.
    case idle
    case working
    /// An agent asks something.
    case waiting
    case done
    case failed
}

/// One tool and its state, with the words to say it.
public struct ToolReading: Equatable, Sendable {
    public var match: ToolMatch
    public var activity: ToolActivity
    /// Counted at the end of a test run.
    public var counts: TestCounts?
    /// What an agent is working on, as its own title says it, without the status sign: the name of its tab. Nil while the
    /// title says nothing of the kind (`ToolSense.topic`). Untrusted text.
    public var topic: String?
    /// What an agent asked in a notification, while it waits for the answer. Untrusted text.
    public var question: String?
    /// What a waiting agent waits for, when it said so (OSC 7501's kind, or a notice that asks for approval).
    public var asks: ProgramStatusReport.Kind?

    public init(match: ToolMatch, activity: ToolActivity, counts: TestCounts? = nil, topic: String? = nil) {
        self.match = match
        self.activity = activity
        self.counts = counts
        self.topic = topic
    }

    public var tool: Tool { match.tool }
    public var mark: ToolMark { match.mark }
    /// `pnpm test`, `Claude Code`, `kubectl get · prod`.
    public var label: String { match.label }

    /// The state alone, for a place that already names the tool: "waiting for you", "214 passed". Nil while a command simply runs.
    public var stateWords: String? {
        if tool.isAgent {
            switch activity {
            case .idle: return ToolKitStrings.ready
            case .working: return ToolKitStrings.working
            case .waiting: return ToolKitStrings.waiting(for: asks)
            case .done: return ToolKitStrings.done
            case .failed: return ToolKitStrings.error
            }
        }
        switch activity {
        case .idle, .working, .waiting: return nil
        case .done: return counts.flatMap(ToolKitStrings.counted) ?? ToolKitStrings.done
        case .failed: return counts.flatMap(ToolKitStrings.counted) ?? ToolKitStrings.failed
        }
    }

    /// The tool's name as a tab's title, the longest first (an agent's `topic` goes before it). A remote shell names its
    /// place (`me@host: ~/src`) better than we can, so its own title comes first and ours is the shorter way.
    public func titles(programTitle: String?) -> [String] {
        guard tool.family == .remote, let own = programTitle, !own.isEmpty else { return [label] }
        return [own, label]
    }

    /// The program's own title as a name. A remote shell's title may be that of an agent over there, where a sign turns many
    /// times a second ("⠂ Fix login"): without it the name stands still. A sign that asks stays, nothing else here says it.
    public func still(_ programTitle: String) -> String {
        guard tool.family == .remote else { return programTitle }
        var text = Substring(programTitle)
        while let sign = ToolSense.sign(String(text)), sign != .waiting { text = text.dropFirst().drop(while: \.isWhitespace) }
        return String(text)
    }

    /// A result's second line without the command the headline already names: "pnpm test · 12 s" is "12 s", "pnpm test"
    /// is nothing (the folder takes its place). A line that says more than the label stays whole.
    public func detail(_ text: String) -> String {
        guard !tool.isAgent else { return text }
        if text == label { return "" }
        return text.hasPrefix(label + " · ") ? String(text.dropFirst(label.count + 3)) : text
    }

    /// The whole of it: "Claude Code is waiting for you", "pnpm test · 214 passed", "docker compose up".
    public var sentence: String {
        if tool.isAgent {
            switch activity {
            case .idle: return ToolKitStrings.agentReady(tool.name)
            case .working: return ToolKitStrings.agentWorking(tool.name)
            case .waiting: return ToolKitStrings.agentWaiting(tool.name, for: asks)
            case .done: return ToolKitStrings.agentDone(tool.name)
            case .failed: return ToolKitStrings.agentFailed(tool.name)
            }
        }
        return stateWords.map { label + " · " + $0 } ?? label
    }
}

/// The tool of one pane. Feed it every side-channel event; it keeps a few words of state and answers in constant time.
public struct ToolSense: Sendable {
    /// The tool in the foreground now; nil at a prompt.
    public private(set) var current: ToolReading?
    /// The last run that ended, with its result; until the next command starts.
    public private(set) var finished: ToolReading?

    private var running = false
    /// The command line named the tool; a process seen later does not overrule it.
    private var named = false
    /// OSC 7501 or 9;4 speak for the agent: its title's signs are then only decoration.
    private var reported = false
    /// The question came from a notification: looking at the tab answers it as far as we can know.
    private var askedByNotice = false
    private var probes = 0
    private var store = ProgramStatusStore()
    /// The line of the command that runs or ran last: its test counts are read below its echo. Never shown.
    private var line: String?
    /// The shell's folder: some agents write its name into their title, which says nothing of their work.
    private var folder: String?

    public init() {}

    // MARK: input

    public mutating func handle(_ event: SideChannelEvent) {
        switch event {
        case let .semanticPrompt(.commandStart(line)):
            running = true
            finished = nil
            reported = false
            askedByNotice = false
            probes = 0
            self.line = line.map { String($0.prefix(2048)) }
            let match = line.flatMap(ToolRecognizer.match(commandLine:))
            named = match != nil
            current = match.map { ToolReading(match: $0, activity: Self.starting($0.tool)) }

        case let .semanticPrompt(.commandEnd(exitCode)):
            if running, let current, !current.tool.isAgent {
                var result = current
                result.activity = (exitCode ?? 0) == 0 ? .done : .failed
                finished = result
            }
            end()

        case .semanticPrompt(.promptStart):
            end()

        case let .programStatus(report):
            store.apply(report)
            let app = report.app.flatMap(ToolCatalog.tool(app:)) ?? store.effectiveApp(for: report.id).flatMap(ToolCatalog.tool(app:))
            if let app, current?.tool != app { current = ToolReading(match: ToolMatch(tool: app), activity: .idle) }
            guard current?.tool.isAgent == true else { break }
            reported = true
            askedByNotice = false
            set(activityFromReports)
            if current?.activity == .waiting {
                let kind = blockedKind
                current?.asks = kind
            }

        case let .progress(state, _):
            guard current?.tool.isAgent == true else { break }
            reported = true
            switch state {
            case .set, .indeterminate, .pause: set(.working)
            case .remove: if current?.activity == .working { set(.done) }
            case .error: set(.failed)
            }

        case let .title(text):
            guard running || current != nil else { break }
            if current == nil, let agent = ToolRecognizer.agent(title: text) {
                current = ToolReading(match: ToolMatch(tool: agent), activity: .idle)
            }
            guard let tool = current?.tool, tool.isAgent else { break }
            current?.topic = Self.topic(of: text, tool: tool, folder: folder, line: line)
            if !reported, let sign = Self.sign(text) {
                switch sign {
                case .working: set(.working)
                case .waiting: set(.waiting)
                case .ready: if current?.activity == .working { set(.done) }
                }
            }

        case let .notification(title, body):
            guard current?.tool.isAgent == true else { break }
            if let ask = Self.ask(title: title, body: body) {
                set(.waiting)
                current?.question = String(body.prefix(160))
                current?.asks = ask == .approval ? .permission : nil
                askedByNotice = true
            } else if current?.activity == .working, !reported {
                set(.done)
            }

        case .fullReset:
            store.fullReset()
            if current?.tool.isAgent == true { set(.idle) }

        case let .workingDirectory(_, path): folder = path

        case .bell, .programStatusQuery, .programStatusRejected, .semanticPrompt:
            break
        }
    }

    /// The foreground process, read when `wantsProbe` said so. A command line that named a tool wins over it.
    public mutating func observe(_ process: ForegroundProcess?) {
        probes += 1
        guard running, !named, let process, let match = ToolRecognizer.match(process: process) else { return }
        guard current?.tool != match.tool else { return }
        current = ToolReading(match: match, activity: Self.starting(match.tool), topic: current?.topic)
    }

    /// The counts read from the screen when a test run ended.
    public mutating func count(_ counts: TestCounts?) {
        guard var result = finished, result.match.isTestRun else { return }
        result.counts = counts ?? TestCounts()
        if let failed = counts?.failed, failed > 0 { result.activity = .failed }
        // A run that failed without a failed test (stopped, crashed, a step after the tests) is not "214 passed".
        if result.activity == .failed, (counts?.failed ?? 0) == 0 { result.counts = TestCounts() }
        finished = result
    }

    /// The counts of the run that just ended, from the screen's text below the run's own command line.
    public mutating func count(screen: String?) {
        count(screen.flatMap { TestCounts.read($0, after: line) })
    }

    /// The user looked at the pane: a result there is no longer news, and a question that came by notification is theirs now.
    public mutating func seen() {
        guard var reading = current, reading.tool.isAgent else { return }
        if reading.activity == .done || reading.activity == .waiting && askedByNotice {
            reading.activity = .idle
            reading.question = nil
            reading.asks = nil
            askedByNotice = false
            current = reading
        }
    }

    /// Somebody looks at the pane as the agent ends its turn: there is nothing to tell them. A question stays.
    public mutating func seenWhileDone() {
        guard current?.tool.isAgent == true, current?.activity == .done else { return }
        current?.activity = .idle
    }

    // MARK: questions from the host

    /// Worth reading the foreground process: a command runs that its line did not name, at most three times per command.
    public var wantsProbe: Bool { running && !named && probes < 3 }

    /// A test run ended and its numbers have not been read yet.
    public var wantsCounts: Bool { finished?.match.isTestRun == true && finished?.counts == nil }

    // MARK: rules

    private mutating func end() {
        running = false
        named = false
        current = nil
        askedByNotice = false
        store.processExited()
    }

    private mutating func set(_ activity: ToolActivity) {
        guard current != nil, current?.activity != activity else { return }
        current?.activity = activity
        if activity != .waiting {
            current?.question = nil
            current?.asks = nil
        }
    }

    private static func starting(_ tool: Tool) -> ToolActivity {
        switch tool.family {
        case .agent, .remote, .editor: .idle
        case .build, .container, .git: .working
        }
    }

    /// What the agent's OSC 7501 records say together; a finished subagent is not the end while another part works.
    private var activityFromReports: ToolActivity {
        let records = store.records.values
        func newest(_ state: ProgramStatusReport.State) -> Bool { records.contains { $0.report.state == state } }
        if newest(.blocked) { return .waiting }
        if newest(.working) { return .working }
        guard let last = records.max(by: { $0.updated < $1.updated })?.report.state else { return .idle }
        switch last {
        case .done: return .done
        case .error: return .failed
        default: return .idle
        }
    }

    /// What the newest blocked record of the agent's OSC 7501 waits for.
    private var blockedKind: ProgramStatusReport.Kind? {
        store.records.values.filter { $0.report.state == .blocked }.max { $0.updated < $1.updated }?.report.kind
    }

    enum Sign { case working, waiting, ready }

    /// The status sign some agents put at the start of their title: a spinner while they work, a hand when they ask.
    /// From their public sources; a title without a sign says nothing.
    static func sign(_ title: String) -> Sign? {
        guard let first = title.unicodeScalars.first else { return nil }
        switch first.value {
        case 0x2800 ... 0x28FF: return .working // braille spinners
        default: break
        }
        switch first {
        case "✢", "✶", "✻", "✽", "·", "⏺", "◐", "◓", "◑", "◒", "✦": return .working
        case "✋", "⚠", "❓", "?": return .waiting
        case "✳", "◇", "○": return .ready
        default: return nil
        }
    }

    /// What the agent works on, from its title: without the status sign, its own name before it and the parts that say
    /// nothing (`saysNothing`); nil when nothing is left. Claude Code writes the topic or the name given with /rename and
    /// nothing beside it, so that stays whole.
    static func topic(of title: String, tool: Tool, folder: String? = nil, line: String? = nil) -> String? {
        var text = Substring(title)
        while let c = text.first, c.isWhitespace || sign(String(c)) != nil { text = text.dropFirst() }
        text = trimmed(text)
        for prefix in tool.titlePrefixes + tool.programs {
            let name = trimmed(Substring(prefix))
            guard name.count > 1, ToolRecognizer.starts(String(text), with: String(name)) else { continue }
            // "Gemini - web": the tool and its folder, which the tab shows anyway.
            if prefix.hasSuffix(" - ") { return nil }
            let rest = trimmed(text.dropFirst(name.count))
            // "opencode: web", "OC | Parser": the name stands apart. "Claude Code hooks" are what it works on.
            if let c = rest.first, "-–—|:·".contains(c), rest.dropFirst().first?.isWhitespace != false { text = trimmed(rest.dropFirst()) }
            else if name.last == "|" || saysNothing(rest, tool: tool, folder: folder, line: line) { text = rest }
            break
        }
        // Gemini CLI ends its title with the folder in brackets.
        if tool.id == "gemini-cli", text.last == ")", let bracket = text.lastIndex(of: "(") { text = trimmed(text[..<bracket]) }
        // Codex: "Fix login | web", its state and the project's folder beside what it works on.
        let whole = writesOnlyTopics(tool)
        let parts = (whole ? [text] : text.split(separator: " | ")).filter { !saysNothing($0, tool: tool, folder: folder, line: line) }
        return parts.isEmpty ? nil : String(parts.joined(separator: " | ").prefix(80))
    }

    private static func trimmed(_ text: Substring) -> Substring {
        var text = text.drop(while: \.isWhitespace)
        while text.last?.isWhitespace == true { text = text.dropLast() }
        return text
    }

    private static func writesOnlyTopics(_ tool: Tool) -> Bool { tool.id == "claude-code" }

    /// The agent's own name or its version, its command line, or the name or path of the folder; for an agent that writes
    /// more than topics into its title also a state and a folder above. "/rename web" in ~/web/app is a name, not a folder.
    private static func saysNothing(_ text: Substring, tool: Tool, folder: String?, line: String?) -> Bool {
        let lower = trimmed(text).lowercased()
        if lower.isEmpty || lower == tool.name.lowercased() || tool.programs.contains(lower) || lower == line?.lowercased() { return true }
        let whole = writesOnlyTopics(tool)
        var state = lower.drop { !$0.isLetter } // "[ ! ] Action Required"
        while state.last == "…" || state.last == "." { state = state.dropLast() }
        if !whole, states.contains(state) { return true }
        // "2.1.132", "v2.1.132"
        let numbers = (lower.first == "v" ? lower.dropFirst() : lower[...]).split(separator: ".", omittingEmptySubsequences: false)
        if numbers.count > 1, numbers.allSatisfy({ !$0.isEmpty && $0.allSatisfy { ("0" ... "9").contains($0) } }) { return true }
        // "web", "~/src/web", "…/web", "/Users/me/src" in /Users/me/src/web.
        guard let folder else { return false }
        var path = lower[...]
        if path.first == "~" || path.first == "…" { path = path.dropFirst() }
        while path.last == "/" { path = path.dropLast() }
        let way = folder.lowercased() + "/", part = (path.first == "/" ? "" : "/") + path + "/"
        return path.isEmpty || (whole ? way.hasSuffix(part) : way.contains(part))
    }

    // What agents write into their titles (in English): not shown. l10n-scan: off
    private static let states: Set<Substring> = ["ready", "working", "thinking", "waiting", "starting", "action required"]
    // l10n-scan: on

    enum Ask: Equatable { case approval, other }

    /// A notification that asks the user something, not one that reports a finished turn.
    static func asks(title: String?, body: String) -> Bool { ask(title: title, body: body) != nil }

    /// What a notification asks for, or nil when it only tells. Whole words in the shapes agents ask in ("needs your
    /// permission", "Approve …?", "Action required"), never a word inside another ("allowing", "permissions").
    static func ask(title: String?, body: String) -> Ask? {
        var found: Ask?
        for sentence in sentences((title.map { $0 + ". " } ?? "") + body.prefix(400)) {
            switch ask(sentence.words, question: sentence.question) {
            case .approval?: return .approval
            case .other?: found = .other
            case nil: break
            }
        }
        return found
    }

    private static func ask(_ words: [Substring], question: Bool) -> Ask? {
        func has(_ phrase: [Substring]) -> Bool {
            guard words.count >= phrase.count else { return false }
            return (0 ... words.count - phrase.count).contains { i in phrase.indices.allSatisfy { words[i + $0] == phrase[$0] } }
        }
        if approvalPhrases.contains(where: has) { return .approval }
        // "Approve the edit to Tool.swift", "Allow edit?"
        if let first = words.first, imperatives.contains(first) { return .approval }
        // "Codex wants to run a command": an agent's name, then what it wants.
        if let i = words.firstIndex(of: "wants"), i <= 2, words.dropFirst(i + 1).first == "to", agentNames.contains(words[0]) { return .approval }
        if question, words.contains(where: questionWords.contains) { return .approval }
        if otherPhrases.contains(where: has) { return .other }
        return nil
    }

    // What agents print (in English), matched in the terminal's text: not shown. l10n-scan: off
    private static let approvalPhrases: [[Substring]] = [
        "needs your permission", "need your permission", "needs your approval", "needs approval", "requires your approval", "requires your permission",
        "permission required", "permission needed", "permission requested", "requests permission", "requesting permission",
        "asks for permission", "asking for permission", "approval needed", "approval required", "approval requested",
        "waiting for approval", "waiting for your approval", "waiting for permission", "waiting for confirmation",
        "waiting for your confirmation", "confirmation needed", "confirmation required",
    ].map { $0.split(separator: " ") }
    private static let otherPhrases: [[Substring]] = [
        "needs your", "need your", "requires your", "action required", "input required", "input needed", "do you want", "would you like",
        "waiting for your answer", "waiting for your response",
    // l10n-scan: on
    ].map { $0.split(separator: " ") }
    /// The first word of every agent's name, and words agents call themselves.
    private static let agentNames: Set<Substring> = Set(ToolCatalog.all.filter(\.isAgent).compactMap { $0.name.lowercased().split(separator: " ").first }
        + ["agent", "assistant"])
    private static let imperatives: Set<Substring> = ["approve", "allow", "confirm", "grant", "deny", "authorize", "authorise"]
    private static let questionWords: Set<Substring> = ["approve", "allow", "confirm", "proceed", "permission", "accept", "authorize"]

    /// Lowercased words per sentence; a sentence ends at `?`, `!`, `:`, `;`, a line break, or a full stop before a space.
    static func sentences(_ text: String) -> [(words: [Substring], question: Bool)] {
        var out: [(words: [Substring], question: Bool)] = []
        var words: [Substring] = []
        let lower = Substring(text.lowercased())
        var i = lower.startIndex, wordStart: Substring.Index?
        func endWord(at end: Substring.Index) {
            if let start = wordStart { words.append(lower[start ..< end]) }
            wordStart = nil
        }
        func endSentence(question: Bool) {
            if !words.isEmpty { out.append((words, question)) }
            words = []
        }
        while i < lower.endIndex {
            let c = lower[i]
            let next = lower.index(after: i)
            if c.isLetter || c.isNumber || c == "'" || c == "’" {
                if wordStart == nil { wordStart = i }
            } else {
                endWord(at: i)
                switch c {
                case "?": endSentence(question: true)
                case "!", ":", ";", "\n": endSentence(question: false)
                case "." where next == lower.endIndex || lower[next].isWhitespace: endSentence(question: false)
                default: break
                }
            }
            i = next
        }
        endWord(at: lower.endIndex)
        endSentence(question: false)
        return out
    }
}
