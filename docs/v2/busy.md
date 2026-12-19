# Lane busy: the mark that says "something is running"

The owner: the turning ring in the right ear of the island "does not turn fluidly, it stutters". It was a timer moving a
CAShapeLayer arc 4 times a second through 12 positions, on purpose, because in M0 any running Core Animation there cost
WindowServer about half a core. This lane finds out what that cost really is, draws a new mark, and puts it in a small
target that the island and the tab bar both use.

## What exists

`MarkKit` (new target, no dependencies), used by `NotchKit` and `PanelKit`:

| File | Job |
|---|---|
| `RingPose` | one look of the ring (head, length, comet or solid arc, track); `RingFlow` takes it from any pose to any goal without a jump in place or speed |
| `RingArt` | draws a pose pixel by pixel into a small bitmap: exact edges at every size and scale, a tail that thins and fades |
| `MarkLayer` | one status mark: prompt, ring, or a disc with ?, ✓ or ✕; changes between all of them in short interruptible movements |
| `MarkClock` | the one clock of all marks on all displays; a display link per display, only while a ring moves and can be seen |
| `MarkPaths`, `MarkSheet` | outlines of the signs; single pictures for film strips |

`NotchKit.GlyphView` keeps its interface (`init(size:)`, `set(_:color:)`, `setProgress(_:)`, `halo`) and is now a thin view
around a `MarkLayer`. `GlyphImage` (status item) draws the same still comet. `PanelKit`'s `StatusGlyph` and its 8 Hz
timer are gone: `TabCell` and the rows of the tab list hold a `MarkLayer` each.

`mark-demo` (new demo target): the cost lab (`--lab`), the film strips (`--strips`), the status item pictures (`--menu`),
the Reduce Motion change after a takeover rendered off-screen by Core Animation (`--fade`, no window), and the real
island plus a row of marks and the panel's chrome with five tabs, driven by `ctl mark …` (see the head of
`Sources/mark-demo/main.swift`).

## Why it was so dear

