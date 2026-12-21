---
title: Keyboard shortcuts
description: Every key Zembil knows, in one place.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Zembil's keys work while the panel is down and has the keyboard. Keys Zembil does not use go on to the terminal and the program running in it, so the usual terminal keys, such as <kbd>⌘</kbd><kbd>C</kbd> and <kbd>⌘</kbd><kbd>V</kbd> for copy and paste, work as you would expect.

Opening, closing, splitting and the layouts do not repeat while you hold the keys: <kbd>⌘</kbd><kbd>T</kbd> held down opens one tab, not ten.

## Everywhere

| Keys | What they do |
|---|---|
| <kbd>F1</kbd> | Show or hide Zembil, from any app. This is the default; you can change it in Settings → **Shortcuts** ([The global key](/docs/global-key/)). |

## The panel

| Keys | What they do |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Open the settings window, or bring it to the front |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Open the [agents dashboard](/docs/agents-dashboard/) beside your panes, or close it |
| <kbd>Esc</kbd> | Close what Zembil has open on top: a pinned resource card, the tab list or the position menu. With nothing of Zembil's open, <kbd>Esc</kbd> goes to the terminal. |

## Tabs

| Keys | What they do |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | New tab, right after the current one, in the folder of the pane you are in |
| <kbd>⌘</kbd><kbd>W</kbd> | Close the pane you are in; with the last pane, the tab. On the agents dashboard, close the dashboard |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Close other tabs |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Close tabs to the right |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Close tabs to the left |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Close all tabs |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Go to tab 1 to 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> or <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Next tab |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> or <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Previous tab |
| <kbd>↩</kbd> or <kbd>⇥</kbd> | While you rename a tab: keep the name |
| <kbd>Esc</kbd> | While you rename a tab: keep the old name |

If a command is still running in what you close, Zembil asks first and closes nothing. Press the same keys again within a few seconds to close it anyway. When you close the last tab, the panel goes up and a fresh tab waits for next time.

In the settings window, <kbd>⌘</kbd><kbd>W</kbd> or <kbd>Esc</kbd> closes the window, and <kbd>⌘</kbd><kbd>1</kbd> to <kbd>⌘</kbd><kbd>9</kbd> choose a section.

## Splits

