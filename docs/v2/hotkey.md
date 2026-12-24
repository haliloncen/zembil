# v2 · the global key: F1 by default

Branch `feat/v2-hotkey-f1`, 2026-12-18, macOS 27.3, Xcode 27.0, Swift 6.4. The owner asked: "Bir de varsayılan olarak tuşu,
kısa yol tuşu F1 olsun." Zembil takes the place Tabby had, and F1 was Tabby's key.

## What changed

- **F1 is the default.** `HotKeyCombo.standard` is F1 (`HotKeyCombo.f1`); `SettingsModel.hotKey`, the recorder's way back
  ("Use F1" / "F1 yap"), the island's key cap (`NotchIsland.keyLabel`, `IslandPicture`), the tour (`TourContext.keyLabel`)
  and the demos start from it. F2 (`HotKeyCombo.f2`) is the old default and the way out when another app has F1.
- **Everything that shows the key reads the live setting**, never a written "F1" or "F2": the island's cap, the tour's
  task, the status item's "Show Panel (F1)", the settings' shortcut row, `ctl … state`. While the key is not Zembil's
  alone (below), the cap and the menu's parentheses are left out (`HotKeyStatus.shownLabel(for:)` returns ""), and the
  tour's toggle task names the menu instead ("Choose Hide Panel in Zembil’s menu in the menu bar. Show Panel brings it
  back down."), because a key that may do nothing, or two things at once, should not be offered. The Panel section's
  "Hide when you switch to another app" leaves its second sentence out ("F1 brings it back.").
- **One move from F2 to F1** (`HotKeyLaunch.start`, at launch, owner's runs only):
  - nothing stored, or exactly a plain F2 stored (keyCode 120, no modifiers), and the move has not run on this Mac: F1;
  - any other stored key (⌘F2, ⇧F2, ⌃F2, ⌥F2, F5, ⌃⌥Space …) stays as it is, and so does everything after the move;
  - the move runs once: `UserDefaults` key `hotKeyMovedToF1` is set to true after the first launch of this build, whatever
    happened. It is not a setting and does not travel in a settings file, so another Mac makes its own move.
  - A plain F2 somebody chose on purpose cannot be told apart from the old default and moves too. If F1 is not wanted,
    choosing F2 again in the settings sticks: the move never runs a second time.
  - The model takes the key quietly (`setSilently`): the move is not a change the user made. A moved F2 is forgotten in
    the store (the default is not stored), so the store holds what it would have held for a fresh user.
- **Another app on F1 during the move** (Tabby): F2 instead, registered and stored, and Zembil says so once: "Zembil
  stays on F2" (F2 was stored) or "Zembil uses F2" (nothing was stored) / "Another app uses F1", with **Change
  Shortcut…**. If another app holds F2 as well, F1 all the same (shared, below) with the problem notice that offers only
  **Change Shortcut…**. Only "another app" moves the key to F2: any other refusal of F1 (a Carbon error) leaves F1 the
  setting, names the error, forgets the stored F2, and the next launch asks for the default F1 again.
- **A key another app holds too is taken anyway.** The exclusive probe (below) is a warning, not a veto: the key is
  registered non-exclusively all the same, as before this branch, so it keeps working wherever the other app's
  registration lets it (`HotKeyHold.shared`). This holds at launch, in the recorder, for "Use F1", and for a settings
  file. Zembil then says it once and keeps it in sight:
  - the island's notice, a failed card that peeks with its pills and goes after 30 s (`hotKeyNoticeSeconds`), so that the
    tabs' own states are never hidden behind it for long: "F1 is in use by another app" / "Zembil’s shortcut", with
    **Use F2** (takes F2 at once, stores it, the notice goes) and **Change Shortcut…** (opens the settings window on
    Shortcuts and starts recording). A click on the card itself opens the settings window on Shortcuts. VoiceOver hears the
    sentence once.
  - the settings' shortcut row: under the key, in orange, the same sentence, and the same two buttons (`ShortcutSection`,
    `SettingsContext.hotKeyStatus`); "Use F2" only while nobody else is known to hold F2.
  - the status item's menu: "F1 is in use by another app; choose another shortcut…", which records a new key. The
    notice is not listed again among the tabs above it.
  - Zembil's menu bar panel (pack9, ZembilMenuKit): the warning row in place of the hint, HotKeyKit's sentence without
    "choose another shortcut…", and the same two pills, **Use F2** (while F2 is free) and **Change Shortcut…**
    (`ZembilMenuState.hotKeyProblem` / `hotKeyAlternative`, `AppController.menuHotKey`). The hint "F1 shows and hides"
    names `HotKeyStatus.shownLabel(for:)`, so it goes while the key is not wholly ours; the classic menu on a right
    click has the line above and no "(F1)" then. The island's notice is not a row of the panel's list.
  - other refusals (no key at all) name Carbon's number: "F1 couldn’t be registered (error -50)".
