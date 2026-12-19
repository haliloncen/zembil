# What a tab costs

A small dial at the right end of a tab, and a glass card that grows out of it: the tab's CPU over the last minute, memory, GPU when
there is some, process count, the running command and since when, the dearest processes, one line per pane. Measured only while
somebody can see it. No kill button, no setting: a quiet tab shows nothing.

## Files

| File | What |
|---|---|
| `ResourceKit/ProcessTable.swift` | `ProcessEntry`, `ProcessCost`, `ResourceSource` (the one door to the system), `SystemSource`, `ProcessName` |
| `ResourceKit/ProcessTree.swift` | Which processes belong to which pane |
| `ResourceKit/CPULedger.swift` | CPU time per interval without double counting, also of children that ended in between; `GPULedger` |
| `ResourceKit/GPUClient.swift` | GPU time per process from the IOKit registry |
| `ResourceKit/ResourceUse.swift` | `ResourceUse`, `TabUse`, `ResourceLoad`, `HeavyGate`, `LoadPoint` |
| `ResourceKit/ResourceTracker.swift` | One look: table, costs, smoothing, history, heaviness. Pure apart from its source |
| `ResourceKit/ResourceSampler.swift` | Its own utility queue and timer; `Pace` off / icons (5 s) / card (1 s) |
| `ResourceKit/ResourceWords.swift` | Turkish numbers and the VoiceOver sentence |
| `PanelKit/TabGauge.swift` | `TabLoad`, `GaugePlace` (where the dial goes, pure), `LoadGauge` (the glyph), `GaugeElement` (VoiceOver) |
| `PanelKit/ResourceCard.swift` | `TabResources`, `CardPlan` (pure), `LoadCurve` (pure), `ProcessOrder`, `ResourceCardView` |
| `PanelKit/ResourceCardHost.swift` | `CardIntent` (pure hover/click rules), the glass, the chrome's public API |
| `PanelKit/SheetView+Still.swift` | `standStill(in:theme:)`: a sheet that stands without a panel (tabs-demo) |
| `TerminalPreview/AppController+Resources.swift` | The wiring in the app |
| `tabs-demo/Load.swift` | Fake scenes and `real` |

Shared files got small hooks only: `TabStripView` (cell gauge, hit test, events, VoiceOver children), `ChromeView` (card layers,
tip, Esc, closing with the other menus; `MorphSurface.anchor`), `AppController` (two properties, one call), `AppController+Tabs`
(`watchResources()` after `update`), `AppController+Menu` ("Kaynaklar…"), `ControlChannel` (`resources`),
`TabActivity.runningCommand`, `Package.swift`.

## Public API

```swift
// ResourceKit
let sampler = ResourceSampler()                       // SystemSource by default
sampler.onSample = { uses in … }                      // [tabID: TabUse], on main
sampler.watch([TabRoots(id: tab.id, panes: [PaneRoot(id: pane.id.raw, pid: pty.pid)])])
sampler.setPace(.off | .icons | .card)

// PanelKit
strip.show(loads: uses.mapValues(TabLoad.init))
chrome.resources = { tabID in TabResources(…) }       // nil closes the card
chrome.onResourceCard = { tabID in … }                // nil when it closes; told before the glass opens
chrome.showResources(of:) · closeResources(animated:) · resourcesChanged() · isResourceCardOpen
```

The app: pace `.icons` from `panel.onWillShow`, `.off` when it settles hidden, while the screens sleep, the screen is locked
(`com.apple.screenIsLocked` / `…Unlocked`, distributed) or another user has the Mac, `.card` while the card is open. Each of these
reasons ends on its own (`Unseen`): screens that wake behind the lock are still not seen. The panel's occlusion state is no help: it never contains `.visible` (raw value 8192 while shown).
`ctl resources N|off|state` (state logs numbers, pace and the count of looks). Checked in the real app: 3 looks in the first 11 s
shown (at once, 0.8 s later, then every 5 s), 5 looks in 5 s with the card open, 1 in 12 s hidden (the one before the panel had
settled), 2 in the first 1.5 s after showing again.

## What belongs to a tab

The launch line is `/usr/bin/login -flp user /bin/bash --noprofile --norc -c "exec -l zsh"`, so `pty.pid` is a root-owned
`login` and the shell is its child. A pane owns, in this order and each process once:

1. its root, if its parent is our app and its start time is the one we saw (a reused pid is someone else);
2. everything below it by parent;
3. everything on its terminal (`e_tdev`), which catches `setsid` children and daemons that kept the terminal;
4. what it owned before and is still alive with the same (pid, start time), which catches `nohup … &` after it left the terminal.

