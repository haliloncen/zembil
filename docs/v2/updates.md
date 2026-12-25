# Updates (feat/v2-updater)

Zembil updates itself with [Sparkle](https://sparkle-project.org) 2.11.0 (MIT, SwiftPM binary). Distribution: a notarized DMG on GitHub Releases and the Homebrew cask `haliloncen/tap/zembil`; the release pipeline is in docs/ci.md.

## What the user sees

- **Once a day** Zembil looks for a new version (`SUEnableAutomaticChecks`, `SUScheduledCheckInterval` 86400), **downloads it in the background** and **installs it when Zembil quits** (`SUAutomaticallyUpdate`). All three are Info.plist defaults; the user's choice lives in Sparkle's own user defaults.
- **A calm notice on the island**, never a window by itself: "Zembil 0.3 is ready" / "It installs when you quit." with **Restart Now** and **Release Notes**. It is a result card (the `.done` state, tab id `update`) with two pills of its own (`NotchAction`), stays for 60 s, then leaves the island. While the panel is open the island is hidden, so the notice waits and comes when the panel closes. The update itself keeps waiting: the menu says "Restart to Install Zembil 0.3", About shows it with its own Restart button.
- **Release Notes** opens the update's page: the GitHub release page on the release channel (`fullReleaseNotesLink`), the `notes-<build>.html` page `dev-publish.sh` writes next to the dev feed (`DevChannelNotes`, a file URL in the default browser). Without a page the second pill is **Later**: while an update waits for the quit, Sparkle's session is open and its window cannot show anything (`-checkForUpdates` is refused), so a Release Notes pill would do nothing.
- With automatic installing off, a scheduled find is the island's too: "Zembil 0.3 is available" / "Install it when you like." with **View Update** (Sparkle's window, now asked for) and **Later**. After Later the menu bar item's menu keeps a "Zembil 0.3 is available" item (the island's own words) that does what View Update does, until Sparkle's session for it ends.
- **Restart Now** first counts the running commands. If there are any, it asks with the quit question's own words: the "still running" title of the quit question, "Restarting to install the update stops them.", Cancel, **Restart Anyway**. The quit that the installer then starts does not ask again: `UpdateCoordinator.relaunchConfirmed` is set only when Sparkle's immediate-installation block ran (`Updater.installNow()` returns true), holds for a minute, and is cleared by every cancelled quit (the card's unsaved-edits note answered Cancel, the quit question answered Cancel; `quitCancelled()`), so a later quit asks again (`quitAsks(running:)`). An update that waits without that block (it came through Sparkle's scheduled session, `SPUUserUpdateStageInstalling`) is shown in Sparkle's window instead, whose Install button decides; the quit that follows asks like any quit. An update that is only downloaded (`…StageDownloaded`, not yet with the installer) is "available", not "ready": a quit would not install it.
- **Check for Updates…** (menu bar item's menu, About) uses **Sparkle's standard window**: it is a check the user asked for, the window shows the notes and the buttons people know, and a custom glass driver would have been a second installer UI to keep in step with Sparkle. The island never speaks for a check the user asked for.
- **About** (under the version chip): the Check for Updates… button, the last check ("Checked 3 min. ago" / "Not checked yet" / "Checking…"), and the switch **Download and install automatically**. When an update waits: "Restart Now" and "Zembil 0.3 installs when you quit". The rows are only there when this copy has an updater.
- **Agent runs** (`--no-hotkey` or `--ctl-target`) get `DisabledUpdater`: no Sparkle object is made, no check, no connection, no menu items, no About rows (`UpdateModeTests.anAgentRunMakesNoSparkleUpdater`). `ctl <target> updates` prints the state (`updater=DisabledUpdater`).

Why About and not Settings → General: General must fit 688 pt in all 20 languages and already carries the most rows; the update rows are about this copy of the app (version, last check), which is what About is for.

**Not in settings files.** The update choices are Sparkle's user defaults (`SUAutomaticallyUpdate`, `SUEnableAutomaticChecks`, `SULastCheckTime`) and do not travel in `SettingsTransfer`: they are this Mac's state, like the last check time, and a file from a Mac where someone turned automatic installs off should not silently turn them off here.

## In front

Sparkle's windows (checking, the update with its notes, the download, ready to install) stand **in front of the settings window and the open quake panel**, each one as it comes. Sparkle leaves them at the normal level (measured with 2.11.0's own user driver) and offers no access to them, while the settings window floats as long as Zembil is active and the quake panel always does: "Check for Updates…" from Settings → About opened its window behind the settings (owner, 2026-12-25).

