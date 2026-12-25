---
title: The preview card
description: Look at a file without leaving the terminal, and make a quick edit.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

When a command or an agent prints the name of a file, you can look inside it without leaving the terminal. The preview card opens inside the panel, next to the name you clicked. It never covers that name and never changes the size of the terminal.

## Open the card

- <kbd>⌘</kbd>-click a file that a command printed: source code, text, Markdown, a table, a log. (Pictures and PDFs open in Preview instead, and web links in your browser.)
- A folder opens in Finder when you <kbd>⌘</kbd>-click it. To see what is inside in the card, <kbd>⌥</kbd><kbd>⌘</kbd>-click it. Or set **⌘-click on a folder** to **Shows the preview card** in Settings → **Smart links**, and a plain <kbd>⌘</kbd>-click shows the card.
- <kbd>⌘</kbd>-right-click a file or a folder and choose **Quick Look**. (For pictures and PDFs this menu offers **Open in Preview** instead.)
- <kbd>⌘</kbd><kbd>Y</kbd> lists every path and link on the screen. Press <kbd>Space</kbd> to see the chosen one in the card.

![The preview card next to the terminal, showing a TypeScript file with the Edit and VS Code buttons in its header](/img/docs/en/smart-card.webp "The preview card")

How paths are found and checked, and the hints you see when you point at one: [Smart paths and links](/docs/smart-paths/).

## What the card shows

| File | In the card |
|---|---|
| Code and text | The text with line numbers, code in colour. When the command named a line (`app.ts:45`), that line is marked. |
| Markdown | **View** shows it rendered, to scroll and select text in. **Source** shows the text. A Markdown file over 2 MB opens as text. |
| CSV and TSV | **View** shows a table of up to 1,000 rows. **Source** shows the text. |
| Files over 12 MB | The last 5,000 lines, or the 5,000 lines around the line that was named. Read-only. |
| Pictures | The picture, at the card's width. |
| Video and sound | A player with a play button, the time, a track to click or drag, and mute. Nothing plays until you press play. |
| PDF | The pages, to scroll, zoom and select text in. Web links open in your browser. A locked PDF asks for its password. |
| Web pages (HTML) | **View** shows the page, and its buttons, forms and scripts work. **Source** shows the text. |
| Office documents and other files | A preview from macOS Quick Look. |
| Folders | The newest 12 entries with their size and age, then how many more there are. Hidden files are left out. Double-click an entry to open it in the same card. |

The card wears your terminal's theme and font.

Some previews are drawn outside Zembil, by a Quick Look extension of macOS or of another app, for example for fonts, archives or 3D files. They cannot be scrolled in the card. When you try, the card says **Can't scroll here · Show in Finder**: click **Show in Finder** in the card's header and open the file from there.

## Video and sound

Click the play button or the picture to play, and again to pause. Once the card has the keys, <kbd>Space</kbd> plays and pauses, <kbd>←</kbd> and <kbd>→</kbd> move 5 seconds back and forward, and <kbd>M</kbd> mutes.

A video never plays out of sight. When you hide the panel it pauses, and it is at the same place when the panel comes back. Closing the card stops it, and so does going to another tab.

Formats that macOS cannot play, such as WebM and MKV, show a Quick Look preview instead.

## Markdown

Zembil draws Markdown files itself. The text scrolls with the mouse wheel and the trackpad and, once the card has the keys, with the keys below.

- **Pictures** on your Mac that the text names show in their place. For pictures on the internet the card says **This page loads content from the internet**; until you click **Load** you see their descriptions instead.
- **Links** to web addresses open in your browser. A link to another file on your disk opens in the card.
- **Code blocks** that name their language are in colour. Diagrams, such as Mermaid, and formulas are not drawn: you see their code.
- **Finding text** with <kbd>⌘</kbd><kbd>F</kbd> works in **Source**.

## Web pages

An HTML file from your disk works in the card as it does in a browser: you can press its buttons, fill in its forms and play its videos. When the command named a line (`index.html:42`), the card opens at that line in **Source**.

- **Nothing from the internet by itself.** When a page refers to the internet, the card says **This page loads content from the internet** and loads nothing until you click **Load**. A page can read only the files in its own folder.
- **Links** to web addresses open in your browser. A link to another file on your disk opens in the card.
- **Keys**: click into the page and it takes the keys, so you can type in its fields. <kbd>Esc</kbd> closes the card.