Measured with a lab of its own (`mark-demo --lab`): a tiny click-through window with one 17 pt mark, each variant against
the same mark standing still right before and after it (1.2 to 2.6 s segments, shuffled, while holding the lanes' shared capture lock).
WindowServer is its cumulative CPU time from `ps`; "own" is `getrusage` of the lab. Share of one core, M3 Max, notch
display (120 Hz) unless said otherwise. The owner worked meanwhile, so the noise is large; n is the number of pairs.

| Variant (right of the housing, opaque black window) | n | WindowServer | own | pictures/s |
|---|---|---|---|---|
| CAShapeLayer arc, `CABasicAnimation` rotation, no cap (as in M0) | 10 | +23.0 ± 2.2 | 0 | 120 (render server) |
| the same in a masked, transparent island-like window | 8 | +27.7 ± 1.7 | 0 | 120 |
| bitmap `CALayer`, same rotation, no cap | 14 | +23.3 ± 1.4 | 0 | 120 |
| bitmap, `preferredFrameRateRange` 60 / 30 / 24 | 14 / 14 / 11 | +10.2 ± 2.0 / +5.0 ± 1.2 / +5.9 ± 2.8 | 0 | 60 / 30 / 24 |
| shape layer, capped at 15 (M0's "capped" variant) | 9 | +3.3 ± 2.3 | 0 | 15 |
| our display link turns a bitmap, 60 / 30 / 20 Hz | 14 / 32 / 13 | +12.1 ± 1.5 / +6.3 ± 1.0 / +6.3 ± 1.1 | 0.94 / 0.35 / 0.23 | 63 / 32 / 21 |
| display link swaps 84 ready bitmaps (contents), 30 Hz | 11 | +3.9 ± 2.4 | 0.60 | 32 |
| display link draws a new picture every frame (as the mark does), 30 Hz | 9 | +6.9 ± 0.8 | 1.03 | 32 |
| IOSurface contents, 30 Hz | 11 | +9.9 ± 2.2 | 0.58 | 32 |
| a sprite strip moved with `contentsRect`, 30 Hz (n = 2, noisy) | 2 | +13.5 ± 2.1 | 0.57 | 32 |
| opacity instead of rotation, 30 Hz / no cap (n = 2) | 2 / 2 | +8.1 ± 0.7 / +18.2 ± 2.3 | 0.43 / 0 | 32 / 120 |
| `CAMetalLayer`, 30 / 60 Hz (n = 2) | 2 / 2 | +7.5 ± 0.9 / +19.4 ± 3.1 | 3.1 / 6.4 | 32 / 64 |
| `AVSampleBufferDisplayLayer`, 30 / 60 Hz (n = 2) | 2 / 2 | +7.5 ± 2.0 / +17.0 ± 1.8 | 0.7 / 2.6 | – |
| the old timer, 4 steps/s | 10 | +0.2 ± 2.5 | 0.03 | 4.7 |
| Apple's `NSProgressIndicator`, spinning, small | 6 | +9.7 ± 4.6 | 0 | (its own) |
| over the desktop instead: bitmap no cap / 30 Hz, link 30 / 60 | 4 each | +14.6 / +1.4 / +6.0 / +6.0 | | |

**Answer.** It is not the shape layer, not the window, not the place and not Core Animation versus a timer. It is the
number of pictures WindowServer composes: about 0.2 % of a core (roughly 2 ms) per picture per second, whatever
changes in it and however it was made. An uncapped animation runs at the panel's 120 Hz, which is where the M0 figure
came from (23 % here, 45–50 % in M0, where the island's window and the second display were busier). M0's capped and
stepped variants did not cost less there; on macOS 27.3 today a capped animation does (15 Hz: +3.3). A small opaque
window of its own over the ear is no cheaper than drawing in an island-like window (6.3 ± 1.0 against 4.3 ± 2.2). Apple's own small
spinner costs as much as 30 of our pictures a second.

So the goal (at least 30 positions a second for at most about 6 % of a core) cannot be had on the notch display: 30
pictures a second cost 6–7 % in the lab and about 10 % in the real island. The mark therefore gets no more pictures than
its movement needs (below).

## Design

Film strips (12 moments of one cycle, 8x, then true size 17, 13, 17 at 1x and 14 pt on black and on smoky glass):
`<scratch>/v2/busy/strip-*.png`.

| Candidate | Strip | Verdict |
|---|---|---|
| a. Kuyruklu halka, first draft (uniform width, conic fade) | `strip-halka.png`, with track `strip-halka-iz.png` | right family, but the even, wide tail is the generic web spinner; with a track it is a loading bar in a circle |
| b. Yankı: a core and two rings that leave it | `strip-yanki.png` | reads as recording or "listening", not as work; at 13 pt the rings run into a blob; cannot become "%12" in one movement |
| Dalga: a swell of light running round the percentage ring's track | `strip-dalga.png` | calm and of the family, but on glass at true size the swell is too faint to read at a glance |
| Sarkaç: a light that swings on the lower half | `strip-sarkac.png` | a gimmick; swinging reads as waiting |
| Yankı in the ring's language: a ring leaves the core and lands as the track | `strip-yankihalka.png` | pretty once, tiring for hours, and it blinks |
| **c. Kuyruklu halka, final (default)** | `strip-final.png`, variants `strip-kuyruk*.png` | see below |

**The mark.** A comet on the percentage ring's own orbit: a round, bright head, and behind it a tail that gets thinner
(2.4 → 0.5 pt, never below one device pixel) and fainter (alpha `(1-u)^0.66`) over 0.5 to 0.8 of a turn. No track:
the empty orbit keeps it light, and the track appears only when it becomes a percentage. It turns in 2.4 s and breathes:
its speed swings between 0.64 and 1.36 of the mean, and the tail stretches when it is fast and closes up when it is slow,
so it never looks stuck and never hurries. Seen at the corner of the eye it is one soft light going round.

**Changes** (`change-*.png`, 50 ms apart):
- running → %12: the head runs on to the end of the arc (always forward, at least a fifth of a turn), the tail becomes
  the solid arc from 12 o'clock and the track fades in;
- %12 → %66: the arc's end glides (0.3–0.5 s, critically damped). Small steps (under 4 device px, or under 1.3 px when the
  last glide is less than a second old) are simply set, so frequent reports never keep a movement alive;
- %66 → running: the start of the arc lets go and becomes the tail, the head carries on;
- running → done / failed / question: the ring closes (done) or finishes its round for 0.2 s under the disc, which comes
  in with a short spring (0.66 → 1) and a cross-fade;
- a new mark sprouts as a short bead that grows its tail;
- every change starts from what is on screen and can be interrupted; the island rebuilds its content for every new state,
  so a `GlyphView` that replaces another one in the same parent within 0.1 s takes over its look (`adopt`) and changes from
  there.

## How it moves

`MarkClock` has one display link per display, created only while a ring on that display moves and can be seen, and
removed when none does. All marks read one phase, so they turn in step on both displays, in the hover list and in many
tabs, and one picture per size and colour is shared. A turning comet's phase is taken within its round on a 1/360 turn
grid, so its pictures repeat every round and come from a cache (at most 600, 4.6 KB each at 17 pt on 2x; when it is
full it is emptied).

**Picture time.** Each picture is drawn for the link's last refresh plus one refresh (`timestamp + duration`), the moment
it reaches the glass whatever the link's rate. The link's `targetTimestamp` lies one of its own periods ahead (83 ms at
12 Hz, 17 ms at 60 Hz), so drawing for it made the light jump forward by the difference whenever the rate fell (and
back when it rose); that, more than the link itself, was the pause and jump after every change (see Numbers).

**Changing the rate** (`LinkHandover`). Measured with bare display links, nothing drawn, notch display: a running link
that gets a lower rate at one of its ticks ticks next within one new period in 219 of 220 tries (24→20, 20→15, 15→12,
12→10, 24→12, 30→15, 60→24…10, 20 each), but once after 96 ms (30→15) and once in an earlier run after 117 ms (60→15).
A link started while another one runs on the same display ticks at the next refresh (8–17 ms, 42 ms when the old one ran
at 24) and then evenly. So a rate at most half the running one, as at the end of every change, gets a link of its own:
the old one goes on but draws only at the new rate, and the new one takes over at its first tick. That costs one early
picture, so the small steps of the breathing comet and every faster rate are set on the running link, between two
pictures only when a change begins (twice the rate or more); other steps wait for the next picture.

**Pictures only as fast as needed** (`MarkPace`): the head may move at most `step` device pixels from one picture to the
next. The rate is chosen per picture from the head's speed, from the rates the display shows evenly (120 Hz: 10, 12, 15,
20, 24, 30; 60 Hz: 10, 12, 15, 20, 30), and each picture is drawn with the head smeared by half the way to the next one,
like a film camera's shutter.

| Pace | When | Turn | Step | Pictures/s at 17 pt, 2x (120 Hz) | at 1x (60 Hz) |
|---|---|---|---|---|---|
| normal | default | 2.4 s | 2 px | 12–24, 19.3 measured | 10–12 (computed) |
| lowPower | Low Power Mode | 2.8 s | 3 px | 10–20 | 10 |
| reducedMotion | Reduce Motion | – | – | the comet stands; its brightness rises and falls over 4 s, 10 pictures/s | same |
| reducedMotionLowPower | both | – | – | the comet stands, nothing ticks | same |
| changes | any change of shape or percentage | – | – | 60 (30 in Low Power), for 0.3–0.6 s | 60 / 30 |

Reduce Motion: changes are cross-fades, percentages are set. The ring's cross-fade starts from the picture that was
there, so it also works right after a `GlyphView` took over another one's look (before, the island cut). Increase
Contrast: the comet runs over a faint track (0.34).
Reduce Transparency: nothing to do here (no glass of its own).

**Nothing ticks** while the window is ordered out or covered (occlusion state), the view hidden or clipped away (a tab
scrolled out of the strip), the displays asleep, the session switched away or the screen locked
(`com.apple.screenIsLocked`, undocumented; occlusion is the second net). The phase stops with the last picture and goes on
from there. A mark inside a card that is still opening is clipped for a moment; while it was changed less than 1.5 s ago
and its window is shown, the clock looks again after 50 ms instead of waiting for a notification that never comes.

**On whole pixels.** The ring's bitmap sits on whole device pixels. A ring that stands (a percentage, or the still comet
with Reduce Motion and Low Power) is put back there whenever its view's frame changes (a tab scrolled by a trackpad
moves by fractions of a point); `MarkLayer.realign()` does the same for other moves.

