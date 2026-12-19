# The bat

The main mascot, drawn after `research/ad-ve-maskot-2026-12-17/yarasa.html` (the owner's choice, not to be restyled): black like the
notch, big mint eyes with two highlights, mint inner ears, folded wings with fine ribs, a thin light rim, two feet on the edge.
Rules it shares with the other characters (budget, stillness between gestures, pauses) are those of the mascot system.

## Files (`preview/Sources/NotchKit/Mascot/`)

| File | What |
|---|---|
| `BatFigure.swift` | Pure geometry: a pose becomes paths, fitted into `MascotLook.depth` and `.room`. Unit: points, (0,0) is the edge, y down |
| `BatArt.swift` | The layers that draw it |
| `BatMoves.swift` | Resting poses, all gestures, the entrance |
| `MascotPerch.swift` | `MascotPerch` (below, beside), sizes per place, `PerchZone`: when it leaves, which spot is free |
| `PerchWindow.swift` | The click-through window it hangs in, under the island's own window |
| `PerchWatch.swift` | Pointer (the first movement wakes it, then it looks as often as the distance asks until the pointer rests), panel and window buttons; tells it to go up or come down |
| `MascotPlaceSheet.swift` | Offline pictures in the real place (`mascot-demo --moods`, `--moments`, `--film`, `--cost`) |

## Moods

idle: wrapped, sleepy eyes, an ear twitches · busy: eyes open, echo rings · waiting: one wing open, looks straight at you · done: a loop,
then both wings half open and laughing eyes · failed: hangs by one foot, crossed eyes · asleep: the cloak closes over the face.
Also: yawn, stretch, glances at the pointer, peeking with one eye, swinging, petting (a heart), dreaming.

## Public API

- `NotchIsland.mascotPlace: MascotPerch` — `.below` (default) or `.beside`; may change while it runs. Titles for the settings window:
  `MascotPerch.title` ("Altında", "Yanında").
- `MascotKind.canHangBelow` — only the bat. Show or enable the setting only then; the others keep their ear and ignore it.
- On a display without a notch the bat always sits in the capsule.
- `NotchIsland.mascotPreview(_:size:state:)` draws it for pickers as before.

## Below

- Covers at most 24 pt under the edge, asserted for every step of every gesture in every mood.
- Its window ignores the mouse always. The island underneath keeps its plain shape: no ear, normal cards; the bat rides on the lower edge.
- Goes up when the pointer comes within 34 pt from below or from the side, comes down 0.7 s after it is 52 pt away. On the notch itself the
  pointer is welcome: that is petting.
- Its eyes are shut as it dozes; a pointer within 150 pt opens them and they follow it (play.md, "Anında"). It is the one creature the open panel keeps from strolling and from a game asked for from its menu: it hangs where the panel drops.
- It cannot be clicked from below (it goes up first), so a right click or a Control-click on the notch it hangs from is a right click on it: a perk and its menu. While the menu is open it does not go up for the pointer on its way down to the menu (`PerchWatch.menuOpen`); after a choice the pointer counts again. A left click on the notch opens the panel as always.
- Goes up when the panel opens. When a window's close, minimise and zoom buttons lie under it, it comes down 58 pt to the left or right; if
  nothing is free it stays up. Looked at before every gesture, after app and space switches and when the island changes size.
- Not there while the menu bar is hidden (full screen).
- While it is up nothing is drawn and no timer runs.

## Beside

Same place as the other characters' ear (38 pt). 1.3 times bigger, lighter fur and rim (`MascotLook.onBlack`). At most 1.2 wings open, because the ear
is narrow. In cards it hangs left of the text with the state mark as its badge.

## Numbers (2026-12-17, release build, this Mac)

| | |
|---|---|
| Drawing one step | 0.011 to 0.020 ms (cat 0.016 to 0.020) |
| Pace, normal energy | 14 gestures and 199 steps a minute (cat: 14 and 199) |
| Idle, 12 s between gestures | 0.29 s of CPU time before and after |
| Busy, 15 s | 65 steps, 0.055 s of CPU time |
| One pointer movement | under 1 µs in our handler, but 0.1 to 0.2 ms to have it delivered |
| Pointer, the owner's own movements, same ones for both, 200 s | hearing every movement 0.61 % of a core; hearing the first one and then looking 4 to 30 times a second 0.09 % |
| One look at the windows | 0.7 ms |

## Known limits

- The place of the window buttons is assumed (82 x 44 pt from the window's corner); other controls at the top edge of a window are not recognised.
  The bat lets clicks through and leaves when the pointer comes.
- A window dragged under a resting pointer is noticed at the next gesture, app switch or pointer movement near by.
- On a light window the rim disappears and the silhouette alone carries it; the echo rings have a deep mint edge there.
