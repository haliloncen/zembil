# Alev: the flame mascot

`MascotKind.flame`, title "Alev". A small living fire, no match and no stick. It keeps what the owner liked in `kibrit.html` (warm yellow body with a gloss, dark oval eyes, small smile, orange and red tongues) and follows the rules of `mascot.md`.

| File | Job |
|---|---|
| `Sources/NotchKit/Mascot/FlameArt.swift` | pose to paths and light |
| `Sources/NotchKit/Mascot/FlameMoves.swift` | its moods and every gesture |
| `Tests/NotchKitTests/FlameTests.swift` | heights, silhouettes and colours from rendered pixels, the budget of a burst |

Shared files got one line or one `case` each: `MascotKind`, `MascotArt.make`, `MascotMoves.pose/script`, and the channel `ash` (0 burning, 1 blown out) in `MascotRig`.

## Where it lives

It stands in the ear, on the lower edge, as on a hearth. Fire climbs, so hanging it from the notch like the match would turn it upside down, and sitting on the edge with something dangling below would need a part that is not fire. In the ear it has black behind it, which is what makes a small flame glow, and 32 pt of height above it, which is its scale: the more there is to do, the higher it burns. A thin warm light lies on the edge under it. High up it finds the screen's edge and spreads under it instead of being cut off.

## One outline

The whole creature is one closed curve of eight nodes. Five shapes were drawn by hand (low, high, side tongues as arms, ember, blown out) and are blended, so no mood is a scaled copy of another. The left tongue is also the arm that waves. The core with the face is a drop of light in front of it.

| Mood | Height | Still picture |
|---|---|---|
| idle | 20 pt | one leaning tongue, small glow, smile |
| drowsy | 16.5 pt | lower and wider, half-closed eyes |
| asleep | 12 pt | amber ember with three stubs, closed eyes; not red |
| busy | 27 pt | three tongues, a torn-off fleck, looks at the ring |
| waiting | 27.5 pt | left tongue raised as an arm, wide eyes to you, brightest |
| done | 25 pt | both tongues up, laughing |
| failed | 15 pt + smoke | dark body, wet lock, worried pale eyes, one small flame that caught again |

Failure: a gust takes the fire, about 1.5 s of smoke, then a first small flame catches; when the mood ends (7 s) the fire runs through the whole body again.

Channels, as this character reads them: `wing` how high it burns, `reach` a lick higher for a moment, `armL`/`armR` side tongues as arms, `tail` sway, `curl` sway of the arms, `tint` heat, `flap` the spark it tosses, `trail` smoke, `bubble` embers (hearts while stroked), `spark` the burst of joy.

## Cost

Flicker exists only inside gestures (`fidget` 0.4 s, `work` 1.4 s); between them nothing runs. Average over 20 simulated lives: calm 1.25, normal 3.24, playful 5.08 steps/s, allowed 1.2, 3.2, 5.0 plus 10 %. Measured on 2026-12-17 (release build, `do work` four times in 7.3 s, twice per character, the owner working meanwhile): own process about 0.36 ms per step, the cat 0.29; WindowServer 2.58 and 2.63 s of CPU against 2.39 and 2.94 with the cat and 1.82 with no mascot.

## Playing with the pointer

In the play stages Alev bends away from the pointer as from a draught, hides behind the housing with only its light showing, and in Playful energy flares at the pointer (`flare`) or leaps at it and lights a small flame at the pointer's tip that burns down on its own (`leap`). Its "enough" endings are its own (content, worn, sulk). Details and limits: `docs/v2/play.md`; bodies in `Mascot/Play/FlamePlayer.swift`, `FlameBodyArt.swift`, `PlayEndings.swift`. `FlameArt.ceiling` moves the screen's top edge for the drawing that flies out.

## Looking at it

`mascot-demo --sheet out.png --kind flame --unit 8`; `mascot-demo --strip out.png --kind flame --gesture dismay --mood failed --from busy` (`--from`: the mood it comes out of, new).
