# Documentation pictures

Every picture here is drawn by Zembil's own demo tools (`preview/Sources/*-demo`) with made-up data: fake accounts
(`Work`, `Personal`, `Spare`, `Side` on `*.example` addresses), fake usage numbers, fake files and shells. No real
account, Claude Code log, home folder or desktop is in them.

- `<lang>/<id>.webp`: pictures with words, one per site language, in the site's own lower-case folders (`en tr de fr es
  it pt-br nl sv pl cs ru uk ja ko zh-hans zh-hant vi id hi`). The app's codes differ in case (`pt-BR`, `zh-Hans`,
  `zh-Hant`): use those for `-AppleLanguages`, and the lower-case ones for the folders.
- `<id>.webp`: pictures without words (or with English-only terminal text), shared by every language.

All are drawn at 2x (Retina). Show them at half their pixel width (`width` = pixels / 2), except `mascot-cast.webp`
(made smaller to stay under 120 KB: show it at most 1100 px wide). WebP, quality 82 (70 at least), each file 120 KB
or less. Settings pictures have transparent rounded corners.

## How to make them again

The scripts live in the app repo on branch `feat/shots`, folder `tools/docs-pictures/`.

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd preview && swift build                              # every demo (a full build: a one-product build drops Sparkle.framework)
(cd ../tools/ctl && swift build)                       # ctl: drives the demos by distributed notification
ZEMBIL_SETTINGS_PICTURES=$SOUNDS swift test --filter SettingsSoundsTests   # the Sounds page in every language
cd ../tools/docs-pictures
SOUNDS=$SOUNDS ./render.sh $RAW                        # PNGs: $RAW/<lang>/<id>.png and $RAW/<id>.png
./webp.sh $RAW site/public/img/docs                    # WebP, 120 KB each at most; sizes in $RAW/manifest.tsv
# then rename pt-BR, zh-Hans, zh-Hant to pt-br, zh-hans, zh-hant (the site's folders)
```

