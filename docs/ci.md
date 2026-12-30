# CI/CD

How Zembil is built, tested and released on GitHub: three workflows in `.github/workflows/`, a few small scripts in
`preview/scripts/ci/`, and the one-time setup the owner does by hand. All of it has run on GitHub since 1.0.0
(2026-12-19); what was checked locally before that is at the end ("Checked locally").

Distribution: a notarized DMG on GitHub Releases, the Homebrew cask `haliloncen/tap/zembil`, and in-app updates through
Sparkle from `https://zembil.halil.works/appcast.xml`. Updates and the local release script: `docs/v2/updates.md`.

## Overview

```
pull request / push to main ──► ci.yml
    swift-parts (macOS, xcode-27)  two machines at once: one builds and runs the tests, one runs the script tests,
                                   builds the app and does the release scripts' dry runs
    swift       (ubuntu)           "Swift package": both passed
    l10n        (ubuntu)           l10n-scan.py must report 0
    site        (ubuntu)           npm ci, check:i18n, build, npm test
    actionlint  (ubuntu)           actionlint (+ shellcheck on every run block), shellcheck preview/scripts/ci/*.sh

tag v1.0.0 (on a commit of main) ──► release.yml
    prepare     (ubuntu)  version from the tag, notes, "is it on main", bundle id      ── fails before anyone is asked
    build       (macOS)   ◆ the owner's approval, environment "release": signing secrets
                          swift package resolve (Sparkle's tools) → keychain.sh setup → release.sh (Developer ID,
                          notarize + staple app, zip, DMG, notarize + staple DMG, Sparkle EdDSA signature, appcast,
                          cask) → verify-release.sh → brew audit --cask --strict → artifact zembil-1.0.0
                          → keys and keychain removed
    publish     (ubuntu)  public from here on; environment "release-publish" (v* tags only), no approval;
                          before the setup of step 8 "release": approval 2
                          provenance attestation → GitHub release v1.0.0 (DMG, zip, appcast.xml, SHA256SUMS.txt, notes)
                          → gh workflow run pages.yml → Casks/zembil.rb committed to haliloncen/homebrew-tap
    check       (ubuntu)  https://zembil.halil.works/appcast.xml and the tap show 1.0.0

Run workflow (Actions → Release), dry run ✓ ──► release.yml, same build and checks, ad hoc, throwaway update key,
                                                 nothing sent to Apple, nothing published; result = the run's artifact

push to main touching site/ · release.yml · by hand ──► pages.yml
    build   npm ci, check:i18n, build, npm test, + appcast.xml of the Latest release → site/dist/appcast.xml
    deploy  GitHub Pages (environment github-pages) → https://zembil.halil.works
```

## The workflows

### ci.yml

Runs on every pull request to `main`, every push to `main`, and by hand. No secrets; pull requests from forks run it
unchanged. `permissions: {}` at the top, `contents: read` per job; a newer push to the same pull request cancels the
older run (`concurrency`), runs on `main` always finish.

| Job (check name) | Runner | What |
|---|---|---|
| `swift-parts` (Swift (tests)) | `xcode-27`, fixed in the file (it runs pull-request code: never a self-hosted label; "Runner" below) | Toolchain check (fails unless the macOS SDK is 27 or later), SwiftPM dependency cache, Fira Code 6.2 (a checksum-pinned download, below), `swift build --build-tests --force-resolved-versions`, `scripts/test.sh --no-build` |
| `swift-parts` (Swift (app)) | the same | Toolchain check, cache, `python3 -m unittest discover -s scripts/tests`, `CHANNEL=none SIGN_IDENTITY=- scripts/bundle.sh` + `codesign --verify --strict --deep`, dry runs of the release scripts |
| `swift` (Swift package) | ubuntu | Fails unless both parts passed. The branch rules ask for this name, so the parts can change without them |
| `l10n` (Language scan) | ubuntu | `l10n-scan.py --summary`; fails unless the `total` row says 0 (the script itself always exits 0) |
| `site` (Website) | ubuntu | Node 24, `npm ci`, `npm run check:i18n`, `npm run build` (`astro build` and the size report of `scripts/size.mjs`), `npm test` |
| `actionlint` (Workflows) | ubuntu | actionlint 1.7.12 downloaded with a pinned SHA-256, run over all workflows (it runs shellcheck on every `run:` block); `shellcheck preview/scripts/ci/*.sh` |

**How long it takes.** On 2026-12-22 one machine needed 34 minutes: 5 to build, 24 for the tests, 4 for the app. Three
things changed that day. The tests run side by side: `scripts/test.sh` starts every test target as a process of its own.
Inside a process they run one after the other: a process has one main thread, nearly every test needs it, and hundreds of
tests at once only kept each other waiting (more time in all, and waits that ran out). They no longer wait fixed times.
And 2,235 tests became 1,801: what another test already proved, what repeated a constant or a translated word, and what
tested a helper or somebody else's program is gone, and a surface is laid out in all 20 languages by one test, not by
several (design notes in `docs/v2/` may still name a removed test). On an M3 Max all targets took 231 s side by side
before and take 90 s now; at background priority on its efficiency cores, four at a time (`--slow`, a stand-in for a small
machine), 936 s.

**How a test waits.** The runner is several times slower than a Mac on a desk, and four rounds fell on that alone. So no
test waits a time for something it expects: it waits until it is there (`until` and `runLoopUntil`, `Tests/TestWaits`).
The limit is a minute and at least 500 looks, which only something that hangs ever takes. A fixed sleep is only for
proving that something does *not* happen, after the thing before it has been seen. A window that was just made is measured
once the run loop has nothing left to do (`settleNew`). What is only true within a time of the product's (a card that
stays open for half a second) is judged only if that time was not over yet. Before a push: `scripts/test.sh`, then
`scripts/test.sh --no-build --slow`.

**Which Swift tests run.** `scripts/test.sh` finds the targets itself (`Tests/*Tests`), so one added later runs without
anyone listing it, and a target that runs no test fails. Not on the runner:

- What measures speed (`.enabled(if: measuresSpeed)`: a look under the pointer below 3 ms, a large PDF without a pause, …).
  There it would measure the runner. `scripts/test.sh --mac` runs them on the owner's Mac before a release.
- Three suites of `SmartBenchTests` (`SmartViewTests`, `FolderBenchTests`, `HoverBenchTests`): the real terminal engine
  against live `htop` (Homebrew), `vim` and `less`, compared byte for byte with a recording made on the owner's Mac. Another
  htop version, terminal size or GPU changes the bytes, not the code (the htop column shift of 2026-12-18 was exactly that).
  Also with `--mac`. The target's other suites replay recorded bytes with no outside program and run in CI.
- `RealKeychainTests` (4 tests) write throwaway items into the real login keychain. On a runner that keychain may be
  locked or ask for a password; the same code runs against `MemoryKeychain` in the other AccountKit suites.
- `SmartCardKitTests/RealPlayerTests` (1 test) skips itself where the environment has `CI`: the real AVPlayer plays a
  two-second silent film and the test waits for its clock to move. Whether that clock can be trusted on a hosted VM without
  a sound output has not been measured. The rest of the film card runs in CI with a fake player.
