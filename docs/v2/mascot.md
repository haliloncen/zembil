# Lane mascot: life in the notch

A small creature lives beside the camera housing, also when nothing happens. It is part of `NotchKit`; `mascot-demo` runs the island alone.

## What exists

Four characters, drawn with Core Animation shape layers (no images), crisp at 1x and 2x: **İmleç** (`cursor`, a terminal cursor block), **Tekir** (`cat`, a tabby whose paws and tail hang out of the notch), **Yarasa** (`bat`, sleeps upside down in its wings), **Damla** (`drop`, a drop of glass hanging from the edge).

| File (`Sources/NotchKit/Mascot/`) | Job |
|---|---|
| `MascotKind` | public enums |
| `MascotRig` | pose channels on springs, keyed scripts, interruptible; knows when a pose is only held |
| `MascotArt` + `CursorArt`, `CatArt`, `BatArt`, `DropArt` | pose to paths |
| `MascotGesture` | poses per mood, the script of every gesture |
| `MascotBrain` | the scheduler: pure, seeded, with its own clock argument; moods, priorities, step budget, pauses |
| `MascotView` | one living character (and `MascotPreviewView` for the picker) |
| `MascotEnvironment` | sleep, lock, menu bar, Low Power Mode, Reduce Motion |
| `MascotSheet` | contact sheets and filmstrips |

**Resting place: a 38 pt ear on the left of the housing.** The other idea, hanging below the housing's lower edge, was tried on the real screen (`ctl mascot edge on`): the character has to be about 60 % of the size to stay within 22 pt, and it covers whatever window lies under the menu bar. In the ear it is full size, on black, and only the cat's tail and paws reach below the edge (13 pt at most). The ear spans x 728.5 to 771.5 on this Mac including its fillet; the last menu of Chrome ends at 726. The mascot keeps this place in every small view; the status mark and the percentage are in the right ear. In a card it glides to the left of the text and grows (x1.5 standing, x2 hanging), the mark becomes its badge.

**Moods.** idle, drowsy, asleep, busy (works along, looks at the ring), waiting (alert, then nudges at growing intervals: about 18, 32, 46, 60, 74 s, then every 2.5 min), done (joy, 4 s), failed (dismay, 7 s). Asleep after 2.5 / 4.5 / 9 min without activity (calm / normal / playful). Petting: the pointer has to stay on the notch for 0.12 s.

**At once (2026-12-18).** Within 150 pt the eyes follow the pointer on top of any gesture and the head goes a little along (per creature; energy scales it; Reduce Motion and Low Power Mode: eyes only). A fast pass close by gives a small start, a click a bounce (and the island's own click), a right click a perk and a small glass menu ("Take a Stroll", "Play"; a row only when it would work). While the pointer rests on the creature at home a small window of ours lies over it, so the click is the creature's (`ClickCatcher`); a right click on the island is a right click on the creature (the hanging bat's way). A pointer that stays near for 1 s is company: the sleep clock starts again and a sleeper wakes and looks. See play.md, "Anında", and stroll.md.

**Still between gestures.** No display link, no running Core Animation, no repeating timer; one pending timer for the next appointment. Paused, not even that.

## API (all additive)

```swift
island.mascot = .bat                 // default (MascotKind.standard); nil: none. The cast for pickers: MascotKind.offered
island.mascotEnergy = .normal        // calm, normal, playful
island.minimumSeconds = 0            // shorter work never shows; questions and unannounced results always do
island.cardSeconds = 5               // 0: cards never open by themselves
island.hoverDetails = true           // hover opens cards and the list
island.showsStatus = true            // false: only the mascot
island.capsuleWithoutNotch = true    // glass capsule on displays without a notch
NotchIsland.mascotPreview(kind, size:)                    // transparent, put it on something dark
NotchIsland.mascotPreview(kind, size:, state:, energy:)   // acts the state once when it is first seen
```

`IslandView` has a new case `.perch` (idle, mascot at home). `morph(for:)` still starts at the bare notch in that view.

## mascot-demo

`ctl mascot <cmd>`: `kind`, `energy`, `do <gesture>`, `state busy 66 tab=1`, `clear`, `card S`, `minimum S`, `details`, `status`, `capsule`, `hover on|off`, `click`, `panel open|closed`, `display auto|plain|N|plainN`, `pause|resume <reason>`, `simulate sleep|wake|session-off|session-on`, `picker on|off [light]`, `edge on|off`, `info`, `scan`, `menubar`, `quit`. Offline: `--sheet out.png`, `--strip out.png --kind cat --gesture stretch`.

## Numbers

Measured on the M3 Max with the notch display and an external 1x display, 2026-12-17 21:43 to 22:08, while other lanes and the owner were working (WindowServer already used about 25 % of a core).

| What | Result |
|---|---|
| WindowServer, living mascot against the same mascot standing still, normal energy, 16 alternating pairs of 13 s (208 s each side) | +0.4 % of a core, standard error 1.6 |
| WindowServer per drawn step, 42 pairs of 3 s with constant gestures (881 steps) | 6.6 ms, standard error 1.7 |
| the same, times the 3.25 steps/s of normal life | about 2.1 % of a core (budget 3 %) |
| our process, normal energy | 0.14 % of a core (budget 0.5 %) |
| average pace over 180 s, 20 seeds, simulated | calm 1.0, normal 3.1, playful 4.7 steps/s; about 4, 15, 23 gestures per minute |
| paused 4 to 5 s each (display sleep and session switch simulated, menu bar hidden by command) | 0 steps, no pending timer, CPU +0.001 s |
| hit test, every second point, in none, perch, nudge, mini, dot, toast, ask, list | 0 points of ours outside the click areas; idle area is the notch rectangle as before |

The noise is larger than the effect, so neither figure alone proves the 3 % limit at 95 % confidence. The comparison is against a still mascot on screen, not against `mascot = nil`. Playful would cost about 3 % by the same reckoning.

## Known problems

- Not seen live, only in unit tests or sheets: falling asleep (takes 4.5 min, visible runs are limited to 60 s), Low Power Mode, Reduce Motion.
- Petting was triggered by command only; nobody has put a real pointer on it yet.
- Not verified with the real thing: display sleep and session switch were simulated by posting the notifications inside the process; locking the screen and a real full-screen app were not tried. The lock uses `com.apple.screenIsLocked`, a notification name Apple does not document; window occlusion is the second net.
- The menu bar check reads `currentSystemPresentationOptions` and the Window Server's menu bar windows (`CGWindowListCopyWindowInfo`, public). It is asked on space and app changes and before every gesture.
- The character looks at a near pointer only when its scheduler wakes up anyway; it does not follow the pointer. Whether a tracking area on a window that ignores the mouse reports the pointer could not be tested without moving it.
- When a result card opens, the mark crosses the title for about one frame on its way from the right ear.
- The left ear covers 43 pt of the menu bar next to the housing. An app whose menus end beyond x 728 on this display gets its last title covered (clicks still reach it).
- `SessionKit.TabActivity.minimumCommandSeconds` (5 s, fixed) filters before `minimumSeconds` does.
