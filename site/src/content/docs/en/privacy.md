---
title: Privacy
description: What Zembil reads, what it keeps, and what leaves your Mac.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
Site: src/components/sections/Privacy.astro.
-->

Zembil is a terminal, so it sees what you type and what your commands print. That stays on your Mac. This page lists everything Zembil reads, keeps and sends.

## No tracking

Zembil has no analytics, no telemetry, no crash uploads, no ads and no sign-up. It does not count how you use it, and it does not send what happens in your terminal anywhere.

## No special permissions

Zembil does not ask for Accessibility, Input Monitoring or Screen Recording access. The [global key](/docs/global-key/) works without them.

Commands you run in Zembil run as part of Zembil. So when a command wants your Desktop, Documents or Downloads folder, a network or removable disk, your local network, the camera, the microphone or another app, macOS asks in Zembil's name, for example "A command you ran in the terminal wants to access your Desktop folder." What you allow there applies to the commands you run in Zembil.

## What goes over the network

Only three things, and the last two only if you ask for them.

**Updates.** Once a day Zembil asks `zembil.halil.works` whether there is a newer version. The request tells the server which version of Zembil you have; the optional system profile that the updater (Sparkle) can send is off. A new version is downloaded from Zembil's releases on GitHub, and Zembil checks its signature before it unpacks it. You can choose to install updates yourself: see [Updates](/docs/updates/).

**Claude accounts**, only while you have turned them on in Settings → **Claude accounts**. Zembil then asks Anthropic, with each saved account's own login:

- `api.anthropic.com` for each account's usage limits and its plan,
- `platform.claude.com` to renew the login of a saved account that is not in use, when its usage is read or before Zembil switches to it.

Zembil never renews the login Claude Code is using; Claude Code does that itself. With Claude accounts off, Zembil reads no login and sends nothing to Anthropic. See [Claude accounts](/docs/claude-accounts/).

**Web pages and Markdown files in the preview card**, only after you click **Load**. An HTML or Markdown file you open in the [preview card](/docs/preview-card/) cannot reach the internet by itself. When it refers to the internet, the card says so, and **Load** lets this one page fetch what it asks for until you close the card; a Markdown file fetches only its pictures.

Everything else you see in Zembil, such as the notch, the dashboard and the rest of the preview card, is made on your Mac.

## What Zembil reads on your Mac

- **What runs in the terminal**, to show it and to know what a tab is doing: the text, the command that runs, its folder and when it ends. Zembil starts zsh with a small integration of its own that reports these; your own zsh files are read as usual and not changed. None of it is logged. It is written to disk only to bring your tabs back the next time: see “Your tabs and what they showed” below.
- **The agents' session files**, for the [agents dashboard](/docs/agents-dashboard/), and only while the dashboard is on screen: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) and Cursor Agent (`~/.cursor/chats`). Zembil takes only numbers out of them: tokens, times, model names, session ids and project folders. It skips the text of your conversations: it is never decoded, stored or shown.
- **The list of running processes**, to show which agent sessions run now and what a tab's commands use (CPU, memory).
- **Files and folders that appear in the terminal**, when you point at them: whether they exist and what kind they are, and for the <kbd>⌘</kbd><kbd>Y</kbd> list when they last changed and at most their first 8 KB, to tell text from other files. The rest of a file is read only when you open it in the [preview card](/docs/preview-card/), and with a web page or a Markdown file also what it uses: files in the page's folder, or the pictures the text names. See [Smart paths and links](/docs/smart-paths/).
- **With Claude accounts on**: Claude Code's login in your keychain (or in `~/.claude/.credentials.json`, if Claude Code keeps it there) and the account it is signed in with in `~/.claude.json`, to save accounts and, at a switch or a new sign-in, to change them.

## Your clipboard

What you copy yourself, by selecting text or with <kbd>⌘</kbd><kbd>C</kbd>, goes to the clipboard at once. A program in the terminal can only ask, also one on another computer over ssh, as vim, tmux and Claude Code do: Zembil shows you the text with the question **Copy this text?**, and nothing is copied until you click **Copy**. No program can read your clipboard through Zembil.

## What Zembil keeps

| What | Where |
|---|---|
| Your settings | `~/Library/Preferences/works.halil.zembil.plist` |
| With **Bring back tabs when Zembil opens** on (it is on at first): your tabs and, from when Zembil quits until it opens again, the text they showed. More below | `~/Library/Application Support/Zembil/Session` |
| The dashboard's index: how far each agent file was read and its numbers, never text | `~/Library/Application Support/Zembil/agents-index.plist` |
| With Claude accounts on: names, e-mail addresses, Anthropic's ids of the account and its organization, the organization's name, plans, usage readings, when each login ends and the accounts' order. After a new sign-in also a short one-way mark of the login Claude Code had before; no login can be made from it. Never a login | `~/Library/Application Support/Zembil/accounts.json` |
| With Claude accounts on: the accounts' history (switches with their times, reasons and percentages), never a login | `~/Library/Application Support/Zembil/accounts-history.json` |
| With Claude accounts on: the logins of your saved accounts, and copies of logins Zembil found that belonged to no saved account | Your login keychain, one item per login under `works.halil.zembil.accounts` |
| Clicks on the menu bar icons, to find menu bar problems: times, places on the screen and what Zembil decided, never a tab title, path, account or typed text | `~/Library/Logs/Zembil/menubar.log`, at most 64 KB and one older file |
| A copy of a picture you drag into the terminal from another app, such as a browser, so that the program in the terminal can open it | `ghostty-paste` in your temporary folder; copies older than a day go the next time you drag one in |
| Downloaded updates until they are installed | `~/Library/Caches/works.halil.zembil` |
| An empty file that keeps a second copy of Zembil from starting | `~/Library/Application Support/Zembil/running.lock` |

macOS may also keep a small web cache for the update check in `~/Library/HTTPStorages/works.halil.zembil`. Zembil writes a few lines about itself to the macOS system log, such as when it starts and which global key it took, never what happens in a shell.

### Your tabs and what they showed

**Bring back tabs when Zembil opens** in Settings → **General** is on at first. While it is on, Zembil keeps in `~/Library/Application Support/Zembil/Session`:

- **Your tabs**: their order and splits, the folder of each pane, the names you gave the tabs, and in which panes Claude Code was running. Zembil writes this a moment after it changes and when it quits.
- **What your panes showed**: when Zembil quits, the text of each pane, with its colours and what you could scroll back to. That is at most the last 10,000 lines (4 MB) of a pane and 32 MB in all. The screen of a full-screen program, such as vim, is left out.

This text can hold anything your commands printed, also a password or a key. The files are not encrypted, but only your user account can read them, and the folder stays out of Time Machine backups.

The next time Zembil opens, it shows the text again and deletes these files. The list of tabs stays as long as the switch is on.

To keep none of this, turn the switch off: Zembil deletes the tabs and the text at once. The question Zembil asks when you quit while commands are running has the same switch.

To remove everything Zembil keeps, see [Uninstall](/docs/uninstall/).

## This website

This site has no cookies, no trackers and no web fonts, and it loads nothing from other servers. Where the site shows a video, YouTube's player loads from `youtube-nocookie.com` only when you press Play.
