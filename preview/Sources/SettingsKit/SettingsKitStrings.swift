import AccountViewKit
import Foundation
import LocaleKit
import SmartKit
import SoundKit

/// Every word the settings surface shows. English source, translations in Resources/Localizable.xcstrings
/// (docs/v2/i18n.md). Names stay as they are: themes, fonts, mascots, keys, commands.
public enum SettingsKitStrings {
    /// Another language than the app's, for tests and pictures: one `<code>.lproj` folder (the module's own, or a pseudo
    /// language made from the English one) and the locale its numbers follow, which may differ from the words' language
    /// (English words with German numbers). Bound with `$language.withValue`. A plain language for every module at once
    /// is `LanguageScope.$code` (LocaleKit): the words follow it too when nothing is bound here.
    struct Language: Sendable {
        var folder: String
        var locale: Locale

        /// One of the languages compiled into this module ("en", "tr").
        static func shipped(_ code: String) -> Language? {
            Bundle.module.path(forResource: code, ofType: "lproj").map { Language(folder: $0, locale: Locale(identifier: code)) }
        }
    }

    /// nil: the language of a `LanguageScope`, or the one the app is shown in.
    @TaskLocal static var language: Language?

    /// Where the words come from: the language above, else `LanguageScope`'s, else `.module` as the app resolves it.
    static var bundle: Bundle { language.flatMap { Bundle(path: $0.folder) } ?? LanguageScope.bundle(.module) }
    /// The locale numbers and units follow: the shown language's way (`AppLocale.numbers`, the region only for what the
    /// language does not decide, such as the 24-hour clock), or the language's above.
    static var locale: Locale { language?.locale ?? AppLocale.numbers }

    // MARK: header and sections

    static var appearance: String { String(localized: "Appearance", bundle: bundle, locale: locale, comment: "Settings section tab in the header: themes, font, tab title. One short word; five tabs share a narrow bar.") }
    static var panel: String { String(localized: "Panel", bundle: bundle, locale: locale, comment: "Settings section tab in the header: the terminal panel's position, size and background. One short word; five tabs share a narrow bar.") }
    static var shortcuts: String { String(localized: "Shortcuts", bundle: bundle, locale: locale, comment: "Settings section tab in the header: the global key and the app's keyboard shortcuts. One short word; five tabs share a narrow bar.") }
    static var notch: String { String(localized: "Notch", bundle: bundle, locale: locale, comment: "Settings section tab in the header: what the island on the screen's notch shows. One short word; five tabs share a narrow bar.") }
    static var sidebarSections: String {
        String(localized: "Sections", bundle: bundle, locale: locale, comment: "VoiceOver name of the settings window's sidebar: the list of its sections.")
    }

    // MARK: Appearance

    static var theme: String { String(localized: "Theme", bundle: bundle, locale: locale, comment: "VoiceOver name of the gallery of colour themes; also the setting's name in a settings file's preview.") }
    static var darkThemes: String { String(localized: "Dark", bundle: bundle, locale: locale, comment: "Caption over the dark colour themes in the gallery, beside a moon symbol.") }
    static var lightThemes: String { String(localized: "Light", bundle: bundle, locale: locale, comment: "Caption over the light colour themes in the gallery, beside a sun symbol.") }
    static var moreThemes: String { String(localized: "More Themes", bundle: bundle, locale: locale, comment: "Small button beside the theme gallery's caption that shows every theme. Keep short.") }
    static var fewerThemes: String { String(localized: "Fewer Themes", bundle: bundle, locale: locale, comment: "Small button beside the theme gallery's caption that shows the first themes only again. Keep short.") }
    static var text: String { String(localized: "Text", bundle: bundle, locale: locale, comment: "Caption in Appearance over the font picker and the font size and line spacing sliders.") }
    static var font: String { String(localized: "Font", bundle: bundle, locale: locale, comment: "VoiceOver name of the font picker; also the setting's name in a settings file's preview (the font family).") }
    static var fontSize: String { String(localized: "Size", bundle: bundle, locale: locale, comment: "Slider label under the font picker: the font size in points. Short; slider labels share a narrow column.") }
    static var lineSpacing: String { String(localized: "Line spacing", bundle: bundle, locale: locale, comment: "Slider label in Appearance: the row height as a multiple of the font size; also the setting's name in a settings file's preview. Short; labels share a narrow column.") }
    static var tabTitle: String { String(localized: "Tab title", bundle: bundle, locale: locale, comment: "Caption over the choice of what a terminal tab shows as its title; also its VoiceOver name and the setting's name in a settings file's preview.") }

    /// Letters beside "Aa" on each font card: what shows whether a font suits the language.
    static var fontSample: String { String(localized: "Qgy", bundle: bundle, locale: locale, comment: "Sample letters on a font card in the font picker, beside a large Aa. Use 2 or 3 letters typical of your language (Turkish uses ğış) to show whether a font has them; not a word.") }

    // MARK: Panel

