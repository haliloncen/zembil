# Pictures

The documentation's and the homepage's pictures, drawn by the app's own demo tools from made-up data (never the real `~/.claude`, keychain or
network). A page shows a picture once its file is in `public/img/docs/`; until then the picture is left out, so pages
build without them. `npm test` checks every picture a page shows: the file is there, at most 120 KB, drawn at half its
pixel size (pictures are 2x), loaded lazily, with alt text; and every picture the Markdown names is listed here.

- **Per language** (the picture shows the app's words): `public/img/docs/<lang>/<id>.webp`, one file per site language
  (`en`, `tr`, `de`, … as in `src/i18n/locales.mjs`). A page asks for `/img/docs/en/<id>.webp`; on a page in another
  language the build swaps in that language's folder; where that language has no file yet, the English one is shown.
- **Neutral** (no words): `public/img/docs/<id>.webp`, one file for every language.
- **Light and dark**: put `<id>.light.webp` beside `<id>.webp` and light pages show it instead.
- **The settings window** (2026-12-19): the settings pictures are the window the app draws off screen, every section in
  all 20 languages, dark and light.

## Making them

How the current pictures were made, picture by picture: `tools/docs-pictures/README.md` (kept out of `public/` so it is
not published).

In the app repository (`preview/`), with `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`:

- Build once: `swift build -c release` in `preview/` and in `tools/ctl/`. The commands below write `swift run <demo>` for
  short; `.build/release/<demo>` is the same. `ctl` is `tools/ctl/.build/release/ctl`.
- Language: add `-AppleLanguages '(<code>)'` to the demo (the app's codes: `pt-BR`, `zh-Hans`, `zh-Hant` for the site's
  `pt-br`, `zh-hans`, `zh-hant`; the others are the same). `zembilmenu-demo` takes `--lang <code>` instead,
  `agents-demo` both `--locale <code>` and `-AppleLanguages`.
- Most demos draw off screen and need nothing else. The two marked **on screen** show a window: only while holding the
  shared screen lock (see the app's `docs/v2.md`), captured with `screencapture -x -R x,y,w,h` from the window's frame
  that `ctl <target> state` prints, then quit.
- Into WebP, at most 1400 px wide (700 pt on the page) and 120 KB:
  `magick OUT.png -resize '1400x>' -quality 80 -define webp:method=6 public/img/docs/<lang>/<id>.webp`
  (lower `-quality` until it fits; crop with `-crop WxH+X+Y +repage` first where a line below says so).

## The list

| Id | Kind | Pages | How |
|---|---|---|---|
| `tour-first` | per language | first-launch | `swift run tour-demo render OUT.png task=toggle greet mascot=bat size=980x560` |
| `settings-shortcuts` | per language, light too | global-key | `swift run settings-demo --window-pictures DIR` (the settings window off screen at 2x, on a made-up desktop; every section in all 20 languages, dark and light, named by the app's codes, e.g. `pt-BR-dark-3-shortcuts.png`; the language comes from the name, `-AppleLanguages` has no effect), then `DIR/<code>-dark-3-shortcuts.png` is `<lang>/settings-shortcuts.webp` and `DIR/<code>-light-3-shortcuts.png` is `<lang>/settings-shortcuts.light.webp` (2026-12-19, feat/v2-pack9 a13547f) |
| `settings-panel` | per language, light too | panel | as `settings-shortcuts` with `2-panel`; redrawn for 1.0.4 (2026-12-25) with the three answers under When you switch to another app |
| `settings-appearance` | per language, light too | themes, homepage | as `settings-shortcuts` with `1-appearance` |
| `settings-notch` | per language, light too | notch | as `settings-shortcuts` with `4-notch` |
| `settings-general` | per language, light too | settings | as `settings-shortcuts` with `8-general` |
| `settings-sounds` | per language, light too | sounds | as `settings-shortcuts` with `5-sounds` |
| `settings-smart-links` | per language, light too | smart-paths | as `settings-shortcuts` with `6-smartLinks` |
| `settings-accounts` | per language, light too | claude-accounts | as `settings-shortcuts` with `7-accounts`, redrawn for 1.0.3 (2026-12-25) with how long each login lasts (debug build): `settings-demo --window-pictures DIR <code>-dark-7-accounts <code>-light-7-accounts` for the 20 codes (only the named pictures are drawn). The section at the window's first size with the account cards on top, right under Account switching: Work (active), Personal and Spare (signed out) with `work@company.example`, `me@personal.example`, `spare@personal.example`, then Save current login, Sign in another account, Change order…, Show in menu bar. The window is cut where its scroll view is at that size, so the label under the switches ("Menu bar shows") is cut in half at the bottom edge; it is left so, like the app shows it, and not cropped (the window's corners would go). In `es` the signed-out card's Volver a iniciar sesión takes a line of its own, so the cards are taller and Show in menu bar falls below the edge: only the switches' tops show, and the `es` alt text ends at Cambiar el orden…. The Auto-switch card (Next account, Go back to priority, the 5-hour and weekly lines) is in no picture now: settings-demo draws only the section's top, with no scroll offset; adding one is open work, and the rules part of claude-accounts gets its picture back then. It replaces `accounts-settings` (`accounts-demo cards`, the agents dashboard's accounts section, which the app no longer has) |
| `tabs-strip` | neutral, light too | tabs | `swift run tools-demo tabs OUT.png`: the dark half is `tabs-strip.webp`, the light half `tabs-strip.light.webp` |
| `resources-card` | per language, **on screen** | tabs | `swift run tabs-demo &`, then `ctl tabs run "sample open; scene 0 busy; card 0; show"`, capture the window, `ctl tabs quit` |
| `split-layout` | neutral, **on screen** | splits | `swift run split-demo --zdotdir DIR &` (DIR: a folder with an empty `.zshrc`), `ctl split split root right`, `ctl split split 2 down`, `ctl split show`, capture the window, `ctl split quit` |
| `smart-list` | per language | smart-paths | `swift run smart-demo --theme dark &`, then `ctl smart list`, `ctl smart render OUT.png`, `ctl smart quit` |
| `smart-card` | per language | preview-card | `CFFIXED_USER_HOME=FAKEHOME swift run smart-demo --theme dark --files FAKEHOME/projeler/katalog &` (FAKEHOME: an empty folder, so the card's title reads `~/projeler/katalog/…`), then `ctl smart cmd 1`, `ctl smart render OUT.png`, `ctl smart quit` (2026-12-19: the card as wide as the file, the wrap-lines button before ✕) |
| `island-tools` | per language | notch | `swift run tools-demo island OUT.png` |
| `capsules` | neutral | notch | `swift run mascot-demo --capsules OUT.png` |
| `mascot-cast` | neutral | notch | `swift run mascot-demo --cast OUT.png` |
| `mascot-menu` | per language | notch | `swift run mascot-demo --menu OUT.png` |
| `tool-marks` | neutral | ai-agents | `swift run tools-demo marks OUT.png`, cropped to the 32 pt marks on dark |
| `agents-summary` | per language | agents-dashboard | `swift run agents-demo render OUT.png --size 980x640 --tools 5 --tab summary --locale <code>` |
| `agents-claude` | per language | agents-dashboard | `swift run agents-demo render OUT.png --size 980x640 --tools 5 --tab claude --locale <code>` |
| `accounts-list` | per language | claude-accounts | `accounts-pictures panel OUT.png --theme dark --scene list --accounts 4 --expand 1` (the homepage's `demopkg`: accounts-demo with neutral addresses, `work@company.example` and `me@personal.example`; redrawn for 1.0.3 (2026-12-25) with how long each login lasts) |
| `accounts-history` | per language, light too | claude-accounts | `swift run accounts-demo history OUT.png --theme dark` (the panel's History page over a made-up night of Work, Personal and Spare; `--theme light` for `accounts-history.light.webp`; 2026-12-19, feat/v2-pack9 cfd0cd9) |
| `accounts-menubar` | per language | claude-accounts | `swift run accounts-demo menubar OUT.png --theme dark` |
| `menu-panel` | per language | menu-bar | `swift run zembilmenu-demo panel OUT.png --theme dark --lang <code> --tabs 3 --accounts --sounds on --update none` |
| `menu-classic` | per language | menu-bar | `swift run zembilmenu-demo menu OUT.png --theme dark --lang <code>` |
| `menu-update` | per language | updates | `swift run zembilmenu-demo panel OUT.png --theme dark --lang <code> --tabs 3 --update ready --version 1.0.1 --current 1.0.0` |
| `about-updates` | per language | updates | `swift run about-demo &`, then `ctl about render OUT.png`, `ctl about quit` |

Never run `agents-demo measure` for these: it reads this Mac's real agent files.


## The homepage

The homepage shows the app's own pictures, not HTML imitations of it (2026-12-19): `public/img/home/<id>.webp` for every
language, `public/img/home/<lang>/<id>.webp` where the picture has words (the page falls back to the shared one), and
the docs' settings, sounds, menu and strip pictures above where they fit (`src/data/pictures.ts`). The same rules hold:
2x, shown at half the pixels, at most 120 KB, lazy (the hero shows the trailer's poster since 2026-12-19, not a picture
of the app), alt text in the page's language. The tools the
lines below name are in `tools/home-pictures/` (README there). Built from the app's `feat/v2-pack9` a13547f, debug
build (`.build/out/Products/Debug`); `accounts-pictures`, `smart-pictures`, `tabs-pictures` and `split-pictures` are
four of its demos with the site's own sample words (`tools/home-pictures/demopkg`, nothing of the app changed);
`HOME` and `CFFIXED_USER_HOME` set to an empty folder; per-language runs pass `-AppleLanguages '(<code>)' -AppleLocale
<locale>` (`en_US`, `tr_TR`, `pt_BR`, `zh_CN`, `zh_TW`, …) and save into the site's lower-case folder. No picture is
retouched: what the app draws is what the page shows.

| Id | Kind | Sections | How |
|---|---|---|---|
| `tabs-split` | per language, **on screen** | tabs | `hero/drop-all.zsh OUTDIR`: `split.zsh drop` per language (`split-pictures`, its Info.plist linked, so the drop label is in the page's language): two panes, `git log`, `git diff --stat`, `pnpm test`, wait 3 s, `ctl split drop 2 bottom`, captured under the lock (about 8 s each); a capture that shows the resize grip (it follows the owner's real pointer; `hero/grip.py`) is taken again, up to three times. The percent is the app's (`68%`, `68 %`, `%68`). `-resize 2360x -quality 86`; nothing is painted |
| `running-card` | per language, **on screen** | running | `hero/res-all.zsh OUTDIR`: `tabs-pictures --size 760x460 &` (demopkg: tabs-demo with an English page behind the glass and the first tab called `catalog`), `ctl tabs run "close 4; close 3; title 1 cargo build; status 1 none; status 2 none; scene 0 busy; scene 1 heavy; scene 2 split"`, under the lock `ctl tabs run "card 0; show"`, wait 3 s, capture, `hide`, `quit` (about 5 s); `-crop 1248x718+0+0` (the strip's first three tabs and the card), `-quality 86` |
| `tabs-strip` | neutral, light too | running | the docs' `tabs-strip` (above), unchanged |
| `marks/<mark>` | neutral | running | `tools-demo marks OUT.png`; each 32 pt mark on the dark band cut `-crop 72x72+(80+184*i)+625` (i: agent 0, package 1, container 2, branch 3, remote 4, tests 11, cluster 12, pencil 13), its ink turned into alpha (`-colorspace gray -fx '(u-0.0941)/(0.93-0.0941)'`), lossless WebP; the page uses them as CSS masks in the text colour |
| `paths-marks` | neutral | paths | `smart/paths.zsh <code> <locale> OUTDIR` (`smart/paths-all.zsh` for all): `smart-pictures` (demopkg: smart-demo with an English sample project, a book catalog, and an English Claude Code session) `--theme dark --size 1000x560 --files HOMEDIR/projects/catalog`, `HOME` and `CFFIXED_USER_HOME` an empty folder; `ctl smart cmd 11` (the https link: only the mark, no card), `ctl smart render OUT.png`. Terminal text only, in English, no words of the app's UI: the same in every language (compared: identical in en, tr, ja, hi); `-resize '1880x>' -quality 82` |
| `paths-card` | per language | paths | the same run: `ctl smart press close`, `ctl smart cmd 3` (`src/search/index.ts:45`), wait 1.5 s, `ctl smart render OUT.png` |
| `paths-folder` | per language | paths | the same run: `ctl smart press close`, `ctl smart cmd 7` (`db/migrations/`), wait 1.2 s, render (ages relative to the render time) |
| `paths-list` | per language | paths | the same run: `ctl smart press close`, `ctl smart list`, wait 1 s, render, `ctl smart quit` |
| `notch-working` | neutral | notch | `island-home OUT en` (islandpkg: NotchKit's `IslandPicture`, busy tab 1 `web`, Claude Code working, at rest, 600x200 over a made-up desktop with a 37 pt menu bar), `-quality 82`; identical in every language |
| `notch-waiting` | per language | notch | `island-home OUT <code>`, one process per language: tab 2 `api`, `Bash: pnpm db:migrate --env test`, Claude Code asks for permission, the card; `-quality 82` |
| `notch-done` | per language | notch | as `notch-waiting`: tab 3 `web`, `pnpm test`, 214 passed |
| `notch-failed` | per language | notch | as `notch-waiting`: tab 6 `core`, `cargo test`, 211 passed, 3 failed |
| `notch-list` | per language | notch | as `notch-waiting`: the hover list, tabs 1 `web` (Claude Code), 4 `infra` (`docker compose up`), 5 `web` (`pnpm test`, 40 %) |
| `notch-capsule` | per language | notch | as `notch-waiting`: a display without a notch, the capsule while Claude Code works (1920 pt screen, 30 pt menu bar) |
| `agents-tab-summary` | per language | agents | `agents-demo render OUT.png --alone --size 640x1400 --tools 5 --tab summary --locale <locale>`, `-crop 1280x1222+0+122 +repage -background 'srgb(23,23,23)' -gravity south -splice 0x24 -quality 82` (the empty top cut off, cut at the one row blank in every language, 12 pt of the dashboard's background added). Never `agents-demo measure` |
| `agents-tab-claude` | per language | agents | as `agents-tab-summary` with `--tab claude` |
| `agents-tab-codex` | per language | agents | as `agents-tab-summary` with `--tab codex` |
| `accounts-panel` | per language | accounts | `accounts-pictures panel OUT.png --theme dark --scene list --accounts 3` (demopkg: in-memory accounts Work, Personal, Spare with neutral addresses; no keychain, no network), `-quality 82` |
| `accounts-item` | per language | accounts | `accounts-demo menubar OUT.png --theme dark` (rows: display modes, columns: states); the Auto row's first three cells (calm, at the line, week full) found against the sheet's rgb(18,18,20) and set side by side with 24 px gaps and 16 px margins on that background (PIL), `-quality 82`; per language for the percent (`%42`, `42 %`) |
| `mascot-<kind>-<mood>` | neutral | mascots | `mascot-demo --moments OUT.png --kind <bat, cat, flame, zembil> --place below --wall black --unit 5 --backing 2 --columns 6 --half 23 --list idle,busy,waiting,done,failed,asleep`; cell i cut `-crop 460x460+$((8+468*i))+8` (the bat `460x350`, then `-gravity north -extent 460x460`), `-quality 90`; `zembil` saved as `basket` |
| `update-ready` | per language | updates | `island-home OUT <code>` job `update`: the island's notice that Zembil 0.3 is ready (Restart Now, Release Notes; words from UpdateKit's catalog), the card, as `UpdatePictureTests.theIslandsNotice` draws it; `-quality 82` |
| `settings-file` | per language, light too | transfer | `SECTIONS=appearance xfer-pictures FILE OUT <code>` (settingspkg): the settings window off screen with a settings file read and not yet applied (FILE from `ctl settings export`, then theme nord, font size 13, glass backdrop, the cat, Claude accounts on), as `--window-pictures` draws it: `<code>-dark-appearance.png` is `settings-file.webp`, `<code>-light-appearance.png` is `settings-file.light.webp`; `-resize 1400x -quality 82` |

The sections also show the docs' `settings-appearance` (themes, settings), `settings-panel`, `settings-shortcuts`,
`settings-notch` (settings), `settings-sounds` (sounds), `menu-panel` and `menu-classic` (menu bar), each with its light
picture where there is one.
