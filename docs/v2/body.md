# v2 · body lane

The panel itself: geometry, resizing by hand, movement between positions, theme and corner radius live, and the clock all of it
runs on. Branch `feat/v2-body`. Files: `preview/Sources/PanelKit` (without `TabStripView`, `ChromeView`), `EngineKit`,
`GhosttyTerminalFixed`, `body-demo`, `Tests/PanelKitTests/Body*`, `docs/v2/body-scripts`.

## What exists

- **A hand on the panel** (`PanelPull`, one rule for each direction, `PullWay`). All four edges and corners pull, the empty part of the top bar carries. A pulled side moves alone; with ⌥ both move around the sheet's own middle, as in a macOS window, also when ⌥ comes or goes on the way. Then the panel is **free**: it stays as it was left, and the arrangement it came from keeps its size. A pull starts from where the sheet rests or will rest, so one that begins during a glide does not leave the other side half way. A press that slips is no movement: an arrangement carried less than 10 pt, or pulled less than 5, is what it was. Pulled and put back within one hold, it is too, and the free panel's place from before stays. The handles, marks and dividers of a split that reach into the top bar go before the carrying.
  - Magnets, 10 pt, with a tick: the width that centres the sheet, and for a carried panel the middle of the display in both directions and its sides. What begins on a magnet leaves it without a jerk.
  - The width sticks to the pointer, the height clicks from row to row on a short spring. Past a limit the sheet gives up to 10 pt and comes back. Limits: 28…100 % and never fewer than 40 columns × 6 rows, also with a huge font. A sheet that fills a direction has no room to be carried that way.
  - Only what was pulled gets a new percent; the rest keeps its own, or it would lose a row on a display with other rows.
  - Double click on the top or bottom edge or a corner: Tam, and the next one back to how the panel was, a free one too, also when Tam came from the menu. After a launch in Tam it is the free panel, if there is one: nothing else leads back to it.
  - When a size glides (the slider), the still side stands still: the middle goes half as far as the size and counts as arrived at half the distance (`Spring.scale`).
  - The settings' miniature is the same `PanelPull` on a small screen (`PanelPlacement`).
- **Grip.** A drop of glass that appears at the edge under the pointer, slides along the outline, all the way round, and bends around the corners. The pulled edges lie in the empty margins around the grid (11 pt, 8 pt above the tabs, corners 34 pt), never on text and never on the tab capsule; whatever the chrome puts into a margin goes first. System resize cursors.
- **Readout.** Glass capsule with columns × rows, from the engine when `gridSize` is set.
- **Arrangements.** Üst, Orta and Tam (`PanelPreset.arrangements`) are shortcuts: each brings the panel to its own place and size, whatever a hand did before. While the panel is free none of them is chosen, in the menu and in the settings. The panel glides from the frame on screen to the new one. Show, hide, glide and pull are springs on one clock and interrupt each other with position and speed kept; a change of arrangement during the drop changes where the drop goes. Reduce Motion: cross-fade.
- **Sizes** in percent of the display's usable area, so the same setting fits both displays. A free panel also has a place: `PanelSize.place` and `drop` say where it stands from side to side and up and down, in percent of the room its size leaves free (0 left and top, 50 middle, 100 right and bottom), so a panel at a side stays there at any size and on any display. The arrangements have none of their own (`PanelPreset.placed`). Stored as `size.<arrangement>` = [width, height], as 1.0.1 did, and `size.free` = [width, height, place, drop]; 1.0.1 does not know `free` and shows Üst.
- **The Dock** lies above the panel (level 20, the resting panel 3), so the usable area ends beside a Dock that is always visible (`DockRoom`, from `NSScreen.visibleFrame`); one that hides takes nothing, and neither does one that a full-screen app has sent away: macOS still counts its room there, but the Dock's window is gone from the window list (`DockRoom.isOut`; asked only when there is room to take, 0.5 ms). A change while the panel is out: with `didChangeScreenParameters` (tried on macOS 27.3: the open panel is at its new place 0.1 to 0.2 s after the Dock moved, showed or hid), and at the latest when the panel gets the keyboard, because macOS does not promise that notification for the Dock. When the space changes the panel looks twice, at once and after half a second: on the way into a full-screen app the Dock's window is back for a moment just when the word comes.
- **Points and percent.** Points ↔ percent round-trips exactly for every size that can be shown.
- **Theme** live: background, blur or glass, rim, shadow, grip, readout, black ink. Dark themes drop out of the notch in full black, light ones only with a black head of 30 pt. Displays without a notch have no ink.
- **Corner radius** 14…34 live. Blur mask, rim and shadow are images cut in nine, so a new radius costs one redraw and a moving sheet none. `PanelMetrics.concentric(_:inset:height:)` gives the radius of things inside.
- **Engine.** Theme, opacity, font, size and line height reach every open surface, hidden tabs too, without a restart.
- **Symbols the font lacks** (▱ ▰ ⎿ ※ ⧉ …) are pinned to one font each, whatever was drawn before them: libghostty's own first pick when its glyph fits the cell, else one that fits. Claude Code's workflow bar (▱) no longer runs together in Fira Code. See "Symbols the font lacks" below.

