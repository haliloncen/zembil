// Every word the panel's chrome, its edge, tab strip, tab list and resource card show. English source, translations in
// Resources/Localizable.xcstrings (docs/v2/i18n.md).

import Foundation
import LocaleKit

enum PanelKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: chrome buttons (VoiceOver names and the tips under them)

    static var newTab: String {
        String(localized: "New Tab", bundle: bundle, comment: "Plus button in the panel's top bar: its tip and VoiceOver name. Keep short.")
    }

    static var split: String {
        String(localized: "Split", bundle: bundle, comment: "VoiceOver name of the split button in the panel's top bar (splits the tab into panes).")
    }

    static var splitDown: String {
        String(localized: "Split Down", bundle: bundle, comment: "Tip of the split button while Option is held: the new pane goes below. Keep short.")
    }

    static var splitRight: String {
        String(localized: "Split Right", bundle: bundle, comment: "Tip of the split button: the new pane goes to the right. Keep short.")
    }

    static var position: String {
        String(localized: "Position", bundle: bundle, comment: "VoiceOver name of the position button in the panel's top bar, and of the picker it opens (where the panel sits on the screen).")
    }

    static var positionAndSize: String {
        String(localized: "Position and Size", bundle: bundle, comment: "Tip of the position button in the panel's top bar. Keep short.")
    }

    static var settings: String {
        String(localized: "Settings", bundle: bundle, comment: "Gear button in the panel's top bar: its tip and VoiceOver name. Keep short.")
    }

    static var close: String {
        String(localized: "Close", bundle: bundle, comment: "The gear button while the settings are open: it closes them. Tip and VoiceOver name. Keep short.")
    }

    static var allTabs: String {
        String(localized: "All Tabs", bundle: bundle, comment: "Button with the tab count when not all tabs fit, and the list it opens: tip and VoiceOver name. Keep short.")
    }

    static var agents: String {
        String(localized: "Agents", bundle: bundle, comment: "Agents button in the panel's top bar, until the app gives its own words: tip and VoiceOver name. Keep short.")
    }

    // MARK: the edge the panel leaves

    static var showZembil: String {
        String(localized: "Show Zembil", bundle: bundle, comment: "The edge the panel leaves at the side of the display: its tip and VoiceOver name. A click on it brings the panel back. The same words as the menu bar panel's large button. Keep short.")
    }

    // MARK: positions

    static var top: String {
        String(localized: "Top", bundle: bundle, comment: "Panel position: a wide sheet under the menu bar. Caption under a small screen picture (about 80 pt) and a choice in settings; one short word.")
    }

    static var center: String {
        String(localized: "Center", bundle: bundle, comment: "Panel position: a sheet in the middle of the screen. Caption under a small screen picture (about 80 pt) and a choice in settings; one short word.")
    }

    static var full: String {
        String(localized: "Full", bundle: bundle, comment: "Panel position: the sheet fills the screen. Caption under a small screen picture (about 80 pt) and a choice in settings; one short word.")
    }

    static var free: String {
        String(localized: "Free", bundle: bundle, comment: "Panel position: neither at the top, nor centered, nor full, but where the user dragged it (free as in freely placed, not free of charge). One short word.")
    }

    // MARK: tab list

    static var waitingForYou: String {
        String(localized: "Waiting for you", bundle: bundle, comment: "Group caption in the list of all tabs: tabs whose program asks the user something.")
    }

    static var running: String {
        String(localized: "Running", bundle: bundle, comment: "Group caption in the list of all tabs: tabs where something runs.")
    }

    static var done: String {
        String(localized: "Done", bundle: bundle, comment: "Group caption in the list of all tabs: tabs whose command finished (well or not).")
    }

    static var other: String {
        String(localized: "Other", bundle: bundle, comment: "Group caption in the list of all tabs: the remaining, quiet tabs.")
    }

    // MARK: tab strip

    static var tabs: String {
        String(localized: "Tabs", bundle: bundle, comment: "VoiceOver name of the tab strip.")
    }

    static var tabName: String {
        String(localized: "Tab name", bundle: bundle, comment: "VoiceOver name of the field that renames a tab.")
    }

    static var unread: String {
        String(localized: "unread", bundle: bundle, comment: "VoiceOver help of a tab: something new happened in it. Lowercase, joined with commas.")
    }

    static var failed: String {
        String(localized: "failed", bundle: bundle, comment: "VoiceOver help of a tab: its command ended with an error. Lowercase, joined with commas.")
    }

    static func resources(of tab: String) -> String {
        String(localized: "Resources, \(tab)", bundle: bundle, comment: "VoiceOver name of the small resource gauge on a tab. Argument: the tab's title.")
    }

    // MARK: resource card

    static var idle: String {
        String(localized: "Idle", bundle: bundle, comment: "Resource card: in place of the big CPU figure when the processes use no processor time. One word, set large.")
    }

    static var cpu: String {
        String(localized: "CPU", bundle: bundle, comment: "Resource card: caption under the big processor figure; the usual abbreviation.")
    }

    static func cpuCores(_ count: Int) -> String {
        String(localized: "CPU · \(count) cores", bundle: bundle, comment: "Resource card, caption under the big CPU figure when the tab uses more than one core: the cores' worth of time it takes. Room about 130 pt; it shrinks to fit.")
    }

    static var memory: String {
        String(localized: "Memory", bundle: bundle, comment: "Resource card: caption under the memory figure. One short word (about 90 pt).")
    }

    static var processes: String {
        String(localized: "Processes", bundle: bundle, comment: "Resource card: caption under the number of processes. One short word (about 90 pt).")
    }

    static var gpu: String {
        String(localized: "GPU", bundle: bundle, comment: "Resource card: caption under the graphics processor figure; the usual abbreviation.")
    }

    static func unreadable(_ count: Int) -> String {
        String(localized: "\(count) processes run as administrator and are not counted.", bundle: bundle, comment: "Resource card, a note at the bottom: processes of the tab that run with administrator rights, whose numbers cannot be read. Wraps over two lines at most.")
    }

    static func morePanes(_ count: Int) -> String {
        String(localized: "\(count) more panes", bundle: bundle, comment: "Resource card, the last row of the pane list: the panes that are not listed, their numbers summed. Keep short.")
    }
}
