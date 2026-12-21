# Lane tabs: the strip and the chrome

Branch `feat/v2-tabs`. Files: `PanelKit/TabStripView.swift`, `PanelKit/ChromeView.swift`, `tabs-demo`, `PanelKitTests/TabStrip*.swift`.

## What exists

- **Reorder.** 5 pt of travel lift the tab: 8 pt wider, 40 pt tall, clear glass, deeper shadow. Neighbours slide on springs. `onMove` comes once, on drop. Esc or `cancelDrag()` puts the tab back.
- **Drag out.** 24 pt above or below the strip, 80 pt past its ends, the tab becomes a chip that follows the pointer inside the panel, and its slot closes. Within 8 pt of the strip it belongs to the strip again. A lone tab cannot leave.
- **Overflow.** Below 128 pt per tab the strip scrolls: wheel, trackpad, and by itself when the pointer or the dragged tab is pushed against an edge. Edges fade where something is hidden. The counter opens a list grouped by state and carries a mark when a hidden tab waits or failed.
- **States.** Prompt, ring with percent, turning ring, waiting, unread, done, failed, and a pane glyph from two panes on.
- **Tools.** Split (⌥ turns the icon and the request to down), position with three miniature screens, settings.
- **Surface.** The tools glass grows into a surface for any view and shrinks back, from any point of the way. The gear becomes the ✕.
- **Both themes** switch live with everything open. Reduce Motion: no movement, short fades, no display link.

## What a tab says

`SessionKit/TabTitle.swift` holds the rules (pure, no disk), `PanelKit/TabNameField.swift` the name field, `AppController+Titles.swift` the wiring. Setting: Görünüm → Sekme başlığı, stored as `tabTitle`; an unknown value means Otomatik.

| Way | Text |
|---|---|
| Otomatik (default) | what runs, else the folder: an AI agent is called by what its session is about ("Fix the login form"), before that by its name; another known tool by its name, anything else by its own title, else the command |
| Klasör | the folder |
| Yol | the path, `~` for home, shortened from the left: `~/a/b/c`, `…/b/c`, `…/c`, `c` |
| Program | the command with its arguments and the folder when there is room, `pnpm dev · web`; then `pnpm · web`, then `pnpm`; at a prompt the folder. Leading `cd … &&`, `FOO=1`, `sudo -u root`, `caffeinate -i`, `env -i`, `exec`, `nohup` and brackets around it do not count; a line that only sets variables has no program |

- **Lengths.** `TabItem.title` is the longest form, `shorter` the others. The tab shows the first one that fits at rest with the close mark counted in, so the text changes neither under the pointer nor when the tab is chosen.
- **An agent's topic.** Claude Code and others write what they work on into the terminal's title; ToolKit takes it out (`docs/v2/tools.md`, "The topic") and `TabFacts.setAgent(name, topic:)` hands it over. The topic is the title alone, because the mark in the tab says which agent it is. Longer than the tab it ends in "…" (`TabTitleFit.cut`; other long titles fade out); it never gives way to "Claude Code". Whoever cannot see the mark gets both: the tip's first line and VoiceOver say "Claude Code · Fix the login form" (`TabItem.agent`, `spokenTitle`), and the name field opens with all of the topic. A new topic (`/clear`, `/rename`) takes over at once, and when the agent ends the folder comes back.
- **Equal titles** (Otomatik, Klasör): each gets its parent, `api · sunucu`, or as much of the way up as it takes, `api · a/src`. A program gets its folder, `claude · web`, and with less room keeps the folder, which is what tells it apart: `vite dev server · web`, `pnpm · web`, `web`; two agents on the same topic `Fix login · web`, then `web`. Its tip still begins with what runs (`TabItem.tipTitle`). Two tabs in the same folder stay alike.
- **Work.** Panes report many times a second; `TabTitleCache` works the titles out again only when what they depend on (`TabFacts`, the setting) has changed. The sign that turns in an agent's title many times a second is no part of it: the items stay equal, and the strip neither measures nor lays out anything.
- **A name of its own.** Double click, or "Adlandır…" in the menu. The whole glass of the field is the field: a click above or below the words, on the icon or at the end places the caret. Return, Tab or a click elsewhere keeps it, Esc does not, empty or "Otomatik Ada Dön" goes back; the unchanged text is no name. It wins over the setting, belongs to the tab (`Tab.name`) until that closes, and is the name in the island, the tab list and the status menu. ⌘W while editing only ends the editing. The field draws its words without font smoothing, as the tab's title layer does, so they keep their weight when the name is kept.
- **The same name elsewhere.** The tab list, Zembil's menu bar panel, the resource card, the island (card, list, capsule) and the classic status menu say the topic too, each with the agent's mark or its name beside it; the island takes the folder where there is no topic, or where the setting is not Otomatik. When a tab gets a name or the setting changes, the topic moves from the island's name to its text or back; that is no news (`NotchModel.onlyMoved`), so the card of a result does not open again. A split's other panes, a pane's chip and the notice before a pane closes say that pane's own topic (`Pane.title(now:)`). Sentences ("Claude Code is waiting for you") keep the agent's name.
- **The tip** gives the title, the whole folder and the whole command, on as many lines as they need. It is laid out from its top edge, so the first line stays in place while the glass grows or shrinks to the next tip.
- `TabStripView`: `onRename(tabID, name?)`, `onRenameEnd`, `beginRename(at:)`, `endRename(keep:)`, `isRenaming`, `crossfadeTitles()`.
- `ctl`: `set tabtitle automatic|folder|path|program`, `rename N`, `nametype TEXT`, `nameclear`, `namekey return|esc`, `dblclick X Y`, `namestate`, `tablist on|off`.

