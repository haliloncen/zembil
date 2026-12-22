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
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift.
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
- `platform.claude.com` to renew the login of a saved account that is not in use, when its usage is read or you switch to it.

Zembil never renews the login Claude Code is using; Claude Code does that itself. With Claude accounts off, Zembil reads no login and sends nothing to Anthropic. See [Claude accounts](/docs/claude-accounts/).

**Web pages in the preview card**, only after you click **Load**. An HTML file you open in the [preview card](/docs/preview-card/) cannot reach the internet by itself. When it refers to the internet, the card says so, and **Load** lets this one page fetch what it asks for until you close the card.

Everything else you see in Zembil, such as the notch, the dashboard and the rest of the preview card, is made on your Mac.

## What Zembil reads on your Mac

- **What runs in the terminal**, to show it and to know what a tab is doing: the text, the command that runs, its folder and when it ends. Zembil starts zsh with a small integration of its own that reports these; your own zsh files are read as usual and not changed. None of it is written to disk or logged.
- **The agents' session files**, for the [agents dashboard](/docs/agents-dashboard/), and only while the dashboard is on screen: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) and Cursor Agent (`~/.cursor/chats`). Zembil takes only numbers out of them: tokens, times, model names, session ids and project folders. It skips the text of your conversations: it is never decoded, stored or shown.
- **The list of running processes**, to show which agent sessions run now and what a tab's commands use (CPU, memory).
- **Files and folders that appear in the terminal**, when you point at them: whether they exist and what kind they are, and for the <kbd>⌘</kbd><kbd>Y</kbd> list when they last changed. A file's contents are read only when you open it in the [preview card](/docs/preview-card/). See [Smart paths and links](/docs/smart-paths/).
- **With Claude accounts on**: Claude Code's login in your keychain (or in `~/.claude/.credentials.json`, if Claude Code keeps it there) and the account it is signed in with in `~/.claude.json`, to save accounts and, when you switch, to change them.

## What Zembil keeps

| What | Where |
|---|---|
| Your settings | `~/Library/Preferences/works.halil.zembil.plist` |
| The dashboard's index: how far each agent file was read and its numbers, never text | `~/Library/Application Support/Zembil/agents-index.plist` |
| With Claude accounts on: names, e-mail addresses, plans, usage readings and the accounts' order, never a login | `~/Library/Application Support/Zembil/accounts.json` |
| With Claude accounts on: the accounts' history (switches with their times, reasons and percentages), never a login | `~/Library/Application Support/Zembil/accounts-history.json` |
| With Claude accounts on: the logins of your saved accounts | Your login keychain, one item per account under `works.halil.zembil.accounts` |
| Clicks on the menu bar icons, to find menu bar problems: times, places on the screen and what Zembil decided, never a tab title, path, account or typed text | `~/Library/Logs/Zembil/menubar.log`, at most 64 KB and one older file |
| Downloaded updates until they are installed | `~/Library/Caches/works.halil.zembil` |
| An empty file that keeps a second copy of Zembil from starting | `~/Library/Application Support/Zembil/running.lock` |

macOS may also keep a small web cache for the update check in `~/Library/HTTPStorages/works.halil.zembil`. Zembil writes a few lines about itself to the macOS system log, such as when it starts and which global key it took, never what happens in a shell.

To remove all of it, see [Uninstall](/docs/uninstall/).

## This website

This site has no cookies, no trackers and no web fonts, and it loads nothing from other servers. Where the site shows a video, YouTube's player loads from `youtube-nocookie.com` only when you press Play.