- **Which windows.** `UpdateWindows` looks at every window AppKit is about to show or keeps on the screen (`NSWindow.didUpdateNotification`; AppKit sends it before the window appears, so nothing flashes up behind) and takes those at the normal level that belong to Sparkle's framework: the window, its controller, its delegate or its content is of a class from that bundle. No class of Sparkle is named. If a later Sparkle makes its windows some other way they stay where Sparkle puts them, and `sparkleHasWindowControllersOfItsOwn` is the test to look at after an update of it.
- **What level.** The settings window's own rule, in one place for both (`PanelKit.PanelPeers`, docs/v2/settingswindow.md, "Level"): floating while Zembil is active, under the front window of the other app while it is not. A download that goes on behind another app comes back with "Check for Updates…". It also floats again as soon as Zembil is active for any other reason, and the quake panel with the keyboard is one (docs/m0/panel.md): opened with its shortcut over another app, it brings the window up over that app too, as it does the settings window.
- **In what order.** Among themselves the windows keep the order the user left them in; a click on the settings window brings that one to the front, as anywhere on the Mac. Beside the panel the order must be said: a window that comes up to the panel's level is put over it or under it by the window server (both measured, mostly under). So with the activation `PanelPeers` brings the window the user came for in front of the panel: the one asked for from another app ("View Update" on the island: Sparkle shows its window at once, Zembil becomes active some turns later), the one with the keyboard, and one shown between the activation and the notice of it. The others stay where they are put, so that a click on the panel does not bring them over it.
- **Zembil comes to the front** for a check the user asks for (`UpdateWindows.comeForward()`: `NSApp.activate()`, and a window that is open already counts as asked for again). Sparkle asks for it only when `NSApp.isActive` is false, and that is true while the quake panel has the keyboard over another app (docs/m0/panel.md).
- **Alerts** ("You're up to date", an error) are the system's `NSAlert`, at the modal level (8, over the floating 3) by themselves (measured in an app without a Dock icon, as Zembil is, while it was not active).

The app's other windows were looked through for the same fault: the quit question is an `NSAlert` too; Export and Import are sheets on the settings window and change level with it (measured); the shortcut recorder and the glass menus have levels above the panel; a page in the smart card opens no window.

## Channels

`scripts/bundle.sh` writes the channel into the Info.plist (`ZembilUpdateChannel`):

| `CHANNEL=` | Feed | For |
|---|---|---|
| `development` (default) | the local dev feed, `~/Library/Application Support/Zembil/DevChannel/appcast.xml` (`DEV_FEED_FOLDER=` to move it) | the owner's daily builds |
| `release` | `https://zembil.halil.works/appcast.xml` (`SUFeedURL`) | `release.sh` |
| `none` | none: the updater is off | builds handed around for testing |

Both channels belong to the bundle id `works.halil.zembil` (1.0.0; the development builds before it were `works.halil.terminal.preview`, docs/v2/settings.md, "The move to works.halil.zembil"). Nothing of the development channel depends on the id: the feed folder is Zembil's support folder and the ping is the fixed name `works.halil.zembil.devchannel.published`, so development builds keep working under the new id. `release.sh` refuses a build that still has the old id. Both channels use the same EdDSA key (`SUPublicEDKey 226ZXy2XK/kIYBk3N3rRtwTaT2QY88sMs/zJ9KjjCJk=`), `SUVerifyUpdateBeforeExtraction` (the archive's signature is checked before it is unpacked).

