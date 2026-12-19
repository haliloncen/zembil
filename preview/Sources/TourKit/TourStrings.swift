import Foundation
import LocaleKit

/// Every word the tour shows, in English, translated in Resources/Localizable.xcstrings.
public enum TourStrings {
    /// `.module`, or its localisation in a test's `LanguageScope` (docs/v2/i18n.md, "Tests in a language").
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: names

    /// The menu bar item and the note's name for VoiceOver.
    public static var tourName: String { String(localized: "Zembil Tour", bundle: bundle, comment: "Name of the guided introduction; menu bar item that starts it again") }

    // MARK: buttons

    public static var later: String { String(localized: "Later", bundle: bundle, comment: "Tour note button: hide the tour for now, it comes back later") }
    public static var never: String { String(localized: "Don’t show again", bundle: bundle, comment: "Tour note button: never show the tour again (it can be started from the menu)") }
    public static var close: String { String(localized: "Close", bundle: bundle, comment: "Button on the last tour note") }

    // MARK: the notes

    public static var welcome: String { String(localized: "Welcome to Zembil", bundle: bundle, comment: "Title of the very first tour note") }

    public static func title(_ task: TourTask, context: TourContext) -> String {
        switch task {
        case .toggle: String(localized: "Hide and bring back", bundle: bundle, comment: "Tour task title: hide the panel with the global key and show it again")
        case .newTab: String(localized: "Open a new tab", bundle: bundle, comment: "Tour task title")
        case .moveTab: String(localized: "Move a tab", bundle: bundle, comment: "Tour task title: reorder tabs by dragging")
        case .split: String(localized: "Split the view", bundle: bundle, comment: "Tour task title: show two terminals side by side")
        case .resize: String(localized: "Make room", bundle: bundle, comment: "Tour task title: resize a pane or the panel")
        case .rename: String(localized: "Name a tab", bundle: bundle, comment: "Tour task title")
        case .resources: String(localized: "What does a tab cost?", bundle: bundle, comment: "Tour task title: look at the CPU and memory gauge of a tab")
        case .island:
            context.island == .capsule
                ? String(localized: "The menu bar keeps watch", bundle: bundle, comment: "Tour task title: the capsule in the menu bar shows what the tabs do")
                : String(localized: "The notch keeps watch", bundle: bundle, comment: "Tour task title: the island on the notch shows what the tabs do")
        case .settings: String(localized: "Open the settings", bundle: bundle, comment: "Tour task title")
        case .theme: String(localized: "Pick a theme", bundle: bundle, comment: "Tour task title: choose another colour theme")
        case .mascot: String(localized: "Meet the others", bundle: bundle, comment: "Tour task title: choose another mascot character")
        }
    }

    public static func detail(_ task: TourTask, context: TourContext) -> String {
        let key = context.keyLabel
        switch task {
        case .toggle:
            // No key while the global key is not Zembil's alone (another app holds it too): the menu bar item instead.
            guard !key.isEmpty else {
                return String(localized: "Choose Hide Panel in Zembil’s menu in the menu bar. Show Panel brings it back down.", bundle: bundle,
                              comment: "Tour task, while Zembil's global key is held by another app too: hide the panel and show it again from the menu bar item's menu. “Hide Panel” and “Show Panel” are that menu's items, write them as the app does.")
            }
            return String(localized: "Press \(key) to hide the panel. Press it again and it drops back down.", bundle: bundle,
                          comment: "Tour task: %@ is the global keyboard shortcut, such as F1")
        case .newTab:
            return String(localized: "Press ⌘T, or click + beside the tabs.", bundle: bundle, comment: "Tour task: how to open a new tab")
        case .moveTab:
            return context.tabCount > 1
                ? String(localized: "Drag a tab left or right along the row.", bundle: bundle, comment: "Tour task: reorder tabs")
                : String(localized: "Open a second tab, then drag one along the row.", bundle: bundle, comment: "Tour task: reorder tabs, when only one tab is open")
        case .split:
            return String(localized: "Drag a tab to the right edge of the terminal. ⌘D splits too.", bundle: bundle, comment: "Tour task: split the view")
        case .resize:
            return context.paneCount > 1
                ? String(localized: "Drag the line between two panes.", bundle: bundle, comment: "Tour task: resize split panes")
                : String(localized: "Drag the bottom edge of the panel to make it taller.", bundle: bundle, comment: "Tour task: resize the panel when there is no split")
        case .rename:
            return String(localized: "Double-click a tab and type a name.", bundle: bundle, comment: "Tour task: rename a tab")
        case .resources:
            return String(localized: "Rest the pointer on the small dial in a tab.", bundle: bundle, comment: "Tour task: the resource gauge at the right end of a tab")
        case .island:
            return context.island == .capsule
                ? String(localized: "Hide the panel, then click the capsule in the middle of the menu bar.", bundle: bundle, comment: "Tour task: on a screen without a notch")
                : String(localized: "Hide the panel, then click the island on the notch.", bundle: bundle, comment: "Tour task: on a screen with a notch")
        case .settings:
            return String(localized: "Press ⌘, or click the gear.", bundle: bundle, comment: "Tour task: how to open the settings")
        case .theme:
            return String(localized: "Choose any theme. The panel changes at once.", bundle: bundle, comment: "Tour task: shown while the settings are open")
        case .mascot:
            return String(localized: "Choose another mascot in the settings, or make it livelier.", bundle: bundle, comment: "Tour task, the last one: the mascot and its energy")
        }
    }

    /// Said when a task is done; a few kinds, so that it does not sound like a machine.
    public static func praise(_ task: TourTask) -> String {
        switch (TourTask.allCases.firstIndex(of: task) ?? 0) % 4 {
        case 0: String(localized: "Nice.", bundle: bundle, comment: "Tour: short praise after a task is done")
        case 1: String(localized: "That’s it.", bundle: bundle, comment: "Tour: short praise after a task is done")
        case 2: String(localized: "There you go.", bundle: bundle, comment: "Tour: short praise after a task is done")
        default: String(localized: "Well done.", bundle: bundle, comment: "Tour: short praise after a task is done")
        }
    }

    public static var farewellTitle: String { String(localized: "You’re all set", bundle: bundle, comment: "Title of the last tour note") }
    public static var farewellDetail: String {
        String(localized: "Zembil Tour in the menu bar brings this back whenever you like.", bundle: bundle, comment: "Last tour note; Zembil Tour is the menu item")
    }

    // MARK: VoiceOver

    public static func step(_ step: Int, of total: Int) -> String {
        String(localized: "Step \(step) of \(total)", bundle: bundle, comment: "VoiceOver: position in the tour")
    }

    public static func left(_ count: Int) -> String {
        String(localized: "\(count) tasks left", bundle: bundle, comment: "VoiceOver: how many tour tasks are not done yet")
    }

    public static func done(_ title: String) -> String {
        String(localized: "Done: \(title)", bundle: bundle, comment: "VoiceOver announcement when a tour task is done; %@ is the task title")
    }
}