    static var positionAndSize: String { String(localized: "Position and size", bundle: bundle, locale: locale, comment: "Caption over the miniature screen in Panel, where the panel can be moved and resized.") }
    static var position: String { String(localized: "Position", bundle: bundle, locale: locale, comment: "VoiceOver name of the choice of where the panel opens (top, middle, full screen); also the setting's name in a settings file's preview.") }
    static var panelPlaceAndSize: String { String(localized: "Panel position and size", bundle: bundle, locale: locale, comment: "VoiceOver name of the miniature screen whose panel can be dragged and resized.") }
    static var width: String { String(localized: "Width", bundle: bundle, locale: locale, comment: "Slider label in Panel: the panel's width. Short; slider labels share a narrow column.") }
    static var height: String { String(localized: "Height", bundle: bundle, locale: locale, comment: "Slider label in Panel: the panel's height. Short; slider labels share a narrow column.") }
    static var corners: String { String(localized: "Corners", bundle: bundle, locale: locale, comment: "Slider label in Panel: how round the panel's corners are; also the setting's name in a settings file's preview. Short; labels share a narrow column.") }
    static var background: String { String(localized: "Background", bundle: bundle, locale: locale, comment: "Caption over the three kinds of panel background (glass, blurred, opaque); also their VoiceOver name and the setting's name in a settings file's preview.") }
    static var opacity: String { String(localized: "Opacity", bundle: bundle, locale: locale, comment: "Slider label in Panel: how much of the theme's background covers the glass; also the setting's name in a settings file's preview. Short; labels share a narrow column.") }
    static var textContrast: String { String(localized: "Text contrast", bundle: bundle, locale: locale, comment: "Label in Panel beside the contrast ratio of the text over the desktop, such as 4.5:1.") }

    static func lowContrast(_ ratio: String) -> String {
        String(localized: "\(ratio), low", bundle: bundle, locale: locale, comment: "VoiceOver value of the text contrast when it is too low; %@ is the ratio, such as 2.8:1.")
    }

    /// "4.5:1".
    static func contrastRatio(_ value: String) -> String {
        String(localized: "\(value):1", bundle: bundle, locale: locale, comment: "A contrast ratio as written in your language; %@ is a number such as 4.5. English writes 4.5:1.")
    }

    /// "120 columns × 40 rows", from two plurals.
    static func grid(columns: Int, rows: Int) -> String {
        let across = String(localized: "\(columns) columns", bundle: bundle, locale: locale, comment: "How many characters fit across the terminal panel; part of \"120 columns × 40 rows\".")
        let down = String(localized: "\(rows) rows", bundle: bundle, locale: locale, comment: "How many lines fit in the terminal panel; part of \"120 columns × 40 rows\".")
        return String(localized: "\(across) × \(down)", bundle: bundle, locale: locale, comment: "Beside the Position and size caption: the panel's columns (first) and rows (second), both already counted, as in \"120 columns × 40 rows\".")
    }

    /// VoiceOver: "Top, width 100%, height 66%".
    static func panelSpoken(_ position: String, width: String, height: String) -> String {
        String(localized: "\(position), width \(width), height \(height)", bundle: bundle, locale: locale,
               comment: "VoiceOver value of the miniature screen: the panel's position (such as Top), then its width and height as percentages of the screen.")
    }

    // MARK: Shortcuts

    static var showAndHide: String { String(localized: "Show and hide the panel", bundle: bundle, locale: locale, comment: "Caption over the global key that shows and hides the terminal panel.") }
    static var cancel: String { String(localized: "Cancel", bundle: bundle, locale: locale, comment: "Button: stop recording a new global key; also on the card that shows what a settings file would change. Keep short.") }
    static func use(_ key: String) -> String {
        String(localized: "Use \(key)", bundle: bundle, locale: locale, comment: "Button that sets the global key to the key named: back to the default (F1), or to F2 when another app holds the key. %@ is the key cap. Keep short.")
    }
    static var globalKey: String { String(localized: "Shortcut that shows and hides the panel", bundle: bundle, locale: locale, comment: "VoiceOver name of the big key that records the global shortcut.") }
    static var pressNewShortcut: String { String(localized: "Press the new shortcut", bundle: bundle, locale: locale, comment: "Under the big key while it waits for the new global shortcut; also read by VoiceOver.") }
    static var pressWithFn: String { String(localized: "On this Mac, press it with fn", bundle: bundle, locale: locale, comment: "Under the big key when the global key is F1–F12 and this Mac needs the fn key for them.") }
    static var clickToChange: String { String(localized: "Click to change", bundle: bundle, locale: locale, comment: "Under the big key showing the global shortcut.") }
    static var inTheApp: String { String(localized: "In the app", bundle: bundle, locale: locale, comment: "Caption over the list of the app's own keyboard shortcuts in Shortcuts.") }

    static var newTab: String { String(localized: "New Tab", bundle: bundle, locale: locale, comment: "Shortcut list in settings: the command that opens a new tab, as in the menu.") }
    static var closeTab: String { String(localized: "Close Tab", bundle: bundle, locale: locale, comment: "Shortcut list in settings: the command that closes the tab, as in the menu.") }
    static var goToTab: String { String(localized: "Go to Tab", bundle: bundle, locale: locale, comment: "Shortcut list in settings: ⌘1 – ⌘9 go to that tab.") }
    static var nextPreviousTab: String { String(localized: "Next or Previous Tab", bundle: bundle, locale: locale, comment: "Shortcut list in settings: two shortcuts, to the next tab and to the previous one.") }
    static var splitRightDown: String { String(localized: "Split Right or Down", bundle: bundle, locale: locale, comment: "Shortcut list in settings: two shortcuts, split the view side by side or one above the other.") }
    static var movePanes: String { String(localized: "Move Between Panes", bundle: bundle, locale: locale, comment: "Shortcut list in settings: move the focus to the next split pane.") }
    static var settings: String { String(localized: "Settings", bundle: bundle, locale: locale, comment: "Shortcut list in settings: the command that opens the settings, as in the menu.") }

