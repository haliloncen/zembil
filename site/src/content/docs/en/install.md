---
title: Install Zembil
description: Get Zembil from GitHub or with Homebrew, and open it for the first time.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## What you need

A Mac with Apple silicon and macOS 26 or later. Zembil is free and open source.

## Download the disk image

1. Download `Zembil-<version>.dmg` from [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Open it and drag Zembil onto the Applications folder in its window.
3. Eject the disk image.

Zembil is signed with a Developer ID and notarized by Apple, so it opens like any other Mac app. The first time you open it, macOS may ask whether you want to open an app downloaded from the internet: choose **Open**.

## Install with Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew downloads the same disk image from GitHub and puts Zembil in Applications.

> [!NOTE]
> Zembil updates itself, so `brew upgrade` leaves it alone unless you add `--greedy`. See [Updates](/docs/updates/).

## Open Zembil

Open Zembil from Applications or with Spotlight. The first time, the panel comes down from the top of the screen and a short tour starts: [First launch and the tour](/docs/first-launch/).

From then on, press <kbd>F1</kbd> to show and hide the panel. If the top row of your keyboard controls brightness and volume, press <kbd>fn</kbd><kbd>F1</kbd>, or choose another key: [The global key](/docs/global-key/).

Only one copy of Zembil runs at a time. Opening it again while it runs brings the panel down.

## Where Zembil lives

Zembil has no Dock icon and no window in the app switcher. It lives in the menu bar, where a click on the bat opens the Zembil menu bar panel, and in the notch, which shows what your tabs are doing. See [The menu bar](/docs/menu-bar/) and [The notch and the mascots](/docs/notch/).

## Permissions

Zembil asks for no special permission. The global key works without Accessibility or Input Monitoring access, and keeps working while a password field has the keyboard.

When a command you run in Zembil wants your Desktop, Documents or Downloads folder, a removable or network disk, your local network, the microphone, the camera, or to control another app, macOS asks you, naming Zembil, because the command runs inside it. The question says "A command you ran in the terminal wants to access…". As in any terminal, your answer holds for every command you run in Zembil.

## Start at login

Zembil does not start by itself when you log in until you turn on **Open at login** in Settings → **General**. See [Settings](/docs/settings/).