- **Another app quits**: while the key is not Zembil's alone, `NSWorkspace.didTerminateApplicationNotification` asks for
  it again (`HotKeyStatus.askAgain`): exclusive probe once more, then the plain registration. Granted alone, the problem
  is over: the cap and "(F1)" come back, the menu's line and the row's warning go. Cancelling a recording asks again the
  same way. A key held alone is not asked for again (Carbon would refuse our own second registration), so a newcomer
  that registers F1 later is not noticed.
- **Where the island cannot show it** (the notch status is off in the settings, or there is no notch and no capsule):
  the status item's glyph still mirrors the notice while it lasts, the menu has its line (also "Another app uses F1, so
  Zembil uses F2; choose another shortcut…" for the launch that moved to F2), and the panel says it once at the top of
  the terminal the next time it comes down: "Another app uses F1, so Zembil uses F2. You can change it in Settings (⌘,)."
- **A notice that is no longer true goes**: choosing another key in the settings (or "Use F2") clears the island's
  notice, the menu's line and the panel's pending line at once (`HotKeyStatus.holds`).

"Once" is per launch that finds it: a key another app holds at launch gets its notice at that launch, never twice in it.
Zembil does not stay silent across launches about a key that may do nothing.

## What RegisterEventHotKey says when another app holds the key

From the SDK's own headers (`Carbon.framework/…/HIToolbox.framework/Headers/CarbonEvents.h`, `CarbonEventsCore.h`,
MacOSX27.0.sdk), not from a real registration (no agent may register a real key on the owner's Mac):

- A plain (non-exclusive) registration **does not fail** when another process has the same key: "it is not an error to
  register the same hotkey in multiple processes", and every registrant gets the press. Before this branch, with Tabby
  on F1, Zembil would have said nothing and F1 would have opened Tabby and Zembil together.
- `kEventHotKeyExclusive` (Mac OS X 10.5 and later): "An error is returned when an attempt is made to register an
  exclusive key while another hot key is already registered for that key code and modifiers." The error is
  `eventHotKeyExistsErr` (-9878). The result's own description is narrower ("… when another process has already
  registered the same hotkey using the kEventHotKeyExclusive option"), so the two parts of the header disagree.
- `eventHotKeyExistsErr` is also "returned … when an attempt is made to register a hotkey that is already registered in
  the current process": asking again for the key Zembil holds would always look taken, so `register` lets go of it first.
- Somebody else's exclusive registration makes ours "accepted as normal" but deaf: it gets no presses until the other
  app lets go or quits.
- `eventHotKeyInvalidErr` (-9879) exists and is "not currently used".

So `GlobalHotKey.register` asks for the key **exclusively first** (`checksOtherApps`, on by default): -9878 means another
registration holds it, and the key is `.shared`. Either way the probe is released at once and the key is registered as
before, non-exclusively: Zembil never blocks another app, and never loses a key the user wants because of the probe.

**Not verified on a real system.** What the probe does against Tabby is the header's word only. Tabby (Electron,
`globalShortcut`) is believed to register non-exclusively, which the option's sentence covers and the result's sentence
does not. If the probe does not see Tabby, Zembil behaves as before (both apps get F1) and nothing is said; the setting
can then be changed by hand. Keys taken by other means (event taps, `NSEvent` monitors, the system's own F1 brightness
when "Use F1, F2, etc. keys as standard function keys" is off) cannot be seen by any registration and are not covered.

## Code

