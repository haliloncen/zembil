---
title: The panel
description: Where the panel comes down, how big it is, and how to resize it.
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

Showing the panel does not make Zembil the active app. The panel takes the keyboard, but the app you were working in stays in front and keeps its menu bar.

If you close the last tab, the panel goes away with it. A fresh tab is waiting the next time it comes down.

## Which display

The panel comes down on the display the pointer is on. To move it to another display, hide it, move the pointer there and press <kbd>F1</kbd> again.

Sizes are kept as a share of the screen, so the same setting fits a laptop screen and a large monitor.

## Top, Center or Full

The panel has three positions. Each one remembers its own size and place.

| Position | Where it sits | Size at first |
|---|---|---|
| **Top** | Hangs under the menu bar | Full width, about two thirds of the height |
| **Center** | In the middle of the screen | 72% of the width, 70% of the height |
| **Full** | Fills the screen below the menu bar | All of it |

To switch, click the position button in the panel's top bar (its tip says **Position and Size**). Three small screens open: click one, or move between them with <kbd>←</kbd> and <kbd>→</kbd>. <kbd>Return</kbd> or <kbd>Esc</kbd> closes them. The panel glides to its new place.

You can also choose the position in Settings → **Panel**.

## Resize by hand

Point at the left or right edge, the bottom edge, or a bottom corner. A small drop of glass shows where you can grab. Drag it.

- The side you drag moves and the other stays where it is, so the panel can stand at the left or the right of the screen. In the middle of the screen it catches, which makes it easy to center. Hold <kbd>⌥</kbd> to move both sides at once. In **Center**, the top and the bottom always move together.
- The height moves in whole rows of text, so no row is cut in half.
- While you drag, a readout shows how many columns and rows fit.
- The smallest panel is 28% of the screen in each direction, and never fewer than 40 columns × 6 rows. The largest is the whole screen below the menu bar, without the Dock if it is always visible.
- Drag the bottom edge of **Full** and it becomes **Top**, at the same width.
- Double-click the bottom edge to switch to **Full**. Double-click it again to go back to **Top**.

## Settings → Panel

Press <kbd>⌘</kbd><kbd>,</kbd> and choose **Panel**. Everything changes at once while you watch.

![The Panel section of the settings: a miniature screen with the panel on it, the Top, Center and Full choice, the Width, Height and Corners sliders, the three backgrounds and the Opacity slider](/img/docs/en/settings-panel.webp "Settings → Panel")

- **Position and size** is a miniature of your screen with the panel on it. Beside the caption you see how many columns and rows fit. Drag the miniature panel's edges to resize it, or drag the panel up or down to move it between **Top**, **Center** and **Full**.
- **Position** switches between **Top**, **Center** and **Full**.
- **Width** and **Height** show the size in points on this screen. They pull gently toward half size, full size and the position's starting size.
- **Corners** sets how round the panel's corners are, from 14 to 34 pt (26 at first).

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