    // MARK: Notch

    static var previewedState: String { String(localized: "Previewed state", bundle: bundle, locale: locale, comment: "VoiceOver name of the choice of which state the notch preview shows.") }
    static var mascot: String { String(localized: "Mascot", bundle: bundle, locale: locale, comment: "Caption over the mascot characters in Notch; also their VoiceOver name and the setting's name in a settings file's preview.") }
    static var noMascot: String { String(localized: "None", bundle: bundle, locale: locale, comment: "Under the last card of the mascot picker: no mascot. Keep short.") }
    static var place: String { String(localized: "Place", bundle: bundle, locale: locale, comment: "Row label in Notch: whether the mascot hangs below the notch or sits beside it. Short; row labels share a narrow column.") }
    static var mascotPlace: String { String(localized: "Mascot’s place at the notch", bundle: bundle, locale: locale, comment: "VoiceOver name of the choice between below the notch and beside it.") }
    static var motion: String { String(localized: "Motion", bundle: bundle, locale: locale, comment: "Row label in Notch: how lively the mascot is (calm, normal, playful). Short; row labels share a narrow column.") }
    static var mascotMotion: String { String(localized: "Mascot’s motion", bundle: bundle, locale: locale, comment: "VoiceOver name of the slider for how lively the mascot is.") }
    static var showStatusWhileHidden: String { String(localized: "Show status while the panel is hidden", bundle: bundle, locale: locale, comment: "Switch in Notch: the notch shows what the tabs are doing while the panel is away.") }
    static var detailsOnHover: String { String(localized: "Show details on hover", bundle: bundle, locale: locale, comment: "Switch in Notch: resting the pointer on the notch opens its details.") }
    static var menuBarWithoutNotch: String { String(localized: "Show in the menu bar without a notch", bundle: bundle, locale: locale, comment: "Switch in Notch: on a display without a notch a small capsule in the menu bar shows the status instead.") }
    static var minimumTime: String { String(localized: "Minimum time", bundle: bundle, locale: locale, comment: "Slider label in Notch: commands shorter than this never show in the notch; also the setting's name in a settings file's preview. Short; labels share a narrow column.") }
    static var staysOpen: String { String(localized: "Stays open", bundle: bundle, locale: locale, comment: "Slider label in Notch: how long a finished command's card stays open; also the setting's name in a settings file's preview. Short; labels share a narrow column.") }
    static var off: String { String(localized: "Off", bundle: bundle, locale: locale, comment: "Value of a slider or a switch that is off; also the card time at zero. Keep short.") }
    static var on: String { String(localized: "On", bundle: bundle, locale: locale, comment: "Value of a switch that is on, in the preview of a settings file. Keep short.") }

    static func seconds(_ value: String) -> String {
        String(localized: "\(value) sec", bundle: bundle, locale: locale, comment: "A slider's value in seconds; %@ is the number. Keep it short: the value sits in a small box.")
    }

    static func points(_ value: String) -> String {
        String(localized: "\(value) pt", bundle: bundle, locale: locale, comment: "A size in typographic points, as for fonts and the panel; %@ is the number.")
    }

    static var notchPreview: String { String(localized: "Notch preview", bundle: bundle, locale: locale, comment: "VoiceOver name of the picture of the notch at the top of Notch settings.") }

    // The states of the notch preview.
    static var idle: String { String(localized: "Idle", bundle: bundle, locale: locale, comment: "Notch preview state: nothing runs. One of five short choices in a row.") }
    static var running: String { String(localized: "Running", bundle: bundle, locale: locale, comment: "Notch preview state: a command runs. One of five short choices in a row.") }
    static var waiting: String { String(localized: "Waiting", bundle: bundle, locale: locale, comment: "Notch preview state: an agent waits for the user's approval. One of five short choices in a row.") }
    static var done: String { String(localized: "Done", bundle: bundle, locale: locale, comment: "Notch preview state: a command has finished well. One of five short choices in a row.") }
    static var failed: String { String(localized: "Failed", bundle: bundle, locale: locale, comment: "Notch preview state: a command has failed. One of five short choices in a row.") }

    // The cards of the notch preview: made-up examples of what the notch shows.
    static var agentWaiting: String { String(localized: "Agent needs approval", bundle: bundle, locale: locale, comment: "Example card in the notch preview: a coding agent waits for the user to approve a step.") }
    static var open: String { String(localized: "Open", bundle: bundle, locale: locale, comment: "Small button on the example card in the notch preview: go to the waiting tab. Keep very short.") }
    static func testsFailed(_ count: Int) -> String {
        String(localized: "\(count) tests failed", bundle: bundle, locale: locale, comment: "Example card in the notch preview: a test run has finished with failures.")
    }
    static var testsPassed: String { String(localized: "Tests passed", bundle: bundle, locale: locale, comment: "Example card in the notch preview: a test run has finished well.") }
    static func exitCode(_ command: String, _ code: Int) -> String {
        String(localized: "\(command) · exit \(code)", bundle: bundle, locale: locale, comment: "Under an example card in the notch preview: the command (%@, such as pnpm test) and its exit status.")
    }

    // MARK: choices

