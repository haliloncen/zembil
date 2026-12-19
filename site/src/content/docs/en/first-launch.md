---
title: First launch and the tour
description: What happens the first time you open Zembil, and how the short tour shows you around.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## The first time you open Zembil

Zembil lives in the menu bar. It has no Dock icon and no ordinary window: the terminal is a panel that drops down from the top of the screen.

The first time you open it, the panel comes down by itself, once, and a small glass note in its bottom right corner says **Welcome to Zembil**. That note is the start of the tour.

![The tour's first note in the bottom right corner of the panel: Welcome to Zembil, press F1 to hide the panel, with the bat hanging at its left and a row of dots](/img/docs/en/tour-first.webp "The tour starts with the key that shows and hides Zembil.")

After that, Zembil stays out of the way. When it opens at login, the panel does not come down and no note appears; the tour waits until you open the panel yourself. If you want Zembil to start with your Mac, turn on **Open at login** in Settings → **General**.

> [!TIP]
> <kbd>F1</kbd> shows and hides the panel. If another app already uses F1 when Zembil starts for the first time, Zembil takes <kbd>F2</kbd> instead and tells you so. To change the key, see [The global key](/docs/global-key/).

## The tour

The tour teaches by doing. Each note asks for one small thing, and it is ticked when you actually do it in the app, not when you click the note. A short "Nice." or "Well done." follows, and the next note comes when you are ready. A row of dots shows how far you are.

| Note | What to do |
|---|---|
| **Hide and bring back** (the very first time, **Welcome to Zembil**) | Press the global key (<kbd>F1</kbd>) to hide the panel, then press it again. |
| **Open a new tab** | Press <kbd>⌘</kbd><kbd>T</kbd>, or click **+** beside the tabs. |
| **Move a tab** | Drag a tab left or right along the row. |
| **Split the view** | Drag a tab to the right edge of the terminal, or press <kbd>⌘</kbd><kbd>D</kbd>. |
| **Make room** | Drag the line between two panes, or the bottom edge of the panel. |
| **Name a tab** | Double-click a tab and type a name. |
| **What does a tab cost?** | Rest the pointer on the small dial in a tab. |
| **The notch keeps watch** | Hide the panel, then click the island on the notch. |
| **Open the settings** | Press <kbd>⌘</kbd><kbd>,</kbd> or click the gear. |
| **Pick a theme** | Choose any theme in the settings. |
| **Meet the others** | Choose another mascot, or make it livelier. |

That is eleven tasks on a Mac with a notch. If none of your displays has a notch, the island task is called **The menu bar keeps watch** and asks you to click the capsule in the middle of the menu bar instead. If you turned that capsule off, the task is left out. More about the island: [The notch and the mascots](/docs/notch/).

If you do a task before its note comes, the tour ticks it quietly and skips it. When everything is done, a last note says **You’re all set**; click **Close**, or just keep working.

## The tour never gets in your way

- The note never takes the keyboard and never covers what you type.
- It leaves the moment you type into a shell or a command starts, and no note comes while a command runs. It comes back after a quiet moment: about 8 seconds the first time, longer each time it had to leave, up to a minute.
- The settings open in their own window, so the note stays where it is, at the bottom right of the panel.
- Notes only appear while the panel is down. Your progress is kept, so the tour picks up where you left it, even after you quit Zembil.

## Later and Don’t show again

Every note but the last has two buttons:

- **Later** hides the tour for three hours, or until Zembil starts again.
- **Don’t show again** ends it for good. You can still bring it back yourself (below).

## Take the tour again

Any of these brings the next note at once:

- **Tour** at the foot of the settings sidebar.
- **Tour** in the footer of Zembil's menu bar panel (click the Zembil icon in the menu bar).
- **Zembil Tour** in the menu you get when you right-click or Control-click the Zembil icon.

If you had finished every task, the tour starts again from the beginning.
