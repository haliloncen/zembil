---
title: Themes and appearance
description: Pick one of 40 themes, a font, and what your tabs are called.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Choose a theme

Open the settings (<kbd>⌘</kbd><kbd>,</kbd>, the gear at the right of the tab strip, or **Settings** in the Zembil menu bar panel) and go to **Appearance**. Each theme is a small live terminal; click one and every tab takes it at once. Wombat is the default.

![Settings → Appearance: the theme gallery, then the font, its size, line spacing and Tab title](/img/docs/en/settings-appearance.webp "Settings → Appearance")

The gallery shows twelve themes first: eight dark ones under **Dark** and four light ones under **Light**. **More Themes** shows all 40, **Fewer Themes** goes back to the twelve. If you chose a theme from further down, it keeps a place among the twelve so you can always see your choice.

| | Themes |
|---|---|
| Dark, first eight | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Dark, under More Themes | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Light, first four | Gün, Kâğıt, Gruvbox Light, Buz |
| Light, under More Themes | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt and Buz are Zembil's own; their names are Turkish for graphite, day, paper and ice. The others keep the names their makers gave them.

## Light and dark

The theme decides more than the terminal's colours. With a light theme the whole panel turns light: the tab strip, the tab menus, the agents dashboard and the preview card. The accent of the controls is the theme's own blue, so it changes with the theme too. The Zembil menu bar panel is the exception: it follows macOS's own light or dark appearance, like the menu bar. So is the settings window: it is light or dark as macOS is set, and only the accent of its controls comes from the theme.

Programs often write side notes in a faint colour that some themes make almost invisible. Zembil lifts such colours just enough that you can read them, and leaves the rest of the theme as its maker drew it.

## Font

Under **Text**, the fonts pass under a glass lens, each written in its own letters. Drag them, scroll, use the arrow keys or click a card; the font that comes to rest in the lens is the one you use. The list holds the monospaced fonts installed on your Mac. Zembil reads it the first time you open the settings, so a font you install later appears after you quit Zembil and open it again.

| Slider | Range | Default |
|---|---|---|
| **Size** | 11 to 20 pt | 14 pt |
| **Line spacing** | 1.1 to 1.8 times the font size | 1.4 |

Drag a slider, or click its number and type a value. Double-click a slider to go back to its default.

## Tab title

Under **Tab title** you choose what a tab is called when you have not named it yourself. The example at the right of the caption shows the choice on a tab where `claude` runs.

| Choice | The tab shows |
|---|---|
| **Automatic** (default) | What an agent's session is about, or what else runs in it, by its own title or its command; the folder when nothing runs |
| **Folder** | The folder's name |
| **Path** | The folder's path, shortened from the left when there is little room |
| **Program** | The command and the folder, such as `pnpm dev · web`; the folder alone when nothing runs |

When two tabs would get the same title, Zembil adds part of the folder's path to tell them apart. A name you give a tab yourself always wins: [Rename a tab](/docs/tabs/#rename-a-tab).

## Background and opacity

How much of your desktop shows through the panel is not set in **Appearance** but in Settings → **Panel**: **Background** (**Glass**, **Blurred** or **Opaque**) and **Opacity**, with **Text contrast** under them. See [Background and opacity](/docs/panel/#background-and-opacity).

A light theme over a dark desktop, or the other way round, can make the text hard to read when the panel lets a lot through. **Text contrast** warns you then.

> [!TIP]
> If you turn on Reduce Transparency in System Settings → Accessibility → Display, the panel is opaque whatever you choose there.
