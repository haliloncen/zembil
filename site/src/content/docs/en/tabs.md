---
title: Tabs
description: Open, move, rename and close tabs, and see what runs in each one.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Open a tab

Press <kbd>⌘</kbd><kbd>T</kbd>, or click **+** beside the tabs. **New Tab** is also in a tab's right-click menu and in the Zembil menu bar panel, which shows Zembil too.

The new tab opens right after the tab you are in, in the same folder as its shell. When Zembil does not know that folder, the tab starts in your home folder.

![A tab strip with six tabs, each with a small mark for what runs in it, such as an agent, an editor, or a turning ring for a test run](/img/docs/tabs-strip.webp "Each tab shows what runs in it.")

## Move between tabs

| Keys | Tab |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | The first to the ninth tab |
| <kbd>⌃</kbd><kbd>⇥</kbd> or <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | The next tab |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> or <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | The previous tab |

Next and previous go round: after the last tab comes the first.

Tabs get narrower as you open more. When they would get too narrow, the strip scrolls instead. Scroll it with the mouse wheel or the trackpad; its edges fade where more tabs wait. A button with the number of tabs appears: it opens **All Tabs**, a list of every tab grouped by what it is doing (**Waiting for you**, **Running**, **Done** and **Other**). The button gets a mark when a tab you cannot see waits for you or failed.

The Zembil menu bar panel lists your tabs too. Click one to show Zembil on that tab.

## Reorder and drag out

Drag a tab along the strip to move it; the other tabs slide aside. Press <kbd>Esc</kbd> while dragging to put it back.

Drag a tab down out of the strip and it becomes a small chip that follows the pointer. Drop it on the terminal to join the tab on screen as a split: [Splits and layouts](/docs/splits/). A tab that is the only one cannot be dragged out.

## Rename a tab

Double-click a tab's title, or right-click the tab and choose **Rename…**. Type the name and press <kbd>Return</kbd>; <kbd>Tab</kbd> or a click elsewhere keeps it too. <kbd>Esc</kbd> leaves the old title.

The name stays until you close the tab, and the notch, the **All Tabs** list and the menu bar panel use it as well. To go back to the automatic title, clear the name, or choose **Revert to Automatic Name** in the tab's menu.

What the automatic title shows (the program, the folder, the path) is your choice: [Tab title](/docs/themes/#tab-title).

## What a tab shows

At the left of each tab is a small mark:

- **The tool's mark** while a tool Zembil knows runs in it: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim and many more. See [Claude Code and other agents](/docs/ai-agents/).
- **A ring** while a program reports its progress (the ring fills) or an agent such as Claude Code is at work (the ring turns).
- **A question mark** when a program waits for you, for example an agent asking for approval. The word "waiting" stands at the right of the tab.
- **A check mark** or **a cross** when an agent's turn or a command finished well or failed while you were not looking at the tab. A command counts only if it ran at least the **Minimum time** (Settings → **Notch**, 10 seconds unless you change it). The mark goes away when you open the tab.

A dot at the right means a program rang the bell or sent a notice while you were not looking at the tab. A tab that holds a split shows a small pane mark beside its title, and its marks speak for its most urgent pane: one that waits for you comes first, then one that failed, then one at work.

Rest the pointer on a tab to see its whole title, its folder and the command that runs in it. When an agent runs in the tab, the first line names the agent too.

## Resources

A small dial on a tab shows how hard its programs work. Rest the pointer on the dial, or right-click the tab and choose **Resources…**, and a card opens with:

- CPU over the last minute, as a line, and now as a big figure (**Idle** when nothing works);
- memory, the same figure Activity Monitor shows;
- GPU, when the tab uses some;
- the number of processes, the command that runs and since when, and the processes that use the most;
- one line per pane, when the tab holds a split.

![The resources card of a tab: CPU over the last minute, memory, processes and the busiest of them](/img/docs/en/resources-card.webp "Resources…")

The card closes when the pointer leaves it. Click the dial to keep it open; click outside, click the dial again or press <kbd>Esc</kbd> to close it.

The dial usually shows on the tab you are in and on the tab under the pointer. A tab whose programs use about a whole CPU core, or more than 4 GB of memory, for 10 seconds gets an amber dial, wherever it is in the strip. It turns grey again once they stay below 0.7 of a core and 3.2 GB for 5 seconds. On narrow tabs the dial shows only when it is amber, and on very narrow ones not at all; open the card from the tab's menu then.

Zembil measures only while you can see the panel: every 5 seconds, and every second while a card is open. Processes that run as administrator (`sudo`) cannot be measured; the card says how many there are. The card has no button to stop a process.

## Close tabs

| Keys | What closes |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | The pane you are in; with the last pane, the tab |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Every other tab |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | The tabs to the right |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | The tabs to the left |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | All tabs |

You can also click the **✕** that appears on a tab under the pointer, click the tab with the middle mouse button, or use the tab's right-click menu: **Close Tab**, **Close Other Tabs**, **Close Tabs to the Right**, **Close Tabs to the Left** and **Close All Tabs**.

If a command still runs in what you close, nothing closes yet. A short note names the command, for example "“npm run dev” is running. To close it, press ⌘W again." Do the same again within a few seconds to close it anyway.

When you close the last tab, the panel goes up, and a fresh tab waits for the next time.
