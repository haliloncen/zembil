# v2 · about lane

"Zembil Hakkında": a page made as a scene rather than a dialog box; first in the panel's large glass surface, since `feat/v2-sw-wire` the settings window's About section. `AboutKit`, one new file in `NotchKit` (`MascotFigureView`), the wiring in the app, and `about-demo`. Made 2026-12-18 on macOS 27.3, Xcode 27.0. Pictures and logs: `<scratch>/v2/about/` (not in git).

## What it shows

- **The scene.** The basket hangs from the top edge on its rope, under a light that falls along it. "Zembil" is set large below it, with Alev standing after the name like a cursor. The bat hangs from the same edge, and Tekir lies on the corner of the developer card. Tagline "Gökten zembille indi.", one sentence on what it is, and the version.
- **Version chip.** "Sürüm 0.2 (2)" from the bundle (`CFBundleShortVersionString`, `CFBundleVersion`); without a bundle it says "Geliştirme sürümü". A click copies `Zembil 0.2 (2) · macOS 27.3 (26C62)` and shows "Kopyalandı" for 1.6 s.
- **Developer card.** A portrait, "Halil Öncen", "Yazılım geliştirici", halil.works and github.com/haliloncen. Under "Başka işleri": Archboard (getarchboard.app) and Kozmik Kimya (App Store, Google Play). No employer, city or e-mail address.
- **Thanks.** One quiet line, "Teşekkürler · Ghostty, libghostty-spm, DisplayLink ve temaların yazarları", that opens into a list. Each work shows its role, licence and holder, and opens to the full licence text and its site.
- **One switch for what is public.** `AboutRelease.isPublic` (`true` since 1.0.0, when the source went public) adds the project links (zembil.halil.works, the source on GitHub) under the version and the sentence on Zembil's own licence under the thanks. Nothing else changes.

## Moving parts