Launchd takes over orphans: the last interval of such a process is lost if it ends between two looks (see below). A process that
leaves before the first look that could have seen it (fork, `setsid`, standard descriptors closed at once: `redis-server
--daemonize yes`, `ssh -f`, `pg_ctl start`) is in none of the four ways and is not counted at all (checker: 10 s of a core in such a
`perl`, the tab said 0). One that was seen first and detached later is counted.

## How the numbers are made

- **Table:** `sysctl(KERN_PROC_ALL)`, 87–261 µs for about 900 processes; root processes are listed too.
- **CPU and memory:** `proc_pid_rusage(RUSAGE_INFO_V4)`, about 1.3 µs per process. Times are mach ticks (timebase 125/3 on this
  Mac), not ns; converted. Memory is `ri_phys_footprint`, the number Activity Monitor and `/usr/bin/footprint` show: equal to the byte
  in the test (401 801 840 both).
- **Children that end in between:** a parent's `ri_child_*_time` grows by what it waited for. Each interval:
  own delta + child delta − what we already counted for those children. Checked with a shell that starts `/bin/echo` in a loop
  (each child lives about 1 ms and is never seen by a look): ours 0.730 cores, the shell plus what it waited for 0.730 cores.
  Before this check, a child that could not be read while ending poisoned its parent's child delta and the tab showed 0.16; fixed by
  telling foreign (other uid) processes from ours that were merely ending.
- **Not readable:** processes of another user (`sudo …`, `login`) return −1. They are neither in the sums nor in "Süreç", which
  counts what could be read; the card says "N süreç yönetici yetkisiyle çalışıyor; sayılara girmiyor." `login` itself is never
  mentioned.
- **GPU:** IOAccelerator children carry `IOUserClientCreator` ("pid N, name") and `AppUsage[].accumulatedGPUTime` (ns). Both keys are
  **undocumented**; when they are missing the GPU column quietly goes away. A scan takes 0.4–0.6 ms. Checked against a Metal compute
  load and the command buffers' own GPU times: 0.117 vs 0.072, 0.228 vs 0.208, 0.345 vs 0.381 s (two runs per size, within about
  0.05 s; `ZEMBIL_GPU_CHECK=1 swift test --filter gpuTime`).
- **Smoothing:** exponential, weight 1 − e^(−dt/1.5 s). A look more than 12 s after the last (panel was hidden) is "not fresh": the
  history gets the mean over the gap, the figure shows "–" until the next look.
- **Heavy** (amber, shown on any tab): a full core for 10 s, or above 4 GB; it ends below 0.7 core and 3.2 GB for 5 s. "A full
  core" starts at 0.9: a loop stuck on one thread, the most common runaway, measures 0.99–1.00 (checker), and a gate at exactly
  one core left it to the noise, so a background tab burning a core never showed. Only fresh looks switch it.
- **Gauge fill:** w/(1+w), w = max(cpu/1 core, memory/4 GB): the limit is half full; it never reaches the end.
- **Names:** made once per (pid, start time) from the kernel name and the first arguments, and made again when the kernel name
  changes: `exec` keeps pid and start time but runs another program (`zsh -c "perl …"`, rbenv/asdf shims, `env`).
- **Panes:** `TabUse.paneIDs` names the pane of each of `panes`; the app matches them by id (`use.panes(for:)`), because until the
  next look after a split or a move the last look has other panes. A pane without a look yet shows no numbers.

## Numbers in words

"%42" (sign first), steps of 1 below 100, 5 below 1000; under 0.5 % nothing. Memory 1024-based: "9 MB", "410 MB" (steps of 10),
"1,8 GB". Durations "12 sn", "4 dk 12 sn", "3 sa 12 dk", "2 gün 4 sa". VoiceOver: "CPU yüzde 42, bellek 1,8 gigabayt" ("CPU boşta"
when idle). The big figure says "Boşta" for an idle shell; process rows keep their order unless one passes another by 20 %; the card
only grows while it is open, so rows do not jump.

## The gauge on the tab

- 14 pt dial (arc fill, needle, hub) left of the close mark, centred 39 pt from the right; quiet grey, amber when heavy. Under the
  pointer and while its card is open it gets a 20 pt disc.