## API

`docs/v2.md` fixes the base. Added:

```swift
// BodyPanelController
public var cellSize: CGSize                       // one character in points; heights snap to it
public var onThemeChange: ((PanelTheme) -> Void)? // for parts with their own palette
public var isMoving: Bool; public var restingRect: CGRect
public var wantsShadow, pacesDisplay, resizesWindowEveryFrame   // the last two only for measurements
public var isCarried: Bool                         // held by the top bar: its place changes, not its size
public var isHeld: Bool                            // a hand has an edge or the top bar
public func hide(byItself: Bool = false)           // byItself: nobody sent it away; with leavesEdge it leaves an edge
public var leavesEdge: Bool                        // off until the app turns it on, from the setting
public var isEdgeOut: Bool; public var edgeSide: EdgePlace.Side?   // the edge stands; for everything else the panel is hidden
public var isFullScreen: (CGRect) -> Bool          // an app has this display for itself: no edge there
public func clickEdge(); public func pointAtEdge(_ over: Bool)     // synthetic pointer, the edge's window only
public func show(makeKey: Bool = true, behind: NSWindow? = nil)   // behind: comes down under that window and is not raised;
                                                                  // from the edge, if one stands on the display it goes to
public func sendPull(_ phase: NSEvent.EventType, at: CGPoint, modifiers: …, clicks: Int)  // synthetic pointer, our window only
PanelSize.clamped, PanelPreset.defaultSize, PanelArea (frame, grid, fitted, percent, points, grip …), PanelGrip, ResizeEdge, PanelPull
PanelMetrics.concentric(_:inset:height:), cornerRadii
// EngineTab
public var grid: (columns: Int, rows: Int)?; public var cellSize: CGSize?; public var onCellSizeChange: (() -> Void)?
// EngineFont
public init(family: String, size: Float, lineHeight: Double)   // lineHeight 1.4 = 1.4 × the font size
```

Wiring:

```swift
panel.sizes = stored; panel.onSizeChange = { preset, size, finished in if finished { store(preset, size) } }
panel.gridSize = { currentTab.grid }
tab.onCellSizeChange = { panel.cellSize = tab.cellSize ?? panel.cellSize }   // also when the selected tab changes
panel.setTheme(panelTheme); EngineAppearance.apply(theme: engineTheme, to: engine)
```

`primeFrames` is 0 by default now: the first frame is made after the turn of the run loop that took the keyboard anyway.

## Leaving with the keyboard

Settings → Panel, "When you switch to another app": the panel stays open, leaves an edge, or hides. Two values say which, both in
settings files: `hideOnFocusLoss` (off by default: it stays) and `edgeOnFocusLoss` (on by default: when it goes, it leaves an
edge). It goes when the keyboard goes to a regular app (`activationPolicy == .regular`). A user's wish, 2026-12-24. While it is
to stay, nothing is watched; else only while the panel is out.

