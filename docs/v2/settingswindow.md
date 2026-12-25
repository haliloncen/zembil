# v2 · settings window (feat/v2-settings-window)

2026-12-19. The settings left the quake panel for a window of their own, with a sidebar on the left and the chosen
section on the right. **Done on `feat/v2-settings-window`** (three lanes, `feat/v2-sw-wire`, `feat/v2-sw-sections-a`,
`feat/v2-sw-sections-b`, and their integration): the gear, ⌘, the menus and the notices open the window; all nine
sections have their window layout; the accounts' rules are edited in Claude accounts, and the accounts panel's "Rules ›"
opens that section; About is the last section; the panel shows no settings or About surface, and the surface's code
(`SettingsView`, `SettingsSurfaceView`) and its 688 pt budget are retired, each fit test with a window twin ("Retired"
below). **Still open: the owner's live check** ("Live checks for the owner" at the end). `settings-demo` shows the
window alone. Final pictures (not in git): `<scratch>/settings-window/final/`.

## The owner's request and decisions (2026-12-19)

"Make our settings a floating window, independent of the shell; maybe tabs; we will have more room, so the layout can
be rethought." Answers given before this design:

- **Navigation: a left sidebar**, System Settings-like: an icon and a name per section on the left, the section on the
  right, the window about 820 × 600.
- **One place for settings.** The panel's gear button and ⌘, open this window; the in-panel settings surface goes.
- **Independent of the terminal panel.** The window does not keep the panel open and does not change its hiding rules;
  the panel opens and hides by its own rules. Opening settings no longer shows the panel (`showSettings` used to call
  `panel.show()` first).
- **Zembil stays an accessory app** (no Dock icon, no ⌘-Tab entry), also while the window is open.
- **The Claude accounts rules editor** moves into the window's Claude accounts section; the accounts panel's "Rules…"
  opens that section.
- **About becomes the window's About section**; the update notice and the menus' "About Zembil" open it.
- **The window follows macOS light and dark** (`effectiveAppearance`), not the terminal theme; the accent may still come
  from the theme. Browsing themes must not flip the window between dark and light.

## Window

