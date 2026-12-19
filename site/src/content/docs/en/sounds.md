---
title: Sounds
description: Short sounds when an agent needs you or a long command ends, and how to change or mute them.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil can play a short sound when something happens in a tab you are not looking at: an agent asks you something, a long build ends, a test run fails. Every sound belongs to news the [notch](/docs/notch/) shows too, so you can look away from the screen and still know when to come back.

## When Zembil plays a sound

| Event | When | Sound |
|---|---|---|
| **Waiting for you** | An agent asks for approval or an answer | Glass |
| **Agent finished** | An agent ends its turn | Hero |
| **Long command finished** | A command that ran at least the notch's **Minimum time** (10 seconds by default) ends well | Bottle |
| **Error** | Such a long command, or an agent, ends with an error | Basso |
| **Terminal bell** | A program rings the bell or sends a notice | Tink |
| **Account switched** | [Claude accounts](/docs/claude-accounts/) switched by themselves | Purr, off by default |

All of them are macOS's own short sounds. **Account switched** is listed only while Claude accounts are on, and it plays only for a switch Zembil made by itself (at a limit, or back to an account higher in your order), never for one you made. When an update is ready, its notice in the notch plays a sound of its own, Submarine, while **Play sounds** is on. It has no row in the list, and muting silences it too.

## One moment, one sound

Zembil keeps the sounds calm:

- **Only where you are not looking.** If the tab is in front of you, it stays quiet. Looking means: the panel is down and has the keyboard, the tab is the one on screen, and you are at its newest line, not scrolled back.
- **One sound for a burst.** News that arrives within half a second plays one sound, the most important one: **Waiting for you**, then **Error**, **Agent finished**, **Long command finished**, **Account switched** and **Terminal bell**. Six builds that finish together make one sound.
- **No repeats.** The same news from the same tab within 5 seconds plays once. Sounds are at least 1.2 seconds apart, and the same event plays at most once every 4 seconds. When a second agent asks soon after the first, you still hear it, 4 seconds after the first.
- **A bell that belongs to news is not heard twice.** Many programs ring the bell when they finish or ask something. A bell within 2 seconds of other news from the same tab is taken as part of it. This is why a bell alone sounds about 2 seconds late.
- **A quiet start.** Nothing plays in the first 8 seconds after Zembil starts, or in the first 3 seconds of a new tab or pane, so a shell's first prompt is not news.

## Change the sounds

Open the settings and choose **Sounds** in the sidebar (<kbd>⌘</kbd><kbd>5</kbd>). The **Sounds** capsule at the lower right of the notch picture in **Notch** (it says **On** or **Off**) leads there too. The section has:

- **Play sounds**: the main switch.
- **Volume**: how loud, as a part of your Mac's own volume. The default is 60%. Zembil never changes your Mac's volume. When you let go of the slider, you hear the new level once.
- **Events**: one row per event, with a play button to hear it, the chosen sound, and a switch.
- **Also when I’m looking**: plays sounds for the tab in front of you too. Off by default.
- **Default Sounds** at the top right: puts every event's sound and switch, the volume and **Also when I’m looking** back as they came. The main switch stays as it is.

Click a sound to choose another one from the list: **No sound**, the macOS sounds, and **Your sounds**. Choosing a sound plays it once and turns the event on; choosing **No sound** leaves the switch as it is.

![The Sounds section of the settings window: Play sounds, Volume, and each event with its sound and its switch](/img/docs/en/settings-sounds.webp "Settings → Sounds")

## Your own sounds

Put sound files in the `Sounds` folder of your Library (`~/Library/Sounds`), or in `/Library/Sounds` for everyone on the Mac. They show up in the lists under **Your sounds**. Zembil reads AIFF, WAV, CAF, MP3, M4A, SND and AU files; it lists them by name and plays them with macOS, without copying them.

Zembil reads the list when you first open the settings. A sound you add while Zembil runs shows up after you quit and open Zembil again.

If a sound you chose is gone later, the event plays its default sound instead, and the list shows the missing name with "Not on this Mac".

## Mute

Click the speaker at the top right of the [menu bar panel](/docs/menu-bar/) to mute every sound at once; click it again to bring them back. The classic menu (right-click the Zembil icon) has the same choice: **Mute Sounds**, or **Unmute Sounds** while muted. Both turn **Play sounds** off and on, and muting also stops a sound that is playing. The panel stays open, so you can see the speaker change.

> [!NOTE]
> macOS Focus and Do Not Disturb do not silence Zembil's sounds. macOS does not let an app like Zembil see whether a Focus is on without asking for extra permission. Use the speaker in the menu bar panel instead.

Zembil plays its sounds through the output chosen in System Settings → Sound → **Output**. The **Play sound effects through** choice there does not apply to them.