`LANGS="en tr" ./render.sh $RAW id1 id2` redoes only some pictures. `resources-card` and `split-layout` show a window
on screen for a few seconds; `render.sh` takes the screen lock first. Everything else is drawn off screen.
`zdot/.zshrc` (the split shells) and `Info-0.2.plist` (About's made-up version) are next to the scripts; `render.sh`
makes the rest (the made-up project folders and the plate behind on-screen windows).

## Pictures

`L` = the language's code, `LOC` = its region locale (`en_US`, `tr_TR`, `de_DE`, `pt_BR`, `zh_CN`, `zh_TW`, …).
`ctl` is `tools/ctl/.build/debug/ctl`; demos are in `preview/.build/debug/`.

| Picture | Page | Size (px, 2x) | Made with |
|---|---|---|---|
| `L/tour-first.webp` | first-launch | 2056 × 1216 | `tour-demo render OUT task=toggle greet mascot=bat size=980x560 -AppleLanguages '(L)'` |
| `L/settings-<section>.webp` (+ `L/….light.webp`) | settings, themes, panel, global-key, notch, sounds, smart-paths, claude-accounts | 1400 × 1055 | the settings window (2026-12-19): `settings-demo --window-pictures DIR` in the app repository writes `DIR/<lang>-<dark\|light>-<n>-<section>.png` (1784 × 1344, off screen, a made-up desktop); resized to 1400 wide at WebP quality 80. Every section in all 20 languages, dark and light (`<code>-<dark\|light>-…`, the app's codes such as `pt-BR`, `zh-Hans`; the language comes from the name, `-AppleLanguages` has no effect). Claude accounts (`7-accounts`) redrawn 2026-12-19 from `feat/acct-settings` f62ffed (debug build) with only the named pictures, `settings-demo --window-pictures DIR <code>-dark-7-accounts <code>-light-7-accounts …`: the account cards on top, under Account switching (WebP q80, 45–57 KB) |
| `tabs-strip.webp`, `tabs-strip.light.webp` | tabs | 2640 × 128 | `tools-demo tabs OUT`: the dark half (top 128 px) and the light half |
| `L/resources-card.webp` | tabs | 708 × 742 | on screen, under the lock: `tabs-demo -AppleLanguages '(L)' -AppleLocale LOC &`, `ctl tabs run "sample open; scene 0 busy; card 0; show"`, `screencapture -x -R <RECT from its log>`, `ctl tabs state` for the card's frame, `ctl tabs quit`; cropped to the first tab and its card |
| `split-layout.webp` | splits | 2452 × 1488 | on screen, under the lock: `split-demo --zdotdir zdot --docs -AppleLanguages '(en)' -AppleLocale en_US &`, `ctl split plate plate.png`, `ctl split split root right`, `ctl split split 2 bottom`, `ctl split show`, `ctl split type 1 'pnpm test\r'` (2: `git status`, 3: `ls`), `ctl split size`, `screencapture -x -R <capture=…>`, `ctl split quit` |
| `L/smart-list.webp` | smart-paths | 2640 × 1560 | `smart-demo --theme dark --files <an empty folder>/projeler/katalog -AppleLanguages '(L)' -AppleLocale LOC &`, `ctl smart list`, `ctl smart render OUT`, `ctl smart quit` |
| `L/smart-card.webp` | preview-card | 2640 × 1560 | as smart-list with `ctl smart cmd 1` instead of `list`, and `CFFIXED_USER_HOME=<the empty folder>` before `smart-demo` so the card's title shows `~/projeler/katalog/…` (redrawn 2026-12-19 from `feat/v2-pack9`: the card as wide as the file, the wrap-lines button before ✕; WebP q82, 107–108 KB) |
| `L/island-tools.webp` | notch | 1104 × 1892 | `tools-demo island OUT -AppleLanguages '(L)' -AppleLocale LOC`; the sheet's developer captions (mini, ask, …) painted over with its background |
| `capsules.webp` | notch | 600 × 60 | `mascot-demo --capsules OUT --times 2537@2537 -AppleLanguages '(en)'`: the laid-out capsule cell (`-crop 600x60+940+64`) |
| `mascot-cast.webp` | notch | 2199 × 1452 | `mascot-demo --cast OUT`: the enlarged grid only (`-crop 3332x2200+184+52`, then 66 %). Rows: Bat below the notch, Bat beside it, Tekir, Alev, Zembil. Columns: idle, drowsy, asleep, working, waiting, done, failed |
| `L/mascot-menu.webp` | notch | 356–416 × 188 | `mascot-demo --menu OUT -AppleLanguages '(L)' -AppleLocale LOC` |
| `tool-marks.webp` | ai-agents | 920 × 120 | `tools-demo marks OUT`: the 32 pt marks on dark (`-crop 920x120+1128+602`): Claude Code, Codex, Gemini CLI, OpenCode, Cursor |
| `L/agents-summary.webp` | agents-dashboard | 1960 × 1280 | `agents-demo render OUT --size 980x640 --tools 5 --tab summary --locale L -AppleLanguages '(L)' -AppleLocale LOC` |
| `L/agents-claude.webp` | agents-dashboard | 1960 × 1280 | as agents-summary with `--tab claude` |
| `L/accounts-list.webp` | claude-accounts | 952 × ~1828 | `accounts-pictures panel OUT --theme dark --scene list --accounts 4 --expand 1 …` (demopkg, 2026-12-19) |
| `L/accounts-history.webp` (+ `L/accounts-history.light.webp`) | claude-accounts | 952 × ~2200 | `accounts-demo history OUT --theme dark\|light -AppleLanguages '(L)' -AppleLocale LOC` (2026-12-19, `feat/v2-pack9` cfd0cd9, debug build): the panel's History page over the demo's made-up night (Work, Personal, Spare, a removed Old laptop): switches by hand and automatic with the figures then, two failed switches, two logins changed outside Zembil, every account at its limit, the days before. WebP q80, 78–96 KB |
| `L/accounts-menubar.webp` | claude-accounts | ~1648 × 424 | `accounts-demo menubar OUT --theme dark …`: every menu bar mode (rows: Auto, 5 h, Week, 5 h + week, Bars, Icon) in every state (columns) |
| `L/menu-panel.webp` | menu-bar | 784 × 950 | `zembilmenu-demo panel OUT --theme dark --lang L --tabs 3 --accounts --sounds on --update none` |
| `L/menu-classic.webp` | menu-bar | 544 × ~370 | `zembilmenu-demo menu OUT --theme dark --lang L` |
| `L/menu-update.webp` | updates | 784 × ~876 | `zembilmenu-demo panel OUT --theme dark --lang L --tabs 3 --update ready --version 1.0.1 --current 1.0.0` (redrawn 2026-12-19 on `release/1.0.0`: Zembil 1.0.0 with 1.0.1 waiting; WebP q82, 22–29 KB; `ja` and `pl` are 922 px tall, the button under the line) |
| `L/about-updates.webp` | updates | 1280 × ~1550 | `about-demo --info Info-0.2.plist --update ready 0.3 -AppleLanguages '(L)' -AppleLocale LOC &`, `ctl about render OUT`, `ctl about quit` (version 0.2 (214), Zembil 0.3 waiting to install) |

`~` sizes change a little with the language.

## Things to know

- **Settings** (the in-panel surface, before 2026-12-19) came from `settings-demo --app-look` (added on `feat/shots`): the app's own mascots instead of the
  demo's stand-ins, and no editor tiles. Off screen the editors' app icons are not drawn, so General shows "No editor
  that opens a file at a line was found." under "Editor for ⌘O". The language row shows the page's own language
  (chosen with `ctl docset lang L`), not "System". Reduce Motion is on so that no carousel is caught half way.
- **Glass** is not drawn by off-screen renders (settings, smart, about): the demos draw their own stand-in.
  `resources-card` and `split-layout` are real screen captures over a plate of our own.
- **Turkish sample text** stays in a few backgrounds the demos hard-code: the terminal behind `smart-list`,
  `smart-card` and `resources-card` (a Turkish project, `~/projeler/katalog`), and the tab names in `resources-card`.
  The UI itself (cards, lists, menus) is in each page's language.
- **Fake e-mails** in `accounts-*` and `settings-accounts` are `work@company.example`, `me@personal.example` and
  `spare@personal.example` (the third, signed-out account, only in `settings-accounts`):
  `accounts-list` was redrawn on 2026-12-19 with the homepage's `accounts-pictures` (`tools/home-pictures/demopkg`),
  accounts-demo with addresses that carry no one's name (the demo's own fakes did then; since `feat/acct-settings`
  f62ffed the demos' own are neutral too). `.example` never resolves. `accounts-settings` (`accounts-demo cards`, the
  agents dashboard's accounts section) is gone: since `feat/acct-settings` the cards are in the settings window
  (`settings-accounts`) and the dashboard has no accounts.
- **About** (`about-updates`) is the app's real About page, so it names the author and links his site and projects.
- **Shells** in `split-layout` read `tools/docs-pictures/zdot/.zshrc` only: no history, a fixed prompt (`~/projects/web main ❯`),
  and `pnpm` and `git` as small functions that print made-up output.
- No Apple or Anthropic logo: the notch stage's Apple logo is covered; the Claude Code mark is Zembil's own drawing.
