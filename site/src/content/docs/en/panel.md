---
title: The panel
description: Where the panel comes down, how big it is, and how to move and resize it.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

The panel is Zembil's window: a sheet of glass that drops out of the top of the screen with your tabs in it. It floats above your other windows, on every Space, also over apps in full screen.

## Show and hide

- Press <kbd>F1</kbd> in any app. Press it again to hide the panel. To use another key, see [The global key](/docs/global-key/).
- Or click Zembil's item in the menu bar and click **Show Zembil** (**Hide Zembil** while the panel is down). A right-click on the item opens the classic menu, with **Show Panel** and **Hide Panel**.

The panel stays down until you hide it. Clicking another app does not hide it, and a click beside the panel goes to the window underneath.

If you want the panel out of the way when you go on working in another app, open Settings → **Panel** and choose what it does **When you switch to another app**:

- **Stay open** (at first): the panel stays where it is.
- **Leave an edge**: the panel slides to the side of the screen, and a narrow strip of it stays there. Click the strip or press <kbd>F1</kbd>, and the panel comes back as you left it, ready for you to type. Nothing in your terminal can be read on the strip. Over an app in full screen no strip stays.
- **Hide**: the panel goes away completely, and <kbd>F1</kbd> brings it back as you left it.

Spotlight, password prompts and Zembil's own windows don't send the panel away, and you can still drag a file from another app into it. When you hide the panel yourself, no strip stays.

Showing the panel does not make Zembil the active app. The panel takes the keyboard, but the app you were working in stays in front and keeps its menu bar.

If you close the last tab, the panel goes away with it. A fresh tab is waiting the next time it comes down.

## Which display

The panel comes down on the display the pointer is on. To move it to another display, hide it, move the pointer there and press <kbd>F1</kbd> again.

Sizes are kept as a share of the screen, so the same setting fits a laptop screen and a large monitor.

## Top, Center or Full

The panel has three positions. Each one remembers its own size.

| Position | Where it sits | Size at first |
|---|---|---|
| **Top** | Hangs under the menu bar | Full width, about two thirds of the height |
| **Center** | In the middle of the screen | 72% of the width, 70% of the height |
| **Full** | Fills the screen below the menu bar | All of it |

To switch, click the position button in the panel's top bar (its tip says **Position and Size**). Three small screens open: click one, or move between them with <kbd>←</kbd> and <kbd>→</kbd>. <kbd>Return</kbd> or <kbd>Esc</kbd> closes them. The panel glides to its new place.

You can also choose the position in Settings → **Panel**.

## Move and resize by hand

The panel can stand anywhere on the screen, in any size. Move it or pull an edge, and it stays the way you leave it, also after you hide it or quit Zembil. To go back, choose **Top**, **Center** or **Full**: they always bring the panel to their own place and size, whatever you did by hand.

- **Move**: drag the empty part of the top bar, beside the tabs or just below them. In the middle of the screen the panel catches, which makes it easy to center. A panel as wide as the screen only moves up and down, and **Full** has no room to move: make the panel smaller first.
- **Resize**: drag any edge or corner. A small drop of glass shows where you can grab. The side you drag moves and the opposite side stays where it is. Hold <kbd>⌥</kbd> to move both at once.
- The height changes in whole rows of text, so no row is cut in half. While you resize, a readout shows how many columns and rows fit.
- The smallest panel is 28% of the screen in each direction, and never fewer than 40 columns × 6 rows. The largest is the whole screen below the menu bar, without the Dock if it is always visible.
- Double-click the top or bottom edge to switch to **Full**. Double-click it again to go back to how the panel was.

## Settings → Panel

Press <kbd>⌘</kbd><kbd>,</kbd> and choose **Panel**. Everything changes at once while you watch.

![The Panel section of the settings: a miniature screen with the panel on it, the Top, Center and Full choice, the Width, Height and Corners sliders, the three backgrounds and the Opacity slider](/img/docs/en/settings-panel.webp "Settings → Panel")

- **Position and size** is a miniature of your screen with the panel on it. Beside the caption you see how many columns and rows fit. Drag the miniature panel to move the real one, or drag its edges and corners to resize it.
- **Position** brings the panel to **Top**, **Center** or **Full**. None of them is selected while the panel stands where you put it by hand.
- **Width** and **Height** show the size in points on this screen. They also change the size of the selected position. They pull gently toward half size, full size and the position's starting size.
- **Corners** sets how round the panel's corners are, from 14 to 34 pt (26 at first).
- **When you switch to another app** (**Stay open** at first): see [Show and hide](#show-and-hide) above.

> [!TIP]
> Double-click a slider to put it back to its starting value. Click the number beside it to type a value.

## Background and opacity

**Background** decides what shows through the panel:

- **Glass**: clear glass. The desktop shows through.
- **Blurred** (the default): the desktop shows through, blurred.
- **Opaque**: the theme's own colour. Nothing shows through.

**Opacity** sets how much of the theme's background covers the glass or the blur, from 50% to 100% (80% at first). Lower values let more of the desktop through. With **Opaque** there is nothing to set, so the slider goes away.

**Text contrast** tells you how readable the text is with the hardest desktop behind it: white behind a dark theme, black behind a light one. Below 7:1 it gets a warning sign. Raise **Opacity** or choose **Opaque** to make the text easier to read.

The theme, the font and the text size are in Settings → **Appearance**: see [Themes and appearance](/docs/themes/).
