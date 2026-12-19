---
title: The global key
description: Show and hide Zembil from any app with F1, or choose another key.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil has one key that works everywhere: <kbd>F1</kbd>. Press it in any app and the terminal panel comes down from the top of the screen. Press it again and the panel goes away.

## Press F1

<kbd>F1</kbd> shows the panel if it is hidden and hides it if it is showing. It works whichever app is in front.

The key needs no permission: Zembil does not ask for Accessibility or Input Monitoring access. It also keeps working while another app has a password field open, when macOS hides the keyboard from most apps.

The menu bar panel reminds you of the key under Zembil's name ("**F1** shows and hides"), and the classic menu shows it after **Show Panel**, as in "Show Panel (F1)". See [The menu bar](/docs/menu-bar/).

> [!NOTE]
> While <kbd>F1</kbd> is Zembil's key, the app in front does not get it. Some apps use <kbd>F1</kbd> for Help. If you need it there, choose another key below.

## F1 changes the brightness instead

On many Mac keyboards the top row controls the brightness, the volume and so on, and the F keys need <kbd>fn</kbd>. You can do either of these:

- Press <kbd>fn</kbd><kbd>F1</kbd>. On newer keyboards <kbd>fn</kbd> is the key with the globe.
- Or make the top row send F keys: System Settings → Keyboard → **Keyboard Shortcuts…** → **Function Keys**, and turn on **Use F1, F2, etc. keys as standard function keys**.

When your Mac needs <kbd>fn</kbd>, Zembil's settings say so under the key: "On this Mac, press it with fn".

## Choose another key

1. Open the settings: <kbd>⌘</kbd><kbd>,</kbd> while the panel is down, or **Settings** in the menu bar panel.
2. Go to **Shortcuts**.
3. Under **Show and hide the panel**, click the big key ("Click to change").
4. When it says "Press the new shortcut", press the keys you want.

The new key works at once and is kept.

![The Shortcuts section of the settings: the big F1 key under Show and hide the panel, and below it the list of the app's own shortcuts](/img/docs/en/settings-shortcuts.webp "Settings → Shortcuts")

Which keys you can use:

- **F1 to F20** work alone, or with <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> or <kbd>⇧</kbd>.
- **Any other key** needs <kbd>⌘</kbd>, <kbd>⌥</kbd> or <kbd>⌃</kbd>, for example <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. A key such as a letter or <kbd>Space</kbd>, alone or with only <kbd>⇧</kbd>, would stop typing that key everywhere, so Zembil turns it down, for example: "Space won’t work alone; add ⌘, ⌥ or ⌃".

While Zembil is waiting for the new key, the old one does nothing. To stop without a change, press <kbd>Esc</kbd>, click **Cancel**, or click the big key again.

If you picked another key, **Use F1** above the big key takes you back to the default.

If macOS refuses a key, Zembil says so under the key, for example "⌃⌥Space couldn’t be registered (error -50). Try another key.", and keeps waiting for another one.

The list under **In the app** shows Zembil's other shortcuts. You cannot change those; all of them are on [Keyboard shortcuts](/docs/shortcuts/).

## When another app already uses the key

macOS lets two apps take the same key. A press may then open both apps, or only the other one. So before Zembil takes its key, it checks whether another app already holds it.

If one does, Zembil takes the key anyway, so that it still works where it can, and tells you:

- **On the notch**, for 30 seconds: "F1 is in use by another app", with **Use F2** and **Change Shortcut…**. A click on the card opens the shortcut settings.
- **In Settings → Shortcuts**: the same sentence in orange under the key, with the same two buttons.
- **In the menu bar panel**: a warning in place of "F1 shows and hides", with the same two buttons. The classic menu has "F1 is in use by another app; choose another shortcut…".

The buttons:

- **Use F2** switches to <kbd>F2</kbd> at once and keeps it. Zembil offers it only while no other app is known to hold <kbd>F2</kbd>.
- **Change Shortcut…** opens Settings → Shortcuts and waits for a new key.

While the key is shared, Zembil leaves it out of its menus and the notch, because it may not do what it says. When the other app quits, Zembil asks for the key again. If it is free now, the warnings go and the key comes back in the menus.

If the notch cannot show the warning (you turned off **Show status while the panel is hidden** in Settings → **Notch**, or your screen has no notch and the menu bar capsule is off), the panel says it once at the top of the terminal the next time it comes down.

> [!NOTE]
> Zembil can only see apps that take the key as a shortcut in the usual way. It cannot see an app that watches the keyboard by other means, and it cannot tell when the top row of your keyboard is set to control the brightness (see above). If the key opens something else too and Zembil says nothing, choose another key in Settings → Shortcuts.

## When Zembil starts on F2

The first time Zembil starts, it tries <kbd>F1</kbd>. If another app already has <kbd>F1</kbd>, Zembil takes <kbd>F2</kbd> instead, keeps it, and says so once on the notch: "Zembil uses F2" and "Another app uses F1", with **Change Shortcut…**. If <kbd>F2</kbd> is taken too, Zembil stays on <kbd>F1</kbd>, shared, and offers only **Change Shortcut…**.

Early preview builds of Zembil used <kbd>F2</kbd>. The first launch of a build with <kbd>F1</kbd> moves a plain <kbd>F2</kbd> to <kbd>F1</kbd>, once. Any other key you chose stays as it is. If you want <kbd>F2</kbd> back, choose it in the settings: the move never runs again. If another app holds <kbd>F1</kbd> at that moment, Zembil stays on <kbd>F2</kbd> and says "Zembil stays on F2".
