---
title: The menu bar
description: "The Zembil icon in the menu bar: its panel, its menu, and the accounts item."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil has no Dock icon. Its home is the bat in the menu bar: from there you reach everything, even when you don't remember a key.

The icon is always the bat. How your tabs are doing (a long command runs, an agent waits for you, a build fails) is shown by the [notch](/docs/notch/), or on a display without a notch by the small capsule in the middle of the menu bar.

## The Zembil panel

Click the icon and a glass panel hangs from it. From the top:

- **The header**: Zembil's name and version, and the key that shows and hides the terminal ("**F1** shows and hides"). The speaker on the right mutes and unmutes Zembil's [sounds](/docs/sounds/). The panel stays open when you click it.
- **Show Zembil** brings the terminal down; while it is down, the button says **Hide Zembil**.
- **New Tab** opens a new tab and shows Zembil. **Settings** opens the settings window. **Agents** opens the [agents dashboard](/docs/agents-dashboard/), on the tab you chose last.
- **Tabs**: every open tab with its state on the right, such as "running", "waiting for you", "finished" or "failed". The current tab is in bold. Click a row to show Zembil on that tab. If a tab has [split panes](/docs/splits/) that are busy too, each gets its own smaller row under the tab. With more than 8 rows, the list scrolls.
- **Claude accounts**, while that feature is on: the active account with its usage, such as "5 h 64% · week 41%". Click it to open the accounts panel. See [Claude accounts](/docs/claude-accounts/).
- **At the bottom**: **Check for Updates…**, **About**, **Tour** (starts the tour again) and **Quit**. **About** opens the About section of the settings window.

![The Zembil panel under the menu bar icon: Show Zembil, the New Tab, Settings and Agents tiles, three tabs with their states, a Claude account's usage, and Check for Updates…, About, Tour and Quit at the bottom](/img/docs/en/menu-panel.webp "Click the Zembil icon.")

Sometimes the top of the panel tells you more:

- **A problem with the key**: an orange warning takes the place of "F1 shows and hides", such as "F1 is in use by another app", with **Use F2** and **Change Shortcut…**. See [The global key](/docs/global-key/#when-another-app-already-uses-the-key).
- **An update** that waits gets a row under the header: "Zembil 1.0.1 is ready" with **Restart Now**, or, when automatic installing is off, "Zembil 1.0.1 is available" with **View Update**. See [Updates](/docs/updates/).

Click the icon again, click anywhere else, or press <kbd>Esc</kbd> to close the panel. The terminal panel stays where it was: opening this panel never brings it down by itself.

## Keyboard in the panel

The panel takes the keyboard as soon as it opens, so you can use it without the mouse:

| Keys | What they do |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Move from line to line |
| <kbd>←</kbd> <kbd>→</kbd> | Move along a line, such as the three tiles |
| <kbd>⇥</kbd> and <kbd>⇧</kbd><kbd>⇥</kbd> | Go through every item |
| <kbd>Return</kbd> or <kbd>Space</kbd> | Choose |
| <kbd>⌘</kbd><kbd>T</kbd> | New tab |
| <kbd>⌘</kbd><kbd>,</kbd> | Settings |
| <kbd>⌘</kbd><kbd>Q</kbd> | Quit Zembil |
| <kbd>Esc</kbd> | Close the panel |

When the panel closes, the keyboard goes back to where it was. A key you hold to close the panel, such as <kbd>Esc</kbd>, does not reach the terminal behind it.

## The classic menu

Right-click the icon, or Control-click it, for a plain menu with the same choices:

- **Show Panel** or **Hide Panel**, with the key after it, as in "Show Panel (F1)"
- **Settings…**
- **Mute Sounds** or **Unmute Sounds**
- **Show Agents** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Zembil Tour** and **About Zembil**
- **Check for Updates…**
- **Quit Zembil**

The tabs with news, the same ones the notch shows, are listed at the top. A problem with the key or an update that waits gets its own line.

![The classic menu of the Zembil icon: Show Panel (F1), Settings…, Show Agents, Zembil Tour, About Zembil and Quit Zembil](/img/docs/en/menu-classic.webp "Right-click the Zembil icon.")

## The accounts item

When you turn on Claude accounts (Settings → **Claude accounts** → **Account switching**), a second icon appears beside Zembil's. It shows the usage of the Claude account Claude Code uses now, and a click opens the accounts panel. To hide it, turn off **Show in menu bar** in the same section; the accounts row in the Zembil panel still opens the accounts panel. Everything about it is on [Claude accounts](/docs/claude-accounts/).
