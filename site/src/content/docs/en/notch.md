---
title: The notch and the mascots
description: What the island in the notch tells you, and the mascots that live there.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## The island

Zembil turns the notch of your Mac into a small status display, the **island**. While the panel is hidden, it shows what your tabs are doing:

- **Running**: a ring turns beside the notch. When the program reports its progress, the ring fills up instead and the island shows the percentage.
- **Waiting**: an orange question mark. An agent such as Claude Code needs your approval, or waits for your answer.
- **Done**: a green check when a command or an agent finishes.
- **Failed**: a red cross when it ends with an error.

When a command finishes, fails or asks something, a small card opens under the notch for a few seconds and says what happened. Then it shrinks back to the mark until you have seen the result.

![The island in its forms: a small working mark, a card asking for approval, a card for passed tests, the list of three running tabs, and the same states in the menu bar capsule](/img/docs/en/island-tools.webp "The island, its cards and its list")

While the panel is down, the island shows nothing: the tabs in the panel show the same news.

## Click and hover

- **Click the island** and the panel comes down; click it again while the panel is down and the panel goes up, just like the global key. When the island shows news, the click opens the panel on that tab.
- **Click a card** or the **Open Tab** button on it to go straight to that tab and pane.
- **Rest the pointer on the island** to see the list of everything that runs, with how long each has been running or how far along it is. Click a line to go to its tab.

When [Claude accounts](/docs/claude-accounts/) are on, a line at the foot of the list shows the active account and its usage. Click it for the accounts menu.

> [!NOTE]
> The island never answers an agent's question for you. The card for a waiting agent only takes you to its tab, where you answer yourself.

## Without a notch

On a display without a notch, Zembil puts a small glass **capsule** in the middle of the menu bar instead. It shows the mascot, what runs (for example "Claude Code" or the command), the agent's topic or the folder when there is room, and how long it has been running or its percentage. Cards and the list grow out of it just as they do from the notch.

![A capsule in the menu bar: the bat, pnpm test running in the web folder for 42 minutes, and the turning ring](/img/docs/capsules.webp "The capsule on a display without a notch")

The capsule stays near the middle so it does not cover the menus of the app in front. On a narrower display it keeps to its compact form: the mascot and the mark. When there is nothing to report it closes; on a Mac without any notch a small capsule stays as the mascot's home. If you would rather not have it, turn off **Show in the menu bar without a notch** in Settings → **Notch**.

While an app in full screen hides the menu bar, running work shows nothing there; questions and results still come as a card of their own.

With several displays, the mascot lives on the one with the notch. The capsules on the others get a quieter copy of it while they have something to report.

## The mascots

A small creature lives beside the notch, also when nothing happens. Pick one in Settings → **Notch** → **Mascot**:

- **Bat**: the mascot of the app icon, and the default. It hangs from the edge of the notch, wrapped in its wings.
- **Tekir**: a grey tabby that lies in the notch, paws and tail over the edge.
- **Alev**: a small living flame that burns higher the more there is to do.
- **Zembil**: the woven basket the app is named after, let down on a rope, eyes peeking over its rim.
- **None**: no mascot. The island still shows its marks and cards.

![Bat (below and beside the notch), Tekir, Alev and Zembil in each mood: idle, drowsy, asleep, busy, waiting, done and failed](/img/docs/mascot-cast.webp "Bat, Tekir, Alev and Zembil")

Each one shows the island's news in its own way, but the signs are shared, so you can read a mood whoever is there:

| Mood | Sign | Bat | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Idle | calm, small | wrapped, eyes half closed | paws over the edge | a low flame | pulled up |
| Busy | something to work with | echo rings | a ball of wool | three tall tongues | bread and leek in the basket |
| Waiting | **one** limb up, looks at you | one wing open | one paw up | one tongue up | let down with a card |
| Done | **both** up, laughing | both wings | both paws | both tongues | laughing, a star |
| Failed | out of shape | hangs by one foot | flat, ears down | blown out, smoke | tipped over |
| Asleep | eyes closed | wrapped in its cloak | head down | an ember | lids shut |

After a few minutes without anything happening the mascot dozes off, and then sleeps. Its eyes follow the pointer when it comes close, and a pointer that stays near for a moment wakes it up. A click makes it hop, and then opens the panel like a click on the island.

The mascot stays still while your displays sleep, the screen is locked, or an app in full screen hides the menu bar.

### Below or beside the notch

The bat can hang **Below** the notch or sit **Beside** it, in the space to the left of the camera. The others always sit beside it. A hanging bat goes up when the pointer comes near or the panel opens, and comes back down when the way is clear. When a window's close, minimise and zoom buttons lie under it, it hangs a little to the side, or stays up if there is no room.

## Play with a mascot

Right-click (or Control-click) the mascot for its small menu. For the hanging bat, right-click the notch it hangs from.

- **Take a Stroll**: it goes for a short walk along the menu bar and comes back.
- **Play**: it starts a game with your pointer right away.

![The mascot's menu with Take a Stroll and Play](/img/docs/en/mascot-menu.webp "Right-click a mascot.")

A line appears only when it can work at that moment. For example, the bat does not stroll or play while the panel is down, because it hangs where the panel comes down. With Reduce Motion on, the menu does not open. It closes by itself after a few seconds if you do not choose anything.

The mascot also does these things on its own:

- **Strolls**: with **Playful** motion every 4 to 10 minutes, with **Normal** now and then (every 20 to 40 minutes), with **Calm** never by itself. Never in Low Power Mode or with Reduce Motion, and not while you are presenting.
- **Games**: if you keep the pointer around the mascot, it first looks, then gets bothered, hides, and in the end plays with the pointer. When it has had enough, it leaves the pointer alone for a minute or two.

None of this touches your real pointer: Zembil never moves, hides or slows it. A stroll ends at once when the island has news, a menu opens or the panel comes down, and one it took on its own also ends when your pointer heads for the menu bar.

## Notch settings

Settings → **Notch**:

![The Notch section of the settings](/img/docs/en/settings-notch.webp "Settings → Notch")

- **The preview** at the top shows the notch as it looks with your choices. Pick **Idle**, **Running**, **Waiting**, **Done** or **Failed** under it to see each state.
- **Mascot**: Bat, Tekir, Alev, Zembil or None.
- **Place**: **Below** or **Beside** (the bat only).
- **Motion**: **Calm**, **Normal** (the default) or **Playful**. How often the mascot moves and strolls. Not shown with **None**.
- **Show status while the panel is hidden** (on): the island's marks, cards and list. Turn it off and the island keeps only the mascot.
- **Show details on hover** (on): resting the pointer on the island opens its cards and the list.
- **Show in the menu bar without a notch** (on): the capsule on displays without a notch.
- **Minimum time** (10 sec, from 0 to 60): work shorter than this never shows on the island. Questions always do. At 0 everything shows at once.
- **Stays open** (5 sec, from 0 to 15): how long a card stays open by itself. At **Off** cards never open by themselves; hover or click to see them.

The **Sounds** button at the bottom right of the preview opens the sounds the island can play: [Sounds](/docs/sounds/).