- Shown on the selected tab (unless it already shows words like "%66" or the unread dot), on the hovered tab, on every heavy tab
  (beside the words; if the title would get less than 72 pt, the words give way, the progress ring at the left stays), and on the tab
  whose card is open. "bekliyor" wins over a heavy load. Words beside the dial end 56 pt from the right (`GaugePlace.wordsEnd`),
  6.9 pt clear of the disc, with or without it, so nothing moves when the pointer comes.
- Tabs narrower than 168 pt: only heavy or open-card, never under the pointer (the close mark is there), never with the dot or
  words; below 96 pt never. The card then opens from the menu.
- Hovering the dial hides the tab's tip; the dial gets a soft disc. A click on it does not select the tab. "On it" is 30–48 pt from
  the right and the middle 24 pt of the height (`GaugePlace.target`); the rest of the tab, right of the title included, selects
  the tab as before.
- Right-click menu: "Kaynaklar…".
- VoiceOver: every tab with numbers has an element "Kaynaklar, <tab>" with the sentence as value, also where the dial does not
  show; pressing it opens the card. The strip keeps one `GaugeElement` per tab while the tab is there and reads label, value and
  frame from the strip at each question: an element made anew at every `accessibilityChildren()` was gone before a client read it
  (AX error −25202 for role, label, value and press, seen by the checker). Checked through the real AX API from another process
  against tabs-demo (`AXUIElementCreateApplication`, children of the `AXTabGroup`, read again 0.8 s later through the same
  references, `AXPress` opens the card). Its frame is where the dial stands once it shows (39 pt from the right on a roomy tab). The
  card itself is one static text with the whole sentence; its labels are not read again one by one.

## The card

Real `NSGlassEffectView`, 280 pt wide, grows out of the dial with the chrome's spring (`MorphSurface`), opens below the strip and
glides from tab to tab. Opens after resting 0.28 s on a dial (0.14 s when another card is open), closes 0.24 s after the pointer left
both dial and card. A click pins it until a click outside, a second click on the dial or Esc. Closes with the tab list, the position
menu, settings, a drag, a scroll on the strip, when its tab closes and when the panel hides. Increase Contrast, Reduce Transparency
and both themes come from `ChromeStyle`; under Reduce Motion it appears without growing.

### Where the pointer is (fixed 2026-12-18)

Two sides report the pointer, and neither knows where the other's place ends: the strip reports its dials (`GaugeEvent.over`,
`.off`, only when something changes), the card reports its glass (enter, exit of its tracking area). The host keeps both
(`onDial`, `onCard`) and decides from the pair at every report: on the card, else on a dial, else elsewhere.