    static var glass: String { String(localized: "Glass", bundle: bundle, locale: locale, comment: "Panel background choice: clear glass. Under a small picture; keep short.") }
    static var blurred: String { String(localized: "Blurred", bundle: bundle, locale: locale, comment: "Panel background choice: the desktop shows through, blurred. Under a small picture; keep short.") }
    static var opaque: String { String(localized: "Opaque", bundle: bundle, locale: locale, comment: "Panel background choice: the theme's colour, nothing shows through. Under a small picture; keep short.") }
    static var calm: String { String(localized: "Calm", bundle: bundle, locale: locale, comment: "How lively the mascot is: the least. Shown beside a slider; keep short.") }
    static var normal: String { String(localized: "Normal", bundle: bundle, locale: locale, comment: "How lively the mascot is: the default. Shown beside a slider; keep short.") }
    static var playful: String { String(localized: "Playful", bundle: bundle, locale: locale, comment: "How lively the mascot is: the most. Shown beside a slider; keep short.") }
    static var below: String { String(localized: "Below", bundle: bundle, locale: locale, comment: "Mascot place: hanging below the notch. One of two short choices.") }
    static var beside: String { String(localized: "Beside", bundle: bundle, locale: locale, comment: "Mascot place: sitting beside the notch. One of two short choices.") }
    static var automatic: String { String(localized: "Automatic", bundle: bundle, locale: locale, comment: "Tab title choice: the program while one runs, the folder otherwise. One of four short choices in a row.") }
    static var folder: String { String(localized: "Folder", bundle: bundle, locale: locale, comment: "Tab title choice: the folder's name. One of four short choices in a row.") }
    static var path: String { String(localized: "Path", bundle: bundle, locale: locale, comment: "Tab title choice: the folder's path. One of four short choices in a row.") }
    static var program: String { String(localized: "Program", bundle: bundle, locale: locale, comment: "Tab title choice: the running program and the folder. One of four short choices in a row.") }

    // MARK: made-up examples

    /// A folder name in the examples: the tab title, the notch card, the small terminals.
    static var sampleFolder: String { String(localized: "catalog", bundle: bundle, locale: locale, comment: "Made-up folder name in the settings' examples (a tab title, the notch preview). Lowercase, one short word.") }
    static var sampleTopic: String { String(localized: "Fix login form", bundle: bundle, locale: locale, comment: "Made-up topic of an AI agent's session in the tab title example, as such a program would write it: a short task. At most about 26 letters.") }
    static var samplePath: String { String(localized: "~/work/catalog", bundle: bundle, locale: locale, comment: "Made-up folder path in the tab title example; ends in the same folder name as the one above.") }
    /// Two parts of one line, as Zembil writes them side by side: "claude · catalog", "pnpm test · 1 min 42 sec".
    static func dotted(_ first: String, _ second: String) -> String {
        String(localized: "\(first) · \(second)", bundle: bundle, locale: locale,
               comment: "Two parts of one line in the settings' examples: a program and its folder in the tab title example (claude · catalog), or a command and how long it ran in the notch preview (pnpm test · 1 min 42 sec).")
    }
    static var sampleOld: String { String(localized: "- old = \"a\"", bundle: bundle, locale: locale, comment: "A removed line of code in the tiny terminal on each theme card. Keep the - and the quotes; tiny text.") }
    static var sampleNew: String { String(localized: "+ new = \"ab\"", bundle: bundle, locale: locale, comment: "An added line of code in the tiny terminal on each theme card. Keep the + and the quotes; you may use letters of your language in the value (Turkish: ağ). Tiny text.") }
    static var samplePassed: String { String(localized: "passed", bundle: bundle, locale: locale, comment: "In the tiny terminal on each theme card, after a count of tests: they passed. One word, lowercase, as a test tool prints it.") }
    static var sampleScript: String { String(localized: "setup.sh", bundle: bundle, locale: locale, comment: "Made-up script file name in the small terminal of the panel background pictures. Keep .sh.") }

    // MARK: Panel: leaving with the keyboard

    static var whenYouSwitchApps: String {
        String(localized: "When you switch to another app", bundle: bundle, locale: locale,
               comment: "Caption in Settings → Panel, over one row of three answers: what the terminal panel does when another app gets the keyboard (a click in its window, ⌘-Tab, the Dock). The answers are “Stay open”, “Leave an edge” and “Hide”. Sentence case, no colon.")
    }
    static var stayOpen: String {
        String(localized: "Stay open", bundle: bundle, locale: locale,
               comment: "One of three short answers in one row in Settings → Panel, under “When you switch to another app”: the terminal panel stays where it is.")
    }
    static var leaveAnEdge: String {
        String(localized: "Leave an edge", bundle: bundle, locale: locale,
               comment: "One of three short answers in one row in Settings → Panel, under “When you switch to another app”: the terminal panel slides away to the side and a narrow strip of it, its edge, stays in sight at the side of the screen.")
    }
    static var hideOnSwitch: String {
        String(localized: "Hide", bundle: bundle, locale: locale,
               comment: "One of three short answers in one row in Settings → Panel, under “When you switch to another app”: the terminal panel goes and leaves nothing on screen.")
    }
    static func bringsItBack(_ key: String) -> String {
        String(localized: "\(key) brings it back", bundle: bundle, locale: locale,
               comment: "At the right end of the caption line “When you switch to another app” in Settings → Panel, in smaller, paler type. %@ is the user's shortcut that shows and hides the terminal panel, such as F1 or ⌥Space. “It” is the panel. Short, no full stop.")
    }
    static var hideOnFocusLoss: String {
        String(localized: "Hide when you switch to another app", bundle: bundle, locale: locale,
               comment: "A setting's name in a settings file's preview (on or off): the terminal panel goes by itself when another app gets the keyboard (a click in its window, ⌘-Tab, the Dock). Sentence case, short.")
    }
    static var edgeOnFocusLoss: String {
        String(localized: "Leave an edge on screen", bundle: bundle, locale: locale,
               comment: "A setting's name in a settings file's preview (on or off): when the terminal panel hides because the user switched to another app, a narrow strip of it stays in sight at the side of the screen. Sentence case, short.")
    }