- `SmartCardKitTests/PageTests.outOfSightAFilmInThePageStops` (1 test) skips itself where the environment has `CI`, for the
  same reason: a film in a web page has to play before it can be stopped. The other page tests start WebKit's processes and
  run in CI. A page is clicked only once the card shows it: "loaded", as the page's own scripts see it, comes a moment
  earlier, and on the runner that moment was long enough for a click to miss.
- `SmartCardKitTests/LostWheelTests.aFontIsDrawnByAnotherProcess` (1 test) skips itself where the environment has `CI`:
  the system's Quick Look has to draw a font in its extension. What the card then does runs in CI with a stand-in.
- `SmartCardKitTests/MarkdownCardTests.picturesOfOtherKindsAreShownToo` (1 test) skips itself where the environment has
  `CI`: the system's thumbnail service makes the pictures. The kinds WebKit draws itself are tested in CI.
- `SmartCardKitTests/PDFTests` runs whole. PDFKit itself does not tell its delegate of every link clicked on the runner
  (1537, macOS 27.0.1; two rounds of 2026-12-22 fell on it), which people on that macOS would meet too, so the card takes
  these clicks itself (docs/v2/smartcard.md, "PDF and web pages").
- Everything else is logic, AppKit off screen, or the real engine off screen: windows at x −30000 or never ordered in,
  events sent to the test's own windows (never posted with CGEvent), sounds to a fake player, private named pasteboards,
  temporary folders, the Sparkle probe in its own defaults domain, a loopback HTTP server for the development feed. No
  test reads the network, the real keychain (but the skipped suite) or Homebrew (but the skipped baselines).
- **The real engine needs Metal.** `EngineKitTests` (glyph and screen tests), the `SmartBenchTests` replays and
  `TerminalPreviewTests` draw with libghostty's Metal renderer in windows that are never on screen. The hosted arm64
  image is a VM on Apple's Virtualization framework (GitHub: "nested virtualization is not supported due to the
  limitation of Apple's Virtualization Framework", source 8); its paravirtual GPU offers Metal, not Metal Performance
  Shaders. Not yet proven by a hosted run of this suite (see "What still blocks").
- **Fira Code.** `EngineKitTests.GlyphFitRenderTests` draw the owner's terminal font and require it (`try
  #require(offeredHere.contains("Fira Code"))` in `ownersWorkflowBar`, `scriptsKeepTheirFonts`,
  `emojiStayColour`): without it they fail. The hosted image installs no font (runner-images
  `toolset-xcode-27.json`: `cask_packages` is empty), so the tests' machine installs Fira Code 6.2 first: the release zip
  from `github.com/tonsky/FiraCode`, SHA-256 `0949915b…3e79` pinned in `ci.yml`, its `ttf/*.ttf` into
  `$RUNNER_TEMP/test-fonts`. The Tests step sets `ZEMBIL_TEST_FONTS` to that folder, and `EngineKitTests` registers
  every font file in it for its own process (`CTFontManagerRegisterFontsForURL`, process scope;
  `Tests/EngineKitTests/TestFonts.swift`) before `offeredHere` opens a family. The requirement stays; its message says
  where the run's fonts came from. Without the variable the run uses the fonts installed for the user, as on the
  owner's Mac. Each of those six .ttf files has the same SHA-256 as the copy on the owner's Mac, so the runner
  measures the same glyphs (the pinned overrun of ⧉ was measured there). The font is OFL-1.1 and only used by the test
  run; it is not part of the app.
- The picture suites (`ZEMBIL_*_PICTURES`, `UPDATE_PICTURES`, `GLYPH_PICTURES`, `ZEMBIL_GPU_CHECK`, …) skip themselves
  unless their variable is set.
- The site's WebKit tests (`site/tests/webkit.test.mjs`) skip themselves off macOS; the site job runs on Linux, so
  `npm test` there means the static, timer and trailer tests. Run the WebKit ones on a Mac after a build:
  `node --test tests/webkit.test.mjs`.

A test that fails only on the runner (the hosted M1 has 3 CPUs and 7 GB) is reported and fixed, never loosened.

**The hosted runner** (learnt on the first hosted run, 2026-12-19, 7 suites and 1,000+ issues, all of them the tests
reading the machine; the step "Runner facts" prints these facts on every run):

- *Legacy scrollers in the test processes.* The Settings window's scroll views behaved on the runner as with legacy
  scrollers: every failing frame, including the half points rounded on its 1x screen, reproduces exactly on a Mac
  with the style set to `.legacy`. The step "Runner facts", a plain process without the test's windows, reports
  `preferredScrollerStyle` overlay there, so the style a process gets is not only the system setting; the tests pin
  it either way. SwiftUI and AppKit set the Mac's own style again later, on the runner in the first window of a process,
  so a pinned scroll view refuses any other (`PinnedScrollers`). The runner's style exposed a
  real bug for every Mac with a mouse or "Show scroll bars: Always": the Settings pane's column, centred in its
  scroll view's clip, moved 8.5 pt left of its title whenever a page scrolled (17 pt scroller). Fixed in SettingsKit
  (`SettingsWindowMetrics.columnInset`: the title, page and foot card stand at the same inset, the scroller sits in
  the right margin). The window's layout tests pin the style on the window they make (`pinScrollers`, overlay unless a
  test asks for legacy) and legacy has tests of its own
  (`theColumnStaysPutBesideALegacyScroller`, `accountsStaysPutBesideALegacyScroller`,
  `theRightMarginHoldsALegacyScroller`). The all-language sweeps run with overlay scrollers; these prove the
  frames are the same under both.
- *Reduce Motion and Reduce Transparency are on* (runner-images `configure-system.sh` writes
  `com.apple.universalaccess` `reduceMotion` and `reduceTransparency`). A test about motion or translucency pins the
  setting in-process and never reads the system: PanelKit chrome through `ChromeMotion.framesByHand(in:reduceMotion:)`
  (per window), AccountViewKit through `AccountStyle(theme:options:)`. Each has a twin with the setting on
  (`GaugeHoverTests.withReduceMotion…`, `SettingsPresentationTests.withReduceTransparencyTheCardsAreSolid`).
- *A small main display without a notch* ("Apple Virtual", 1024 × 768 pt, 1x, measured by "Runner facts"). `PerchWatchTests` gave the edge and
  windows of a 16-inch MacBook Pro but the watch read the real main display's top; the watch now takes it from
  `mainTopForTesting`, set by every test, and `theNotchNeedNotBeOnTheMainDisplay` covers a MacBook beside a small main
  display and below a big one. In the app the edge and the main display come from the same real screens.
- *No user fonts in test processes.* A font copied into `~/Library/Fonts` reached no test process (`offeredHere` held
  only Menlo, Monaco, Andale Mono, Courier New and PT Mono); a user font reaches a process only through the font
  daemon, a font registered for the process needs none (Fira Code above). To see it on a Mac: run
  `swift test --disable-sandbox --skip-build --filter EngineKitTests` under `sandbox-exec` with a profile that denies
  `mach-lookup` of `com.apple.fonts`, then again with `ZEMBIL_TEST_FONTS=<folder>`.

**Caching.** Only what SwiftPM downloads (`.build/artifacts`, `checkouts`, `repositories`, `workspace-state.json`,
`~/Library/Caches/org.swift.swiftpm`, ~310 MB), keyed on `Package.resolved`. Build products are not cached: a fresh
checkout makes every source newer than any cached object file, so the cache would cost upload time and buy nothing.
Pull requests restore `main`'s cache but write only their own (source 17). `release.yml` uses no cache at all.

