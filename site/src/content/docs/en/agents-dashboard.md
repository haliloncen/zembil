---
title: The agents dashboard
description: "See what your agents did: sessions, tokens, models and projects, today or over time."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Open the dashboard

Press <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>, or click the chart button at the right of the tab strip. In the Zembil menu bar panel it is the **Agents** tile, in the menu bar icon's classic menu **Show Agents**; both bring the panel down too.

The dashboard opens as a pane at the right of the tab you are in, like a split. Drag the divider to give it more or less room. Close it with the same key or button, with the pane's close mark, or with <kbd>⌘</kbd><kbd>W</kbd> while it has the focus.

The first time, Zembil reads every session file it finds and shows its progress ("Reading 120 of 2,848 files"). After that it reads only what changed, while you can see the dashboard, and nothing while you cannot.

## Tabs

At the top of the dashboard are its own tabs: **Summary**, then one for each agent that has a session in the last 30 days or is running now. Zembil knows Claude Code, Codex, OpenCode, Gemini CLI and Cursor. A small dot on an agent's tab means one of its sessions runs right now.

Click a tab, or, while the dashboard has the focus, use <kbd>←</kbd> and <kbd>→</kbd> (<kbd>Home</kbd> and <kbd>End</kbd> for the first and the last). The dashboard opens on the tab you chose last.

## Summary

The Summary puts every agent together.

![The Summary tab of the agents dashboard: totals for today, 30 days and all time, then the agents side by side](/img/docs/en/agents-summary.webp "Summary")

At the top, a table gives **Today**, **30 days** and **All time** side by side: **Tokens**, **Input**, **Output**, **Cache reads**, **Cache writes**, **Cache hits**, **Sessions**, **Active time**, and the **Estimate** when there is one.

Under **By agent** a chart stacks each day's tokens by agent, in the agents' colours, and each agent gets a row: its tokens and its share of the total, its sessions, tokens per session, cache hits and its estimate. The switch beside the title chooses which range the rows compare: **Today**, **30 days** (where it starts) or **All time**. Click a row, or **Details ›**, to open that agent's tab.

Below come the sessions running now, for every agent, and the estimate.

## One agent

An agent's tab shows the same numbers for that agent alone.

![The Claude Code tab of the agents dashboard: tokens today, cache hits, sessions running now and the last 30 days](/img/docs/en/agents-claude.webp "The Claude Code tab")

- Three tiles: **Tokens today** (with the fresh input and the output under it), **Cache hits** (with what was written to the cache today) and **Running now** (with the number of sessions today).
- The same table of **Today**, **30 days** and **All time**.
- **Last 30 days**: a bar for each day, today's labelled **Today** where the word fits. Under it, **New** shows on its own scale only the fresh input and the output, the tokens that did not come from the cache. They are a small part of the total and would hardly show in the first chart.
- **Running sessions**: each with its folder, how long ago it started, its model and its tokens today.
- **Models** and **Projects**: tokens per model, and per project folder.
- **Longest sessions**: the three sessions of the last 30 days with the most active time. Each shows its active time and how long it lasted from start to end.
- The estimate.

Your saved Claude accounts are not on the dashboard: their cards are in Settings → **Claude accounts**. See [Claude accounts](/docs/claude-accounts/).

Cursor's tab is shorter. Cursor keeps no token counts in its files, so its tab says so and shows its sessions, their active time and the ones running now, without tokens or an estimate.

## Today, 30 days and All time

- **Today** is today on your Mac's clock, from midnight.
- **30 days** is today and the 29 days before it, the days of the chart.
- **All time** is every session in the files Zembil has read, including Claude Code files that are gone now (see below).

A session counts in a range when it has an answer in that range. **Active time** adds up, for each session, the hours in which its model answered, but never more than the time from the session's first answer to its last. Two agents at work for the same hour count as two hours.

## How tokens are counted

Every answer of a model carries four numbers, and Zembil adds them up:

| | What it is |
|---|---|
| **Input** | What was sent to the model fresh, not from the cache |
| **Output** | What the model wrote |
| **Cache writes** | Input the model put into its prompt cache |
| **Cache reads** | Input the model read back from the cache, which costs much less |

**Tokens** is the sum of the four. **Cache hits** is the share of all input that came from the cache.

Each answer counts once. Claude Code writes an answer into its file once for every part of it (text, a tool call, another tool call), each line with the same numbers; Zembil counts the answer, not the lines. Lines that Claude Code copies into a forked session are not counted again, and neither is the total a subagent reports back to its parent, because the subagent's own file is counted. Subagents and workflow agents have their own files, and they are counted.

For Codex, which counts the cached part inside its input, Zembil takes the cached part out, so the four numbers mean the same for every agent.

## Why the numbers differ from Claude Code's own stats

The Stats tab of Claude Code's `/usage` and Zembil's dashboard count differently, so their totals rarely agree. Zembil reads the session files on your Mac and counts each answer once. Claude Code's Stats:

- **Count each answer several times.** They add every line an answer was written on, one per part. Where this was measured, that came to about 2.3 times the real number of answers.
- **Leave out workflow agents.** Zembil counts them.
- **Keep days whose files are gone.** Claude Code deletes session files after 30 days unless you change its `cleanupPeriodDays` setting, and keeps their totals in its Stats. Zembil keeps the numbers of every Claude Code file it has read, so its **All time** does not shrink when the files go. But it cannot count files that were deleted before it ever read them, so days from before you installed Zembil may be missing.

## The estimate

The estimate is what the tokens would cost at the API list prices of the models, from a price table dated in the note under it ("API list prices of Nov 3, 2026"). Cache writes are priced at 1.25 times the input price when they are kept for 5 minutes and 2 times when they are kept for an hour.

It is not your bill. Subscriptions such as Claude Pro or Max are billed differently, and prices change. The table holds Claude models only: tokens of other models are counted, and the note says how many have no known price.

## What Zembil reads

Zembil reads the agents' own files in their usual places, and nothing else:

| Agent | Files |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil takes only numbers, times, model names, session ids and folder names from them. It never keeps or shows the text of your messages, and a project shows by its folder's name only. Sessions kept somewhere else, such as a Claude Code profile in another folder (`CLAUDE_CONFIG_DIR`), are not counted.

Zembil keeps its index of these numbers in `~/Library/Application Support/Zembil/agents-index.plist`, so that it does not read everything again at each start. More in [Privacy](/docs/privacy/).