| Part | Where |
|---|---|
| Default, F1/F2 | `HotKeyKit/HotKeyCombo.swift` (`f1`, `f2`, `standard`) |
| Registrar protocol, `HotKeyHold` (alone, shared), exclusive probe, asking again, `ScriptedHotKeys` (tests, agent runs) | `HotKeyKit/GlobalHotKey.swift` |
| The launch rules, the notice and its actions, the status (`take`, `askAgain`, `holds`, `told`, `waitsForPanel`) | `HotKeyKit/HotKeyLaunch.swift` (`HotKeyLaunch`, `HotKeyProblem`, `HotKeyNotice`, `HotKeyNoticeAction`, `HotKeyStatus`) |
| Words | `HotKeyKit/HotKeyKitStrings.swift` + catalog; `TerminalPreviewStrings.hotKeyMenuLine`, `.hotKeyPanelNotice`; `TourStrings` (toggle without a key) |
| The settings row | `SettingsKit/Sections/ShortcutSection.swift`, `SettingsContext.hotKeyStatus` |
| A notice with the app's pills | `NotchKit`: `NotchAction`, `NotchItem.actions`, `NotchEvent.action(tab:id:)`, `NotchIsland.show(…actions:)` — the same API, byte for byte, as `feat/v2-updater`'s update notice |
| The app | `TerminalPreview/AppController+HotKey.swift`; storage in `Settings.swift` (`storedHotKey`, `hotKeyMovedToF1`, `apply`) |

The island notice uses tab id `hotkey` and the pill ids `hotkey.useOther` and `hotkey.change`; the app routes
`NotchEvent.action` for that tab before the panes see anything. Agent runs never register, as before; their registrar is
`ScriptedHotKeys`, so that the launch, the notice, the row and the recorder can be driven with `ctl` without touching the
system. `ScriptedHotKeys` answers as `GlobalHotKey` does, including the early return for a key it holds alone.

## ctl (agent runs)

`hotkey [state]` · `hotkey launch stored=f2|none|f5|space moved=0|1 others=f1,f2 fail=f1` · `hotkey others f1,f2|none` ·
`hotkey fail f1|none` · `hotkey quit` (the other app quit) · `hotkey take f1|f2|f5|space` (as the settings take a key) ·
`hotkey answer use|change` · `hotkey press hotkey.useOther|hotkey.change` (the island's pill) · `hotkey notch on|off` ·
`hotkey seconds N` · `hotkey panel` (as if the panel came down) — the script's keys, never the system's. One line back:

```
global key: key 120/0 registered; F1 in use, stayed on F2; store 120/0
hotkey key=F2 problem=none cap="F2" menu="Another app uses F1, so Zembil uses F2; choose another shortcut…" notice=done "Zembil stays on F2" "Another app uses F1" [Change Shortcut…] told=stayed panel=- island=shows held=F2 alone asked=F1,F2
global key: key 122/0 shared (-9878)
hotkey key=F1 problem=F1 -9878 cap="" menu="F1 is in use by another app; choose another shortcut…" notice=failed "F1 is in use by another app" "Zembil’s shortcut" [Use F2 | Change Shortcut…] told=problem panel=- island=shows held=F1 shared asked=…
```

`settings-demo` has `hotkeyproblem inuse|bothinuse|-50|off` and `hotkeyrecord` for the row.

## Strings

All in 20 languages (docs/v2/i18n.md). HotKeyKit: "Change Shortcut…", "%@ is in use by another
app", "%@ couldn’t be registered (error %@)", "Zembil’s shortcut", "Zembil stays on %@", "Zembil uses %@", "Another app
uses %@", "Another app uses %@, so Zembil uses %@". "Use %@" replaces "Use F2" and carries all 20 languages (SettingsKit's
words). In the app: "%@; choose another shortcut…" and "%@. You can change it in Settings (⌘,)." (the argument is one of
the clauses above). TourKit: "Choose Hide Panel in Zembil’s menu in the menu bar. Show Panel brings it back down." Key caps
stay as they are in every language. The card's title is at most 48 characters, its name and each pill 32, in all 20
(`theNoticesFitTheirCard`), and no translated language's card falls back to English (`theCardSpeaksEveryLanguage`).

## Tests

- `HotKeyKitTests/HotKeyLaunchTests` (21): default F1; the recorder's reset says "Use F1" / "F1 yap"; nothing stored → F1;
  stored plain F2 → F1 and forgotten; ⌃⌥Space, F5, ⌘F2, ⇧F2 stay; the move runs once; another app on F1 during the move
  → F2, stored, one notice ("stays" or "uses", with Change Shortcut…); another app on F1 and F2 → F1 shared, only Change
  Shortcut…; F1 refused for another reason → no F2, the error named, F1 again next launch; a key another app holds after
  the move is taken anyway (shared) with Use F2 / Change Shortcut…; a refused key; asking again until the key is ours
  alone (the other app quits), and a shared key refused on asking again; the fake keeps a held key as the real one does;
  a chosen key taken alone, shared or refused, and "Use F2" into a shared F2 offers no way back; a notice holds while it
  is true; other errors named; words fit the card and are the language's own in all 20; -9878 is "in use"; what is shown
  follows the key; the log line.