    // MARK: General: open at login

    static var openAtLogin: String { String(localized: "Open at login", bundle: bundle, locale: locale, comment: "Switch in Settings → General: Zembil starts by itself when the user logs in to the Mac. Use macOS’s own words for its Dock menu item Options → Open at Login, in sentence case.") }
    static var openAtLoginHelp: String { String(localized: "Zembil starts in the menu bar when you log in to this Mac.", bundle: bundle, locale: locale, comment: "VoiceOver help of the Open at login switch in Settings → General: what turning it on does. Zembil has no window; it lives in the menu bar.") }
    /// Also the box in the quit alert, which is the same setting.
    public static var restoreTabs: String {
        String(localized: "Bring back tabs when Zembil opens", bundle: bundle, locale: locale,
               comment: "Switch in Settings → General: at the next launch Zembil opens the tabs it had when it quit, with their splits. Sentence case, like “Open at login” beside it.")
    }
    static var restoreTabsDetail: String {
        String(localized: "Tabs, splits, folders, names and what the panes showed come back. Running commands don’t.", bundle: bundle, locale: locale,
               comment: "Line under the switch “Bring back tabs when Zembil opens” in Settings → General: what comes back (the tabs, their split panes, each pane's folder, the names the user gave, and the text the panes showed) and what does not (commands that were running are not started again). Two short sentences.")
    }
    static var loginItemNeedsApproval: String { String(localized: "Waiting for your approval in System Settings.", bundle: bundle, locale: locale, comment: "Line under the Open at login switch: Zembil is registered as a login item, but the user still has to allow it in System Settings (use macOS’s own name of System Settings). One short line.") }
    static var openLoginItems: String { String(localized: "Open Login Items…", bundle: bundle, locale: locale, comment: "Button under the Open at login switch while it waits for approval: opens System Settings → General → Login Items. Use macOS’s own name of the Login Items pane; keep the ellipsis (it opens another window).") }
    static var loginItemNotAdded: String { String(localized: "Couldn’t add Zembil to Login Items.", bundle: bundle, locale: locale, comment: "Line under the Open at login switch when macOS refused to add Zembil as a login item. Login Items: macOS’s own name of the pane in System Settings. One short line.") }
    static var loginItemNotRemoved: String { String(localized: "Couldn’t remove Zembil from Login Items.", bundle: bundle, locale: locale, comment: "Line under the Open at login switch when macOS refused to remove Zembil from the login items. Login Items: macOS’s own name of the pane in System Settings. One short line.") }

    // MARK: VoiceOver of the controls

    static func typeValue(_ title: String) -> String {
        String(localized: "\(title), type a value", bundle: bundle, locale: locale, comment: "VoiceOver name of the number box beside a slider; %@ is the slider's label, such as Width.")
    }

    // MARK: the foot: settings files

    static var dropSettingsFile: String { String(localized: "Drop the settings file", bundle: bundle, locale: locale, comment: "At the foot of the settings while a file is dragged over them.") }
    static var export: String { String(localized: "Export", bundle: bundle, locale: locale, comment: "Button at the foot of the settings: save every setting to a file. Keep short; four buttons share the row.") }
    static var `import`: String { String(localized: "Import", bundle: bundle, locale: locale, comment: "Button at the foot of the settings: read settings from a file. Keep short; four buttons share the row.") }
    static var about: String { String(localized: "About", bundle: bundle, locale: locale, comment: "Button at the foot of the settings: opens the About Zembil page. Keep short; four buttons share the row.") }
    static var tour: String { String(localized: "Tour", bundle: bundle, locale: locale, comment: "Button at the foot of the settings: starts the guided introduction to Zembil again. Keep short; four buttons share the row.") }
    static var apply: String { String(localized: "Apply", bundle: bundle, locale: locale, comment: "Button on the card that shows what a settings file would change. Keep short.") }
    static var undo: String { String(localized: "Undo", bundle: bundle, locale: locale, comment: "Button on the card after a settings file was applied: put the earlier settings back. Keep short.") }
    static var nothingChanged: String { String(localized: "No settings changed.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings after applying a file, or undoing it, changed nothing.") }
    static func applied(_ count: Int) -> String {
        String(localized: "\(count) settings applied.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings after a settings file was applied.")
    }
    static var saved: String { String(localized: "Settings saved.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings after they were exported to a file.") }
    static var notWritten: String { String(localized: "Couldn’t write the file.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings when exporting failed.") }
    static func changeSpoken(_ title: String, _ from: String, _ to: String) -> String {
        String(localized: "\(title): \(from), new value \(to)", bundle: bundle, locale: locale,
               comment: "VoiceOver for one line of a settings file's preview: the setting's name, its value now, and the file's value.")
    }
    static func moreChanges(_ count: Int) -> String {
        String(localized: "and \(count) more settings", bundle: bundle, locale: locale, comment: "Last line of a settings file's preview, under the first few changes.")
    }
    static var changesNothing: String { String(localized: "This file doesn’t change any settings.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings after reading a file whose values are the same as now.") }
    static var restored: String { String(localized: "The earlier settings are back.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings after Undo.") }
    static func keyNotTaken(_ key: String, kept: String) -> String {
        String(localized: "Couldn’t get \(key) on this Mac; the shortcut is still \(kept).", bundle: bundle, locale: locale,
               comment: "Note after applying a settings file: the system or another app holds the file's global key (first %@); the current one (second) stays.")
    }
    static func keyNotRestored(_ key: String, kept: String) -> String {
        String(localized: "Couldn’t take \(key) back; the shortcut is still \(kept).", bundle: bundle, locale: locale,
               comment: "Note after Undo: the earlier global key (first %@) can no longer be had; the current one (second) stays.")
    }

