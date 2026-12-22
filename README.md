# Zembil

A native macOS terminal that drops down over every window. Press <kbd>F1</kbd> from any app and a Liquid Glass panel
comes down from the top of the screen, with tabs, splits and 40 themes. A small creature in your notch tells you when the
coding agents in your tabs (Claude Code, Codex and others) are working, done, or waiting for you. Free and open source.

[![Zembil at work: F1 drops the terminal from the top of the screen, a tab is dragged into a split, F1 puts it away, the notch says Claude Code needs approval, one click opens the waiting tab, Return answers, and the notch reports that Claude Code finished](docs/images/demo.gif)](https://youtu.be/zrhinnRofz4)

*Drawn by the app's own code, with a made-up project.*

▶ [Watch the trailer](https://youtu.be/zrhinnRofz4) (1:07) · Website and docs: [zembil.halil.works](https://zembil.halil.works)

![Two panes side by side in one Zembil tab: git log on the left, a test run on the right](site/public/img/home/en/tabs-split.webp)

![The notch: Claude Code needs approval in the tab "api", with an Open Tab button](site/public/img/home/en/notch-waiting.webp)

## Features

- **A quake-style panel.** <kbd>F1</kbd> (or a key you choose) shows and hides it from any app, on the screen with the
  pointer. No Dock icon, no ordinary window; Zembil lives in the menu bar and the notch.
- **Liquid Glass** controls over a calm terminal, built on [Ghostty](https://ghostty.org)'s engine (libghostty).
- **Tabs, splits and layouts**: split right or down, move between panes with the keyboard, zoom a pane, even out the
  room.
- **40 themes**, any installed monospaced font, and the panel's size, position and transparency.
- **The notch** shows what your tabs are doing: running, done, failed, or waiting for you, with a button that takes you
  to the tab. Without a notch, a capsule in the menu bar does the same.
- **Agent states for Claude Code** and other coding agents (Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI,
  Amp, Crush), with no setup in the agent. An **agents dashboard** puts every agent's tabs and states in one view.
- **Several Claude accounts**: keep their logins, see each account's 5-hour and weekly usage, and switch Claude Code
  between them by hand or before a limit. Off until you turn it on.
- **Smart paths and links**: ⌘-click a path or a link in the output for a preview card, the folder or the editor.
- **Sounds**, quiet and optional, for the moments that matter.
- **Mascots**: Yarasa the bat, Tekir the cat, Alev the flame and Zembil the basket.
- **A settings window** for everything, with settings files you can carry to another Mac.
- **Restore tabs**: when Zembil opens again, its tabs, splits, folders, names and what the panes showed come back
  (running commands are not started again).
- **20 languages.**
- **Updates itself**, signed and checked, from GitHub releases.

## Install

Zembil needs a Mac with Apple silicon and **macOS 26 (Tahoe) or later**.

**Disk image.** Download `Zembil-<version>.dmg` from the
[latest release](https://github.com/haliloncen/zembil/releases/latest), open it and drag Zembil onto Applications. The
app is signed with a Developer ID and notarized by Apple.

**Homebrew.**

```sh
brew install --cask haliloncen/tap/zembil
```

Then open Zembil from Applications or Spotlight. The first time, the panel comes down and a short tour starts. More:
[Install Zembil](https://zembil.halil.works/docs/install/).

## Keyboard basics

| Keys | What they do |
|---|---|
| <kbd>F1</kbd> | Show or hide Zembil, from any app (change it in Settings → Shortcuts; on a keyboard whose top row controls brightness and volume, press <kbd>fn</kbd><kbd>F1</kbd>) |
| <kbd>⌘</kbd><kbd>T</kbd> / <kbd>⌘</kbd><kbd>W</kbd> | New tab / close the pane or tab |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Go to a tab |
| <kbd>⌘</kbd><kbd>D</kbd> / <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Split right / split down |
| <kbd>⌥</kbd><kbd>⌘</kbd> + arrow | Go to the pane on that side |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | The agents dashboard |
| <kbd>⌘</kbd><kbd>,</kbd> | Settings |

Every key: [Keyboard shortcuts](https://zembil.halil.works/docs/shortcuts/).

## Updates

Zembil checks for a new version once a day (the list of versions comes from `zembil.halil.works/appcast.xml`, the update
itself from this repository's releases), downloads it in the background and installs it when you quit. Every update is
signed and checked before it is unpacked. You can also check by hand (About → Check for Updates…) or turn automatic
installing off. Installed with Homebrew, Zembil still updates itself, so `brew upgrade` leaves it alone unless you add
`--greedy`. More: [Updates](https://zembil.halil.works/docs/updates/).

Zembil has no analytics and no telemetry: [Privacy](https://zembil.halil.works/docs/privacy/).

## Documentation

The user guide, in 20 languages: **[zembil.halil.works/docs](https://zembil.halil.works/docs/)**.

## Building from source

You need Xcode 27 (the macOS 27 SDK, Swift 6.4) on an Apple silicon Mac. The app is the Swift package in `preview/`.

```sh
git clone https://github.com/haliloncen/zembil.git
cd zembil/preview
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer   # your Xcode 27
scripts/test.sh                                                    # builds and runs the tests
CHANNEL=none SIGN_IDENTITY=- scripts/bundle.sh                     # build/Zembil.app, signed ad hoc, no updater
```

The repository layout, the test suites, the website and the release pipeline: [docs/development.md](docs/development.md)
and [docs/ci.md](docs/ci.md). Contributions: [CONTRIBUTING.md](CONTRIBUTING.md). Security reports:
[SECURITY.md](SECURITY.md).

## License

The source code is licensed under the [Apache License 2.0](LICENSE). Third-party components and their licenses are listed
in [NOTICE](NOTICE).

The name "Zembil", the app icon and the mascot characters and their artwork (Yarasa the bat, Tekir the cat, Alev the
flame and Zembil the basket) are **not** covered by the license; the code that draws them is. A fork or a redistributed
build must use its own name, icon and characters: see [TRADEMARKS.md](TRADEMARKS.md).
