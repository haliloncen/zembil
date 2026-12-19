# M0 · notch lane (Q6)

Branch `spike/m0-notch`, package `spikes/notch` (library `NotchIsland`, app `notch-spike`). Measured 2026-12-17 on macOS 27.3, Xcode 27.0, M3 Max, built-in display plus HP 24es.

## Q6: answer

**Yes**, with public AppKit API only. A visual overlap with long app menus remains (see Known problems).

| Part | Answer | Evidence |
|---|---|---|
| Geometry | yes | `safeAreaInsets.top` 32, auxiliary areas end at 771.5 and start at 956.5: notch 185 x 32 at x 771.5, menu bar 33 |
| Hit area only inside the notch | yes | Menu bar scanned every 2 pt with `NSWindow.windowNumber(at:)`: 0 points outside the click area are ours in idle, busy, dot and card |
| Menu bar stays clickable | yes at rest, no under an open card | Click area overlaps 0 of 26 items in idle, busy and dot. An open card (440 or 480 pt) covers whatever is under it, usually for 5 s |
| No activation, no focus change | yes | Real HID clicks on the notch, Evet and Hayır: front app, menu bar owner and AX focused element unchanged, `NSApp.isActive` false, no key window |
| 0 % idle CPU | yes | `top`, 60 samples: avg 0.00 %, max 0.00 %; CPU time 0:00.06 -> 0:00.06 |
| Fallback without a notch | yes | Capsule on the HP; status item in the main menu bar with `display plain` or `display 1` |
| Rebuild on screen change / wake | partial | Both observers run on simulated notifications. Real unplug, lid and sleep are owner steps |

## Commands

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd spikes/notch && swift build && swift test      # exit 0 / exit 0, 15 tests
"$(swift build --show-bin-path)/notch-spike" --no-hotkey
ctl notch state busy 66 tab=1 name=pnpm test
ctl notch state waiting tab=4 name=claude text=Bu komutu çalıştırayım mı?
ctl notch state done | state failed | clear [tab] | hover on|off | menubar | hittest | front | geometry
ctl notch display auto|notch|plain|<i>|plain<i>   # force a display or the capsule
ctl notch statusitem auto|always|off
ctl notch selftest click|yes|no                   # real click; moves the cursor and puts it back
```

## Numbers

- **Ears:** 54 pt on each side in busy and waiting (black run in the capture: 717.5 to 1010.5 = 293 pt). The collapsed done/failed dot uses 30 pt.
- **Two windows per display:** the drawing window ignores the mouse unless a card is open; a second window exactly over the notch takes clicks and hover.
- **Transparent pixels pass clicks through.** With fill alpha 0 the notch gets no clicks; with 0.01 it does. Idle therefore keeps a 1 % black rect over the camera housing (largest channel difference against no app: 2 of 255).
- **Level:** `.mainMenu+1` and `.statusBar` are both 25; `.mainMenu+3` is 27. Hit tests were identical. Chosen: 27, above the menu bar (24) and below `.popUpMenu` (101), so menus draw on top. The IME rule (candidate windows stay above us) comes from the plan; the level of a real IME window was not measured.
- **Status items are not layer-25 windows on 27.3:** `CGWindowListCopyWindowInfo` returns 0 of them. Item frames came from Accessibility instead.
- **WindowServer cost of an indeterminate ring** (share of one core, 8 s windows, two rounds, owner's own activity included):

| Ring | Round 1 | Round 2 |
|---|---|---|
| none (66 %, static) | 6.5 | 6.0 |
| Core Animation, full rate | 53.5 | 51.4 |
| Core Animation, capped at 15 fps | 54.4 | 43.0 |
| Core Animation, 12 discrete steps | 51.7 | 51.9 |
| timer, 4 steps/s (default) | 8.3 | 7.8 |
| timer, 8 steps/s | 9.6 | 10.0 |

  The timer runs used their own static baseline of 6.1 and 4.7. Our process stays near 0 % in every case.
- **Progress:** 50 one-percent updates cost WindowServer 1.12 s of CPU. The island redraws only when the whole percent changes.

## Corrections to earlier assumptions

- **The HP has its own menu bar** (30 pt) and `screensHaveSeparateSpaces` is true. A process without `NSApplication` reports false and a full `visibleFrame`, which is probably where the research value came from. The capsule sits centred in that bar.
- **Use `menuBarOwningApplication`, not `frontmostApplication`,** to find the visible menus: Tabby can be frontmost while another app's menus show.

## Differences from design B

- Done/failed shrink to a status dot with 30 pt ears; the mock keeps 54 pt ears with a duration.
- The tab name follows the card title, so the target of Evet / Hayır is visible.
- The key cap shows the configured key (`keyLabel`, default F2; F1 since 2026-12-18, and the app passes the live setting, docs/v2/hotkey.md).
- The glyph does not glide between states, and an indeterminate ring shows no elapsed time.

## Known problems

1. **Ears can cover the end of a long menu.** Chrome's "Yardım" spans x 664 to 726 and the ear starts at 717.5. The click still reaches the menu, but its right end is hidden.
2. **The question is cut to one line** (about 45 characters in the card). Approving a command that is not fully visible is unsafe; M2 needs the full text or a second line.
3. **Evet / Hayır carry only the tab id.** If the question changes just before the click, the answer goes to the new one. Add a question id before wiring this to real agents.
4. Cards cover menu bar items while open.
5. Not exercised: hover with a real pointer (including the gap between capsule and card), full-screen Spaces, real sleep, unplugging, the status item's menu.
6. `MenuBarProbe` uses Accessibility. Keep it out of the App Store target.

## Screenshots

`<scratch>/m0/notch/final/all.png` (notch states) and `all-hp.png` (capsule), `…/shots/s3.png` and `s3-mb.png` (forced capsule, status item). Not in git.

## Sahip kontrol listesi

- [ ] İmleci çentiğin üstüne getir: çentik hafifçe büyümeli, çekince kaybolmalı.
- [ ] İş çalışırken çentiğin üstüne gel: çalışan işlerin listesi açılmalı.
- [ ] HP'de kapsülün üstüne gel, sonra aşağıdaki karta in: kart kapanmadan kalmalı.
- [ ] Chrome öndeyken "Yardım" menüsüne tıkla: kanat görünürken de açılmalı.
- [ ] Bir uygulamayı tam ekran yap: çentik durumu görünmeli, menü çubuğu normal inmeli.
- [ ] HP'nin kablosunu çıkar ve tak: ada doğru ekranda ve doğru yerde kalmalı.
- [ ] Kapağı kapatıp HP ile çalış: durum kapsülde ve menü çubuğu öğesinde görünmeli.
- [ ] Mac'i uyut ve uyandır: çentik tıklamaya yanıt vermeli.
- [ ] Menü çubuğu öğesinin menüsünü aç: sekmeler ve Evet / Hayır çalışmalı.
- [ ] Bir metin alanına yazarken çentiğe tıkla: yazmaya aynı yerde devam edebilmelisin.