**What macOS tells** (27.3). The panel is non-activating, so the app in front stays the active one while the panel has the
keyboard, and a click back into its window tells of no activation: the panel only stops being key. The same happens when
Spotlight or a password prompt takes the keyboard. Who has it, macOS says only to an app with the Accessibility permission,
which Zembil does not ask for. What it says to everybody: our own key window, the app that comes to the front, that a button
went down in another app, and the list of windows on the screen with their owners (0.3 ms). `NSApp.isActive` is no help
(`docs/m0/panel.md`, Q4).

`FocusAway` is the rule, events in and an action out; `FocusWatch` hears macOS and carries the answer out.
`AppController.focusSettingChanged` hands the two values on: the first turns the watch on, both together the edge
(`BodyPanelController.leavesEdge`).

| The keyboard goes, and … | The panel |
|---|---|
| a button went down in a regular app's window (the desktop too) | goes when the button is up |
| a button went down in a helper's window: a banner's reply field, the character viewer, a launcher that was open already | stays, until the next click or app |
| a regular app comes to the front (⌘-Tab, the Dock, a Space) | goes |
| neither within 0.15 s, and a new window of something that is no regular app stands there (Spotlight, a launcher, a password prompt) | stays, until the next click or app |
| neither, and the Dock's own windows stand there (⌘-Tab's row, Mission Control, a stack) | is asked again every 0.25 s until they are gone; goes after 20 s, when they are there for good (the Dock or Stage Manager's strip shown after the panel) |
| neither, and nothing stands there (⌘-Tab to the app in front) | goes |
| another window or a menu of Zembil has it | stays; it goes when the keyboard goes on from there |
| the screen is locked, a helper is in front | stays; the same app in front again afterwards changes nothing |

- **Dragging a file in.** The press in Finder takes the keyboard at once, but nothing is decided before the button is up: over the
  panel it stays, for the drop, anywhere else it goes. A stack of the Dock and a helper's shelf are no different from Finder. A
  drag is 10 pt or more: a click on ⌘-Tab's row or in Mission Control, which lie over the panel, is none. While a hand has the
  panel or a tab, nothing is decided either. The button is asked for every 50 ms while it is down, because a drag may swallow
  its way up.
- **Coming down.** An app that comes to the front meanwhile was on its way before the hotkey and does not by itself send the
  panel back up. A click beside the panel does, once the panel stands. If the keyboard was with the panel and is gone when it
  stands, the windows are looked at as in the table.
- **The hotkey at that moment** (also the island and the menu, `AppController.togglePanel`) does nothing for 0.3 s after the
  panel began to go by itself: it meant the same.
- **Coming back** is the hotkey's, the menu's and the island's, as ever, and the edge's where one stands. Only when the panel
  went by itself while the settings window was open does it come back with that window, behind it and without the keyboard, so
  that a setting is seen at work.
- **What stands there** are windows that came since the panel got the keyboard. Banners, the volume and an input method's
  windows do not count: they come and go without taking the keyboard. A click says more than the look, so after a click in a
  helper's window nobody looks. The menu bar, Control Center's items in it, the Dock and the desktop's widgets are no helpers
  (`FocusWatch.spot`).

Measured with two processes and no key window (macOS 27.3): a helper's new window is in the list 18 ms after it was ordered
in, with its owner's policy; `NSWindow.windowNumber(at:)` finds another process's window and looks through one that ignores the
mouse; one look at the list takes 0.34 ms. A click on the desktop with the panel key takes the keyboard first and is told
second (`docs/v2/zembilpanel.md`). Not tried by a program, because it takes the keyboard from whoever sits at the Mac:
Spotlight and other launchers, the password prompt, lock and unlock, ⌘-Tab, Mission Control, a change of space, a drag from
Finder. Where macOS leaves the keyboard with the panel, the panel stays.

What it cannot tell apart: an app in front already that is opened again through Spotlight looks like Spotlight closed with Esc,
and the panel stays until the next click. The same goes for ⌘-Tab from a menu bar app's own window back to the app from before.

In an agent run: `ctl … focus on|off` and `focus edge on|off` are the two values; `show nokey`, then `focus taken`, `focus lost`,
`focus pressed [helper]`, `focus released [here]`, `focus front PID`, and with the edge there `focus edge press`, `focus edge over`,
`focus edge away`; each answers with the state and the edge's side. `state` has `edge` and `slide`. Tests: `FocusAwayTests` (the
rule as a table), `FocusWatchTests` (a made-up Mac), `PanelEdgeTests`, `NotchKitTests/FullScreenTests`,
`SettingsWindowSectionsTests.theLeavingRowIsTheSetting`, `FocusWiringTests` (from the values to the panel). Pictures of the edge
and the way there: `ZEMBIL_EDGE_ART=/tmp/edge swift test --filter PanelEdgeArt`.

