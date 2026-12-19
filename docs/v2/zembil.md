# The cast: Yarasa, Tekir, Alev, Zembil

Joins `feat/v2-mascot`, `feat/v2-bat` and `feat/v2-flame`. How the system works is in `mascot.md`, the bat in `bat.md`, the flame in `flame.md`.

The bat is the app's icon and its main mascot (the owner's choice, design not to be changed). `MascotKind.offered` is what a picker shows: Yarasa, Tekir, Alev, Zembil. `cursor` and `drop` stay in the code and in `mascot-demo` only.

## One family

Each has its own body; the signs are shared, so a mood is read the same way whoever is there.

| Mood | Sign | Yarasa | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| idle | sleepy or calm, small | wrapped, half-closed eyes | paws over the edge | low flame | pulled up, lids a little down |
| busy | eyes open and something to work with | echo rings | a teal ball of wool | three tall tongues | bread and leek in the basket |
| waiting | **one** limb up, looks at you | one wing open | one paw up | one tongue up | let down on the rope, a card with a prompt |
| done | **both** up, laughing closed eyes | both wings | both paws | both tongues | laughing lids, a star |
| failed | out of shape | one foot, crossed eyes | flat, ears down, frown | blown out, smoke | tipped over, red rim |
| asleep | closed | the cloak shut | head down | an ember | lids shut |

Finish: every open eye has a large and a small light; a thin light rim on the dark side; mint or teal for what they work with.

Changed here to get there: Tekir's busy, waiting and done were the same picture at 18 to 24 pt (idle against done: 0 pixels apart), now they are told by posture; his white paws have a thin grey line for light windows; Zembil no longer looks grumpy when idle and laughs when done, as in the drawing the owner saw; Alev got the second eye light. The bat is as it was.

`CastTests` renders idle, busy, waiting, done and failed at real size, 1x and 2x, over a dark and a light wall: any two differ by more than 100 square points (least: bat below, idle against busy, 114).

## API

```swift
MascotKind.offered            // [.bat, .cat, .flame, .zembil]: the picker's list and order
MascotKind.standard           // .bat
kind.title, kind.canHangBelow // canHangBelow: only the bat
island.mascot                 // now .standard unless set; nil: none
island.mascotPlace            // .below (default) or .beside; MascotPerch.title: "Altında", "Yanında"
NotchIsland.mascotPreview(kind, size:, state:, energy:)
BrandGlyph.statusItemImage()  // template image, 18 pt
```

The glyph is no drawing of its own any more: it comes from `BatFigure`, the figure the running bat is made of. At 1x it is a plain silhouette with eyes, from 1.4 px per point it has wing skin and fingers.

## For integration

1. **Merge.** `feat/v2-app` has this branch up to the cast (3d81201). Still missing: the pointer watcher (`PerchWatch`, `MascotPerch`, `BatTests`) and the documents. `git merge-tree` shows no conflict with 24a7229.
2. **Picker.** Iterate `MascotKind.offered`; a stored kind that is not in it becomes `.standard`. Done in `feat/v2-app`.
3. **mascotPlace.** Show "Yeri" only when `canHangBelow`. Set `mascotPlace` before `mascot`, or the bat first appears in the default place and then moves. Keep `island.isPanelOpen` up to date: that is what sends the bat up when the panel opens. Done in `feat/v2-app`.
4. **Icon.** `Resources/Zembil.icns` and `Resources/Assets.car` go straight into `Contents/Resources`, before `codesign`. Done in `feat/v2-app`.
5. **Info.plist, open:** next to `CFBundleIconFile` = `Zembil` it needs

   ```xml
   <key>CFBundleIconName</key>
   <string>Zembil</string>
   ```

   Without it macOS 27 takes the icns and puts its 16 and 32 px pictures on a grey tile on 1x displays; `Assets.car` is then never used. The plist in this branch is still the old one; the one in `feat/v2-app` counts.
6. **Glyph.** Always `BrandGlyph.statusItemImage()`, accessibility label "Zembil". Until 2026-12-19 the item took the mark and progress of the most urgent tab; the owner: the app's icon must not turn into a spinner, the notch (or the capsule on a Mac without one) already shows it.

## Cost of the bat in its default place

M3 Max, notch display and a 1x display, release build, 2026-12-17 22:59 to 23:25, the owner and other lanes working (WindowServer used 26 to 40 % of a core without us).

| What | Result | Budget |
|---|---|---|
| WindowServer per drawn step, 28 pairs of 3 s still and 3 s of gestures (663 steps) | 3.2 ms, standard error 1.7 | |
| the same at the bat's normal pace, 3.32 steps/s | 1.1 % of a core, standard error 0.6 | 3 % |
| with 14 noisier pairs from before (42 pairs, 986 steps) | 0.7 %, standard error 0.9 | 3 % |
| bat against no mascot at all, 10 pairs of 12 s | +0.1 %, standard error 2.9: too noisy to say more | 3 % |
| our process, two runs of 50 s, pointer busy (1546 and 1041 movements) | 0.11 % and 0.27 % | 0.5 % |
| pace calm, normal, playful, simulated | 1.29, 3.32, 5.17 steps/s | 1.2, 3.2, 5.0, +10 % |
| drawing one step | 0.012 to 0.020 ms | |
| one look at the windows | 0.2 to 0.3 ms | |
| hit test in both places, dots and cards, both displays | 0 points of ours outside the click areas | 0 |

**Fixed on the way:** hearing every pointer movement cost our process 0.61 % of a core (200 s of the owner's own movements), more than the whole budget. Now the first movement wakes the watcher, it looks 4 to 30 times a second depending on the distance, and 0.2 s after the pointer rests nothing runs: 0.09 % for the same movements.

## Playing with the pointer

In the play stages Zembil sinks into its basket and shortens its rope, pulls itself behind the housing (swinging after, since it hangs), and in Playful energy throws a cherry at the pointer that bounces back into the basket (`toss`) or shuts its mouth, peeps, lets itself down its rope and snaps at the pointer (`snap`). Its "enough" endings are its own (content, worn, sulk; sulk turns its back with `nod`). Details and limits: `docs/v2/play.md`; bodies in `Mascot/Play/ZembilPlayer.swift`, `ZembilBodyArt.swift`, `PlayEndings.swift`.

## Looking at it

`mascot-demo --cast out.png [--wall dusk|light] [--backing 1] [--unit 4]` draws all four in every mood; `--moods`, `--film`, `--strip` one of them.

## Known problems

- Zembil is the most expensive: 8 % over the nominal pace (3.36 and 5.4 steps/s normal and playful are inside the 10 % the tests allow, calm 1.3 as well). While waiting the basket hangs about 8 pt below the edge, while busy 1 to 2.
- At 1x the bat's idle and asleep are close (a pair of thin lines).
- The bat going up and down was seen with a pretended pointer; nobody has put a real one on it on purpose. Window buttons are assumed to be 82 x 44 pt.
- Not seen live: falling asleep, Reduce Motion, a real full-screen app.
- The icon has not been looked at in the real Dock and Finder, nor in the dark and tinted styles. The two icon files add 2.7 MB.
- Tests changed on purpose: `ZembilTests.theRopeTellsTheMood` now expects shut eyes in done as well. `feat/v2-bat` had widened one exemption for glance and dozeOff; it is kept.