## Numbers

**Pictures really shown** (display link timestamps, `ctl mark ticks on` / `info`):
- 30 Hz version: 30.0 and 30.1 per second on both displays, longest gap 33.3 ms.
- default (step 2 px, 2.4 s turn): notch display 19.3 per second (gaps 42–83 ms as the comet breathes).
- step 1.6 px, 2.2 s turn: notch display 24.4–24.8 per second (gaps 33, 50, 67 ms, longest 83 ms); the 1x display 12.3
  per second (83–100 ms).
- What reached the glass (`screencapture -v`, which writes a frame only when the region changed, cropped to the mark):
  default 57 changes in 2.99 s = 19.1 per second, gaps median 50 ms, longest 92 ms; step 1.6 px 74 changes in 3.01 s =
  24.6 per second, median 33 ms, longest 75 ms. The 30 Hz version, recorded while the cat
  moved next to it: 25.7 per second (one 267 ms pause found there led to the 50 ms re-look above).
- A card opening around running marks: before the re-look the rings stood for 792 ms, after it the longest gap was 125 ms.

**After a change** (the check's look4 again, 2026-12-18: the panel's five tabs on the notch display, tab 3 turns all the
time, tab 1 changes 14 times about 1.7 s apart through done, busy, busy 40 %, fail, busy 70 %…; the screen was locked, so
covered marks counted as seen, `ctl mark covered on`; picture times from `ctl mark ticks on` / `info`, two runs each):

