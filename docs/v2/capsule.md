# v2 · capsule lane

The island on a display without a notch: a small capsule of dark glass in the middle of the menu bar, a relative of the notch island and not a copy of a notch (no painted camera housing).
Branch `feat/v2-capsule`. Files: `preview/Sources/NotchKit/Capsule/`, changes in `NotchGeometry`, `NotchModel`, `IslandPresenter`, `NotchIsland`, `Mascot/MascotEnvironment`, `SessionKit/TabActivity`, `TerminalPreview/AppController+Tabs`, `mascot-demo`; tests `NotchKitTests/CapsuleTests.swift`, `SessionKitTests/TabActivityTests.swift`.

## The look

Three looks were built on real glass and put on the 1x display over a bright, a dark and a busy wallpaper (`variant-*.png` in the lane's scratch folder):

| | |
|---|---|
| Duman: even smoke | grey and flat over bright wallpaper, looks like a search field |
| **Mürekkep: housing black around the mascot, flowing into dark glass, hairline rim** | best contrast everywhere, clearly kin of the notch island; **chosen** |
| Berrak: clear glass that adapts | elegant over bright, unreadable over busy; would need the wallpaper's brightness, which needs screen recording permission |

All four characters (bat, cat, zembil, flame) sit well in it. A 1 pt rim with a soft gradient keeps the edge on a dark menu bar; the glass is `NSGlassEffectView` with a dark tint, the ink (`CapsuleInk`) is one layer with the black well around the mascot, the progress fill and the state light.

## What it shows

From left to right, all on whole points, the margins even:

- **Working.** Mascot (alive, the user's character) · what runs: the agent ("Claude Code"), else the command line · the folder, or the topic an agent works on, in grey when there is room · `+2` when more tabs run · the time since the work began ("0:42", "12:08", from one hour on "1 sa 4 dk") or the percentage · the busy mark (`GlyphView` as it is). The time's place is laid out for the widest text of its span ("0:00", "00:00", "0 sa 00 dk", "00 sa 00 dk"), and from the last step before a new span for the next one: at 9:59, 59:59 and 9 sa 59 dk the capsule grows on its spring while the narrower text is still on show, so the words never meet ("we1 sa 1 dk" before) and never blink; it does not narrow again on the hour. With a percentage the capsule itself fills softly from left to right behind the text.
- **Waiting.** The question's subject, or who asks, with the folder or the agent's topic as above, and the orange mark; a soft orange light rises in the glass on the mark's side. No time: a question is not a race.
- **Done / failed.** Name, "bitti" / "hata", how long it took, the green or red mark and a faint light of that colour. When cards open by themselves they say it (see below); when they do not (`cardSeconds` 0), the capsule says it for 5 s. Afterwards it is the mascot and the mark until the result is seen.
- **Nothing to report.** The capsule closes. Where the mascot lives on this display (no notch display at all) a 42 pt capsule stays as its home.
- **Long text** loses, in this order: the program's folders (`/usr/local/bin/python3` → `python3`), the verb ("Claude Code çalışıyor" → "Claude Code" when that lets the folder stay; beside an agent's name, while it works and while it asks, a topic or folder that is too long is cut, so that several agents can be told apart; beside a command the folder is whole or away), whole words from the end, and only if one word is too long, its middle (`egitim_ve…la.py`), keeping the end of a file name.
- **VoiceOver.** The capsule is one element: "Claude Code çalışıyor, zembil, 42 saniyedir"; "pnpm build, web, yüzde 66"; "pnpm test, bitti, 1 dakika sürdü"; a click opens the tab as on the notch.

## Widths and the menus of other apps

- Width follows the content. The room is `min(260, 15 % of the display, display − 2 × 810)`: 1920 pt → 260, 2560 → 260, 1728 → 108, 1680 and narrower → 0, which means the compact form: mascot and mark, the percentage if there is one (≈ 54 to 90 pt).
- **There is no way to know without permission where an app's menus end.** The Accessibility API and screen recording need permission; on macOS 27.3 status items are not in `CGWindowListCopyWindowInfo` either (checked: only the menu bar's own window and the Notification Centre are listed at those levels). So the rule is fixed: the capsule never reaches farther from the middle than 810 pt from the left edge allows. The number comes from real menus measured in Turkish and German, menu width = 44 + text width + 19 per item: Photoshop (tr) 803, Android Studio 786, Photoshop (de) 789, IntelliJ 759, Chrome 726, Xcode 719, Figma 709. An app with more menus than Photoshop on a display narrower than about 2100 pt can still meet the capsule; then the capsule is drawn over its last menu title, the menu still opens with its first letters. On the right, status items would have to fill 810 pt before they meet it.
- **Height** follows the menu bar: 24 pt bar → 20, 30 → 24, 33 and 37 → 26, vertically centred, on whole points. Sharp at 1x: every edge, text baseline and the mascot sit on whole points.

