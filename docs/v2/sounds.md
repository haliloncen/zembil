# v2 · sounds lane

The owner saw the island's news but never heard one. Branch `feat/v2-sounds` (from `feat/v2-app` `ac74449`), 2026-12-18: the notch's news can play a short sound, chosen per event, with smart rules so that one moment is one calm sound. Every sound is a macOS system sound or one of the user's own, played by name; nothing is copied into the bundle.

## What exists

| Where | What |
|---|---|
| `Sources/SoundKit/SoundEvent.swift` | `SoundEvent` (six events, their rank, default sound and switch), `EventSound` (switch + name, its stored form), `SoundSettings` |
| `Sources/SoundKit/SoundCatalog.swift` | The sounds one can choose: `/System/Library/Sounds`, then `~/Library/Sounds` and `/Library/Sounds`, names only (folder listings) |
| `Sources/SoundKit/SoundPlayer.swift` | `SoundPlayer` protocol; `SystemSoundPlayer` (`NSSound(named:)`, refuses to exist in a test process); `RecordingSoundPlayer` (the fake: records name, volume, time); `SoundSafety.recordsSounds(arguments:)` (`--no-hotkey` or `--ctl-target`: record, never play) |
| `Sources/SoundKit/SoundRouter.swift` | The rules, pure and on given time: moments in, at most one cue out |
| `Sources/SoundKit/SoundConductor.swift` | Router + player + clock + wait; `SoundSignals` (a pane's state → the event it came into) |
| `Sources/SettingsKit/Sections/SoundsPage.swift` | The Sounds page, the event row, the sound chip, the back capsule, Notch's "Sounds" row, the stage's speaker capsule |
| `Sources/TerminalPreview/AppController+Sounds.swift` | The app: which pane said what, whether the user is looking, the accounts' switch, ctl |
| `Sources/GhosttyTerminalFixed/Platform/AppKit/AppTerminalView+Scroll.swift` | Patch 9: `isScrolledBack` (`EngineTab.isScrolledBack`) |

## The events and their sounds

All defaults are macOS's own short sounds, a different one for each event; the long and loud ones ("Submarine", "Sosumi", "Funk") are left out. Their names are in `SoundEvent.defaultSound`, and a test checks they are all in `/System/Library/Sounds`.

| Event (en / tr) | When | Default |
|---|---|---|
| Waiting for you / Seni bekliyor | an agent asks for approval or an answer (the island's orange card) | **Glass**, on |
| Agent finished / Ajan bitirdi | an agent ends its turn (Claude Code's report, or a tool's state) | **Hero**, on |
| Long command finished / Uzun komut bitti | a command that ran at least the notch's "Minimum time" (10 s by default) ends well | **Bottle**, on |
| Error / Hata | a command that ran at least the notch's "Minimum time" ends with a non-zero exit (a quicker one is no news, as for the island), a program reports an error, a test run counted failures, an agent reports an error; the page says "A long command or an agent ends with an error" ("Uzun bir komut ya da ajan hatayla bitti"; without "long" when the minimum is 0) | **Basso**, on |
| Terminal bell / Terminal zili | BEL, or a non-agent program's own notice (OSC 9/777) | **Tink**, on |
| Account switched / Hesap değişti | Claude accounts switched by themselves (a limit, the priority); never a switch the user made. The row shows only while Claude accounts are on | **Purr**, off |
| Zembil update / Zembil güncellemesi | the notch's update notice (a new version available or ready to install; owner, 2026-12-19). **No row on the page**: a seventh row does not fit the page's default height in every language (Italian wanted 731 of 688 pt); it follows "Play sounds" and the menu's mute, and its choice travels in a settings file as `soundUpdateReady` | **Submarine**, on |

The bell is on by default because a program in another tab ringing is exactly what one wants to hear; the bell the user causes while typing (a tab completion with no match) is in the tab they look at, and that is silent (rule 2). A bell that comes with another event of the same pane is that event's echo and is not heard twice (rule 4).

## The rules

Numbers in `SoundRouter.Timing`; every rule has its test in `Tests/SoundKitTests/SoundRouterTests.swift`.

1. **Quiet start.** Nothing in the first 8 s after launch (`launchQuiet`), and nothing from a new pane in its first 3 s (`AppController.newPaneQuietSeconds`): a shell's first prompt, and a session brought back once Zembil restores sessions, are not news. Zembil restores no sessions today; the hush is where that will come in.
2. **Only where you are not looking**, unless "Also when I'm looking" is on (off by default). Looking means all of: the panel is on screen and has the keyboard (Zembil's panel is the key window; another app in front, or the panel hidden, is not looking), no settings or about page covers the panes, the pane is in the tab shown, and the pane shows its newest line (not scrolled back into the scrollback).
3. **One sound per event.** The same event from the same pane again within 5 s is a repeat (Claude Code reports "done" twice; the island's own repeats), and a state that stays (an agent still waiting) is told once (`SoundSignals`).
4. **Bell echoes.** A bell within 2 s before or after another event of the same pane belongs to it and is dropped, also when that event itself was not played (off, or looked at). A bell after the news is dropped at once (`Drop.echo`); so that news coming after its bell can still take it, a bell waits 2 s (`echoWindow`) before it plays, every other event only the gathering's 0.5 s. A bell alone therefore sounds 2 s late; a bell 2.5 s before the agent's question is its own and plays (then the question, after the gap).
5. **A burst is one sound.** What arrives within 0.5 s is gathered and one sound plays for all of it, the most important: Waiting for you, Error, Agent finished, Long command finished, Account switched, Bell (`SoundEvent.rank`; earlier first at the same rank). Six panes finishing together: one "Bottle".
6. **Spacing.** At least 1.2 s between any two sounds (what comes in between waits for the next one, gathered), and the same event at most once every 4 s; an event held back by that gives way to the next one in rank. One exception: "Waiting for you" from another pane is not dropped by the 4 s but held until they are over (two agents asking 2 s apart: Glass, then Glass 4 s after the first; a third asking meanwhile joins the held one). A pane closing takes its held call with it.
7. **Off is off.** The main switch ("Play sounds", and the menu's "Mute Sounds") drops everything, also what was already waiting, and stops a sound that plays. An event switched off, or with "No sound", is dropped.

What the router keeps per pane is one time per event and the time of its last news (`SoundRouter.Memory`), so a flood of bells (`cat` of a binary file, 12,000 BEL) costs every bell the same few lookups, with sounds on or off: 50,000 bells take 0.08 s in a debug build (before this, each bell looked at every event of the last 5 s, and 40,000 took 68 s). In the live check the 12,000 bells ran in 0.34 s, the same 0.027 s per thousand from start to end. The log says the same line once and counts the rest ("(11998× more)"); `SoundRouter.logged` numbers the lines so the conductor passes on every new one, also after the log's 64 are full.

A chosen sound that is gone when it should play (taken out of `~/Library/Sounds`, or a name from another Mac) plays the event's own default instead, and the log says "missing X, Glass instead".

### Focus and Do Not Disturb

Not offered. The only public API for Focus is Intents' `INFocusStatusCenter`: it needs the user's permission (a prompt, `NSFocusStatusUsageDescription`) and the Communication Notifications capability (`com.apple.developer.usernotifications.communication`), and it only says whether a Focus is on, not whether this app may sound. The state macOS keeps itself (`~/Library/DoNotDisturb/DB/*.json`) is private and needs Full Disk Access; the old `com.apple.notificationcenterui doNotDisturb` default no longer exists. `NSSound` is not silenced by a Focus. So there is no way in a Developer ID app without a new entitlement or a prompt, and nothing pretends to; "Mute Sounds" in the menu is one click instead.

### Volume

0–100 %, 60 % by default, relative to the Mac's own output volume (`NSSound.volume`); Zembil never changes the system volume or any sound setting. `NSSound` plays on the default output device, not the "Play sound effects through" device.

## How the app hears the events

`TabActivity` and `ToolSense` already decide what the island shows; the sounds use the same rules so that a sound always has its card, with one difference: the island does not announce a result that arrives while the user looks at the tab, but the sounds must know it (for "Also when I'm looking"). So each pane gets a second `TabActivity` for the sounds (`SoundPanes.rules`), fed the same events and never "seen". After every event (and after a test run's counts arrive) the pane's state is worked out as `Pane.display(from:)` does for the island: quiet, busy, waiting, done or failed. `SoundSignals.update` turns a state the pane comes into into its event: waiting → Waiting for you; done after the shell's "command ended" → Long command finished, any other done → Agent finished; failed → Error. `.bell` and a non-agent's `.notification` are Bell. The router decides about looking, repeats, echoes, bursts and spacing.

The account switch comes from `AccountService.Event.switched` with a trigger other than `.manual`, source `accounts`, never "looking".

## Where it is in the settings

In the Notch section, on the stage itself (the desktop picture with the island), lower right, under the island's card: a dark glass capsule "🔊 Sounds On ›" (`SoundsCapsule`, 24 pt; a crossed speaker and "Off" while the sounds are off). Since pack9 it is the one way for the pointer, the keyboard and VoiceOver ("Sounds, On, button"), the first stop of the section. It opens the **Sounds page** inside the Notch section; "‹ Notch" at its top left, or the header's Notch, goes back; closing the surface forgets the page, as it forgets the opened theme gallery.

The lane's fix round (2026-12-18) had added a 40 pt glass row "🔊 Sounds · On ›" under the stage's states (`SoundsRow`) as the keyboard's and VoiceOver's way, because with only the capsule (then "🔊 Sounds ›", pointer only) the checker found the page hard to find: the capsule read as part of the picture. The row took Notch to 744 pt of the 688 with a mascot, so the section scrolled, which the owner does not want. The pack9 integration measured the ways: the row cannot stay as a row (without it Notch wanted 692, already 4 pt over, and a one-line 36 pt row in the switches' group with every gap of the section tightened still left 700 or more), nor share the states' line (Russian's states alone need the width). So the capsule took the row's job: it writes the state ("On"/"Off") beside "Sounds", which makes it read as a control, it takes the keyboard's focus and is the VoiceOver button, and the mascot's caption came 4 pt closer to the states and 2 pt closer to the cards. Notch wants 686 pt of 688 with a mascot that hangs, in all 20 languages and the pseudo one, the sounds on or off (`SettingsSoundsTests.notchFitsInEveryLanguage`); nothing of it scrolls and nothing is hidden. The capsule still steps aside while the hover list of the "Running" preview reaches over it.

Why there, and not a sixth section or a row in Genel: the header's five labels already take the bar, and a sixth (measured with `SegmentFit`) brings English down to 0.84 of its size with an icon only and 0.78 with "Sounds" (`SettingsSegmentTests` requires 0.95). Genel has no line to spare in German and Russian with editors and accounts. Notch wanted 692 pt of the 688 and scrolled already; on the stage the sounds cost it nothing (686 since pack9, see above). It is where the island's news are, and the capsule is in sight as Notch opens.

The page (`SoundsPage`), all glass controls of the surface:

- top: "‹ Notch" and "Default Sounds" (every event's sound and switch, the volume and "Also when I'm looking" back as they came; the main switch stays; dimmed while nothing differs);
- "Play sounds" with one line of what it does;
- Volume, a glass slider (1 % steps, the keys 5 %, a magnet at 60 %); when it is let go, the level is heard once, as the first event's sound;
- "Events": one row per event: its name, one short line of when it plays ("Ran 10 sec or longer" follows the notch's minimum), a play mark, the sound chip, a switch;
- the sound chip is a small glass pop-up (28 pt) whose list is 212 pt wide and hangs from the chip's right edge: "No sound", then "macOS" (the system sounds), then "Your sounds" (`~/Library/Sounds`, `/Library/Sounds`) under small captions; a chosen name this Mac lacks (from a settings file written elsewhere) stays listed with "Not on this Mac". Choosing a sound plays it once and turns the event on; "No sound" keeps the switch;
- "Also when I'm looking";
- while "Play sounds" is off, the rest stays readable, dimmed, and takes no clicks.

Heights at 688 pt (accounts on, six rows): English and the 18 languages that fall back to it 625 pt, Turkish 635, the pseudo language (+40 %) 683; nothing scrolls.

Previews go through `SettingsContext.previewSound`; in the app that is `SoundConductor.preview` (the recording player in agent runs), in tests and `settings-demo` a closure that records or logs. Nothing in a test or a demo plays.

The page's event lines are checked in every shipped language: name and line each need at most two lines beside the chip at full size (`thePageFitsInEveryLanguage`, TextKit's breaking, so the row's 90 % shrink stays as room). A translation that would be cut turns the test red. The pseudo language glues "ēāō" to its words, which then cannot break; it is measured and told, not held to it (four lines need a third there).

## Stored and carried

| Setting | Model | Defaults key = settings file name | File value |
|---|---|---|---|
| Play sounds | `soundsEnabled` | `sounds` | `true` |
| Volume | `soundVolume` (0…1) | `soundVolume` | `0.6` |
| Also when I'm looking | `soundsWhenLooking` | `soundsWhenLooking` | `false` |
| each event | `soundNeedsYou` … `soundAccountSwitched` (`EventSound`) | `soundNeedsYou`, `soundAgentFinished`, `soundCommandFinished`, `soundCommandFailed`, `soundBell`, `soundAccountSwitched`, `soundUpdateReady` | `{ "on": true, "sound": "Glass" }`; `""` is no sound |

A file's part that is missing stays as it is (`{"on": false}` switches only); a sound this Mac lacks keeps the event's sound with a sentence ("The sound “X” isn't on this Mac; the sound stays the same."), while the switch beside it still travels (`TransferField.Decoded.partly`: an event the file turns off is off here too); a wrong kind is damage. With no list of the Mac's sounds (an empty `TransferCatalog.sounds`), any clean name of at most 100 letters travels.

## The menu

A press on the panel's speaker leaves the panel open (owner, 2026-12-19; `ZembilMenuController.keepsOpen`): the speaker changes at once, every other choice still closes the panel. The classic status menu has "Mute Sounds" / "Unmute Sounds" (tr "Sesleri kapat" / "Sesleri aç") under "Settings…": it flips "Play sounds", stored and shown in the settings like any change. Since pack9 the menu bar item's click opens Zembil's glass panel and the classic menu is a right click away (docs/v2/zembilpanel.md): the item is `ZembilMenuAction.toggleSounds` in `ZembilClassicMenu` (words from the app, `Words.muteSounds` / `unmuteSounds`), and the panel has the same switch as a small speaker at the right of its header, level with the bat: a speaker with waves while the sounds play, struck through while they are muted (then in the label's full colour, a state worth seeing); its tooltip and VoiceOver label say what a press does ("Mute Sounds", "Unmute Sounds", ZembilMenuKit's own catalog, the same words in every language). It is the first item the keys reach, in reading order, and it follows the setting while the panel is open (`SoundButtonTests`). Notch's "Sounds" row and the speaker capsule on the settings' stage show the same state. No mark on the island itself (not cheap enough to be worth a second place).

## Public API

```swift
// SoundKit
public enum SoundEvent: String, CaseIterable { case needsYou, agentFinished, commandFinished, commandFailed, bell, accountSwitched, updateReady }
public struct EventSound { var isOn: Bool; var name: String; var plays: Bool; var stored: [String: Any]; init(stored:fallback:) }
public struct SoundSettings { var enabled, volume, alsoWhenLooking, events }
public struct SoundCatalog { var system, user: [String]; static func scan(system:user:) -> SoundCatalog }
@MainActor public protocol SoundPlayer: AnyObject { func play(_ name: String, volume: Double) -> Bool; func stop() }
public final class SystemSoundPlayer { static func make() -> SystemSoundPlayer? }   // nil in a test process
public final class RecordingSoundPlayer { var played: [Played]; var names: [String] }
public struct SoundOccurrence { init(_ event:, source:, looking:) }
public struct SoundRouter { mutating func receive(_:at:) -> Drop?; mutating func due(at:) -> SoundCue?; hush, forget, log }
@MainActor public final class SoundConductor { init(player:settings:launchedAt:timing:clock:wait:); receive, hush(_:for:), forget, preview(_:) }
public struct SoundSignals { enum Shown { quiet, busy, waiting, done(agent:), failed }; mutating func update(_:_:) -> SoundEvent? }

// SettingsKit
SettingsModel.soundsEnabled, .soundVolume, .soundsWhenLooking, .soundNeedsYou … .soundAccountSwitched, .soundUpdateReady, subscript(sound:), .sounds, resetSounds(), soundsAreDefault
SettingsChange.Setting: .sounds, .soundVolume, .soundsWhenLooking, .soundNeedsYou … .soundAccountSwitched, .soundUpdateReady   // appended at the end
SettingsContext.sounds: SoundCatalog, .previewSound: ((String) -> Void)?
SettingsView.page: SettingsPage?   // .sounds (in .notch)
GlassToggle(showsTitle:), GlassPopUp(buttonHeight:listWidth:), PopUpItem(groupTitle:), PopUpPlacement.make(…, width:)
TransferCatalog(…, sounds:), SettingsTransfer.soundName(_:)
```

`ctl preview` (agent runs): `sounds` (settings, what the recorder heard, the router's last 8 lines), `sound EVENT [looking] [PANE]`, `soundpreview NAME`, `togglesounds`, `menu render OUT.png [light]`.

## Tests

- `SoundKitTests` (35): every event's default sound after the gathering; defaults distinct, the account switch off; none and off; the main switch; the volume; looking and "Also when I'm looking"; repeats within 5 s and again after; bell echoes before and after, when the event is off, while looking; a bell alone; a bell in another pane; a burst of six panes is one cue; Waiting wins, Error wins over a success; the gap defers; same-event spacing lets the next in rank play; quiet start; hush; forget; turning off while a moment waits; the catalogue with made-up folders (a user's "Glass" shadows the system's, a missing folder is empty, a hidden file and a text file skipped); the defaults exist in `/System/Library/Sounds` (listing only); `SystemSoundPlayer.make()` is nil in tests; the conductor on a manual clock; preview; stop on off; `SoundSignals`; the stored form. Fix round (46 now): a bell 0.6, 1.5 and 1.9 s before "needs you", "agent finished" and "error" is their echo and the news plays after its own 0.5 s; a bell 0.2–1.9 s after news is dropped at once (`.echo`); a bell 2.5 s before is its own; a lone bell waits only for its own pane's news; 50,000 bells keep at most 3 times and take under 5 s (0.08 s measured), one Tink, the log counts the repeats; another pane's "needs you" is held and heard 4 s after the first, a third joins it, a closed pane's held call goes; the conductor passes on every line after the first 64 and counts a flood once; a chosen sound that is gone plays the default; `--ctl-target` alone records; the catalogue skips a folder named like a sound and a link to nothing, keeps a link to a sound.
- `SettingsSoundsTests` (14, two of them over the languages): defaults, each choice reports its setting, the volume's range, "Default Sounds"; the file (stable names, the exact JSON lines, the preview's sentences in Turkish, partial objects, "No sound", a sound this Mac lacks, damage); the stage's capsule (one stop for the keyboard and VoiceOver, "On"/"Off", on the stage's lower right, before the switches; pack9) opens the page and back, closing forgets it; every control on the page; the chip plays, its list (rows, groups, width, right edge), choosing turns on and previews, "No sound"; switches, the volume by the keyboard and its preview; the page fits at 688 in all 20 languages and the pseudo language, and no event's name or line is cut in the 20 languages; Notch at 688 pt or less with every control in sight and the capsule's words whole under the island's card, in all 20 languages and pseudo, sounds on and off (`notchFitsInEveryLanguage`, pack9); a file's switch travels beside a sound this Mac lacks.
- Updated: `SettingsModelTests.everyValueReportsItselfOnce`, `SettingsTransferTests` (the pinned list of names, the changed model, the two lines that were the file's last).
- The app (agent run `--no-hotkey`, recording player, 40 s under the screen lock, log in the lane's scratch folder): launch quiet dropped "needsYou"; `sleep 11; false` → Basso; `tput bel` alone → Tink; `sleep 11 && tput bel` → Bottle, the bell dropped as its echo (gathered 2); a "looking" moment dropped; after `togglesounds` the menu read "Unmute Sounds" and a moment was dropped `off`; `soundpreview Glass` found. Played: `Tink, Hero, Basso, Tink, Bottle` at 60 %.
- Fix round, the same kind of run (`--no-hotkey --ctl-target`, about 40 s under the screen lock, log in `<scratch>/sfix/live/`): an agent-like script that rings the bell and asks 0.8 s later → "drop echo bell", Glass only; `head -c 12000 /dev/zero | tr '\0' '\a'` → the command took 0.34 s (0.027 s per thousand bells throughout; the checker's run of the branch before: 6.0 s, growing to 0.85 s per thousand), one Tink 2 s after the first bell, the log "(11998× more)"; `tput bel` later → Tink. Played: `Glass, Tink, Tink` at 60 %.

## Pictures

Not in git; `<scratch>/sounds/pics/`: `sounds-page-<en|tr>-<wombat|gun>.png` (the page, dark and light), `sounds-list-<en|tr>-<wombat|gun>.png` (a chip's list open), `sounds-notch-<en|tr>-<wombat|gun>.png` (Notch with the capsule), `sounds-off-<en|tr>.png`, `sounds-<code>.png` (every language and `pseudo`), `menu-en-<on|off>-dark.png`, `menu-en-on-light.png` (the status menu drawn on a plate; the glass of the settings is not drawn off screen, the plate stands in for the menu). Fix round: the settings pictures drawn again (Notch with the row, the new Turkish lines) and `sounds-notch-off-<en|tr>.png` (the row and the capsule while the sounds are off); the menu did not change. From `ZEMBIL_SETTINGS_PICTURES=DIR swift test --filter SettingsSoundsTests` and `ctl preview menu render`.

## Known limits

- The pack9 integration translated the 30 SettingsKit keys and "Mute Sounds" / "Unmute Sounds" (app menu and Zembil panel) into the 18 other languages (`l10n-export.py --template`, flat files with only these keys, `l10n-merge.py`); "Waiting for you" takes the words PanelKit's tab list already uses. The page fits in every language (the pseudo language is 40 % longer). A translation whose event line needs a third line beside the chip fails `thePageFitsInEveryLanguage`; it has to be shortened (the row keeps two lines, a third would not fit the pseudo language's height).
- A bell alone sounds 2 s after it rang (the echo window), so that the news it heralds can still take it.
- The run of the app from `swift build` shows its menu in English whatever `-AppleLanguages` says (the bundle's languages decide); the Turkish menu words are in the catalog and checked there.
- The list of sounds is read when the settings open first; a sound added to `~/Library/Sounds` while Zembil runs shows after the next launch.
- "Scrolled back" reads the engine's smooth-scroll position; in a program with its own screen (vim, less) the pane is never scrolled back, so a bell there while looking stays silent.
- Focus and Do Not Disturb: see above.
