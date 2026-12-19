# M0 · panel lane (Q4, Q5)

Measured 2026-12-17, 19:18–19:42, on the built-in 120 Hz display (screen 0) and the HP 24es at 60 Hz (screen 1). macOS 27.3, Xcode 27.0, Swift 6.4. Liquid Glass tint: `defaults read -g NSGlassTintAmount` = 0.5. Dark mode.

Code: `spikes/panel/` (`PanelKit` library, `panel-spike` test app, `panel-measure`). Captures and raw logs: `<scratch>/m0/panel/` (not in git; they may show the owner's windows).

## Answers

| # | Question | Answer |
|---|---|---|
| Q4 | Panel over other apps, previous app stays frontmost, keys reach our view | **Yes** |
| Q5a | Text legible at 0.6 / 0.7 / 0.8 / 0.85 over white and black | **Yes from 0.7 up** (≥ 7:1 in every mode with blur). Glass at 0.6 over white: 6.45 |
| Q5b | Does glass follow a transformed layer? | **Yes**, glass and visual effect both |
| Q5c | WindowServer CPU: glass vs visual effect vs opaque | **No difference** (about 44–46 % while moving). Blur costs 7–11 points of GPU during the animation |
| Q5d | 120 Hz pacing | **Partial**: no-key shows clean; a show that takes the keyboard has one late frame in most runs |

Suggested default: `vev` at 0.8 (9.6:1 over white, same cost as glass), as design B has it. Glass works too; that is a matter of taste.

## Q4 · non-activating panel

`scripts/q4.sh 0`. Frontmost app was read inside the app (`NSWorkspace`) and, in the second run, also outside it (`lsappinfo front`).

| Step | Frontmost | Panel key | First responder |
|---|---|---|---|
| before show | Finder | no | – |
| 400 ms after show | Finder | yes | terminal view |
| after synthetic keys | Finder | yes | terminal view, typed `m0` |
| non-key, still visible | Finder | no | terminal view |
| after hide | Finder | no | – |

- The first run gave the same result with Tabby in front.
- Synthetic keys: this shell was already trusted (`AXIsProcessTrusted` = true); nothing was requested. Shift went first, characters only after Shift had reached our view.
- **`NSApp.isActive` becomes `true` while the panel is key**, although another app stays frontmost. Do not use it, or `didBecomeActive`, to decide whether the app is in front.

## Q5 · legibility

`scripts/legibility.sh white|black 0`, then `scripts/contrast-table.py <leg> 0`. WCAG contrast of #cacaca text in Fira Code 14. Background = median of a blank span; text = the 1 % of pixels farthest from it.

White behind the sheet:

| Mode | Panel | 0.6 | 0.7 | 0.8 | 0.85 |
|---|---|---|---|---|---|
| glass | key | 6.45 | 7.52 | 8.68 | 9.27 |
| glass | non-key | 6.86 | 7.85 | 8.91 | 9.39 |
| visual effect | key and non-key | 8.27 | 8.99 | 9.62 | 9.98 |
| no blur (baseline) | key | 3.17 | 4.43 | 6.06 | 7.19 |
| opaque | key | 10.99 | 10.99 | 10.99 | 10.99 |

Black behind the sheet: 10.4 to 11.8 in every mode.

- Both glass placements (terminal as `contentView`, glass as a sibling below) gave identical numbers. Glass does not change the text colour.
- Bright picture behind (`scripts/mixed.sh`, design B light mock), at 0.8: glass 8.68, visual effect 9.73, no blur 6.16. The sampled part of that picture is fairly even, so this is closer to "bright" than to "busy".
- These are plain foreground numbers. Dim ANSI colours (for example #313131) stay far below 7:1 in any mode and need a minimum-contrast setting.
- Reduce Transparency (simulated in the app): opaque, 10.99. Increase Contrast (simulated), user opacity 0.7: raised to 0.92 plus a stronger border, 10.1.

## Q5 · glass during the animation

`scripts/follow.sh 0`, then `scripts/follow-analyze.py <follow>`. A black/white checker sits behind the sheet. Luminance stdev is 0.5 where the checker is crisp and near 0 where it is blurred.

| State | Inside the scaled sheet | Full-size area it no longer covers |
|---|---|---|
| glass, held at 0.5 | 0.018 | 0.499 |
| glass, held at 0.7 | 0.010 | 0.497 |
| glass, in flight at 0.61 (12x slow motion) | 0.007 | 0.333 (sheet kept moving during the capture) |
| visual effect, held at 0.5 | 0 | 0.499 |
| no blur (control) | 0.5 | 0.5 |

So the window stays at a fixed size and only the sheet's layer is scaled and moved. The fallback (window origin plus alpha) exists as `anim window`, but is not needed.

## Q5 · cost

`scripts/cost.sh <tag> <modes>`, then `scripts/cost-table.py`. `top` with 1 s samples, GPU from ioreg "Device Utilization %". Medians of runs g1 and g2; the owner was using the Mac, so a few points are noise. Baseline with the panel hidden: WindowServer 5 %, GPU 0 %.

| Mode | WS idle | WS animating | WS scrolling | GPU animating | GPU scrolling |
|---|---|---|---|---|---|
| glass | 5.4 / 7.3 | 43.3 / 46.0 | 45.2 / 45.1 | 30 / 30 | 60 / 60 |
| glass as sibling | 6.0 / 5.0 | 44.7 / 45.4 | 45.9 / 46.6 | 29 / 32 | 60 / 57 |
| visual effect | 5.4 / 4.7 | 44.9 / 45.6 | 44.5 / 46.4 | 29 / 28 | 59 / 59 |
| opaque | 4.7 / 6.7 | 44.4 / 45.5 | 46.1 / 46.8 | 22 / 21 | 61 / 60 |

- "Animating" is show and hide back to back without a pause; "scrolling" redraws the whole placeholder 120 times a second. Both are worst cases.
- The GPU figure for scrolling comes mostly from the placeholder's CPU-drawn bitmap. Measure it again with the Metal engine.
- GPU percentages are not corrected for clock speed.

## Q5 · frame pacing

`scripts/pacing.sh 0`, `scripts/keyloop.sh`. Intervals are display-link callbacks in our process, not photons on the screen.

- Built-in display, without taking the keyboard: 15 shows and 15 hides, 1410 intervals, all 8.33 ms, none late. Display-link default, 80–120 and 120 fixed behave the same.
- **Shows that take the keyboard (`makeKey`, the real case): 10 of 15 had a late frame (longest 14.2 ms); the same loop without the keyboard had 0 of 15.** Across all scripted key shows before that it was 18 of 36, longest 20.8 ms; some of those overlap with the test app's own logging. Cause not found. One suspect is the placeholder redrawing in full when it gains focus.
- HP display: 60 Hz, 16.67 ms, none late (longest interval 22 ms).
- Time to 99 % of the travel: show 217–226 ms, hide 239–240 ms. The spring's invisible tail ends at about 440 and 357 ms.
- Interruption (show, hide, show): position and velocity carry over, no jump (`retarget` lines in the log).

## Screens

`scripts/screens.sh`. "Auto" opened on the display with the pointer (built-in). The HP display was tested only by forcing it.

| Display | Menu bar | Üst | Orta | Tam |
|---|---|---|---|---|
| Built-in | 33 pt, notch 185 x 32 | 1704 x 704 at y 45 | 1226 x 744 | 1704 x 1060 |
| HP 24es | **30 pt, it has its own** | 1896 x 684 at y 42 | 1366 x 724 | 1896 x 1026 |

The contract says the HP display has no menu bar; it does. `NSScreen.visibleFrame` shows this only inside a running `NSApplication`; a bare command-line probe returned the full frame.

## Fixed on the way

- Glass plus the system window shadow leaves a broken dark outline at the corners. Glass draws its own shadow, so the system shadow is off in glass modes, and the window is 12 pt larger at the sides and below.
- The content view must redraw when the preset or screen changes, or the old bitmap stays and rows shift by 40 pt.

## Known problems

- Late frame on key shows (above). Measure again in the preview with the engine view.
- Changing the preset jumps to the new size; design B animates it.
- Rows under the tab capsule are only faded. Design B also blurs them, so a trace of text shows behind the tabs.
- The sheet's content is scaled during the drop, design B uncovers it with a mask. Text fades in late, which hides most of it.
- `+`, split and settings only call back. Tab dragging, closing and overflow are not built.
- Not tested: full-screen Spaces, real keyboard, mouse clicks on the controls, unplugging a display, sleep and wake, light theme, a busy high-contrast desktop.

## Commands

`scripts/app.sh start|stop`, then `ctl panel <cmd>`: `show [nokey]`, `hide`, `toggle`, `quit`, `backdrop glass|glass-sibling|vev|opaque|clear`, `opacity 0.8`, `preset ust|orta|tam`, `screen auto|0|1`, `key 0|1`, `material …`, `a11y rt|ic|rm 1|0|auto`, `anim transform|window`, `animscale 12`, `freeze 0.5`, `fps default|80,120,120`, `loop 15 [key]`, `scroll 1|0`, `backplate white|black|checker|image <path>|off`, `tab 3`, `posmenu 1|0`, `shadow on|off`, `keytest`, `q4`, `screens`, `state`.

## Sahip denetim listesi

- Tam ekran bir uygulamanın üstünde paneli aç; görünüyor ve yazı alıyor mu?
- Panel açıkken Türkçe Q ile yaz: ığüşöç, @, #, ölü tuşlar (^ ¨ ~).
- Paneli gizle; yazı hemen önceki uygulamaya gidiyor mu?
- Fareyi HP ekranına götürüp paneli aç; orada mı açılıyor?
- Sekmelere, + düğmesine ve konum menüsüne tıkla; öndeki uygulama değişmeden çalışıyor mu?
- Kendi masaüstünde cam ile bulanıklığı karşılaştır, beğendiğini seç.
- Sistem Ayarları'nda "Saydamlığı azalt"ı, sonra "Kontrastı artır"ı aç; panel anında değişiyor mu?
- Panel açıkken HP ekranının kablosunu çıkar; panel kalan ekrana taşınıyor mu?