    /// "Zembil Settings 2026-12-18.json"; the date stays in digits.
    static func fileName(_ date: String) -> String {
        String(localized: "Zembil Settings \(date).json", bundle: bundle, locale: locale, comment: "Suggested name of an exported settings file; %@ is the date as 2026-12-18. Keep .json.")
    }

    // Reading a settings file.
    static func tooLarge(_ size: String) -> String {
        String(localized: "The file is larger than \(size), so it can’t be a Zembil settings file.", bundle: bundle, locale: locale,
               comment: "Card at the foot of the settings: a file chosen for import is too large; %@ is the limit, such as 1 MB.")
    }
    static var notOurs: String { String(localized: "This isn’t a Zembil settings file.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings: the file chosen for import is something else.") }
    static func damaged(_ what: String) -> String {
        String(localized: "The file is damaged: couldn’t read \(what).", bundle: bundle, locale: locale,
               comment: "Card at the foot of the settings: a value in the file is not what it should be; %@ is the setting's name from the preview list in lower case (or “format information”).")
    }
    static var formatInformation: String { String(localized: "format information", bundle: bundle, locale: locale, comment: "Part of “The file is damaged: couldn’t read format information.”: the file's format name and version. Lower case.") }
    static var unreadable: String { String(localized: "Couldn’t open the file.", bundle: bundle, locale: locale, comment: "Card at the foot of the settings: the file chosen for import cannot be read.") }
    static var newerVersion: String { String(localized: "The file is from a newer version of Zembil; the settings this version knows were read.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview.") }
    static func skipped(_ count: Int) -> String {
        String(localized: "Skipped \(count) unknown settings.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview: settings this version does not know.")
    }
    static func themeMissing(_ name: String) -> String {
        String(localized: "There’s no theme “\(name)” in this version; the theme stays the same.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview; %@ is the theme's name from the file.")
    }
    static func fontMissing(_ name: String) -> String {
        String(localized: "The font “\(name)” isn’t installed on this Mac; the font stays the same.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview; %@ is the font family from the file.")
    }
    static func mascotMissing(_ name: String) -> String {
        String(localized: "There’s no mascot “\(name)” in this version; the mascot stays the same.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview; %@ is the mascot's id from the file.")
    }
    static func choiceMissing(_ title: String, _ value: String) -> String {
        String(localized: "“\(value)” isn’t a choice for \(title) in this version; it stays the same.", bundle: bundle, locale: locale,
               comment: "Note in a settings file's preview: first %@ the value from the file, second the setting's name, such as Tab title.")
    }
    static var keyInvalid: String { String(localized: "The shortcut in the file isn’t valid; the shortcut stays the same.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview.") }
    static func keyNeedsModifier(_ key: String) -> String {
        String(localized: "The shortcut \(key) in the file can’t be used on its own; the shortcut stays the same.", bundle: bundle, locale: locale,
               comment: "Note in a settings file's preview; %@ is a key without ⌘, ⌥, ⌃ or ⇧, such as A.")
    }