| Keys | What they do |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Split right |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Split down |
| <kbd>⌘</kbd><kbd>]</kbd> | Next pane |
| <kbd>⌘</kbd><kbd>[</kbd> | Previous pane |
| <kbd>⌥</kbd><kbd>⌘</kbd> and an arrow | Go to the pane on that side |
| <kbd>⌃</kbd><kbd>⌘</kbd> and an arrow | Move the edge of the pane you are in |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Zoom the pane to fill the tab, or bring the others back |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Give every pane the same room |
| <kbd>Esc</kbd> | While you drag a divider: put everything back |

## Layouts

| Keys | Layout |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 columns |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 columns |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 quarters |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 on top, 3 below |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Left half, 2 on the right |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Left half, 3 on the right |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Top half, 2 below |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Top half, 3 below |

More about panes and layouts: [Splits and layouts](/docs/splits/).

## Paths, links and the preview card

These work while **Smart paths and links** is on in Settings → **Smart links** (it is on by default). Without <kbd>⌘</kbd>, every click and key goes to the program as usual. More: [Paths and links](/docs/smart-paths/) and [The preview card](/docs/preview-card/).

| Keys | What they do |
|---|---|
| Hold <kbd>⌘</kbd> | Mark the path or link under the pointer |
| <kbd>⌘</kbd>-click | Open it: a web link in your browser, a picture or PDF in Preview, a folder in Finder, any other file in the preview card |
| <kbd>⌘</kbd>-right-click | Zembil's menu for it (Quick Look, Show in Finder, Copy Path and more) |
| <kbd>⌥</kbd><kbd>⌘</kbd>-click | A folder's preview card, while ⌘-click opens folders in Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Open the file under the pointer in your editor, at its line |
| <kbd>⌘</kbd><kbd>Y</kbd> | List every path and link on screen; press again to close the list |

In the preview card, once you have clicked into it:

| Keys | What they do |
|---|---|
| <kbd>Space</kbd> or <kbd>Esc</kbd> | Close the card (with a video or a sound, <kbd>Space</kbd> plays and pauses) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | With a video or a sound: play and pause, move 5 seconds, mute |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Scroll |
| <kbd>⌘</kbd><kbd>F</kbd> | Find |
| <kbd>⌥</kbd><kbd>Z</kbd> | Wrap long lines, or not |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copy, select all |
| <kbd>⌘</kbd><kbd>O</kbd> | Open the file in your editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Show the file in Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Close the card (before anything else) |
| <kbd>⌘</kbd><kbd>S</kbd> | Save, while you edit |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Undo, redo, while you edit |
| <kbd>Esc</kbd> | Stop editing (Zembil asks first if something is not saved) |

Until you click into the card, it takes no keys at all: <kbd>Space</kbd>, <kbd>Esc</kbd> and letters still go to the program. Once it has the keys, <kbd>↩</kbd> and letters close it and go on to the program.

In the <kbd>⌘</kbd><kbd>Y</kbd> list:

| Keys | What they do |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Choose a line |
| <kbd>Space</kbd> | Show or hide the preview of that line |
| <kbd>↩</kbd> | Open it |
| <kbd>Esc</kbd> | Close the list |

## Menus and panels

| Where | Keys |
|---|---|
| The tab list (**All Tabs**, the tab count beside the tabs when not all of them fit) | <kbd>↑</kbd> <kbd>↓</kbd> to choose, <kbd>↩</kbd> to go there, <kbd>Esc</kbd> to close |
| The position menu (the button left of the gear) | <kbd>←</kbd> <kbd>→</kbd> to choose, <kbd>↩</kbd> or <kbd>Esc</kbd> to close |
| The agents dashboard, once it has the keyboard (click it first) | <kbd>←</kbd> <kbd>→</kbd> between its tabs, <kbd>Home</kbd> and <kbd>End</kbd> for the first and the last |
| Zembil's [menu bar panel](/docs/menu-bar/) | Arrows to move, <kbd>⇥</kbd> and <kbd>⇧</kbd><kbd>⇥</kbd> through everything, <kbd>↩</kbd> or <kbd>Space</kbd> to choose, <kbd>Esc</kbd> to close; <kbd>⌘</kbd><kbd>T</kbd> new tab, <kbd>⌘</kbd><kbd>,</kbd> settings, <kbd>⌘</kbd><kbd>Q</kbd> quit Zembil |
| The [Claude accounts](/docs/claude-accounts/) panel | <kbd>↑</kbd> <kbd>↓</kbd> between accounts, <kbd>↩</kbd> or <kbd>Space</kbd> to open or close a card, <kbd>→</kbd> opens and <kbd>←</kbd> closes it, <kbd>⇥</kbd> through the controls, <kbd>Esc</kbd> to go back or close |

Zembil has no app menu. To quit it, use **Quit** in its menu bar panel (<kbd>⌘</kbd><kbd>Q</kbd> works there), or choose **Quit Zembil** in the menu you get when you right-click the Zembil icon. If commands are still running, Zembil asks first.

## With the mouse

| Do this | What happens |
|---|---|
| Double-click a tab | Rename it |
| Right-click a tab | The tab's menu, with the ready-made layouts at its foot |
| Middle-click a tab | Close it |
| <kbd>⌥</kbd>-click the split button | Split down instead of right |
| Double-click a divider | Share its row or column evenly |
| Double-click a pane's handle | Zoom the pane |

## Keyboards other than English

The number keys, the bracket keys and <kbd>=</kbd> work by their place on the keyboard, not by the character they type, so they work on every layout. On a Turkish Q keyboard, <kbd>]</kbd> and <kbd>[</kbd> are the keys <kbd>Ü</kbd> and <kbd>Ğ</kbd>: <kbd>⌘</kbd><kbd>Ü</kbd> is the next pane and <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> the next tab.

Letters work by what they type: <kbd>⌘</kbd><kbd>T</kbd> is the key that types T on your layout.

Settings → **Shortcuts** lists the main keys, with the bracket keys and <kbd>=</kbd> as they are on your keyboard.
