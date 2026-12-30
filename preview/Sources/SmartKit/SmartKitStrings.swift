// Every text SmartKit shows, in English; the translations are in Resources/Localizable.xcstrings.
import Foundation
import LocaleKit

public enum SmartKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: Chip

    static var local: String { String(localized: "local:", bundle: bundle, comment: "Chip: before a path that belongs to this Mac while another program (psql, vim) runs in front") }
    static var preview: String { String(localized: "opens a preview", bundle: bundle, comment: "Chip hint: ⌘-click shows the file in a card") }
    static var folderPreview: String { String(localized: "shows the folder", bundle: bundle, comment: "Chip hint for a folder: ⌘-click shows its contents in a card inside the terminal") }
    static var openInPreviewHint: String { String(localized: "opens in Preview", bundle: bundle, comment: "Chip hint for an image or PDF: ⌘-click opens Apple's Preview app") }
    static var showInFinderHint: String { String(localized: "shows in Finder", bundle: bundle, comment: "Chip hint for an app bundle: ⌘-click only selects it in Finder, never runs it") }
    static var folderInFinderHint: String {
        String(localized: "opens the folder in Finder", bundle: bundle, comment: "Chip hint for a folder on this Mac: ⌘-click opens the folder itself in a Finder window (the setting's default)")
    }

    static var browserHint: String { String(localized: "opens in the background", bundle: bundle, comment: "Chip hint for a web link (beside a globe icon): ⌘-click opens it in the browser without leaving the terminal") }
    static var openedInBackground: String { String(localized: "opened in the background", bundle: bundle, comment: "Chip after a web link was opened behind the terminal") }
    static var notOpened: String { String(localized: "not opened: this kind of link can run code", bundle: bundle, comment: "Chip when a link is refused (javascript:, smb: and the like)") }
    static func linksOnly(_ program: String) -> String {
        String(localized: "\(program) · links only", bundle: bundle, comment: "Chip in a remote or container shell: only web links are marked. The argument is the program, e.g. ssh")
    }

    static func chipLabel(_ path: String) -> String {
        String(localized: "\(path), ⌘-click to open", bundle: bundle, comment: "VoiceOver label of the chip; the argument is the full path or address")
    }

    // MARK: Tip without ⌘ (the pointer rests on something ⌘ could open)

    static var tipFolder: String { String(localized: "⌘-click to look inside", bundle: bundle, comment: "Tip near the pointer resting on a folder: a ⌘-click shows its contents in a card inside the terminal. Short, one line") }
    static var tipFolderInFinder: String {
        String(localized: "⌘-click to open in Finder", bundle: bundle, comment: "Tip near the pointer resting on a folder: a ⌘-click opens the folder in a Finder window (the setting's default). Short, one line")
    }

    static var tipFile: String { String(localized: "⌘-click to preview", bundle: bundle, comment: "Tip near the pointer resting on a file, when no editor is installed: a ⌘-click shows the file in a card inside the terminal. Short, one line") }
    static var tipFileAndEditor: String {
        String(localized: "⌘-click to preview · ⌘O opens in your editor", bundle: bundle, comment: "Tip near the pointer resting on a file: a ⌘-click shows the file in a card inside the terminal, ⌘O sends it to the user's code editor at its line. Short, one line")
    }

    static var tipPicture: String { String(localized: "⌘-click to open in Preview", bundle: bundle, comment: "Tip near the pointer resting on an image or PDF: a ⌘-click opens it in Apple's Preview app. Short, one line") }
    static var tipLink: String { String(localized: "⌘-click to open", bundle: bundle, comment: "Tip near the pointer resting on a web link: a ⌘-click opens it in the browser. Short, one line") }
    static var tipApp: String { String(localized: "⌘-click to show in Finder", bundle: bundle, comment: "Tip near the pointer resting on an app bundle: a ⌘-click selects it in Finder, never runs it. Short, one line") }

    // MARK: Menu

    static var copy: String { String(localized: "Copy", bundle: bundle, comment: "Menu: copy the selected text") }
    static var previewItem: String { String(localized: "Quick Look", bundle: bundle, comment: "Menu: show the file or folder in a card inside the terminal (not Apple's Preview app)") }
    static func openIn(_ editor: String) -> String { String(localized: "Open in \(editor)", bundle: bundle, comment: "Menu: hand the file to an editor; the argument is its name, e.g. Visual Studio Code") }
    static func openInAtLine(_ editor: String, _ line: Int) -> String {
        String(localized: "Open in \(editor) at line \(line)", bundle: bundle, comment: "Menu: hand the file to an editor at a line; arguments: editor name, line number")
    }

    static var showInFinder: String { String(localized: "Show in Finder", bundle: bundle, comment: "Menu: select the item in a Finder window") }
    static var openInFinder: String { String(localized: "Open in Finder", bundle: bundle, comment: "Menu: open the folder in Finder") }
    static var openInPreview: String { String(localized: "Open in Preview", bundle: bundle, comment: "Menu: open an image or PDF in Apple's Preview app") }
    static var copyPath: String { String(localized: "Copy Path", bundle: bundle, comment: "Menu: put the full path on the clipboard") }
    static var openInBrowser: String { String(localized: "Open in Browser", bundle: bundle, comment: "Menu: open a web link") }
    static var copyLink: String { String(localized: "Copy Link", bundle: bundle, comment: "Menu: put the web address on the clipboard") }
    static var newTabHere: String { String(localized: "New Tab Here", bundle: bundle, comment: "Menu: open a new terminal tab in this folder") }
    static var menuLabel: String { String(localized: "Path and link actions", bundle: bundle, comment: "VoiceOver label of Zembil's ⌘-right-click menu") }

    // MARK: Asking before a link opens

    static var openLinkTitle: String { String(localized: "Open this link?", bundle: bundle, comment: "Confirmation title for a link that is not a plain web address") }
    static func opensWith(_ app: String) -> String { String(localized: "Opens with \(app)", bundle: bundle, comment: "Confirmation: which app would handle the link; the argument is its name") }
    static var opensWithUnknown: String { String(localized: "No app on this Mac opens it", bundle: bundle, comment: "Confirmation: no app is registered for the link's scheme") }
    static var open: String { String(localized: "Open", bundle: bundle, comment: "Confirmation button") }
    static var cancel: String { String(localized: "Cancel", bundle: bundle, comment: "Confirmation button") }

    // MARK: Asking before a program copies

    static var copyQuestionTitle: String { String(localized: "Copy this text?", bundle: bundle, comment: "Question title: a program in the terminal wants to put the text shown below on the clipboard") }
    static var copyQuestionReason: String {
        String(localized: "A program in this terminal wants to put it on your clipboard.", bundle: bundle, comment: "Question, under the title “Copy this text?”; “it” is that text")
    }

    static func copyAmount(lines: Int, characters: Int) -> String {
        String(localized: "Lines: \(lines) · Characters: \(characters)", bundle: bundle, comment: "Question: how long the whole text is")
    }

    static var scrollForAll: String { String(localized: "Scroll to see all of it.", bundle: bundle, comment: "Question, on a line of its own under how long the text is: the text does not fit, but can be scrolled") }
    static var onlyTheBeginning: String { String(localized: "Only the beginning is shown.", bundle: bundle, comment: "Question, on a line of its own under how long the text is: the text is very long, its end is not shown") }

    static var dontCopy: String { String(localized: "Don’t Copy", bundle: bundle, comment: "Question button: the program may not copy") }

    // MARK: Settings

    public static var settingTitle: String { String(localized: "Smart paths and links", bundle: bundle, comment: "Settings: the switch for the whole feature") }
    public static var settingDetail: String {
        String(localized: "⌘-click opens the file or link under the pointer, ⌘O sends a file to your editor.", bundle: bundle,
               comment: "Settings: what the switch does. Two short lines at most: the hints below it and the tips in the terminal say the rest")
    }

    public static var editorTitle: String { String(localized: "Editor for ⌘O", bundle: bundle, comment: "Settings: which app opens files at their line") }
    public static var noEditors: String { String(localized: "No editor that opens a file at a line was found.", bundle: bundle, comment: "Settings: none of the known editors is installed") }

    public static var hintsTitle: String {
        String(localized: "Hints on hover", bundle: bundle, comment: "Settings caption: what shows when the pointer rests on a file, folder or link without ⌘ (a dashed underline, and the first few times a small tip). Short")
    }

    public static var folderActionTitle: String {
        String(localized: "⌘-click on a folder", bundle: bundle, comment: "Settings caption: what a ⌘-click on a folder of this Mac does. Beside a two-part control, short")
    }

    public static var folderInFinder: String {
        String(localized: "Opens in Finder", bundle: bundle, comment: "Settings, ⌘-click on a folder: the folder opens in a Finder window (the default). A segment of a two-part control, short")
    }

    public static var folderInCard: String {
        String(localized: "Shows the preview card", bundle: bundle, comment: "Settings, ⌘-click on a folder: its contents show in Zembil's card inside the terminal (⌥⌘-click does this when Finder is chosen). A segment of a two-part control, short")
    }

    public static var hintsOff: String { String(localized: "Off", bundle: bundle, comment: "Settings, Hints on hover: nothing shows without ⌘. A segment of a three-part control, short") }
    public static var hintsUnderline: String {
        String(localized: "Underline only", bundle: bundle, comment: "Settings, Hints on hover: only a dashed underline under the file or link. A segment of a three-part control, short")
    }

    public static var hintsTip: String {
        String(localized: "Underline and tip", bundle: bundle, comment: "Settings, Hints on hover: the dashed underline and, the first few times, a small tip that says what ⌘-click does. A segment of a three-part control, short")
    }
}
