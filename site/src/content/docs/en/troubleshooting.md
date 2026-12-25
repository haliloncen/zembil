---
title: Troubleshooting and FAQ
description: Answers when something does not work as you expect.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 does nothing

- **The top row of your keyboard controls brightness and sound.** On many Macs it does. Press <kbd>fn</kbd><kbd>F1</kbd>, or turn on **Use F1, F2, etc. keys as standard function keys** in System Settings → Keyboard → Keyboard Shortcuts… → Function Keys. When your Mac needs <kbd>fn</kbd>, Settings → **Shortcuts** says so under the key: "On this Mac, press it with fn".
- **Zembil uses F2.** If another app already had F1 when you first opened Zembil, Zembil took F2 instead and said so: "Zembil uses F2". Press <kbd>F2</kbd>, or choose another key in Settings → **Shortcuts**.
- **Another app uses F1 too.** Zembil then says "F1 is in use by another app" in the notch, in its menu bar panel and in Settings → **Shortcuts**. F1 may open both apps at once. Click **Use F2** (offered unless F2 is taken too), or **Change Shortcut…** to press a key of your own.
- **The system refused the key.** Zembil says "F1 couldn’t be registered" with an error number. Choose another key in Settings → **Shortcuts**.
- **Zembil is not running.** Look for its item in the menu bar. If it is not there, open Zembil from your Applications folder.

Some apps catch keys in ways that no other app can see. If F1 still does nothing, choose another key. More in [The global key](/docs/global-key/).

## The panel comes down on the wrong display

The panel comes down on the display the pointer is on. Hide it, move the pointer to the display you want, and press <kbd>F1</kbd> again.

## The panel does not go away when I click elsewhere

That is on purpose: the panel stays down until you hide it, so you can watch a command while you work in another app. Press <kbd>F1</kbd> again, or click **Hide Zembil** in the menu bar panel. If you would rather have it step aside by itself, see [Show and hide](/docs/panel/#show-and-hide).

The panel also goes away when you close its last tab. A fresh tab is waiting the next time it comes down.

## The text is hard to read over my desktop

Open Settings → **Panel**. Raise **Opacity**, or set **Background** to **Opaque**. **Text contrast** under them shows how readable the text is; below 7:1 it gets a warning sign. See [The panel](/docs/panel/).

## The notch shows nothing

- **The panel is down.** The island shows what your tabs are doing while the panel is hidden. While the panel is down, the tabs show it instead.
- **The status is turned off.** Turn on **Show status while the panel is hidden** in Settings → **Notch**.
- **The command was short.** Commands shorter than **Minimum time** (10 seconds at first) never reach the notch. Lower it in Settings → **Notch**, down to 0.
- **Cards are turned off.** With **Stays open** at **Off**, no card opens by itself: the result shows in a few words beside the notch for a moment. Point at the island to see more.
- **Your display has no notch.** Zembil shows a small capsule in the menu bar instead, while **Show in the menu bar without a notch** is on.

More in [The notch and the mascots](/docs/notch/).

## An agent is not recognised

Zembil knows the agents listed in [Claude Code and other agents](/docs/ai-agents/). It recognises them from the command you typed, the program that runs in the tab, and the window title the agent sets. Some things hide an agent:

- **A script of yours starts it.** Zembil sees the script, not the agent. It can still tell from the window title the agent sets, and Claude Code from its own reports.
- **It runs inside tmux or screen, or on another computer over ssh.** Zembil sees tmux, screen or ssh in the tab, so the agent may not be recognised.
- **It is not on the list.** Zembil still shows when its command starts, how long it runs and how it ends.

If the tab shows the agent but never turns to **waiting**: some agents ask only by ringing the terminal bell or inside their own screen, and Zembil cannot read those questions.

## The dashboard numbers look wrong

The token total in Zembil's [agents dashboard](/docs/agents-dashboard/) is usually different from the Stats in Claude Code's `/usage`. Both are right about different things:

- **Claude Code counts an answer more than once.** Its files hold one line for each part of an answer (some text, a tool call), and each line repeats the answer's numbers. Its Stats add up every line: in our measurements about 2.3 times the real answers. Zembil counts each answer once.
- **Claude Code leaves out workflow agents.** Zembil counts the agents that workflows start, too.
- **Claude Code deletes old transcripts, after 30 days unless you changed that, but its Stats keep their totals.** Zembil counts what it finds in the files on your Mac. It keeps the numbers of files that Claude Code deletes later, but days deleted before Zembil first read them are not in its **All time**.

Two more things to know:

- The cost is an estimate at the API's list prices. Subscriptions are not taken into account.
- Cursor keeps no token counts on disk, so Zembil shows only its sessions and active time.

## Zembil does not open at login

- Check that **Open at login** is on in Settings → **General**.
- If it says **Waiting for your approval in System Settings.**, click **Open Login Items…** and allow Zembil there.
- At login Zembil starts quietly: no panel comes down, only its item appears in the menu bar. Press <kbd>F1</kbd> to bring the panel down.
- macOS opens the copy of Zembil in which you turned the switch on. If you use another copy now, turn the switch off and on again in it.

More in [Settings](/docs/settings/).

## The update does not install

Zembil looks for a new version once a day, downloads it in the background, and installs it when you quit Zembil. So the update waits until you quit:

- The notch says "Zembil 1.0.1 is ready" (with the new version's number). Click **Restart Now** to install it now. If commands are running, Zembil asks first, because restarting stops them.
- While the panel is down, the island is hidden; the notice comes when you hide the panel. Zembil's menu bar panel shows the update too, with **Restart Now**.
- If **Download and install automatically** is off (in **About**), the notch says "Zembil 1.0.1 is available" with **View Update** and **Later**.

To check by hand, click **Check for Updates…** in Zembil's menu bar panel or in **About**.

If you installed Zembil with Homebrew, it still updates itself. `brew upgrade` leaves it alone. More in [Updates](/docs/updates/).

## Is Zembil free?

Yes. Zembil is open source under the Apache 2.0 licence. The name Zembil, the icon and the mascots are not covered by the licence.

## Why is it not in the Mac App Store?

A terminal has to start your real shell, and the App Store's sandbox does not allow that. Zembil comes from GitHub instead, signed with a Developer ID and notarised by Apple, so it opens like any other Mac app.
