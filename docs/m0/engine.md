# M0 lane report: engine

Written 2026-12-17 19:40 on branch `spike/m0-engine`. Code commit: `be932d1` (this report is the commit after it).
Machine: M3 Max, macOS 27.3 (26C62), Xcode 27.0, Swift 6.4.

Paths below: `$W` = this worktree, `$S` = a scratch folder (not in git), `ctl` = `tools/ctl/.build/release/ctl`.

| Build step (final source) | Exit code |
|---|---|
| `swift build` | 0 |
| `swift test` | 0 (39 tests: 31 + 5 + 3) |
| `swift build -c release` | 0 |

Errors: none. One deprecation warning, in vendored code (`Surface/TerminalSurfaceView.swift:29`, `onChange(of:perform:)`).

## Q1. Does libghostty-spm link and run here? Yes

- Pinned exact: `libghostty-spm` 2.2.2026121401 (binary `upstream.e92100b9874c`), `DisplayLink` 3.0.2. Neither Zig nor the Metal Toolchain was used.
- The accessory app shows one non-activating `NSPanel` with a live, rendered surface. After `show` the log says `key=false appActive=false`.
- PTY resize reaches the shell: `stty size` gave 27x105, then 21x81 after the panel was made smaller.
- Screenshot: `$S/shots/q1-panel-1tab.png`.

```
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd $W/spikes/engine && swift package resolve && swift build -c release && swift test
.build/release/EngineSpike --no-hotkey --tabs 1 --theme black
ctl engine show
```

### Issue #128 (deadlock when the wakeup ticks inline)

Fixed in code and covered by unit tests. **The original deadlock was not reproduced**, before or after the change.

- The wakeup callback is a module-level function that the wrapper passes to `ghostty_app_new`, so it cannot be replaced from outside. The wrapper source is therefore vendored as `GhosttyTerminalFixed` (MIT); see its `PATCHES.md`.
- Every wakeup now goes through `TerminalWakeupGate.schedule`: at most one queued tick, always on a later main-queue turn, never inline.
- Surface close and the clipboard confirmation also wait for the next main turn.
- Later patches (PATCHES.md) add, among others, ⌘V of a picture: with no text on the pasteboard and Claude Code in front the
  wrapper presses Ctrl+V instead of a paste that would write nothing (`docs/v2/paste.md`).
- `WakeupNeverInlineTests` covers three cases: a wakeup inside a draw waits, many coalesce into one, and a wakeup during a tick is not lost. They test the gate, not libghostty itself.
- About 2 GB of output through the visible surface ran without a hang.

## Q2. Side channel and Claude Code. Yes, with one gap

### Channels

Seen with our own PTY and zsh integration: OSC 7, 133 A/B/C/D (exit codes 0, 1, 7), 9;4, 9, 777, BEL and 7501. Bytes are forwarded unchanged.

| Event | Our scanner | libghostty's own callback |
|---|---|---|
| 133 D (exit code), OSC 7, title, 9;4, BEL | yes | yes |
| OSC 9 | yes | yes |
| OSC 777 (sent right after OSC 9) | yes | **not delivered** in that one test |
| OSC 7501 | yes | no |

`OSC 7501 ; ?` gets exactly one reply, ours, and it arrives before libghostty's DA1 reply (`ctl engine query7501 FILE`).

### Claude Code 2.1.351

One session, run in the headless `EngineProbe` harness, **not** in the rendered surface. Started as `claude --permission-mode default` with every `CLAUDE*` and `LC_*` variable removed. Claude sent `OSC 7501 ; ?`, we replied, and it then sent these records:

| Second | Record |
|---|---|
| 3.1 | `blocked`, kind=permission, app=claude-code, "trust this folder" |
| 25.1 | clear, then `idle` |
| 25.4 | `blocked`, "dialog open", no kind (a one-time autocompact notice) |
| 55.0 | `idle` |
| 66.0 | `working` |
| 67.6 | `working`, "Showing current date and time" |
| 70.0 | `done` |
| 88.0 | clear (on `/exit`) |

### Answer keys

- Trust dialog: the highlighted default was **"No, exit"**. Down (`1b 5b 42`) then Enter (`0d`) accepted it. A blind Enter would have refused.
- **Not observed: the tool-permission prompt.** `date` ran without asking, even in default mode, and the task allowed one session only. Its accept-once and reject keys are therefore unverified. Claude's keybinding docs say Enter confirms, Escape rejects, and y/n are unbound by default since v2.1.280.
- `EngineTab.press(_:)` sends keys through libghostty's encoder. Bytes captured in the app:

| Key | Normal mode | Kitty keyboard mode (`CSI > 1 u`) |
|---|---|---|
| enter | `0d` | `0d` |
| escape | `1b` | `1b 5b 32 37 75` |
| up / down | `1b 5b 41` / `1b 5b 42` | same |
| 1 | `31` | `31` |

Claude queries the kitty protocol at startup, so use `press`, not raw bytes.

## Q3. Memory, throughput, live theme. Measured

### Memory

Release build, final source, 900x520 pt panel on a 2x display, one visible tab, the others reported hidden. RSS from `ps`, footprint from `/usr/bin/footprint`. Shells are separate processes and not included.

| State | RSS | phys_footprint |
|---|---|---|
| 1 tab, panel never shown | 40 MB | 14 MB |
| 1 tab, visible | 49 MB | 277 MB |
| 10 tabs, visible | 61 MB | 299 MB |
| 20 tabs, visible | 76 MB | 325 MB |
| 20 tabs, panel hidden, after about 2 GB of output | 151 MB | 102 MB |

