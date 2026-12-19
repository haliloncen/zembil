# The tour

A first-launch introduction that teaches by doing. The mascot carries a small glass note in the panel's bottom right corner with
one task at a time ("Open a new tab", "Split the view", "Pick a theme" …). Each task is ticked by the app event itself, never by
a click on the note. A short praise follows, then the next note waits until the user is quiet again. A row of dots shows where the
user is. "Later" and "Don't show again" are always one click away. The note never takes the keyboard, never covers what is typed,
and steps aside while the user works. Progress stays between launches. "Zembil Tour" in the menu bar item and "Tour" at the foot
of the settings bring it back.

## Files

| File | What |
|---|---|
| `TourKit/TourModel.swift` | `TourTask` (order, which event ticks it, which live in the settings), `TourEvent`, `TourIsland`, `TourContext`, `TourProgress`, `TourStore` (UserDefaults), `TourLayoutWatch` (split / resize from a tab's tiles) |
| `TourKit/TourGuide.swift` | The rules, pure: which note, when, for how long. `Timing`, `Note`, `Dot`. Tested with a fake clock |
| `TourKit/TourDirector.swift` | Guide + view + store + one one-shot timer; the host's door |
| `TourKit/TourNoteView.swift` | The glass note: mascot, check, title, detail with key caps, dots, Later / Don't show again / Close |
| `TourKit/TourNoteParts.swift` | `NoteButton`, `DotsView`, `CheckView`, `KeyCaps`, `PaintedLayerView` |
| `TourKit/TourLook.swift` | Colours from the terminal theme and the accessibility switches |
| `TourKit/TourStrings.swift`, `Resources/Localizable.xcstrings` | Every word (English source, Turkish) |
| `TerminalPreview/AppController+Tour.swift` | The wiring: events, placement, menu / settings door, `ctl tour` |
| `tour-demo/main.swift` | Pictures without a screen, the scripted walk |

Shared files got one-line hooks only: `AppController` (property, `setUpTour()`, `.tour` action), `AppController+Tabs`
(`tourSaw(.tabOpened)`, `tourLayout(tab)` ×2, `tourShell()` ×2, `tour?.forget(tab:)`), `AppController+Settings`
(`tourSaw(.settingsOpened)`, `context.showTour`), `AppController+About` (`tourSaw(.aboutOpened)`), `StatusMenu` ("Zembil Tour"),
`ControlChannel` (`tour`), `SettingsKit/SettingsContext` (`showTour`, the action only; its word is
`SettingsKitStrings.tour` since pack9, so that it follows the settings' language), `SettingsKit/Transfer/TransferFoot` (the "Tour" button),
`NotchKit/Mascot/MascotFigure` (`isSeen`, see below), `PanelKit/ChromeView` (`surfaceFrame`, read-only: where the open
surface rests), `Package.swift`.

## Tasks

In this order; a task done early (out of order) is ticked quietly and skipped.

| Task | Ticked by | Where the event comes from |
|---|---|---|
| toggle | the panel hidden, then shown again | `panel.onWillHide`, `panel.onSettled(true)` |
| newTab | `tabOpened` | `newTab()` |
| moveTab | `tabMoved` | `strip.onMove` (from ≠ to) |
| split | `split` | `TourLayoutWatch`: more panes than before (drag to an edge, ⌘D, the menu) |
| resize | `resized` | `TourLayoutWatch` (a divider moved) or `panel.onSizeChange(finished)` |
| rename | `tabRenamed` | `strip.onRename` (a non-empty name) |
| resources | `resourcesPeeked` | `chrome.onResourceCard` (a card opened) |
| island | `islandClicked` | `island.onEvent(.open)`; offered only with a notch or the capsule |
| settings | `settingsOpened` | `showSettings()` |
| theme | `themeChanged` | `settings.model.onChange(.theme)`, not while dragging |
| mascot | `mascotChanged` | mascot, energy or place changed |

Other events: `typed` (a key reached a terminal view, no ⌘ / ⌃; a local key monitor that only listens), `busy` / `free` (a command
runs in a visible pane, from the shell integration), `surfaceClosed`, `aboutOpened`, `panelHidden`, `panelShown`. The key monitor
returns at once while the tour is not running, muted or over (`TourDirector.wantsKeys`), so a finished tour costs nothing per key.

The agents dashboard (feat/v2-agents) is a pane of the tree but no shell: `tourLayout` gives it to `TourLayoutWatch` as `aside`, so
opening, closing or moving it is neither a split nor a resize; dragging the divider beside it is a resize, a shell added beside it a
split (pack6 integration).

Only the user's own hide and show count for the toggle: a hide from before the tour started (`start`, `restart`) is forgotten, and
`restartTour()` restarts the guide before it shows the panel, so the showing it causes is not praised as a toggle.

## Timing rules (`TourGuide.Timing`)

- The first note comes `settle` (1 s) after the panel has come down **and** `idle` (3 s) after the last key.
- A key into a shell or a command that starts: the note leaves at once. No note comes while a command runs. It comes back after
  `aside` of quiet (8 s, doubled each time it had to leave, up to 60 s). Before any aside the wait is `idle` (3 s), or
  `idleAfterWork` (6 s) once the user has typed since the panel came down.
- A repeated settle of a panel that is already down (after a resize or a move) is not a new showing.
- A task done while its note is visible: the check fills, the dot pops, the mascot is glad, one praise word for `celebrate` (1.7 s);
  then the next note comes in place if the user is still quiet, else it waits like any other.
- A task done while the note was hidden is praised when the note may come again, within `celebrateLate` (12 s); later it is not.
- The settings are a window of their own since feat/v2-settings-window (`docs/v2/settingswindow.md`): nothing in the
  panel covers the terminal, so the note always sits bottom right in the panel; the settings step is done when the
  window opens, and the theme, mascot and farewell notes come while it is open (`theSettingsWindowLeavesTheNoteInThePanel`,
  `theSettingsWindowCoversNoTask`). The panel-era rules (the note beside the surface, `ChromeView.surfaceFrame`, no note
  in a panel narrower than about 690 pt while the surface was open) went with the surface.
- "Later": gone for 3 hours or until the next launch (snooze is not stored). "Don't show again": muted for good (stored).
- The menu item and the settings button always bring the next note at once (unmute, and start over if everything was done).
- The farewell note counts as read after it has been visible 2.5 s and the user then works, or with "Close".
- First launch (no progress stored): the panel comes down once by itself with the welcome note. Agent runs (`--ctl-target`) keep the
  progress in memory and wait for `ctl tour start`.
- A launch at login (feat/v2-open-at-login, `TourDirector.launch(atLogin:)`) never brings the panel down: the welcome is marked given
  and its note comes the first time the user opens the panel. Every launch after the first is quiet anyway: notes come only while
  the panel is shown (`aLaunchIsQuietUnlessItIsTheFirstOrdinaryOne`). The tour's last note does not offer the "Open at login"
  switch: the note has text buttons only (laid out by hand in AppKit), a switch there would be a new control in TourKit, a
  dependency on LoginItemKit and a taller farewell in 20 languages, and the switch is in Settings → General, where the tour's
  settings task already leads.
- One timer, armed only for the next due moment. Nothing ticks while the panel is hidden; the mascot sleeps when it is unseen.
- While the screens sleep or the session is away (fast user switching), no timer is armed and the note's mascot is paused even if
  the note stays up (`TourDirector.set(.screensAsleep / .sessionAway, _)`, from `NSWorkspace` notifications); when both are over,
  the guide catches up.

## Look and access

- Real `NSGlassEffectView`; Reduce Transparency gives a solid card, Increase Contrast a stronger rim and labels. In light themes the
  solid card is 6 % darker than the terminal (not lighter: light backgrounds are near white already) with a 0.16 rim; in dark ones
  8 % lighter.
- Reduce Motion: fades instead of the rise and the pop. Springs start from what is on screen, so a quick second change does not jump.
- The note never becomes first responder; its buttons accept the first click. Only the glass is hit-testable; while a tab is dragged
  the note fades to a ghost.
- VoiceOver: the note is a group "Step 2 of 11: Open a new tab …"; a praise and a new task are announced.
- The mascot: the hanging ones (bat, zembil, drop) hang inside the left column from the glass's top edge (the rope is clipped there);
  the cat and the flame sit on the top right corner.
- `MascotFigureView.isSeen`: the panel's window never reports `.visible` in its occlusion state, so the figure paused for ever. The
  note sets `isSeen` from its own visibility. Nil keeps the old behaviour for everybody else.

## Words

All strings are `String(localized:bundle: .module)` in `TourStrings`, with English source and Turkish in
`Resources/Localizable.xcstrings` (plural "%lld tasks left" as variations). Key labels come from the hot-key setting. The praise
words fit a finished action: "Nice.", "That’s it.", "There you go.", "Well done." (Turkish "Güzel.", "İşte bu.", "Oldu.", "Harika.").

The bundle language follows the main bundle's localizations. Since feat/v2-l10n the app's `Info.plist` lists the 20 languages
(development region `en`), `tr` among them, so the app speaks the Mac's language and a bare executable (an agent run) English.
`tour-demo` embeds its own `Info.plist` (en, tr) with a `-sectcreate` linker flag (`unsafeFlags`, fine for a local demo target);
pass `-AppleLanguages "(en)"` for English pictures.

## ctl

```
ctl <target> tour state | start | welcome | restart | later | never | close
ctl <target> tour event NAME          # any TourEvent, as the app would send it
ctl <target> tour press later|never|close
ctl <target> tour render OUT.png      # the note as it is now (a still stand-in for the glass)
```

## tour-demo

```
tour-demo render OUT.png [light] task=split done=3 tabs=2 panes=2 size=980x560 mascot=cat contrast solid island=none greet farewell
tour-demo strip OUT.png [light] task=newTab done=1     # one task from appearing to done, frame by frame
tour-demo cards OUT.png [light]                        # every note of the tour in a grid
tour-demo notepicture OUT.png task=theme              # one note drawn like `ctl tour render`
tour-demo settings OUT.png [light]                     # the settings with the "Tour" button (orders a window in off-screen)
tour-demo walk                                         # the guide through a scripted session, printed
```

## Not tested on a screen

Real glass, the real global key (F1 by default, docs/v2/hotkey.md) on a first launch, real drags and clicks on the note, VoiceOver speech, animations as seen, the settings foot
in the app. The rules are covered by `TourKitTests`; the wiring was driven with `ctl` in an agent run.