## Restoring tabs

Branch `feat/session-restore`. Files: `RestoreKit` (the saved session, its folder, the panes' output, when to write and read;
Foundation only, no words), `TerminalPreview/AppController+Restore.swift` (the app's side), `EngineKit/EngineTab.swift`
(`takeScreen`, `history:`), patch 10 of `GhosttyTerminalFixed` (PATCHES.md), `PtyKit` (`MACTERM_PREFILL`). Setting:
Settings → General, "Bring back tabs when Zembil opens" (`restoreTabs`, on by default, in settings files). The quit alert and
the alert before an update's restart show the same switch as a box, in the same words; the box counts only when Quit (or
Restart) is chosen: Cancel leaves the setting, and the session it keeps, as they were.

**What comes back.** The tabs in their order, the names the user gave (never an automatic title), each tab's splits with
their ratios, the agents dashboard where it was (one at most), each shell's folder (the folder of the program in front of its terminal,
so a `cd X && cmd` line, which never came back to a prompt to say X, comes back in X; else OSC 7, else the folder it
started in; the shell's own spelling is kept when it is the same folder; the program in front counts only once the shell has said
where it is, since before its first prompt it is still reading its files and what runs then, a plugin manager's command in
its own folder, is not the user's; a folder that is gone gives its nearest parent
that exists, "/" only when it was "/", else home; a volume that does not answer within 0.5 s gives home and nothing more on
it is asked), the tab on screen and the focused pane (it has the
keyboard before the panel first comes on screen, so the window does not hand it to the first pane it finds). Then, in each
shell pane, what it showed: the normal screen and its scrollback with colours and styles, a dim line "— Restored from
14:02 —" in the app's language (the time of the quit; with the day, and the year when it is not this one, for an older
one), and a fresh shell under it. Never the environment, never a command: what ran is not started again. A pane where
Claude Code ran (`ToolKit`) finds `claude --continue` on its first command line, put there by our zsh integration
(`MACTERM_PREFILL`, read once and taken out of the environment before anything starts, put on the line by a one-shot
`zle-line-init` at the first prompt, the user's own `zle-line-init` run first and put back) and never run: Return resumes
the last conversation of that folder, ⌃U drops it. Only when nothing was typed before that prompt: keys typed while the
shell started would land after the text and their Return would run both, so the text is dropped (`PENDING`,
`KEYS_QUEUED_COUNT`; `print -z` put its text in front of typed-ahead keys). Without our integration nothing is put there.

**When it is written.** About 2 s after the last change of what it holds (tabs, order, names, splits and ratios, folders,
the dashboard, the focus, Claude Code starting or stopping; `SessionKeeper`, the same state is not written twice), so that a
crash or a force quit still brings the last arrangement back, without output; the restore's own changes are not written
again. At every orderly quit (⌘Q, Quit in the
menus, the update's restart, logout and shutdown: all end in `applicationWillTerminate`), before the shells close: each
shell's screen (`EngineTab.takeScreen`: the engine's own `write_screen_file` as VT, its temporary file taken from the link
it hands over, never opened, and deleted at once; plain text when that fails), then the session. A full-screen program's
screen (vim, less, a full-screen agent) is left out: the alternate screen is left first and what lies under it is read.
Nothing is written before the launch has read the last session, and nothing after the quit. Quitting with nothing running
asks nothing and saves all the same. The quit spends at most 3 s on the panes' output (`SessionKeeper.outputTime`; the
system gives a quitting app only so long at logout); panes after that come back in their place without their text. The
engine's file is mapped, not read: of a full scrollback only the newest part kept is touched. Measured with a full
scrollback (38,464 lines, 4.9 MB as VT): 24 ms in the engine and 116 ms to keep it in a debug build; in the
release app the whole quit of four panes, one with a full scrollback (120,000 lines written, 1.29 MB kept), took 46 ms. Turning the setting off deletes the session and every output file at once.

