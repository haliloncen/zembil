import Foundation
import LocaleKit

/// Every text the card and the list show. English source; translations in Resources/Localizable.xcstrings.
enum Strings {
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: card buttons
    static var edit: String { String(localized: "Edit", bundle: bundle, comment: "Card button: start editing the file in the card") }
    static var save: String { String(localized: "Save", bundle: bundle, comment: "Card button: save the edited file") }
    static var vsCode: String { String(localized: "VS Code", bundle: bundle, comment: "Card button: open the file in Visual Studio Code (product name)") }
    static var openInPreview: String { String(localized: "Open in Preview", bundle: bundle, comment: "Card button: open the picture or PDF in Apple's Preview app") }
    static var showInFinder: String { String(localized: "Show in Finder", bundle: bundle, comment: "Card button: reveal the file or folder in Finder") }
    static var openInBrowser: String { String(localized: "Open in Browser", bundle: bundle, comment: "Card button: open the web address in the default browser") }
    static var view: String { String(localized: "View", bundle: bundle, comment: "Segment in the card header: show Markdown or a table rendered") }
    static var source: String { String(localized: "Source", bundle: bundle, comment: "Segment in the card header: show the file's text") }
    static var close: String { String(localized: "Close", bundle: bundle, comment: "Accessibility label and tooltip of the card's close button") }
    static var wrapLines: String {
        String(localized: "Wrap Lines", bundle: bundle, comment: "Tooltip and VoiceOver label of the card's toggle while long lines run off to the right: a press wraps them (as VS Code's Option-Z)")
    }
    static var dontWrapLines: String {
        String(localized: "Don't Wrap Lines", bundle: bundle, comment: "Tooltip and VoiceOver label of the card's toggle while long lines wrap: a press keeps each line on one row, with a horizontal scroller")
    }

    // MARK: who has the keys
    static var keysInTerminal: String { String(localized: "Keys in terminal", bundle: bundle, comment: "Small label in the card header: typing still goes to the terminal until the card is clicked") }
    static var spaceEscCloses: String { String(localized: "Space · Esc closes", bundle: bundle, comment: "Small label in the card header once the card has the keys") }
    static var spacePlaysEscCloses: String {
        String(localized: "Space plays · Esc closes", bundle: bundle, comment: "Small label in the header of a card with a film or a sound once the card has the keys: the space bar plays and pauses, Escape closes the card")
    }
    static var escCloses: String {
        String(localized: "Esc closes", bundle: bundle, comment: "Small label in the card header once typing goes into a web page or a password field shown in the card: only the Escape key still closes the card")
    }
    static func position(_ index: Int, of count: Int) -> String {
        let i = number(index), n = number(count)
        return String(localized: "\(i) of \(n)", bundle: bundle, comment: "Card header while the list is open: this item's place in the list, e.g. 3 of 10")
    }

    // MARK: films and sounds
    static var play: String { String(localized: "Start Playback", bundle: bundle, comment: "Tooltip and VoiceOver label of the play button under a film or a sound in the card (it is paused now)") }
    static var pause: String { String(localized: "Pause Playback", bundle: bundle, comment: "Tooltip and VoiceOver label of the pause button under a film or a sound in the card (it is playing now)") }
    static var mute: String { String(localized: "Mute", bundle: bundle, comment: "Tooltip and VoiceOver label of the speaker button under a film or a sound in the card: a press turns its sound off") }
    static var unmute: String { String(localized: "Unmute", bundle: bundle, comment: "Tooltip and VoiceOver label of the speaker button under a film or a sound in the card: a press turns its sound on again") }
    static var playbackPosition: String { String(localized: "Playback Position", bundle: bundle, comment: "VoiceOver label of the slider under a film or a sound in the card: how far it has played") }

    // MARK: pages
    static var internet: String {
        String(localized: "This page loads content from the internet", bundle: bundle, comment: "Note at the foot of a card that shows a local HTML file: the page refers to scripts, styles or pictures on the internet, which are not loaded until the button Load beside this note is pressed. Keep it short")
    }
    static var load: String { String(localized: "Load", bundle: bundle, comment: "Button beside \"This page loads content from the internet\": load that content now, for this page only") }