| | Choice | Why |
|---|---|---|
| Kind | `NSWindow` subclass (`SettingsWindow`), titled, closable, miniaturizable, resizable, full-size content view, transparent title bar, hidden title, an empty unified toolbar | A normal window takes the keyboard as a window should (key and main), unlike the non-activating quake panel. The empty unified toolbar makes the title bar 52 pt tall, so the traffic lights sit in the middle of that strip inside the sidebar's card, as in System Settings. |
| Buttons | The system's traffic lights (close, minimise, zoom) | The user knows them; the close button is reachable by VoiceOver and by pointer. A custom close button would duplicate them. Zoom (green) zooms; the window has no full screen of its own. |
| Title | Hidden; it names the section shown, "Settings — Appearance" (`SettingsWindowController.title(for:)`: the two localised words `SettingsKitStrings.settings` and the section's title with " — " between them), and follows every change of section | VoiceOver, Mission Control and the Window list name it. The section's name is also drawn over the pane (20 pt bold) in the title strip. |
| Look | Zembil glass: `NSVisualEffectView` (`.underWindowBackground`, behind window) under a wash of the house background (84 % dark, 86 % light) with a soft sheen; the sidebar is a glass card (`glassEffect(.regular)`, `.identity` under Reduce Transparency, where the wash is opaque too). **Light or dark from macOS** (`effectiveAppearance`, also the high-contrast appearances): `Look.chrome` is the house palette of that mode (Wombat dark, Gün light, `Look.house(dark:)`), which gives the wash, the labels and the rims. The accent, the second accent and the tiles' colours are still the terminal theme's ANSI colours, lifted to read on the house background (`Look.tone`, `Contrast.lifted`, 3:1). `Look.theme` stays the terminal theme for what depicts the terminal (miniatures, swatches, the preview) | Owner, 2026-12-19: the window is the system's, the terminal is the theme's. Browsing themes in Appearance never flips the window between dark and light; only the accent follows. |
| Size | Opens at 820 × 600; minimum 660 × 460; maximum 1180 × 1600 (content sizes) | 660: the 214 pt sidebar whole and a 390 pt pane, where the wide sections fall back to one column. 1180: lines get too long to read beyond that; the pane's column stops at 780 and is centred. |
| Remembers | Its frame and its last section (`SettingsWindowMemory`; the app: keys `settingsWindow.frame`, `settingsWindow.section` in its own defaults; demos, tests and agent runs: in memory, never the user's) | The size is kept; the place only while it is on the screen in use (next row). |
| Where it opens | Always on the screen in use: the quake panel's when it is out, else the one under the pointer (`workingScreen`). Left on that screen: where it was left. Left on another one (the owner's laptop and HP): the same size at the same place relative to this screen, as much of the free room on each side as before. Its screen gone: centred. Always inside the visible frame: never larger than it (down to the minimum size), the whole window inside when it fits, else its top left corner (buttons and title strip, the only drag handle). Nothing stored: centred, below a panel that hangs from the top when the window fits whole there (`frame(stored:on:screens:avoiding:)`, `firstFrame(in:avoiding:)`) | The gear on the laptop must not open the window on the HP because it was there last; a frame saved on a taller display or half off screen must not leave the title strip out of reach. |
| Spaces | `.moveToActiveSpace`, `.fullScreenAuxiliary`; tabbing disallowed | Opens on the Space the user is on, also over an app in full screen (the panel can be there too). |
| Level | `.normal` while another app is in front; `.floating` while Zembil is active. When it drops to normal, the window goes back under the front window of the app now in front (`order(.below, relativeTo:)`, the window server's front-to-back list; `orderBack` when that cannot be told) | The quake panel is a floating, non-activating panel. At the normal level the window opened from its gear would sit under the panel. While Zembil is active the window stands with the panel (the last one ordered in is on top). Opened from another app it is shown first and Zembil becomes active some turns later; it is then brought over the panel, since the window server may put a window that comes up to the panel's level under it. On the way down a window goes to the top of its new level, so without the reorder it would stay over the app the user has just ⌘-Tabbed to (or System Settings, opened from General's "Open Login Items") until clicked. Not floating above all apps. The rule is `PanelKit.PanelPeers`, shared with the updater's windows (docs/v2/updates.md, "In front"): both change level together, the rearmost first, so that they keep their order. |
| Activation | Zembil stays an agent (`.accessory`: no Dock icon, no ⌘-Tab entry; owner, 2026-12-19). Opening the window is always the user's act (gear, ⌘, in the panel, the menu's "Settings…", a notice), so the app activates through its activator (`SettingsWindowActivator`; the app's `SystemActivator` calls `NSApp.activate()`, agent runs pass none, tests a recording fake) then `makeKeyAndOrderFront`. Activation is a request from macOS 14 on and is granted later, not at once: 250 ms on (`afterActivation`, `activationWait`), when the app is still not active and the window still waits for it, the window comes forward with `orderFrontRegardless` (only when the app asked to activate; demos and tests never do; a close or the activation's arrival in between drops the check). A miniaturised window counts as open (`isOpen`): opening it again brings it back from the Dock where it was instead of placing it anew. A window that has sunk behind other apps has no Dock icon or ⌘-Tab entry to come back by: the gear, ⌘, and the menus' "Settings…" always bring it forward (`show`). **On close** the choice waits for the run loop's next turn (while it closes the window is still key), and is made only while Zembil is active: a window closed by its ✕ behind the app the user works in takes nothing from that app (`handBack`, review round 2): the quake panel still on screen takes the keyboard back (the app makes it key and puts its focused pane first, `focusPanel`); another Zembil window that takes typing keeps the app active (`otherWindowOnScreen`); nothing of Zembil left: the app gives the activation back (`deactivate`, `NSApp.deactivate()`, the system returns to the app that was in front) | The panel's click does not activate the app (non-activating panel); without an explicit activation the window could not take the keyboard. Settings opened from the gear while the panel stays out must hand typing back to the shell, not to the app behind. The controller neither activates nor deactivates by itself: the activator and `focusPanel` are the app's; the demo and agent runs pass nothing, tests a fake (no focus stealing). |
| Keys | ⌘W and Esc close (Esc once per press, after anything inside, such as an open list or a recording key cap, has taken it); ⌘M minimises; ⌘W, ⌘M and ⌘, are matched by the character the layout types with ⌘ and, on a layout that types no Latin letter there (Russian, Ukrainian), by the key's place (W 13, M 46, comma 43; `SettingsWindowView.isKey`), so they work on Cyrillic layouts and stay right on Dvorak; ⌘1 … ⌘9 choose a section **by the key's place on the number row** (key codes 18 19 20 21 23 22 26 28 25, `PanelKit.NumberRow`, the same rule as the panel's tabs: ⌘& on AZERTY is ⌘1), not while a key cap records; ⌘, while open brings it forward with the ring on the sidebar and does not close it (`onComma`, the app's door) | An agent app has no menu bar of its own, so the window's view handles ⌘W and ⌘1–9 itself (`performKeyEquivalent`). A click opens the window with nothing focused, so the window is its own first responder and Esc never passes the view: the window itself (`SettingsWindow.keyDown`, `cancelOperation`) hands Esc to the view's rule, else it would go on to the app and beep. |
| Opening from the keyboard | ⌘, puts the keyboard ring on the sidebar (also at the very first opening, when the page is drawn on the next turn); a click opens without a ring | As the surface did with its first control. |
| Double click on the title strip | What the user chose in System Settings for title bars: zoom, minimise or nothing (`AppleActionOnDoubleClick` "Maximize"/"Fill"/"Zoom", "Minimize", "None"; the older `AppleMiniaturizeOnDoubleClick`), read at each double click (`TitleBarDoubleClick`) | The strip is the window's only drag handle; it behaves as a title bar. |

## Sidebar

A 214 pt glass card; rows 30 pt; a 22 pt tile per section with a white or black SF Symbol on a gradient of **the
section's own colour** (`SettingsWindowSection.tile(dark:)`, a system-like hue in a light and a dark shade); the name in
13 pt (semibold when chosen). The choice is a lens in the accent colour that glides between rows (fades under Reduce
Motion). Groups are split by hairlines.

The tiles first took the theme's readable ANSI colours, so that they followed the theme. The review found two tiles
alike (Panel and Notch, both a screen with a bar; Panel and About, Shortcuts and General sharing a colour), and the
themes' palettes cannot keep nine apart: One Light's green and cyan are the same colour, so are Synthwave's blue and
cyan (ΔE 0). Now every section has a symbol of its own shape and a colour of its own, at least 25 apart (CIE ΔE) from
every other in both looks (`everyTileReadsApart`); the accent still comes from the theme.

| ⌘ | Section | Symbol | Tile (dark / light) | What it holds | Today |
|---|---|---|---|---|---|
| 1 | Appearance | `paintpalette.fill` | purple `BF5AF2` / `AF52DE` | Themes, font, size, line spacing, tab title | Section |
| 2 | Panel | `terminal.fill` | blue `0A84FF` / `007AFF` | Position and size, corners, background, opacity, contrast | Section |
| 3 | Shortcuts | `command` | indigo `5E5CE6` / `5148D4` | The global key, the app's shortcuts | Section |
| 4 | Notch | `menubar.rectangle` | cyan `40C8E0` / `00A7C4` | Stage, character, island | Section |
| 5 | Sounds | `speaker.wave.2.fill` | pink `FF375F` / `FF2D55` | Sounds per event, volume | Section (was a page behind Notch's stage capsule, which now opens it) |
| 6 | Smart links | `link` | green `30D158` / `28B94C` | Smart paths and links, hints, ⌘-click on a folder, the editor | Section (was a row in Genel) |
| 7 | Claude accounts | `person.2.fill` | orange `FF9F0A` / `F28C00` | Account switching, the menu bar item, auto-switch and its rules | Section (was rows in Genel and the rules page of the accounts panel) |
| 8 | General | `gearshape.fill` | grey `8E8E93` / `8A8A8F` | Language, open at login, later updates | Section |
| 9 | About | `info.circle.fill` | yellow `FFD60A` / `F5C400` | AboutKit's page at the pane's width, in the window's colours | The window's About section (the panel's About surface is gone) |

**No search field.** Nine sections, all visible at once, each reachable with ⌘1–9 or the arrows. System Settings
needs search for about forty panes and hundreds of settings; here a field would bring IME, a synonym index in 20
languages and a focus stop for little gain. If the sections grow past twelve, add ⌘F then.

**Drill-down pages become sections.** Sounds was a page behind Notch's capsule; it is a section now and the capsule
jumps to it (`WideNotchSection.openSounds`). Smart links and Claude accounts left Genel for their own sections.
Nothing stays a sub-page: the accounts rules editor (once `PanelRulesView`, the accounts panel's second page) is the
auto-switch card inside Claude accounts (`AutoSwitchCard`), and the panel's rules page is gone.

**Names in every language.** The sidebar's room for a name is 135 pt (182 pt list − 16 padding − 22 tile − 9 gap).
"Smart paths and links" did not fit in de, vi, tr and pl, so the sidebar has its own short string "Smart links" (new
key in all 20 languages). Measured at the semibold weight (`everySidebarNameFits`), the widest name per language:
uk "Розумні посилання" 127, es "Enlaces inteligentes" 127, vi "Liên kết thông minh" 125, pl "Inteligentne łącza" 113,
ru "Аккаунты Claude" 112, pt-BR 112, de "Claude-Accounts" 110, nl 109, fr 108, en/tr/ja 106, sv 105, it 100, cs 92,
id 84, zh 74, ko/hi 70. All fit at full size; a 0.85 minimum scale is only a safety net for future strings.

**A press** makes a row a little smaller around its own middle, chosen or not (`SidebarPressTests`; until fix/panel-motion
a row that was not chosen yet went up towards the top of the list, the more the lower it stood).

## The pane

- **Title strip** 52 pt: the section's name (20 pt bold); dragging it moves the window, a double click zooms.
- **Scroll**: one vertical scroll view per section with 12 pt fades at both ends; the wheel belongs to the page when it
  scrolls (the surface's `pageScrolls` rule, so sliders do not steal it). Nothing scrolls sideways. The top fade waits
  for the page to move (`SettingsWindowMetrics.topFade(scrolledBy:)`: 0 at rest, the scrolled distance up to 12 pt):
  at rest it dimmed the first caption.
- **Width**: column = min(780, window − 214 − 2 × 28), **centred between the sidebar card's edge (206) and the
  window's edge** (`SettingsWindowMetrics.columnLeft(window:)`; before, between the sidebar's 214 pt frame and the edge,
  which left 8 pt more air on the left). **Two columns from 520 pt**, one below (the minimum window gives 390). At
  820 × 600 the column is 550 pt, from x = 238; the surface's was 340. The title, the page and the foot's card stand
  `columnInset` from the pane's edge, not centred in the scroll view's clip: with a mouse (or "Show scroll bars:
  Always") the scroller is a legacy one and takes 17 pt of the clip while the page scrolls. It stands in the column's
  right margin (32 pt at the least), clear of every control; centred in the clip, the column stood 8.5 pt left of its
  title wherever the page scrolled, and moved back when it no longer did.
- **Slider thumbs on a light look** have a grey edge (black at 53 % of the glaze, 1 pt; 70 % with Increase Contrast)
  and a closer, darker shadow (`GlassDrop(outlined:)`, `GlassSlider`'s thumb only): the white thumb was lost on its
  pale track and page. The edge stands at 3.1:1 or more from the track and 3.4:1 from the page on Gün, Kağıt, Gacık and
  Buz (was about 1.2:1); dark looks are unchanged (11:1 and more). The toggle's knob and the segments' lens are as they
  were.
- **No foot row.** Export, Import and Tour are the app's actions, not a section's: they stand at the **foot of the
  sidebar card** (quiet buttons one under the other, each with the sidebar's whole width for its word; `SidebarActions`),
  in sight from every section, and cost no pane any room. The pane runs to the window's lower margin (8 pt). The foot's
  card (a file's changes with Cancel and Apply, what it did with Undo, a sentence) appears at the pane's lower edge only
  while there is something to say, taking its room from the page as in the surface; while a file's changes wait, Export
  and Import step aside, and while a file is dragged over the window the sidebar's foot says what a drop does. (About
  moved to the sidebar.)

Per section (✓ = done):

- **Appearance ✓** (`WideAppearanceSection`): the twelve themes as two groups side by side, dark in four columns and
  light in two, the cards grow with the pane (77.5 pt minimum, 81 at 820, 119 from about 1050) and the miniature's text grows
  with them. **"More themes" has one place in every language and width**: under the cards, at the gallery's trailing
  edge, so it reads as the whole gallery's (before, it moved between the light caption and the dark group's edge with the
  language, and in tr, de, ru and pl read as "more dark themes"). Below, two columns: the font carousel and the tab title
  on the left; on the right a live preview at the real font, size and line height, **as tall as the left column** (no
  empty block under it): its lines sit at the top as in a terminal and at a larger size fewer of them show, whole; its
  prompt is "~ ❯ git diff" without the folder, so that every line fits at 20 pt in the 226 pt column in all 20
  languages. Under both, **size and line spacing side by side**, each with its label and value above a track half the
  pane wide (263 pt at 820 in every language; before, beside the surface's shared label column, 82 pt in ru and uk).
  One column under 520 pt. Needs no scrolling at 820 × 600 at 14 pt × 1.40 and at the largest 20 pt × 1.80.
- **Notch ✓** (`WideNotchSection`): the stage across the pane, 150 pt high (the surface's was 340 × 128), with
  neutral capsules in its mini menu bar; the states as segments across; then the character (mascots three per row at
  820, four at 1180, place, motion) beside the island (three switches, minimum time and stays open as sliders with the
  label and value above a full-width track; motion has the same form since review round 2, its stop's word where the
  value stands). One column under 520 pt. Needs no scrolling at 820 × 600 with the app's four characters, the sounds
  on or off, in 20 languages and the pseudo one (lowest control 564 of 580).
- **Sounds ✓** (as it is, at the pane's width): each event's name and line take one line beside the chip instead of
  three; "Default Sounds" on the events' caption line, right (review round 2: alone above everything it left a dead
  band; it rests with the rest while sounds are off). Needs no scrolling at 820 × 600 with the accounts' event, in 20
  languages and the pseudo one (lowest control 496, pseudo 520, of 580).
- **Panel ✓** (`WidePanelSection`): the screen miniature as large as the column lets it beside the sliders (at 820:
  323 × 209 on the laptop, 323 × 182 on a 16:9 HP; the surface's was 285 × 184 and 312 × 176; 250 pt tall at most,
  reached from a window about 880 pt wide on the laptop, 940 on the HP), with Top/Center/Full under it; on the right width, height, corners and opacity, each
  with its label and value above a track (186 pt column; the value boxes as wide as these sliders' own values, so
  Russian "Непрозрачность" is whole at full size); under both, across the pane, the three backgrounds with the text's
  contrast on their caption's line. "Twice the surface's" (about 480 × 280) does not fit at 820 × 600: a miniature
  across the pane would be 356 pt tall at the laptop's 1.55 ratio. One column under 520 pt (the miniature across the
  column, the sliders under it). Last, across the pane, the caption "When you switch to another app" over one choice of
  three, "Stay open", "Leave an edge" and "Hide" (`SettingsModel.onFocusLoss`, 2026-12-25; `docs/v2/body.md`, "Leaving with
  the keyboard", has the two values behind it). Whoever had the panel hide before there was an edge gets one; "Stay open"
  leaves the edge's value as it was. At the right of the caption stands "F1 brings it back" with the user's own shortcut,
  not for "Stay open" and only while the shortcut is Zembil's alone; VoiceOver has it as the control's help too. One
  choice and not two switches: with two the page would scroll. No scrolling at 820 × 600 with the opacity row (lowest
  control 568 of 580, with 72 pt swatches) in 20 languages and the pseudo one, on both screens; at 660 the three answers
  and the caption with a long shortcut still stand on one line each (`theLeavingRowFitsTheNarrowestColumn`). The page is
  full: another row does not fit.
- **Shortcuts ✓** (`WideShortcutsSection`): the global key's card across the pane (the key cap large, its notice and
  ways out under it, as in the surface), then the app's twelve shortcuts as two columns of six with their key caps
  (the first half on the left; Tab and VoiceOver read the left column, then the right). A name takes up to three lines
  beside its keys (de, ru, uk, pl, cs, es, it, pt-BR), never a cut word. One column under 520 pt. No scrolling at
  820 × 600 with the key's problem notice in 20 languages and the pseudo one.
- **Smart links ✓** (`WideSmartSection`): the feature's switch with its sentence (said on and off, and as its help),
  then "Hints on hover" and "⌘-click on a folder" side by side from 520 pt, one under the other below; the ⌘O editors
  as named tiles that wrap to a second row (`SmartEditorTiles(oneRowWidth: nil)`). No live sample of a hint: the
  overlay's pieces are the terminal's own, with no view that stands alone. No scrolling at 820 × 600 in 20 languages
  and the pseudo one.
- **Claude accounts ✓** (`WideAccountsSection`): "Account switching" (the section's own name is not repeated as the
  switch's label); **the account cards** right under it while the feature runs (feat/acct-settings, the owner on
  2026-12-19; they were in the agents dashboard): AccountViewKit's own `AccountsSectionView` in its `.settingsWindow`
  presentation, hosted by `AccountCardsSlot` (an `NSViewRepresentable` as tall as the cards ask at the pane's width,
  measured again through `pageChanged` when cards or the banner change): the banner, a card per account (two columns from
  550 pt, `SettingsWindowMetrics.cardColumns`), "Save current login", "Sign in another account" and, with two accounts or
  more, "Change order…" (opens the accounts panel, where the order is dragged); in the window's colours (`Look`, with
  `AccountTheme.Surface.settingsWindow`: 16 pt radius, the window's card fill), and Tab walks them between the switch and
  the menu bar rows (`SettingsKeyBlock`, `keyOrder()`); docs/v2/accounts.md, "The cards in the settings window". Then
  "Show in menu bar" beside "Show account name", and "Menu bar shows" as six segments under them; then
  the **auto-switch card** (`AutoSwitchCard`, the rules editor moved from the accounts panel): its switch with the
  forecast line beside it (`PanelForecast`, read again each minute), "Next account" and "Go back to priority" on the
  left, the 5-hour and weekly lines on the right, the note "A line counts only for the limits an account has." beside
  "More", and under "More" the minimum gain, the pause and the stale age. Built of the family's own controls (`GlassToggle`,
  `LensSegments`, `GlassSlider`, `ValueField`); a long rule's name takes two lines. The rules are written to
  `SettingsModel` (`accountRules`) through `model.write`, the path the panel's editor used, so the app's
  `settingChanged → accountsRulesChanged → service.setRules` is unchanged; the card's switch and forecast come from the
  service itself (`SettingsContext.accountService`), and a press is ignored while claude-swap works. No scrolling at
  820 × 600 in 20 languages and the pseudo one but for the cards above (lowest control 535 in uk, of 580, without the
  cards' block); with "More" open at 820 × 945. With the cards, the page scrolls; the switch, three cards in two columns and
  the two add buttons are in sight at 820 × 600 (`theCardsAreInSightAtTheFirstSize`).
- **General ✓** (`WideGeneralSection`): the language on the left (340 pt at least, the width at which every language's
  two names fit its list) and "Open at login" on the right, its switch on the language button's line
  (`VerticalAlignment.firstControl`), with what may come under each (the next-launch line; the wait for approval and
  "Open Login Items…", or a failed turn). Where the right column cannot hold "Open Login Items…" on one line, one column
  instead: at 820 that is cs, fr, pl, ru, sv, uk and the pseudo language (the right column has 186 pt; pl needs 283);
  the choice does not change with the login item's state, so the page does not jump. "Open at login" says what it
  does under its name (the switch's VoiceOver help until now, `openAtLoginHelp`, so no new words), as the language
  has its caption over its button. Under both columns, across the pane (its switch under "Open at login"'s, read after
  the columns: `ReadingGroup.below`), "Bring back tabs when Zembil opens" (`restoreTabs`, feat/session-restore) with its line "Tabs,
  splits, folders, names and what the panes showed come back. Running commands don't."; the quit alert's box is the same
  setting in the same words (docs/v2/tabs.md, "Restoring tabs"). Fits at 820 × 600 in the 20 languages and the pseudo one, its title in two
  lines at most (`generalFitsTheFirstSize`). Later the update channel.
- **About ✓**: AboutKit's `AboutView` at the pane's width (`SettingsContext.aboutPage`, `hostedInPage`): one page in
  the pane's scroll view, the thanks' list growing the page; the hero's light fades out 56 pt in from the sides and the
  top (`AboutHero.fadesEdges`) instead of ending in a square-cornered rectangle; the update notice's "open About"
  opens the window here.
- **Light appearance** (review round 2): white on the near-white wash all but disappeared (sidebar 1.03:1 against the
  pane). In light the sidebar card is a faint grey (black 4 %) with a hairline; the small capsules and cards that are
  not wells (`GlassButton`, `DisclosureCapsule`, the chosen font) take black 5 % (8 % hovered) with a 0.5 pt black 10 %
  edge (`Look.capsuleFill`, `Look.capsuleEdge`); an off switch's track is black 10 % (`Look.toggleTrack`; the other
  wells keep 7 %, which the thumb's 3:1 budget is measured against). Dark is unchanged.

## Accessibility and languages

- **Keyboard**: the sidebar is the first Tab stop (one stop: a tab group); ↑ ↓ Home End move in it; Tab continues
  into the pane in reading order, then the foot's card when it is there, then the sidebar's foot (Export, Import, Tour).
  The pane reads **group by group** (`ReadingGroup`, an environment value the controls carry: what spans the pane, the
  left column, the right column, what spans it below, the foot's card), each top to bottom and a line left to right, so
  two columns are read one after the other, not zig-zag by height (before: Notch went states → island switches → mascot
  → minimum time → place …). Every later two-column layout names its columns the same way. Rings are the family's
  `FocusHalo`.
- **VoiceOver**: the sidebar is a tab group "Sections" with nine radio buttons named as the rows; the section's name
  is a header; every control keeps the voice it has in the surface. The window is named "Settings".
- **Reduce Motion**: the lens jumps instead of gliding, a section change only fades; no slides.
- **Increase Contrast** and **Reduce Transparency**: `Look` as in the surface (stronger rims and hairlines; opaque
  wash, the sidebar's glass off).
- **Light and dark**: from macOS (`effectiveAppearance`); the house palettes Wombat (dark) and Gün (light), the theme's
  accent lifted onto them. About follows the same appearance (`SettingsPageColors`).
- **20 languages**: the sidebar's names measured above; every section stands inside the pane at 660, 820 and 1180;
  every section but About (AboutKit's own page and tests) needs no scrolling at 820 × 600 in all 20 and the pseudo
  language; the sidebar's foot keeps its words whole in all 20 and pseudo (tests below).

## Wired into the app (phase 1 and the app's side of phase 3, `feat/v2-sw-wire`)

`AppController` holds one `SettingsWindowLink` (`Sources/TerminalPreview/SettingsWindowLink.swift`), which makes the one
`SettingsWindowController` the first time it is needed. `AppController.openSettings(section:byKeyboard:)` is the public
door (nil: the section the user chose last); every way in is a `SettingsDoor`:

| Door | Lands on |
|---|---|
| The panel's gear (`SettingsWindowLink.attachGear`) | The section chosen last, no ring |
| ⌘, in the panel, in the window, and ⌘, / Return on the menu bar panel's tile | The section chosen last, the ring on the sidebar |
| "Settings…" in the menu bar panel (a click) and in the classic menu | The section chosen last |
| The accounts' "Settings" (their hanging panel, the menu), the menu's "Show accounts…", the island's word about the accounts (feat/acct-settings: their cards are here, no longer in the dashboard) | Claude accounts |
| The global key's notice on the island, "Change Shortcut…" | Shortcuts |
| The update notice, "About Zembil" in both menus, ctl `about` | About |
| ctl `settings NAME` or `settings 1-9` | That section |

- **Shown, not remembered.** A section a door names is shown; only the user's own choice in the window (the sidebar,
  ⌘1–9, Notch's sounds capsule) is remembered for the next opening (`SettingsWindowView.onSectionChange` →
  `SettingsWindowMemory.section`; `SettingsWindowController.remembered`).
- **Activation and the way back** as in the table above, through the link's host: `SystemActivator` (none in agent
  runs), the panel as `SettingsPanelSide` (`QuakePanelSide`: out while wanted and on screen; given the keyboard back
  with `show(makeKey: true)`, which for a panel at rest only makes it key with its focused pane first), another of
  Zembil's titled windows on screen (a file panel's sheet, an alert, Sparkle's window) keeps the app active. The window
  never shows or hides the panel: the panel's rules (toggle, global key, island) are unchanged.
- **The surface is retired from the app.** `showSettings`, `settingsView`, `fitSettings`, `fitAbout` and every check of
  `chrome.isSurfaceOpen` in the app are gone (focus, ⌘W, the tab menu's keys, sounds' "looking at", tab switches, the
  name editor, notices, the tour). `ChromeView.presentSurface` stays as PanelKit's generic mechanism for the demos and
  PanelKit's tests; the gear is still the close mark while a demo shows one.
- **Every door goes through `openSettings(_:)`**, which hands it to `SettingsDoorOpening` (the link; tests a recorder):
  the menus' "Settings…", "About Zembil" and the key's problem line (`perform`), the update's and the global key's
  notices (`open(pane:)`), ⌘, in the panel (`handleShortcut`), the accounts panel's "Rules ›" and "Settings"
  (`wireAccountsPanel`), the accounts menu's "Show accounts…" and the island's word about the accounts
  (`openAccountsNotice`; both opened the dashboard's Claude Code tab until feat/acct-settings). The menu's "Rules and
  order…" and the cards' "Change order…" open the accounts panel, which holds the priority order (the window shows the
  cards in that order and does not reorder them) and leads on to the rules with "Rules ›". The cards' sign-in runs in a
  new terminal tab (`SettingsContext.signInAccount`, the app's `signIn`): the panel comes forward with it, key, and the
  window stays open behind it.
- **About** is AboutKit's page in the About section (`SettingsContext.aboutPage(width, colors)`, made once and kept,
  `hostedInPage`: no scroll view of its own, one page in the pane's scrolling page, its light faded out before the
  page's edges; review round 2):
  `SettingsPageColors` carry the window's light or dark and its colours, so the page follows the system's appearance
  and the theme's accent; `HostedPage.updateNSView` sets the page's appearance at every change. When its update rows
  come or go or the thanks' list opens or closes (`AboutView.onLayoutChange`; `preferredSize` counts the open list) the
  pane asks its height again (`SettingsWindowView.pageChanged`, on the run loop's next turn). The update
  notice's Restart and the rows' Check and Automatic work there as they did in the surface; "Checked … ago" is read
  again whenever About is shown.
- **Export and Import** use the system's save and open panels as **sheets on the settings window** (`FilePanels`); the
  quake panel is not touched.
- **The tour**: the settings step is done when the window opens; nothing in the panel covers the terminal any more, so
  the note always sits bottom right and the theme, mascot and farewell notes come while the window is open. TourKit lost
  `aboutOpened`, `surfaceClosed`, `TourContext.roomBesideSurface` and `TourTask.livesInSettings`. "Tour" in the window's
  sidebar shows the panel and the note; the window stays where it is.
- **Open at login** is read again when the app becomes active (from launch), while the window is open when it becomes
  key or another app comes forward (`LoginItemWatch` with the window), and at every opening.
- **ctl**: `settings [NAME|1-9|offshow|state]`, `closesettings`, `popup [press]`, `settingslayout` (the window's
  `describeForTesting`), `exportsettings`, `importsettings`, `importapply`, `importcancel`, `importundo`, `transfer`,
  `about [press|describe]` all reach the window; `state` gives `settingsOpen`, `settingsSection` and `settingsWindow`
  (open, section, remembered, frame, level, key, dark, title, panel shown, app active); `surface` is only ever another
  surface now.
- **`NotchStage`** draws plain capsules everywhere; no `apple.logo` anywhere in the code.
- **The accounts panel's "Rules ›"** (integration): `AccountsPanelView.onOpenRules` closes the accounts panel and
  calls `openSettings(.accounts)`; without the callback the button is not shown. The accounts panel lost its rules
  page (`Page`, the editor, Back, `RuleSlider`) and Esc there closes the panel at once.

## Tests and budgets

`SettingsWindowTests` (23 tests). "No scrolling" is measured two
ways: the pane's scroll view says its content fits (`paneScrolls` false), and the lowest control ends above the fade at
the pane's lower edge (≤ 600 − 8 − 12 = 580); `aShortWindowScrolls` shows the first measure is live. The layout tests
of `SettingsWindowTests`, `SettingsWindowSectionsTests` and `SettingsWindowSectionsBTests` pin the scrollers of the
window they make (the test helper `pinScrollers`): a trackpad's overlay ones unless a test asks for a mouse's legacy
ones, never the machine's (a hosted CI runner has no trackpad: its scrollers are legacy).

| Test | Budget |
|---|---|
| `theSectionsAndTheirKeys` | Nine sections in order, ⌘1–9 both ways |
| `everySidebarNameFits` (20 languages) | Every name on one line at ≥ 95 % of its size in 135 pt (today all at 100 %) |
| `theKeysChooseAndClose` | ⌘1–9 choose, ⌘⇧2 is not the window's, ⌘W and Esc close once per press (repeats ignored) |
| `escapeClosesThroughTheWindow` | Esc sent through the window (not to the view): with nothing focused (the window its own first responder) and with the sidebar focused, once per press. Fails without `SettingsWindow`'s own Esc |
| `theSidebarIsTheFirstStop` | First stop: the tab group with nine choices; last: Tour |
| `thePaneReadsColumnByColumn` | The exact Tab order of Notch and Appearance at 660, 820 and 1180: column by column, the sidebar's foot last |
| `theWideSectionsStandInThePane` (20 + pseudo) | Appearance and Notch at 660, 820, 1180 in every language and the pseudo one (review round 2; before: en, tr, de, ru): every control inside the pane's column (centred between the card and the window's edge, `columnLeft`) and under the title strip; two columns exactly from 520 pt. With `appearanceFitsTheFirstSize` and `notchFitsTheFirstSize` it carries the retired `everyControlHasRoom` for these two sections |
| `appearanceFitsTheFirstSize` (20 + pseudo) | No scrolling at 820 × 600 at 14 pt × 1.40 and 20 pt × 1.80 (lowest control 537 of 580 in every language); both tracks ≥ 262 pt; the preview's widest line fits its column at 20 pt in Fira Code, Menlo, Monaco and SF Mono (pseudo measured and told) |
| `aShortWindowScrolls` | Appearance at 820 × 460 scrolls: the no-scrolling measure sees it |
| `notchFitsTheFirstSize` (20 + pseudo) | No scrolling with the app's four characters, sounds on and off (lowest 564 of 580, with motion's full track) |
| `soundsFitsTheFirstSize` (20 + pseudo) | No scrolling with the accounts' event (lowest 496, pseudo 520, of 580); every page control inside the column; each event's name and line ≤ 2 lines beside the chip (pseudo measured and told, as in the surface's test) |
| `theSidebarFootSpeaksEveryLanguage` (20 + pseudo) | Export, Import, Tour inside the sidebar's list under its last section, apart, inside the window, words whole, at 600 and at the minimum 460; the last three Tab stops |
| `theThemeGridHoldsItsCaptions` (20) | Cards ≥ the surface's size, inside the column, never overlapping; "More themes" under every card and name, its trailing edge at the gallery's, clear of the cards' pointer area and both captions, at English's place in every language; three widths, twelve and all themes |
| `moreThemesTakesItsClick` | At 660, 820, 1180 a click at "More themes" reaches it (the cards' pointer layer covers only the cards; before, it lay over the capsule) |
| `theMovedRowsAreInTheirSections` | General in the window has no accounts or smart rows; Claude accounts and Smart links have them |
| `theWindowIsANormalResizableWindow` | Style, content min and max sizes, normal level, Spaces, no tabbing, never shown; the remembered section comes back and a new one is stored |
| `theFirstPlaceIsCentredAndClearOfAPanelAtTheTop` | Centred; below a short top panel; centred when the panel leaves no room; never larger than a small screen |
| `theRememberedPlaceFollowsTheScreenInUse` | Made-up laptop and HP: the panel's or the pointer's screen; a frame left on the HP comes to the laptop at its size and relative place; half off screen comes back whole; a taller frame is cut to the visible height; a lost screen centres; a screen below the minimum keeps the top left corner in |
| `showPlacesOnTheScreenInUse` | The controller with made-up screens and pointer places the HP's frame on the laptop |
| `closingGivesTheKeyboardBack` | Zembil active: panel on screen → `focusPanel`; another Zembil window → nothing; neither → `deactivate`; Zembil not active (the ✕ clicked behind another app): nothing, panel out or not; decided on the next run-loop turn, not during close |
| `aMiniatureIsStillOpen` | `isOpen` counts a miniaturised window |
| `theLettersWorkOnEveryLayout` | ⌘W, ⌘, by the typed character and by key place on a layout without Latin letters: Russian "ц"/13 closes, "б"/43 is ⌘,; ⌘ giving Latin "w" over "ц" closes; Dvorak's "," on key 13 is ⌘, and "w" on key 43 closes; AZERTY "w"/6 closes; "z"/13 is not the window's |
| `theFrontWindowOfTheAppInFront` | The window the settings window goes under when its level drops: the app in front's first normal-layer window in the window server's list (`PanelPeers.topWindow`; the order of the windows that change level together: `PanelKitTests/PanelPeersTests`) |

**The app's glue** (`TerminalPreviewTests/SettingsWindowWiringTests`, fakes only: a recording activator, the
controller's `orderFront` recorded, made-up screens far from every display, views in windows never ordered in):

| Test | What it holds |
|---|---|
| `everyDoorLandsOnItsSection` (7 doors) | Each door's section, the title that names it, one activation, key and in front, the remembered section untouched |
| `theDoorsMap` | Gear, ⌘, and "Settings…" name no section; accounts, shortcut and About theirs |
| `commaFocusesTheSidebar` | ⌘, puts the keyboard on the sidebar, also at the very first opening; the gear does not |
| `programmaticOpensKeepTheRememberedSection` | About, Shortcuts, Claude accounts and ctl leave the user's choice; ⌘3 is remembered and comes back after a close |
| `aDeclinedActivationStillBringsTheWindowForward` | Rewritten (review round 2): the check runs after the wait, not at once. Still declined then: in front regardless, level normal; granted late: no second front; closed before the check: nothing; granted: floating, and one of `PanelPeers` |
| `closingWhileAnotherAppIsInFrontTakesNothing` | The ✕ clicked while another app is active: no `focusPanel`, no `deactivate`, also with the panel out |
| `theAppsDoorsLandOnTheirSections` | An `AppController` made, not launched, with a door recorder: `perform(.settings)`, `perform(.about)`, `perform(.hotKey)`, the update and key notices (`open(pane:)`), ⌘, through `handleShortcut`, the accounts panel's "Rules ›" and "Settings", the accounts menu's "Show accounts…" and the island's word about the accounts (`open(pane:)`, `openAccountsNotice`) as the app wires them, each on its door, and the dashboard never made; the cards' sign-in and order doors given; no source in the app calls `presentSurface` |
| `aboutScrollsWithThePane` | About hosted: no scroll view inside it, the light faded; opening the thanks' list makes the page taller (631 → 985 pt) and closing it brings it back |
| `closingGivesTheKeyboardBack` (4 cases) | Through the app's link, Zembil active: panel out → the panel gets the keyboard; another window → nothing; neither → deactivate |
| `thePanelsShowingRulesAreUnchanged` | The real `BodyPanelController` through `QuakePanelSide`: no door and no close shows a hidden panel |
| `theGearOpensTheWindowNotASurface` | A real `ChromeView`'s gear (VoiceOver press) opens the window, twice; `isSurfaceOpen` and `surfaceFrame` stay empty |
| `aboutFollowsTheSystemsAppearance` | About light in aqua, dark in darkAqua; a light terminal theme in a dark system keeps window and About dark, the house background, the theme's accent |
| `digitsGoByKeyPosition` | `NumberRow`; ⌘& ⌘é ⌘( ⌘ç (AZERTY) are sections 1, 2, 5, 9; a key choice is remembered |
| `commaInTheWindowDoesNotClose` | ⌘, brings it forward, never closes; ⌘W closes |
| `theTitleNamesTheSection` | "Settings — Appearance" and it follows ⌘4 and an opening on About |
| `theDoubleClickPreferenceIsHonoured` | The preference's values (and the older switch) and the strip doing what a made-up preference says |
| `theSidebarIsCalledSections` | VoiceOver's "Sections" (en) and "Bölümler" (tr) |

Rewritten for the window in TourKit (`TourGuideTests`): `settingsHideTheNoteExceptForWhatIsDoneThere` →
`theSettingsWindowLeavesTheNoteInThePanel`; `aboutCoversTasksToo` → `theSettingsWindowCoversNoTask`. Removed with the
surface's room rule they tested: `aNarrowPanelKeepsTheNoteOffTheSettings`,
`roomComingBackWhileTheSettingsStayOpenBringsTheNote`, `roomOnlyMattersWhileASurfaceIsOpen` (there is no surface beside
which the note could lack room). `theNextTaskDoneDuringAPraiseIsPraisedInItsPlace` lost its `.surfaceClosed` step (the
event is gone), its checks are unchanged.

`SettingsWindowSectionsTests` (feat/v2-sw-sections-a; Panel, Shortcuts, General and the window's frame):

| Test | Budget |
|---|---|
| `panelFitsTheFirstSize` (20 + pseudo) | No scrolling at 820 × 600 with the opacity row, laptop and HP; every control inside the column; the miniature larger than the surface's both ways on both screens, ≥ 10 % on the laptop; each slider label whole beside its value (pseudo at ≥ 0.8), Top/Center/Full at ≥ 95 %, the background's caption beside the contrast, the swatches' names; the last row with "Leave an edge" and with "Hide" chosen: its three answers at ≥ 95 %, its caption and the way back on one line |
| `shortcutsFitTheFirstSize` (20 + pseudo) | No scrolling with the app's twelve shortcuts in the language (read from the app's catalog) and the key's problem notice; every control inside the column; each name ≤ 3 lines beside its keys with no word cut (pseudo measured and told); six and six |
| `generalFitsTheFirstSize` (20 + pseudo) | No scrolling with the next-launch line and the wait for approval; every control inside the column; two columns in en and tr at least: the switch on the language button's line, its title ≤ 2 lines, "Open Login Items…" whole; one column elsewhere with the switch under the language; the language list's names at the button's width (the twin of `noNameIsCut`) |
| `theNewSectionsStandInThePane` | Panel, Shortcuts, General at 660, 820, 1180 in en, tr, de, ru, pseudo: every control inside the centred column; Panel's sliders beside the miniature exactly from 520 pt, the miniature larger than the surface's at every width and 250 pt tall at 1180; General's switch beside or under the language as `WideGeneralSection.columns` says |
| `theNewSectionsReadColumnByColumn` | The exact Tab order of the three at 660, 820 and 1180 |
| `theShortcutColumnsAreTheFirstHalfAndTheRest` | 7 → 4 + 3; one column keeps all |
| `everyTileReadsApart` | Nine symbols, all in the system, none an Apple logo, no shared word but fill and the like; nine colours ≥ 20 ΔE apart in both looks (now ≥ 25), the symbol readable on each |
| `thePaneColumnIsCentred` (overlay, legacy scrollers) | As much air left of the column (from the card's edge) as right of it, at 660, 820, 1180, the title over the column; with legacy scrollers the scroller shows at 660 and stands ≥ 8 pt clear of the column |
| `theRightMarginHoldsALegacyScroller` | At every width from 660 to 1180 the column's right margin holds a legacy scroller (17 pt) with ≥ 8 pt of air |
| `theColumnStaysPutBesideALegacyScroller` | Every section at 660, 820, 1180 in en and pseudo, at its tallest: the same controls at the same frames with overlay and legacy scrollers, inside the column, the title over it, every control ≥ 8 pt clear of a legacy scroller; the scroller shows for Appearance at 660 and 1180, Notch, Panel and Shortcuts at 660 |
| `theTopFadeWaitsForTheScroll` | No top fade at rest; the scrolled distance up to 12 pt |
| `theThumbStandsOutFromItsTrack` | Off screen at 2x on the twelve featured themes: the thumb's edge ≥ 3:1 from the track beside it and from the page above it |
| `pictures` | With `ZEMBIL_SETTINGS_PICTURES`: the three sections in en dark and light, tr dark and light, de and ru dark, en at the minimum and wide, the calm states, and the thumb per theme |

`SettingsWindowSectionsBTests` (feat/v2-sw-sections-b; Smart links, Claude accounts, Sounds' twin):

| Test | Budget |
|---|---|
| `smartLinksFitsTheFirstSize` (20 + pseudo) | No scrolling at 820 × 600 with the switch's sentence, both choices and eight editors; every control inside the column |
| `smartLinksStandsInThePane` (20 + pseudo) | At 660, 820, 1180 in every language and the pseudo one (review round 2; before: four): every control inside the column; the two choices side by side exactly from 520 pt |
| `smartLinksChoicesKeepTheirWords` (20) | The choices' words whole beside and under each other |
| `theSmartSwitchAndItsChoices` | The switch says its sentence on and off and as help; the choices go with the feature |
| `accountsFitsTheFirstSize` (20 + pseudo) | No scrolling at 820 × 600 but for the account cards (feat/acct-settings: the lowest control less the cards' block, 535 in uk, of 580); every control and the note "A line counts only for the limits an account has." inside the column and above the fade; with "More" open at 820 × 945 |
| `everyRuleFitsALaptopScreen` (20) | The card with "More" open fits the laptop's visible height, less the cards' block |
| `accountsStandsInThePane` (20 + pseudo) | At 660, 820, 1180 in every language and the pseudo one: every control and the note inside the column and under the title strip (the note's frame from `tellsWhere`, `SurfaceState.textFrames`); the card's columns side by side from 520 pt |
| `accountsStaysPutBesideALegacyScroller` | `accountsStandsInThePane` with legacy scrollers in en and pseudo (the page scrolls at every width): the controls, the cards and the note at the frames they have with overlay ones, inside the column, ≥ 8 pt clear of the scroller |
| `theRulesTakeTheKeyboard` | Return on a focused "More" opens it; ← on a focused 5-hour line steps it down a point |
| `accountsWordsAreWhole` (20) | Rule names ≤ 2 lines, no word cut; the segments' words whole |
| `theRulesCardChangesTheRules` | Each rule reaches the service (`setRules`), the forecast changes, "Go back to priority" hides with its strategy |
| `theCardWithoutAServiceAndOff` | Without a service and with the feature off the card says so and holds no live control |
| `accountsTabOrder` | The exact Tab order at 820 and 660, column by column (the window's own controls, `focusOrder`; the cards' stops are `SettingsAccountCardsTests`') |
| `aSwipeOverARuleScrollsThePage` | In a short window the wheel over a rule scrolls the page and leaves the rule as it was |
| `soundsStandsInThePaneAndReadsDown` | Sounds at 660, 820, 1180: every control inside the column, read top to bottom |

`SettingsAccountCardsTests` (feat/acct-settings; the account cards in Claude accounts):

| Test | Budget |
|---|---|
| `theSectionHostsTheCardsWhileOn` | Three cards with the switch on and the service running; none with the switch off, without a service, with the service off, on another section |
| `theHeightFollowsTheCardsAndTheBanner` | The slot as tall as the cards ask at the pane's width, right under the switch, the menu bar rows under it; it grows with a fourth account and with the banner |
| `theCardsAreInSightAtTheFirstSize` | At 820 × 600 three cards in two columns and the add buttons above the fade; one column at 660 |
| `tabWalksThroughTheCardsBetweenTheSwitchAndTheMenuBarRows` | `keyOrder`: the switch, each card's switch and button, Save, Sign in, Change order…, then "Show in menu bar"; Tab and Shift-Tab from a card's control go on in that order |
| `theWindowsKeysWorkFromACardsControl` | Esc from each of the cards' stops, ⌘W and ⌘1 through the window |
| `theThemeFollowsTheWindowsAppearance` | The same cards restyled dark and light with the window's appearance |

## Retired (integration)

The panel's settings surface is gone from the code: `SettingsView`, `SettingsSurfaceView`, `SettingsRoot`, `Wash`,
`SettingsSection`, `SettingsPage`, the surface's header and its 688 pt budget, `GeneralSection.swift` (the surface's
Genel), the column bodies of `AppearanceSection`, `PanelSection`, `NotchSection` and `ShortcutSection` (they keep their
scales, grid and contrast as enums; `PlaceRow`, `EnergyRow`, `MascotPicker`, `ShortcutLine`, `ShortcutRecorder`,
`SoundsPage` and every control stay: they are the window's content). What both hosts shared is
`Sources/SettingsKit/SurfaceState.swift` (`SurfaceState`, `SurfaceMetrics`, `FirstMouseHostingView`). `settings-demo`
shows only the window (with the app's characters; the stand-in creatures and the drawn terminal are gone), and
`tour-demo settings` draws the window. The window gained `WindowState.pageHeight` (the page's height, the twin of the
surface's `wanted`), `clickedInAnotherWindow`, `watchesClicksOutside` and `openListForTesting`.

Tests deleted, each with its twin (at least as strict, all green):

| Deleted | Twin |
|---|---|
| `SettingsFootTests`: `atTheDefaultHeight…` | `appearanceFitsTheFirstSize`, `theSidebarFootSpeaksEveryLanguage` |
| `SettingsFootTests`: `hakkinda…` | `theSectionsAndTheirKeys`, `SettingsWindowWiringTests` (About is a section) |
| `SettingsFootTests`: `theTourButton…`, `theFootSpeaksEveryLanguage` | `theSidebarFootSpeaksEveryLanguage` |
| `SettingsFootTests`: `inASmallPanel…` | `aShortWindowScrolls` |
| `SettingsFootTests`: `theAccountsSwitch…`, `theMenuBarSwitch…` | `accountsFitsTheFirstSize`, `theCardWithoutAServiceAndOff`, new `theMenuBarSwitchTurnsItsSetting` |
| `SettingsFootTests`: `theSmartRow…`, `theHintsRow…` | `smartLinksFitsTheFirstSize`, `smartLinksChoicesKeepTheirWords`, `theSmartSwitchAndItsChoices` |
| `SettingsFootTests.genelFitsInEveryLanguage`, `SettingsLanguageTests`: `theSectionFitsTheDefaultPanelWithTheFootInSight`, `genelIsShorterThanWithTheChips` | `generalFitsTheFirstSize` |
| `SettingsHotKeyTests.theSectionWithTheNoticeFitsInEveryLanguage` | `shortcutsFitTheFirstSize` |
| `SettingsSegmentTests`: `everySectionLabelClearsTheLensInTurkishEnglishAndGerman`, `theHeaderInEnglish`, `theHeaderGivesItsSlotsByLabel` (the surface's header) | `everySidebarNameFits` |
| `SettingsMathTests.moreThemesGrowTheSurfaceOnlyWhileItIsOpen` | `moreThemesTakesItsClick`, `theThemeGridHoldsItsCaptions` |
| `SettingsSoundsTests.thePageFitsInEveryLanguage` | `soundsFitsTheFirstSize` |
| `SettingsStringsTests.everyControlHasRoom` | Every control inside the column in 20 languages and the pseudo one, per section: Appearance and Notch `theWideSectionsStandInThePane` (three widths) and `…FitsTheFirstSize`; Panel, Shortcuts, General `…FitsTheFirstSize` (820) and `theNewSectionsStandInThePane` (three widths; four languages and pseudo); Sounds `soundsFitsTheFirstSize`; Smart links and Claude accounts `…StandsInThePane` (three widths) and `…FitsTheFirstSize`; the sidebar's foot `theSidebarFootSpeaksEveryLanguage` |

Deleted or rewritten with the accounts panel's rules page (lane B, 321c196; listed in review round 2):

| Test (AccountViewKitTests) | Now |
|---|---|
| `theRulesEditorChangesTheRules` | Rewritten as `rulesOpensTheSettingsAndTheBlockFollowsTheService` (the panel's "Rules ›" and its summary); the editing itself: `theRulesCardChangesTheRules` |
| `theRulesPageSaysALineCountsOnlyWhereItIs` | Twin: `accountsStandsInThePane` and `accountsFitsTheFirstSize` (the note present and inside the column, 20 + pseudo) |
| `aScrollOverASliderScrollsThePage` | Twin: `aSwipeOverARuleScrollsThePage` |
| `aHeldEscapeGoesBackOnceAndThePanelStays` | Rewritten as `aHeldEscapeActsOnce` (Esc now closes the panel at once; going back from the page is gone with the page) |
| `onTheRulesPageTabStaysOnThePage` | Removed: behaviour gone (no page to keep Tab on). Tab's order on the rules: `accountsTabOrder`; Return and the arrows on them: `theRulesTakeTheKeyboard`; Return on "Rules ›": a `PanelKeyboardTests` test |
| `CompactCardsTests` "on the rules page the arrows are not the cards'" | Removed: behaviour gone (the arrows on the rules: `theRulesTakeTheKeyboard`) |
| `itFitsALaptopScreen`, `theWordsAreWhole` (their rules-page parts) | `everyRuleFitsALaptopScreen`, `accountsWordsAreWhole` |

Rewritten for the window (same checks, the window as host): `SettingsEscapeTests` (`aHeldEscapeThroughTheChromeClosesOnlyTheList`
→ `aHeldEscapeClosesOnlyTheListThenTheWindow`, through the window's own event path: the press closes the list, 30
repeats close nothing, the next press closes the window once), `SettingsPopUpTests` (a click on a sidebar row stands
for the surface's header tab; a click in another window of ours through `clickedInAnotherWindow`; the list inside the
window at the first and the minimum size: `theListIsNeverCutByTheWindow`), `SettingsLanguageTests` (General in the
window; `generalIsTheLastSection` → General is the last section before About), `SettingsLoginItemTests` (the row under
the language, `pageHeight` instead of `wanted`), `SettingsHotKeyTests.theWaysOutFitEveryLook` (first and minimum
size), `SettingsMathTests.everySectionHasNamedControls` (no height: the window has no "wanted" height),
`aMissingFontKeepsItsCard`, `SettingsSoundsTests` (`theStagesCapsuleOpensThePageAndBack` →
`theStagesCapsuleOpensTheSoundsSection`; `notchFitsInEveryLanguage` → `theStagesCapsuleKeepsItsWordsInEveryLanguage`,
its room in `notchFitsTheFirstSize`), `SettingsTransferTests.aLongFileLeavesTheTitleAndTheButtonsInSight` (the card in
a 660 × 460 window: "Apply" under the title strip), `SettingsFootTests.theEditorTilesStayInOneRow` kept.

Nothing is loosened: a test was only deleted together with the surface it measured, and only with its twin.

## Phases

| Phase | What | Estimate |
|---|---|---|
| 1 · Window in the app (**done**, except the live check) | Controller in `AppController`; gear, ⌘, and the menus open it; activation on open (`activate`) and the keyboard's way back on close (`focusPanel`: the panel key again with its focused pane first; `otherWindowOnScreen`; `deactivate`); level; frame and section in defaults; Spaces and full screen; Export/Import panels as sheets on the window; settings no longer show the panel; app tests (open, close, ⌘, focus, the panel's hiding unchanged; gear → settings → ⌘W → typing reaches the shell; menu → settings → close → the app that was in front is active again). **Live check under the screen lock** on the built-in display and the HP: ⌘-Tab away and "Open Login Items" leave the window under the app now in front; a buried window comes back by the gear, ⌘, and the menu; a declined activation still brings the window forward; the window opens on the screen in use, never with its title strip off screen | 1.5–2 days |
| 2 · Sections (**done**) | Panel, Shortcuts, Sounds, Smart links, Claude accounts, General laid out for the pane; the surface and its 688 tests retired with their twins; pictures | 1.5–2 days |
| 3 · Moves (**done**) | Accounts rules editor into Claude accounts; "Rules ›" opens it; the About surface into the About section, notices and menus to their sections, `NotchStage` without `apple.logo` | 1 day |
| 4 · Polish (l10n-scan **done**; full `swift test` run, with the five red tests under "Known limits"; review round 2 **done**; the rest open) | Live glass (the real blur, not visible in off-screen pictures), VoiceOver pass, Increase Contrast and Reduce Transparency pictures, bundle and smoke | 0.5–1 day |

About 4.5–6 days of agent work, plus the owner's review rounds.

## Code and demo

Code (`Sources/SettingsKit/Window/`): `SettingsWindowSection` (the sidebar's sections), `SettingsWindowView` (the
AppKit host: keys, reading order, VoiceOver, the title strip; `SettingsControlHost`, which the control family finds),
`SettingsWindowRoot` (sidebar card with its foot `SidebarActions`, pane, the foot's card, wash), `WideSections`
(Appearance and Notch), `WidePanelSection`, `WideShortcutsSection`, `WideGeneralSection`, `WideSmartSection`,
`WideAccountsSection`, `SettingsWindowController` (the window and its Esc, its place on the screen in use, level, the
keyboard's way back on close, memory). The app's side: `Sources/TerminalPreview/SettingsWindowLink.swift`.

- `settings-demo` (window only): `ctl settings show | hide | section NAME|N | …` (the list at the top of
  `Sources/settings-demo/main.swift`), `ctl settings window offshow | hide | section NAME|N | size W H | snap PATH | ax | state`;
  `offshow` far off every display, never activating the app.
- `settings-demo --window-pictures DIR [NAME…]`: the final pictures, off screen at 2x, each on a made-up desktop with
  the window's corners and shadow, then quits. With the app's four characters (Yarasa, Tekir, Alev, Zembil), the app's
  twelve shortcuts in the language, made-up accounts in memory (Work, Personal, Spare) and the language kept in memory.
  It draws every section in each of the 20 languages, dark and light (`<code>-<dark|light>-<n>-<section>`, the app's
  codes such as `pt-BR` and `zh-Hans`), plus Appearance and Panel in English at the minimum size; name some to draw only
  those. `-AppleLanguages` has no effect here: each picture's language comes from its name.

Final pictures (`<scratch>/settings-window/final/`, 38): every section in en dark, en
light and tr dark (`en-dark-1-appearance` … `tr-dark-9-about`); Appearance, Panel and Claude accounts in de, ru and ja
dark; Appearance and Panel at the minimum 660 × 460 (`en-dark-minimum-1-appearance`, `…-2-panel`).

## Known limits

- Off-screen pictures show the house wash, not the blur of what lies behind the window; the traffic lights are drawn
  as in an inactive window. Smart links' pictures show no editors: drawn off screen, the editor tiles' glass
  (`EditorTile`'s `.glassEffect`) leaves the page above them undrawn, whatever the tiles show (measured in review
  round 2 with four made-up editors and symbols: without the tiles' glass the page draws whole; a glass container
  around them or the glass as a background does not help). The app shows the Mac's editors.
- The segmented lenses and the switches show a thin vertical tick at the ends of their well and of the lens in the
  pictures, where a capsule meets its frame. It is not the lens's glass (the picture without the drop's glass keeps
  it); not yet traced, on the live list.
- General has room to spare under its two columns (it will take the update channel); review round 2 gave "Open at
  login" its line. "Open Login Items…" stays the waiting state's button (its tests pin that): shown always it would
  offer a step with nothing to approve.
- An agent app has no main menu. The window has no text field (`ValueField` is a digit entry of its own, with no
  selection or clipboard), so the editing keys have nothing to act on; ⌘W, ⌘M, ⌘, and ⌘1–9 are the view's own
  (`performKeyEquivalent`). The panel's own ⌘W and ⌘, (`AppController.handleShortcut`) still read
  `charactersIgnoringModifiers` and miss on a Cyrillic layout, as before this branch.
- **Five red tests in the full run, the same on the base.** PanelToggleTests `theKeyboardGoesBackWhereItWas`
  (442, 448) and `aHeldEscapeDoesNotTypeIntoTheTerminal` (472, 475), PanelKeyboardTests
  `aStaleEscapeDoesNotKeepTheNextCloseWaiting` (102, 103, 112), BothPanelsTests `zembilsPanelThenTheAccountsItem`
  (100) and `theAccountsPanelThenZembilsItem` (125). Run three times alone on the base 21568e1 (before this branch,
  in its own worktree) on 2026-12-19: all five red each time at the same lines, while the display was asleep
  (`CGDisplayIsAsleep` = 1), which fits a close animation that never ends; this branch does not touch the panels'
  close path. A run with the display awake is still owed.
- The foot's card is not pictured (no file is read off screen); its place is the pane's lower edge.
- The window has not been shown on a real screen with a real pointer (rules of the runs): the live checks below.

## Live checks for the owner

Only a real screen, pointer and keyboard can confirm these (tests use fakes and windows that are never shown):

1. The gear opens the window in front, key, on the screen in use (laptop and HP); the panel stays as it was (neither
   shown nor hidden by the window).
2. ⌘, in the panel opens it with the ring on the sidebar; ⌘, in the window brings it forward, never closes it.
3. ⌘-Tab to another app: the window goes under that app; the gear, ⌘, or the menu's "Settings…" bring it back.
4. General → "Open Login Items…": System Settings comes over the window, and back.
5. Esc and ⌘W close; after closing from the gear, typing goes to the shell in the panel; opened from the menu with the
   panel hidden, the app that was in front is active again.
6. With the panel out and the window open, clicking the panel and the window in turn; no Dock icon, no ⌘-Tab entry.
7. Spaces and full screen: opening over an app in full screen and on another Space.
8. Export and Import open as sheets on the window; the foot's card (changes, Apply, Undo) at the pane's lower edge.
9. The accounts panel's "Rules ›" closes the panel and opens Claude accounts; a rule changed there is what the
   accounts panel's forecast says.
10. The update notice and "About Zembil" open About; Restart and Release Notes work there.
11. The glass: the real blur behind the window, in light and dark; switching macOS light/dark while the window is open;
    browsing themes in Appearance does not flip the window, only its accent changes.
12. VoiceOver: "Sections" with nine choices, each section's controls named; Increase Contrast and Reduce Transparency.
13. Resizing between 660 × 460 and 1180 wide: columns change at 520 pt of column without jumps; the frame and the last
    chosen section come back after quitting and starting again.
14. On a Russian layout: ⌘W closes the window, ⌘, brings it forward, ⌘M minimises; a minimised window comes back from
    the Dock by the gear in place.
15. With another app in front, the window's ✕ (it lies under that app): typing stays in that app, the panel does not
    take it.
16. About: the wheel and the trackpad scroll one page; "Thanks" opens the list and the page grows, no box scrolls
    inside it; the light behind the basket has no edge.
17. The segmented controls and the switches on screen: is the thin tick at their ends there too (see "Known limits")?
18. Light appearance: the sidebar, the capsules, the chosen font and the off switches stand apart from the wash.
19. Claude accounts with the switch on (feat/acct-settings): the account cards right under the switch, two columns at the
    first size and one at the narrowest; dark and light follow macOS while the window is open; the cards look at home
    beside auto-switch's card. The agents dashboard's Claude Code tab has no accounts.
20. Tab from the switch through the cards (In auto-switch, Switch / Sign in again), Save, Sign in, Change order…, then
    "Show in menu bar"; Shift-Tab back; with a card's control focused, Esc and ⌘W close and ⌘1 goes to Appearance.
    Space on a card's "Switch": once that account is the active one, the ring moves on to the next card's switch, and Tab
    goes on from there; while a sign-in runs, Tab from the dimmed "Sign in another account" still moves.
21. "Sign in another account" in the window: a new tab in the panel with the sign-in, the panel in front and typing, the
    window still open; after signing in, the new card shows. "Save current login" works in place.
22. "Change order…" opens the accounts panel (under the menu bar item when it shows); a second click closes it; the order
    dragged there is the cards' order in the window. The accounts menu's "Show accounts…" and the island's word about a
    switch open this section.

## Review round 1 (2026-12-19)

An outside review of this design and prototype; all nine findings were checked and taken: Sounds held to no scrolling
at the first size in 20 + pseudo (proved now, not deferred) and pseudo kept in every twin; Esc through the window;
the level drop's reorder, the declined activation and the way back for a buried window; the keyboard's way back on
close decided on the next turn and given to a visible panel; placement on the screen in use, inside the visible frame;
reading order column by column; Appearance's lower half (tracks, preview height and width, a 20 pt × 1.80 budget);
"More themes" in one place; the foot moved to the sidebar. Open for the owner: Zembil as a regular app (Dock icon,
⌘-Tab) while the window is open.

## Review round 2 (2026-12-19)

Sixteen findings, each checked against the code. Taken:

- **Twins at full strength.** Appearance and Notch stand in the column at three widths in 20 languages and the pseudo
  one, Smart links and Claude accounts too; the accounts' note "A line counts only for …" is checked present and inside
  the column (`tellsWhere`); the five AccountViewKit tests deleted with the rules page are in "Retired", each with its
  twin or "behaviour gone"; `theRulesTakeTheKeyboard` is new.
- **The way back on close only while Zembil is active** (`handBack`); **the declined activation** is checked 250 ms on,
  not at once (`afterActivation`); **a miniaturised window is open** and comes back in place.
- **⌘W, ⌘, (and the new ⌘M) on every layout**: the typed character first, the key's place only on a layout without
  Latin letters (key codes alone would break Dvorak).
- **The doors through the app's own code** (`SettingsDoorOpening`, `theAppsDoorsLandOnTheirSections`); the accounts
  panel's and the dashboard's wiring moved into `wireAccountsPanel` / `wireAccountsSection` for it (the latter gone with
  the dashboard's accounts in feat/acct-settings; the cards' doors are `wireAccountCards`); `island` is
  optional where a notice is cleared, so a door works before launch.
- **About in the pane**: no scroll view of its own, the list grows the page, `pageChanged` on the run loop's next turn
  (as a `Task` it never ran under a test), the light faded at its edges; the pictures draw it still, with all four
  characters.
- **Light appearance** contrast (sidebar, capsules, chosen font, off switches); **dead code** gone (the foot's row and
  `showsRow`, `SettingsContext.showAbout`, `TransferState.about`, `ThemeGallery.largestSurface`, `SoundsPage.back`
  and `BackCapsule`); **polish**: "Default Sounds" on the events' line, Motion with a full track, "Open at login"
  with its line.
- **The accounts' comments**: `AccountMenu.showRules` says what the panel holds now. "Rules and order…" still opens
  the accounts panel: the order is changed there (the window has no order), and renaming it would cost a new string in
  20 languages.

Not taken, with the reason: Smart links pictures with made-up editors (the tiles' glass blanks the page off screen,
"Known limits"); "Open Login Items…" shown always (the waiting state's button, its tests pin it); a hidden Edit menu
(no text field in the window; ⌘M added instead). Left open: the lens tick (not traced), the panel's own ⌘W/⌘, on
Cyrillic (before this branch), the five red tests with the display awake.
