---
title: Claude Code and other agents
description: How Zembil sees Claude Code and other coding agents, and tells you when they need you.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Run Claude Code, Codex or another coding agent in a Zembil tab, hide the panel, and get on with something else. The tab, the notch and the menu bar tell you when the agent is working, when it is done, and when it needs you.

## No setup

There is nothing to install in the agent and nothing to configure. Zembil recognises an agent from what it can already see in the tab:

- the command you typed, also through `npx` or `pnpm dlx`;
- the program that runs in the tab, when an alias or a shell function started it;
- the window title the agent sets.

What the agent is doing comes from the progress and the notifications it sends to the terminal, and from the signs in its title. Claude Code also reports its state to Zembil directly: it asks the terminal whether it understands these reports, and Zembil says yes.

When Zembil looks at the program running in a tab, it reads only the program's name and its first two arguments. Text that comes from the agent, such as a question, is shown as plain text.

## Which agents

Zembil knows Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp and Crush. Each one gets a small mark on its tab. Claude Code, Codex, OpenCode, Cursor and Gemini CLI have marks of their own; the others share the mark for agents.

![The marks of Claude Code, Codex, Gemini CLI, OpenCode and Cursor, light on dark](/img/docs/tool-marks.webp "The marks are Zembil's own drawings, not the makers' logos.")

Zembil knows the everyday tools too, and gives them marks: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest and jest; docker, docker compose, podman, kubectl, helm, k9s and terraform; git, lazygit and tig; ssh and mosh; vim, nvim, helix, nano, emacs, less, htop, btop and top.

## What you see

An agent is always in one of these states:

| State | What Zembil says | On the tab |
|---|---|---|
| Working | Claude Code is working | A light that turns in a ring |
| Waiting for you | Claude Code needs approval, has a question, needs you to sign in, or is waiting for you | A question mark, and the word **waiting** |
| Done | Claude Code is done | A check mark |
| Error | Claude Code ran into an error | A cross |
| Ready | Claude Code is ready (open, waiting for your next prompt) | The agent's mark |

You see the state in three places:

- **On the tab.** With the tab title set to **Automatic** (Settings → **Appearance**), the tab says what the session is about, for example "Fix the login form", next to the agent's mark. Claude Code finds this topic itself in your conversation; a name you give the session with `/rename` takes its place. Until there is a topic, the tab says "Claude Code".
- **In the notch**, while the panel is hidden. The island shows the agent's mark and what it is doing. Point at the island to see every tab that has something going on. More in [The notch and the mascots](/docs/notch/).
- **In the menu bar.** Zembil's menu bar item takes the mark of the tab that needs you most. Click it to see each tab with its state beside it, such as **running**, **waiting for you** or **finished**.

## When an agent needs you

When an agent asks for approval or asks you a question while the panel is hidden:

1. The island opens a card: the agent's mark, what it is waiting for, and its question when the agent sent one.
2. Zembil plays the **Waiting for you** sound, unless you turned it off. See [Sounds](/docs/sounds/).
3. Click **Open Tab** on the card. The panel comes down on that tab, with the agent's pane ready for your answer.

The card stays open for the time set in **Stays open** (Settings → **Notch**, 5 seconds at first) and while the pointer is on it, then shrinks into the notch. With **Stays open** at **Off**, no card opens by itself. A question always reaches the notch, even when the agent worked for less than **Minimum time** (see below).

You answer in the tab itself, as you would without Zembil.

> [!NOTE]
> Some agents ask only by ringing the terminal bell or inside their own screen. Zembil cannot read those questions, so their tab does not turn to **waiting**.

## Other long commands

Builds, test runs and deployments get the same care. Zembil's shell tells it when each command starts and ends.

- While a command runs, its tab shows the turning ring. A program that reports its progress fills the ring instead, as it goes.
- When a command that ran for a while ends, the island shows whether it finished or failed and how long it took.
- For test runs Zembil counts the results from the run's own output, such as "214 passed" or "3 failed". This works with jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing and gradle. A run with failed tests counts as failed, even when the command ended without an error.

Commands shorter than **Minimum time** (Settings → **Notch**, 10 seconds at first) never reach the notch, so a quick `ls` stays quiet. Set it to 0 to see every command.

To see how many tokens your agents used, open [The agents dashboard](/docs/agents-dashboard/).
