// Every word of the island, the capsule, the status item and the mascot choices. English source, translations in
// Resources/Localizable.xcstrings (docs/v2/i18n.md). Tekir, Alev and Zembil are the characters' proper names and stay as
// they are; Yarasa is a word and is translated (`bat`, `MascotKind.title`).

import Foundation
import LocaleKit

enum NotchKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: states

    static var running: String {
        String(localized: "Running", bundle: bundle, comment: "Notch and status menu: title of a tab where something runs and nobody said what. Keep short.")
    }

    static var commandFinished: String {
        String(localized: "Command finished", bundle: bundle, comment: "Notch and status menu: title of a tab whose command ended well. Keep short.")
    }

    static var commandFailed: String {
        String(localized: "Command failed", bundle: bundle, comment: "Notch and status menu: title of a tab whose command ended with an error. Keep short.")
    }

    static var agentNeedsApproval: String {
        String(localized: "Agent needs approval", bundle: bundle, comment: "Notch and status menu: title of a tab whose AI agent waits for the user to allow something. Keep short.")
    }

    /// A headline of the form the tabs send ("Claude Code is working"); `what(headline:)` reads the name back out of it.
    static func working(_ name: String) -> String {
        String(localized: "\(name) is working", bundle: bundle, comment: "Notch and capsule headline: an AI coding agent is busy. Argument: its name, e.g. Claude Code. Must say the same as SessionKit's and ToolKit's '%@ is working'.")
    }

    static var waiting: String {
        String(localized: "waiting", bundle: bundle, comment: "Status item, next to its icon: a tab waits for the user. One short lowercase word.")
    }

    static var done: String {
        String(localized: "done", bundle: bundle, comment: "Status item and capsule, after the command's name: it finished well. One short lowercase word.")
    }

    static var failed: String {
        String(localized: "failed", bundle: bundle, comment: "Status item and capsule, after the command's name: it ended with an error. One short lowercase word.")
    }

    // MARK: island and status item

    static var terminalStatus: String {
        String(localized: "Terminal status", bundle: bundle, comment: "VoiceOver name of the island around the notch that shows what the terminal's tabs are doing.")
    }

    static var terminal: String {
        String(localized: "Terminal", bundle: bundle, comment: "VoiceOver name of the status-bar item while no tab has news.")
    }

    static var openTab: String {
        String(localized: "Open Tab", bundle: bundle, comment: "Button on the island's card of a waiting tab: opens that tab. Half of the card's width at most; keep short.")
    }

    static var yes: String {
        String(localized: "Yes", bundle: bundle, comment: "Answer button on the island's card of a waiting agent, and status menu item: sends yes. Keep short.")
    }

    static var no: String {
        String(localized: "No", bundle: bundle, comment: "Answer button on the island's card of a waiting agent, and status menu item: sends no. Keep short.")
    }

    static var nothingPending: String {
        String(localized: "No Pending Work", bundle: bundle, comment: "Status menu: a disabled item when no tab has news.")
    }

    static var openPanel: String {
        String(localized: "Open Panel", bundle: bundle, comment: "Status menu item: shows the terminal panel.")
    }

    // MARK: capsule, VoiceOver

    /// "and 2 more tabs", at the end of what the capsule says.
    static func moreTabs(_ count: Int) -> String {
        String(localized: "and \(count) more tabs", bundle: bundle, comment: "VoiceOver, the capsule: other tabs in the same state, after a comma.")
    }

    static func took(_ duration: String) -> String {
        String(localized: "took \(duration)", bundle: bundle, comment: "VoiceOver, the capsule: how long a finished command ran, after a comma. Argument: a spoken duration ('1 minute').")
    }

    static func runningFor(seconds: Int) -> String {
        String(localized: "for \(seconds) seconds", bundle: bundle, comment: "VoiceOver, the capsule: how long the work has been running, after a comma.")
    }

    static func runningFor(minutes: Int) -> String {
        String(localized: "for \(minutes) minutes", bundle: bundle, comment: "VoiceOver, the capsule: how long the work has been running, after a comma.")
    }

    static func runningFor(hours: Int) -> String {
        String(localized: "for \(hours) hours", bundle: bundle, comment: "VoiceOver, the capsule: how long the work has been running, after a comma.")
    }

    static func runningFor(hours: Int, minutes: Int) -> String {
        String(localized: "for \(hours) hours \(minutes) minutes", bundle: bundle, comment: "VoiceOver, the capsule: how long the work has been running, after a comma.")
    }

    // MARK: durations

    /// Spoken: "42 seconds".
    static func seconds(_ count: Int) -> String {
        String(localized: "\(count) seconds", bundle: bundle, comment: "VoiceOver: a duration in seconds.")
    }

    static func minutes(_ count: Int) -> String {
        String(localized: "\(count) minutes", bundle: bundle, comment: "VoiceOver: a duration in minutes.")
    }

    static func hours(_ count: Int) -> String {
        String(localized: "\(count) hours", bundle: bundle, comment: "VoiceOver: a duration in hours.")
    }

    static func hoursAndMinutes(_ hours: Int, _ minutes: Int) -> String {
        String(localized: "\(hours) hours \(minutes) minutes", bundle: bundle, comment: "VoiceOver: a duration in hours and minutes.")
    }

    /// Shown: "2 hr", in the capsule and the island's list from an hour on (below it a clock, "12:08"). Short.
    static func shortHours(_ hours: Int) -> String {
        String(localized: "\(hours) hr", bundle: bundle, comment: "Capsule and island: a running time from one hour on, whole hours. Abbreviated; keep as short as the clock beside it.")
    }

    static func shortHoursAndMinutes(_ hours: Int, _ minutes: Int) -> String {
        String(localized: "\(hours) hr \(minutes) min", bundle: bundle, comment: "Capsule and island: a running time from one hour on. Abbreviated; keep as short as the clock beside it.")
    }

    // MARK: mascot choices (settings)

    static var bat: String {
        String(localized: "Bat", bundle: bundle, comment: "Name of the main mascot in the settings picker: a bat that hangs from the notch's edge, wrapped in its wings (the app's icon). The animal's common name, not a proper name: translate it. One word under a small picture. The other characters, Tekir, Alev and Zembil, are proper names and are not translated.")
    }

    static var cursor: String {
        String(localized: "Cursor", bundle: bundle, comment: "Name of a mascot that is a terminal cursor block with eyes (mascot demo only). One word.")
    }

    static var drop: String {
        String(localized: "Drop", bundle: bundle, comment: "Name of a mascot that is a drop of liquid glass (mascot demo only). One word.")
    }

    static var calm: String {
        String(localized: "Calm", bundle: bundle, comment: "Settings, how lively the mascot is: it rarely moves. One short word in a segmented control.")
    }

    static var normal: String {
        String(localized: "Normal", bundle: bundle, comment: "Settings, how lively the mascot is: the default. One short word in a segmented control.")
    }

    static var playful: String {
        String(localized: "Playful", bundle: bundle, comment: "Settings, how lively the mascot is: it moves and plays often. One short word in a segmented control.")
    }

    static var below: String {
        String(localized: "Below", bundle: bundle, comment: "Settings, where the bat rests: hanging under the notch. One short word in a segmented control.")
    }

    static var beside: String {
        String(localized: "Beside", bundle: bundle, comment: "Settings, where the bat rests: in the menu bar beside the notch. One short word in a segmented control.")
    }

    // MARK: the creature's menu

    static var takeAStroll: String {
        String(localized: "Take a Stroll", bundle: bundle, comment: "Mascot's menu (a right click on the creature in the menu bar): it goes for a walk along the menu bar now. Cased like the language's other menu items; short.")
    }

    static var play: String {
        String(localized: "Play", bundle: bundle, comment: "Mascot's menu (a right click on the creature in the menu bar): it starts a game with the mouse pointer now. A verb; one short word.")
    }

    static var mascotMenu: String {
        String(localized: "Mascot", bundle: bundle, comment: "VoiceOver name of the small menu that opens on a right click on the creature in the menu bar. The common word for a mascot.")
    }
}
