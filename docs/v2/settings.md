# v2 · settings lane

The floating glass settings: `SettingsKit` (model, control family, four sections), one addition to `HotKeyKit`, and `settings-demo`. Measured 2026-12-17 on macOS 27.3, Xcode 27.0, on the built-in display (2x, 120 Hz) and the HP (1x, 60 Hz). Captures and logs: `<scratch>/v2/settings/` (not in git).

## What exists

- **Control family**, used everywhere, no system control in sight: `GlassSlider` (track thickens under the pointer, thumb swells into a lens that shows the track magnified, value bubble that trails, ticks with a soft pull, rubber band, haptics, wheel, arrows, ⇧ arrows, Home/End, double click or ⌫ for the default), `LensSegments`, `GlassToggle`, `ValueField` (click the number and type), `ChoiceSurface` with `GlidingRing` (cards), `FontCarousel`, `KeyCap`, `GlassButton`, `GlassPopUp` (a glass button with a list of our own that hangs from it; the language, see "Dil seçici").
- **Görünüm**: 12 themes as miniature terminals, a ring of font cards, size and line height.
- **Panel**: a miniature of the real screen; its edges and corners resize the panel and the rest of it carries it, as on the real one. Üst, Orta and Tam bring it back; none is chosen while it is free. The sliders change the arrangement or the free panel, whichever is out. Sliders in step, corner radius, Cam/Bulanık/Opak on a small scene, opacity, text contrast. An opaque panel has no opacity row.
- **Kısayol**: the global key as a key cap that records in place (F1 by default since 2026-12-18; while another app holds it too the row says so and offers "F2 yap" and "Kısayolu Değiştir…", only the latter when F2 is held elsewhere as well, docs/v2/hotkey.md), and the app's shortcuts as key caps.
- **Çentik**: a notch stage for each state, the mascots, energy, switches and durations.
- The accent is the terminal theme's own blue (`ansi[4]`), so it changes with the theme.

`PointerSurface` is the one input layer: first click of a panel that is not key, drag, wheel, double click, hover, its own keyboard focus with Tab order, and VoiceOver (role, label, value, choices, increment and decrement; in an open list the highlighted choice is the selected child and VoiceOver's focus, see "Dil seçici").

## Public API

```swift
SettingsModel            // the contract's values, plus sizes[position], size, theme, setSilently { }, onChange
SettingsChange           // .setting, .isDragging: true while a control is held; one final change with false follows
ThemeCatalog, TerminalPalette, Contrast.text(_:backdrop:opacity:)
SettingsContext          // every field has a default
SettingsWindowView(model:context:)       // the settings window's content (docs/v2/settingswindow.md)
    section, show(_:), onSectionChange, onClose, wantsEveryKey, focusSidebar()
    reduceMotionOverride, increaseContrastOverride, hoverForTesting, describeForTesting
SettingsWindowController(view:memory:)   // the window: its place, level, activation, the keyboard's way back on close
HotKeyCapture, HotKeyCombo.caps, HotKeyCombo.Modifiers.caps   // HotKeyKit
```

### In `ChromeView.presentSurface` (retired)

**History.** Until `feat/v2-settings-window` (2026-12-19) the settings were a surface (`SettingsView`,
`SettingsSurfaceView`) the panel's chrome presented over the terminal, 372 pt wide and up to 688 pt tall. They are a
window of their own now (`docs/v2/settingswindow.md`); `SettingsView`, `SettingsSurfaceView`, `SettingsSection`,
`SettingsPage` and the surface's 688 pt budget are gone, each fit test with its window twin. What this document says
below about the surface, its header, its foot row, its 688 and 360 pt budgets and Esc through `ChromeView` is the
history of the rows that now stand in the window's sections; the controls, the model, the transfer and the language
list are the same code. `ChromeView.presentSurface` stays as PanelKit's generic mechanism for other surfaces.

**A held Escape** (2026-12-18, the owner: holding Esc closed the language list and then, as the key repeated, the settings too). Escape closes one thing per press, the one on top at its first press; its repeats close nothing, and when that press found something of Zembil open, none of them reach the terminal either:

- `ChromeView.handleKey` takes a repeated plain Esc whole, without acting, while something Esc would close is still open there (`holdsEscape`: the pinned resource card, the position menu, the tab list, the large surface; not while a tab is being named). So the first press closes the list inside the settings (the settings hold the key through `mayDismissSurface`), the repeats reach neither the settings nor the terminal, and the next press closes the settings.
- **To the end of the press** (after the checker, 2026-12-18): a plain Esc press that finds something of the chrome open (it closes it, or the settings' own content takes it, or a tab's name field) sets `escapeSpent`, and every repeat of that press is swallowed, also after nothing is open any more, until Esc is released (the monitor now sees `.keyUp` too, `releaseKey`; the release itself goes on unchanged) or another key is pressed. Before, the repeats after the settings had closed went on to the terminal: the program got the tail of a press it never saw begin, and Claude Code takes one Esc as "interrupt" and a second as "rewind". A press that finds nothing open is the terminal's, repeats and all, as before. ⌥Esc, ⌘Esc and ⌃Esc are not held back. `PanelKitTests/EscapeRepeatTests` (the checker's case: settings open, Esc and 30 repeats, the terminal's key log stays empty; the tab name; another key; the release). If the owner prefers the old pass-through after the close, it is the one line `if escapeSpent { return true }` in `handleKey`.
- `SettingsView.keyDown` closes on Esc only when it is not a repeat, and `cancelOperation` (Esc through a control's own key handling) does nothing while the current key event is a repeat: the same for a host that sends the repeats on (`SettingsEscapeTests`).
- The smart card and its list, and SmartKit's ⌘-right-click menu, do the same on their side, to the end of the press too (`docs/v2/smartcard.md`, `docs/v2/smart.md`). The app's own shortcuts already ignore repeats (`AppController.once`).
- **The language pop-up** (pack7 integration): `GlassPopUp` takes its keys through the button's own `keyDown`, after the chrome's monitor, and an open list holds the keys (`wantsEveryKey`, so `mayDismissSurface` keeps the settings). The press closes the list; the chrome's latch swallows the repeats, so they never reach the list or the settings. The list also closes on a press only (`case 53: if !event.isARepeat { close() }`), for a host that would send them on. `SettingsEscapeTests.aHeldEscapeThroughTheChromeClosesOnlyTheList` routes Esc and 30 repeats through `ChromeView.handleKey` as the app does (what it leaves goes to the list's button and up its responder chain, the release to `releaseKey`): the list closes, the settings stay, the terminal gets nothing; the next press closes the settings and its repeats do not reach the terminal either. `theListClosesOnAPressOnly` is the list's own side.
- **The accounts panel** (pack7 integration): `HangingPanel` is its own window, which the chrome's monitor does not see. Its `keyDown` acts on an Esc press only, and its `cancelOperation` does nothing while the event being handled is a repeat (`handledEvent`, `NSApp.currentEvent` in the app). So a held Esc acts once; a new press acts again (`MenuBarPanelTests.aHeldEscapeActsOnce`; before feat/v2-sw-sections-b, on the panel's rules page, it went back to the accounts once and the panel stayed). Not done: when a press closes the panel and the keyboard returns to the terminal's window, the rest of that press's repeats can reach the program there (the chrome's latch was not set by that press). A latch on the panel's side would need a key monitor of its own until the release.

`mascotStageView` gets 37:39 from the top edge of the screen at rest (the notch covers the upper 32/39), and a larger box in an open card.

## Numbers

| What | Value | How |
|---|---|---|
| Idle CPU with the surface open | 0 ms in 8 s for Görünüm, Panel, Kısayol; 30 ms in 8 s for Çentik with four living mascots | process CPU time, debug build, `ChromeView` scratch app |
| Opacity slider, 1.5 s drag | 252 frames, 2 late, worst 17.5 ms | `watch` / `unwatch`, release build, 120 Hz |
| Resizing on the miniature | 254 frames, 0 late | same |
| Font size slider | 248 frames, 5 late, worst 17.4 ms | same |
| Three section changes | 188 frames, 3 late, worst 25 ms | same; building a section costs one or two frames |
| Memory | 43 MB before, 59–75 MB open, 60 MB after closing | `footprint`, release, scratch app |

Late: the main thread came more than 1.6 periods after the last frame. WindowServer was not measured: other lanes were running.

Two things were learned on the way:

- A gradient stroke, an inner shadow or a `Canvas` that changes with every frame is a picture SwiftUI draws again, and the main thread then waits for the window server. The slider had 37 late frames out of 83 at 60 Hz. Moving parts are now plain layers (`Rim(isMoving:)`, `LensBand`).
- `@Observable` announces a change before the value is stored. If an older change is still waiting, SwiftUI updates right there, reads the old value and keeps it. `SettingsModel` therefore announces a second time after storing. Any other `@Observable` model that is written from AppKit events needs the same.

### Desktop underlay for the contrast figure

The figure is `Contrast.text`: foreground on (theme background at the chosen opacity over the material at its worst). sRGB grey of the material:

| Theme | Over | Glass | Blur (`underWindowBackground`) |
|---|---|---|---|
| dark | white | 121 (M0, key panel); 114 here, not key | 81 (M0); 80 here |
| light | black | 133 here, not key; 126 used | 198 |

The dark values reproduce every figure of the M0 table within 0.12. The light glass value is moved by the 7 steps that separate a key panel from another in the dark case; that shift is an assumption. `SettingsContext.contrast` replaces the model with a live figure.

## Known problems

- The first visit to Panel raised the footprint to 338 MB for a moment; a second later and on later visits it was 66–75 MB. Not looked into.
- The glass of the thumb samples what lies under the surface, but the magnified track in the lens is drawn, not refracted by the system: glass inside a container cannot see its siblings.
- `SettingsContext.defaultShortcuts` lists ⌘D, ⇧⌘D, ⌘] and ⌘, . The app has to have them, or pass its own list.
- Not tried: VoiceOver itself (the tree was read with `ax`), haptics, a real pointer and trackpad (all events were made by hand), Reduce Transparency, a screen at another scale than 1x and 2x.