    // The settings' names in a file's preview ("Theme  Wombat → Nord"), where the surface has no name of its own.
    static var fileFontSize: String { String(localized: "Font size", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview. Short; names stand in a column.") }
    static var filePanelSize: String { String(localized: "Panel size", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: the panel's width and height for each position. Short; names stand in a column.") }
    static var fileShortcut: String { String(localized: "Shortcut", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: the global key that shows and hides the panel. Short; names stand in a column.") }
    static var fileMascotPlace: String { String(localized: "Mascot place", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: below the notch or beside it. Short; names stand in a column.") }
    static var fileMascotMotion: String { String(localized: "Mascot motion", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: how lively the mascot is. Short; names stand in a column.") }
    static var fileNotchStatus: String { String(localized: "Status in the notch", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: the notch shows what the tabs do while the panel is hidden. Short; names stand in a column.") }
    static var fileHoverDetails: String { String(localized: "Details on hover", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: resting the pointer on the notch opens its details. Short; names stand in a column.") }
    static var fileCapsule: String { String(localized: "Capsule without a notch", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: the menu bar capsule on screens without a notch. Short; names stand in a column.") }
    static var fileAgentsTab: String { String(localized: "Agents tab", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: which tab the agents dashboard opens on (Summary, or one agent's own). Short; names stand in a column.") }
    static var agentsSummary: String { String(localized: "Summary", bundle: bundle, locale: locale, comment: "A value of 'Agents tab' in a settings file's preview: the dashboard's first tab, every agent together") }

    // MARK: Sounds (feat/v2-sounds)

    /// The settings window's sidebar (feat/v2-settings-window): smart paths and links as a section of their own. Shorter
    /// than SmartKit's switch, "Smart paths and links", which takes two lines there in most languages.
    static var smartLinks: String {
        String(localized: "Smart links", bundle: bundle, locale: locale,
               comment: "Settings window: the sidebar's name of the section with smart paths and links (⌘-click a path or a link). Short: the sidebar is narrow and the name has one line.")
    }

    static var sounds: String { String(localized: "Sounds", bundle: bundle, locale: locale, comment: "Row in Notch (and a small capsule on its picture) that opens the sounds page: short sounds Zembil plays for the notch's news. One word.") }
    static var playSounds: String { String(localized: "Play sounds", bundle: bundle, locale: locale, comment: "Main switch on the sounds page; also the setting's name in a settings file's preview.") }
    static var playSoundsDetail: String {
        String(localized: "A short sound when the notch has news from a tab you aren’t looking at.", bundle: bundle, locale: locale, comment: "Line under the Play sounds switch: when Zembil plays a sound.")
    }
    static var volume: String { String(localized: "Volume", bundle: bundle, locale: locale, comment: "Slider label on the sounds page: how loud Zembil's sounds are, part of the Mac's own volume. Short; slider labels share a narrow column.") }
    static var events: String { String(localized: "Events", bundle: bundle, locale: locale, comment: "Caption on the sounds page over the list of moments that can play a sound, each with its own sound.") }
    static var defaultSounds: String {
        String(localized: "Default Sounds", bundle: bundle, locale: locale, comment: "Button at the end of the sounds page: every event's sound, its switch, the volume and “Also when I’m looking” back as they came (the main switch stays). Keep short.")
    }
    static var alsoWhenLooking: String { String(localized: "Also when I’m looking", bundle: bundle, locale: locale, comment: "Switch on the sounds page: play a sound for the tab the user is looking at too (off by default); also the setting's name in a settings file's preview.") }
    static var alsoWhenLookingDetail: String {
        String(localized: "Also for the tab in front of you.", bundle: bundle, locale: locale, comment: "Line under the Also when I’m looking switch.")
    }
    static var noSound: String { String(localized: "No sound", bundle: bundle, locale: locale, comment: "First choice in a sound list: the event plays nothing. Also shown on the sound chip. Short.") }
    static var yourSounds: String { String(localized: "Your sounds", bundle: bundle, locale: locale, comment: "Small caption in a sound list over the user's own sounds (from ~/Library/Sounds).") }
    static var notOnThisMac: String { String(localized: "Not on this Mac", bundle: bundle, locale: locale, comment: "Quiet note on the right of a sound in the list that this Mac doesn't have (it came from a settings file). Short.") }
    static func playSound(_ name: String) -> String {
        String(localized: "Play \(name)", bundle: bundle, locale: locale, comment: "VoiceOver name of the small play button beside a sound chip; %@ is the sound's name, such as Glass. Plays it once.")
    }
    static func soundFor(_ event: String) -> String {
        String(localized: "Sound for \(event)", bundle: bundle, locale: locale, comment: "VoiceOver name of a sound chip (it opens the list of sounds); %@ is the event's name, such as Waiting for you.")
    }
    static func soundMissing(_ name: String) -> String {
        String(localized: "The sound “\(name)” isn’t on this Mac; the sound stays the same.", bundle: bundle, locale: locale, comment: "Note in a settings file's preview; %@ is a sound's name from the file.")
    }
    static var fileSoundVolume: String { String(localized: "Sound volume", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: how loud Zembil's sounds are. Short; names stand in a column.") }
    static func fileSound(_ event: String) -> String {
        String(localized: "Sound: \(event)", bundle: bundle, locale: locale, comment: "Setting's name in a settings file's preview: one event's sound; %@ is the event's name, such as Waiting for you. Short; names stand in a column.")
    }

    /// Each event's name on the sounds page, with one short line of when it plays.
    static func name(of event: SoundEvent) -> String {
        switch event {
        case .needsYou: String(localized: "Waiting for you", bundle: bundle, locale: locale, comment: "Event on the sounds page: an agent asks for approval or an answer. Short; beside it stand a sound chip and a switch.")
        case .agentFinished: String(localized: "Agent finished", bundle: bundle, locale: locale, comment: "Event on the sounds page: an agent (Claude Code, Codex …) ended its turn. Short; beside it stand a sound chip and a switch.")
        case .commandFinished: String(localized: "Long command finished", bundle: bundle, locale: locale, comment: "Event on the sounds page: a command that ran a while ended well. Short; beside it stand a sound chip and a switch.")
        case .commandFailed: String(localized: "Error", bundle: bundle, locale: locale, comment: "Event on the sounds page: a command ended with an error, or an agent ran into one. Short; beside it stand a sound chip and a switch.")
        case .bell: String(localized: "Terminal bell", bundle: bundle, locale: locale, comment: "Event on the sounds page: a program rang the terminal's bell (BEL). Short; beside it stand a sound chip and a switch.")
        case .accountSwitched: String(localized: "Account switched", bundle: bundle, locale: locale, comment: "Event on the sounds page, only while Claude accounts are on: Zembil switched to another Claude account by itself. Short.")
        case .updateReady: String(localized: "Zembil update", bundle: bundle, locale: locale, comment: "Event on the sounds page: the notch shows that a new version of Zembil is available or ready to install. Short; beside it stand a sound chip and a switch.")
        }
    }

    /// `minimum`: the notch's minimum time, written out ("10 sec"); nil when it is zero.
    static func line(of event: SoundEvent, minimum: String?) -> String {
        switch event {
        case .needsYou: String(localized: "An agent asks for approval or an answer", bundle: bundle, locale: locale, comment: "Line under Waiting for you on the sounds page. Short.")
        case .agentFinished: String(localized: "An agent ends its turn", bundle: bundle, locale: locale, comment: "Line under Agent finished on the sounds page: Claude Code or another agent finished what it was doing and gives the word back. Short.")
        case .commandFinished:
            if let minimum {
                String(localized: "Ran \(minimum) or longer", bundle: bundle, locale: locale, comment: "Line under Long command finished on the sounds page; %@ is the notch's minimum time, such as 10 sec. Short.")
            } else {
                String(localized: "Any command that ends", bundle: bundle, locale: locale, comment: "Line under Long command finished on the sounds page when the notch's minimum time is zero. Short.")
            }
        case .commandFailed:
            // A command that ends sooner than the notch's minimum is no news, failed or not (`TabActivity`).
            if minimum != nil {
                String(localized: "A long command or an agent ends with an error", bundle: bundle, locale: locale,
                       comment: "Line under Error on the sounds page: a command that ran at least the notch's minimum time (as for Long command finished), or an agent, ended with an error. Short.")
            } else {
                String(localized: "A command or an agent ends with an error", bundle: bundle, locale: locale, comment: "Line under Error on the sounds page when the notch's minimum time is zero. Short.")
            }
        case .bell: String(localized: "A program rings the bell or sends a notice", bundle: bundle, locale: locale, comment: "Line under Terminal bell on the sounds page; a notice is an OSC 9 or 777 message. Short.")
        case .accountSwitched: String(localized: "Claude accounts switched by themselves", bundle: bundle, locale: locale, comment: "Line under Account switched on the sounds page: auto-switch moved to another account. Short.")
        case .updateReady: String(localized: "A new version is available or ready to install", bundle: bundle, locale: locale, comment: "Line under Zembil update on the sounds page. Short.")
        }
    }

    /// A setting's name in a file's preview and in the sentences about it.
    static func title(of setting: SettingsChange.Setting) -> String {
        switch setting {
        case .theme: theme
        case .fontFamily: font
        case .fontSize: fileFontSize
        case .lineHeight: lineSpacing
        case .tabTitle: tabTitle
        case .backdrop: background
        case .opacity: opacity
        case .position: position
        case .size: filePanelSize
        case .cornerRadius: corners
        case .hotKey: fileShortcut
        case .mascot: mascot
        case .mascotPlace: fileMascotPlace
        case .mascotEnergy: fileMascotMotion
        case .notchStatus: fileNotchStatus
        case .notchHoverDetails: fileHoverDetails
        case .notchMinimumSeconds: minimumTime
        case .notchCardSeconds: staysOpen
        case .capsuleWithoutNotch: fileCapsule
        // The rows other modules add to Genel keep their own titles (their catalogs).
        case .claudeAccounts: AccountStrings.settingsTitle
        case .accountsMenuBar: AccountStrings.menuBarTitle
        case .accountsMenuBarShows: AccountStrings.menuBarShows
        case .accountsMenuBarName: AccountStrings.showAccountName
        case .accountsFiveHourLine: AccountStrings.fiveHourLineTitle
        case .accountsWeeklyLine: AccountStrings.weeklyLineTitle
        case .accountsStrategy: AccountStrings.strategyTitle
        case .accountsReturnToPriority: AccountStrings.returnTitle
        case .accountsMinimumGain: AccountStrings.gainTitle
        case .accountsPauseMinutes: AccountStrings.pauseTitle
        case .accountsStaleMinutes: AccountStrings.staleTitle
        case .smartLinks: SmartKitStrings.settingTitle
        case .smartEditor: SmartKitStrings.editorTitle
        case .smartHints: SmartKitStrings.hintsTitle
        case .smartFolderAction: SmartKitStrings.folderActionTitle
        case .agentsTab: fileAgentsTab
        case .sounds: playSounds
        case .soundVolume: fileSoundVolume
        case .soundsWhenLooking: alsoWhenLooking
        case .soundNeedsYou: fileSound(name(of: .needsYou))
        case .soundAgentFinished: fileSound(name(of: .agentFinished))
        case .soundCommandFinished: fileSound(name(of: .commandFinished))
        case .soundCommandFailed: fileSound(name(of: .commandFailed))
        case .soundBell: fileSound(name(of: .bell))
        case .soundAccountSwitched: fileSound(name(of: .accountSwitched))
        case .soundUpdateReady: fileSound(name(of: .updateReady))
        case .restoreTabs: restoreTabs
        case .hideOnFocusLoss: hideOnFocusLoss
        case .edgeOnFocusLoss: edgeOnFocusLoss
        }
    }
}
