# v2 · Zembil's menu bar panel

A click on Zembil's own menu bar item opens a glass panel that hangs from it, like the Claude accounts panel. Before, the
click opened a plain menu. The classic menu is still there on a right click or a Control-click. Branch
`feat/v2-zembil-panel` (2026-12-18, from ac74449). Module `ZembilMenuKit`, glue in `TerminalPreview/StatusMenu.swift` and
`AppController+ZembilMenu.swift`, demo `zembilmenu-demo`. Pictures and logs:
`<scratch>/menubar/zembilpanel/` (not in git).

## What the old menu had (inventory)

From `StatusMenu.swift` and `AppController.perform` at ac74449:

| Old menu | Action | In the panel |
|---|---|---|
| The item: the most urgent item's glyph or the bat, the busy percent as its title, VoiceOver "title, name" or "Zembil" | — | unchanged (`ZembilStatusItem.update(focus:)`) |
| One line per active island item, "title · name: detail" with its glyph | `.openTab(pane)` → `open(pane:)`; the accounts notice (tab `accounts`) → the dashboard | the tab's row opens its most urgent pane; each other active pane of the tab gets its own indented row under it with the island's detail ("exit 1"); an island item that is no tab's gets its own row (the accounts notice). Every old line has a row that opens that very pane |
| "Show Panel / Hide Panel  (F1)" (no key cap while the key is not wholly ours) | `panel.toggle()` | the primary button "Show Zembil / Hide Zembil"; the key in the header ("F1 shows and hides"; none while the key is not wholly ours) |
| "Settings…" | `openSettings(.menu)` (feat/v2-sw-wire: the settings window on the section chosen last; ⌘, or Return on the tile: `.commaKey`, the ring on its sidebar) | the Settings tile, ⌘, |
| "Show Agents  (⇧⌘A)" | `showAgents()` | the Agents tile (tooltip ⇧⌘A); both open the dashboard on the tab chosen last (`agentsTab`, pack9) |
| The global key's problem, if any ("F1 is in use by another app; choose another shortcut…") | `changeShortcut()` | a warning row at the top, in place of the hint, with the pills **Use F2** (`.hotKeyUseOther` → the island pill's `useOther`; only while F2 is free) and **Change Shortcut…** (`.hotKey` → `changeShortcut()`) |
| "Zembil Tour" | `restartTour()` | Tour in the footer |
| "About Zembil" | `showAbout()` (the settings window's About section) | About in the footer |
| "Quit Zembil" | `NSApp.terminate` | Quit ⌘Q in the footer |
| "Restart to Install Zembil 0.3" (feat/v2-updater, pack9) | `.restartToUpdate` → `UpdateCoordinator.restartNow()` | the update's row under the header: "Zembil 0.3 is ready" with the pill **Restart Now** |
| "Zembil 0.3 is available" (automatic installing off) | `.viewUpdate` → `perform(.view)` | the same row: "Zembil 0.3 is available" with **View Update** |
| "Mute Sounds" / "Unmute Sounds" after Settings… (feat/v2-sounds, pack9) | `.toggleSounds` → `soundsEnabled.toggle()` | the speaker at the header's right (waves while the sounds play, struck through while muted) |
| "Check for Updates…" (disabled while a check may not start) | `.checkForUpdates` → Sparkle's window | a quiet line under the hairline, dimmed while a check may not start, not there while an update waits for the quit |

There was no mascot, energy or launch-at-login entry in this menu; the updater's items came with feat/v2-updater (pack9). Agent runs (`--no-hotkey`) show no item.
`ParityTests.everyChoiceOfTheClassicMenuIsInThePanel` checks that every choice of the classic menu is in the panel, with
and without a key problem, with the panel shown and hidden; for a pane's line, that a row of the panel opens that exact
pane (the app opens `.open(_, pane)` by the pane's id).

## Design

344 pt wide, from the top:

- **Header**: the bat (`BrandGlyph`, tinted in the label colour), "Zembil" with the version, and "**F1** shows and hides"
  with the key in semibold; on the right, level with the bat, the sounds' speaker (pack9, `SoundButton`, 28 pt): waves
  while the notch's sounds play, struck through (in the label's full colour) while they are muted; a press is the
  classic menu's "Mute Sounds" / "Unmute Sounds", which its tooltip and VoiceOver label say. The header's words stop
  short of it (`SoundButtonFitTests`, all 20 languages). The key is the one the app shows everywhere (`HotKeyStatus.shownLabel(for:)`, pack9), never a
  written F1 or F2, and none while another app holds it too. While the key is not wholly Zembil's, an amber warning row
  takes the hint's place: HotKeyKit's sentence ("F1 is in use by another app", "F1 couldn’t be registered (error -50)",
  or for the launch that moved to F2 "Another app uses F1, so Zembil uses F2") and under it, as the island's notice and
  the settings' row offer them, the pills **Use F2** (only while nobody else is known to hold F2) and **Change
  Shortcut…**, side by side or one under the other when they do not fit (`NoticeBox`, `HotKeyLineTests`); the words
  themselves choose nothing; the name and version then sit level with the bat. The island's notice about the key (tab
  `hotkey`) is no row of the list. With no global key
  at all (an empty label) there is no hint either, and the classic menu's Show line has no empty key cap, as
  feat/v2-hotkey-f1 does in `StatusMenu` (`withoutAGlobalKeyNoHint`).
