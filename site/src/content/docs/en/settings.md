---
title: Settings
description: Open the settings, find your way around them, and move them to another Mac.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Zembil's settings open in a window of their own, with the sections in a sidebar on the left. There is no Save button: every change works at once, and you see it while you make it.

## Open the settings

- Press <kbd>⌘</kbd><kbd>,</kbd> while the panel is down.
- Or click the gear in the panel's top bar.
- Or click Zembil's item in the menu bar and choose **Settings**.

The settings window stands on its own: opening it does not bring the panel down, and the panel hides and comes back by its own rules while the window stays open. The window opens on the screen you are working on, with the section you chose last, and keeps its size. Zembil still has no Dock icon, so when the window is behind other apps, the gear, <kbd>⌘</kbd><kbd>,</kbd> or **Settings** bring it to the front again.

Close it with its red button, <kbd>⌘</kbd><kbd>W</kbd> or <kbd>Esc</kbd>. The window is light or dark as your Mac is set; the accent of its controls comes from your terminal theme.

## The sections

Click a section in the sidebar, move with the arrow keys there, or press <kbd>⌘</kbd><kbd>1</kbd> to <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Section | What is in it | More |
|---|---|---|---|
| ⌘1 | **Appearance** | Theme, font, text size, line spacing, tab title | [Themes and appearance](/docs/themes/) |
| ⌘2 | **Panel** | Position, size, corners, background, opacity | [The panel](/docs/panel/) |
| ⌘3 | **Shortcuts** | The global key, and the app's own shortcuts | [The global key](/docs/global-key/), [Keyboard shortcuts](/docs/shortcuts/) |
| ⌘4 | **Notch** | What the island shows, the mascots | [The notch and the mascots](/docs/notch/) |
| ⌘5 | **Sounds** | A sound for each event, the volume | [Sounds](/docs/sounds/) |
| ⌘6 | **Smart links** | Smart paths and links, hints, ⌘-click on a folder, the editor for ⌘O | [Smart paths and links](/docs/smart-paths/) |
| ⌘7 | **Claude accounts** | Account switching, the account cards, the menu bar item, auto-switch and its rules | [Claude accounts](/docs/claude-accounts/) |
| ⌘8 | **General** | Language, open at login | Below |
| ⌘9 | **About** | Version, updates and acknowledgments | [Updates](/docs/updates/) |

At the foot of the sidebar, in sight from every section: **Export** and **Import** (see below), and **Tour**, which starts the tour again.

> [!TIP]
> <kbd>Tab</kbd> moves between the controls. On a slider, the arrow keys move it, a double-click puts it back to its starting value, and a click on its number lets you type one.

## General

![The General section of the settings window, with Language and Open at login](/img/docs/en/settings-general.webp "Settings → General")

- **Language**: **System** follows your Mac's language, or choose one of Zembil's 20 languages. The new language shows the next time Zembil opens: Zembil never restarts by itself, because quitting would stop the commands running in your tabs.
- **Open at login**: start Zembil when you log in to your Mac. See below.

The update choices are not here but in **About**: see [Updates](/docs/updates/).

## Open at login

Turn on **Open at login**, and Zembil starts when you log in to your Mac. It starts quietly: nothing comes on screen, its item waits in the menu bar, and <kbd>F1</kbd> works as usual. The switch is off until you turn it on.

The switch shows what macOS says, not a setting of Zembil's own. If you remove Zembil from the login items in System Settings, the switch turns off there too.

Sometimes macOS wants you to allow a login item first. Then the switch stays on and says **Waiting for your approval in System Settings.** Click **Open Login Items…** and allow Zembil in the list that opens. The line goes away as soon as macOS reports the approval.

If macOS refuses the change, a line with a warning sign says **Couldn’t add Zembil to Login Items.** or **Couldn’t remove Zembil from Login Items.** Try the switch again.

## Move your settings to another Mac

All your settings fit in one small file that you can take to another Mac, or keep as a backup.

**Export:**

1. Click **Export** at the foot of the settings sidebar.
2. Choose where to save the file. Zembil suggests a name with today's date, such as `Zembil Settings 2026-12-18.json`.

**Import:**

1. On the other Mac, click **Import** and choose the file. Or drag the file from Finder onto the settings: the edge lights up and the foot says **Drop the settings file**.
2. Reading the file changes nothing yet. A card shows what the file would change, such as **Theme** Wombat → Nord, and anything that cannot be used on this Mac.
3. Click **Apply** to take the file's settings, or **Cancel** to leave everything as it is. Closing the settings also cancels.

After **Apply**, the card says how many settings changed, and **Undo** stays for 20 seconds. **Undo** puts back only what the file changed: a setting you moved by hand afterwards stays where you put it.

The file holds your settings and nothing about you: no folders, no tab names, no name of your Mac.

> [!NOTE]
> When the other Mac lacks something the file names, that setting stays as it is and the card says so. For example a font that is not installed there, a sound that is not on that Mac, or a global key that the system does not give to Zembil.

Zembil reads only its own settings files. It refuses a file that is not one ("This isn’t a Zembil settings file.") or is larger than 1 MB. A file from a newer version of Zembil works too: the settings this version knows are read, and the rest are skipped.

## What does not travel

Some things belong to one Mac and stay there:

- **Language**
- **Open at login**
- Your saved Claude accounts and their order. The account settings themselves, such as the auto-switch rules, do travel.
- The update choices in **About**