## Demo

`swift run settings-demo`, then `ctl settings show`; the commands are at the top of `Sources/settings-demo/main.swift`. Nothing registers a key or takes the keyboard. `ctl settings ax` lists what VoiceOver can reach.

## Ayar dosyası (dışa aktar, içe aktar)

Branch `feat/v2-transfer`. Every setting goes into one JSON file and comes back on another Mac. Files: `SettingsKit/Transfer/` (`SettingsTransfer.swift` format and table, `TransferState.swift` what the foot does, `TransferFoot.swift` the foot, `TransferText.swift` cleaning text from the file), `TerminalPreview/FilePanels.swift` (save and open panels over the quake panel), tests in `SettingsKitTests/SettingsTransferTests.swift`. Captures: `<scratch>/v2/transfer/` and, after the checker's fixes, `…/v2/transfer-fix/` (`before-*` and `after-*`; not in git).

### The file

```json
{
  "format": "zembil-settings",
  "formatVersion": 1,
  "app": "Zembil",
  "appVersion": "0.2",
  "settings": {
    "theme": "wombat",
    "fontFamily": "Fira Code",
    "fontSize": 14,
    …
    "sizes": {
      "ust": { "width": 100, "height": 40 },
      "orta": { "width": 72, "height": 70 },
      "tam": { "width": 100, "height": 100 },
      "free": { "width": 45, "height": 60, "place": 100, "drop": 0 }
    },
    "hotKey": { "keyCode": 122, "modifiers": [], "label": "F1" },
    "mascot": "bat",
    …
  }
}
```

- Default name `Zembil Ayarları 2026-12-18.json` (local date). Every setting, not only the changed ones; nothing about the person (no paths, tab names or machine name; a test looks for the user name and the home folder).
- One table, `SettingsTransfer.field(_:)`: for each `SettingsChange.Setting` its stable name, Turkish title, how it is read from the model, written, checked and described. The switch has no `default`, so a new setting does not compile until it has an entry, and `everySettingHasOneEntryWithAStableName` pins the names. Storing in UserDefaults (`TerminalPreview/Settings.swift`) still has its own keys, because the owner's stored values use older names (`preset`, `size.ust`, `vev`); moving it onto the table means a migration and was left out.
- Claude accounts (accounts2): after `claudeAccounts` come `accountsMenuBar` (flag), `accountsMenuBarShows` (`automatic|fiveHour|weekly|both|bars|icon`, default `automatic`; a stored or imported old default `fiveHour` without the fix/v2-accounts-menubar marks becomes `automatic` once, see accounts.md), `accountsMenuBarName` (flag, default off), `accountsFiveHourLine` and `accountsWeeklyLine` (50–99 %), `accountsStrategy` (`priority|mostRoom`), `accountsReturnToPriority` (flag), `accountsMinimumGain` (0–30 points), `accountsPauseMinutes` (0–30), `accountsStaleMinutes` (5–60); the app's defaults use the same names. The accounts, their priority order and "Use in auto-switch" stay in the accounts' own file and never travel (`theAccountsMenuBarAndRulesTravelButNotTheAccounts`). In Genel only "Show in menu bar" appears, under the accounts switch and only while it is on (`theMenuBarSwitchFitsGenelBesideTheFoot`: 688 pt without scrolling in en, tr and de with the next-launch line and eight editors, 360 pt scrolls); the display and the rules are edited in the accounts item's panel.
- Numbers are written exactly (shortest text that reads back as the same double), so a file read on the Mac that wrote it changes nothing. `hotKey.label` is for people and is not read back; the key code is layout independent.

### Reading: strict about damage, kind about age

| In the file | What happens |
|---|---|
| not JSON, not an object, no `"format": "zembil-settings"` | refused: "Bu bir Zembil ayar dosyası değil." |
| larger than 1 MB | refused before reading: "Dosya 1 MB'tan büyük; bir Zembil ayar dosyası olamaz." |
| `formatVersion` or `settings` missing or of the wrong kind | refused: "Dosya bozuk: biçim bilgisi okunamadı." |
| a known name with the wrong kind of value (format 1) | refused: "Dosya bozuk: punto okunamadı." |
| the same in a newer format | skipped and counted; "Dosya Zembil'in daha yeni bir sürümünden; tanınan ayarlar okundu." |
| unknown names | ignored and counted: "Tanınmayan 2 ayar atlandı." |
| missing names, sizes for only one position, no `free` (files before 1.0.2, or never moved by hand) | stay as they are |
| numbers out of range | held within `SettingsLimits` |
| unknown theme, font not installed here, unknown character, unknown choice | current value stays, one sentence says so; font names match without regard to case, old theme ids (`tabby`) follow `ThemeCatalog.find` |
| a key that cannot stand alone, or a key code out of range | current key stays, one sentence; a bare modifier or Escape says "Dosyadaki kısayol geçersiz; kısayol aynı kaldı." (no "#56") |
| without a list of fonts or characters (`TransferCatalog` empty) | a name with control characters or longer than 100 is no font or character: it stays, as "not installed" |

