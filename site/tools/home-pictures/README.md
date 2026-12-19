# Homepage pictures

The homepage shows Zembil's own drawings (`public/img/home/`), not HTML imitations of it (2026-12-19). Every picture is
drawn by the app's code with made-up data: the folder `~/projects/catalog`, the accounts Work, Personal and Spare on
neutral `*.example` addresses, made-up shell output. No real account, Claude Code file, home folder, clipboard or desktop
is in them, and none is retouched: what the app draws is what the page shows. `PICTURES.md` (in the site folder) says
picture by picture how each was made; this folder keeps the small tools those lines name. They are kept out of
`public/`, so they are not published.

Build them against a worktree of the app (the pictures of 2026-12-19: `feat/v2-pack9` a13547f), with
`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, `swift build` in `preview/` and in `tools/ctl/`.
Nothing of the app is changed: the packages link its sources by symlink.

- `demopkg/`: four of the app's demos with the site's own sample words, so that every page shows the same English
  terminal and no one's name. `prepare.zsh APP_PREVIEW OUT` fills a scratch copy (the app's kits by symlink, the demos'
  files copied; `patch.py` swaps only sample data and stops if a swap no longer matches), then
  `cd OUT && ZEMBIL_PREVIEW=APP_PREVIEW swift build`.
  - `accounts-pictures`: accounts-demo; Work's and Personal's made-up addresses become `work@company.example` and
    `me@personal.example`.
  - `smart-pictures`: smart-demo with `english/Samples.swift` (a book catalog whose search folds accents) and
    `english/terminal-lines.swift` (the Claude Code session behind the card, same mentions in the same order).
  - `tabs-pictures`: tabs-demo with `english/page-lines.swift` behind the resources card; the first tab is `catalog`.
  - `split-pictures`: split-demo whose second tab carries its progress as a number (`.progress(0.68)`), so the app
    writes the percent the page's way (`68%`, `68 %`, `%68`), and with tabs-demo's Info.plist linked, so SplitKit's
    words (the drop label) follow `-AppleLanguages`.
- `smart/`: `paths.zsh LANG LOCALE OUTDIR` draws the four smart-path pictures of one language off screen (marks, card,
  folder, list), `paths-all.zsh OUTDIR` every language. Set `D` (demopkg's `.build/out/Products/Debug`), `CTL` and
  `HOMEDIR` (an empty folder: `HOME` and `CFFIXED_USER_HOME`).
- `islandpkg/`: `island-home OUTDIR [codes…]`, the notch island and the menu bar capsule in each state (working, waiting,
  done, failed, list, capsule, update) through NotchKit's `IslandPicture`, off screen, in every language the app ships.
  Before building, link `Sources/{SideChannel,MarkKit,LocaleKit,ToolKit,ToolMarks,NotchKit}` to the app's
  `preview/Sources/<name>`. One process per language with `-AppleLanguages '(<code>)'`.
- `settingspkg/`: `xfer-pictures FILE OUTDIR [codes…]`, the settings window with a settings file read and not yet
  applied (`settings-file.webp` and `settings-file.light.webp`), off screen, with `SECTIONS=appearance`. Link the app's
  `preview/Sources/` targets that `Package.swift` names, and `Sources/xfer-pictures/WindowDemo.swift` to
  `preview/Sources/settings-demo/WindowDemo.swift` (settings-demo's window pictures: context, bitmap, desktop).
  `ZEMBIL_PREVIEW` names the app's `preview/` folder (for its `.build/checkouts`) when it is not the one in this
  repository. Run it with `HOME` and `CFFIXED_USER_HOME` set to an empty folder.
- `hero/`: the three pictures that need a window on screen (`hero-panel`, off the page since 2026-12-19 when the trailer took
  the hero's place, `tabs-split`, `running-card`). Set `J` (a
  scratch folder with `plate.png`, made with `magick -size 3600x2400 gradient:'#2B4A66-#3A2A3E' plate.png`), `D`
  (demopkg's build products), `CTL` and `LOCK` (the shared screen lock folder). Each run waits for the lock (`mkdir`),
  shows the demo window only while it holds it (well under a minute), captures it with `screencapture -x -R`, hides and
  quits it, and gives the lock back (`rmdir`) only if it took it.
  - `split.zsh MODE LANG LOCALE OUT.png` (`hero`, with `PRESET=ust`: three panes; `drop`: two panes and the drop plate),
    `drop-all.zsh OUTDIR` for every language. `grip.py` tells whether a capture shows the panel's resize grip (it
    follows the owner's real pointer); such a capture is taken again, never painted over.
  - `compose.zsh RAW RECT OUT.webp`: the hero capture put back at its place on a made-up desktop with a plain notch.
  - `tabs.zsh LANG LOCALE OUT.png` (the strip and the first tab's resources card), `res-all.zsh OUTDIR` for every
    language.
  - `zdot/.zshrc` is the shell the panes run: no history, no host or user name, made-up `git`, `pnpm` and `tsc` output.

The other homepage pictures come straight from the app's demo tools (`agents-demo`, `zembilmenu-demo`, `mascot-demo`,
`tools-demo`, `settings-demo --window-pictures`); their commands are in `PICTURES.md`. Never run `agents-demo measure`:
it reads this Mac's real agent files.