### The edge it leaves

Gone by the rule, the panel slides sideways until 12 pt of its own side are left at the side of its display, and a click on them
slides it back with the keyboard (`PanelEdge.swift`). Sent away on purpose it goes whole into the notch.

**An edge means that the panel is hidden.** `wantShown`, `onWillHide`, `onSettled(false)`, the sounds, the mascot, the menu's Show
and the settings window all see a hidden panel, and none of them knows of the edge.

| With the edge there | What happens |
|---|---|
| a click on it, the hotkey, the island, the menu, a new tab: any `show()` with the pointer on its display | the panel slides back from it |
| the same with the pointer on another display | the panel drops from that display's notch, the edge fades out |
| the settings window, open when the panel left, gets the keyboard | the panel slides back behind it, on the edge's display |
| `hide()`, the last tab closed, "Hide" or "Stay open" chosen | the edge fades out; nobody hears of a second leaving |
| the pointer over it | it comes out 4 pt, its grip gets stronger, its tip says "Show Zembil" |
| the Dock, the panel's size, arrangement or font size, or the display's size change | it moves at once, the side is chosen again |
| its display goes | it goes too |
| an app in full screen | it is not over it, and a panel that leaves over one leaves none |

- **Turned round.** A click on the sheet while it slides away, or the hotkey after its 0.3 s, brings it back from where it is.
  Sent away while it slides in, it folds into the notch from there. The strip looks finished a moment before the edge's window is
  there, so a press on the leaving panel is used up by this (`BodyPanel.onPressWhileLeaving`): else the panel would take the
  keyboard and be gone. The drags and the release of that click go with it, because the terminal saw no button go down.
- **The side** (`EdgePlace.side`). The left. At the right there are the scroll bars of the windows behind it and the desktop's
  icons. Only a panel whose middle lies in the right third of the display goes to the right. Never the Dock's side, also when the
  Dock hides: it would come out over the strip just when the pointer goes for it. A hidden Dock takes no room, so its side comes
  from its own preferences. A display beside this one changes nothing.
- **A window of its own.** The panel's window is as wide as the display and is ordered out like any hidden panel; its engine rests.
  The edge's is 16 pt wide and never moves for the pointer; the 4 pt it does not use are clear, so a click there is the app's
  below.
- **Opaque.** The theme's colour, whatever the backdrop and the opacity are: 12 pt of blur over a wallpaper look like dirt, and a
  blur that is always there costs all the time. While it stands nothing in it runs.
- **Becoming it.** From 70 % of the way on `PlainSheetView`, an opaque sheet with the grip on it, fades in over everything in the
  panel, and the shadow turns into its close part. From 95 % on the sheet looks like the edge, so nothing of the text is ever in
  the strip.
- **The swap is one turn of the main loop.** The edge's window comes and the panel's goes, or the other way round, with nothing
  that flushes between the two orderings: no `Task`, no delay, no `CATransaction.flush()`. Then no frame shows both or none of
  them; with a flush or a wait every one did. The panel takes the keyboard after both.
- **Its window's flags.** `.canJoinAllSpaces`, `.stationary`, `.ignoresCycle`, `.fullScreenNone`, level `.floating`, never key,
  `canHide` off: when the app gets hidden, as by "Hide Others" in another one, the edge would go and still count as standing. Two
  things must never be touched: `ignoresMouseEvents` (once true and then false, a window takes clicks in its clear parts too,
  `docs/v2/capsule.md`), and the tight frame of its shadow, because the mascot takes a window over the whole display for an app in
  full screen (`MascotEnvironment.isCovered`).
- **Whether an app in full screen has the display** says `NotchIsland.isFullScreen(on:)`. What the app in front asked macOS for
  holds wherever that app is, so there must be no menu bar on this display either, and a window of another app over all of it:
  with a menu bar that hides itself no display has one. The panel's own shadow is such a window while it is out and does not
  count, nor does the Dock's.