- `SettingsKitTests/SettingsHotKeyTests` (16): model default, "Use F1" in en/tr, the problem line and its two buttons in
  en/tr, only Change Shortcut… when F2 is in use too, a shared key chosen in the row keeps the app's word, Use F2 taken /
  refused, Change Shortcut… records, a request from elsewhere records when the row shows, another key's problem is not
  this one, the row follows the status live, the buttons fit in all 20 languages at 688 and 360 pt, the key travels in a
  settings file as before (`"hotKey": { "keyCode": 122, "modifiers": [], "label": "F1" }`).
- `SettingsTransferTests` follow the new default (F1 → F5, "kısayol F1 kaldı.").
- `NotchKitTests/HotKeyCardTests` (4): the notice peeks with its pills and, once cleared, a busy tab has the island and
  the hover list again; the pills in the notch and the capsule say which was pressed and nothing else; the key cap
  follows `keyLabel` and is left out when empty. `NotchKitTests/NoticeActionTests` (4) is `feat/v2-updater`'s, copied
  unchanged with its API.
- `TourKitTests`: the tour's context defaults to F1, its toggle task names the key it is given, and without a key it names
  the menu (en; tr from the bundle).
- Agent run (`--no-hotkey`, `ctl hotkey …`, about 20 s on screen under the shared lock, then quit): stored F2 with
  another app on F1 → F2, the "stays" notice with Change Shortcut…, the menu's line, no tab row for it; taking F1 by hand
  then → shared, the "stays" notice and line gone; stored F2 → F1, forgotten; F5 stays; another app on F1 after the move
  → failed notice with both pills, the menu's line, no cap; pressing the island's **Use F2** pill → F2, notice gone, menu
  "Show Panel (F2)"; the other app quits → asked again, F1 ours alone, cap back; F1 and F2 in use → F1 shared, only Change
  Shortcut…; F1 refused (-50) → F1 with the error, no F2; the notice gone after its time (2 s in the run); notch status
  off → "island=cannot", the panel says it once; another key chosen → the stale "stays" notice gone.

Full suite (`swift test` in `preview/`, 2026-12-18): exit 0, 1310 tests in 23 runs, none failed.

Pictures (off screen, not in git): `<scratch>/hotkey/fix/pictures/`

- `hotkey-<en|tr>-<wombat|gun>.png`: the settings' shortcut row with another app on F1 (dark and light); `…-f2.png`: the
  row after "Use F2", with "Use F1"; `…-only.png`: F2 held elsewhere too, only "Change Shortcut…".
- `hotkey-problem-<notch|capsule>[-tr].png`: the island's failed notice with **Use F2** and **Change Shortcut…** (English
  without a suffix); `hotkey-stayed-<notch|capsule>[-tr].png`: "Zembil stays on F2" with **Change Shortcut…**.

Run them again: `ZEMBIL_SETTINGS_PICTURES=<dir> swift test --filter SettingsHotKeyTests/pictures` and
`ZEMBIL_NOTCH_PICTURES=<dir> ZEMBIL_NOTCH_SUFFIX=-tr ZEMBIL_NOTCH_WORDS="…" swift test --filter HotKeyCardTests/pictures`.

## Please try (owner)

1. Quit Tabby, install the build, launch Zembil: F1 opens and hides the panel; "Show Panel (F1)" in the menu. The
   settings show F1. (If F1 changes the brightness instead, F1 needs fn: System Settings › Keyboard › "Use F1, F2, etc.
   keys as standard function keys", or ⌥/fn with F1; the shortcut row says so already.)
2. Launch Tabby (F1), then quit and relaunch Zembil: the island should say "F1 is in use by another app" with
   **Use F2** and **Change Shortcut…** for 30 s, and the menu should have the line. F1 should still open Zembil (and
   Tabby). If nothing is said, the exclusive probe does not see Tabby's registration: tell me.
3. With that notice up, quit Tabby: within a moment "(F1)" is back in the menu and its line is gone.
4. **Use F2**: F2 works at once, the notice goes, the settings show F2, and it stays F2 after a relaunch.
5. Your own copy had F2 stored (or nothing): the first launch of this build moves it to F1 once (with Tabby running, it
   stays on F2 and says so); choosing F2 again afterwards sticks.