## Cards

The cards (hover list, question, result) grow out of the capsule: the capsule shrinks to its compact form and stays in the menu bar as the neck, the 440 pt card hangs 3 pt below the bar and is joined to it with concave curves, as one shape of glass (a `CAShapeLayer` mask over the glass). Going back is the same movement reversed. All edges are springs (`Glide`); the wings follow the depth with a spring of their own, so a reversal half way never jumps (tested frame by frame at 120 Hz). The words of the card appear in the last part of the way, once no edge can cut them; the capsule's own words leave where they are (they fade at the width they were laid out for and never reflow). Once the card has gone, what it held leaves the window, so the marks of the list rows stop with it.

**Reduce Motion:** nothing moves. The whole capsule fades out as it is (0.1 s), changes while nobody can see it, and fades in (0.15 s): no word is cut by a shape that jumped and the old shape never shows through the new one. A new value on the same words and shape (the time, a percentage) changes in place. When the capsule closes it fades before its window is ordered out.

**Increase Contrast, Reduce Transparency** switched while something is on show: the words, the rim and the glass follow at once. The rim is there from the start, on the mascot's home too.

Clicks: the window takes clicks only where something is drawn (see below) and the hit areas are the capsule, the neck and the card, never the menu bar beside them. While a card is open the capsule's resting area shrinks to the neck; the pointer beside the neck is still over the card's area, so the card stays open. `barprobe` in the demo asks the window server 60 times a second during each movement who gets a click in the bar between ±134 and ±225 pt from the middle: 0 of about 3300 checks were ours.

## Menu bar hidden (full screen)

While a full-screen app hides the menu bar on that display, running work shows nothing there; questions and results come as a card on their own, 10 pt below the top, with the 26 pt mark at their left. A display counts as hidden only when no menu bar window is on it **and** a window covers its full height, so an auto-hiding menu bar on a normal desktop does not count. The test hook `pause menuBarHidden` does the same.

## Time