- **Over an app in full screen the Dock is away**, and the edge is not seen. The Dock's room is not looked at then, or the edge
  would be on the Dock's side when the user is back.
- **Reduce Motion.** The panel fades out where it is, then the edge fades in, and back at the same time. Under the pointer only the
  grip changes. How the panel set out counts: turned on in the middle of a slide, it does not make the strip that is there
  already fade in.
- **Whole points.** A font can have a cell of half a point. The edge is rounded like a sheet at rest, and so is the height of the
  sheet on its way to the side and back.
- **Known limits.** With Stage Manager's hidden list the left side of the display calls that list too. A file dropped exactly on
  the strip does not reach the app below. With a menu bar that hides itself, an app in full screen on another display and an
  ordinary window that fills this one, the panel takes that window for the one in full screen and leaves no edge.

## How the window moves

The panel is as wide as the display and starts at its top edge. Its top left corner never moves, its bottom edge moves at most
twice per movement (down before, up after). The sheet inside moves as layers. Our own shadow lies in a second window below, which
ignores the mouse; the panel's empty pixels are fully transparent, so clicks beside the sheet go to whatever is there.

Three motions combine: *rest*, the frame the open sheet has; *drop*, which unfolds it out of the notch; *slide*, which carries it to
the side where its edge stays, and back. The slide moves the resting frame before the drop unfolds it, so a sheet that folds away
in the middle of a slide needs no rule of its own. The sheet keeps its size on that way and the window's own end cuts it at the
display's side. In a drop the panel is raised over the menu bar; in a slide it is not, or it would jump over the menu bar and the
Dock just as the user moves on. A spring of 0.30 s with damping 0.90: over 1704 pt it is 95 % of the way after 200 ms, within a
point after 325 ms and at rest after 492 ms.

Compared with a window that is resized in every frame (`drag.sh`, `roomy off`, two runs each, three pulls and three glides per run,
built-in display):

| | window large from the start | window resized per frame |
|---|---|---|
| pulls: main loop turns over 8.3 ms | 7 of 986 frames | 13 of 992 |
| glides: turns over 4 ms | 17 | 57 |
| glides: turns over 8.3 ms, longest | 0, 6.6 ms | 6, 17.9 ms |

Resizing per frame is not a disaster, but it costs frames in the glides. The window stays large. Checked with
`preview-probe scan` on both displays: below the sheet, in its shadow, beside it and in the menu bar no point belongs to our
windows.

## Late frames: what they were

M0 counted intervals of the display link. With xctrace (`Display` instrument, works headless, `body-scripts/trace.sh`) one can
see when the window server composites and what the panel shows. Four different things came out:

1. **Half rate.** A tiny test window without Metal and without a terminal (40 × 60 pt, one layer) has the problem as well: in 13 of 41 movements after a pause the display went down to 60 Hz and stayed there, while the display link went on calling at 120 Hz. In all these cases the second display was being composited about 2 ms before ours: a page was animating there at 60 Hz. With a distance of 4 to 5 ms the rate stayed at 120. Range of the link, keeping a link alive, committing later and a timer of our own changed nothing (measured one at a time). An animation that the window server runs by itself did: 0 of 24.
2. **Two frames in one composite, none in the next.** Our commit and the composite fell into the same millisecond (both 1…3 ms after the refresh), and their order changed from frame to frame. Shifting the commit to 4 ms after the refresh ended it.
3. **The one interval of 12.5 or 20.8 ms at 85…125 ms** that M0 reported as the late frame. The display does not skip anything there: after a pause the link runs half a refresh beside the real one and corrects itself. Our clock ignores that.
4. **A costly frame half way through**, when the chrome's glass became visible for the first time. It is laid out from the first frame on now.

Memory of the hidden engine was not the reason: the main thread was idle in all late intervals of the baseline.

All of it is in `PanelKit/Pacer.swift`: a strict timer that takes its phase from the link, starts each frame as early as the last
ones needed, and runs a 1 × 1 pt animation on the window server for as long as something moves.

@@LATE@@

