---
title: Uninstall
description: Remove Zembil and, if you like, everything it kept.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Quit Zembil

Click the Zembil icon in the menu bar and choose **Quit** at the foot of the panel, or press <kbd>⌘</kbd><kbd>Q</kbd> while that panel is open. You can also right-click or Control-click the icon and choose **Quit Zembil**.

Zembil has no app menu, so <kbd>⌘</kbd><kbd>Q</kbd> in the terminal panel does not quit it.

If commands still run in your tabs, Zembil asks first, because quitting stops them. Choose **Quit Anyway**, or **Cancel** to let them finish.

## Stop it opening at login

If you turned on **Open at login**, turn it off in Settings → **General** before you remove the app. If the app is already gone, open System Settings → General → Login Items & Extensions and remove Zembil there. **Open Login Items…** in Zembil's settings opens the same place.

## Remove the app

Drag Zembil from the Applications folder to the Trash.

If you installed it with Homebrew, run this instead:

```sh
brew uninstall --cask zembil
```

Either way, your settings, the agents dashboard's index, your saved Claude accounts and your tabs, with the text they showed when you last quit, stay on your Mac, so Zembil picks them up again if you install it later. To leave no tabs and no text behind, turn off **Bring back tabs when Zembil opens** in Settings → **General** before you quit for the last time.

## Remove everything Zembil kept

Homebrew can also remove Zembil's data:

```sh
brew uninstall --cask --zap zembil
```

This moves these to the Trash:

| Where | What |
|---|---|
| `~/Library/Application Support/Zembil` | The agents dashboard's index, your saved Claude accounts' names, e-mail addresses, settings and history (no logins), and your tabs with the text they showed when you last quit |
| `~/Library/Preferences/<bundle id>.plist` | Your settings |
| `~/Library/Caches/<bundle id>` and `~/Library/HTTPStorages/<bundle id>` | Downloaded updates and what the update checks keep |
| `~/Library/Logs/Zembil` | A small log of your clicks on Zembil's menu bar icons (at most two files of 64 KB), kept to help with bug reports |

`<bundle id>` is Zembil's identifier. This command shows it (if you already moved Zembil to the Trash, write `~/.Trash/Zembil.app` instead of `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

If you did not use Homebrew, move the same folders and files to the Trash yourself. In Finder, choose **Go → Go to Folder…** and type the path.

`--zap` leaves out **your saved Claude logins**. They are in your login keychain, not in a file. If you want them gone, remove them by hand: see below.

## Remove saved Claude logins

When you use [Claude accounts](/docs/claude-accounts/), Zembil keeps a copy of each saved account's login in your keychain, plus a copy of any login it found that belonged to no saved account, so that it never loses one.

- **While Zembil is still installed:** in Settings → **Claude accounts**, right-click the account's card, choose **Remove Account**, then **Remove**. Its keychain copy goes too.
- **Afterwards:** open Keychain Access (find it with Spotlight), search for `works.halil.zembil.accounts`, and delete the items you find. This also removes the copies of logins that belonged to no saved account.

> [!NOTE]
> Removing Zembil does not sign you out of Claude Code. Claude Code stays signed in with the account it used last.