- `NotchItem.started` is the true start: the agent's first working report of a turn, or the command's start (`TabActivity.workSeconds`). A question in between and progress updates keep it. When the island held work back (`minimumSeconds`) it shows with the start it had, not the moment it appeared. `NotchItem.took` is measured once when the result arrives.
- One one-shot timer in `NotchIsland`, aimed at the next moment a visible clock changes its text (the next second; from one hour on, the next minute). It is armed only while a clock is on a capsule or a list that can be seen: not when the window is ordered out, covered by other windows, the display asleep or the screen locked. There is no other timer. When a step needs a wider place (`CapsuleView.refresh` says so, `RunClock.room`), the capsule is laid out anew; that happens three times in ten hours.
- `RunClock` counts sleep (`CLOCK_MONOTONIC_RAW`), so after a night the time is still right.
- The notch display looks as before; its hover list shows the elapsed time for running items without a percentage, in the place where the percentage goes. That place is 70 pt as before; from ten hours on it widens for "10 sa 59 dk" (71 pt in the list's font).

## A second mascot

When a notch display exists the mascot lives there; each capsule on another display gets a guest of the same character, one energy level quieter, paused whenever it cannot be seen.

## Two things learned on the way

- A window whose `ignoresMouseEvents` was set to `true` once and then back to `false` takes clicks in its transparent parts too; a window where it was never set lets clicks through transparent pixels. So the capsule's window never touches that property and the click areas are only what is drawn.
- `NSView` has `isOpaque`; a stored property `opaque` in a subclass does not compile (name clash with the Objective-C getter).

## For the app

```swift
island.capsuleWithoutNotch = true          // the setting that was already there
island.show(.busy, tab: id, name: name, text: line, progress: p, headline: h,
            what: activity.workName, elapsed: activity.workSeconds(now: now))   // a result's elapsed is how long it took
```

`TabActivity.workName`: the agent of a waiting or working report, else the result's command or agent, else the command of a progress bar. All text goes through `StatusText.sanitize` in `NotchModel`.

Sounds (feat/v2-sounds): the island's news can play a short sound, one per moment, only for a tab the user is not looking at by default; the app derives them from the same `TabActivity` and `ToolSense` states the island shows, so a sound always has its card or capsule. Rules, defaults and settings: `docs/v2/sounds.md`.

## mascot-demo

`mascot-demo --ctl capsule --display 1 --card 0` listens to `ctl capsule …` (so that it does not hear another lane's demo):

| | |
|---|---|
| `show run\|hour\|long\|bar\|many\|wait\|done\|failed\|none` | ready states; `state busy what=pnpm_test ago=728 …` for any other |
| `stage bright\|dark\|busy\|off [display]` | a painted piece of wallpaper with a menu bar behind the capsule, so pictures show nothing private; the log prints the rectangle for `screencapture -R` |
| `bar 24\|30\|37\|0\|own` | lay displays without a notch out for that menu bar height |
| `looks contrast solid still \| off` | draw as with Increase Contrast, Reduce Transparency, Reduce Motion, without changing the settings |
| `slow 6` | movements six times slower, for pictures of the way |
| `barprobe 1.2 <command>` | who gets clicks in the menu bar beside the capsule while the command's movement runs |
| `hover on\|off`, `pause menuBarHidden`, `scan`, `info` | as before; `info` also prints the clock (pending, steps, what VoiceOver hears) and the guests |

Without a window on screen (the screen may be locked; the glass is drawn by the window server and masks are not drawn in the process, so a flat tint stands in for the glass and a plain line for the rim):

| | |
|---|---|
| `mascot-demo --capsules out.png [--times 3600@3660,…] [--screen 1920] [--bar 30] [--backing 2]` | running work laid out at the first time, then stepped on to the second as the island's clock does it, beside a fresh layout |
| `mascot-demo --capsule-film out.png --move grow\|close\|open [--frames 16] [--fps 60]` | a movement frame by frame, stepped by hand: the capsule making room at 59:59, closing to the mascot's home and opening from it with Reduce Motion |

## Numbers

The lane's first figures (HP 24es at 1x, 3 rounds) called `show bar` a turning mark. It is not: with a percentage the ring is determinate and stands still, so "bar against nothing moves" (+0.3 % of a core, standard error 0.4) compared two still capsules, and the "expensive clock" (+4.8 %) was the 4 Hz ring and the clock together. The checker measured again with 15 rounds; those numbers replace the first ones:

| What | Result | How |
|---|---|---|
| WindowServer, running capsule (4 Hz ring and clock) against the still bar | +0.59 % of a core, standard error 0.49, n = 15 | checker, release build, built-in Retina display at 2x (`display plain0`, capsule as wide as on a 1920 pt display), mascot off; 5 holds of the lock, 3 rounds each, parts of 5 s in alternating order; `ps -o cputime` of WindowServer, whose base load was 5.8 % of a core |
| WindowServer, the clock alone (spinner still) against the bar | −0.23 %, standard error 0.54: no measurable cost | same |
| WindowServer, the 4 Hz ring alone against the bar | +0.81 %, standard error 0.50 | same |
| Own process | 0.08 s of CPU in 75 s | same |
| Clicks in the menu bar beside the capsule while it moves | 0 of about 3300 window-server checks | `barprobe`, 7 movements (lane) |
| Our pixels outside the click areas | 0 at rest; 6 points of about 13 500 with a card (the concave curves where the neck meets the card, in the lowest 3 pt of the menu bar) | `scan` (lane) |

Not measured on a 1x display. In the branch where this lane is merged with the busy mark (`feat/v2-busy`), the ring is drawn by MarkKit's shared clock instead of a 4 Hz timer; its cost is in `docs/v2/busy.md`.

## Not done, not checked

- The WindowServer numbers above are the checker's, on the 2x built-in display; not on a 1x display. The quieter second mascot on a capsule display was not measured.
- The fixes after the check (the time's place, the card that is emptied, the neck as the only click area in the bar with a card, Reduce Motion, contrast switched live, the hover list from ten hours on) are covered by unit tests with the system's fonts and by pictures drawn without a window (`--capsules`, `--capsule-film`); they were not looked at on a display, which was locked and had no display without a notch at the time.
- Menu bar heights 24 and 37 pt, no menu bar, and the looks with Increase Contrast, Reduce Transparency and Reduce Motion are in the demo (`bar`, `looks`) and the heights in the tests, but were not looked at on the display: the 1x display was gone when it was their turn.
- The notch display was not compared picture by picture before and after. Its code path was read through: the only change is the elapsed time in the hover list for running items without a percentage; all earlier notch tests pass unchanged.
- The app itself (Zembil) was not started with the capsule: the owner's copy was running and a second one would register the global key. The host side is covered by `TabActivityTests.whatRunsAndSinceWhen` and the build.
- VoiceOver was not switched on; the label was checked through `info` (what it would read) and the tests.
- That the clock stops while the display sleeps, the screen is locked or the capsule is covered rests on the same `isSeen` the mascot uses; it was not tried live for the clock.