**The development feed is served by Zembil itself.** Sparkle accepts only http(s) archive URLs (`SUAppcastItem.m`: "File URL must have a http or https URL scheme"), so a `file://` feed cannot work. `UpdateKit.DevFeedServer` serves the feed folder on 127.0.0.1 only, on demand: the port is chosen at start and kept (Sparkle checks at once when the feed URL changes), the socket opens when a check starts, stays open while Sparkle's session runs and a download may still follow (its window waits for a choice), and closes after two idle minutes, also while a downloaded update waits for the quit (nothing more is fetched then). It answers GET and HEAD for plain file names of that folder only (no paths, no dot files, no symlinks), and only to `Host: 127.0.0.1:<port>` or `localhost:<port>` (DNS rebinding). The archive URLs in the dev feed are bare file names, read relative to the feed. No daemon, no LaunchAgent. Development builds carry `NSAllowsLocalNetworking`; release builds read HTTPS only.

**Build numbers.** `CFBundleVersion` is the UTC minute, `YYYYMMDDHHMM` (`scripts/build-number.sh`), never smaller than or equal to the previous build's (a stamp in `preview/build/.build-number` and the app being replaced): two builds in one minute get +1. Sparkle compares it as a number, so 202612181430 is newer than the old "2". `CFBundleShortVersionString` stays the marketing version: 1.0.0 for the first public release (`bundle/Info.plist`; development builds say it too), then 1.0.1, 1.1.0 and so on; `release.sh <version>` writes it into the release build and refuses a build that says another. On the development channel the notice names the build too: "Zembil 1.0.0 (202612181430) is ready".

## The owner's daily loop (development channel)

```sh
cd preview
OUT=build/next scripts/bundle.sh             # CHANNEL=development is the default
scripts/dev-publish.sh build/next/Zembil.app  # signs with the keychain key (account zembil), adds it to the dev feed
```

`dev-publish.sh` zips the app (`ditto -c -k --keepParent`), signs the archive with `sign_update` (keychain account `zembil`; `--ed-key-file FILE` for another key), verifies the signature with `sign_update --verify` and again against the app's own `SUPublicEDKey` (`scripts/ed25519-verify.swift`, CryptoKit, public key only: a build signed with another key would be refused by its copies, silently for a background update), writes the notes page `notes-<build>.html`, and writes the dev appcast: newest first, five kept (`--keep N`), the dropped archives and their notes pages deleted, `minimumSystemVersion` from the app's `LSMinimumSystemVersion`, the notes taken from `git log` since the previous build's commit (the app carries `ZembilCommit`; "-dirty" when built from uncommitted changes). It refuses a build that is not on the development channel, older than the feed's newest, or with the feed's newest build number (a copy already on that number would never take it; make a new build, or `--replace` on purpose). Then it posts the Darwin notification `works.halil.zembil.devchannel.published`; a running development copy checks at once in the background, downloads, and the island says it is ready. `--no-ping` (and any `--feed-dir`) skips that.

**When the running copy looks.** Sparkle starts no check while its session is open, and a downloaded update that waits for the quit keeps it open until the quit (`SPUAutomaticUpdateDriver` stays alive because Zembil handles the reminder itself; even a fresh check would only resume the waiting item). So:

- a development copy checks once **right after it starts** (`UpdateCoordinator.checkWhenFree("start")`; the feed is on this Mac, nothing goes out). A build published while Zembil was not running, or while the one before it waited for the quit, comes in then, not on tomorrow's scheduled check (installing sets `SULastCheckTime`);
- a ping while a check or a found update holds the session is remembered and runs as soon as the session ends (`owesCheck`);
- a ping while a downloaded build waits for the quit says so on the island again: "Zembil 0.2 (202612181430) is ready" / "A newer build comes after it." (`newerFollows`). Restart Now installs the waiting build; the restarted copy looks at once and fetches the newer one, which then asks for its own restart. The log says `updates: dev-publish: … waits for the quit; the newer build comes after the restart`.