**Where.** `~/Library/Application Support/Zembil/Session/`: the folder 0700, `session.json` (versioned JSON,
`"format": "zembil-session"`, version 1, replaced in one step through a new file renamed over it) and one `pane-Q-T-P.out`
per shell with text (Q: eight letters new at each quit, so a session file left by an earlier quit never names a later
quit's files), all 0600. The folder is left out of backups (`isExcludedFromBackup`, Time Machine): a pane's text may hold a
token or a key printed in it, and the files wait there until the next launch. An agent run keeps nothing unless
`ZEMBIL_SESSION_DIR` names a folder.

**The output, kept and shown once.** Cleaned before it is written and again when it is read (`SavedOutput.prepare`, both
times): text, tabs and SGR colours and styles only; every other escape sequence, OSC (titles, links, notifications,
colours), DCS, BEL and C1 control is dropped, and a sequence cut short takes nothing after it with it. The engine's dump
writes blank cells it never filled as cursor moves (`CSI n C`; a program's CHA or CUP comes out the same way, measured) and
blank cells with a background as an erase and a move (`CSI n X`, `CSI n C`): both become spaces, so a right-hand prompt
keeps its gap and a coloured bar its colour; a row grows by them to 1,024 cells at most, and a move at the end of a row and
spaces at the end of a row with no style in force are dropped (a narrower pane wraps less). At most 10,000 lines and 4 MB a pane (the newest ones, the style in force at the cut carried over) and
32 MB for all of them, the tab on screen first. Restored text is handed to the engine before the shell starts and past the
side channel (`receiveReplay`): no event, no bell, no sound, no notification, no agent state, no tool mark, no smart-link
hint and no answer to a query come of it. Each output file is deleted as it is read; after the launch none is left, shown
or not (a failed tab, the setting off, a damaged or newer session file, a quit that died half way). A damaged or newer file
is ignored and deleted, never a crash. Limits of a file: 1 MB, 30 tabs, 16 panes a tab, nesting 16, folders of 1,024 bytes,
names of 200 characters; a tab with only the dashboard is no tab.

**Colours.** The engine writes the theme's palette as 24-bit colours, so restored text keeps the colours of the theme it was
shown in. Links (OSC 8) come back as plain text.

`ctl preview session state` (what would be kept, the folder, writes, waiting, the output files), `session text [TAB
[PANE]]` (a pane's text, plain) and `session alert quit|restart [LANG]` / `session alert close` (the alert with its box
ordered in for a picture: never modal, never key, no activation, no clicks; the answer gives its rectangle for
`screencapture -R`, a window capture of it comes out clear), agent runs only. Tests: `RestoreKitTests` (the file, versions, limits, folders, a volume that
does not answer, the output's cleaning, moves and cuts, permissions and backups, the keeper's timing, names and deletions,
the quit's time), `EngineKitTests/EngineScreenTests` (styles kept, the alternate screen left out, a right-hand prompt's gap,
the engine's file gone, restored text silent), `PtyKitTests/PrefillTests` (a real zsh: the line is put once and never run,
keys typed before the first prompt drop it, the user's own `zle-line-init` runs and is put back, the variable gone),
`SplitKitTests/RestoringTreeTests`, `TerminalPreviewTests/RestoreWiringTests` (what the app keeps, the folder of the program
in front, the quit with real engines, the alert's box counting only for the quit, the saved text cleaned as it is read, the
restored line's words), `SettingsKitTests` (the row, its fit in the 20 languages, the file).

## Public API

As in the contract, plus:

| Symbol | Use |
|---|---|
| `TabItem.detail` | right column of the list, such as "5 dk 44 sn" |
| `TabItem.Accessory.progress(Double?)`, `.done` | `nil` turns; `.text("%66")` still works |
| `TabStripView.cancelDrag()`, `isDragging` | |
| `ChromeView.mayDismissSurface` | return false while the surface needs Esc or clicks outside, e.g. while it records a key |
| `ChromeView.positionPreview` | real sizes for the miniature screens; without it they use the display's own proportions |
| `ChromeView.sheetCornerRadius` | corner of the panel; the surface follows it 8 pt further in |
| `ChromeView.shortcuts` | the texts in the tips |
| `ChromeView.handleKey(_:)`, `closeMenus()`, `refreshStyle()` | |
| `ChromeMotion` | slow motion, Reduce Motion, contrast and frame reports, for tests; `framesByHand(in:)` and `advanceFrames(_:in:)` step one window's springs by hand, also off screen (internal, for tests) |

Behaviour that changed: a tab is selected on mouse **up**, so a drag does not change the terminal on screen. The split button is hidden while `onSplit` is nil.

## Wiring

1. Give every `TabItem` a stable `id`. Without ids a tab is identified by its place, and drags cannot survive a change of the list.
2. `onMove(from, to)`: the strip has already moved the tab. Move the model the same way, then `update` as usual.
3. `onDragOut`: on `.began` of the selected tab, show another tab so that it can take the drop, and go back on `.cancelled`. After `.ended` call `completeDragOut(accepted:)`; without an answer the tab flies back after 1 s. Removing the tab with `update` before the answer counts as accepted.
4. `onSettings`: Zembil opens its settings window there (feat/v2-sw-wire, docs/v2/settingswindow.md), not a surface. A host that shows its own surface uses `presentSurface(view, size: 372 × wanted height)`: the chrome clamps the height to the panel minus 16 and draws the ✕, so a settings view in it needs `showsCloseButton = false`.
5. The theme: `chrome.apply(dark:)`. Accessibility settings are followed without help.
6. Esc and clicks outside arrive through a local event monitor. Test events sent with `window.sendEvent` go past it; use `NSApp.sendEvent`.

## Numbers

Measured on the M3 Max with other lanes and the owner's programs running.

| What | Result |
|---|---|
| Frames during a reorder drag with edge scrolling, built-in display, 120 Hz | 314 frames, mean 8.33 ms, max 8.34 ms, none late |
| Frames of the surface and the menus, opening and closing | 25 to 51 per run, max 8.33 ms, none late |
| Time until the surface is at rest | 0.43 s to open or close, strip 0.34 s |
| Demo process, visible, nothing moving | 0.00 % CPU over 2 × 10 s; no display link |
| One turning ring (8 steps a second) | 0.10 % in the process; WindowServer 14.8 → 17.8 % and 16.1 → 19.2 % |
| Text contrast on the glass in the key window, dark | chosen tab 5.5, lifted tab 5.1, second label 7.1, chip 9.0 |

The frame numbers are the intervals of the display link, not of what reached the glass. WindowServer's share includes everything else on the Mac, so only the difference of about 3 points means something, and only roughly.

## Known limits

- Glass is bright only in the key window. In a window that is not key macOS draws it flat and dull.
- Reduce Transparency was not tried: it is a system setting, and the owner was using the Mac. Glass is the system's own, so it should follow.
- Not tried: a real trackpad (phases, momentum, the give at the ends), a real middle click, VoiceOver, a second person's hand on a real mouse. All drags were events sent to the demo's own window.
- The demo fakes the light sheet; `SheetView` had no theme setter on this branch.
- Not confirmed, probably not so: the hover areas of + and of the tab counter might fill the whole panel. Since macOS 14 views do
  not clip by default, and `visibleRect` of a view in a chain that does not clip measured as the whole window, its own bounds not
  counted. If the window server took that literally for `.inVisibleRect` areas, + and the counter would count as hovered wherever
  the pointer enters the panel, their pills would light and their tips ("Yeni sekme", "Bütün sekmeler") could come up far from
  them. Against it: the owner uses the panel all day and has not seen it, and every hover control of the app (settings, About,
  the island) uses `.inVisibleRect` the same way. It cannot be checked without a real pointer: bring the pointer into the panel
  from outside, in the middle of the terminal, and look whether + lights. `TrackingPointer` in the PanelKit tests models both
  readings (`Clip.asReported`, `.toBounds`).
- The two files are long because new files in `PanelKit` belong to the body lane. `TabStripLayout`, `TabDragMachine`, the glyphs, `MorphSurface` and the position menu can move to files of their own unchanged.

## Demo

`tabs-demo [--size 1180x520] [--key]`, then `ctl tabs <command>`; the commands are listed at the top of `tabs-demo/main.swift`. With `--key`, `show key` makes the panel key only after 120 s without input and hides it at the first touch.
