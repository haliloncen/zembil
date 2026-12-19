// ⌘V of a picture (a screenshot copied to the clipboard) into a tool that takes pictures from the pasteboard itself.
// Pure: the program that reads the terminal is given; nothing is read here.
//
// A terminal can only paste text. Claude Code reads a picture from the macOS pasteboard on a key of its own, Ctrl+V
// (`chat:imagePaste`), and attaches it. ⌘V with no text on the pasteboard writes nothing (Ghostty's way, kept for every
// other program), so in Zembil only Ctrl+V attached a screenshot. docs/v2/paste.md has the evidence.

/// Which program reading the terminal gets Ctrl+V for ⌘V of a picture.
public enum ImagePaste {
    /// The tools that read a picture from the pasteboard on Ctrl+V. Claude Code only: its own words (`chat:imagePaste`,
    /// "No image found in clipboard", the `osascript … «class PNGf»` read) and the owner's Ctrl+V say so.
    static let controlVTools: Set<String> = ["claude-code"]

    /// Whether ⌘V of a picture should press Ctrl+V for `reader`, the program reading the terminal right now
    /// (`ForegroundProbe.reader(terminal:)`; nil: a shell at its prompt, or unreadable). Only a program recognised as
    /// Claude Code gets it. Whatever else reads the terminal decides nothing in Claude Code's favour, whatever the pane
    /// remembers: an editor Claude Code opened on Ctrl+G (vim, micro, kak, `code --wait`) is the reader then, and Ctrl+V
    /// means something else to it. A wrapper that starts Claude Code needs no exception: Claude Code is the reader below it.
    public static func pressesControlV(reader: ForegroundProcess?) -> Bool {
        guard let reader, let match = ToolRecognizer.match(process: reader) else { return false }
        return controlVTools.contains(match.tool.id)
    }
}
