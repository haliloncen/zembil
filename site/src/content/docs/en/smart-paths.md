---
title: Smart paths and links
description: Open files, folders and links that appear in the terminal with ⌘-click.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Commands and agents print file names, folders and web addresses all the time. In Zembil you can open them right where they are, with <kbd>⌘</kbd>. Without <kbd>⌘</kbd>, nothing changes: every click and key goes to the program in the terminal as before.

## ⌘-click a path or a link

Hold <kbd>⌘</kbd> and move the pointer over a path or a web address. Zembil checks that the file or folder really exists and then marks it: a tint with an underline, the pointer becomes a hand, and a small chip at the end of the line shows the full path and what a click will do. Text that only looks like a path, or a file that is not there, stays unmarked.

Click it, still holding <kbd>⌘</kbd>:

| What you click | What happens |
|---|---|
| A web link (http or https) | It opens in your browser in the background, so you stay in the terminal. |
| A picture or a PDF | It opens in Preview. |
| A folder | It opens in Finder (you can change this, see [Folders](#folders)). |
| Any other file | It opens in the [preview card](/docs/preview-card/), inside the terminal. |
| An app, a program or a project bundle such as `.xcodeproj` | It is only shown in Finder, never run. |
| A link of another kind | Zembil asks first: "Open this link?", with the address and the app that would open it. |

A web link asks first too when its address could fool you: it holds a user name or password, its name uses look-alike letters, or the text you see names another site than the one it opens.

Links that can run code, such as `javascript:` or `smb:`, never open: the chip says "not opened: this kind of link can run code".

Zembil finds paths in many shapes: with a line number (`src/app.ts:12:3`), inside quotes or Markdown, split over two lines, `file://` addresses, and the `a/` and `b/` paths of a git diff. Relative paths are looked up from the folder your shell is in, and from the folder of the program that runs in it.

## Open a file in your editor

Hold <kbd>⌘</kbd> over a file and press <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). The file opens in your editor at the line the terminal named.

Zembil knows Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode and TextEdit. It uses the one you chose under **Editor for ⌘O** in Settings → **Smart links**; when that one is not installed, the first of this list that is. TextEdit opens the file without going to the line.

On a link, <kbd>⌘</kbd><kbd>O</kbd> goes to the program in the terminal as usual.

## The menu: ⌘-right-click

Hold <kbd>⌘</kbd> and right-click a marked path or link for its menu. What it offers depends on what you clicked:

- **A file**: **Quick Look** (the preview card), **Open in Visual Studio Code at line 12** (with your editor's name, and the line when the terminal named one), **Show in Finder**, **Copy Path**
- **A folder**: **Quick Look**, **Open in Finder**, **New Tab Here**, **Copy Path**
- **A picture or a PDF**: **Open in Preview**, **Show in Finder**, **Copy Path**
- **An app**: **Show in Finder**, **Copy Path**
- **A link**: **Open in Browser**, **Copy Link**

If you have selected text, **Copy** comes first. Use the arrows and <kbd>Return</kbd> to choose, <kbd>Esc</kbd> to close. A plain right-click, without <kbd>⌘</kbd>, still shows the terminal's usual menu.

## Everything on screen: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> lists every file, folder and link on the screen at the right edge of the terminal, under **On screen**. Files and folders changed in the last 10 minutes come first under **Just changed**, then **Other**, then **Links**.

- <kbd>↑</kbd> and <kbd>↓</kbd> move through the list.
- <kbd>Space</kbd> shows or hides a preview of the chosen file beside the list.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> shows the chosen file in Finder.
- <kbd>Return</kbd> does the main thing for it: code and text files open in your editor, pictures and PDFs in Preview, links in your browser, and folders and other files are shown in Finder.
- <kbd>Esc</kbd> or <kbd>⌘</kbd><kbd>Y</kbd> again closes the list. Typing a letter closes it too, and the letter goes to the program.

![The On screen list at the right edge of the terminal, listing the files and links found on the screen](/img/docs/en/smart-list.webp "The ⌘Y list")

## Over ssh and in other programs

Zembil checks paths on your Mac, so it is careful where they may belong to another computer:

- **ssh, mosh, et, kubectl, docker, podman, orb and limactl**: only web links are marked, and the chip names the program, for example "ssh · links only". Paths there are on the other machine. The same goes when your shell says its folder is on another computer.
- **tmux**: only full paths (`/…` and `~/…`) are marked, because Zembil cannot tell which folder a tmux pane is in.
- **Other programs in front**, such as vim or psql: paths are marked with "local:" in the chip, as a reminder that they were found on this Mac.

Folders on network drives are never checked, so paths there are not marked. A slow disk never holds up the terminal: Zembil gives up on a look that takes too long.

## Hints on hover

When the pointer rests on a path or link for a moment without <kbd>⌘</kbd>, Zembil underlines it with a dashed line. The first few times it also shows a small tip, such as "⌘-click to preview · ⌘O opens in your editor" or "⌘-click to open in Finder". After the first five tips of a kind you see at most one a day, and once you have used ⌘-click on that kind, its tip stops. Nothing else changes: the pointer and the program behave as before.

Choose how much you see in Settings → **Smart links** → **Hints on hover**:

- **Off**: no hints.
- **Underline only**: the dashed line, no tip.
- **Underline and tip** (the default).

## Folders

Settings → **Smart links** → **⌘-click on a folder** decides what a ⌘-click on a folder does:

- **Opens in Finder** (the default): the folder opens in a Finder window. To see the folder in the preview card instead, <kbd>⌥</kbd><kbd>⌘</kbd>-click it.
- **Shows the preview card**: the folder's contents show in the [preview card](/docs/preview-card/), inside the terminal.

A symbolic link to a folder, such as `/tmp`, counts as a folder.

![The Smart links section of the settings, with Smart paths and links turned on, Hints on hover, ⌘-click on a folder and the Editor for ⌘O](/img/docs/en/settings-smart-links.webp "Settings → Smart links")

## Turn it off

Turn off **Smart paths and links** in Settings → **Smart links**. The terminal then behaves exactly as it would without the feature: <kbd>⌘</kbd> marks nothing, <kbd>⌘</kbd><kbd>O</kbd> and <kbd>⌘</kbd><kbd>Y</kbd> go to the program, and no hints show.