Before, each report alone was "where the pointer is", and the owner saw the card come after the rest on the dial and go away at
once; a click worked. The glass grows out of the dial, under the pointer that rests there, and down below the strip. The card's
tracking area (`.inVisibleRect`, the glass's clip) begins around the dial with the pointer inside, so its first event is the exit,
about 50–70 ms later when the glass has left the pointer behind. That exit closed the card 0.24 s later, and the strip, with the
pointer still on the same dial, had nothing new to say: the card stayed closed until the pointer left the dial and came back. A
pinned card ignores "elsewhere", so the click path never showed it.

Only an open card listens to its glass: a card closed by a click shrinks back over the dial, and that must not open it again under
the pointer that closed it. Its glass also no longer counts as "on the card" when the strip reports a dial: a quick hand that
leaves the card downwards and flicks back up to a dial within about 0.1 s of the close passes into the shrinking glass and is
still in it when the strip says "on the dial"; counted as the card, that left the card closed under a pointer at rest on the dial
(the checker's probe; covered by `backOnADialWhileTheGlassShrinks`). A card closed by a click still stays closed: the strip says
nothing new while the pointer stays on its dial. A view taken out of the window, or a fresh one, hears no exit, so `onCard` is
cleared with it, and so is what a capture's pointer (`simulateHover`) last said. `debugState["card"]["pointer"]` tells where the
host thinks the pointer is: "card", a tab's id, or "-".

**Tests.** Events sent by hand (`sendEvent`, `NSApp.postEvent`) never reach `NSTrackingArea`s (tried on a borderless panel at
x −30000: no entered, exited or moved), and a display link does not tick for a window on no screen. `GaugeHoverTests` therefore
steps the glass frame by frame (`ChromeMotion.framesByHand(in:)`, `advanceFrames`, per window) and moves a `TrackingPointer` that
does the window server's part from the real tracking areas and the views' real visible rectangles, with a hand that is never
quite still. The rest, the gap into the card, leaving both, leaving along the strip, gliding to the next dial, clicks (also while
the glass still covers the dial), and ten cases: tool mark, renamed tab, light theme, agents dashboard, 1 tab, 12 roomy tabs, 12
tabs on a scrolling strip, a narrow strip (143 pt tabs: no dial under the pointer, the menu opens the card) and 169 pt tabs. With
the old host 6 of 7 tests fail (48 issues); only the click test passes, as the owner said. Since the checker's fixes: back onto a
dial while the glass of a closed card shrinks (from below at once, three frames later, onto the next dial, along the strip from
the title; the first two fail with the first fix alone), and a capture's pointer on a card opened again. Which rectangle the
window server takes for an `.inVisibleRect` area is not known (see tabs.md, Known limits); the tests run with both readings
(`TrackingPointer.Clip.asReported`, `.toBounds`) and the host holds in both.

"CPU · 12 çekirdek" under the big figure needs 97 pt at 11.5 pt and has 94; the caption's font shrinks in quarter points until it
fits (11 pt for 10–19 cores, 10.75 for 20–99, never below 9.5).

The minute line steps with every look like Activity Monitor's. A version that glided each second cost the window server
0.18 / 0.09 core with the glide against 0.055 / 0.054 without (two pairs, card open, Reduce Motion as the switch); it was removed.

## Cost (cumulative CPU from `ps -o time=`, 11 s windows, alternating)

| | tabs-demo | WindowServer |
|---|---|---|
| card open, 1 look/s (3 pairs over two runs) | 2.7–3.6 ms/s | 94–144 ms/s |
| card closed, gauges, 1 look/5 s | 0–0.9 ms/s | 45–143 ms/s |
| panel hidden | 0 ms/s (10 s window) | – |

The real app (debug build, `ctl resources state`) with `yes > /dev/null & yes > /dev/null` in one tab: 1.42 → 1.98 → 2.00 cores as
the smoothing settles, heavy after 10 s, top `yes, yes, zsh`, job `yes`; a `perl` holding 700 MB: 1342 MB in the tab; a split tab
with a busy `perl` in one pane: 1.10 cores, one row per pane.

`ps` counts in 10 ms, so 0.9 ms/s is one tick in 11 s. WindowServer varies with the whole screen (the owner works beside it); with
the line no longer gliding, no difference between card open and closed is visible in it. Sampler parts: table 0.1–0.26 ms,
rusage 1.3 µs × processes of the tabs, GPU scan 0.4–0.6 ms.

## Known gaps

- A process that launchd took over and that ends between two looks loses its last interval.
- Root processes (`sudo make install`) are counted, not measured.
- The GPU keys are undocumented and may change; then the GPU column is just not there.
- **A sandboxed App Store build may not read other processes** (`proc_pid_rusage`, `KERN_PROCARGS2`, the IOKit registry). Not tested;
  the current plan ships outside the store.
- `job` (the foreground program) comes from the terminal's foreground group; the card prefers the shell integration's command line.

## Integration notes

- `Package.swift`: feat/v2-busy also edits the PanelKit target line (MarkKit); both dependency lists must be merged.
- feat/v2-titles: `restRoom` must leave `GaugePlace.room` (52 pt) on roomy tabs when a gauge shows (`cell.gaugePlace`), and a
  double click on the dial must not start renaming (`tab(at:)` returns `gauge: true`). Since the checker's fixes the room beside
  words is `cell.gaugePlace.trailing` (`wordsEnd` 56 + words + 8), and `gauge: true` covers only `GaugePlace.target`, not the
  whole 28–52 zone: take both from there, not from constants.
- New public API, all additive with defaults: `ResourceSource.kernelName(of:)` (default: `name(of:)`), `TabUse.paneIDs` and
  `TabUse.panes(for:)`, `Unseen`.
- feat/v2-busy: the gauge sits on the right; the status ring stays on the left. `TabCell.arrange` changed only where the trailing
  room is computed.

## Pictures

`swift run tabs-demo` then `ctl tabs run "sample open; scene 0 busy; scene 1 heavy; card 0"`; scenes idle, busy, heavy, gpu, sudo,
split, many; `real N <command>` runs a real shell command and measures it. The enlarged dial in all states:
`ZEMBIL_GAUGE_ART=/tmp/gauge.png swift test --filter gaugeArt`. The pointer resting on a dial, frame by frame with the card's
tracking area, and the card a second later in each case: `ZEMBIL_HOVER_ART=/tmp/hover swift test --filter GaugeHoverArt` (glass
drawn as flat plates).