`scripts/guncelle.sh` stays as the **fallback** (a copy without the updater, or when Sparkle refuses): it moves `build/yeni/Zembil.app` in place after the running copy quits.

## A release

```sh
cd preview
scripts/release.sh 1.0.0 --dry-run --ed-key-file <test key>     # rehearsal: ad hoc signature, nothing sent anywhere
scripts/release.sh 1.0.0                                         # the first release: a new appcast with this one item
scripts/release.sh 1.0.1 --appcast <Latest release's appcast.xml>  # later ones: on top of the published feed
```

It reads `docs/release-notes/<version>.md` (Markdown), then:

1. **Build**: `CHANNEL=release MARKETING_VERSION=<version>` bundle.sh, signed with the first "Developer ID Application:" identity in the keychain (found by that prefix, never a hard-coded team; `--identity` to choose), hardened runtime, secure timestamp. A real release refuses uncommitted changes. With `--app <prebuilt>` the app is checked first (version, channel, build number, `LSMinimumSystemVersion`, `SUPublicEDKey`) and then signed again inside out by `scripts/sign-app.sh`, the same script bundle.sh uses: Sparkle's `Autoupdate`, `Updater.app`, the framework, the app, each with the identity (Developer ID with `--timestamp`; ad hoc in a dry run) and the hardened runtime, each checked afterwards. A nested piece that kept its Apple Development signature without a timestamp would fail notarization.
2. **Notarize and staple the app**: `xcrun notarytool submit … --keychain-profile zembil --wait`, `xcrun stapler staple`.
3. **Update archive** `Zembil-<version>.zip` from the stapled app.
4. **DMG** `Zembil-<version>.dmg` with `hdiutil`: the app, a link to Applications, and our background (the bat hanging from the top, an arrow to Applications; `packaging/dmg/background.swift`). Finder lays out the window in a real release (`packaging/dmg/layout.applescript`, best effort: a plain window if Finder says no); a dry run never mounts anything and makes the plain DMG. The DMG is signed, notarized and stapled.
5. **Signs the update** with `sign_update --account zembil` (the keychain key), verifies it, and verifies it again against the app's `SUPublicEDKey` (a real release refuses a mismatch; a dry run with a test key only says so).
6. **Appcast** `appcast.xml`: this release on top of the published one (`--appcast`), ten kept, the notes rendered to HTML in the item (`appcast.py markdown`: headings, lists, emphasis, code, links; everything else escaped), `fullReleaseNotesLink` to the GitHub release page (the island's Release Notes pill opens it), `minimumSystemVersion` from the app's `LSMinimumSystemVersion`.
7. **Cask** `zembil.rb` from `packaging/homebrew/zembil.rb` with the version, the DMG's sha256, the repository, the bundle id and `depends_on macos` filled in (Homebrew's name of the package's minimum macOS, `appcast.py brew-macos`: 26 → `:tahoe`, 15 → `:sequoia`; an unknown one stops the release). The template's own `# (template)` notes are left out.

On GitHub the same script runs in `release.yml` (docs/ci.md): an App Store Connect API key instead of the keychain profile (`NOTARY_KEY`, `NOTARY_KEY_ID`, `NOTARY_ISSUER`), notarization through `scripts/ci/notarize.sh`, which reads Apple's answer and prints its log on a refusal (at most `NOTARY_TIMEOUT`, 40 minutes there), and Finder's DMG layout with a two-minute limit (`DMG_LAYOUT=plain` skips it); the workflow then publishes what the script only prints.

Everything goes to `dist/<version>/` (`dist/<version>-dry-run/` for a dry run; git ignores `dist/`). **Nothing is uploaded.** The script ends by pointing to `release.yml` (push the tag `v<version>`; docs/ci.md), and for a release by hand prints the owner's steps, in this order: `scripts/ci/verify-release.sh` (it writes `SHA256SUMS.txt`), `gh release create v<version> <dmg> <zip> appcast.xml SHA256SUMS.txt … --repo haliloncen/zembil --latest` (all four files: the website takes `/appcast.xml` from the release marked Latest, and a Latest release without it stops every later website and release run), `gh workflow run pages.yml --ref main` (the feed is never committed to the site), the tap's `Casks/zembil.rb` (`git add Casks/zembil.rb`, then commit and push: the first release adds the file), and a `brew install --cask haliloncen/tap/zembil` check. In a dry run the notarytool and stapler commands are printed instead of run, and without `--ed-key-file` nothing is signed (the keychain command is only printed).

## Homebrew

The tap's name is in one place, `TAP` in `scripts/release.sh` (default `haliloncen/tap`, the repository `github.com/haliloncen/homebrew-tap`). Homebrew names a cask `<user>/<tap>/<cask>`, where `<tap>` is the tap repository's name without `homebrew-`: a repository called `homebrew-zembil` would have made it `haliloncen/zembil/zembil`, so the tap is the general `homebrew-tap` and the command is `brew install --cask haliloncen/tap/zembil`. In the official `homebrew/cask`, later, it is `brew install --cask zembil`.

The cask: `url` to the GitHub release DMG, `auto_updates true` (Zembil updates itself; `brew upgrade` leaves it alone without `--greedy`), `depends_on arch: :arm64` (`bundle.sh` builds for the host's architecture only), `depends_on macos: :tahoe` (that macOS or later, from the package's `LSMinimumSystemVersion`, today 26.0; Homebrew deprecated the older string form `">= :tahoe"`, and `verify-release.sh` checks the exact line), `app "Zembil.app"`, `zap` of its folders and defaults, `livecheck` with `strategy :sparkle` on the appcast.

## The key

The EdDSA private key is in the owner's login keychain, account `zembil` (public key above). **Back it up once**: without it no installed copy accepts an update again.

```sh
preview/.build/artifacts/sparkle/Sparkle/bin/generate_keys --account zembil -x ~/Desktop/zembil-sparkle-key.txt
```

Put the file's single line into the password manager, then delete the file. To sign on another Mac: `generate_keys --account zembil -f <file>` imports it. The scripts only ever sign with `--account zembil` or an explicit `--ed-key-file`; the tests make throwaway keys with CryptoKit and never touch the keychain.

## Packaging

`scripts/bundle.sh` now: puts `Sparkle.framework` in `Contents/Frameworks` (`ditto` from the build folder), removes its XPC services (only sandboxed apps need them; Zembil is not sandboxed), drops the build folder's absolute rpaths so the binary finds Sparkle through `@executable_path/../Frameworks` (Package.swift's linker flag), and signs inside out with the hardened runtime through `scripts/sign-app.sh`: `Autoupdate`, `Updater.app`, the framework, the app. sign-app.sh checks every piece afterwards (the identity asked for as the first authority, or ad hoc; the runtime flag) and runs `codesign --verify --strict --deep`.