## Resizing: what it costs

`drag.sh`, built-in display, two runs, three pulls each (corner, left, bottom) with a screenful of text. A turn of the main loop
over 8.3 ms is a missed frame at 120 Hz.

| | now | terminal drawing on the main thread, as before |
|---|---|---|
| turns over 8.3 ms in the pulls | 7 of 986 frames | 96 of 879 |
| glides | 0 | 5 |
| same, second and third pull only | 0 of 604 | 19 of 555 |

All 7 fall into the first pull of the process. One of them, 43…46 ms, is AppKit loading its text cursor and Writing Tools
libraries at the first click into a text view of the process (seen with `sample`; `dlopen` below `NSTextInputContext activate`).
It happens once per start, at the first click, whatever that click is for.

Two changes made the difference. Ghostty's layer drew itself on the main thread whenever its size changed and waited for the GPU
(patch 5 in `GhosttyTerminalFixed/PATCHES.md`); now its render thread does it and the old picture stays unscaled at the top left
until then. And the digits of the readout are ready-made images; rolling digits from SwiftUI cost more than the terminal.
While an edge is pulled the grid changes at most every 28 ms, the sheet itself in every frame.

## Symbols the font lacks

The owner's report (Fira Code): the boxes of Claude Code's workflow progress bar run into each other; Menlo is fine. The bar is twenty ▱ (U+25B1). Fira Code lacks ▱, so libghostty draws it with a fallback font, and which one depends on what was drawn before (Ghostty e92100b, `CodepointResolver.zig`, `Collection.zig`, `discovery.zig`):

1. For a codepoint the font lacks, libghostty first asks the fonts it already holds, in load order: its own JetBrains Mono and Symbols Nerd Font, Apple Color Emoji, then every fallback found so far.
2. Only when none has it does it search the system: monospace first, then the most glyphs. For ▱ that is Menlo, one cell wide.
3. Claude Code draws ⏺ (U+23FA) before the bar. Only STIX Two Math has ⏺, so it is loaded, and from then on it answers ▱ too.
4. libghostty scales a fallback to the font's x-height and shrinks it to the cell only in its "symbol" blocks (Arrows, Dingbats, Misc Symbols, Enclosed Alphanumerics, emoji, private use). ▱ is Geometric Shapes, so STIX Two Math's ▱ is drawn about two cells wide.

Menlo has ▱ itself, which is why changing the font helped; PT Mono and Courier New lack it and show the same thing. libghostty has no option to fit these glyphs, so `SymbolFallback` (EngineKit) writes `font-codepoint-map` lines into both engine configs (the app's and the benches'). A map entry is asked before the loaded fonts, so the symbol no longer depends on order:

- It covers the codepoints the chosen font lacks in Geometric Shapes, Misc Technical, General Punctuation, the math and supplemental arrow blocks, Misc Symbols and Arrows, Control Pictures and Geometric Shapes Extended.
- Each one gets libghostty's own first pick (the font a fresh terminal uses) when that glyph, scaled the way libghostty scales it, stays inside the cell at 1× and 2× (two cells for the wide 〈 〉). So ▱ ▰ get Menlo, ※ Monaco, ⏵ STIX Two Math: what a fresh terminal shows.
- Otherwise the first candidate that fits: Menlo, Monaco, PT Mono, Courier New, Andale Mono, STIX Two Math, Apple Symbols, STIX Two Text, Lucida Grande, Geneva, Zapf Dingbats. ⎿ gets STIX Two Math (libghostty's own pick, Hiragino Sans, runs over). When nothing fits, the one that spills least: ⧉ gets Apple Symbols.
- A mapped font also answers later codepoints it has, ahead of libghostty's own search. So a font that has a script the chosen font lacks (中 한 か ก ب א क …) is named only when libghostty picks that same font for the script anyway. Arial Unicode MS (every script) is therefore never named; neither are Hiragino Sans or Apple SD Gothic Neo.

The map leaves these alone:

- glyphs the font has (Fira Code keeps its own glyphs and ligatures)
- what libghostty draws itself (box drawing, blocks, braille, legacy computing, powerline) or takes from its own JetBrains Mono and Symbols Nerd Font (⏻ ⌘ ⎋ △ ▸ ⋯; checked against the fonts in `libghostty.a`)
- the blocks libghostty already shrinks to the cell (→ ❯ ✻ ✗ ★ ☐ ①)
- every emoji-capable codepoint (⏺ ⏸ ◼ ▶ ⤴ ‼): a map entry ignores U+FE0F and would turn "⤴️" into a black-and-white arrow. These keep libghostty's own choice. ◼ ◻ ▪ ▫ can still come from STIX Two Math after ⏺ and run a little into the next cell.

For Fira Code at 14 pt that is 846 codepoints in five fonts (Menlo, Monaco, Courier New, STIX Two Math, Apple Symbols), down from 1645 in seven fonts (with Arial Unicode MS) in the first version.

| Measured off screen, real engine (`EngineKitTests`) | Without the map | With it |
|---|---|---|
| The owner's bar after ⏺, Fira Code 13 and 14 pt, 1× and 2× | each ▱ about a cell into the next | 0 px |
| ▱ ▰ in every offered font, normal and bold | 0 px when drawn first | 0 px in any order |
| ※ after ⏺ (STIX Two Math), PT Mono / Fira Code | spills | ≤ 1 px (Monaco) |
| ⧉ Fira Code / PT Mono / Courier New, 14 pt | about a cell | 5 / 4 / 2 pt (no font on macOS has a narrower one) |
| 中 한 and every script a mapped font has, after one symbol of every mapped font | | same pixels as a fresh terminal |
| ⤴ ⤵ ⏺ ⏸ ▶ ‼ + U+FE0F | colour | colour |

Cost, release build: the first map takes about 75 ms (it reads the installed fonts, once per process), each later one about 15 ms. The app builds the maps for the chosen font at every slider size off the main thread at launch and after a font change; the main thread only waits when it asks before that is done. A config change reaches open surfaces too: libghostty rebuilds the font grid, and the map is part of its key.

## Other measurements

| What | Value |
|---|---|
| CPU, open and still, 12 s | 20 ms (0.17 %), both displays |
| CPU, hidden, 12 s, and before the first opening | 0 ms |
| Memory footprint, hidden | 32 MB (built-in), 34 MB (external); 312…363 MB while open and being resized |
| Theme and font, three tabs of which two are hidden | each shell was asked by OSC 10/11/4 and `stty size` after `gun`, Menlo 18 × 1.5 and `tokyo`, Fira Code 14 × 1.4: same answer from all three, no restart |
| Limits with real pulls | 28 % wide, full size, and 40 × 6 with a 40 pt font |

## Scripts (`docs/v2/body-scripts`)

| Script | What |
|---|---|
| `trace.sh <bin> <dir> <n> <hidden s> [setup…]` | openings with xctrace: new frames on the glass, one recording of 5 s per opening. The tables above come from its first form, which recorded all processes for up to a minute |
| `record.sh <pid> <s> <dir>` | one recording: at most 10 s, our process only, the raw `.ktrace` deleted afterwards (owner's rule). **Never call `xctrace record` directly**: it leaves the raw file in `$TMPDIR`, 60 MB and more per second |
| `late.sh`, `late.py` | the same by display link, as in M0 |
| `drag.sh`, `busy.py` | pulls and glides, main-thread load |
| `engine.sh` | theme and font on three surfaces, asked from inside the shells |
| `shot.sh <bin> <log> <plate> <steps>` | captures over a neutral picture |

body-demo listens on `body`; its commands are listed at the top of `DemoControl.swift`.

## Known problems

- The display link itself still reports a gap of 12.5 or 20.8 ms in about a quarter of the openings. Anyone who measures with M0's method sees no improvement there; see point 3 above.
- All traces are from this desk with the external display attached and busy. Without it cause 1 should not appear; not measured.
- The end of a hide has one turn of about 30 ms, after the sheet has left the screen: the engine gives its memory back.
- Resize cursors were checked by code path only. They need the real pointer, and the owner was using it. The same goes for pulling with a real mouse: all pulls were synthetic events to our own window.
- While an edge is pulled, text that does not fit yet is cut at the edge for up to 28 ms until the engine has reflowed.