    // MARK: capsule
    /// `action`: the title of the card's button that leads to the whole file.
    static func cannotScroll(_ action: String) -> String {
        String(localized: "Can't scroll here · \(action)", bundle: bundle, comment: "Short note at the foot of the card, after the wheel was turned over a preview that the system draws in another process: it cannot be scrolled in this card. The argument is the title of the card's button that leads to the whole file (Show in Finder, Open in Preview). Keep it short")
    }
    static func updated(line: Int) -> String {
        String(localized: "Updated · line \(line)", bundle: bundle, comment: "Short note in the card: the file changed on disk and the view followed; the number is the first changed line")
    }
    static var saved: String { String(localized: "Saved", bundle: bundle, comment: "Short note in the card after a save") }
    static var reloaded: String { String(localized: "Reloaded", bundle: bundle, comment: "Short note in the card after loading the file from disk again") }
    static var changedOnDisk: String { String(localized: "Changed on disk", bundle: bundle, comment: "Note in the card while editing: another program wrote the file") }
    static var newerOnDisk: String { String(localized: "Not saved: newer version on disk", bundle: bundle, comment: "Note in the card: the save was refused because the file changed after it was opened") }
    static var reload: String { String(localized: "Reload", bundle: bundle, comment: "Button in the card's note: load the file from disk, dropping the edits (undo brings them back)") }
    static var unsaved: String { String(localized: "Unsaved changes", bundle: bundle, comment: "Note in the card when closing with edits that are not saved") }
    static var discard: String { String(localized: "Discard", bundle: bundle, comment: "Button in the card's note: throw the unsaved edits away") }
    static var cancel: String { String(localized: "Cancel", bundle: bundle, comment: "Button in the card's note: keep editing") }
    static var gone: String { String(localized: "The file is gone", bundle: bundle, comment: "Note in the card: the file was deleted or moved") }
    static func couldNotSave(_ reason: String) -> String {
        String(localized: "Couldn't save: \(reason)", bundle: bundle, comment: "Note in the card; the placeholder is the system's reason")
    }
    static var encodingProblem: String { String(localized: "Couldn't save: a character doesn't fit this file's encoding", bundle: bundle, comment: "Note in the card: an old single-byte file got a character it cannot hold") }

    // MARK: big files
    static func lastLines(_ count: Int, size: Int) -> String {
        let n = number(count), s = bytes(size)
        return String(localized: "Last \(n) lines · \(s) · read-only", bundle: bundle, comment: "Footer of a very big file: only its end is shown")
    }
    static func linesAround(_ line: Int, size: Int) -> String {
        let s = bytes(size)
        return String(localized: "Around line \(line) · \(s) · read-only", bundle: bundle, comment: "Footer of a very big file: only the lines around the mentioned line are shown")
    }

    // MARK: folders and other kinds
    static func more(_ count: Int) -> String {
        String(localized: "\(count) more", bundle: bundle, comment: "Last row of a folder card: how many entries are not shown")
    }
    static var emptyFolder: String { String(localized: "Empty folder", bundle: bundle, comment: "Folder card with nothing in it (hidden files are not counted)") }
    static var missing: String { String(localized: "This file is no longer there", bundle: bundle, comment: "Card body when the file was deleted or moved") }
    static var unreadable: String { String(localized: "No permission to read this file", bundle: bundle, comment: "Card body when the file cannot be read") }
    static var newest: String { String(localized: "Newest", bundle: bundle, comment: "Accessibility: the newest entry of a folder") }

    // MARK: list
    static var onScreen: String { String(localized: "On screen", bundle: bundle, comment: "Title of the ⌘Y list of paths and links on the terminal screen") }
    static var listHint: String { String(localized: "Space preview · ⏎ open", bundle: bundle, comment: "Keys of the ⌘Y list, shown at the right of its title") }
    static var justChanged: String { String(localized: "Just changed", bundle: bundle, comment: "Section of the ⌘Y list: files modified in the last minutes") }
    static var other: String { String(localized: "Other", bundle: bundle, comment: "Section of the ⌘Y list: the other files and folders") }
    static var links: String { String(localized: "Links", bundle: bundle, comment: "Section of the ⌘Y list: web addresses") }
    static var nothingOnScreen: String { String(localized: "Nothing to open on this screen", bundle: bundle, comment: "The ⌘Y list when no path or link was found") }
    static func line(_ line: Int) -> String {
        String(localized: "Line \(line)", bundle: bundle, comment: "Accessibility: the line a mention points at")
    }
    static func preview(of name: String) -> String {
        String(localized: "Preview of \(name)", bundle: bundle, comment: "Accessibility label of the card")
    }

    // MARK: formatting
    /// Numbers, sizes and times ago as the shown language writes them (`AppLocale.numbers`, pack9: the Mac's region no
    /// longer decides the decimal mark); a process whose main bundle is not localized shows English strings, and English
    /// numbers with them.
    static var locale: Locale { AppLocale.numbers }

    static func number(_ n: Int) -> String { n.formatted(.number.locale(locale)) }
    static func bytes(_ n: Int) -> String { Int64(n).formatted(.byteCount(style: .file).locale(locale)) }
    /// "0:07" and "12:40", "1:02:03" from an hour on (both labels of a film alike).
    static func clock(_ seconds: Double, hours: Bool) -> String {
        let d = Duration.seconds(max(0, seconds.rounded(.down)))
        return d.formatted(hours ? .time(pattern: .hourMinuteSecond(padHourToLength: 1)).locale(locale) : .time(pattern: .minuteSecond(padMinuteToLength: 1)).locale(locale))
    }
    /// The same for VoiceOver, in words: "1 minute, 7 seconds".
    static func spoken(_ seconds: Double) -> String {
        Duration.seconds(max(0, seconds.rounded(.down))).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
    }
    static func ago(_ date: Date, now: Date = Date()) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = locale
        f.unitsStyle = .short
        f.dateTimeStyle = .named
        return f.localizedString(for: min(date, now), relativeTo: now)
    }
}
