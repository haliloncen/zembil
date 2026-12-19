---
title: Updates
description: How Zembil checks for updates, installs them, and how to check by hand.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Automatic updates

Zembil looks for a new version once a day. When there is one, it downloads it in the background and installs it the next time you quit Zembil. You do not have to do anything, and Zembil does not ask you whether it may check.

Every update is signed. Zembil checks the signature before it unpacks anything, and refuses an update that does not match. The list of versions comes from `zembil.halil.works`, the update itself from the project's GitHub releases.

## When an update is ready

When an update has downloaded, the notch says so for a minute: **Zembil 1.0.1 is ready** and "It installs when you quit.", with two buttons: While sounds are on, the notice plays a sound of its own, Submarine (see [Sounds](/docs/sounds/)).

- **Restart Now** quits Zembil, installs the update and opens Zembil again.
- **Release Notes** opens the release's page on GitHub, so you can see what changed.

Click the notice itself to open About Zembil. If the panel is down at that moment, the notice waits until you put it away. It opens in the **About** section of the settings window.

You do not have to restart now. Until you quit, the update waits in three places:

- In the Zembil menu bar panel, as a row with **Restart Now**.
- In the classic menu, which opens when you right-click or Control-click the menu bar icon, as **Restart to Install Zembil 1.0.1**.
- In About Zembil, with **Restart Now** and "Zembil 1.0.1 installs when you quit".

![The Zembil menu bar panel with the row Zembil 1.0.1 is ready and its Restart Now button](/img/docs/en/menu-update.webp "An update waits in the menu bar panel.")

If commands still run in your tabs when you choose **Restart Now**, Zembil asks first: "2 commands are still running. Restarting to install the update stops them." Choose **Restart Anyway**, or **Cancel** to let them finish.

The first time the new version starts, the notch says **Zembil updated**, with the new version number.

## Check by hand

Choose **Check for Updates…**. It is in three places:

- the foot of the Zembil menu bar panel;
- the classic menu of the menu bar icon;
- About Zembil, under the version number.

A manual check uses the standard update window that many Mac apps share: it tells you that Zembil is up to date, or shows the new version and its notes and offers to install it. While an update already waits for you to quit, the menu bar panel leaves the item out: the row with **Restart Now** takes its place.

About Zembil also tells you when Zembil last checked ("Checked 3 min. ago") or that it is checking now. Open About from the foot of the menu bar panel, from **About Zembil** in the classic menu, or from **About** in the sidebar of the settings window.

![About Zembil: the version, Check for Updates… with the time of the last check, and the switch Download and install automatically](/img/docs/en/about-updates.webp "About Zembil")

## Install updates yourself

Turn off **Download and install automatically** in About Zembil if you would rather choose when to install. Zembil still looks once a day, but it downloads nothing by itself. When it finds a version, the notch says **Zembil 1.0.1 is available** and "Install it when you like.":

- **View Update** opens the update window with the release notes and the install button.
- **Later** puts the notice away. The Zembil menu bar panel keeps a row **Zembil 1.0.1 is available** with **View Update**, and the classic menu an item of the same name, for when you are ready.

This switch belongs to the update system, not to Zembil's settings, so the file that **Export** at the foot of the settings sidebar saves does not carry it.

## Homebrew

If you installed Zembil with Homebrew, it still updates itself as described here. That is why `brew upgrade` leaves it alone; `brew upgrade --greedy` updates it through Homebrew too. Both ways install the same signed app.
