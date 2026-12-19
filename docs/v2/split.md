# v2 · split lane

Split view of any depth: the tree (`SplitTree`), the view that shows it with real terminals (`SplitHostView`), and `split-demo`.
Branch `feat/v2-split`. Files: `preview/Sources/SplitKit`, `preview/Sources/split-demo`, `preview/Tests/SplitKitTests`.

## What exists

- **Tree.** Pure value. Insert at a pane edge or at the edge of the whole tab, insert a whole tree, remove, move, swap, focus, zoom, ratios, equalize, neighbour by geometry, JSON round trip (damaged input is repaired, duplicate panes are refused).
- **Dividers.** 1 pt hairline, 11 pt grab area, a glass bead under the pointer and light along the line. Dragging moves only the two sides of that divider; panes that reach 20 × 4 push the next one and come back when the hand does. Light magnet (5 pt) in the middle and level with other dividers, ⌘ switches it off. At the limit the bead gives a few points. Escape puts everything back.
- **Double click on a divider** divides its own row or column evenly. `SplitTree.equalize()` is the other one: same area for every pane of the tab.
- **Handle** at the top centre of a pane, with the **close mark** to its left. Drag: the pane in hand is a glass capsule with its name; double click: zoom. When they show and what the pointer looks like: [Pane chrome](#pane-chrome).
- **Drop preview.** One glass plate that flows from target to target, with a light inside that follows the pointer and a label ("Sağa böl", "En alta böl", "Sağa taşı", "Yer değiştir"). The plate covers the half of the pane under the pointer. 26 pt along the outside mean the whole tab. The centre swaps when a pane of this tab is dragged; for a tab the nearest edge counts everywhere. Moves that change nothing and splits without room are not offered.
- **Zoom.** The pane takes the whole tab. A small glass map of the layout appears top right while the pointer moves; a click on it goes back.
- **Motion.** Every edge is a spring; shared edges have identical springs, so tiles touch in every frame, also when a movement is reversed half way. New panes grow from their edge or out of the plate. Reduce Motion: cross-fade only. In a hidden window everything is at its end at once.

## How the terminals behave (measured in split-demo, Ghostty e92100b)

- Moving a view to another superview or to another `SplitHostView` keeps surface, shell and scrollback. Checked: a terminal went to a second host and back, its text was there and it answered a new command.
- After a resize the old picture stays unscaled at the top left until the new one is there; nothing is stretched.
- Each redraw waits on the main thread for the graphics processor, and the wrapper redraws twice per size change. With the size following every point of a drag, 58 % of the main thread was waiting. So **terminals are sized in whole cells** and the tile around them moves freely: 20 %.
- For animations the terminal gets its final size once at the start. When lines wrap differently the old picture fades out in 90 ms.

## Numbers

MacBook Pro M3 Max, release build, four panes full of text, other lanes building at the same time (load 5 to 9). Late = the display link came more than 1.5 intervals after the one before; this counts callbacks on the main thread, not frames on the glass.

| What | Built-in, 120 Hz | HP, 60 Hz |
|---|---|---|
| Divider there and back for 3 s, 4 runs | 8, 4, 13, 8 late of about 383 each, longest 20.8 ms | 0 late of 782 |
| Same for 1 s while four Python processes run in the panes | 24 late of 128, longest 16.7 ms | 0 of 76 |
| Same before whole cells (4 s, with `sample` running) | 161 late of 298 | — |
| Split, close, zoom, swap (9 in a row) | 7 late of 568 | 0 of 285 |
| Duration of one of these movements until rest | 528 to 558 ms | 521 to 562 ms |

| Size signals a shell gets in a one second drag, 170 pt there and back | |
|---|---|
| Every point of the drag, no limit | 27 |
| Whole cells (what is built) | 21, 22, 12, 9 in the four panes (120 Hz) · 25, 23, 16, 13 (60 Hz) |
| Whole cells and at most one per 80 ms | 12, 12, 8, 7 |

Counted by a SIGWINCH handler inside the panes. Ghostty itself joins size changes that are less than about 25 ms apart. With 0, 40 and 80 ms between signals the prompt was in every captured frame (60 fps video, neutral prompt and the owner's own), so the simplest is built: no limit of our own.

Animated split, close, zoom, swap and move: one size change for each pane that ends in another size, none for the others (a new shell gets two, its start size and the real one). Idle: the process used no measurable CPU time, shown (6 s) or hidden (5 s). Memory with four panes: 332 to 358 MB footprint.

## API

`docs/v2.md` fixes the base. Added:

```swift
enum DropTarget { … case swap(PaneID) }                      // from outside it means the same as .pane(id, .right)
SplitTree.zoom(_:), focus(_:), ratio(at:), setRatio(_:at:), equalize(at:), moveDivider(at:to:in:minimum:), layout(in:…), minimumSize(pane:)
SplitHostView.style: SplitStyle                               // isDark, background, dimmedAlpha, padding
SplitHostView.cellSize                                        // one character in points, from the terminal's own report
SplitHostView.bleed                                           // how far the sheet goes on beyond the view
SplitHostView.paneTitle, minimumSize, focusCurrentPane(), onVisiblePanesChange, onPacing, reduceMotionOverride
SplitHostView.dropTarget(atWindowPoint:moving:)               // moving: the pane in hand when it is from this tab
SplitHostView.completePaneDrag(accepted:), cancelDrag()
SplitHostView.claimsPointer(atWindowPoint:), claimsPointer(over:atWindowPoint:)   // the pane chrome's strip, for a terminal under it
SplitHostView.paneChromeDepth                                 // 22 pt: how far below a tile's top the chrome takes clicks
SplitHostView.paneChromeReach                                 // 34 pt: how far below a tile's top the pointer brings the chrome out (pack9)
host.paneContentInset                                         // the least room between a tile's top and its pane's view (bleed or padding)
```

## Pane chrome

The handle and the close mark of a pane (shell or the agents' dashboard, every pane of a split alike; a lone pane has none).
Code: `SplitKit/PaneChrome.swift` (geometry, the pure `PaneChromeHover`, the springs, `PaneCursor`) and `SplitControlsView`.
Tests: `PaneChromeRootCauseTests`, `PaneChromeTests` (SplitKitTests, over `PaneRig` and `PanePointer`, AppKit's tracking and
cursor model, both orders of its events and three readings of a tracking area: `visibleRect` as reported, the view's own
bounds, and its bounds cut by every view above as before macOS 14), `PaneChromeSheetTests` (the rig inside the real
`SheetView`, with the tab capsule and the resize grips on top) and `PaneChromeClaimTests` (SmartBench, the real engine).

- **Zone.** 137 × 38 pt centred on the pane's top edge: from 4 pt above it to 34 pt below, 68.5 pt to each side. It holds the
  strip below with a margin of about 14 pt at the sides and 12 pt under it. Entering it opens that pane's chrome (and closes
  another's at once); moving inside never closes it. Open for the owner: the base showed the bar anywhere in the upper part
  of a pane (up to 120 pt down); the zone is centred and smaller, calmer but harder to find on an unfocused pane. The other
  way would be a full-width top band (about 34 pt) that shows the quiet bar, with only the centred zone opening the capsule
  and the mark.
- **Strip.** What the chrome owns: the close mark, the 5 pt gap and the handle, x from 54.5 pt left of the middle to 36 pt right
  of it, y from 2 pt above the top to 22 pt below, but never above the sheet's inside: in the top row the tab capsule lies
  right above and takes its own presses, so there the strip starts at the pane's top. Left of the middle of the gap a press
  closes (only once the mark is there), right of it a press takes the pane. A press goes to the chrome even where the
  terminal's first row lies under it. `SplitHostView.paneChromeDepth` (22) is what a pane's content reads to keep its clicks
  below the strip.
- **Grace.** Leaving the zone closes the chrome 0.5 s later; coming back before that cancels it, and nothing blinks. Chosen
  in the middle of 0.4–0.6 s: a trip of a hand that slipped is forgiven, a pointer that went to work is not followed by a
  handle for long. Pressing the handle or the mark holds the chrome until the button is let go, wherever the pointer goes;
  then the pointer's place decides, with the grace.
- **Motion.** Fade in 0.14 s (spring response), out 0.22 s, the bar opens into the capsule in 0.2 s and rises 2 pt into its
  place; the place it can be taken from never moves. Reduce Motion: no fade, it is there or not. The grace runs on a timer of
  its own (common run loop modes, so it also ends during a scroll or a menu), nothing ticks while waiting.
- **Quiet hint.** The focused pane (the zoomed one when zoomed) keeps the closed bar at half the bar's strength and no mark;
  the others show nothing until the pointer comes.
- **Pointer.** Over the handle the open hand, the closed hand while it is pressed and dragged; over the close mark and the gap
  left of it the arrow (macOS convention: buttons and window controls keep the arrow, the hand is for links); on the 7 pt
  middle of a divider the resize arrows, also where a handle of the pane below lies; the zoom map the pointing hand. The shape
  is set on every move over these, not only when it changes, and also handed to AppKit as cursor rectangles that lie exactly
  where the presses go and do not overlap (where two dividers meet, the first in the layout wins, for the shape and the press
  alike). They are given again only when the geometry changes, never at the end of a fade. Leaving them, the arrow comes
  back once, only if the shape was still ours. A move sets a shape only where a press would come to the controls (the
  window's hit test): where another view lies on top, the tab capsule, a surface of the sheet's chrome or the sheet's resize
  grips, the shape is that view's. The grips own their 11 pt bands along the sheet's sides and bottom (`PanelMetrics.resizeBand`),
  so the dividers' ends there are theirs, press and shape; beside the bands, in the rest of the margin, the divider is still
  ours. The zoom map has no cursor rectangle: it comes with a move and goes when the pointer rests, and giving the rectangles
  again each time would throw the shape over the text under a resting pointer; its pointing hand comes from the moves.
- **Above the grid.** A top-row pane's handle, mark and zone hang into the sheet's margin above the host's bounds, and the
  controls stick out of the host to cover them. Whether AppKit cuts the tracking area of such a view cannot be asked (since
  macOS 14 views do not clip and `visibleRect` says the whole window; before, an area was cut by every view above), and the
  real pointer is not ours to try it. So that band has a tracking area of its own, with its own rectangle, on the window's
  content view, whose bounds hold it under every reading. It follows the host when the host or any view above it moves
  (frame and bounds notifications up to the content view; the sheet growing around its middle moves the grid without a
  layout of the host), goes while the host is hidden (another tab) and moves with it to another window. Where one of the
  two areas loses the pointer while it is still inside the controls, that is a move, not a leave. Cursor rectangles need no
  such help: AppKit does not clip them by the views above (`addCursorRect(_:cursor:)`).
- **The terminal under the strip.** `SplitHostView.claimsPointer(atWindowPoint:)` (and the static one that finds the host
  above any view) answers whether the strip of some pane lies under a point. The app gives it to each terminal
  (`SmartTerminalView.pointerClaimed`, wired in `AppController+Tabs.makePane`): a plain move there is dropped before the engine,
  so a program with the mouse (1003/1006) hears nothing of it and Ghostty does not change the shape; links and hints go as when
  the pointer leaves the view. Drags (a selection crossing the strip), clicks outside it and everything outside the strip reach
  the terminal byte for byte as before (`aProgramHearsNoMoveOverTheHandle` compares).
- **What does not move it.** A resize under a resting pointer, the dashboard opening beside it, a tab's title or busy ring
  changing above it: tested frame by frame, no blink.

Root causes of the flicker and of the arrow over the handle (each with a test that failed before the fix):

1. The chrome appeared only while the pointer was below the pane's top edge, 0.5–1.5 pt above the visible handle and mark,
   with no margin and no grace: a hand trembling at the upper edge switched it every frame.
2. The controls' tracking area ended at the grid's top while a top-row handle hangs 8 pt into the sheet's margin: in that
   band the moves went to nobody. The controls now cover the sheet's margins and 4 pt above.
3. Above the handle of a pane under a divider the pointer is on the divider, which belonged to the upper pane: its chrome closed.
4. No grace at all: a trip of a quarter second out of the zone took the chrome away.
5. Lifting the pane by the handle hid the handle for the whole drag.
6. The shape was set only when the thing under the pointer changed, and the host threw the cursor rectangles away at the end
   of every animation, the hover fade included: AppKit put the arrow back and the next move did not answer it.
7. The divider's cursor rectangle (11 pt) lay over the handle's; past the divider's middle the handle took the press but AppKit
   showed the resize arrows or the arrow.
8. The terminal under the handle took every move: a program with the mouse got `\e[<35;…M` over the handle, and a terminal
   that had shown the hand for a ⌘ link set the arrow on the handle.

Found by the independent check afterwards, each again with a test that failed first:

9. The fix of 2 held only if AppKit does not cut the tracking area of a view that sticks out of its parent. Read as before
   macOS 14, the controls heard the pointer leave on the upper half of a top-row handle or mark: the arrow came back at once
   and the chrome closed after the grace while the pointer rested on it, the owner's complaint on the commonest layout
   (`restingOnTheUpperPartOfATopRowHandle`, `…Mark`, `fromTheCapsuleAfterTheGridMoved`, `aTremblingHandAtTheUpperEdgeKeepsThem`
   under `toBounds`). Now the band above the grid has its own area (Above the grid).
10. Reaching into the sheet's margins, the controls set the resize arrows on every move at the dividers' ends where the
    sheet's grips lie on top, take the press and set their own shape on every move too: the shape flipped with the order of
    the events, and a press resized the panel under a column-resize arrow. The 2 pt of the strip inside the tab capsule had
    the same fault (`PaneChromeSheetTests`).

Pictures (`ZEMBIL_PANE_ART=DIR swift test --filter PaneChromeArt`): a slow trip handle → gap → mark → out and back within the
grace, then away (`pane-film-dark|light.png` with a log per frame), the cursor decisions near a top-row pane and a pane under a
divider and at a divider's bottom end beside the sheet's grip (`pane-cursors-*.png` with the cursor log), the focused pane's
quiet bar (`pane-quiet-*.png`), and the agents' dashboard with its theme and made-up numbers as a pane (`pane-dashboard-*.png`).

`PaneDrag` has `target`: inside the tab the host does the move itself and reports the new tree through `onTreeChange`. `ended` without a target means the pane was dropped elsewhere; whoever took it calls `completePaneDrag(accepted:)`, otherwise the capsule flies home.

## split-demo

`preview/.build/out/Products/Release/split-demo [--light] [--zdotdir DIR] [--pty-interval MS]`, ctl target `split`. Points count from the sheet's top left corner.

- Tree: `split [PANE|root] EDGE` · `splittab TARGET` · `close [P]` · `closefirst [P]` · `move P TARGET` · `swap A B` · `focus P` · `neighbour EDGE` · `zoom [P]` · `equalize` · `ratio N` · `detach P` · `attach P TARGET` · `tree`
- Pointer: `hover X Y|off` · `down X Y [N]` · `to X Y MS` · `up` · `cancel` · `click X Y [N]` · `drag X Y X2 Y2 MS` · `osc X Y DX DY S` · on a divider `hoverdiv|downdiv N SHARE`, `clickdiv N SHARE CLICKS`, `dragdiv N SHARE DX DY MS`, `oscdiv N SHARE DX DY S` · `handle P hover|down|click [N]` · `over P SX SY MS` · `clickpane P SX SY [N]` · `drop TARGET|off` · `droptarget X Y` · `outside 0|1`
- Shells: `type P TEXT` · `all TEXT` · `text P` · `winch` · `gridms N|off` · `ptyms N`
- Panel and measuring: `show [key]` · `hide` · `quit` · `screen N` · `preset` · `backdrop` · `plate IMAGE|off` · `slow N` · `motion 0|1|auto` · `contrast 0|1` · `cursor` · `mem` · `size`

## Known problems

- On the 120 Hz screen 1 to 3 % of the frames of a divider drag are late, more when the shells are busy. What is left is Ghostty's synchronous redraw when several panes get a new column in the same frame; staggering them or a redraw that does not wait would be a change in the engine wrapper.
- A new Ghostty surface believes it has the focus until it hears otherwise, so a pane that never had it (restored layout, a tab with two panes dropped in) shows a filled, blinking cursor. Needs one line in `GhosttyTerminalFixed` (`viewDidMoveToWindow`: `core.setFocus(window.isKeyWindow && window.firstResponder === self)`).
- The strip (close mark, gap, handle: 90.5 × 24 pt at the top centre of a pane) takes clicks and moves over the first line of
  text, also while the chrome is not shown. A click on a cell there selects nothing; the first line is reachable beside it.
- The pointer's shape of a background app: the panel is non-activating, Zembil is never the active app. Cursor rectangles
  and shapes set on moves are what AppKit offers for this; with a real pointer not checked in this round (all synthetic).
- The space beside the last whole column and row (less than one cell) belongs to the tile, not to the terminal. A program that colours its whole background leaves it uncoloured, like the margins.
- A tab with several panes is offered wherever one pane has room. If it is then too tight for all, panes go below 20 × 4.
- Not checked: a real mouse or trackpad (all input was synthetic events into the demo's own window or a window off screen), the haptic tick of the magnet, VoiceOver, Reduce Transparency, interactive glass on screen.