| Version | Gaps over 90 ms | Longest gap | Pictures in 24 s |
|---|---|---|---|
| before: picture time = target timestamp, one link whose rate is set | 7 and 6 (100–150 ms, each right after a change ended) | 150 ms | 830, 833 |
| every rate change on a link of its own (first try) | 0 and 0 | 83.3 ms | 874, 879 |
| **now: picture time = refresh, own link only for a rate at most half** | **0 and 0** | **83.3 ms** (12 Hz, the comet's slowest here) | **838, 841** |

Steady (three comets turn, nothing changes, 8 s, three runs each): before 20.0 pictures/s, one gap of 100 ms in one run;
now 20.0/s, longest 83.3 ms.

**Cost on the real island** (`mark-demo` with no mascot, `display 0` = notch only or `1` = the 1x display only; alternating
"%66 stands" / "something runs", 2.6–2.8 s each, shuffled pairs, 6 pairs per hold of the shared capture lock; WindowServer and
our process from `ps`, share of one core):

| Version | Display | Pairs | WindowServer | Our process |
|---|---|---|---|---|
| before: timer, 4 steps/s, 12 positions | notch | 36 | +1.8 ± 1.3 | +0.03 ± 0.02 |
| before | 1x | 6 | +1.2 ± 1.3 | 0.00 |
| fixed 30 pictures/s | notch | 24 | +10.9 ± 0.9 | +0.62 ± 0.10 (0.4 once the pictures were cached) |
| fixed 30 pictures/s | 1x | 12 | +10.8 ± 2.5 | +0.38 ± 0.08 |
| fixed 20 pictures/s | notch | 12 | +7.8 ± 1.5 | +0.37 ± 0.05 |
| by speed, step 1.6 px, 2.2 s turn (about 24/s) | notch | 6 | +8.3 ± 0.3 | +0.35 |
| by speed, step 1.6 px (about 12/s) | 1x | 6 | +0.5 ± 1.5 | +0.12 ± 0.07 |
| **by speed, step 2 px, 2.4 s turn (default, 19.3/s measured)** | notch | 24 | **+5.9 ± 1.4** | **+0.31 ± 0.04** |
| default | 1x | – | not measured: the external display was disconnected before that run | – |
| by speed, while the screen was locked (the owner locked it during a run; no display link ran) | notch / 1x | 12 / 12 | −0.3 ± 1.1 / −0.1 ± 0.8 | 0.00 / 0.00 |

The old timer's cost moved with the hour: +4.4 ± 0.7 in its first 6 pairs, +0.1 ± 1.1 in its last 24, while the owner
worked and WindowServer already used about 16 % of a core. The default and the old timer were measured in turns in that
last period: +5.9 ± 1.4 against +0.1 ± 1.1, 24 pairs each.

The 1x display is cheap because the same movement there is half as many device pixels, so it needs half the pictures.

**The compromise, plainly:** the goal of 30 positions a second at most 6 % is not reached on the notch display. The
default shows 12 to 24 positions a second (19.3 measured, 19.1 on the glass), each step at most 2 device pixels (1 pt)
with a soft front,
for about 6 % of a core in WindowServer (+5.9 ± 1.4, 24 pairs) and 0.3 % in our process while something runs; the old
stuttering ring cost 0 to 4 %. A steady 30 a second costs 11 %. If the owner wants more, `MarkPace.normal.step` is the
one number to turn: 1.6 px gave about 24 a second for 8.3 %.

## Tests

`Tests/MarkKitTests` (pure parts): the percentage ring starts at 12 and runs clockwise, full and empty, the comet fades
behind its head and has nothing in front, empty middle at 13–36 px, ink colours; every change (12 starting phases,
running ↔ %12 / %95 / %66 / %0) starts with the very same picture and never moves more than a small step per 60 Hz
frame, light only forwards except between two percentages; interrupted changes; a percentage glide keeps its start; small
steps do not prolong a glide; the comet's speed stays between 0.5 and 1.5 of its mean and head and tail never touch;
the rate follows the speed and stays on the display's rates; unseen and standing marks want no pictures; a pause keeps the
angle; the still pace draws the same picture at any time; `adopt`; the status item's picture is the still comet; a round
later the same picture comes from the cache; a standing ring stays on whole pixels when its view moves by fractions;
with Reduce Motion the ring cross-fades from the picture it took over; `LinkHandover`: a rate at most half gets its own
link and the old one draws only at the new rate until it takes over, faster rates and small steps go to the running link
(small steps only at a picture), never two pictures of one moment, and a simulation of the measured links with changes
and breathing never leaves a gap longer than a period of the slowest rate wanted, plus two refreshes.

## Pictures

`<scratch>/v2/busy/`: `final.png` (the island at true size, 2x, bat hanging below),
`final-zoom.png` (its mark, 8x), `strip-*.png` and `change-*.png`, `changes-final.png`, `menu.png` / `menu-z.png`
(status item pictures on light and dark), `tb-*.png` (the tab bar on the 1x display, dark and light, tab list),
`row-all.png` (17, 17.1, 14, 13 pt on black, dark glass, light; the last row is Reduce Motion), `isl-all.png`.
`<scratch>/v2/busy-fix/rm-fade-after.png`: Reduce Motion, running → %66 right after a
takeover, at 0, 30, 60, 90, 120, 150, 180 and 240 ms (8x, then true size at 2x; `mark-demo --fade`, off-screen): the
still comet fades into the percentage over 180 ms; the mark's mean brightness rises evenly (26.7, 32.4 … 60.3).

## Integration notes

- `Package.swift`: new targets `MarkKit` and `mark-demo`, test target `MarkKitTests`; `PanelKit` and `NotchKit` depend on
  `MarkKit`.
- `NotchIsland.spinner` keeps its name, but `SpinnerStyle` now has `.automatic` (default, follows the system), `.normal`,
  `.lowPower`, `.still`. Nobody set the old cases.
- The capsule lane (`feat/v2-capsule`, `CapsuleView.setMark(pop:)`) adds a scale spring of its own on the `GlyphView`'s
  layer when the state changes; `MarkLayer` already pops its new sign. Keep one of the two.
- `TabStripView.onTurnStep` and `TabListView.turnStep()` are gone; nothing else used them.
- `IslandPresenter`, `NotchGeometry`, `NotchModel` and `NotchIsland` are untouched.
- `MarkLayer.realign()` (public, new): puts a standing ring back on whole pixels after a move its view's frame does not
  report. `MarkClock.countsCoveredAsSeenForTesting` and `ctl mark covered on|off`: measuring only, while the screen is
  locked.

## Known problems

- The notch display costs more than the 6 % goal (see the compromise above).
- Not seen with the real system settings: Reduce Motion and Low Power Mode were only forced through `MarkClock.paceForTesting`
  / `ctl mark pace`; Increase Contrast only in a unit test of the colours.
- Display sleep and session switch are wired to the same notifications as the mascot's, but only the screen lock happened
  for real (by the owner, during a measurement).
- With Reduce Motion the still comet changes its brightness at 10 pictures a second; with Low Power Mode as well it stands.
- The lab's measurements of single variants (n = 2) are within the noise; only the rows with n ≥ 8 carry a conclusion.
- When a card opens around a running mark, it can stand for up to about 0.1 s before it turns.
- The handover and the picture time were measured with bare display links and in `mark-demo` on the notch display while
  the screen was locked (the marks drawn, but not on the glass). Not seen on the glass, and not on a 60 Hz display.
- Rows of the tab list move inside a scroll view, not by their own frames; if the list ever scrolls by fractions, a
  standing ring there stays where it was drawn until it changes.
- The picture cache is emptied when it holds 600 pictures. One size and colour needs up to 360 of them per kind of
  smear; several sizes or colours turning at once can fill it, and then pictures are drawn again (cheap: our process
  used +0.31 % of a core while something turned).