**Entitlements (1.0.0).** The app itself, and only the app, is signed with `bundle/Zembil.entitlements`:
`com.apple.security.automation.apple-events`, `com.apple.security.device.audio-input` and `com.apple.security.device.camera`.
Under the hardened runtime, macOS holds the terminal responsible for what a command run in it asks (TCC), and without these
entitlements it refuses Apple Events (`osascript` gets error -1743), the microphone and the camera without ever asking;
with them it asks in Zembil's name, with the `NS…UsageDescription` texts of `Info.plist`. Ghostty, iTerm2 and WezTerm ship
the same. Sparkle's pieces get none; sign-app.sh and verify-release.sh check both. Not added: the
`personal-information.*` entitlements (contacts, calendars, location, photos), which would need usage texts in 20 languages
for prompts no command has asked for yet. The licences the binary owes (`LICENSE`, `NOTICE`, every text NOTICE names) go
into `Contents/Resources/Licenses`.

## Files

- `Sources/UpdateKit/`: `UpdateConfiguration.swift` (channel, feeds, `UpdateMode.resolve`: agent runs off), `Updater.swift` (protocol, `UpdateState`, `DisabledUpdater`, `FakeUpdater`), `SparkleUpdater.swift` (Sparkle behind the protocol; gentle reminders; `probe()` for tests), `UpdateWindows.swift` (its windows in front of ours, with `PanelKit/PanelPeers.swift`), `UpdateCoordinator.swift` (`UpdateRouter`: what goes to the island; `UpdateIslandWords`; `UpdateCoordinator`: notice, pills, Restart Now), `DevFeedServer.swift`, `UpdateKitStrings.swift` + catalog (12 keys, 20 languages).
- `Sources/NotchKit`: `NotchAction`, `NotchItem.actions`, `NotchEvent.action(tab:id:)`; a result with actions opens as the question card with those pills.
- `Sources/AboutKit/AboutUpdates.swift` (`AboutUpdate`, `AboutUpdateAction`, the rows), `AboutHero`, `AboutView.update` / `onUpdateAction`; Sparkle thanked under Acknowledgments with its licence (`Licenses/sparkle.txt`).
- `Sources/TerminalPreview/AppController+Updates.swift` (the glue: `menuUpdate`, a `ZembilMenuUpdate` with the updater's words), the
  menu bar's glass panel and its classic menu (pack9: `ZembilMenuKit`; the panel's row "Zembil 0.3 is ready" with Restart Now or
  "Zembil 0.3 is available" with View Update, "Check for Updates…" under its hairline; the classic menu's Restart to Install,
  "Zembil 0.3 is available" and Check for Updates…, docs/v2/zembilpanel.md), `applicationShouldTerminate` (`UpdateCoordinator.quitAsks`; `quitCancelled()` on every cancelled quit, also from the card's note in `settleCardBeforeQuit`).
- `scripts/bundle.sh`, `sign-app.sh`, `build-number.sh`, `dev-publish.sh`, `release.sh`, `appcast.py`, `ed25519-verify.swift`; `packaging/dmg/`, `packaging/homebrew/zembil.rb`.
- Tests: `Tests/UpdateKitTests/` (mode, server, router and coordinator: owed checks, dev-publish while a build waits, Restart Now with and without Sparkle's block, the quit question after a cancelled quit; Sparkle selectors, build numbers, dev-publish end to end with a throwaway key and Sparkle's own check through the loopback server, notes pages, `--replace`, the key check; appcast shape, release.sh dry run with every nested piece signed again, the minimum macOS from the package, sign-app.sh, pictures; `UpdateWindowsTests`: made-up windows of another bundle's classes far from every display), `Tests/PanelKitTests/PanelPeersTests.swift`, `Tests/NotchKitTests/NoticeActionTests.swift`. The Sparkle probe uses the defaults domain `works.halil.zembil.tests.probe` and deletes it afterwards with `defaults delete` (through cfprefsd, so no empty plist is written back).

Pictures: `UPDATE_PICTURES=<folder> swift test --filter UpdatePictureTests` draws the island notice (notch and capsule; `island-newer-*` is the development notice after a dev-publish while a build waits) and About's rows in English and Turkish, dark and light.

## Not tested

- A real notarization, stapling, Developer ID signature with a timestamp, and the Finder layout of the DMG: they need Apple's servers or Finder automation; only the dry run ran.
- A real install and relaunch by Sparkle (`Autoupdate` replacing the running app): the tests stop at Sparkle finding the newer build in the dev feed; installing would replace an app.
- The island notice in the running app: shown in pictures and tests of the coordinator and the presenters, not on screen.
- The development channel's catch-up after a real restart (a build published while another waited, fetched by the restarted copy's start check): tested with the coordinator and `FakeUpdater`; the behaviour of Sparkle it relies on (no check while the automatic session waits, `SULastCheckTime` set on install) was read in Sparkle 2.11.0's source (`SPUAutomaticUpdateDriver.m`, `SPUUpdater.m`).