- **Use the footprint for comparisons.** RSS leaves out most of the GPU memory, so it makes us look better than we are.
- Each extra hidden tab costs about 2.5 MB of footprint and 1.4 MB of RSS.
- Showing the panel adds about 263 MB, nearly all tagged as graphics. What allocates it was not investigated.
- Footprint reached 405 MB right after a 50 MB print; the process peak seen was 514 MB.
- The login and zsh processes of 20 tabs add 283 MB of RSS in total.
- Tabby on this machine at the time: 914 MB RSS and about 1.18 GB footprint, summed over its 5 processes. Its tab count was not checked, so this is a rough reference.
- Idle CPU (20 tabs, `top`, build 333beda): 0.0% hidden, 0.2 to 0.4% visible.

### Printing 50 MB (52,428,800 bytes) through the visible surface

| Method | Result |
|---|---|
| zsh `time cat`, base64 file, 3 runs (final build) | 0.377, 0.386, 0.383 s (130 to 133 MiB/s) |
| zsh `time cat`, seq file (final build) | 0.404 s (124 MiB/s) |
| `ctl engine bench`, waits until parsed (build 333beda) | base64 0.309 and 0.391 s, seq 0.408 s |

- `time cat` stops when `cat` has written everything; up to 4 MB may still be waiting to be parsed.
- The `bench` log says "MB/s" but divides by 1,048,576, so it is MiB/s.
- **The main thread is blocked in `ghostty_surface_draw` for about a third of the time under sustained output** (284 of 861 samples, 225 of them in Metal's `waitUntilCompleted`). Animation smoothness during heavy output was not measured.

### Theme and opacity at runtime

Same surface, no restart, through `ghostty_app_update_config`. Sampled 40 pt from the bottom-right corner (build 333beda).

| Step | Backdrop | Expected | Measured |
|---|---|---|---|
| black, 1.0 | white | 0,0,0 | 0,0,0 |
| navy `0b1e3f`, 1.0 | white | 11,30,63 | 11,30,63 |
| navy, 0.5 | white | 133,143,159 | 133,142,159 |
| black, 0.8 | white | 51,51,51 | 51,51,51 |
| black, 0.8 | black | 0,0,0 | 0,0,0 |
| black, 1.0 again | black | 0,0,0 | 0,0,0 |

Commands: `ctl engine theme navy`, `ctl engine opacity 0.5`, `ctl engine backdrop ffffff`. Screenshots: `$S/shots/panel-navy-op05.png`, `$S/shots/px-*.png`.

## Wiring it into the preview

```swift
let controller = EngineAppearance.makeController(theme: .navy, opacity: 0.85)   // one for all tabs
let dir = try ZshIntegration.install(in: ZshIntegration.defaultDirectory)       // before every spawn
let tab = try EngineTab(controller: controller, launch: .loginZsh(integrationDirectory: dir))
container.addSubview(tab.view)      // the surface appears once the view is in a window with a size
tab.onEvent = { event in }          // SideChannelEvent, on the main thread
tab.isSurfaceVisible = isSelected && panel.isVisible
tab.press(.down); tab.press(.enter) // answers from the notch
```

- Set `isSurfaceVisible` to false while the panel is hidden, not only for background tabs.
- `tab.statusStore` holds the 7501 records; `tab.workingDirectory` and `tab.lastExitCode` follow OSC 7 and 133 D.
- Show the notch's "Evet" only for `kind=permission`, and do not assume "yes" is the highlighted option.

## Known problems

1. A shell's own exit code is lost: `exit 3` was reported as 0, because `login` sits in between. Exit codes of commands (133 D) are right.
2. The sandbox is untested here. `forkpty` plus `/usr/bin/login` has only run unsandboxed; `spike/m0-sandbox` covers that.
3. Private API: `nm -u` on the arm64 library lists no `CGS`, `SLS` or `CPS` symbols. That does not cover every kind of private API use and does not prove App Store acceptance.
4. The vendored wrapper has to be re-patched on every upgrade until upstream fixes #128.
5. Keyboard focus (`show key`), real typing, dead keys, the mouse and copy-on-select were not tested; they are in the checklist.

## Sahip için kontrol listesi

Hazırlık: `EngineSpike --no-hotkey --tabs 1` çalıştır, sonra `ctl engine show key` ile paneli klavye odağıyla aç. Klavye düzeni: Türkçe Q (PC).

- [ ] Option+Q'ya bas: `@` çıkmalı.
- [ ] Option ile `#`, `$`, `{`, `[`, `]`, `}`, `\`, `|` ve `€` karakterlerini yaz: başka uygulamalardakiyle aynı çıkmalı.
- [ ] `^` ölü tuşuna, sonra `a`'ya bas: `â` çıkmalı.
- [ ] `¨` ölü tuşuna, sonra `u`'ya bas: `ü` çıkmalı.
- [ ] `~` ölü tuşuna, sonra `n`'ye bas: `ñ` çıkmalı.
- [ ] `^` ve `~` tuşlarından sonra boşluğa bas: işaretin kendisi çıkmalı.
- [ ] `ğ ü ş ı ö ç` ve `Ğ Ü Ş İ Ö Ç` yaz: hepsi doğru görünmeli.
- [ ] Türkçe harfleri Backspace ile sil: her basışta tek harf silinmeli.
- [ ] Fareyle bir metin seç, başka bir uygulamada Cmd+V yap: seçilen metin yapışmalı.
- [ ] Başka bir uygulamadan Türkçe metin kopyala, panelde Cmd+V yap: bozulmadan yapışmalı.
- [ ] Panelde `claude` aç, izin isteyen bir komut çalıştır: hangi seçeneğin vurgulu geldiğini ve Enter ile Esc'in ne yaptığını not et.
- [ ] Bitince `ctl engine quit` çalıştır.
