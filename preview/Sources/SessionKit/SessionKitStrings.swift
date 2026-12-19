// Every word SessionKit puts into a tab's news (notch, capsule, status item). English source, translations in
// Resources/Localizable.xcstrings (docs/v2/i18n.md).

import Foundation
import LocaleKit
import SideChannel

enum SessionKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: commands

    static var commandReportedError: String {
        String(localized: "The command reported an error", bundle: bundle, comment: "Headline in the notch and the capsule when a running command marks its progress as failed (OSC 9;4). Keep short.")
    }

    static var commandFailed: String {
        String(localized: "Command failed", bundle: bundle, comment: "Headline in the notch and the capsule: a command in a background tab ended with an error. Keep short.")
    }

    static var commandFinished: String {
        String(localized: "Command finished", bundle: bundle, comment: "Headline in the notch and the capsule: a command in a background tab ended well. Keep short.")
    }

    /// "exit 1", after the command line and its duration: "make · 6 sec · exit 1".
    static func exitCode(_ code: Int) -> String {
        String(localized: "exit \(code)", bundle: bundle, comment: "After a failed command's line and duration, its exit status: 'make · 6 sec · exit 1'. A code, not a count. Keep short.")
    }

    // MARK: agents

    /// The name of an agent that did not say which one it is.
    static var agent: String {
        String(localized: "Agent", bundle: bundle, comment: "Name used for an AI coding agent that did not say its name; it fills the name in sentences such as 'Agent is working'.")
    }

    static func working(_ name: String) -> String {
        String(localized: "\(name) is working", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent in a tab is busy. Argument: its name, e.g. Claude Code. Keep short.")
    }

    static func waiting(_ name: String, for kind: ProgramStatusReport.Kind?) -> String {
        switch kind {
        case .permission:
            String(localized: "\(name) needs approval", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent asks the user to allow an action. Argument: its name. Keep short.")
        case .question:
            String(localized: "\(name) has a question", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent asks the user a question. Argument: its name. Keep short.")
        case .auth:
            String(localized: "\(name) needs you to sign in", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent waits until the user signs in. Argument: its name. Keep short.")
        case nil:
            String(localized: "\(name) is waiting for an answer", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent waits for the user's answer. Argument: its name. Keep short.")
        }
    }

    static func finished(_ name: String) -> String {
        String(localized: "\(name) finished", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent finished its work. Argument: its name. Keep short.")
    }

    static func ranIntoError(_ name: String) -> String {
        String(localized: "\(name) ran into an error", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent stopped with an error. Argument: its name. Keep short.")
    }
}
