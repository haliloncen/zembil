import AppKit
import GhosttyTerminalFixed
import ToolKit

/// ⌘V of a picture (docs/v2/paste.md). A terminal pastes text only; Claude Code reads a picture from the pasteboard itself
/// on Ctrl+V. With a picture and no text on the pasteboard and Claude Code reading the terminal, ⌘V presses Ctrl+V for
/// it; with anything else, or another program reading the terminal, ⌘V is Ghostty's as before.
extension AppController {
    /// The key ⌘V presses instead of pasting, asked by the engine view only when the user's ⌘V or Paste found no text.
    /// `fd` is the pane's terminal: who reads it is looked up at the moment of the paste (a few system calls), so that an
    /// editor Claude Code opened on Ctrl+G, in Claude Code's process group or its own, gets no Ctrl+V.
    static func keyForPasteWithoutText(_ pasteboard: NSPasteboard, terminal fd: Int32) -> TerminalKeyPress? {
        guard TerminalPasteboardContent.holdsImageWithoutText(pasteboard),
              ImagePaste.pressesControlV(reader: ForegroundProbe.reader(terminal: fd))
        else { return nil }
        return TerminalKeyPress(.v, modifiers: .ctrl)
    }

    /// Wires a new pane's view, from `makePane` for every pane: its ⌘V of a picture follows `keyForPasteWithoutText`.
    static func wirePaste(_ pane: Pane) {
        wirePaste(pane.engine.view, name: "\(pane.id)") { [weak pane] in pane?.engine.pty.masterFD }
    }

    /// The same for an engine view whose terminal's master side `terminal` gives (nil once its pane is gone). The tests'
    /// bench views are wired this way too, so that they drive exactly the closure the app installs.
    static func wirePaste(_ view: AppTerminalView, name: String, terminal: @escaping () -> Int32?) {
        view.keyForPasteWithoutText = { pasteboard in
            guard let fd = terminal() else { return nil }
            let key = keyForPasteWithoutText(pasteboard, terminal: fd)
            // Which way it went, never what the pasteboard holds.
            Log.session("pane \(name) paste without text: \(key == nil ? "nothing (Ghostty's way)" : "Ctrl+V for the program reading the terminal")")
            return key
        }
    }
}