### release.yml

Triggers: a pushed tag `v<major>.<minor>` or `v<major>.<minor>.<patch>` (release.sh's own version format, e.g. `v1.0.0`),
and `workflow_dispatch` with `version` and `dry-run` (default on). A real run from the Actions tab is only accepted
when it is started on the tag `v<version>` itself (re-running a release from its tag).

| Job | Environment | Permissions | Does |
|---|---|---|---|
| `prepare` | – | `contents: read` | Version from the tag; a real release must be on its tag and the tag on `main` (`git merge-base --is-ancestor`); `preview/bundle/Info.plist` must carry `vars.BUNDLE_ID` (dry runs too); notes via `release-notes.sh` → artifact `release-notes` |
| `build` | `release` (dry run: `release-dry-run`) | `contents: read` | `swift package --force-resolved-versions resolve` (release.sh needs Sparkle's `sign_update` before it builds), keychain, keys (all four notary and Sparkle secrets checked before the build: the key, its ID, the team key's issuer ID and the update key), `release.sh` (`NOTARY_TIMEOUT=40m`), `verify-release.sh`, `brew audit --cask --strict` on the cask in a throwaway local tap (`HOMEBREW_DEVELOPER=1`, so a deprecated stanza fails; the cask trusted with `brew trust --cask` first), artifact `zembil-<version>` (`-dry-run` suffix for a dry run; 30 / 7 days), keys and keychain removed (`if: always()`). Runner `vars.RELEASE_MACOS_RUNNER`, default `xcode-27`; `timeout-minutes: 150` (the build plus two notarizations of at most 40 minutes) |
| `publish` | `vars.PUBLISH_ENVIRONMENT` (`release-publish`), `release` when unset | `contents: write`, `actions: write`, `id-token: write`, `attestations: write` | Build provenance for the DMG and zip; GitHub release created as a draft, every file uploaded, then published and marked latest; `gh workflow run pages.yml --ref main`; the cask committed to the tap |
| `check` | – | `contents: read` | Polls `https://zembil.halil.works/appcast.xml` (15 min at most) for the new `shortVersionString`; reads `Casks/zembil.rb` from the tap |

Real releases are serialised (`concurrency: release`, `cancel-in-progress: false`): each one adds itself to the appcast
the previous one published. A running release is never cancelled; GitHub keeps at most one more run waiting in the
group, and a newer tag run replaces that waiting one (so push one tag, wait for it, then the next). Dry runs each get
their own group.

**Release notes.** `docs/release-notes/<version>.md` when it exists (the usual way, written in the pull request before
tagging); otherwise the annotated tag's message (`git tag -a v1.0.0 -m "…"`, signature block removed); otherwise the
release stops in `prepare`. A lightweight tag's commit message is never used. A dry run without notes gets a one-line
placeholder. The GitHub release body is the notes plus the SHA-256 lines.

**Re-runs.** `publish` can be re-run: a draft release gets its files replaced; a published release with the same
`SHA256SUMS.txt` is left alone and the job goes on (pages, tap); a published release with other files stops the job:
a published release is never changed. The tap step does nothing when the cask is already the same.

**Bundle id.** `release.sh` is unchanged in what it builds; the CFBundleIdentifier comes from `preview/bundle/Info.plist`,
which says `works.halil.zembil` since 1.0.0 (`feat/bundle-id`; the development builds before it were
`works.halil.terminal.preview`, and the app moves their settings over once, docs/v2/settings.md, "The move to
works.halil.zembil"). Three places hold a release to it: `release.sh` refuses a build whose id is missing or still the
development one; `prepare` refuses an Info.plist that does not say `vars.BUNDLE_ID` (default `works.halil.zembil`);
`verify-release.sh --bundle-id` (same default) fails a folder whose app says anything else. All three apply to dry runs
as well.

### pages.yml

The site branch brought a simpler `pages.yml` of its own; this one replaced it in the merge. Triggers: a push to `main`
that touches `site/**`, the workflow itself or `fetch-appcast.sh`; `workflow_dispatch` (with an optional `reason`,
which `release.yml` fills in). `concurrency: pages`, `cancel-in-progress: false`: a running deploy finishes; of the
runs waiting behind it only the newest is kept, which is the one with the newest site and feed anyway.

`build` (`contents: read`, `pages: read`): fails if `site/` is missing, then `npm ci`, `check:i18n`, `build`,
`npm test`; fails if the build brought its own `site/dist/appcast.xml` (a committed `site/public/appcast.xml`, the old
manual way, would otherwise be served before the first release and silently replaced after it); then
`fetch-appcast.sh --out site/dist/appcast.xml`, `configure-pages`, `upload-pages-artifact`.
`deploy` (`pages: write`, `id-token: write`, environment `github-pages`): `deploy-pages`.

### Where the appcast lives

The app's release channel reads `SUFeedURL https://zembil.halil.works/appcast.xml` (set by `bundle.sh`; `release.sh`
refuses a build with any other feed, `verify-release.sh` checks it again). So the feed must be `site/dist/appcast.xml`
at deploy time.

It is **not committed**. Each GitHub release carries its own `appcast.xml` (that release on top of the ten before it,
built by `release.sh --appcast <the published one>`), and `pages.yml` fetches the `appcast.xml` of the release GitHub
marks **Latest** on every build (`GET repos/haliloncen/zembil/releases/latest`: never a draft or a pre-release;
`publish` marks each new release `--latest`, so the feed is the release GitHub shows as Latest, whatever the tag dates):

- a release never needs a commit to `main` (no bot pushing past branch protection), and a site change never drops the
  feed: every site build fetches it again;
- the feed is versioned with the release it belongs to, so rolling back is choosing which release is Latest (below);
- `fetch-appcast.sh` refuses a feed that is not a Sparkle appcast, whose newest item is not that release, or that has
  no EdDSA signature; with a Latest release but no feed, the site build fails instead of publishing without it (so a
  release made by hand must carry `appcast.xml` and `SHA256SUMS.txt` too; `release.sh` prints those steps). Before the
  first release the endpoint answers 404 and there is simply no `/appcast.xml`.
- GitHub Pages serves it with `Cache-Control: max-age=600`; Sparkle checks once a day, so ten minutes do not matter.

### Homebrew tap: direct commit (recommended)

`publish` checks out `haliloncen/homebrew-tap` over SSH with the deploy key `HOMEBREW_TAP_DEPLOY_KEY` and commits `Casks/zembil.rb` as
`github-actions[bot]` ("zembil 1.0.0") straight to its default branch.

Why not a pull request: the cask is produced by `release.sh` from the template and checked by `verify-release.sh`
(version, the DMG's sha256, the URL, Ruby syntax) in a build the owner approved; a pull request would add a
second click and a window in which the GitHub release is out but `brew install` still gives the old version. Both ways
need the same write access to the tap, so a pull request buys no smaller permission. The tap is the owner's own
and holds only casks. Switch to a pull request if the tap ever gets other maintainers or a `brew test-bot` workflow that
should gate merges (replace the `git push` with `git push origin HEAD:zembil-$VERSION` and open the pull request with a
token that has Pull requests: read and write; a deploy key can push a branch but cannot open a pull request).

## Runner

The package needs the macOS 27 SDK (`#available(macOS 27.0, *)` code in `GhosttyTerminalFixed`, Swift 6.4, Xcode 27).

| Option | What it means today | Verdict |
|---|---|---|
| **(a) GitHub-hosted `xcode-27`** | GA since 2026-10-15; runs macOS 27; arm64 only (M1, 3 CPUs, 7 GB, 14 GB disk). Image 20261216 has Xcode 27.0 (27A266a, the owner's exact build) at `/Applications/Xcode_27.app` (also `Xcode_27.0.app`), 27.1 (default, `Xcode.app`), 27.2 and 27.3 RC. Free and unlimited on public repositories. GitHub now names images after the Xcode major, not the OS (sources 1–5). | **Chosen.** |
| (a′) older hosted images (`macos-26`, `macos-15`) | Xcode 26 and older, no macOS 27 SDK: the package would not build. | Not usable. |
| (b) Self-hosted on the owner's Mac | GitHub: "self-hosted runners should almost never be used for public repositories" — any fork PR could run code on it (source 6). Also the test suite opens off-screen windows on the owner's screen, and the runner would share the owner's keychain and user. Done safely it needs: a separate macOS user, a runner group limited to this repository and to `release.yml` only, JIT/ephemeral registration (one job, then gone; source 6), a unique label, "require approval for all outside collaborators", and never `ci.yml` (its runner is fixed in the file for that reason). | Not recommended; only as a fallback for `release.yml` (`RELEASE_MACOS_RUNNER`) if hosted runners lose Xcode 27. |
| (c) Paid macOS runners | GitHub's own `xcode-27-xlarge` (per-minute billing); WarpBuild (M4/M5 Pro, 6/12 vCPU, ~$0.08–0.16/min), Depot, Namespace, Cirrus Runners (~$150/month per runner). WarpBuild's macOS 26 image ships Xcode 27.0 (27A266a) with the macOS 27 SDK, no macOS 27 image yet (source 10, checked 2026-12-18): the package builds there, and the `#available(macOS 27)` paths take their fallback at test time. Xcode 27 on the others is still unconfirmed (source 11). | Only if hosted runs become too slow. |

Why (a): it has the exact Xcode the owner builds with, it is ephemeral (a fresh VM per job, nothing left behind, which
matters for the signing keychain), and it is free for a public repository. Switching later is kept apart per workflow,
so that a self-hosted label can only ever reach the release build:

- `ci.yml` `swift`: `runs-on: xcode-27`, fixed in the file. It runs the code of every pull request (same-repository
  ones, and fork ones once approved), so it never goes to a self-hosted machine. A larger hosted image
  (`xcode-27-xlarge`) or a provider's ephemeral VM is a reviewed pull request that changes that line.
- `RELEASE_MACOS_RUNNER` (repository variable): the `runs-on` of `release.yml`'s `build` only, default `xcode-27`. It
  runs only on `v*` tags the owner pushes, behind the `release` approval. A self-hosted runner is addressed by its own
  unique label (e.g. `zembil-mac`), a paid one by its provider's label.
- `XCODE_DEVELOPER_DIR` (repository variable): default `/Applications/Xcode_27.0.app/Contents/Developer`, the owner's
  build, for both workflows. When the image drops 27.0, set it to the 27.x the owner uses
  (`/Applications/Xcode_27.3.app/...`); the Toolchain step fails loudly until then. `RELEASE_XCODE_DEVELOPER_DIR`
  overrides it for the release build alone (a release runner with its Xcode elsewhere).
- actionlint 1.7.12 does not know the `xcode-27` label yet; `.github/actionlint.yaml` lists `xcode-27` and
  `xcode-27-xlarge` (actionlint calls that list "self-hosted-runner", but these are GitHub-hosted images).

## Secrets and variables

Secrets live in environments only (none at repository level). Everything that signs is in **`release`**: a job sees it
only when it references the environment and a reviewer has approved it (source 7). The tap's deploy key alone is in
**`release-publish`**, which has no reviewer and admits only `v*` tags, and only the owner can make those (the tag
ruleset below): no branch and no pull request reaches it. Until that environment is set up the key is in `release`. `ci.yml` and `pages.yml` use no secrets.

| Secret (environment `release`, the last one `release-publish`) | What | How to create |
|---|---|---|
| `DEVELOPER_ID_P12_BASE64` | The "Developer ID Application: …" certificate with its private key, exported as .p12, base64 | Setup step 4 |
| `DEVELOPER_ID_P12_PASSWORD` | The password chosen at export | Setup step 4 |
| `NOTARY_API_KEY_P8` | The App Store Connect API key file `AuthKey_<KEYID>.p8`, its text as is | Setup step 5 |
| `NOTARY_API_KEY_ID` | The key's ID (10 characters) | Setup step 5 |
| `NOTARY_API_ISSUER_ID` | The issuer ID (UUID) of the team key (decision of 2026-12-19: a team key with Developer access); the release checks it with the other keys before it builds | Setup step 5 |
| `SPARKLE_ED_PRIVATE_KEY` | The EdDSA update key (keychain account `zembil`), the one line `generate_keys -x` exports | Setup step 6 |
| `HOMEBREW_TAP_DEPLOY_KEY` | The private half of an ed25519 SSH key whose public half is a deploy key on `haliloncen/homebrew-tap` with write access (that repository only, no expiry; its title there is "zembil release-publish"). `publish` checks it before anything is public. To revoke it: delete that deploy key in the tap's settings | Setup step 7 |

| Variable (repository) | Default when unset | Used by |
|---|---|---|
| `RELEASE_MACOS_RUNNER` | `xcode-27` | `release.yml` build only (`ci.yml`'s runner is fixed in the file) |
| `XCODE_DEVELOPER_DIR` | `/Applications/Xcode_27.0.app/Contents/Developer` | `ci.yml` swift, `release.yml` build |
| `RELEASE_XCODE_DEVELOPER_DIR` | `XCODE_DEVELOPER_DIR` | `release.yml` build only |
| `BUNDLE_ID` | `works.halil.zembil` | `release.yml` prepare and verify |
| `HOMEBREW_TAP` | `haliloncen/tap` | `release.sh` (`TAP`, the cask's printed steps) |
| `HOMEBREW_TAP_REPO` | `haliloncen/homebrew-tap` | `release.yml` publish and check |
| `PUBLISH_ENVIRONMENT` | `release`: `publish` waits for a second approval | `release.yml` publish; `release-publish` lets it follow the approved build |
| `DMG_LAYOUT` | `finder` | `release.sh`: `plain` skips Finder's window layout of the DMG |

`GITHUB_TOKEN` gets per-job permissions (tables above); workflows start with `permissions: {}`.

How secrets are handled in the job: the .p12 is decoded into a 0600 temporary file, imported into a throwaway keychain
in `$RUNNER_TEMP` and deleted at once; only `codesign` and `security` may use the key (`-T`, no `-A`); the keychain is
added to the user search list in front of the others and removed, with the list restored, in an `always()` step. The
.p8 and the Sparkle key are written with `umask 077` to `$RUNNER_TEMP/keys` and deleted in an `always()` step;
`sign_update` reads the key file (`--ed-key-file`), never the command line. GitHub masks secret values in logs.

## One-time setup (the owner, in this order)

Each step is done by the owner, by hand. Nothing below was done yet.

1. **Repository and its first commit.** The public history starts with one commit, "Zembil 1.0.0", made from the tree of
   `release/1.0.0` with no parent; the local history stays in the local repository and is never published.
   **Never push `release/1.0.0`, the old `main` or any branch that descends from them to `haliloncen/zembil`, and never
   open a pull request from one:** each carries every earlier commit, the internal notes removed before 1.0.0, and the
   work e-mail address as author. For the same reason never `git push --all`, `--mirror` or `--tags` to it.
   - Create `haliloncen/zembil` on GitHub: public and empty (no README, license or .gitignore from GitHub).
   - In the local repository (its own `.git/config`, so only this repository commits with the public address):
     ```
     git branch archive/before-1.0.0 main                    # the old main, kept locally, never pushed
     git config user.name "Halil Öncen"
     git config user.email haliloncendev@gmail.com
     tree=$(git rev-parse 'release/1.0.0^{tree}')            # the reviewed tree, after its last fix
     first=$(git commit-tree "$tree" -m "Zembil 1.0.0")      # no parent: the whole public history
     git log -1 --format='%an <%ae> · %cn <%ce> · %s' "$first"   # the public address twice, "Zembil 1.0.0"
     git rev-list --count "$first"                           # 1
     git switch -C main "$first"                             # in the main checkout: main is now the public one
     git remote add origin git@github.com:haliloncen/zembil.git
     git push -u origin main
     ```
     `commit-tree` takes the tree as committed, nothing from the working folder (no `.build`, no untracked file such as
     a portrait for About). `git ls-remote origin` must then list `refs/heads/main` at `$first` and nothing else.
   - From then on every change is a branch from this `main` and a pull request (setup step 10). Branches cut before it
     share no history with it and cannot be merged; bring a change over as a diff (`git diff A B | git apply` on a new
     branch from `main`), not with `cherry-pick`, which keeps the old author address.
   - This push starts the Website workflow (`site/**` changed), and its `configure-pages` step fails until step 3 has
     set up Pages: expected, nothing is published. After step 3, re-run it (Actions → Website → Re-run all jobs). CI
     runs on the push as well; its four checks then appear in the ruleset picker (step 10).
2. **Actions settings** (Settings → Actions → General):
   - Actions permissions: allow `haliloncen` actions and selected non-`haliloncen` actions → "Allow actions created by
     GitHub" (all workflows use only `actions/*`); turn on "Require actions to be pinned to a full-length commit SHA".
   - Fork pull request workflows: "Require approval for all external contributors".
   - Workflow permissions: "Read repository contents and packages permissions"; leave "Allow GitHub Actions to create
     and approve pull requests" off.
3. **Pages and domain.**
   - Settings → Pages → Build and deployment → Source: **GitHub Actions**.
   - Same page → Custom domain: `zembil.halil.works` → Save (before DNS, source 13).
   - Account Settings → Pages → Add a verified domain: `halil.works`; GitHub shows a TXT record
     (`_github-pages-challenge-haliloncen.halil.works`) for the DNS; this stops anyone else's repository from taking the
     subdomain.
   - At the DNS host of `halil.works`: `CNAME  zembil  →  haliloncen.github.io.` (no repository name, not
     `*.pages.github.io`; source 13).
   - When the certificate is issued (up to 24 h): Enforce HTTPS.
   - Environment `github-pages` (created by GitHub): Deployment branches → `main` only.
4. **Developer ID certificate** (Apple Developer Program, account holder): Xcode → Settings → Accounts → Manage
   Certificates → + → Developer ID Application (or developer.apple.com with a CSR). Keychain Access → My Certificates →
   the "Developer ID Application: …" item (with its key) → Export… → `.p12` with a strong password. Then
   `base64 -i DeveloperID.p12 | gh secret set DEVELOPER_ID_P12_BASE64 --env release --repo haliloncen/zembil` and
   `gh secret set DEVELOPER_ID_P12_PASSWORD --env release --repo haliloncen/zembil` (it asks for the value). Delete the
   .p12 file. The local `release.sh` keeps using the login keychain's identity.
5. **App Store Connect API key**: App Store Connect → Users and Access → Integrations → App Store Connect API → Team
   Keys → + (access: Developer is enough for notarization). Download `AuthKey_<KEYID>.p8` (only once), note the Key ID
   and the Issuer ID. `gh secret set NOTARY_API_KEY_P8 --env release --repo haliloncen/zembil < AuthKey_<KEYID>.p8`,
   then `NOTARY_API_KEY_ID` and `NOTARY_API_ISSUER_ID`. Keep the .p8 in the password manager, delete the file.
6. **Sparkle key** (also the backup docs/v2/updates.md asks for). Export it into a private temporary folder, never the
   Desktop or Documents (iCloud Drive may upload them before the file is deleted):
   ```
   d=$(mktemp -d); chmod 700 "$d"
   preview/.build/artifacts/sparkle/Sparkle/bin/generate_keys --account zembil -x "$d/key"
   gh secret set SPARKLE_ED_PRIVATE_KEY --env release --repo haliloncen/zembil < "$d/key"
   ```
   Put the line into the password manager too, then `rm -P "$d/key"; rmdir "$d"`. Without this exact key no installed
   copy accepts an update (`release.sh` refuses any other key in a real release).
7. **Tap and deploy key** (after the environments of step 8): create `haliloncen/homebrew-tap` (public; a README and an empty `Casks/` are enough; `brew
   tap-new haliloncen/tap` makes one). Then make a key pair in a private temporary folder and hand it over:
   ```
   d=$(mktemp -d); chmod 700 "$d"
   ssh-keygen -q -t ed25519 -N "" -C "zembil release-publish" -f "$d/tap"
   gh repo deploy-key add "$d/tap.pub" --repo haliloncen/homebrew-tap --allow-write --title "zembil release-publish"
   gh secret set HOMEBREW_TAP_DEPLOY_KEY --env release-publish --repo haliloncen/zembil < "$d/tap"
   rm -P "$d/tap" "$d/tap.pub"; rmdir "$d"
   ```
   The key reaches only the tap and does not expire; to replace it, delete the deploy key and run the block again. If
   the tap's default branch gets a rule that requires pull requests, switch the publish step to a pull request (above).
8. **Environments** (Settings → Environments):
   - `release`: Required reviewers: `haliloncen`; leave **"Prevent self-review" off** (the owner pushes the tag and
     approves, alone). Deployment branches and tags → Selected → add the tag rule `v*`. The secrets of steps 4–6 go here.
   - `release-publish`: no reviewers. Deployment branches and tags → Selected → the tag rule `v*`, nothing else. Only the
     tap's deploy key (step 7) goes here. Then switch to it: `gh variable set PUBLISH_ENVIRONMENT --body release-publish
     --repo haliloncen/zembil`. To be asked a second time again, add a required reviewer to `release-publish`.
   - `release-dry-run`: no reviewers, no secrets (a dry run creates it on first use if it does not exist).
9. **Tag ruleset** (Settings → Rules → Rulesets → New tag ruleset): target `v*`; restrict creations, updates and
   deletions, with the owner on the bypass list; block force pushes. Only the owner can then start a real release.
10. **Branch ruleset for `main`**: require a pull request; require status checks `Swift package`, `Language scan`,
    `Website`, `Workflows` (they appear in the picker after their first run); block force pushes and deletion. The
    owner can keep a bypass for emergencies.
11. **Variables**: none needed while the defaults hold (table above). Never give `ci.yml` a self-hosted runner.
12. **First dry run**: Actions → Release → Run workflow → version `1.0.0`, dry run ✓ → download `zembil-1.0.0-dry-run`.
    `verify-release.sh` should report no warning. It is also the first run of the resolve step, of `brew audit` and of
    the hosted runner's release build.

## Cutting a release

1. `docs/release-notes/<version>.md` (docs/release-notes/README.md) in a pull request; merge it with CI green.
2. Optional: a dry run from the Actions tab for that version.
3. Tag the merged commit of `main` and push the tag:
   `git tag -a v1.0.0 -m "Zembil 1.0.0" <commit> && git push origin v1.0.0`. For 1.0.0 that is `main` after the
   first fix from the dry run (Homebrew's tap trust in the cask check); its notes are already in
   `docs/release-notes/1.0.0.md`.
4. Actions → Release: `prepare` runs; **approve `build`** (Review deployments → release). With
   `PUBLISH_ENVIRONMENT` set it is the only approval: when the build passes its checks, the release goes out. About
   20–40 minutes: the release build, then Apple's notary service twice (app, DMG). The job's limit is 150 minutes: each notarization
   waits at most 40 (`NOTARY_TIMEOUT`), and a refusal or a timeout prints Apple's answer.
5. `publish` runs by itself, or waits for a second approval without that variable. The GitHub release appears, the
   Website workflow starts, the tap gets `zembil 1.0.0`; `check` waits until the website serves the new appcast.
6. Check by hand once: `brew update && brew install --cask haliloncen/tap/zembil` on a clean account, and (from the
   second release on) an older release-channel copy offering the new version (About → Check for Updates…).

## Rolling back

Sparkle never offers a lower build, and a published release is never edited. So (the example: 1.1.0 is bad, 1.0.0 was
the release before it):

- **Before `publish` starts**: reject the `build` approval or cancel the run. Nothing is public. Fix, delete the tag
  (`git push --delete origin v1.1.0`, the owner's step) and tag again. To look at the signed files before anyone gets
  them, do a dry run first (same build and checks), or add a
  required reviewer to `release-publish` for that release: `publish` then waits.
- **After `publish`, to stop a bad release spreading**: mark it a pre-release (`gh release edit v1.1.0 --prerelease
  --repo haliloncen/zembil`), then run the Website workflow (`gh workflow run pages.yml --ref main --repo
  haliloncen/zembil`): the site serves the Latest release's appcast. A pre-release is never Latest; check with
  `gh release list --repo haliloncen/zembil` that the Latest label is on the previous release (if not:
  `gh release edit v1.0.0 --latest --repo haliloncen/zembil`, then run the Website workflow again). That appcast does
  not list 1.1.0, so copies that have not updated stay where they are. Revert the cask commit in the tap (`git revert`,
  push) so new installs get the previous version.
- **Then fix forward**: release 1.1.1 (a higher build number comes by itself). Its appcast is built on the Latest
  release's, so 1.1.0 is no longer in it; copies already on 1.1.0 update to 1.1.1.
- The very first release has nothing to roll back to: before `publish`, cancel; after it, fix forward with 1.0.1.
- Never delete a published release or its tag and never reuse a version: older appcast items and cask history point at
  those URLs.
- If the Sparkle key leaks: Sparkle supports key rotation (a release signed with the old key that carries the new
  `SUPublicEDKey`); plan it before revoking anything.

## What still blocks a first release

The first release is **1.0.0** (tag `v1.0.0`; notes in `docs/release-notes/1.0.0.md`). State on `release/1.0.0`
(2026-12-19), with nothing left to change in the repository for it:

1. **The owner's setup** (steps 1–11): repository `haliloncen/zembil`, Pages with the custom domain
   `zembil.halil.works` and its DNS, the Developer ID certificate, the notary API key, the Sparkle key secret, the tap
   `haliloncen/homebrew-tap` and its deploy key, the `release` and `release-dry-run` environments, the tag and branch
   rulesets. `main` is the one-commit public history made from `release/1.0.0`'s tree (step 1); `release/1.0.0`
   itself is never pushed and never merged through a pull request.
2. **The first hosted runs** (step 12, then the tag). The first test run on the hosted runner and the first dry run
   are done (2026-12-19): the tests' fixes are under "The hosted runner" above, the dry run's one fix is the tap trust in the cask check (Homebrew 6 and later load nothing from a tap that is not trusted, so `release.yml` trusts the throwaway tap's cask with `brew trust --cask` before `brew audit` and drops the trust after). The first real run (the tag) failed at signing: codesign reads a name in its arguments as Mac Roman unless the user's CoreFoundation text encoding is UTF-8, which the runner does not have, so the "Ö" in the Developer ID certificate's name became "√ñ" and matched no certificate. `release.sh` now resolves the name to the certificate's SHA-1 and signs with that; `sign-app.sh` checks every piece against the hash of the certificate it carries.
   As written before them: the
   hosted runner run of the tests (timing on 3 CPUs, AppKit in the runner's GUI session, the engine's Metal drawing on
   the VM's paravirtual GPU, the Fira Code step), the resolve step on a fresh runner, `brew audit --cask --strict` in
   the throwaway tap (not run locally either: it installs Homebrew's style gems and a tap, which would change the
   owner's Homebrew; locally the cask was loaded by Homebrew 7.0.21 in developer mode instead, see below), a real
   notarization, stapling and Gatekeeper check, Finder's DMG layout on a hosted runner (if it hangs or fails,
   `DMG_LAYOUT=plain`; the layout step gives up after two minutes anyway), the Pages deploy with the custom domain, the
   tap push. Expect a round of fixes on the first real runs; the first dry run (setup step 12) exercises everything up
   to the artifact.

Done on `release/1.0.0`: the site (`feat/site-docs`), the CI (`feat/ci`) and the release identity (`feat/bundle-id`:
`works.halil.zembil`, version 1.0.0, the one-time settings move) are merged, with this `pages.yml`; the site's brew
test expects `haliloncen/tap/zembil`, as the page says; the site's privacy page names `works.halil.zembil`; the release
notes for 1.0.0 are written. The marketing version needs no edit for a later release: `release.sh` builds with
`MARKETING_VERSION=<the tag's version>` and checks the result.

## Scripts (`preview/scripts/ci/`)

Bash 3.2 compatible, shellcheck-clean, each with `--help` and a `--dry-run` that needs no secret.

| Script | Does | Dry run |
|---|---|---|
| `keychain.sh setup\|cleanup` | Throwaway signing keychain from `CERTIFICATE_P12_BASE64`/`_PASSWORD`; prints and outputs the Developer ID identity; cleanup restores the search list | Prints every `security` command with secrets as `<set>`/`<missing>`, changes nothing |
| `notarize.sh <file> [--staple PATH]` | `notarytool submit --wait --output-format json`, Accepted or exit 1 with Apple's log; then staple + validate. API key (`NOTARY_KEY`, `NOTARY_KEY_ID`, `NOTARY_ISSUER`) or keychain profile (`NOTARY_PROFILE`) | Prints the commands |
| `release-notes.sh <version> --out FILE` | Notes file, else annotated tag message, else error (`--placeholder` for rehearsals) | Says which source, shows the first lines |
| `fetch-appcast.sh --repo R --out FILE` | The Latest release's `appcast.xml` (`releases/latest`; a 404 means no release yet, any other error stops), checked | Prints the `gh` commands |
| `verify-release.sh <dist> --version V` | Checks release.sh's folder before publishing (including the app's entitlements against `bundle/Zembil.entitlements`, its licence files, and the cask's exact `depends_on macos: :<name>` line for the app's minimum macOS); writes `SHA256SUMS.txt` | `--dry-run` judges a dry-run folder (ad hoc, no tickets) |
| `test-ed-key.swift <file>` | A throwaway EdDSA key (CryptoKit) for dry runs; never the real one | – |

`release.sh` got three small CI switches, all backward compatible: the API key variables above (else the keychain
profile, as before; `NOTARY_TIMEOUT` reaches `notarize.sh`), notarization through `notarize.sh` in a real release (a
dry run prints the same lines as before), and `DMG_LAYOUT=plain` plus a two-minute limit on Finder's layout. Its
closing lines now point to `release.yml` first; for a release by hand they list `verify-release.sh` (the checksums),
a GitHub release with all four files marked Latest, `gh workflow run pages.yml` instead of committing the feed, the
tap, and the check.

## Security notes

- Every action is pinned to a full commit SHA with its version in a comment; only GitHub's own `actions/*` are used,
  actionlint is a checksum-pinned download. Update pins deliberately (Dependabot for `github-actions` can be added).
- `permissions: {}` per workflow, the minimum per job; `persist-credentials: false` on every checkout except the tap's
  (it pushes).
- No `pull_request_target`, no secrets in `ci.yml`; workflow inputs reach shell steps only through `env:`, never
  `${{ }}` inside a script.
- Signing secrets only in the `release` environment, behind a reviewer, reachable only from `v*` tags that only the owner
  can create; real releases only from commits on `main`.
- Pull-request code runs only on GitHub-hosted runners: `ci.yml`'s macOS runner is fixed in the file; only
  `release.yml`'s build has a runner variable.
- Release builds use no cache (no cache poisoning path into a signed build).
- The GitHub release carries a build provenance attestation (`gh attestation verify Zembil-1.0.0.dmg --repo
  haliloncen/zembil`).

## Checked locally (2026-12-18)

Correction: the first version of this section said `release.sh 0.3 --dry-run` passed. It did, but only because the
worktree already had `preview/.build`; on a fresh checkout (what a runner has) `release.sh` stops at once with
`no sign_update in …/.build/artifacts/sparkle/Sparkle/bin`, before building anything. Found in review; `release.yml`
now resolves the packages first. Checked again after the review fixes:

- `actionlint` 1.7.12 on all three workflows (with `.github/actionlint.yaml` for the `xcode-27` label; shellcheck
  0.12.0 on every run block): no findings. `shellcheck preview/scripts/ci/*.sh` (also `-S style`): no findings.
- **Fresh checkout**: a new clone of `feat/ci` with these changes and no `.build`. `release.sh 0.3 --dry-run` there:
  exit 1, `no sign_update` (the review's finding, reproduced). `swift package --force-resolved-versions resolve`:
  exit 0 in about 4 s (SwiftPM's download cache), `sign_update` present. Then `release.sh 0.3 --dry-run` with a
  throwaway key (`test-ed-key.swift`) and a stand-in `security` (the keychain was not read): exit 0, the release
  build from scratch, DMG, appcast, cask, the new closing steps. `verify-release.sh --dry-run` on that folder: exit 0,
  every check ok, the bundle id warns; the same folder judged as a real release: exit 1, as it should.
- The cask: `depends_on macos: :tahoe`. Homebrew 7.0.21 (`brew ruby`, developer mode for that one command, the cask
  loaded from its text) reads it as `>= 26`; the old `">= :tahoe"` raises "Calling string comparison format for
  `depends_on macos:` is deprecated! Use `depends_on macos: :tahoe` instead". `verify-release.sh` on a copy of the
  folder with the old line: exit 1. `ruby -c` on the filled-in cask: ok.
- `fetch-appcast.sh` under `/bin/bash` 3.2 against a stand-in `gh`: no release (404) exit 0, `found=false`; Latest
  with its feed exit 0, `found=true`, `tag=v0.3`; Latest without a feed exit 1; a 401 exit 1; a feed of another version
  exit 1; a broken file exit 1; `--dry-run` exit 0.
- Every other script's `--dry-run` under `/bin/bash` 3.2: `notarize.sh` (keychain profile, and the API key with
  `NOTARY_TIMEOUT=40m`), `keychain.sh setup` / `cleanup` (with the stand-in `security`; `-lut 7200`),
  `release-notes.sh`: exit 0. Each script's `--help` now stops at its header.
- `swift test --skip-build --filter 'UpdateKitTests\.ReleaseTests'`: 6 tests passed (the cask lines they expect are
  now `depends_on macos: :tahoe` / `:sequoia`, matched with the line end).
- The skip list against `swift test list`: 1755 of 1789 selected, only the 30 `SmartBenchTests` and the 4
  `RealKeychainTests` left out; all 26 other targets run.
- `python3 -m unittest discover -s preview/scripts/tests`: 12 tests OK. `l10n-scan.py --summary`: total 0.
- From the first round, not touched by this one: `release-notes.sh` against an annotated tag, a lightweight tag and a
  file; the site's CI steps on a copy of `feat/site` 27eaa99 (`npm ci`, `check:i18n`, `build` pass; the static tests
  fail on the brew test, blocker 2).

## Checked on release/1.0.0 (2026-12-19)

On the merged tree (`feat/v2-pack9` + `feat/site-docs` + `feat/ci`), on an M3 Max with Xcode 27 and Node 24.13:

- `actionlint` 1.7.12: no findings. `shellcheck` 0.12.0 on `preview/scripts/ci/*.sh`: no findings.
- `python3 -m unittest discover -s preview/scripts/tests`: 12 tests OK. `l10n-scan.py --summary`: total 0.
- Site, the same steps as the CI job: `npm ci` exit 0 (npm reports 4 moderate advisories in the build tools' tree),
  `astro build` exit 0 (460 pages), `node --test tests/static.test.mjs tests/timers.test.mjs tests/trailer.test.mjs`
  30 of 30, `npm run check:i18n` exit 0 (every language 256/256), `node scripts/size.mjs` exit 0,
  `tests/webkit.test.mjs` 30 of 30 (macOS only; the CI job skips it on Linux). The brew test that blocked before
  passes (`haliloncen/tap/zembil`).
- `swift build --build-tests`: exit 0. `swift test --skip-build --filter UpdateKitTests`: 54 tests passed, among them
  the `release.sh` dry run with the cask's new `depends_on arch: :arm64` line. The four `SmartBenchTests` suites that CI
  now runs (`ImagePasteTests`, `HoverHintTests`, `PaneChromeClaimTests`, `PopupBenchTests`): 32 tests passed locally;
  on a hosted runner they are unproven (Metal on the paravirtual GPU; see "Which Swift tests run" under ci.yml).

## Checked on release/1.0.0 after feat/bundle-id (2026-12-19)

After `feat/bundle-id` was merged (one conflict, the "Build numbers" paragraph of docs/v2/updates.md) and the release
pieces were made to agree with it (085dc2d), on the same Mac:

- `swift build --build-tests`: exit 0. The full suite (`swift test --skip-build --skip RealKeychainTests`, ~18 min):
  2049 tests in 31 targets, exit 1 with one failure, the known timing-flaky
  `PanelToggleTests.aHeldEscapeDoesNotTypeIntoTheTerminal` (2 issues at `PanelToggleTests.swift:472` and `:475`); run
  alone right after: passed, exit 0. `IdentityKitTests` (the settings move) passed. The suite left no
  `works.halil.zembil.tests.move-*` defaults domain behind.
- `l10n-scan.py --summary`: total 0. `python3 -m unittest discover -s preview/scripts/tests`: 12 tests OK.
  `shellcheck` 0.12.0 on `preview/scripts/ci/*.sh` (also `-S style`): no findings. `actionlint` 1.7.12: no findings.
- Site: `npm ci`, `astro build` (460 pages), the static, timer and trailer tests (30 of 30), `check:i18n` (256/256 in
  every language), `size.mjs`, `webkit.test.mjs` (30 of 30): all exit 0.
- **Release rehearsal**, as in "Checked locally" above: a fresh clone of `release/1.0.0` (085dc2d) with no `.build`;
  `swift package --force-resolved-versions resolve` exit 0 (`sign_update` present); `DMG_LAYOUT=plain release.sh 1.0.0
  --dry-run --ed-key-file <throwaway key from test-ed-key.swift>` with a stand-in `security` (the keychain was not
  read) exit 0: the release build from scratch, DMG, update archive signed with the throwaway key (the dry run says it
  is not the app's `SUPublicEDKey`, as it should), appcast, cask; nothing sent to Apple. The app's Info.plist:
  `works.halil.zembil`, 1.0.0, build 202612191340, `SUFeedURL` `https://zembil.halil.works/appcast.xml`,
  `LSMinimumSystemVersion` 26.0, channel `release`, no `NSAllowsLocalNetworking`. The cask: `version "1.0.0"`, the url
  under `github.com/haliloncen/zembil/releases/download/v#{version}/`, `depends_on arch: :arm64`,
  `depends_on macos: :tahoe`, zap paths under `works.halil.zembil`. `verify-release.sh --dry-run --version 1.0.0`:
  exit 0, every check ok, the bundle id included (no warning any more). The same folder with `--bundle-id
  works.halil.terminal.preview`: exit 1 (dry runs now fail on the id too); judged as a real release: exit 1 (no
  Developer ID, timestamp, tickets or Gatekeeper yes), as it should. No build stayed registered with LaunchServices.

## Checked on release/1.0.0 after the review fixes (2026-12-19)

After the independent review's fixes (d354491: entitlements, licence texts in the app, `isPublic`, the first push
without history, internal notes out, the site's Apple silicon line; 1842fd9: no doubled licence files), on the same Mac:

- `swift build --build-tests`: exit 0. The full suite (`swift test --skip-build --skip RealKeychainTests`): 2050 tests
  in 31 test runs, exit 0, no failure. `PanelToggleTests.aHeldEscapeDoesNotTypeIntoTheTerminal` now waits for the
  panel's state instead of a fixed 400 ms and passed (0.66 s). The new About test (links and licence line in every
  language at 300, 360, 468 and 560 pt) passed. The SmartBench baselines passed on the scrubbed `claude-classic.bin`.
  No `works.halil.zembil.tests.*` defaults domain was left by this run. After 1842fd9: `UpdateKitTests` 55 of 55.
- `l10n-scan.py --summary`: total 0. `unittest`: 12 tests OK. `shellcheck` (also `-S style`) and `actionlint` 1.7.12:
  no findings.
- Site: `npm ci`, `check:i18n` (256/256 in every language), `npm run build`, the static, timer and trailer tests (30 of
  30), `webkit.test.mjs` (30 of 30): all exit 0.
- **Release rehearsal** on a fresh clone of 1842fd9, as above (throwaway key, stand-in `security`, `DMG_LAYOUT=plain`):
  resolve, `release.sh 1.0.0 --dry-run` and `verify-release.sh --dry-run --version 1.0.0` exit 0, every check ok,
  among them the app's entitlements (Apple Events, microphone, camera; none on Sparkle's pieces) and the licence files
  (22, with `LICENSE`, `NOTICE` and `libxev.txt`). The cask's zap list now has `~/Library/Logs/Zembil` and the saved
  application state. Judged as a real release: exit 1, as it should. No build stayed registered with LaunchServices.
- Not checked here: the app on macOS 26 (no such Mac; the minimum is 26.0), and Apple Events, microphone and camera
  prompts on a Developer ID build (the dry run is signed ad hoc).

## Sources

1. actions/runner-images README, available images: https://github.com/actions/runner-images/blob/main/README.md
2. Xcode 27 image readme (image 20261216.0451.1: Xcode 27.0–27.3, macOS 27.0.1, Node 24, Homebrew):
   https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md
3. GitHub changelog, Xcode 27 runner image in public preview (2026-07-16; one Xcode major per image):
   https://github.blog/changelog/2026-07-16-xcode-27-runner-image-now-in-public-preview
4. GitHub changelog, Xcode 27 image runs on macOS 27 (2026-09-10):
   https://github.blog/changelog/2026-09-10-xcode-27-runner-image-now-runs-on-macos-27
5. GitHub changelog, Xcode 27 runner image generally available (2026-10-15):
   https://github.blog/changelog/2026-10-15-xcode-27-runner-image-generally-available
6. Secure use reference (self-hosted runners and public repositories, JIT runners, pinning to SHAs, GITHUB_TOKEN):
   https://docs.github.com/en/actions/reference/security/secure-use
7. Deployments and environments (required reviewers, self-review, deployment tags, secrets after approval):
   https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments
8. GitHub-hosted runners reference (`xcode-27` label, 3 CPU / 7 GB, free on public repositories; it does not say
   anything about GUI sessions):
   https://docs.github.com/en/actions/reference/runners/github-hosted-runners
9. The hosted macOS image turns on automatic GUI login for its runner user (`autoLoginUser`), so jobs run in a
   logged-in session: https://github.com/actions/runner-images/blob/main/images/macos/scripts/build/configure-autologin.sh
   (read 2026-12-18). That this suite's AppKit tests pass there is still to be seen on the first hosted run.
10. Third-party macOS runners compared: https://betterstack.com/community/comparisons/getmac-alternatives/,
    https://www.warpbuild.com/compare/github-actions (read 2026-12-18: macOS 14, 15 and 26 images; the macOS 26 image
    ships Xcode 27.0, 27A266a, and the macOS 27 SDK; a macOS 27 image only later)
11. Depot macOS runners: https://depot.dev/blog/now-available-macos-26-github-actions
12. Installing an Apple certificate on macOS runners (keychain steps, cleanup):
    https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications
13. Managing a custom domain for GitHub Pages (CNAME to `<user>.github.io`, no CNAME file with Actions, add the domain
    before DNS, Enforce HTTPS):
    https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site
14. Apple, customizing the notarization workflow (notarytool, API keys, stapling):
    https://developer.apple.com/documentation/security/customizing-the-notarization-workflow
15. Sparkle, publishing an update: https://sparkle-project.org/documentation/publishing/ ; `sign_update --help`
    (Sparkle 2.11.0): `--ed-key-file <file>` or `-` for standard input, `-p` prints only the signature.
16. actionlint 1.7.12 release and checksums: https://github.com/rhysd/actionlint/releases/tag/v1.7.12
17. Dependency caching reference (cache scopes: a branch restores its own and the default branch's caches):
    https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching
