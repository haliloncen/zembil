---
title: Claude accounts
description: Keep several Claude accounts, switch between them, and see how much of each limit is left.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil can keep the logins of several Claude accounts and switch Claude Code between them, by hand or by itself before a usage limit. It shows how much of each account's 5-hour and weekly limit is used, in the menu bar, in the notch and in the settings window.

## Turn it on

It is off by default, and while it is off Zembil reads no login, no Claude file and nothing from the network for it.

Open Settings (<kbd>⌘</kbd><kbd>,</kbd>) → **Claude accounts** and turn on **Account switching**. Further down, after the account cards, the **Show in menu bar** switch (on by default) gives the accounts their own item in the menu bar.

Once it is on, the accounts appear in three places:

- **The menu bar item**: click it for the accounts panel.
- **The settings window**: in Settings → **Claude accounts**, right under **Account switching**, a card for each account, with **Save current login** and **Sign in another account** under them. **Show in menu bar** and the **Auto-switch** card come after the cards; scroll down for them. **Show accounts…** in the notch's menu opens this section.
- **The notch**: rest the pointer on the island and the active account is at the foot of its list. Click that line for a menu with every account, **Auto-switch**, **Show accounts…** and **Rules and order…**.

![The Claude accounts section of the settings window: Account switching, a card for each of three accounts with its plan, its 5-hour and weekly usage and In auto-switch, then Save current login, Sign in another account, Change order… and Show in menu bar](/img/docs/en/settings-accounts.webp "Settings → Claude accounts")

## Add accounts

- **Save current login** keeps the account Claude Code is signed in to right now.
- **Sign in another account** opens a new tab that runs Claude Code's sign-in in a separate, temporary folder, so your current login is not touched. Zembil keeps the browser from opening by itself: open the link the tab prints in the browser where the account you want is signed in. When the sign-in ends, Zembil saves the new account and removes the temporary copy.

If Claude Code is signed in to an account you have not saved, the panel says so and offers **Save**.

Only Claude logins can be switched. If Claude Code uses an API key, Zembil tells you and leaves it alone.

## Switch

Click **Switch** on an account's card (in the panel, open the card first), or choose the account in the notch's menu. From then on Claude Code uses that account.

![The accounts panel: the active account at the top with its usage, then four accounts in priority order, the first one open with its details](/img/docs/en/accounts-list.webp "The accounts panel")

A switch, by hand or automatic, happens at once, even while Claude is answering. Claude Code picks up the new account within about 30 seconds and goes on; you do not need to restart it.

What a switch does, step by step:

1. Zembil first checks that the chosen account can still sign in, by renewing its login with Anthropic. If Anthropic refuses it, nothing changes and the account shows **Sign in again**.
2. It takes the same locks Claude Code uses for its login, so the two never write at the same time.
3. It saves the current login into that account's copy in your keychain. A login that belongs to no saved account is kept too, never lost.
4. It puts the chosen account's login where Claude Code keeps it, and changes only the account entry in `~/.claude.json`. Every other byte of that file stays as it was.
5. It reads both back. If anything fails, it puts the old login back.

Zembil never renews the active account's login; Claude Code does that itself, and two programs renewing the same login would cancel each other out.

After a switch, the notch says **Switched to …** for a few seconds. Click it to open Settings → **Claude accounts**.

> [!NOTE]
> If claude-swap is running, Zembil does not switch at all and says **claude-swap is managing accounts**. Quit claude-swap to let Zembil switch.

## Switch on its own

Turn on **Auto-switch** in the panel, on the **Auto-switch** card in Settings → **Claude accounts**, or in the notch's menu (it is off by default). When the active account reaches its line, Zembil switches to the next account that:

- has **Use in auto-switch** on (**In auto-switch** on the cards in the settings window; every account starts with it on),
- is signed in, with a login that has not ended,
- has a fresh reading, and
- has clearly more room left than the active account.

The rules are in the settings window: Settings → **Claude accounts**, on the **Auto-switch** card. **Rules ›** in the accounts panel opens them there. **Rules and order…** in the notch's menu and **Change order…** under the cards in the settings window (with two accounts or more) open the accounts panel, where you also set the order.

| Rule | Default | What it does |
|---|---|---|
| **5-hour line** | 90% | Leaves an account when its 5-hour usage reaches this (50 to 99%). |
| **Weekly line** | 95% | Leaves an account when its weekly usage reaches this (50 to 99%). |
| **Next account** | **By priority** | **By priority** uses the highest account in the list that has room. **Most room** uses the account with the most room left. |
| **Go back to priority** | On | When a higher account resets and has room again, goes back to it. |

Under **More**:

| Rule | Default | What it does |
|---|---|---|
| **Minimum gain** | 10 points | The next account needs at least this many points more room (0 to 30). |
| **Pause between switches** | 5 min | At least this long between two automatic switches, unless an account is at its limit (none to 30 minutes). |
| **Readings count for** | 20 min | An older reading counts as unknown until the account is read again (5 to 60 minutes). |

The panel also tells you what would happen next, for example "Would move to Personal at 95% of the week". The **Auto-switch** card in the settings says the same.

A few things worth knowing:

- **Priority is the order of the list.** Drag an account card up or down in the panel to change it.
- **A line counts only for the limits an account has.** Some accounts have no 5-hour limit or no weekly limit; they show **No 5-hour limit** or **No weekly limit** instead of a bar.
- **Going back follows only an automatic switch, and only with By priority.** After you switch by hand, or sign in to another account in Claude Code yourself, Zembil leaves you there.
- **When every account is at its limit**, Zembil stays where it is and says so in the notch, with how long until the first account has room again.

### When an account cannot be used

Before it switches, Zembil checks the account's login with Anthropic, so auto-switch never moves Claude Code to a login that no longer works.

- **The account's login has run out:** Zembil goes straight on to the next account that fits and tells you: "Switched to Personal · Work has to sign in again".
- **The check fails for another reason**, such as no connection or a busy server: Zembil tries the same account once more after two seconds, then goes on to the next one. It comes back to that account later: after 30 seconds at first, then after longer waits, 10 minutes at most.
- **The login of the account in use ends or stops working:** Zembil leaves that account too, without waiting for it to reach its line. When every other account is over its line, it takes the one with the most room left that is not at its limit yet. If you sign out yourself with `/logout`, Zembil changes nothing.
- **No other account can be used:** Zembil stays where it is and says **No other account could be used**.

## How long a login lasts

A Claude login ends about 30 days after you sign in. Using Claude Code does not make it last longer; only signing in again does ([Anthropic explains it here](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

So every account's card, in the settings window and in the accounts panel, says how long its login still lasts, for example **Login: 24 days left**. Rest the pointer on this line to see the date. Claude may end the login a few days sooner than that. If a login does not say when it ends, the card says **Login end not known**; the date shows after the next sign-in.

- **In the last 3 days** the line becomes a warning with a **Renew sign-in…** button. (In the panel's list, open the card to see the button.) It opens a new tab with the sign-in for that account, just like **Sign in another account**. The notch tells you too, once: **Login: 3 days left**, with the account's name. It says nothing about an account that is not in use and has **Use in auto-switch** off.
- **You can also sign in earlier.** Right-click the account's card in the settings window and choose **Renew sign-in…**. If it is the account in use, Zembil hands the new login to Claude Code at once.
- **When a login has ended**, the card says **Login ended** and shows **Sign in again**. You cannot switch to that account until you sign in.

When the login of the account in use ends, **Auto-switch** moves to an account whose login still lasts. If no account can take over, the notch says **Login ended; no other account can take over**. If **Auto-switch** is off, it says **Login ended; it has to sign in again**.

## History

The accounts panel keeps a history of what happened to your accounts, so after a night of agents at work you can see what auto-switch did. Click the clock at the end of the **Rules ›** line in the accounts panel; **Back** or <kbd>Esc</kbd> takes you back to the accounts. With no account saved, the clock is at the top of the panel.

**History** lists, newest first, under **Today**, **Yesterday** and earlier dates:

- every switch, **Manual** or **Automatic**, with why it happened (for example “5-hour limit at 95%”) and the accounts' 5-hour and weekly usage at that moment,
- switches that failed, and why,
- logins changed outside Zembil, such as `/login` in a terminal (**Changed outside Zembil**),
- accounts added or removed, logins refused, and the times every account was at its limit.

![The History page of the accounts panel: switches by hand and automatic under Today, Yesterday and an earlier day, each with its time, the two accounts, why it happened and the usage at that moment; at the foot, Kept for 30 days, up to 1000 entries and Clear…](/img/docs/en/accounts-history.webp "History")

Entries are kept for 30 days, up to 1000; the oldest go first. The first 100 show, and **Show older** adds 100 more. **Clear…** at the foot of the page asks on the page itself, then deletes the whole history.

## The menu bar item

The accounts' item shows a person inside a ring; the lit part of the ring is the active account's usage. Under **Menu bar shows** in the panel you choose what comes beside it:

| Choice | What the item shows |
|---|---|
| **Auto** (default) | What the account has: both figures stacked, or the one limit it has |
| **5 h** | The 5-hour figure |
| **Week** | The weekly figure |
| **5 h + week** | Both figures, stacked |
| **Bars** | A tiny bar for each limit |
| **Icon** | The icon alone |

**Show account name** puts the active account's name before the figures; an account you never renamed shows its initials there. The item turns amber when the active account reaches its line, and red at 100% or when its login has ended. In the panel, usage turns amber within 15 points of the line and coral at the line.

![The accounts item in the menu bar in each of its looks](/img/docs/en/accounts-menubar.webp "The menu bar item")

To hide the item, turn off **Show in menu bar** in Settings → **Claude accounts**. Everything stays reachable from the notch and the settings window. **Menu bar shows** and **Show account name** are in that section too.

## Names

At first an account is named after its e-mail address, the part before the @. To give one a name you recognise, right-click its card in the panel or in the settings window and choose **Rename** (or click the pencil beside the e-mail in an open card in the panel), or double-click its name on a card in the settings window. Type the name and press <kbd>↩</kbd>. An empty name goes back to the default.

To remove an account, right-click its card in Settings → **Claude accounts** and choose **Remove Account**, then **Remove**. Its copy in your keychain goes with it.

## How often Zembil reads the limits

**Read interval** in the panel sets how often the active account's usage is read: 3 (the default), 5, 10 or 15 minutes. Anthropic answers only about 30 usage requests per account an hour, so Zembil never reads more often than every 3 minutes. **Refresh** reads again, but no sooner than the same interval. Accounts you are not using are read less often, unless auto-switch needs a fresh reading of them.

If Anthropic answers "too many requests", Zembil waits longer by itself before it asks again. An account whose login has run out shows **Sign in again** and is not read until you do.

## Where the data is

- **Logins**: Zembil keeps its copies in your login keychain, one item of its own per saved account, and never in a file of its own.
- **Everything else** (names, e-mails, plans, the last readings, when each login ends, the order and the rules' state) is in `~/Library/Application Support/Zembil/accounts.json`, readable only by you. It holds no token or password.
- **History** is in `~/Library/Application Support/Zembil/accounts-history.json`, readable only by you: account names, times, percentages and reasons. It holds no token or password.
- **Settings files** you export carry the on/off switch and the rules, never the accounts.
- **Network**: Zembil asks Anthropic for each saved account's usage and plan, and renews a saved account's login when it reads or switches to it. Nothing else.

More in [Privacy](/docs/privacy/).