- **Opening**, once per launch at full length (about 1.9 s): the basket comes down on its rope, the name springs out of it, the flame lights, the lines rise, the card settles, the cat and the bat arrive. Every label has a layer of its own (`Label` sets `wantsLayer`); before that the name and the lines had no layer and stood still from the first frame. Later openings are short: the name settles and the basket waves. A click, a key or the wheel ends it at once. Under Reduce Motion the page is still from the first frame.
- **Afterwards** nothing ticks. The creatures follow the pointer with their eyes, the scene leans a few points with it (spring, not under Reduce Motion), and a creature under the pointer turns to it.
- **The surprise.** A click on the basket drops a simit that bounces on the name and rolls off; the others look at it. Under Reduce Motion the basket only blinks and nothing falls. Three clicks within 0.9 s call all four creatures. Other creatures do a trick.
- **Keyboard and VoiceOver.** In the settings window Esc and ⌘W close the window (in the panel-era surface Esc, ✕ and a click outside closed it). Tab goes version → halil.works → GitHub → Archboard → App Store → Google Play → Teşekkürler (→ the rows when open). Return and Space activate. VoiceOver reads the name, tagline, sentence, version ("Sürüm 0.2, derleme 2"), the developer group in order, then the thanks.
- **Settings.** Theme colours, dark and light themes; Increase Contrast thickens rims and drops the glow; Reduce Transparency makes the card opaque. In light themes the basket and its cream rope get a thin dark edge (a shadow on the figure's view, not in the art), and the warm light behind the basket is off: over the blue light it made a grey cloud.
- **Narrow panels.** The page is as wide as the panel allows (560 pt at most). The card's rows wrap: what a work is goes under its name when the links need the room, the links under that when they do not fit beside the name, the person's links under the picture when one does not fit beside it. The cat moves right, clear of the version chip and of the line over the name (one line down to the owner's narrowest panel, 468 pt); on a page too narrow for it, it stays away. The thanks line puts its detail under the title. Tested from 560 down to 300 pt.

## Public API

```swift
AboutView(content: .standard(), version: .current, theme: AboutTheme)
  .preferredSize, .preferredSize(width:), .theme, .opening (.automatic/.full/.short/.still), .onEvent, .openingStart
AboutTheme(isDark:background:foreground:accent:accent2:)
AboutLinks.open: (URL) -> Void      // the one place that opens a link (NSWorkspace); tests replace it
AboutLinks.copy: (String) -> Void   // the version report to the clipboard; tests replace it
AboutRelease.isPublic               // the one switch
AboutContent, AboutVersion, AboutCredit (all, notice, shownText, section, reflow), AboutLicences
MascotFigureView (NotchKit)         // one creature living on a page: place(at:onDark:), arrive, hello, trick, celebrate, nudge, onGesture
```

In the app (`AppController+About.swift`), since `feat/v2-sw-wire` (2026-12-19): the page is the **settings window's About section** (docs/v2/settingswindow.md), not a surface in the panel. `showAbout()` opens the window on About; the section asks `aboutSection(width:colors:)` for the page at the pane's width, made once and kept, in the window's colours (`SettingsPageColors`: light or dark from macOS, the house background, the theme's accent), and asks again when the window's appearance or the theme changes or the page's update rows come or go (`onLayoutChange` → `SettingsWindowView.pageChanged`). The panel-era `fitAbout()` and `isSettingsOpen` juggling are gone. `ctl preview state` has `aboutSize` and `settingsWindow` (its section). The menus' "About Zembil" and the update notice call it; the settings' old foot row (Hakkında) is gone with the panel's surface, About is the sidebar's last section. Agent runs (`--no-hotkey`) open no browser and leave the clipboard alone; they log what they would have done. ctl: `about`, `about press basket|version|thanks|<link title>`, `about describe`.

## Portrait

Without a picture the card draws a monogram, "HÖ", on a woven disc in the accent. To use a photo, put `developer.png` (or jpg, heic) in `preview/Resources/`; `scripts/bundle.sh` copies it into the app and the card clips it to a circle. Tried with a stand-in picture in a build folder.

## Updates (feat/v2-updater)

Under the version chip, when this copy has an updater (not in agent runs, not in a build without a channel): **Check for Updates…**, the last check ("Checked 3 min. ago", "Not checked yet", "Checking…") and the switch **Download and install automatically**; while an update waits for the quit, "Restart Now" and "Zembil 0.3 installs when you quit". `AboutView.update` (`AboutUpdate`), `onUpdateAction` (`AboutUpdateAction`: `check`, `restart`, `automatic(Bool)`), `refreshUpdateRows()`; `pressForTesting("update" | "automatic")`. Sparkle is thanked under Acknowledgments with its licence (`Licenses/sparkle.txt`, the package's file word for word). Everything else: `docs/v2/updates.md`.

## Licences

The texts are copied into `Sources/AboutKit/Licenses/` from where they came: Ghostty from the xcframework's `Headers/Licenses/ghostty/LICENSE`, libghostty-spm and DisplayLink from their packages, the themes from `Resources/LICENSE-themes`. Tests check that every package in `Package.resolved` is thanked and only those, that the copies equal the package files byte for byte, and that holders read from the files are the expected ones. The themes' file holds two works parted by a line of dashes: iTerm2-Color-Schemes shows the first part, SynthWave ’84 its own line (`AboutCredit.section`); together they are the whole file.

**Open:** the libghostty-spm README says that the libraries and fonts Ghostty itself bundles (its `src/build/SharedDeps.zig`) are not covered by these notices. Their notices are not in the page yet; that list has to be made from Ghostty's build before a public release.

## Pictures without a screen

`ctl about render OUT.png [W [H]]` draws the page in a window that is never shown (a stand-in for the glass). `ctl about film OUT.png [W]` draws the full opening as a strip of 15 frames: the page's layer time is held (`speed` 0) and set to each moment, and every frame is drawn from the presentation layers, so the Core Animation parts of the opening are at their exact times. The creatures' own movements run on a display link, which does not run off-screen: in the strip they appear at their moment, at rest.

## Not tested

- The opening and the parallax on a real screen: the Mac was locked, so the final pictures and the film strip are drawn offscreen. The creatures' arrival movements (the basket coming down on its rope) are in no picture.
- The page inside the real app on screen: an agent copy (`--no-hotkey`) was driven by ctl and its state read; no picture of it.
- The grey halo under the basket in light themes that is left after this round is in the shared art (`ZembilArt`, the `under` strokes around the bowl); the page does not change it.
- VoiceOver with the real speech; the order above is from the accessibility tree.