- **An update that waits** (pack9, docs/v2/updates.md; only where something checks for updates, never in agent runs):
  one calm row under the header (and under the key's warning when there is one), on the accent's tint as the warning sits
  on amber's: an arrow into a circle, "Zembil 0.3 is ready" and on the right the pill **Restart Now** (`.restartToUpdate`,
  the island's Restart Now: the quit question first when commands run); for an update a scheduled check found while
  automatic installing is off, "Zembil 0.3 is available" with **View Update** (`.viewUpdate`, Sparkle's window). The
  words are the updater's (`UpdateKitStrings`, the app passes them in `ZembilMenuUpdate`); the row is 38 pt, and where
  the words and the pill do not share a line (a development build's "0.3 (202612181430)" in long languages) the words wrap
  and the pill goes under them (`UpdateBox`). VoiceOver reads the headline with "It installs when you quit." as help; the
  tooltip says the same. The island's update notice (tab `update`) is no row of the list, as the key's is not.
- **Primary**: Show Zembil (accent-filled, `rectangle.topthird.inset.filled`) or Hide Zembil (a quiet card while the
  terminal is shown, `menubar.arrow.up.rectangle`). It follows the terminal panel live.
- **Quick actions**: three tiles, New Tab (⌘T, also shows Zembil), Settings (⌘,) and Agents. The words shrink a little
  before they would be cut, never under 9.5 pt in any shipped language; a label's width is measured as its cell draws
  it (centred text needs more than its own width: "Новая вкладка" was cut while its width said it fit). The shortcut is
  each tile's tooltip and its VoiceOver help.
- **Tabs**: the caption "Tabs" with the count, then one 30 pt row per tab, in strip order: the state mark (`MarkLayer`:
  busy ring or progress, waiting, finished, failed; the shell mark when quiet), the tool mark (`ToolMarkView`), the
  title as the strip shows it (semibold for the current tab, cut in the middle; an agent's topic at its end, and
  VoiceOver says the agent before it), on the right the tool's own words ("214 passed", "waiting for approval") or the
  state's ("running", "42 %", "waiting for you", "finished", "failed"), and an accent dot for unseen output. More than 8
  rows scroll inside the list; the list's edge fades out (a gradient mask, 22 pt) where rows lie beyond it, below at
  first and above once scrolled. Rows glide on springs when tabs come and go, and everything under the list with them.
  With no tabs: "No open tabs". A click shows Zembil on that tab, on the pane its state is about (the most urgent pane);
  a quiet tab is shown as it was left. VoiceOver and the tooltip add the island's own detail ("Allow?") where the words
  do not say it.
- **A tab's other panes**: a split can hold a failed build beside a waiting agent. Every other active pane of the tab
  (the island's items in its panes) gets a 26 pt row under the tab's, indented 18 pt, its name quieter (12 pt, the
  secondary label colour): its state mark, its tool, the pane's name and the tool's words or the island's detail ("exit
  1", "hot reload"). A click shows Zembil on that pane. Quiet panes get no row. The tab count still counts tabs.
  Island items that belong to no tab (the accounts notice) come after the tabs.
- **Accounts**: one 46 pt row, only while the Claude accounts feature runs: the accounts glyph with its ring in the worse
  window's tone, the active account's name, "5 h 64 % · week 41 %" coloured as the accounts' own item colours it (amber at
  the line, red at 100 %), a chevron. It opens the accounts panel (under the accounts' item when it shows, else under
  Zembil's) through `AccountsLink.showPanel(below:)`, which only opens. The figures, their tones, the ring's window and
  what VoiceOver says are `MenuBarContent.make(service, display: .automatic, now:)`'s, the accounts' item on its
  Automatic display (what the account has); the line is the accounts' menu's row for the active account (`AccountMenu`):
  "no limit" for a window the account does not have ("5 h no limit · week 41 %", fix/v2-accounts-menubar, pack8), never
  the VoiceOver word "unknown" nor "–". The ring fills from `MenuBarContent.ringKind`: the 5 hours, the week for an
  account that has only that window, nothing for an account without any limit. Both windows show whatever the item shows
  in the menu bar (the display setting is about the menu bar's width; the panel has room). Without an active account the
  line is the accounts panel's "Claude Code is not using a saved account" under "Claude accounts" (VoiceOver: the item's
  "no saved account is active"); with claude-swap it names that; no reading yet: "No reading yet". A line that does not
  fit even at 9.5 pt (Russian and Ukrainian without an account) wraps onto two lines and the row grows to 60 pt.
- **Footer**: under a hairline, first "Check for Updates…" (pack9) as a quiet line with a circling-arrows symbol, in the
  footer's type, left-aligned with About (a Mac app's menu keeps it next to About); dimmed and choosing nothing while a
  check may not start, not there while an update waits for the quit (the row above says what to do), nor where nothing
  checks for updates. Then About and Tour on the left, Quit with ⌘Q on the right.

Liquid Glass (`PanelGlassView` over AccountViewKit's `PanelGlass`) on screen, solid with Reduce Transparency, a drawn
still glass in pictures. Theme from the system appearance (the menu bar's), as the accounts panel. Increase Contrast
gives rims to every card; Reduce Motion: fades only, no drop or glide.

**Keyboard**: nothing is chosen until a key or the pointer chooses. ↑ ↓ go from line to line (the tiles are one line, the
footer one), ← → along a line, Tab and ⇧Tab through every item and around, Return, Enter or Space choose, ⌘Q, ⌘T and ⌘,
work at once, Esc closes. A held key's repeat chooses nothing. Other keys are swallowed quietly, as in a menu (no beep);
Esc and ⌘ keys the panel does not use go on to the window. The keys show a focus ring; the pointer chooses without one.
The list scrolls to the chosen row.

**VoiceOver**: the panel is a group named "Zembil"; every item is a button with a label ("Hide Zembil", "Settings",
"Quit Zembil"); a tab's row reads its title with the value "waiting for you, current tab, new output"; the accounts row
reads as the accounts' item does ("Claude accounts: Work, 5 hours 64 %, week 41 %").

## Toggle and keyboard policy

Shared with the accounts panel's lane (accfix): the panel behaves as a native menu bar extra. Since the pack8 integration
both panels take their click rules from one helper, `MenuBarClicks` (AccountViewKit, `Panel/MenuBarClicks.swift`: the
closing click with its event number, the opening time, the toggle's answer), and both remember where the keyboard goes back
on the window (`HangingPanel.keyReturnsTo`, `rememberKey(from:)`, `keyReturnTarget(panelHasKey:)`): a panel that takes the
keyboard from the other one on its way out gives it back, on close, where that one would have (`BothPanelsTests`, 3: either
item closes the other's panel and opens its own once, the keyboard ends in the terminal, a closing click belongs only to
the panel it closed). docs/v2/accounts.md, "One rule for both menu bar panels".

- A click on the item opens the panel; the same click again closes it, and it stays closed. A click elsewhere (another
  app, another Zembil window, the accounts' item) or Esc closes it.
- **The real order of a click** (fix/v2-menubar-real-clicks, 2026-12-18). After pack8 the owner: "When I click the menu
  bar item it opens. When I click again it does not close. Both panels do this." A probe on the owner's Mac (macOS 27.3;
  an accessory app with a status item acting on mouse-down, a non-activating panel at `.popUpMenu` made key, a global and
  a local mouse-down monitor) showed every click on our own item arriving **twice**: first the global monitor sees a
  left mouse-down in a foreign window (the system's menu bar host, window 16603 there) with a real event number (#3665)
  at time T; 7–15 ms later the local monitor sees a left mouse-down in our `NSStatusBarWindow` with event number **0** at
  a **new** time; then the button's action runs with the local press as `NSApp.currentEvent`. In the probe the panel lost
  the keyboard during that local press, but the log shows why: the probe's own monitor had just closed it ("-> monitor
  closes", then "panel.resignKey"); whether the panel loses the keyboard to a press on the item without such a close is
  not known, so the replays run both ways. No mouse-up of an item click reached the probe's local monitor. A click on the
  desktop: the keyboard leaves first (current event type 21, window 0), then the global press (the desktop's window).
  **Root cause**: the global
  monitor took the item's own press for a click elsewhere, closed the panel and remembered that event; the action's
  event was another one (other time, number 0), so `isClosingClick` did not know it and the action opened the panel
  again. The tests before handed one event to both monitors, so they passed. The rules now (`MenuBarClicks`):
  - a global press on the panel's own item (inside its button's frame on the screen) is left alone; the local press and
    the action decide (`MenuBarClicks.place` → `.ownItem`);
  - a global press elsewhere on a menu bar (any screen's menu bar strip, one of our menu bar windows: the item's copy on
    another display, the other panel's item; or the 4 pt just around our own button, which may be ours, the menu bar
    host's rectangle differing a point, or a neighbouring app's item on a tightly spaced menu bar) waits 100 ms for a
    local press in one of our windows (`MenuBarWait`); a local press cancels the wait and decides as before; none came
    (another app's item, an app menu): the panel closes then;
  - anywhere else a global press closes at once and is remembered, and so is the keyboard leaving the panel
    (`closedByLosingKey(during:pointer:)`: the press if the current event is one, else only the time), each with where
    the pointer was then (`NSEvent.mouseLocation`, read, never moved; it is known even when the event has no place);
  - the safety net, whatever order the events come in: an action whose event is a press (or its release) in one of our
    menu bar windows (an `NSStatusBarWindow`, or a window at `.statusBar` that cannot become key), less than 0.35 s
    after the panel closed from outside **at the same place**, leaves it closed (`followsClosing`). The same place
    (`samePlace`): the pointer was on the action's item (2 pt around its window) when the panel closed, or is within
    12 pt of where it was then (`sameClickReach`; a click holds still, the next item is further). It never asks the two
    events of one click for the same time or a non-zero event number. A press in one of our windows that closed the
    panel is known exactly: only a press in that same window counts. Before the independent check the net looked at the
    time alone, and a click on the desktop or on another app's item followed within 0.35 s by a click on our item left
    the panel closed (one click cannot be in both places; the check's probes `desktopThenItemSoon`,
    `anotherAppsItemThenOursSoon` and `switchBackQuicklyWithoutGeometry` failed on 23c8846); now the item opens it.
  The accounts' panel now records the keyboard leaving too (it closed without remembering anything), and knows its own
  item's button (`AccountsPanelController.ownButton`, set by `AccountStatusItem.show`). Replayed in
  `RealClicksTests` (both panels, the measured kinds, windows, numbers and gaps: the item twice, three, four and five
  quick clicks, the other item while one panel hangs, the desktop, the copy on a second display, a press held on the
  item, a click on a control inside, Esc) and `RealOpenersTests` (the dashboard's Rules button and the island's menu
  item for the accounts' panel): all 14 failed on 60b971e (60 + 6 issues), all pass now. Since the independent check
  also `withoutTheKeyboardLeaving` (the same sequences, the panel keeping the keyboard) and
  `theDesktopThenTheItemSoonOpensIt` (0.15–0.6 s, also just below the item). `MenuBarWaitTests` (a busy Mac: the local
  press after the wait ran out; another app's item; another app's item 3 pt beside ours; another app's item, then ours
  0.25 s later; Zembil → accounts → Zembil within 0.2 s with no place known; a hurried click whose pointer drifts 8 pt;
  the item's place unknown; the keyboard leaving before the local press) and `MenuBarRulesTests` (AccountViewKitTests:
  the places, `samePlace`, the net with and without the pointer) hold the rest.
- **A second display** (fix after the independent check): AppKit keeps one status bar window per menu bar and puts the
  button in only one of them, so a press on the item's copy on another display comes from another window at the
  `.statusBar` level. Its press reaches the global monitor first like the item's own (above): that one waits for the
  local press, and the local monitor closes the panel on it and remembers it (`closingClick`: its time and screen
  point); the button's action then sees its own event is that click (`toggle(event:open:)`, the same mouse-down
  timestamp, or its mouse-up within 2 s and 8 pt) and leaves the panel closed. Opened from a copy, the panel hangs under
  the copy's window on that screen (`ZembilStatusItem.click`, as accfix's `AccountStatusItem.clicked`). A close because
  the panel lost the keyboard to a press records that press too, so the press's own action does not reopen it. The
  monitors leave alone the press that opened the panel and anything older. Tests: `theItemsCopyOnAnotherDisplayTogglesToo`,
  `losingTheKeyboardToTheItemsOwnPressStaysClosed`, `aClickElsewhereIsRememberedOnlyForItself`,
  `theOpeningPressIsNotAClickElsewhere`.
- **Root cause of a toggle that reopens**: the outside-click monitor sees the press on the item's own button before the
  button sends its action. The monitor closed the panel on mouse-down, then the action found it closed and opened it
  again. `ToggleTests.theSameClickAgainClosesItAndItStaysClosed` failed that way first (`isOpen` true, `openCount` 2
  after two clicks). The fix: `ZembilMenuController.mouseDown(_:in:)` leaves a press in the window of its own button
  (`ownButton`) to the button, whose action is a real toggle. Since the fix round the closing click is remembered as well
  (below), a second guard that also covers the item's copy on another display.
- Opened by a click the panel takes the keyboard without activating Zembil (`.nonactivatingPanel`,
  `makeKeyAndOrderFront`), so Esc, the arrows, Return and Tab work at once; the view is first responder before it shows.
  On close the keyboard goes back to the window that had it, only if the panel still has the keyboard (nothing else took
  it meanwhile) and that window is visible (a hidden terminal panel is never brought out). Losing the keyboard closes the
  panel. Clicks inside never make it key by themselves (`becomesKeyOnlyIfNeeded`). Opened by a script (`ctl zpanel
  open`) it takes no keyboard.
- **A held key** (fix after the independent check): when a key's press closes the panel (Esc, or Return, Space, ⌘T, ⌘,
  or ⌘Q choosing), the panel keeps the keyboard until that key comes up: it fades out, takes no clicks and stays ordered
  in at alpha 0 (ordered out while key, the system would hand the keyboard to the window behind, repeats and all). The
  key's repeats land in the hidden panel and do nothing; its key-up (the view's `keyUp`, it stays first responder) gives
  the keyboard back, exactly once; a key-up that never comes lets go after 1.5 s (`keyHoldLimit`). So a held Esc never
  reaches the program in the terminal (in Claude Code Esc stops the turn; the owner's held-Esc rule of 2026-12-18), and
  a held Return never types into it. A choice by the pointer gives the keyboard back at once, before the choice runs.
  Tests: `HoldTests` (7).
- **A panel on its way out** chooses nothing and takes no clicks (`ignoresMouseEvents` while it fades, `chosen` checks
  `isOpen`): a quick double-click on New Tab opens one tab (`FadingTests`).
- Zembil's terminal panel never comes forward because of this panel; it moves only when a choice asks for it.
- The item's button stays highlighted while the panel hangs from it. It is highlighted again on the next turn of the run
  loop and after a mouse-up while the panel is open, since a real menu bar button may let go of its highlight when its
  click tracking ends (not seen on a real menu bar; `theHighlightIsTakenAgainAfterTheClickEnds` with a fake one).

## Cost

Nothing runs while the panel is closed: the app calls `statusMenu.setNeedsUpdate()` from `refreshStrip`, the island's
`onChange`, the terminal panel's will-show and will-hide, the global key's label and problem; closed, that is one
comparison. Open, many changes in one turn of the run loop make one read (`LiveTests`). The accounts row is watched with
`withObservationTracking` only from a read, so only while open. State marks animate through MarkKit's clock only while
visible. The monitors (global and local mouse-down, space change, resign key) exist only while open.

## API

- `ZembilMenuState` (version, hot key label, problem and alternative, panel shown, rows, accounts) with `lines` (the keyboard's grid)
  and `actions`; `ZembilMenuRow.rows(tabs:island:)` (a pane's row has `parent`, the island's text is `detail`);
  `ZembilMenuTabSource`; `ZembilMenuTabState`; `ZembilMenuAccounts.make(_:now:)` (nil while the feature is off; `ring`,
  `figure(_:)`); `ZembilMenuAction` (toggle, newTab, settings, agents, open(row:pane:), accounts, hotKey, hotKeyUseOther, about,
  tour, quit); `hotKeyAlternative` names the key "Use …" offers.
- `ZembilMenuView(state:look:)`: `apply(_:animated:)`, `handleKey(_:)`, `press(_:)`, `preferredHeight(width:)`,
  `describe()`, `cutTexts()`.
- `ZembilMenuController(state:)`: `open(below:takeKey:)`, `open(below:screen:takeKey:)`, `close(animated:)`,
  `toggle(below:event:)`, `toggle(event:open:)`, `setNeedsUpdate()`, `mouseDown(_:in:)` (the monitors),
  `mouseDownElsewhere(in:)`, `closingClick`, `holdingKey`, `keyHoldLimit`, `ownButton`, `keyboard` (injectable: current,
  take, give back, is key), `currentEvent` (injectable), `menuBarStrips` and `ourMenuBars` (injectable), `menuBarWait`,
  `pointer` (injectable; `NSEvent.mouseLocation`, only read), `trace`, `onAction`, `onOpenChange`.
- Shared (AccountViewKit): `MenuBarClicks` (`place(of:ownItem:strips:ourBars:)`, `isMenuBarWindow`,
  `closed(by:local:pointer:)`, `closedByLosingKey(during:pointer:)`, `toggle(isOpen:event:pointer:)`, `isClosingClick`,
  `followsClosing`, `samePlace`, `lateAction` 0.35 s, `menuBarWait` 0.1 s, `ownItemMargin` 4 pt, `sameClickReach`
  12 pt), `MenuBarWait`, `MenuBarTrace` (`shared`, `fileURL(agentRun:)`, `note(…, at:item:)`, `text()`, `retryDelay`,
  `writeFailures`), `HangingPanel.cornerRadius`, `refreshShadow()`.
- `ZembilStatusItem(controller:host:)` on a `StatusBarHost` (`ZembilStatusBar` is the screen's menu bar, no autosave name
  as before; tests use a fake): `show(_:)`, `update(focus:)`, `click(_:)`, `classicMenu`, `presentMenu`, `buttonFrame`.
- `ZembilClassicMenu.make(items:panelShown:hotKeyLabel:hotKeyProblem:words:act:)`: the old menu, item for item, with the
  app's words.
- App: `StatusMenu` holds the item and the controller; `AppController.perform(_ action: ZembilMenuAction)`;
  `zembilMenuState()`.

## Round corners

The owner, after pack8: "in the menu bar panels, grey sharp corners remain at the radius parts" (a light panel with a
grey square frame around its rounded glass, `corners-owner.png`: the corner area #DADADA, a rim #A5A5A5). **Root cause,
partly a hypothesis**: the window server cuts a borderless window's shadow and its one-point rim from the window's pixels
(alpha above a few percent counts), and nothing clipped either panel's content to the glass's radius, so anything a part
drew in the corners would make the window's pixels a square, the shadow square, and show through the empty corners as a
grey frame. That much is shown below. What drew in the corners in the owner's picture is **not proven**: the likely part
is the glass (`NSGlassEffectView`, SwiftUI layers spanning the whole rectangle) drawing past its rounded edge in the key
look, the look the owner saw (a panel just opened by a click has the keyboard), but the key look cannot be captured
without taking the owner's keyboard, and the plain non-key look was round before the fix too. Shown on the screen, not
with renders:
`accounts-demo screen DIR` / `zembilmenu-demo screen DIR` (`--theme both`) open the real panel window (non-activating,
no keyboard, ignoring the mouse) over a plain white and a plain dark backdrop window of their own and capture it with its
shadow (`screencapture -l <window>`, no `-o`, and the region around it); `--fill 0.5` adds a stand-in part covering the
whole rectangle, in the content view's own layer, as the key look's glass is thought to. On 60b971e every look with
`--fill` showed the owner's square rim and grey corners; the plain non-key look was round. So the captures prove that
whatever a part of the content draws in the corners no longer reaches the shadow (the clip clips its own sublayers;
`CornerTests` check the same property); they do not prove the key look was that part. The deciding check is the owner's,
"Check by hand" 7. If grey corners still show there, the next suspect is the window server's key-state shadow being cut
before the glass settles (the shadow is now cut again on taking the keyboard, see below). **Fix**: `HangingPanel.cornerRadius`
(both panels: `PanelGlass.standardRadius`, 22 pt, continuous) clips the content view's layer to the glass's shape, so
nothing reaches the corners whatever a part draws; the shadow is cut again (`invalidateShadow`, coalesced) when the panel
comes on screen and 0.3 s later after its fade-in, when its size changes and when it takes the keyboard. Each of the
calls the panels really make asks for it: `orderFrontRegardless` (the accounts panel, Zembil's from a script),
`makeKeyAndOrderFront` (Zembil's on a click), `order(_:relativeTo:)`, `setFrame(_:display:)` (opening) and
`setFrame(_:display:animate:)` (the fit as the content grows); before the independent check only `order(_:relativeTo:)`
and `setFrame(_:display:)` asked, and neither panel comes on screen or grows through those. After: round corners and a soft round shadow in
every look, with and without `--fill`, dark and light, Reduce Transparency and Increase Contrast, on white and on dark.
Tests: `CornerTests` (both panels, six looks: the content is clipped to the radius with the continuous curve; failed on
60b971e), `PanelShapeTests` (the clip whichever comes first; the shadow cut again on screen and after the fade-in for
`orderFrontRegardless`, `makeKeyAndOrderFront` and `orderBack`, after a resize by either `setFrame`, not after a move,
one per turn, none once gone).

Merged into feat/v2-pack9 (2026-12-18): pack9's rows live in the same clipped content view, so the clip covers them
without anything of their own. The update's row and its pill, "Check for Updates…" and the header's speaker lie whole
inside the round shape in all six looks (`CornerTests.zembilsNewRowsSitInsideTheClipAndTheShadowFollowsTheUpdateRow`;
a corner of a part counts as inside when it is 1 pt inside the radius's circle in a corner square, a conservative stand-in
for the continuous curve), and so do the accounts panel's one-line cards and its add button, closed and with a card open
(`PanelShapeTests.theCompactCardsSitInsideTheClipAndTheShadowFollowsAnOpenCard`). Both panels' fits change the height
through `setFrame(_:display:animate:)`, so the shadow is cut again when the update's row comes while Zembil's panel is
open and when a compact card opens or closes, at every frame on the way; the two tests count it.

## The height

The panel is as tall as its content. While it is open a tab comes or goes, a problem with the shortcut, an update or the
accounts' line appears: the parts under it make room on a spring, what is new fades in, and the panel's bottom edge moves
with them (fix/panel-motion). It is the accounts panel's own movement, through the same code (`PanelMotion`, AccountViewKit;
`docs/v2/accounts.md`, "The panel's height"): the edge and the parts are placed together at every frame, so the foot keeps
its distance to the edge (`HeightTests.theEdgeMovesWithTheParts`). At once with Reduce Motion and as the panel opens.

## The clicks' trace

Both panels write down every decision about a click, always (`MenuBarTrace`, AccountViewKit): the last 400 in memory, and
in the owner's run also `~/Library/Logs/Zembil/menubar.log`, turned over at 64 KB (the old one becomes `menubar.1.log`).
Agent runs (`--no-hotkey`) write no file unless `ZEMBIL_MENUBAR_LOG=<path>` names one in their own scratch; tests write
none. A line: wall time, panel (`zembil`/`accounts`), source (`global`, `local`, `action`, `resign`, `wait`, `esc`,
`open`), the event (kind, window number and class, event number, where on the screen in whole points `p=`, time),
whether the panel was open, where the pointer was (`at=`), for a global press the own item's button on the screen
(`item=x,y,wxh`, when known), the decision, e.g.

```
2026-12-18 16:02:11.418 zembil global lDown win=16603(other) ev=3665 p=1215,1105 t=39.064 open=1 at=1215,1105 item=1200,1093,30x24 -> on its own item: the item's press decides
2026-12-18 16:02:11.426 zembil local lDown win=8812(NSStatusBarWindow) ev=0 p=1215,1105 t=39.074 open=1 at=1215,1105 -> on its own item: the item's action decides
2026-12-18 16:02:11.427 zembil action lDown win=8812(NSStatusBarWindow) ev=0 p=1215,1105 t=39.074 open=1 at=1215,1105 -> open: closes
```

`p=` of a global press against `at=` and `item=` shows at once whether the place rules saw the click where it was. No tab
title, account, path or typed text is ever in it; the points are screen coordinates. The words are a log's
(`MenuBarTrace.Decision`, between `l10n-scan` markers). In an agent run `ctl <target> zpanel trace` logs the memory's
lines.

Writing the file never takes Zembil down: it appends through a descriptor opened with `O_APPEND` and only with the calls
that report a failure as an error (`write(contentsOf:)`, `close()`). The old `FileHandle` calls (`seekToEndOfFile`,
`write(_:)`, `offsetInFile`) raise an Objective-C exception on a full disk, a file that may not grow or a bad descriptor,
which Swift cannot catch: the independent check ended a copy of them with "NSFileHandleOperationException … File too
large" (exit 134), and in the owner's run that would have been the terminal with its shells on the next click. A failed
write closes the file and leaves it for a minute (`retryDelay`, counted in `writeFailures`); the memory's lines go on.
The cap is the file's own size and the file is the path's (by inode), not this copy's handle: when two copies of Zembil
write the same log, one turning it over makes the other reopen the new file, so neither writes past 64 KB into
`menubar.1.log` nor turns it over a second time. Tests: `aFailingWriteNeverCrashesAndIsTriedAgainLater` (the descriptor
made read-only under the trace), `aFileThatCannotBeOpened`, `twoWritersShareTheCap`.

## Check by hand (the owner, after installing)

1. Click Zembil's item: the panel opens. Click it again: it closes and stays closed. Three, four quick clicks: open,
   closed, open, closed.
2. The same with the accounts' item (when the feature is on).
3. With one panel open, click the other item: the first closes, the second opens; click that item again: it closes.
4. With a panel open click the desktop, another app's window, another app's menu bar item: it closes; the item opens it
   again with one click.
5. A control inside the panel (a switch, a row): the panel stays open. Esc closes it.
6. On a second display: the item's copy there toggles the same way.
7. Corners, light and dark, Reduce Transparency and Increase Contrast on and off: round, no grey square around them.
   This is the deciding check for the corners: open the panel with a click (it has the keyboard then, the look the lane
   could not capture), light theme, and zoom on its bottom corners (⌃ scroll, or a screenshot).
8. If anything still misbehaves: `~/Library/Logs/Zembil/menubar.log` holds the last clicks' decisions; send its last
   lines.

## Agent runs and pictures

```sh
# in an agent run (--no-hotkey): the panel off every screen unless x y are given, never with the keyboard
ctl <target> zpanel open [x y] | close | toggle | outside | state | key down|up|left|right|tab|backtab|return|space|esc|cmd-q|cmd-t|cmd-comma | press N | render PATH | classic | trace
# the real panel window over plain white and dark backdrops, captured with its shadow (under the shared screen lock)
swift run zembilmenu-demo screen DIR [--theme dark|light|both] [--fill 0.5]
swift run zembilmenu-demo panel /tmp/p.png --theme dark|light --lang en|tr|de|… --tabs 0|3|12 [--accounts] [--account both|five|week|none] [--panes] [--shown] [--problem] [--contrast] [--transparency] [--chosen N] [--scale 2]
swift run zembilmenu-demo sheet DIR      # dark and light × en tr de × 0, 3, 12 tabs × without and with the accounts row, and the looks
                                         # (contrast, transparency, key problem, keys, a split's panes, weekly only, no account in en and ru)
swift run zembilmenu-demo describe --lang tr --tabs 3 --accounts
# pack9: the updater's row and the sounds' speaker, and the right click's classic menu on a plate
swift run zembilmenu-demo panel /tmp/p.png --lang tr --update ready|available|none [--version 0.3] --sounds on|off
swift run zembilmenu-demo menu /tmp/m.png --lang tr --theme dark|light [--update ready|available|none] [--sounds on|off] [--shown]
```

The classic menu is drawn by `ZembilClassicMenu.picture(of:dark:)` (moved from the app's `StatusMenu`, which `ctl preview
menu render` still uses): the system's menu cannot be drawn off screen, a plate like it stands in. The demo takes the
app's words (TerminalPreview, AgentPanelKit: they read `.module`) from the resource bundles `swift build` puts beside it,
in the language asked; the run of the app itself shows them in English whatever `-AppleLanguages` says.

`zpanel state` logs `zpanel open=… key=… opens=… reads=… frame=…` and the panel as text. The demo's accounts come from an
`AccountService` on `MemoryKeychain`, `FakeTransport` and `AccountStateFile(url: nil)`: never the real keychain, a Claude
file or the network.

## Tests

`swift test --filter ZembilMenuKitTests` (118 in 24 suites in feat/v2-pack9 with fix/v2-menubar-real-clicks merged; 96 in
17 on that branch alone with its check: `RealClicksTests`, `MenuBarWaitTests`, `CornerTests`; 71 in 13 before it, 47 in 10
before the first fixes): held keys (`HoldTests`), fading
(`FadingTests`), the item's copy on a second display, resign key during the item's press, the highlight taken again,
every active pane one click away, the accounts row with one window or none and in every language, the list's fades, the
header without the hint, Show and Hide symbols, the tiles' VoiceOver help, quiet keys (`PolishTests`); and from the
first round: toggle with a fake status bar (root cause), closing (elsewhere,
the other item, Esc once per press, right click and Control-click show the classic menu, resign key, item removed,
off-screen stays off-screen), the keyboard policy (taken on click, given back only to a visible window, none for a
script), keys (lines, Tab around, Return, Space, held Return, ⌘ keys, Esc left to the window, pointer without ring,
VoiceOver labels), inventory parity, the classic menu item for item, tab click routing, rows' words and marks, 12 tabs
scrolling in 8 rows, the accounts row only while the feature is on (fake service), its tones and its empty and
claude-swap words, live only while open, Turkish and English words, no word cut in any of the 20 languages, the height
under 700 pt with 40 tabs.

## Known limits

- The accounts row's percentages are read when the panel opens and when the service changes; a reset passing while the
  panel stays open does not move them (the accounts panel has its minute timer for that).
- The accounts row says "no limit" for a window the account does not have since the pack8 integration (above); the merge
  note's '–' is gone. `AccountsRowTests.aWindowTheAccountDoesNotHave` checks the line against the accounts' menu word for
  word, and `theAccountsRowFitsInEveryLanguage` draws the longest ("5 h no limit · week no limit") in all 20 languages.
- The fade, the held key and the copy's click were checked with fakes and off-screen pictures only; no real status item
  was clicked and no real keyboard was held. The real order of a click comes from the owner's clicks on a probe
  (2026-12-18); the replay tests copy it, but the fixed panels were not clicked for real by the lane (no pointer, no
  posted events): the owner's check above, and the trace, close that gap.
- The safety net's price, now small: a click on the item less than 0.35 s after a click that closed the panel at nearly
  the same place (within 12 pt, or on the item itself: the very edge of a neighbouring app's item, ⌘Tab with the pointer
  resting on our item) leaves it closed; the next click opens it. A click on the desktop, another window or another
  item further away opens it however soon.
- The key look's corners were not captured (it needs the owner's keyboard); the `--fill` stand-in reproduces the owner's
  picture on 60b971e and is round after the fix, but it only stands in: that the key look's glass drew in the corners is
  a hypothesis until the owner's check 7.
- Launch at login is not in this panel (the login lane puts it in Settings → Genel); the panel could show it later.
