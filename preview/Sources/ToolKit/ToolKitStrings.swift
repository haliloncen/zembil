// Every word ToolKit shows. English source, translations in Resources/Localizable.xcstrings.

import Foundation
import LocaleKit
import SideChannel

enum ToolKitStrings {
    // An agent and its state, as one sentence. The argument is the product's name ("Claude Code"), never translated.
    static func agentWorking(_ name: String) -> String {
        String(localized: "\(name) is working", bundle: .module, comment: "An AI coding agent in a terminal tab is busy. Argument: its product name, e.g. Claude Code.")
    }

    /// What the agent waits for, when it said (OSC 7501's kind); else that it waits.
    static func agentWaiting(_ name: String, for kind: ProgramStatusReport.Kind? = nil) -> String {
        switch kind {
        case .permission:
            String(localized: "\(name) needs approval", bundle: .module, comment: "An AI coding agent asks the user to allow an action (run a command, edit a file). Argument: its product name.")
        case .question:
            String(localized: "\(name) has a question", bundle: .module, comment: "An AI coding agent asks the user a question and waits for the answer. Argument: its product name.")
        case .auth:
            String(localized: "\(name) needs you to sign in", bundle: .module, comment: "An AI coding agent waits until the user signs in to its service. Argument: its product name.")
        case nil:
            String(localized: "\(name) is waiting for you", bundle: .module, comment: "An AI coding agent asks the user something and cannot go on without an answer. Argument: its product name.")
        }
    }

    static func agentDone(_ name: String) -> String {
        String(localized: "\(name) is done", bundle: .module, comment: "An AI coding agent finished what it was asked to do. Argument: its product name.")
    }

    static func agentFailed(_ name: String) -> String {
        String(localized: "\(name) ran into an error", bundle: .module, comment: "An AI coding agent stopped with an error. Argument: its product name.")
    }

    static func agentReady(_ name: String) -> String {
        String(localized: "\(name) is ready", bundle: .module, comment: "An AI coding agent is open and waits for the next prompt; nothing is going on. Argument: its product name.")
    }

    // The state alone, beside the tool's name or mark.
    static var working: String { String(localized: "working", bundle: .module, comment: "Short state of an AI agent, shown next to its name: it is busy.") }
    static func waiting(for kind: ProgramStatusReport.Kind? = nil) -> String {
        switch kind {
        case .permission: String(localized: "needs approval", bundle: .module, comment: "Short state of an AI agent, shown next to its name: it asks the user to allow an action.")
        case .question: String(localized: "has a question", bundle: .module, comment: "Short state of an AI agent, shown next to its name: it asks the user a question.")
        case .auth: String(localized: "needs you to sign in", bundle: .module, comment: "Short state of an AI agent, shown next to its name: it waits until the user signs in.")
        case nil: String(localized: "waiting for you", bundle: .module, comment: "Short state of an AI agent, shown next to its name: it asks the user something.")
        }
    }
    static var ready: String { String(localized: "ready", bundle: .module, comment: "Short state of an AI agent, shown next to its name: open, waiting for a prompt.") }
    static var done: String { String(localized: "done", bundle: .module, comment: "Short state after a tool or a command finished well, shown after its name: 'pnpm build · done'.") }
    static var error: String { String(localized: "error", bundle: .module, comment: "Short state of an AI agent that stopped with an error, shown next to its name.") }
    static var failed: String { String(localized: "failed", bundle: .module, comment: "Short state after a command ended with an error, shown after its name: 'pnpm build · failed'.") }

    static func passed(_ count: Int) -> String {
        number(String(localized: "\(count) passed", bundle: .module, comment: "Tests that passed in a test run, shown after its command: 'pnpm test · 214 passed'."), count)
    }

    static func failedTests(_ count: Int) -> String {
        number(String(localized: "\(count) failed", bundle: .module, comment: "Tests that failed in a test run, shown after its command: 'pnpm test · 3 failed'."), count)
    }

    /// "3 failed" when any failed, else "214 passed"; nil when nothing was counted.
    static func counted(_ counts: TestCounts) -> String? {
        if let failed = counts.failed, failed > 0 { return failedTests(failed) }
        if let passed = counts.passed { return passed > 0 || counts.failed == 0 ? self.passed(passed) : nil }
        return nil
    }

    /// The catalog picks the plural form by the plain number; the number itself is written the way the shown language
    /// writes it (`LocaleFormat.count`, pack9; it was the Mac's region).
    private static func number(_ text: String, _ count: Int) -> String {
        let plain = String(count), shown = LocaleFormat.count(count)
        guard plain != shown, let range = text.range(of: plain) else { return text }
        return text.replacingCharacters(in: range, with: shown)
    }
}
