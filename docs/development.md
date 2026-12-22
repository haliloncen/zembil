# Development

How the repository is laid out, how to build and test Zembil, and where the design notes are. For contributing, see [CONTRIBUTING.md](../CONTRIBUTING.md); for the CI/CD pipeline and releases, [ci.md](ci.md).

The app started under the working name "mac-terminal", and some internal names still show it: the Swift package's app target is `TerminalPreview`, the first milestone's notes are called M0, and the notes of the second round are under `docs/v2/`.

## Layout

| Where | What |
|---|---|
| `preview/` | The app: one Swift package. `Sources/TerminalPreview` is the app itself; every other folder in `Sources/` is a library (`PanelKit`, `EngineKit`, `SplitKit`, `NotchKit`, `SettingsKit`, `AgentKit`, `AccountKit`, `UpdateKit`, …) or a demo tool (`*-demo`, `smart-bench`). Tests in `Tests/`, one target per library |
| `preview/bundle/` | `Info.plist`, the icon and the other resources of `Zembil.app` |
| `preview/scripts/` | Building, signing and releasing (`bundle.sh`, `sign-app.sh`, `release.sh`, `appcast.py`), the CI helpers (`ci/`), the translation tools (`l10n-*.py`) and their tests (`tests/`) |
| `preview/packaging/` | The DMG's layout and background, and the Homebrew cask template |
| `site/` | The website at https://zembil.halil.works, with the documentation in 20 languages ([site/README.md](../site/README.md)) |
| `spikes/` | The first milestone's experiments (engine, panel, notch), kept for their measurements |
| `tools/ctl/` | `ctl`, a small debug tool that drives the demo apps and a development build through a distributed notification (`ctl <target> <cmd> [arg]`), so nothing needs the global key |
| `docs/` | Design notes and reports (below) |

## Requirements

- Apple silicon, macOS 26 (Tahoe) or later to run; the app is built for arm64 only.
- Xcode 27 (Swift 6.4, the macOS 27 SDK) to build. If `xcode-select` points somewhere else:

  ```sh
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
  ```

- Node 22.23 or later for the website (CI uses Node 24).
- Python 3 for the translation and release scripts.

## Build and test

```sh
cd preview
scripts/test.sh                  # builds, then runs every test target, several at a time
scripts/test.sh PanelKitTests    # one target
scripts/test.sh --slow           # at background priority, to see what a slow machine does to the tests
```

It is the command CI runs. A few tests stay out of it: `RealKeychainTests` writes to the login keychain and runs only on purpose (`swift test --filter RealKeychainTests`); the tests that measure speed, and three suites of `SmartBenchTests` that compare live `vim`, `less` and `htop` (Homebrew) with a recording from the maintainer's Mac, run with `scripts/test.sh --mac` before a release ([ci.md](ci.md), "Which Swift tests run"). Some tests draw with Metal and expect the Fira Code font in `~/Library/Fonts` (CI brings Fira Code 6.2 itself). Tests never read your real settings: they use throwaway defaults suites, temporary folders and fake keychains.

How to write one: wait until what you expect is there (`await until { … }` or `runLoopUntil { … }` from `Tests/TestWaits`), never for a fixed time, so that a slow machine only takes longer; a fixed sleep is only for proving that something does not happen. A test that measures speed gets `.enabled(if: measuresSpeed)`. One test per behaviour a user can see, and one language loop per surface.

The translations must stay complete in all 20 languages:

```sh
python3 scripts/l10n-scan.py --summary    # the total row must be 0
python3 -m unittest discover -s scripts/tests
```

## Make the app

```sh
cd preview
CHANNEL=none SIGN_IDENTITY=- scripts/bundle.sh
```

