---
title: Splits and layouts
description: Split a tab into panes, move between them, and pick a ready-made layout.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

A tab can hold several terminals side by side or one above the other. Each one is a **pane**. A new pane starts in the folder of the pane you were in.

![A tab split into three panes: one on the left, two stacked on the right](/img/docs/split-layout.webp "Three panes in one tab.")

## Split

- <kbd>⌘</kbd><kbd>D</kbd> splits the pane you are in to the right.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> splits it down.
- The split button at the top right of the panel does the same. Click it to split right; hold <kbd>⌥</kbd> and it turns into **Split Down**.
- Drag a tab onto the terminal to join it to the tab on screen, splits and all. See [Drag and drop](#drag-and-drop) below.

Every pane keeps at least 20 columns and 4 rows. When there is no room for another one, Zembil beeps and nothing changes. Make the panel bigger, or close a pane first.

## Move between panes

| Keys | What they do |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Next pane |
| <kbd>⌘</kbd><kbd>[</kbd> | Previous pane |
| <kbd>⌥</kbd><kbd>⌘</kbd> and an arrow | The pane on that side |

You can also click a pane. The pane with the keyboard shows a quiet bar at the top centre.

> [!NOTE]
> The bracket keys work by their place on the keyboard, not by the character they type. On a Turkish Q keyboard they are <kbd>Ü</kbd> and <kbd>Ğ</kbd>, so <kbd>⌘</kbd><kbd>Ü</kbd> is the next pane. Settings → **Shortcuts** shows these keys as they are on your keyboard.

## Resize panes

- Drag the line between two panes. It snaps lightly to the middle and to other dividers in line with it; hold <kbd>⌘</kbd> while you drag to turn that off. Press <kbd>Esc</kbd> during the drag to put everything back.
- <kbd>⌃</kbd><kbd>⌘</kbd> and an arrow moves the edge of the pane you are in.
- Double-click a divider to share its row or column evenly.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> gives every pane of the tab the same room.

When a pane reaches its smallest size, it pushes the next one along, and they come back when you drag the other way.

## Zoom one pane

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> lets the pane you are in fill the whole tab. Press it again to bring the others back. While a pane is zoomed, a small map of the layout appears at the top right when you move the pointer; click it to go back.

You can also double-click a pane's handle (below).

## The handle and the close mark

Move the pointer to the top centre of a pane and a small handle appears, with a close mark to its left. A tab with only one pane has neither.

- Click the close mark to close that pane.
- Drag the handle to move the pane.
- Double-click the handle to zoom the pane.

<kbd>⌘</kbd><kbd>W</kbd> closes the pane you are in. When it is the last pane, the tab closes with it. If a command is still running there, Zembil asks first: press <kbd>⌘</kbd><kbd>W</kbd> again (or click the close mark again) within a few seconds to close it anyway.

## Drag and drop

While you drag, a glass plate shows where the pane or tab will go, and its label says what will happen.

**Dragging a tab** onto the terminal:

- Over one half of a pane: **Split Left**, **Split Right**, **Split Up** or **Split Down**.
- Along the outer edge of the whole layout: **Split at Far Left**, **Split at Far Right**, **Split at Very Top** or **Split at Very Bottom**.

The tab you drop joins the tab on screen with its own panes. When you pick up the tab that is on screen, the panel shows the tab you used before it, so you can drop onto that one. If you drag the only tab onto itself, it stays, and a new shell opens where you dropped it.

**Dragging a pane** by its handle:

- Over another pane's half: **Move Left**, **Move Right**, **Move Up** or **Move Down**.
- Along the outer edge: **Move to Far Left**, **Move to Far Right**, **Move to Very Top** or **Move to Very Bottom**.
- Over the middle of another pane: **Swap Places**.
- Onto the tab row: the pane becomes a tab of its own. The last pane of a tab cannot leave it this way.

Moves that would change nothing, and splits without room, are not offered. Let go anywhere else and the pane or tab flies back.

## Ready-made layouts

Eight layouts put the tab on screen into a fixed shape in one step:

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

You can also right-click a tab: the **Layout** pictures sit at the foot of its menu. Point at one to see its name and keys. Layouts without room in the panel are dimmed, and their keys only beep.

Your panes fill the layout's places in order, and empty places get new shells. If you have more panes than places, the last place is shared among the rest. A layout is only a starting point: afterwards you can drag, split and close as usual.

While you drag a tab or a pane, a shelf of **Preset layouts** appears. Drop on one of its places to arrange the tab in that layout, with what you dragged in that place.

## Related

- [Tabs](/docs/tabs/)
- [Keyboard shortcuts](/docs/shortcuts/)
- The [agents dashboard](/docs/agents-dashboard/) opens as a pane of its own beside your shells.