## Size, wrapping and place

- **Width**: a card with text or code opens as wide as the file's longest lines need, up to about three quarters of the terminal. Pictures, folders and tables keep their own size.
- **Long lines**: the round button with the return arrow in the header, or <kbd>⌥</kbd><kbd>Z</kbd> once the card has the keys, turns line wrapping off and on. Without wrapping, long lines stay whole and you scroll sideways. Zembil remembers your choice for the next card.
- **Size**: drag any edge or corner of the card. A text or code card you resized keeps that size for the next ones until you quit Zembil.
- **Place**: drag the card by its header (not by its buttons) to move it. It stays there while it is open; the next card is placed beside its name again.

## Typing stays in the terminal

The card takes no keys until you click it. Until then everything you type goes to the program in the terminal, as before, and the card's header says **Keys in terminal**. So a card never takes a key that Claude Code or your shell was waiting for.

Click the card and its header says **Space · Esc closes**, or **Space plays · Esc closes** on a video or a sound. (A narrow card has no room for these words.) Now the keys are the card's. While you are not editing, they do this:

| Keys | What they do |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Scroll |
| <kbd>⌘</kbd><kbd>F</kbd> | Find text in the file |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copy, select all |
| <kbd>⌥</kbd><kbd>Z</kbd> | Wrap long lines, or not |
| <kbd>⌘</kbd><kbd>O</kbd> | Open the file in your editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Show the file in Finder |
| <kbd>Space</kbd> or <kbd>Esc</kbd> | Close the card (with a video or a sound, <kbd>Space</kbd> plays and pauses) |
| <kbd>Return</kbd> or a letter | Close the card and send the key on to the program |
| <kbd>⌘</kbd><kbd>W</kbd> | Close the card (not the tab) |

## Open it elsewhere

The buttons in the card's header depend on the file:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) opens the file in your editor, at the line. The button keeps this name, but it opens the editor chosen under **Editor for ⌘O** in Settings → **Smart links**.
- **Open in Preview** for pictures and PDFs.
- **Open in Browser** for web pages.
- **Show in Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) for every file and folder: a button with these words, or the round folder button next to **✕**.
- **✕** closes the card.

In a narrow card the buttons show symbols instead of words. Rest the pointer on one to read what it does.

## Edit and save

For a quick fix you do not need an editor:

1. Click **Edit**, or double-click a line. The cursor goes to that line.
2. Type. A dot beside the file's name means there are unsaved changes.
3. Press <kbd>⌘</kbd><kbd>S</kbd> or click **Save**.

<kbd>⌘</kbd><kbd>Z</kbd> undoes and <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> redoes. Nothing is saved until you press <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> stops editing, and asks first when something is not saved.

Files over 12 MB are read-only.

## When an agent changes the file

Agents often write to the file you are looking at. The card keeps up:

- **No unsaved changes:** the card follows the file on disk and flashes the first line that changed (**Updated · line 12**).
- **Unsaved changes:** the card says **Changed on disk** and offers **Reload**. Reload loads the new version, and <kbd>⌘</kbd><kbd>Z</kbd> brings your own edits back if you want them.
- **You press Save anyway:** Zembil does not write over the newer file. The card says **Not saved: newer version on disk**. Reload, then make your change again.
- **The file was deleted or moved:** the card says **The file is gone**.

Rendered Markdown, a web page, a PDF or a video that changed shows its new version and stays at the same place.

Files over 12 MB are not followed. Open the card again to see new lines.

## Close the card

- Once the card has the keys, press <kbd>Esc</kbd> or <kbd>⌘</kbd><kbd>W</kbd>. (Before you click the card, <kbd>⌘</kbd><kbd>W</kbd> closes the pane, as usual.)
- Click **✕**.
- Click anywhere in the terminal outside the card. That click only closes the card; the program does not get it.

If you have unsaved changes, the card asks first: **Unsaved changes**, with **Save**, **Discard** and **Cancel**. <kbd>Return</kbd> saves, <kbd>Esc</kbd> cancels. Zembil asks the same before you close the pane or the tab the file came from, and before you quit.

Hiding the panel keeps the card and your edits. They are back when the panel comes down, and a video that was playing is paused.