This writes `preview/build/Zembil.app`, ad-hoc signed and without an update feed. The header of `scripts/bundle.sh` lists every setting: `CHANNEL` (`development`, `release` or `none`), `MARKETING_VERSION`, `BUILD_NUMBER`, `SIGN_IDENTITY`, `OUT`. A copy you build yourself should keep `CHANNEL=none` or point at your own feed: the release feed only accepts updates signed with the project's key.

`scripts/dev-publish.sh` and `scripts/guncelle.sh` are the maintainer's tools for trying a build on their own Mac through a local update feed (see [v2/updates.md](v2/updates.md)).

## Demo tools

Every larger part of the interface has a demo app in `preview/Sources/*-demo` that shows it alone with made-up data, never your real `~/.claude`, keychain or network: `swift run settings-demo`, `swift run agents-demo`, `swift run accounts-demo`, … They take `--help`-style options in the comment at the top of their `main.swift`, and most can draw their pictures off screen. The website's documentation pictures are made with them ([site/PICTURES.md](../site/PICTURES.md)).

`smart-bench` replays recorded terminal screens (`preview/Sources/SmartBench/Fixtures/`) against the smart paths and links and compares the result with baselines.

## Website

```sh
cd site
npm ci
npm run check:i18n
npm run build
npm test
```

[site/README.md](../site/README.md) explains the pages, the documentation, the pictures and the tests.

## Releases

A release is a tag `v<version>` built by `.github/workflows/release.yml`: a signed, notarized DMG on GitHub Releases, the Sparkle appcast on the website and the Homebrew cask. The whole path, the secrets it needs and the owner's one-time setup are in [ci.md](ci.md); the updater itself is in [v2/updates.md](v2/updates.md). Each release's notes are in [release-notes/](release-notes/).

## Design notes

These are working notes, written while each part was built: what was measured, what was decided and why. They name branches and dates of that time.

| Note | About |
|---|---|
| [m0/](m0/) | The first milestone: can libghostty, a non-activating glass panel and a notch island work together |
| [v2.md](v2.md) | The second round's design contract: the name and the mascots, the parts and the interfaces between them, the rules for tests and demos |
| [v2/tabs.md](v2/tabs.md), [v2/split.md](v2/split.md), [v2/body.md](v2/body.md) | The tab strip, splits and layouts, the panel's body |
| [v2/settings.md](v2/settings.md), [v2/settingswindow.md](v2/settingswindow.md) | Settings, the settings window, moving settings between Macs, opening at login |
| [v2/hotkey.md](v2/hotkey.md) | The global key (F1 by default) |
| [v2/agents.md](v2/agents.md), [v2/tools.md](v2/tools.md), [v2/busy.md](v2/busy.md), [v2/resources.md](v2/resources.md) | The agents dashboard, knowing the tools, the busy mark, what a tab costs |
| [v2/accounts.md](v2/accounts.md) | Several Claude accounts and switching between them |
| [v2/smart.md](v2/smart.md), [v2/smartcard.md](v2/smartcard.md), [v2/paste.md](v2/paste.md) | Smart paths and links, the card, pasting pictures |
| [v2/zembil.md](v2/zembil.md), [v2/bat.md](v2/bat.md), [v2/flame.md](v2/flame.md), [v2/mascot.md](v2/mascot.md), [v2/capsule.md](v2/capsule.md), [v2/play.md](v2/play.md), [v2/stroll.md](v2/stroll.md) | The mascots and the notch island |
| [v2/sounds.md](v2/sounds.md), [v2/i18n.md](v2/i18n.md), [v2/tour.md](v2/tour.md), [v2/about.md](v2/about.md), [v2/zembilpanel.md](v2/zembilpanel.md) | Sounds, languages, the tour, About, the menu bar panel |
| [v2/updates.md](v2/updates.md) | In-app updates (Sparkle), the development feed, `release.sh`, the cask |
| [ci.md](ci.md) | CI/CD on GitHub |

Older notes mention scratch folders (`<scratch>/…`) where pictures and logs were kept outside the repository; those files are not part of it.
