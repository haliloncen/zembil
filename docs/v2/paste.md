# v2 · paste lane: ⌘V of a picture

The owner pastes screenshots into Claude Code with ⌘V in Tabby. In Zembil ⌘V did nothing with a picture on the clipboard;
Ctrl+V worked. Branch `feat/image-paste` (from `feat/v2-pack9` `a13547f`), 2026-12-19.

## What ⌘V does now

| On the pasteboard | Program reading the terminal | What reaches the program |
|---|---|---|
| Text (also a picture with text, as browsers and editors copy) | any | the text, as before: `ESC [200~ … ESC [201~` around it when the program asked for bracketed paste (mode 2004), bare otherwise |
| Files copied in Finder | any | their paths, shell-escaped, one space between (Ghostty's own `Shell.escape`), bracketed when asked; as before |
| A picture alone (PNG, TIFF, JPEG, GIF, WebP) | **Claude Code** | **Ctrl+V**, exactly as the user's own Ctrl+V in that terminal's modes: `ESC [118;5u` under the kitty keyboard protocol Claude Code turns on, `0x16` without it. Nothing of ⌘V itself. |
| A picture alone | anything else: a shell, Codex, any editor (also one Claude Code opened with Ctrl+G, known to the catalogue or not: vim, micro, kak, `code --wait`) | nothing in the legacy keyboard mode, `ESC [118;9u` (⌘V as a key) under the kitty protocol: upstream's behaviour, unchanged |
| A picture and its web address, no plain text (what a browser's Copy Image may leave) | any | the address, as Ghostty pastes it, bracketed when asked; no Ctrl+V (see Known limits) |

The same holds for Paste from the responder chain (`paste(_:)`). Zembil is an accessory app without a main menu and the
terminal's context menu has only Copy, so ⌘V is the way in practice. ⌘V is not in Settings' shortcut list (it lists
Zembil's own keys), so nothing there changed. There is no confirmation for multi-line text in the app
(`clipboard-paste-protection = false`, `EngineKit/EngineAppearance.swift`); that stays as it is.

"Claude Code reads the terminal" is looked up fresh at each ⌘V of a picture (`ForegroundProbe.reader(terminal:)`), and it
is not the same as "Claude Code leads the foreground process group":

1. The foreground process group (`tcgetpgrp`) and its members with their parents (`sysctl` `KERN_PROC_PGRP`).
2. Of those, the ones whose standard input is the terminal (`proc_pidfdinfo` `PROC_PIDFDVNODEINFO` on fd 0, compared with
   the group's controlling terminal). A helper on a pipe or `/dev/null` does not count.
3. The deepest of them in the family (the newest of equally deep ones) is the reader: its name and first arguments
   (`proc_name`, `KERN_PROCARGS2`) are matched by `ToolRecognizer.match(process:)`. The native build (a file named after
   its version, argv[0] `claude`) and npm's (`node …/@anthropic-ai/claude-code/…`) both match.

Only a reader recognised as Claude Code gets Ctrl+V (`ImagePaste.pressesControlV(reader:)`); nothing the pane remembers
about the tool decides it. So an editor Claude Code runs on the terminal (Ctrl+G) is the reader and gets no Ctrl+V, whether
it sits in Claude Code's own process group (where the group's leader is still Claude Code) or leads a group of its own,
and whether the catalogue knows it or not. A wrapper the catalogue does not know needs no exception: the Claude Code it
starts is the reader below it.

What a running Claude Code looks like on this Mac (2.1.353; `ps` and `lsof`, read only, Claude Code was not started for
this): it leads its foreground group and has the terminal as input; its helpers (the Bash tool's shells, MCP servers
started through `sh`) each run in a session of their own, without a controlling terminal, on `/dev/null` or a pipe. Its
editor has to read the terminal; whether Claude Code gives the editor a process group of its own cannot be read from its
compiled code, so both layouts are tested.

## Why ⌘V did nothing (root cause)

1. `AppTerminalView.performKeyEquivalent` asks libghostty whether ⌘V is a binding: it is, `super+v = paste_from_clipboard`,
   **performable** (Ghostty `src/config/Config.zig` at `e92100b9874c`: `.{ .key = .{ .unicode = 'v' }, .mods = mods },
   .paste_from_clipboard, .{ .performable = true }`).
2. The binding starts a clipboard request for `text/plain` only (`src/apprt/embedded.zig`, `clipboardRequest`:
   `.paste, .osc_52_read => &.{"text/plain"}`), which reaches the wrapper's read callback
   (`terminalControllerReadClipboardCallback`).
3. With a picture alone there is no text: the callback returned `GHOSTTY_CLIPBOARD_READ_UNAVAILABLE`, the request never
   started, and a performable binding that did not perform is treated "as though a binding didn't exist"
   (`src/Surface.zig`, `maybeHandleBinding`). ⌘V went on to the key encoder: no bytes in the legacy mode, `ESC [118;9u`
   under the kitty protocol, which Claude Code ignores.
4. Even a started paste writes nothing for empty data: `completeClipboardPaste … if (data.len == 0) return;`
   (`src/Surface.zig`).

Measured before the change, real engine, private pasteboard, ⌘V through `performKeyEquivalent` (handled in every case):
picture (PNG or TIFF) → `[]` plain and bracketed, `ESC [118;9u` under the kitty protocol; Finder files →
`/tmp/a\ b.png /tmp/c.txt`, bracketed `ESC [200~/tmp/a\ b.png /tmp/c.txt ESC [201~`; text → `hello` / bracketed; picture
and text → the text.

## What Claude Code expects

Claude Code (2.1.353, the installed executable's own strings; it was not run) reads the picture itself when it sees its
image-paste key: `chat:imagePaste`, bound to `ctrl+v` by default ("Bind chat:imagePaste in /keybindings to paste images from
your clipboard"); it then asks macOS for the picture: `osascript -e 'the clipboard as «class PNGf»'`, a file URL by
`«class furl»`; "No image found in clipboard" when there is none. Its own changelog: 2.1.0 "Added Cmd+V support for image
paste in iTerm2 (maps to Ctrl+V)"; later "Fixed Ctrl+V showing "No image found in clipboard" instead of pasting when the
clipboard contains text", "Added a "Pasting…" footer hint while a Ctrl+V image paste is being read from the clipboard". A
pasted text that is a path to an image is attached too ("Drag in or copy/paste image files directly into the prompt"),
which is why Finder files keep pasting their paths.

In Zembil Claude Code turns on bracketed paste, the kitty keyboard protocol with flags 5 and modifyOtherKeys 2
(`ESC [?2004h`, `ESC [>5u`, `ESC [>4;2m`; SmartBench fixtures `claude-classic.bin`, `claude-fullscreen.bin`).

## How Tabby and Ghostty do it

- **Tabby** (master `4f0654da`): `paste()` sends whatever text the clipboard has, bracketed when the program asked, with no
  check for empty (`tabby-terminal/src/api/baseTerminalTab.component.ts`: `let data = normalizePasteLineEndings(
  this.platform.readClipboard())` … `data = \`\x1b[200~${data}\x1b[201~\`` … `this.sendInput(data)`;
  `readClipboard()` is `clipboard.readText()`). A picture alone gives `ESC [200~ESC [201~`, an empty bracketed paste; that the
  picture then arrives in Claude Code is the owner's observation, so Claude Code evidently looks at the clipboard on an
  empty paste there (its compiled code does not show whether it does so in every terminal). Tabby sets `TERM_PROGRAM=Tabby`.
- **Ghostty** writes nothing for an empty paste (above) and asks only for text, so ⌘V of a picture does nothing there
  either unless the program reads ⌘V as a key.
- **iTerm2**: Claude Code's changelog says it maps ⌘V to Ctrl+V there (behaviour only; iTerm2 is GPL, no code read).

## The choice: press Ctrl+V, only for Claude Code

Two ways would make Claude Code attach the picture: an empty bracketed paste (Tabby's accident) or Ctrl+V (what Claude
Code binds, and iTerm2's way). Ctrl+V was chosen:

- The owner checked that Ctrl+V works in Zembil today; nothing about it depends on the terminal's name. Whether Claude Code
  treats an empty paste as a picture in every terminal cannot be read from its compiled code, it keeps a list of terminals
  it knows (`WezTerm rio vscode mintty WarpTerminal ghostty iTerm.app contour alacritty Tabby`) that does not include
  Zembil's `TERM_PROGRAM=mac-terminal`, and the empty paste is a side effect in Tabby, not a contract.
- The press goes through libghostty's own key path (`sendKey`), so its bytes are what the user's Ctrl+V gives in that
  moment's modes (kitty protocol or not), and a user who rebinds `chat:imagePaste` loses nothing they had.
- Every other program keeps upstream's behaviour; Ctrl+V means something else to most of them (vim's visual block, a
  shell's quoted insert).

Safety: libghostty asks for the clipboard through the same callback when a program reads it by OSC 52. The wrapper only
presses a key while the user's own ⌘V or Paste is being handled (`userInputDepth`, set in `keyDown` and `paste(_:)`); a
program's read is served from the engine's tick, so a program can never make Zembil press a key. The press is logged
(`Log.session`, which way the paste went, never the pasteboard's contents).

## Programs and the clipboard

The clipboard is the user's (1.0.5). `EngineAppearance.overrides`: `clipboard-write = ask`, `clipboard-read = deny`.

- **A program may ask to copy** (OSC 52 and the forms the engine treats like it), as vim, tmux and agents do over ssh,
  where it is their only way to this Mac's clipboard. The engine hands the text to the host instead of copying it:
  `EngineTab.onProgramCopy` → `CopyAsker` (SmartKit) → the question on the pane. Without a listener, or when the request is
  dropped, the answer is no.
- **No program reads it**, nor the kinds of things on it. The kitty clipboard protocol's writes are refused by the engine
  under `ask`; programs fall back to OSC 52.
- **The user's own copy and paste never ask**: a selection (`copy-on-select`), ⌘C, Copy, ⌘V, Paste.

Refusing without a question (`clipboard-write = deny`) was the simpler way. It would have ended copying from another
computer without a word, so the question was chosen. Its rules (`CopyQuestion.swift`):

- Only for a pane on the screen, one question per pane; a hidden tab's program is refused.
- It shows the whole text; what does not fit is scrolled to, and the question says so. Of a text over 20,000 characters it
  lays out the beginning and says that. Controls and line breaks are shown as signs; characters that take no room, turn
  the direction or look like a space without being one as their numbers (`⟨200B⟩`). An empty text is refused: it would
  only wipe the clipboard.
- What is copied is the text that was shown; other kinds in the same request are dropped (patch 12).
- It takes no keys, they all go to the program, so nothing typed for the terminal can say yes. Copy takes clicks 0.7 s after
  the question came up or its text changed. A newer text takes the question over.
- A yes is for this text only. After a no, or 30 s without an answer, the pane's programs are refused without a question
  for 10 s.
- The log says that a copy was asked, allowed or refused, never the text.

## Files

| File | What |
|---|---|
| `Sources/ToolKit/ImagePaste.swift` | `ImagePaste.pressesControlV(reader:)`: who gets Ctrl+V |
| `Sources/ToolKit/ForegroundProbe.swift` | `ForegroundProbe.reader(terminal:)`: who reads the terminal (`reader(among:)`, the pure choice) |
| `Sources/TerminalPreview/AppController+Paste.swift` | `AppController.keyForPasteWithoutText(_:terminal:)`, `wirePaste(_:)` (called from `makePane` for every pane) |
| `Sources/SmartKit/CopyQuestion.swift` | `CopyPreview` (what is shown), `CopyQuestionView`, `CopyAsker` (when a pane asks); wired in `SmartFeature.attach` |
| `Sources/GhosttyTerminalFixed/…` | Patch 10 (`PATCHES.md`): the host's answer, the pasteboard, the user-input guard, the press |

## Tests

- `Tests/SmartBenchTests/ImagePasteTests.swift`: real engine, a private named pasteboard per test, every byte the view
  writes kept. PNG and TIFF × plain, bracketed and Claude Code's modes: ⌘V writes exactly the bytes of the user's Ctrl+V
  (`ESC [118;5u`, `0x16`), nothing of ⌘V; Paste from the responder chain the same; with the host answering nil (a shell in
  front) or no host answer at all: upstream's bytes. Text, several lines, Finder files and a picture with text: the same
  bytes with and without the host's answer, the host not asked; exact bytes for text and for the escaped paths, bracketed
  and not. A picture with its web address and no plain text: the address, bracketed when asked, the host not asked. An
  OSC 52 read by the program with a picture on the pasteboard: the host is not asked, no key is pressed (and with text the
  same read is answered, so it did reach the callback).
- `Tests/ToolKitTests/ImagePasteTests.swift`: Claude Code native and npm; a shell (no reader); editors known to the
  catalogue or not (nvim, vim, micro, kak, joe, ne, mcedit, the helpers of `code --wait`, `subl -w`, `zed --wait`), Codex,
  less, ssh, an unknown wrapper: never. Who reads the terminal (`reader(among:)`): the leader alone; an editor one or two
  levels below Claude Code; helpers on a pipe never, however deep or new; a wrapper above Claude Code; the newest of two
  equally deep; no member, a loop in the parents, a pipe instead of a terminal.
- `Tests/TerminalPreviewTests/ImagePasteWiringTests.swift`: the closure the app installs (`wirePaste`) with real programs in
  a real terminal, stand-ins copied from `/bin/cat` and `/bin/bash` under the kernel names of the real ones (Claude Code
  itself is never run). `claude` gets `0x16`, and `ESC [118;5u` in Claude Code's modes; text still pastes as text; an
  unknown wrapper `ccwrap` running `claude` gets `0x16`; `claude` with a helper on `/dev/null` in its group gets `0x16`;
  `claude` running `nvim`, `micro` or `kak` on the terminal in its own process group gets nothing (on `eb78557` the group's
  leader decided and `nvim` there got Ctrl+V); `micro` or `kak` leading the group gets nothing; `zsh -f` gets nothing for a
  picture and bracketed text for text. `wirePaste(pane)` on a pane made as the app makes it (`EngineTab`, `Pane`)
  installs the answer on the pane's own view: Ctrl+V for a picture with `claude` reading it, nil for text and for a shell.
  `makePane`'s source must call `Self.wirePaste(pane)` before it returns the pane (`makePane` itself writes zsh
  integration to the folder the running app uses, `ZshIntegration.defaultDirectory`, so it is not run in a test).

- `Tests/SmartBenchTests/ProgramCopyTests.swift`: the app's configuration and wiring, a real program in a real terminal:
  nothing is copied before the answer, a yes copies the shown text once, a newer text makes Copy wait again, no key
  answers, a hidden pane, quiet after a no, no answer, wiping, saved text of a restored tab, no listener, another font and
  theme, a pane too small for the question; no program reads the clipboard; the user's own copy and paste never ask.
- `Tests/SmartKitTests/CopyQuestionTests.swift`: what is shown of a text, hidden characters by their numbers, a
  long text scrolled and not cut; the question fits at three widths in 20 languages.
- `Tests/GhosttyTerminalFixedTests/ConfirmedCopyTests.swift`: only the shown text is copied.

No test touches the user's clipboard: every one gives the view its own named pasteboard (`AppTerminalView.pasteboard`) and
releases it.

## Known limits

- Over ssh the program in front is `ssh`, so ⌘V of a picture does nothing, as before; a Claude Code on the other machine
  reads that machine's clipboard, not this Mac's, in any case.
- A Claude Code behind a second terminal layer (tmux, screen, `script`) is not the reader of Zembil's terminal: the
  layer is, so ⌘V of a picture does nothing there, as before. Ctrl+V still works.
- A browser's Copy Image: if it leaves the picture with its web address and no plain text, ⌘V pastes the address (Ghostty's
  way) and Claude Code attaches nothing; Tabby reads plain text only (`clipboard.readText()`), so there the same clipboard
  is an empty paste. What Safari and Chrome actually leave was not checked: that needs the user's own clipboard, which no
  test touches. The user's own Ctrl+V leaves the choice to Claude Code. Pinned by the SmartBench case above, so a change
  here is a decision, not an accident.
- GIF or WebP alone: Ctrl+V is pressed, as for any picture. Claude Code's `osascript` read asks for `«class PNGf»`; its
  executable also names a reader of its own (`NSPasteboard.generalPasteboard` with `public.tiff`, `com.compuserve.gif`,
  `com.microsoft.bmp`, `public.heif`). Whether it attaches a GIF- or WebP-only clipboard was not run; if not, it says "No
  image found in clipboard", where ⌘V did nothing before. HEIC or BMP alone is not taken for a picture (the view's picture
  types are PNG, JPEG, GIF, WebP, TIFF): ⌘V does nothing there, as before.
