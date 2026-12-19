import Foundation
import LocaleKit

/// Every text the card and the list show. English source; translations in Resources/Localizable.xcstrings.
enum Strings {
    // MARK: card buttons
    static var edit: String { String(localized: "Edit", bundle: .module, comment: "Card button: start editing the file in the card") }
    static var save: String { String(localized: "Save", bundle: .module, comment: "Card button: save the edited file") }
    static var vsCode: String { String(localized: "VS Code", bundle: .module, comment: "Card button: open the file in Visual Studio Code (product name)") }
    static var openInPreview: String { String(localized: "Open in Preview", bundle: .module, comment: "Card button: open the picture or PDF in Apple's Preview app") }
    static var showInFinder: String { String(localized: "Show in Finder", bundle: .module, comment: "Card button: reveal the file or folder in Finder") }
    static var openInBrowser: String { String(localized: "Open in Browser", bundle: .module, comment: "Card button: open the web address in the default browser") }
    static var view: String { String(localized: "View", bundle: .module, comment: "Segment in the card header: show Markdown or a table rendered") }
    static var source: String { String(localized: "Source", bundle: .module, comment: "Segment in the card header: show the file's text") }
    static var close: String { String(localized: "Close", bundle: .module, comment: "Accessibility label and tooltip of the card's close button") }
    static var wrapLines: String {
        String(localized: "Wrap Lines", bundle: .module, comment: "Tooltip and VoiceOver label of the card's toggle while long lines run off to the right: a press wraps them (as VS Code's Option-Z)")
    }
    static var dontWrapLines: String {
        String(localized: "Don't Wrap Lines", bundle: .module, comment: "Tooltip and VoiceOver label of the card's toggle while long lines wrap: a press keeps each line on one row, with a horizontal scroller")
    }

    // MARK: who has the keys
    static var keysInTerminal: String { String(localized: "Keys in terminal", bundle: .module, comment: "Small label in the card header: typing still goes to the terminal until the card is clicked") }
    static var spaceEscCloses: String { String(localized: "Space · Esc closes", bundle: .module, comment: "Small label in the card header once the card has the keys") }
    static func position(_ index: Int, of count: Int) -> String {
        let i = number(index), n = number(count)
        return String(localized: "\(i) of \(n)", bundle: .module, comment: "Card header while the list is open: this item's place in the list, e.g. 3 of 10")
    }

    // MARK: capsule
    static func updated(line: Int) -> String {
        String(localized: "Updated · line \(line)", bundle: .module, comment: "Short note in the card: the file changed on disk and the view followed; the number is the first changed line")
    }
    static var saved: String { String(localized: "Saved", bundle: .module, comment: "Short note in the card after a save") }
    static var reloaded: String { String(localized: "Reloaded", bundle: .module, comment: "Short note in the card after loading the file from disk again") }
    static var changedOnDisk: String { String(localized: "Changed on disk", bundle: .module, comment: "Note in the card while editing: another program wrote the file") }
    static var newerOnDisk: String { String(localized: "Not saved: newer version on disk", bundle: .module, comment: "Note in the card: the save was refused because the file changed after it was opened") }
    static var reload: String { String(localized: "Reload", bundle: .module, comment: "Button in the card's note: load the file from disk, dropping the edits (undo brings them back)") }
    static var unsaved: String { String(localized: "Unsaved changes", bundle: .module, comment: "Note in the card when closing with edits that are not saved") }
    static var discard: String { String(localized: "Discard", bundle: .module, comment: "Button in the card's note: throw the unsaved edits away") }
    static var cancel: String { String(localized: "Cancel", bundle: .module, comment: "Button in the card's note: keep editing") }
    static var gone: String { String(localized: "The file is gone", bundle: .module, comment: "Note in the card: the file was deleted or moved") }
    static func couldNotSave(_ reason: String) -> String {
        String(localized: "Couldn't save: \(reason)", bundle: .module, comment: "Note in the card; the placeholder is the system's reason")
    }
    static var encodingProblem: String { String(localized: "Couldn't save: a character doesn't fit this file's encoding", bundle: .module, comment: "Note in the card: an old single-byte file got a character it cannot hold") }

    // MARK: big files
    static func lastLines(_ count: Int, size: Int) -> String {
        let n = number(count), s = bytes(size)
        return String(localized: "Last \(n) lines · \(s) · read-only", bundle: .module, comment: "Footer of a very big file: only its end is shown")
    }
    static func linesAround(_ line: Int, size: Int) -> String {
        let s = bytes(size)
        return String(localized: "Around line \(line) · \(s) · read-only", bundle: .module, comment: "Footer of a very big file: only the lines around the mentioned line are shown")
    }

    // MARK: folders and other kinds
    static func more(_ count: Int) -> String {
        String(localized: "\(count) more", bundle: .module, comment: "Last row of a folder card: how many entries are not shown")
    }
    static var emptyFolder: String { String(localized: "Empty folder", bundle: .module, comment: "Folder card with nothing in it (hidden files are not counted)") }
    static var missing: String { String(localized: "This file is no longer there", bundle: .module, comment: "Card body when the file was deleted or moved") }
    static var unreadable: String { String(localized: "No permission to read this file", bundle: .module, comment: "Card body when the file cannot be read") }
    static var newest: String { String(localized: "Newest", bundle: .module, comment: "Accessibility: the newest entry of a folder") }

    // MARK: list
    static var onScreen: String { String(localized: "On screen", bundle: .module, comment: "Title of the ⌘Y list of paths and links on the terminal screen") }
    static var listHint: String { String(localized: "Space preview · ⏎ open", bundle: .module, comment: "Keys of the ⌘Y list, shown at the right of its title") }
    static var justChanged: String { String(localized: "Just changed", bundle: .module, comment: "Section of the ⌘Y list: files modified in the last minutes") }
    static var other: String { String(localized: "Other", bundle: .module, comment: "Section of the ⌘Y list: the other files and folders") }
    static var links: String { String(localized: "Links", bundle: .module, comment: "Section of the ⌘Y list: web addresses") }
    static var nothingOnScreen: String { String(localized: "Nothing to open on this screen", bundle: .module, comment: "The ⌘Y list when no path or link was found") }
    static func line(_ line: Int) -> String {
        String(localized: "Line \(line)", bundle: .module, comment: "Accessibility: the line a mention points at")
    }
    static func preview(of name: String) -> String {
        String(localized: "Preview of \(name)", bundle: .module, comment: "Accessibility label of the card")
    }

    // MARK: formatting
    /// Numbers, sizes and times ago as the shown language writes them (`AppLocale.numbers`, pack9: the Mac's region no
    /// longer decides the decimal mark); a process whose main bundle is not localized shows English strings, and English
    /// numbers with them.
    static var locale: Locale { AppLocale.numbers }

    static func number(_ n: Int) -> String { n.formatted(.number.locale(locale)) }
    static func bytes(_ n: Int) -> String { Int64(n).formatted(.byteCount(style: .file).locale(locale)) }
    static func ago(_ date: Date, now: Date = Date()) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = locale
        f.unitsStyle = .short
        f.dateTimeStyle = .named
        return f.localizedString(for: min(date, now), relativeTo: now)
    }
}