**Text from the file** goes through `TransferText.clean` before it is shown, the twin of `StatusText.sanitize` (SettingsKit does not depend on NotchKit): control and format characters go (U+202E and the other direction marks, so "txt.exe" cannot show as "exe.txt" and a sentence cannot turn around), line breaks and runs of space become one space, a character keeps at most 12 scalars, and a value longer than 32 characters keeps its start and end around "…" (the file's name: 60). Every note, every "old → new" value and the file's name pass through it. A 10,000-letter theme id is one line: "“xxxxxxxxxxxxxxxx…xxxxxxxxxxxxxxx” teması bu sürümde yok; tema aynı kaldı."

### The way through

At the foot of every section a quiet row: **Dışa aktar**, **İçe aktar** and, when `SettingsContext.showAbout` is set, **Hakkında** (the about page is `feat/v2-about`'s; this lane only calls the closure). A file can also be dropped anywhere on the surface: the edge lights in the accent and the row says "Ayar dosyasını bırak". *(Since feat/v2-settings-window the row is gone: Export, Import and Tour stand at the foot of the window's sidebar, About is a section, and `TransferFoot` is only the card; `showAbout` and `TransferState.about` were removed in its review round 2. docs/v2/settingswindow.md.)*

Reading a file changes nothing. A card grows above the row: the file's name, up to five lines such as "Tema  Wombat → Nord" (four and "ve 7 ayar daha" when there are more), the sentences about what stays (two lines each at most), and **Vazgeç** / **Uygula**. The card never covers the header and a 40 pt strip of the section: its middle part is at most `FootMetrics.scrollRoom` tall (300 pt, less in a small panel) and scrolls beyond that, fading out at its lower edge, while the name and the buttons stay in sight. Closing the settings lets a file waiting for **Uygula** go, as **Vazgeç** does. Of the three sizes only the changed ones are named. A file that changes nothing says "Bu dosya hiçbir ayarı değiştirmiyor.". **Uygula** writes everything at once through the model's own setters, in one SwiftUI transaction: the app hears each setting once (`settingChanged`), applies it with its usual transitions (the panel glides to a new position, the theme changes live) and stores it. Only what the file changes is written: a value moved after the file was read stays, each of the three sizes on its own. The global key is first offered to `SettingsContext.registerHotKey`; if the system does not give it, the old key stays and the card says "F5 bu Mac'te alınamadı; kısayol F1 kaldı.". Afterwards "N ayar uygulandı." with **Geri al** for 20 s; N counts what the model holds differently now (a setting moved to the file's value by hand meanwhile is not counted). **Geri al** puts back only what the file changed and only where the value is still what the file wrote: a setting moved by hand after **Uygula** stays (with nothing left to take back it says "Hiçbir ayar değişmedi."). Undo takes the old key back the same way. **Dışa aktar** while **Geri al** stands is a backup: the card stays, with its time, and gains a line "Ayarlar kaydedildi." (or "Dosya yazılamadı."). Messages go after 6 s, by one wait, not a timer.

### Save and open panels (`FilePanels`)

**Now** (`feat/v2-sw-wire`): the settings are a normal window that the app activated when it opened, so the save and
open panels are **sheets on the settings window** (`beginSheetModal(for:)`): they take the keyboard as any sheet does,
stay on the window's Space and move with it, and nothing is activated or deactivated for them; the quake panel is not
touched. One file panel at a time; a second press brings it forward. What follows describes the panel-era version and
its manual checks, kept for the record.

The quake panel is a non-activating panel at `.floating` (`.statusBar` while it moves) and Zembil is not the active app, so a file panel opened the usual way would come up under it, without the keyboard. `FilePanels` therefore:

1. sets the file panel's level to `.statusBar + 1`, adds `.moveToActiveSpace` and `.fullScreenAuxiliary`, and gives it the theme's appearance;
2. activates Zembil (`NSApp.activate()`) only if it was not active: the person has just pressed one of our buttons;
3. after the panel closes, writes or reads the file, then `NSApp.deactivate()` so that activation goes back to the app that had it, waits for `didResignActive` (at most 0.5 s) and calls `BodyPanelController.show(makeKey: true)`, which makes the non-activating panel key again without activating the app. The settings stay open and keep their control focus.

Nothing here hides the quake panel: `hidesOnDeactivate` is false, the surface's outside-click monitor only looks at our own window, and Esc in the file panel belongs to the file panel. One file panel at a time; a second press brings it forward.

**Not tried on screen** (it would have opened a panel on the owner's screen). Please try:

1. Panel open, settings open, click **Dışa aktar**. The save panel should appear above the terminal panel, with the name field selected and typing going into it. Save. The panel should still be open, the card "Ayarlar kaydedildi." should show, and typing should go to the settings (Tab moves between controls) and, after closing the settings, to the terminal, without clicking.
2. The app you were in before (e.g. Safari) should be the active app again afterwards: its menu bar is back, and after hiding the panel with its key (F1 by default), typing goes there.
3. The same with **Vazgeç** in the save panel, and with **İçe aktar** (choose the file you saved: "Bu dosya hiçbir ayarı değiştirmiyor.").
4. The same over a full-screen app and on the second display.
5. Drag a `.json` from Finder onto the settings: the edge lights, dropping shows the card.

If the save panel opens under the terminal panel or without the keyboard, the change is in `FilePanels.run` alone.

### Public API (additions)

```swift
SettingsContext.appVersion, chooseExportFile, chooseImportFile   // all with defaults; nil panels = the plain system ones (showAbout: removed with the foot's row)
SettingsView.exportSettings(to:) -> Bool, importSettings(from:), applyImport(), cancelImport(), undoImport(), transferSummary
SettingsTransfer.export(_:appVersion:), read(_:into:catalog:), suggestedName(on:), Failure.message
SettingsImport (changes, remarks, before, after), SettingsSnapshot, TransferCatalog, TransferValue
```

ctl, agent runs only: `ctl <target> exportsettings PATH | importsettings PATH | importapply | importcancel | importundo | transfer` (the app; `importsettings` only fills the foot, it does not show the panel) and `export | import | apply | cancel | undo | transfer` in settings-demo, which now takes `--ctl-target NAME`. settings-demo also has `offshow` (the window at −30000, on no display) and `snap PATH` (the window's content drawn into a PNG with `cacheDisplay`): pictures without the window server, so on a locked Mac too. They show layout and text, not the glass.

### Numbers and limits

- 35 tests in `SettingsTransferTests`: round trip of every setting (and the app hears each once), the same file changes nothing, each kind of damage, unknown and missing names, ranges, unknown theme, font, character and choice, partial sizes, newer format, refused key, undo, cancel, a value moved after reading, export errors; after the checker: cleaning rules, 10,000-letter values, U+202E in values and in the file's name, names no font can have, a bare modifier, the card held in a 400 pt surface (Uygula under the header; without the cap the foot was 471 pt there, with it 301), undo that leaves what was moved by hand, a size moved before Uygula, the count, export keeping Geri al, closing the surface. Every test file goes into one folder per test, removed afterwards (`$TMPDIR` stays clean).
- Seen in the app (agent run, `--no-hotkey`) in dark and light themes: the card grows the glass when there is room and the section scrolls under it when there is not; after "Uygula" the glass shrinks to fit (`wanted 649` = glass 649).
- Not tried: the save and open panels themselves (see above), a real drag from Finder (SwiftUI `onDrop`; no synthetic drag), VoiceOver itself (the tree lists the three buttons and Uygula/Vazgeç), Reduce Motion on screen (the transitions turn into fades in code).

Not in settings files (feat/v2-updater): the update choices ("Download and install automatically", the daily check, the last check). They are Sparkle's own user defaults (`SUAutomaticallyUpdate`, `SUEnableAutomaticChecks`, `SULastCheckTime`), this Mac's state; a file from another Mac does not turn automatic installs off here. They are shown in About, not in General (`docs/v2/updates.md`).

## ⌘-click on a folder (feat/v2-folder-finder)

One more smart setting, 2026-12-18: `SettingsModel.smartFolderAction` (`SmartFolderAction`: `finder`, the default, or `card`), `SettingsChange.Setting.smartFolderAction`, stored in the app's defaults and carried in settings files under the stable name `smartFolderAction` (`"finder"` / `"card"`; an unknown value is kept and reported like any choice; `SettingsTransferTests.theFolderActionTravels`). In Genel it is the line "⌘-click on a folder" ("Klasöre ⌘-tık"; Opens in Finder / Shows the preview card) right under "Hints on hover", both only while "Smart paths and links" is on. What it does, and the room it takes in all 20 languages at 688 and 360 pt: `docs/v2/smart.md`, "In Zembil (pack6)". `GlassToggle` gained `help`, read by VoiceOver when the detail under the title is hidden (the smart switch hides its detail while it is on).

## The agents dashboard's tab (feat/v2-agent-tabs)

Not on the surface, 2026-12-18: `SettingsModel.agentsTab` (`SettingsAgentsTab`: `summary`, the default, `claude`, `codex`, `opencode`, `gemini`, `cursor`, the stable names of AgentPanelKit's `DashboardTab`), `SettingsChange.Setting.agentsTab`, the last setting in the list. The agents dashboard sets it when somebody chooses a tab and opens on it; it is stored in the app's defaults under `agentsTab` and carried in settings files under the same name ("Agents tab" / "Ajanlar sekmesi" in a file's preview, in all 20 languages; an agent this version does not know is kept and reported like any choice; `SettingsTransferTests.theAgentsTabTravels`). It has no row in the settings surface.
## Sounds (feat/v2-sounds)

The island's sounds, 2026-12-18: nine settings appended at the end of `SettingsChange.Setting` (`sounds`, `soundVolume`, `soundsWhenLooking`, and one `EventSound` per event, `soundNeedsYou` … `soundAccountSwitched`), stored and carried in settings files under the same names (`{"on": …, "sound": …}` per event). They live on a **page** of the Notch section, opened from a glass capsule "🔊 Sounds On ›" on the stage's lower right (`SoundsCapsule`; the pointer's, the keyboard's and VoiceOver's way since pack9); the header keeps its five sections (a sixth would shrink English below the 0.95 `SettingsSegmentTests` asks). The lane's 40 pt row under the stage's states took Notch to 744 pt of 688 with a mascot; the pack9 integration gave its job to the capsule and brought the mascot's caption 6 pt closer: 686 of 688 in all 20 languages, nothing scrolls (`SettingsSoundsTests.notchFitsInEveryLanguage`, docs/v2/sounds.md). `SettingsView.page` / `SettingsPage` is that mechanism: a page belongs to a section, the header's label or "‹ Notch" goes back, leaving the window forgets it. Glass additions: `GlassToggle(showsTitle: false)` (the switch alone in a row that writes its own words), `GlassPopUp(buttonHeight:listWidth:)` (a 28 pt chip whose list is wider and hangs from its right edge, `PopUpPlacement.make(…, width:)`), `PopUpItem.groupTitle` (a caption above a group of rows). Everything else: `docs/v2/sounds.md`.

## Languages (feat/v2-i18n-settings)

Branch `feat/v2-i18n-settings`, 2026-12-18, after the rules in `i18n.md`. SettingsKit speaks English as its source and carries its own catalog: `Sources/SettingsKit/SettingsKitStrings.swift` (132 strings, each with a translator's comment) and `Sources/SettingsKit/Resources/Localizable.xcstrings` (`en`, `tr`; plurals for columns, rows, failed tests, applied and skipped settings). `l10n-scan.py --module SettingsKit`: 221 literals before, 0 after; theme names, font names, `claude`, `pnpm test`, `git diff` and the type specimen `Aa` stay as they are, between `l10n-scan: off/on`.

- **English words.** Sections Appearance, Panel, Shortcuts, Notch (General is LocaleKit's); menu-like commands in title case (New Tab, Move Between Panes), labels and captions in sentence case. The Turkish is the text that was there, word for word, except where a sentence was built from parts.
- **Numbers.** `Readout` formats through Foundation with the shown language's locale: "1.40" / "1,40", "80%" / "%80", "5 sec" / "5 sn", "6.9:1" / "6,9 : 1". A typed value takes either mark and shows the language's own (`NumberEntry.mark`). The notch preview's examples use `LocaleFormat` (percent, duration) and the time as the region writes it.
- **Sentences from parts** became one string with arguments: the grid ("120 columns × 40 rows", two plurals in one pattern), VoiceOver values, the notes about a settings file ("“x” isn’t a choice for Tab title …"; Turkish puts the name first with `%2$@`). A setting's name inside "The file is damaged: couldn’t read …" is lower-cased in the shown locale, except in German, whose nouns keep their capital. The file's names (`TransferField.title`) are worked out each time, not kept in the table.
- **Room.** Labels in front of sliders and rows share one column as wide as the longest of them (`RowLabel`, 80–116 pt, then smaller type); the value box is as wide as the longest value (`ValueField.width`, at least 62 pt); switches, shortcut names and the line under the big key take a second line instead of an ellipsis; the caption's note on the right gets smaller rather than wrapping; the preview's column of setting names follows the names (124–150 pt). `SegmentFit` counts a label as at least 24 pt, so a two-character label keeps a usable lens beside long ones. The header in English: every label whole at ≥ 95 % (`theHeaderInEnglish`).
- **Tests in a language.** `SettingsKitStrings.$language` (a task-local) points the module at one `.lproj` and its locale; the tests' `.turkish` and `.english` traits use it, so tests that assert Turkish words run in Turkish and the test runner's own language (English: a bare executable) does not matter. Since the pack6 integration the traits bind LocaleKit's `LanguageScope` instead, which SettingsKit's words follow when `$language` is not bound: LocaleKit's words (General, Language), PanelKit's presets and HotKeyKit's key names are then in the same language (docs/v2/i18n.md, "Tests in a language").
- **Pseudo language.** `SettingsStringsTests.everyControlHasRoom` lays out every section in English, Turkish and a pseudo language made from the compiled English with 40 % more letters (no spaces added, like a long compound word): every control inside the surface, the four foot buttons in one row. With `ZEMBIL_SETTINGS_PICTURES=<folder>` the same run writes each surface as a PNG, drawn off screen into a bitmap without a window.

## Dil seçici (feat/v2-langpicker)

Branch `feat/v2-langpicker`, 2026-12-18, from `feat/v2-app` at 8f22659. The owner: "the language part in the settings came out a bit bad; rather than all languages as chips, something you click to open and choose from would be nicer." The 21 chips in Genel → Dil are one control now. Files: `Controls/GlassPopUp.swift` (the control, its list and the layer it is drawn in), `Sections/LanguageRow.swift` (the row and `LanguageNames`), small additions in `SettingsView.swift`, `PointerSurface.swift` and `Look.swift`; tests in `SettingsLanguageTests` and `SettingsPopUpTests`.

### What it is

- **The button**: as wide as the section, 34 pt, the chips' glass (white 8 % on dark, 55 % on light, `Rim`, `.glassEffect(.clear)`), the choice in its own name ("Deutsch") or "Sistem · Türkçe", a chevron on the right that turns over while the list is open, and the accent on its edge then. VoiceOver: a pop-up button named "Dil" whose value is the choice ("Sistem, Türkçe"), expanded while open; its press opens and closes. While the list is open the button keeps the keyboard, but VoiceOver's focus is in the list, on the highlighted row (below, "VoiceOver").
- **The list** hangs 6 pt below the button, as wide as it: "Sistem · Türkçe", a hairline, the 20 languages (own name in its own script, regular; the chosen one semibold with a check in the accent) and on the right each language's name in the language shown, quieter ("Almanca", "Englisch"; from Foundation's `Locale.localizedString(forIdentifier:)`, with a capital as a name standing alone takes, nothing when it is the same word). A highlight in the accent glides from row to row (`lensLead`), rows are 28 pt, at most 11.5 in sight (341 pt), and where there is more the rows fade at the edge and the list scrolls (wheel, keys; the highlighted row stays in sight; it opens with the chosen row in the middle).
- **Its glass**: a frost of what lies below in the surface (`NSVisualEffectView`, within the window: a glass effect inside the surface would see only the desktop, and the switches below would read through it), the theme's background at 80 % (dark) or 78 % (light) over it, the surface's sheen at the top, `Rim`, a soft shadow. Reduce Transparency: the theme's colour, solid. Increase Contrast: thicker rims and hairline, a stronger highlight, the labels' stronger colours.
- **Where it hangs** (`PopUpPlacement`): below the button when the list fits there; above when it fits there and not below; otherwise on the side with more room, scrolling there. Always 8 pt inside the surface's edges, never cut by the surface. It is drawn by `PopUpLayer`, an overlay of the whole surface above the header and the foot, so neither the page's scroll mask nor the foot cuts it. In Genel the button sits near the top, so the list opens downward and ends 8 pt above the glass's lower edge, over the switches and the foot.
- **Motion**: it unrolls from the button (97 → 100 % wide, 90 → 100 % tall, 6 pt, opacity) on the surface's spring and rolls back on closing; Reduce Motion: a fade, the chevron turns at once, the highlight jumps.

### Input

| | Closed | Open |
|---|---|---|
| Pointer | press opens | a row lights under the pointer; a click on a row chooses it; press the button, slide to a row and let go chooses too; the wheel scrolls the list |
| Space, Return | open | Return chooses the highlighted row; Space too, unless letters are being typed. Held, only the first press acts: the key's repeats neither choose, close nor open again (a held space among typed letters is a letter) |
| ↑ ↓ | open | move (they repeat); Page Up/Down a page, Home/End the ends; ← → nothing |
| Letters, digits | open on the first match, and only when a name starts with them (else nothing happens); punctuation goes on to the next responder, as from any control | find a row (below); punctuation too |
| Esc | closes the settings, as before | closes the list without a change, the settings stay |
| Tab | next control | next control; the list closes as the button loses the keyboard |
| Click outside | | closes without a change, with any button (left, right, middle): inside the surface a layer under the list takes the click (the header's tabs, ✕, the foot do nothing); in the window outside the surface (the terminal) a local event monitor of `SettingsView` closes the list and the click goes on; so does a click in another window of ours (the accounts' menu bar item or panel, the island, the creature's catcher or menu; pack7 integration, `clickedInAnotherWindow`) |

**Type to select** (`TypeSelect`): letters typed less than 1 s apart find the first row with a name that starts with them, its own name, the shown one or the English one, without regard to case, accents or width ("al" → Deutsch in Turkish through "Almanca", "ger" by "German", "ç" → 简体中文 through "Chinese", "bahasa i" → Bahasa Indonesia). A fresh letter looks after the highlighted row, so the same letter again steps on through the names that start with it. The highlight moves; nothing is chosen until Return.

**A list that is over stays over.** Choosing, Escape, Tab, a click outside or the surface closing ends the session (`PopUpSession.end`, also called by `SurfaceState.popUp` for whatever list it lets go of). From then on `choose`, `dismiss`, the highlight and the hover do nothing: with Reduce Motion the list fades out for 0.12 s and can still be clicked, and such a click (or a second click after a choice, or VoiceOver's press on one of its rows) chooses nothing. The click is taken by the fading list and does nothing else. With motion on the closing list does not take clicks at all.

**VoiceOver.** When the list opens it is announced (`created`) and VoiceOver's focus moves to the highlighted row (the chosen one): the button keeps the keyboard, but while it is expanded its `accessibilityFocusedUIElement` is that row, and a `focusedUIElementChanged` is posted for it. The arrows, Page Up/Down, Home/End, letters and the pointer move the highlight; each move posts `selectedChildrenChanged` on the list (whose selected child is the highlighted row) and `focusedUIElementChanged` on the row, for VoiceOver to read it (a radio button with the language's own name; the chosen one is on by its value; the shown name is its help). Closing posts `focusedUIElementChanged` on the button, which reads its new value. A list that is fading out posts nothing. The rows are the same `ChoiceElement`s for as long as the list is open (`PointerSurfaceView` keeps them, for every control with choices), so that a notification names an element VoiceOver knows. Every notification goes through `VoicePost`, where the tests listen.

While the list is open the button holds every key (`holdsKeys`, so `SettingsView.wantsEveryKey` is true): `ChromeView` leaves Esc and a click outside the surface to the settings, and the app's shortcuts wait. Controls under the list do not light up under the pointer (`PointerSurfaceView.hearsPointer`; tracking areas do not know what lies above them). Choosing keeps the existing behaviour: `LanguagePreference.choose`, the app's own `AppleLanguages`, the line "Zembil’in bir sonraki açılışında geçerli olur." under the button, announced by VoiceOver, no relaunch.

### API (internal unless said)

```swift
GlassPopUp(title:items:selected:select:)       // the control; PopUpItem(title, inline, trailing, voice, locale, keys, endsGroup)
PopUpSession                                    // SurfaceState.popUp while open: highlighted, scroll, placement, type(_:at:), choose(_:), dismiss()
PopUpPlacement.make(anchor:wanted:room:), PopUpMetrics, TypeSelect, PopUpLayer (drawn by SettingsRoot)
LanguageRow.items(_:), LanguageNames.shown(_:in:)
SettingsView.reduceTransparencyOverride         // public, as reduceMotionOverride and increaseContrastOverride
SettingsView.popUpSummary                       // public: "closed" or "open Dil highlighted=3 selected=0 scroll=0/266 frame=16,123 340x341"
ControlVoice.isExpanded, VoiceChoice.help, VoiceChoice.isHighlighted, PointerSurface.isAccessible, .onOtherDown, .owner
PopUpSession.isOver, end()                      // a list that is over chooses, dismisses and moves nothing
SettingsView.openList()                         // the open list's view (its owner is SurfaceState.popUp), not one fading out
SettingsView.pressPopUpForTesting()             // public, for ctl: the section's pop-up button pressed as VoiceOver does
VoicePost.post(_:_:), VoicePost.listener        // every VoiceOver notification of the controls; tests listen
```

settings-demo: `popup` logs `popUpSummary`; `clickapp X Y` sends a click through the app's event queue, where local monitors see it (`click` goes to the window and does not).

The app (pack7): `ctl <target> settingslayout` logs the shown section (`SettingsView.layoutForTesting`: the surface, what it wants, the foot and the header, every control with its frame from the top left, and "cut" for a control not whole inside the surface or across the header's or the foot's edge); `ctl <target> popup` logs `popUpSummary`; `ctl <target> popup press` presses the shown section's pop-up button as VoiceOver does (`settings 4` first for Genel), so an agent run opens and closes the language list without a click that could make the panel key (`SettingsPopUpTests.ctlPressOpensAndClosesWithoutTheKeyboard`).

### Numbers

Genel's height (`state.wanted`, header and foot included), chips → pop-up, with the tour button:

| | no line, no editor | line, 8 editors | line, 4 editors | no line, 3 editors |
|---|---|---|---|---|
| tr | 563 → 385 | 631 → 451 | 649 → 469 | 622 → 444 |
| en | 549 → 371 | 617 → 437 | 635 → 455 | 608 → 430 |
| de | 592 → 414 | 645 → 465 | 663 → 483 | 636 → 458 |

178–180 pt shorter in every case. After the pack7 integration (smart hints' line, accounts2's "Show in menu bar" while the accounts are on, the editor tiles back at 70 pt): line and four editors, accounts off/on: tr and en 489 / 529, de 503 / 543, the tallest ru 518 / 558 (uk and id one point less); every language in `SettingsFootTests.genelFitsInEveryLanguage`. At 688 pt nothing scrolls; at 360 pt Genel still scrolls (371–483 pt wanted) and at the end of the page the switches and the foot stand whole (`SettingsFootTests`, unchanged). The open list: 240–341 pt in sight at 688 pt (the glass is as tall as Genel wants, 8.5 to 11.5 rows), 229 pt at 360 pt (8 rows), always inside the surface. The checker measured 240 pt in English without the line (8.6 rows of 21; all of them would take 607 pt) and suggested letting the surface grow up to what the panel has while a list is open. Left as it is: the glass would jump by up to 100 pt each time the list opens and closes, and the owner asked for a list that scrolls when it does not fit, not for a growing surface.

### Tests

`SettingsLanguageTests` (7): System first then the twenty, the button and the list for VoiceOver (role, value, expanded, 21 radio buttons, the chosen one, the second name as help); a choice is stored, the list closes, the line comes and goes; Genel fits 688 pt with the foot in sight; Genel ≤ 538 pt in tr, en and de with the line and four editors; no name cut in any of the 20 languages (each title at full size, its second name at 85 % at least, the widest choice in the button); the second names from the system with a capital. `SettingsPopUpTests` (18 with the pictures): arrows, Return, Space, Home, End, Page Down, Esc once (list) and twice (settings), `wantsEveryKey` while open; the highlight stays in sight while it scrolls; Tab closes; held Space, Return and Enter (repeats) neither choose, close nor open again, held arrows move, a held space among letters stays a letter; a letter or digit opens the closed list only on a match ("q", "1" do not, "d" does), punctuation is given back, in the open list it is typed; type to select in Turkish (names, English names, the same letter again, accents, a pause, a space inside the letters, no match) and `TypeSelect` alone; a click outside closes without a change (a header tab, the ✕, the window beside the surface through the monitor's handler, which is there only while a list is open); a right or middle click outside closes it too; a closing list chooses nothing (Reduce Motion: Esc, then at once a click where a row was on the fading list, which the window's hit test still finds; a second click after a choice; VoiceOver's press on a row of the closing list; `choose`, `highlight`, `hover` of a session that is over); hover, click on a row, press–slide–release; controls under the list stay dark; VoiceOver follows the highlight (`created` and the focus on the chosen row when it opens, `accessibilityFocusedUIElement` of the button, the list's selected child, the same elements asked again, `selectedChildrenChanged` and the focus on ↓, the focus back on the button on Esc, nothing from the closing list); the wheel stops at both ends; the list inside the surface at 688 and 360 pt in en, tr and de, below the button, the chosen row in sight; placement up, down and on the larger side; ctl's `popup press` opens and closes the list without moving the keyboard, and says false in a section without a pop-up (pack7); and, with `ZEMBIL_SETTINGS_PICTURES=DIR`, the pictures (en, tr, de; Wombat and Gün; closed and open; 688 and 360 pt; Increase Contrast; Reduce Transparency). Events in the tests are made by hand and handed to the view the window's hit test finds; the test window is never shown.

### Pictures and what was seen

Off screen: `<scratch>/morning/lang/final/lang-*.png` (17 pictures; the frost and the system glass are not drawn that way, the theme's colour over it is). After the checker's fixes (nothing drawn changed) the 17 were drawn again into `<scratch>/morning/langfix/pics/`: pixel for pixel the same (`magick compare -metric AE`: 0 for each). On screen, once, settings-demo for four captures under the screen lock on the display without the pointer (`screen-{dark,light}-{open,closed}.png`): the frost hides the switches under the list, the rows read well in Wombat and Gün, the button's edge takes the accent and its chevron turns. In settings-demo, through the window's own event path (`click`, `key`, `type`, `clickapp`): a click opens, ↓↓ and "al" move the highlight, Return chooses ("callback language de", the line comes), a click on a header tab while open closes the list and keeps Genel, a click beside the surface through the app's queue closes it, Esc with the list closed closes the settings.

### Known limits

- VoiceOver speech itself was not tried: the tree and the notifications were read in the tests (`VoicePost`), not what VoiceOver says. Whether VoiceOver reads a row once or twice when both `selectedChildrenChanged` and `focusedUIElementChanged` come for it is to be heard with VoiceOver on.
- Holding Esc: the first press closes only the list; in the app `ChromeView.handleKey` also takes Esc's repeats, so a held Esc goes on to close the settings once the list is closed (`wantsEveryKey` is false again). That is PanelKit's handling of every surface and is left as it is here.
- A real trackpad and pointer were not used; momentum scrolling in the list follows the wheel's deltas.
- The list never opens upward in Genel today (the button is near the top); the placement is tested on its own.
- While the list is open the app's ⌘ shortcuts wait, as for a key being recorded, and the first click outside the surface only closes the list.
- `settings-demo snap` draws the open list but not Genel's rows (see i18n.md, "Known limits"); the test pictures leave out editor tiles with made-up paths, which blank the section in that drawing.

## Girişte aç (feat/v2-open-at-login)

Branch `feat/v2-open-at-login`, 2026-12-18, from `feat/v2-app` at ac74449. The owner: "add a launch-at-startup option to the
whole Zembil app; when the computer restarts it should start by itself." One switch in Genel, right under the language: **Open at
login** / **Girişte aç** (de "Bei der Anmeldung öffnen", fr "Ouvrir avec la session", ja "ログイン時に開く": macOS's own words for
the Dock's Options → Open at Login, in the settings' sentence case). Files: `Sources/LoginItemKit/` (new target, no windows, no
words), `SettingsKit/Sections/OpenAtLoginRow.swift`, `TerminalPreview/AppController+LoginItem.swift`; tests in
`LoginItemKitTests`, `SettingsKitTests/SettingsLoginItemTests`, `SettingsTransferTests.theLoginItemNeverTravels`,
`SettingsFootTests.genelFitsInEveryLanguage`, `TourKitTests/TourDirectorTests.aLaunchIsQuietUnlessItIsTheFirstOrdinaryOne`.

### What it does

The public ServiceManagement API, `SMAppService.mainApp` (macOS 13), behind a protocol: `LoginItemService` (`status`, `register`,
`unregister`, `openSystemSettings`). `SystemLoginItemService` talks to the system; `MemoryLoginItemService` keeps a status in
memory and counts calls (a test or `ctl` can make the next call fail, or a registration wait for approval).
`LoginItemPreference` (`@Observable`) is the switch's model.

| System status | Switch | Under it |
|---|---|---|
| `enabled` | on | nothing |
| `notRegistered` (turned off, or removed in System Settings → General → Login Items) | off | nothing |
| `requiresApproval` (registered, the user has to allow it) | on | "Waiting for your approval in System Settings." and the button **Open Login Items…** (`SMAppService.openSystemSettingsLoginItems()`, only on the user's click) |
| `notFound` (never registered: what a new user's Zembil reads, see below) | off | nothing until a turn fails |
| a turn the system did not follow | as the system says | one line with a warning triangle: "Couldn’t add Zembil to Login Items." / "Couldn’t remove Zembil from Login Items." |

- **Not a stored flag.** The switch shows the status as last read, and it is read again when Genel appears (`onAppear`), each
  time the settings window opens, and at the moments `LoginItemWatch` (LoginItemKit) watches for: Zembil becomes the active app;
  while the settings are open, another app comes forward (`NSWorkspace.didActivateApplicationNotification`) or the settings
  window becomes key (`NSWindow.didBecomeKeyNotification`; the watch is made again with the window when it is made). The last
  one is the way back from **Open Login Items…**. (While the settings were a surface in the non-activating panel, that window was
  the panel: a click back into it made it key without making any app active.) While the system waits for
  approval and the row is in view, the row also reads the status every 1.5 s by itself (`LoginItemPreference.followApproval`, a
  reading costs about 1 ms): the user may approve in System Settings and only look at the panel, never click it. It stops when the
  status no longer waits, when Genel goes or the settings close (SwiftUI ends the row's task when the surface leaves its window,
  measured; the surface's `isShown`, read at each turn, is a second guard). A login item removed in System Settings turns the
  switch off there.
- **Turning it** calls `register()` or `unregister()` at once, then reads the status. Errors on the way to the asked-for state
  (already registered, already gone, waiting for approval) show nothing: the status read afterwards decides. Only a status that is
  not what the user asked for shows the line; the next turn, or a reading that finds the asked-for state, takes it away. The
  system's own error goes to the log only (`login item: the system said …`).
- **Off for new users.** Nothing registers by itself, with one exception: the carry-over below, which only follows a switch the user
  turned on before.
- **Not in a settings file.** It is the Mac's state, like the language: no `SettingsModel` value, no `SettingsChange`, no
  `SettingsTransfer` entry. A file that names it (`openAtLogin`, `launchAtLogin`, `loginItem`, made by hand or by a later version)
  counts those as unknown names, and applying the rest never calls `register` or `unregister` (`theLoginItemNeverTravels`).
- VoiceOver: a check box "Open at login" whose help is the line under it, or "Zembil starts in the menu bar when you log in to this
  Mac."; the line itself is hidden from VoiceOver, so it is read once, with the switch; the button is a button. (The test runner
  cannot read SwiftUI's accessibility tree: the hosting view reports no children there, even ordered in off screen. The help is
  tested, the hiding is not.)

### A launch at login is quiet

The system opens a login item with the 'oapp' Apple event carrying `keyAEPropData = keyAELaunchedAsLogInItem` ('lgit'; AERegistry.h:
"If present in a kAEOpenApplication event, application was launched as a login item and probably shouldn't open up untitled
documents"). `LoginLaunch.current()` reads `NSAppleEventManager.shared().currentAppleEvent` at the top of
`applicationDidFinishLaunching`, where that event is the one being handled; Finder, `open`, Spotlight, the Dock and guncelle.sh send
no such property. A login launch sets up everything as usual (menu bar item, island, global key, the first tab's shell) and shows
nothing: the tour's first-launch welcome, the only thing a launch ever brought on screen, waits for the user's own first opening of
the panel (`TourDirector.launch(atLogin:)`). Should the mark ever be missing on some macOS, the ordinary launch is quiet too once
the welcome has been given, which it was at the launch where the user found the switch (`aLaunchIsQuietUnlessItIsTheFirstOrdinaryOne`).
Not seen for real: no login item may be added to this Mac, so a real login was not tried.

### Which item the system keeps, and guncelle.sh

`SMAppService.mainApp` registers the calling app's main bundle with Background Task Management. The record (as `sfltool dumpbtm`
lists such items) is an item of type app whose identifier is the bundle identifier, with the app's URL and the signing team; at
login the system opens that app. guncelle.sh removes `build/Zembil.app` and moves `build/yeni/Zembil.app` to the same path, with the
same bundle identifier (`works.halil.zembil` since 1.0.0; `works.halil.terminal.preview` before) and the same Apple Development
signature (bundle.sh), so the record still names the same app at the same place and the login item keeps working after an update.
Two consequences:

- Turn the switch on in the copy at `build/Zembil.app`. A copy run from another place (another worktree's build) would register its
  own URL.
- **The move to `works.halil.zembil`** makes a new item: the new identifier is not a login item, though the user had turned it on.
  `LoginItemLedger` handles it once: every reading notes in Zembil's defaults who has it on (`loginItem.registeredBy` = the bundle
  identifier, removed while it is off); on a launch under a new identifier that is off, if an earlier identifier's defaults
  (`LoginItemLedger.earlierIDs`, read only through CFPreferences) say it was on, Zembil registers once (`loginItem.carriedOver`,
  also after a failure). "Off" is any status but on. A main app that has never been registered reads **`notFound`**, not
  `notRegistered`: measured on macOS 27.3 with a scratch app of its own bundle id that only read `SMAppService.mainApp.status`,
  ad-hoc signed, signed like bundle.sh (Apple Development, hardened runtime) and after `lsregister -f`, five readings each, all
  `notFound` (the independent check of 2026-12-18). `notRegistered` is what follows an unregister or a removal in System Settings.
  The first version carried over only from `notRegistered` and so never fired; `theNewIdRegistersOnceWhenTheOldOneHadItOn` now
  runs from both. A user who turned it off, here or in System Settings, has no note and gets
  nothing. The old identifier's entry may stay in System Settings' list (it names the same app); remove it there with −.
  `works.halil.terminal.preview` stays in `earlierIDs` (now `ZembilIdentity.earlierIDs`, IdentityKit). Since 1.0.0 the note
  usually comes with the settings: the settings' move (below, "The move to works.halil.zembil") copies `loginItem.registeredBy`
  into the new domain before the ledger runs, and the ledger carries over from its own note; reading the old domain is the
  fallback (`theLoginItemFollowsTheMovedSettings`). See `docs/release-notes/1.0.0.md`.

### Agent runs and tests never touch the system's login item

`LoginItemServices.forLaunch(arguments:bundlePath:)` gives the system's service only to an app bundle (`….app`) started without
`--no-hotkey` or `--ctl-target`; agent runs, `swift run`, demos and test runners get one in memory, and the app passes one in memory
for an agent run on its own as well (`agentRunsAndTestsNeverGetTheSystemsLoginItem` pins it, the test runner included).
`SettingsContext.loginItem` defaults to one in memory (settings-demo). No test calls `SystemLoginItemService`. Only the system's
login item keeps a ledger (`LoginItemLedger.forApp`, on `LoginItemService.isSystem`): a run whose item lives in memory, an agent run
or a `.app` started with `--ctl-target` alone, keeps none, so its own "off" never deletes `loginItem.registeredBy` in the app's real
defaults, and it never reads another app's defaults (`onlyTheSystemsLoginItemKeepsALedger`). `ctl <target> loginitem state | system STATUS | registersas STATUS | fail | refresh |
turn on|off` drives the one in memory.

### Numbers

Genel's height (`state.wanted`, header and foot included) at the default panel (688 pt for the surface), measured in all 20
languages by `genelFitsInEveryLanguage`; the switch takes 52 pt (16 above it and the row's 36), waiting for approval 105 (line
and button). `SettingsLanguageTests.genelIsShorterThanWithTheChips` compares Genel with the old language chips, which never stood
beside this row, so it takes the row off what Genel wants: measured, the row laid out alone at Genel's width (and pinned at 36 pt
for en, tr and de), not a constant that would hide the row shrinking or another row growing by as much:

| | en, tr and 9 more | de, fr, es, cs, pl, uk, id, vi | ru |
|---|---|---|---|
| accounts off, 4 editors, switch off | 544 (was 492) | 558 | 573 (was 521) |
| accounts on, 4 editors, waiting for approval | 637 (was 532) | 651 | 666 (was 561) |
| accounts off, 8 editors, a failed turn | 543 | 557 (cs, pl 572: two lines) | 572 |

Nothing scrolls at 688 pt; at 360 pt Genel scrolls as before and the controls stay whole. German and French had their failure lines
shortened after the first picture ("Hinzufügen zu den Anmeldeobjekten fehlgeschlagen.", "Ajout aux éléments d’ouverture
impossible."); Czech and Polish take two lines there, which fits.

### Pictures and what was seen

Off screen, `ZEMBIL_SETTINGS_PICTURES=DIR swift test --filter SettingsLoginItemTests/pictures`: Genel with the accounts on, the row
off, on, waiting for approval with the button, and after a failed turn, in en, tr and de, Wombat and Gün
(`<scratch>/menubar/login/pics/login-<state>-<lang>-<dark|light>.png`, 24, not in git). The app, once,
in an agent run under the screen lock on the display without the pointer (29 s, no capture): `ctl loginitem` and `settingslayout`
showed the switch off, then after `system requiresApproval` and Genel shown again the switch on with "Open Login Items…" under it, a
failed turn off leaving `couldNotTurnOff`, the next turn off working, and a status changed "in System Settings" read on the next
opening of the settings; no call to `openSystemSettings`.

### Known limits

- Not tried for real (it would add a login item to this Mac): `register`, `unregister`, the approval in System Settings, the
  system's "Login item added" notice, a real login. The status names, the 'lgit' mark and the BTM record are from Apple's headers
  and documentation, not from a run here.
- The status is read on the main thread; `SMAppService.status` is a quick call, made only at the moments listed above.

## Settings window (feat/v2-settings-window)

The settings moved out of the panel into a window of their own with a sidebar (owner, 2026-12-19). Design, budgets,
tests and how the app opens it: `docs/v2/settingswindow.md`. Done on `feat/v2-settings-window` (three lanes and their
integration): the gear, ⌘, the menus and the notices open the window; every section has its window layout; About is
its last section; the accounts' rules are edited in its Claude accounts section and the accounts panel's "Rules ›"
opens it there; the panel shows no settings or About surface, and `SettingsView` / `SettingsSurfaceView` are retired
with their tests, each fit test replaced by a window twin at least as strict (list in settingswindow.md, "Retired").
The control family and its shared state (`SurfaceState`, `Sources/SettingsKit/SurfaceState.swift`) keep the
surface's name. `SurfaceMetrics` (372 pt) is still the least width of some pieces (the language button, the mascots,
the backdrop swatches, the foot's card).

## The move to works.halil.zembil (feat/bundle-id)

Branch `feat/bundle-id`, 2026-12-19, from `feat/v2-pack9` at 38c193b. The first public release, **1.0.0**, is
`works.halil.zembil` (`bundle/Info.plist`, `ZembilIdentity.bundleID` in `Sources/IdentityKit/`); the development builds before
it were `works.halil.terminal.preview` (`ZembilIdentity.earlierIDs`). `release.sh` refuses a build that still has the old one.

### What is tied to the bundle identifier, and what is not

| What | Tied to the id? | Across the move |
|---|---|---|
| Settings (`UserDefaults.standard`: every setting, the tour's state, the settings window's place, the hint tips, the card's wrap, `ZembilLastLaunchedBuild`, `loginItem.*`), AppKit's own keys (status item places, the per-app language `AppleLanguages`), Sparkle's state (`SU*`) | yes: the preference domain is the id | copied once (below) |
| Login item (`SMAppService.mainApp`) | yes: the BTM record names the id, the URL and the team | registered once by `LoginItemLedger` when it was on under the old id |
| Keychain items of the accounts vault (service `works.halil.zembil.accounts`) | the service name is a constant; the item's access list trusts the app's code requirement, which names the id and the certificate | the same items, found by service; macOS asks once per item (below) |
| Claude Code's own keychain item | no: read and written through `/usr/bin/security`, which its access list trusts | nothing changes |
| Privacy permissions (TCC: Desktop, Documents, Downloads, removable and network volumes, local network, Automation, microphone, camera, Full Disk Access if given) | yes: bundle id and code requirement | asked again when a command first needs them; Full Disk Access is given again by hand |
| `~/Library/Application Support/Zembil/` (session, accounts state, agents index, dev feed, `running.lock`), `~/Library/Logs/Zembil/` | no: named after Zembil | stays |
| One-copy lock (`OneCopy`) | no: `Application Support/Zembil/running.lock` | an old-id copy and a new-id copy take the same lock (`theLockDoesNotDependOnTheBundleIdentifier`) |
| Engine's generated config (`$TMPDIR/<bundle id>`), zsh integration (`$TMPDIR/works.halil.terminal/zsh-integration`) | the first one, but both are made again at every launch | nothing to move |
| Unified log subsystem (`Log.swift`) | set to `ZembilIdentity.bundleID` | `log show --predicate 'subsystem == "works.halil.zembil"'`; older lines under `works.halil.terminal.preview` |
| Dev channel (feed folder, `works.halil.zembil.devchannel.published`), the accounts' status item autosave name, queue labels, `works.halil.terminal.ctl` (agent runs' control channel), the demos' `works.halil.terminal.<demo>` | no: fixed names | nothing changes |

### The settings' move

`SettingsMove.run(into:from:)` (IdentityKit) runs in `main.swift` after the one-copy lock and before `NSApplication.shared`, so
before anything reads a setting, AppKit's language included; only in a copy that uses the real defaults (not with `--no-hotkey`)
and only with a bundle identifier. Rules:

- **Once.** The new domain gets the marker `settingsMovedFrom`: the identifier the settings came from, or "" when nothing was
  copied. With the marker there, nothing is read again (`itRunsOnce`, `theMarkerIsWhatKeepsItToOnce`).
- **Every key** of the newest earlier domain that has any is copied, types kept (strings, numbers, flags, lists,
  dictionaries, data, dates), through CFPreferences for the current user and any host, where `UserDefaults.standard` keeps
  them (`everyValueOfTheEarlierDomainComesOver`).
- **Nothing is overwritten**: a key the new domain already has keeps its value (`aValueTheNewDomainHasIsNeverOverwritten`).
- **A new domain with settings of its own gets nothing.** Any key that is not the system's (`NS…`, `Apple…`, `com.apple.…`,
  `SU…`, `WebKit…`) means somebody used Zembil under the new identifier; the two sets are not mixed, only the marker is set
  (`aNewDomainWithSettingsOfItsOwnGetsNothing`).
- **The old domain is only read**, never changed or deleted: an old copy opened again still finds its settings. An empty old
  domain (a new user) moves nothing and sets the marker (`anEmptyEarlierDomainMovesNothingAndMarksIt`).
- An old build (its id is an earlier one) neither reads nor writes (`anEarlierIdentifierIsNotMovedIntoItself`).

The log says `settings: move into works.halil.zembil: moved(from: "works.halil.terminal.preview", keys: N)` once. The tests use
throwaway domains only (`works.halil.zembil.tests.move-<uuid>-…`), deleted afterwards like the Sparkle probe's; none of them
reads or writes Zembil's real domains.

Because the settings come along, so do `ZembilLastLaunchedBuild` (the release's build number is newer, so the island says
"Zembil updated" once), Sparkle's choices (automatic installs, last check), the menu bar items' places and the in-app language.

### What the user may see

- **Keychain** (Claude accounts on, with saved accounts): the vault's items were made by the old copy and trust its code
  requirement, which names the old id and the Apple Development certificate. The new app reads them and macOS asks once per
  item: "Zembil wants to use your confidential information stored in "works.halil.zembil.accounts" in your keychain."
  **Always Allow** adds the new app to that item's list for good. With the same team as before this is a button; if the release's
  team differed from the development certificate's, macOS would ask for the login keychain password instead. Deny is reported
  as a keychain refusal by the accounts feature, nothing is lost. A development build of the new id signed with Apple
  Development asks too, and the Developer ID release asks once more. Claude Code's own item is not affected.
- **Open at login**: on at the first launch under the new id if it was on under the old one (above). System Settings → General
  → Login Items may list Zembil twice for a while: the old record names the old id at the same path. What the system does with
  it at login after the app at that path has another id was not tried (no login item may be added on this Mac): it either opens
  nothing or opens the app at that path, and the one-copy lock turns a second launch into a quiet exit. Remove the old entry
  with −.
- **Privacy prompts** (Desktop, Documents, Downloads, Automation, …) come again the first time a command in a tab needs them:
  macOS keeps them per bundle id. Full Disk Access, if it was given, has to be given again in System Settings → Privacy &
  Security (the old entry no longer matches).
- **LaunchServices**: the app at `/Applications/Zembil.app` is registered again under the new id when it is replaced; Zembil has
  no document types or URL schemes, so nothing else changes. The old id may stay in the database until it is pruned
  (`lsregister -dump` shows it); it points at a path that is now the new app.
- **The old copy must be quit first.** A copy built before the one-copy lock (2026-12-18) takes no lock, so a new copy started
  beside it would run too; every copy since takes the same lock whatever its id.

### Not tried

The move was not run on the owner's Mac (no agent reads or writes `works.halil.terminal.preview` or `works.halil.zembil`); the
keychain prompt, the login item at login and the privacy prompts were not seen for real. A Sparkle update from an old-id
development copy to a new-id build (the development channel) was not tried either: installing would replace an app. Sparkle
finds the update by the app's name and checks the EdDSA signature first; whether it then accepts the changed code requirement
was read in its strings, not run. The owner's path is the signed 1.0.0 release put in place of `/Applications/Zembil.app` by
hand, after quitting the old copy.
