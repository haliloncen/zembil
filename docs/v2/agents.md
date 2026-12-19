# Agents dashboard

A pane at the right of the tab on screen that shows what the AI coding agents on this Mac have done: which agents there are,
tokens today, the share of input read from the prompt cache, the sessions running now, 14 days of tokens (all tokens, and below
on its own scale the new ones that did not come from the cache), models, projects, the longest sessions and an estimated cost. It lives in the split like a terminal: the same divider resizes it, the pane's close mark,
⌘W (when it has the focus) or its button closes it. It reads the agents' own files on this Mac, nothing else, and only while
somebody can see it.

Its top centre belongs to the split's pane chrome, as on every pane: the handle and the close mark show in a zone of 137 × 38 pt
there and own a strip of 90.5 × 24 pt (presses and the pointer's shape). Nothing of the dashboard that wants a click goes into
that strip: `SplitHostView.paneChromeDepth` (22 pt below the tile's top; the dashboard's own view starts 8 pt below a top-row
tile's top) says how deep it reaches; see `docs/v2/split.md`, Pane chrome.

Opened by the chart button left of the split button (top right), by ⇧⌘A, by "Show Agents" in the menu bar item, and in agent runs
by `ctl <target> agents open|close|toggle|menu|state|tab:NAME|next|previous`.

## Tabs (feat/v2-agent-tabs, 2026-12-18)

The owner asked that Claude Code, Codex, Gemini and Cursor do not mix: each agent has its own tab, and a Summary tab puts them
together, with a way from it into each agent's detail.

- **The strip** at the top of the pane, in Zembil's glass (a capsule like the panel's tabs, smaller: 28 pt, clear-glass lens on
  a spring, 0.32 s, settling in about 0.6 s; Reduce Motion: the lens appears in its new place with a short fade; Reduce
  Transparency: the capsule's body without glass; Increase Contrast: stronger edges). "Summary" first, then one tab per agent in
  `AgentKind` order (Claude Code, Codex, OpenCode, Gemini CLI, Cursor), each with its own `ToolMarks` mark and a small live dot
  while one of its sessions runs. **Which agents get a tab**: those with a session in the 14-day window or a process running
  now (`AgentSnapshot.tabs`); an agent whose sessions are all older, or with no files at all, has no tab (Claude Code's too:
  it is no longer kept for the accounts, whose cards moved to the settings window in feat/acct-settings). The tab is called "Codex": nothing in Codex's session
  files says how one signed in (ChatGPT or an API key), and that would be an account detail, so ChatGPT is not named.
- **Below the pane chrome**: the dashboard starts 8 pt into its tile (`PanelMetrics.gridTop` − the tab capsule). The split's
  close mark takes presses down to 22 pt below the tile's top, and fix/v2-pane-chrome brings the handle and the close mark out
  while the pointer is within 34 pt of the top (its `zone`, 68.5 pt either side of the middle). The strip starts 28 pt down
  (`AgentDashboardView.stripTop`), its tabs at 36 pt: aiming at a tab neither brings the chrome out nor lands 2 pt from
  "close pane" (checker's finding, 2026-12-18; it had been 16 pt, tabs at 24 pt inside the reveal zone).
  Since pack9 the 34 pt is SplitKit's: `SplitHostView.paneChromeReach` (the zone's lower end) and the host's
  `paneContentInset` (8 pt in the top row, the 10 pt padding below); the app sets `stripTop =
  AgentDashboardView.stripTop(belowChromeReaching:from:)` (2 pt under the reach) when it opens the dashboard in a tab, and
  `DashboardTabTests.theTabsAreBelowThePaneChrome` holds the default 28 to the same numbers, so a chrome that grows moves the
  tabs down. `SplitKitTests/DashboardChromeTests` hosts the real dashboard with its six tabs as a pane of a real split (right
  of a pane, under one, the lower right of three): no tab meets the chrome's strip or its zone, the split claims no point of
  a tab, a press there reaches the dashboard, and the pointer resting on the middle tab leaves the chrome closed.
- **Narrow panes**: the strip measures its words and never cuts one. Every tab with its words when they all fit; else marks
  only; else marks that scroll (wheel or trackpad), with the end where more tabs wait fading out, and the chosen tab always in
  sight (`TabFit.decide`). The fold depends on the tabs and the width, never on which tab is chosen: choosing a tab never
  moves another one under the pointer (an earlier fold gave only the chosen tab its words, so every click grew one tab and
  shifted the rest; `aClickNeverMovesATab` at 200 to 640 pt). Measured: all words from about 560 pt with five agents (about
  280 pt with Claude Code and Codex), marks only from 186 pt, scrolling below. A tab without words has its name as tooltip,
  and while the strip shows marks only an agent's tab starts with a heading: its mark, its name and "2 running" when its
  sessions run (`ToolHeading`, `DashboardModel.namesInStrip`).
- **Keys**: while the dashboard has the keyboard (click it, or ⌘⌥ arrows onto it), ← and → move between the tabs and stop at
  the ends, as the panel's own tabs do (`TabStripView`); Home and End go to the first and the last; a focus ring shows on the
  lens then. ⌘⌥ arrows already move between panes, ⌘⌃ arrows nudge the panel, ⌃Tab and ⌘⇧[ ] switch panel tabs, ⌘1–9 choose
  tabs and ⌘⌥1–9 split presets, so no modified arrows were free; plain arrows only act while the dashboard is focused and pass
  on with any modifier.
- **Running sessions**: a session that starts or ends changes only its tab's dot and spoken name; the tabs stay the same views
  and the pointer's highlight stays (`aRunningCountKeepsTheTabsAndThePointer`). A new or a gone agent rebuilds the strip.
- **Reduce Transparency**: the capsule and the lens are drawn by their own bodies, their glass views hidden (`usesGlass`);
  back to glass when the setting goes.
- **VoiceOver**: the strip is a tab group ("Agents"); each tab a radio button with the tab-button subrole, value 1 when chosen,
  its name, and "2 running" when sessions run; pressing it chooses it.
- **Remembered**: the last chosen tab is the setting `agentsTab` (stored in the app's defaults, carried in settings files under
  the stable name `agentsTab`: `summary`, `claude`, `codex`, `opencode`, `gemini`, `cursor`; `docs/v2/settings.md`). While its
  agent has nothing to show the Summary is shown, and the choice stays, so the tab comes back with the agent. Before the first
  numbers and while the first scan reads the files, the stored agent's tab is kept in its place (`DashboardTabs.available(…,
  keeping:)`) with only the progress line under it, so the dashboard opens on the stored tab instead of showing the Summary
  and jumping later; after the scan an agent without anything to show gives way to the Summary
  (`theStoredTabWaitsForTheFirstScan`).
  Zembil's menu bar panel (its Agents tile) and the classic menu's Show Agents open the dashboard on that tab
  (`AppController.showAgents()` sets it before the pane shows, also when the view was made before a settings file brought
  another one; setting it is no choice of the user's, `OpenOnTabTests`). The accounts' ways in (the accounts menu's Show
  Accounts, the island's word about a switch) opened it on Claude Code's tab until feat/acct-settings; they open the settings
  window's Claude accounts now, where the cards are (docs/v2/accounts.md, "The cards in the settings window").
- **Summary**: a table of today and the 14 days side by side (tokens, input, output, cache reads, cache writes, cache hits,
  sessions, active time, the estimate when there is one); "By agent": a daily chart stacked per agent in the agents' colours,
  then a row per agent with its tokens and share (a bar and a percent), sessions, tokens per session, its cache hits and its
  estimate, and "Details ›"; the whole row opens the agent's tab. A Today | 14 days switch says which period the rows compare
  (not stored: it starts at 14 days). Then the running sessions of all agents and the estimate's note.
- **Summary in a narrow pane** (checker's must-fix, 2026-12-18: Turkish at 187 pt broke "Önbell|ek" and "Oturu|m", the switch
  read "Bu… | 14…", an amount "1,32…"). Every choice comes from measured words in the language shown (`SummaryLayout`, in
  `DashboardLayout.swift`), as the tiles' column does: the totals table stands where the longest word of every label fits
  beside the two figure columns (labels may wrap between words); else each label has its own line with today's figure under
  it at the left and the window's at the right (with the test's large figures: English below 189 pt, Turkish below 201 pt,
  German and Russian below about 255 pt). The estimate row has no "≈" (its label says it). "By agent" and the Today | 14
  days switch share a line where both fit whole (Turkish from 196 pt), else the switch goes under the title. One plan for all agent rows: the share's percent beside the amount where every row has room,
  else the amount alone, else the amount and percent on their own line under the name (Turkish below 194 pt); "Details ›"
  ends the stats line in every row where every row's stats fit beside it (Turkish from about 480 pt with an estimate in the
  stats), else it has its own line in every row (it used to change place from row to row). A no-break space keeps "≈" with its amount. Under 180 pt the stacked figures shrink a little (at most 20 %)
  rather than be cut. `SummaryFitTests` checks these plans against SwiftUI's own measure of the words (a `Text` in an
  `NSHostingView`) in all 20 languages at 180, 190, 209, 260, 300, 372 and 440 pt with large figures. The running
  sessions' second line and the longest sessions' first line wrap between words instead of cutting; their figures stay whole.
- **An agent's tab**: the dashboard as it was, for that agent alone: tiles, its days in its colour, running sessions, models,
  projects, the longest sessions, its estimate. No Claude accounts in any tab (feat/acct-settings: they are in the settings
  window; `NoAccountsTests`). Cursor (no token counts on disk):
  the note that says so, then its sessions and active time today and in the window.
- **Numbers agree**: `AgentSummarizer.snapshot` makes each agent's own snapshot first (`single`), then the summary as their sum
  (`merge`: tokens, days, sessions, active time and cost summed; models, running sessions and longest sessions put together;
  projects of the same folder merged). `AgentSnapshot.tools` carries the agents' snapshots, so switching tabs reads nothing
  and computes nothing: the monitor still reads and sums once per second at most, and nothing while the pane is hidden.
  `ToolSnapshotTests` check the sums with four agents, an agent with only old data, an agent with no data and a session that
  crosses Istanbul's midnight, and (`theSummaryIsOnePassOverEveryLedger`) that the summed summary equals one pass over all
  ledgers together (`single`), field for field, so a mistake shared by both ways would show.
- **Active time**: per session, the hours in which its model answered, never more than the session's span in the period;
  sessions that ran side by side add up (two agents for an hour are two hours of work). Cursor's sessions count their span.

## Files

| File | What |
|---|---|
| `AgentKit/JSONSkim.swift` | A byte-level JSON reader that takes only the named numbers and short strings; `Timestamp` |
| `AgentKit/AgentModels.swift` | `AgentKind`, `TokenCounts`, `UsageEvent`, `BucketKey`, `SessionMark`, `CleanText` |
| `AgentKit/FileLedger.swift` | Per file: offset, size, inode, hour buckets, sessions; `LineReader` (whole lines from an offset), its buffers (`LineBuffer`, `LineBuffers`) |
| `AgentKit/Readers/*` | `ClaudeCodeReader`, `CodexReader`, `OpenCodeReader` (SQLite, read only), `GeminiReader`, `CursorReader`, `AgentPlaces` |
| `AgentKit/AgentIndex.swift` | All ledgers; what changed; the history of gone Claude Code files; save and load (binary plist) |
| `AgentKit/AgentSummarizer.swift` | Ledgers + running processes → `AgentSnapshot` (pure) |
| `AgentKit/AgentSnapshot.swift` | What the dashboard shows; `ModelName.display` |
| `AgentKit/PriceTable.swift` | Dated list prices per million tokens; the estimate |
| `AgentKit/RunningAgents.swift` | Running agent processes of this user (sysctl, `proc_pidpath`, argv[1] of node/bun, cwd) |
| `AgentKit/AgentMonitor.swift` | Utility queue, first scan in batches (newest files first, progress), FSEvents, process timer, 1 s pacing |
| `AgentPanelKit/AgentDashboardView.swift` | The pane (NSView hosting SwiftUI), focus, dimming, accessibility settings, `picture()` |
| `AgentPanelKit/DashboardContent.swift` | The model, the tab's content (Summary or one agent), tiles, the two day charts (Swift Charts), lists, estimate |
| `AgentPanelKit/SummaryContent.swift` | The Summary tab: totals table, the agents compared (stacked days, rows), the Today/14 days switch |
| `AgentPanelKit/DashboardTab.swift` | `DashboardTab` (stable names), `DashboardTabs` (which tabs, the shown one, steps), `TabFit` |
| `AgentPanelKit/DashboardTabStrip.swift` | The glass tab strip (AppKit): lens spring on a display link that stops when settled, folding, scrolling, VoiceOver |
| `AgentPanelKit/DashboardLayout.swift` | Decisions made from measured words: when the tiles stand in a column, which days get a label; `SummaryLayout`: the Summary's table or stacked totals, the switch's line, the agent rows' plan |
| `AgentPanelKit/AgentDashboardController.swift` | One view + one monitor; `isVisible` switches the monitor on and off |
| `AgentPanelKit/AgentPanelTheme.swift` | Colours from the terminal theme |
| `AgentPanelKit/AgentMark.swift` | Our own small marks per agent (replaceable, see below) |
| `AgentPanelKit/Format.swift` | Numbers, shares, dollars, durations through Foundation with the user's locale |
| `AgentPanelKit/AgentPanelKitStrings.swift` + `Resources/Localizable.xcstrings` | Every word; English source, Turkish for all, plurals as variations |
| `TerminalPreview/AppController+Agents.swift` | The wiring: open, close, move between tabs, visibility, `ctl` state |
| `agents-demo` | `measure [INDEX]` (the first scan of this Mac: counts and times), `render OUT.png` (made-up numbers per agent, off screen; `--tools 1\|2\|5\|list`, `--tab NAME`, `--today`) and `strip OUT.png --width W` (the tabs alone) |

Shared files got small hooks only: `ChromeView` (`AgentsButton`, `onAgents`, `agentsLabel`, `isAgentsOpen`,
`ChromeShortcuts.agents`, tools width), `Tab` (`extras`, `paneIDs`, `takeExtras`), `AppController+Tabs` (tree-change guard, close
mark, ⌘W, last shell, tab merges, visibility), `AppController` (two properties, one call, ⇧⌘A, menu action), `StatusMenu` (one item),
`AppController+Settings` (theme), `ControlChannel` (`agents`), `Package.swift`.

## What is read

| Agent | Where | What counts |
|---|---|---|
| Claude Code | `~/.claude/projects/**/*.jsonl` (also `subagents/` and `subagents/workflows/<run>/`) | `assistant` lines with `message.usage`; one per `message.id`+`requestId` (the file repeats it per content block); lines with `forkedFrom` are copies and skipped; `toolUseResult.usage` is a subagent's and skipped |
| Codex | `~/.codex/sessions/**/rollout-*.jsonl` | `event_msg` `token_count`: the growth of `total_token_usage` (on a reset, `last_token_usage`); `input_tokens` includes the cached part |
| OpenCode | `~/.local/share/opencode/opencode.db` (`session_v2` only), older `storage/` JSON | per session tokens, model, folder |
| Gemini CLI | `~/.gemini/tmp/<hash>/chats/session-*.json` | `messages[].tokens`; project from `<hash>/.project_root` |
| Cursor Agent CLI | `~/.cursor/chats/<ws>/<chat>/store.db` | sessions only: no token numbers on disk |

Only numbers, timestamps, model names, session ids and project folders leave a reader. Message text is never decoded into a
string, never stored, never shown. Folders are shown by their last component. The OpenCode database also has account tables with
tokens: they are never queried. `PrivacyTests` feed a secret-looking message and check it appears nowhere: not in the snapshot, the
ledgers, nor the saved index.

Claude Code deletes transcripts older than `cleanupPeriodDays` (30 by default) itself. A Claude Code file that is gone leaves
its numbers in `AgentIndex.history` (one merged ledger, saved in the index as `gone`), so all time does not shrink; while
`~/.claude/projects` is missing altogether nothing is taken as gone, or it would count twice when it comes back. Other agents'
gone files take their numbers with them (OpenCode moves its older files into its database). Claude Code's own `/usage` Stats
tab (`~/.claude/stats-cache.json`) is not read: it adds every copy of an answer (one per content block, about 2.3 times the
answers on this Mac in 2026-12), leaves out workflow agents and keeps days whose transcripts are gone, so the two totals differ.

## Pacing

- Hidden (panel away, another tab chosen, zoomed onto another pane, closed): no FSEvents stream, no timer, no snapshots. A first
  scan already under way finishes quietly.
- Visible: FSEvents (latency 1 s) names the files that grew; only appended bytes are read. Running processes every 3 s. At most one
  snapshot a second; the view ignores one that equals the last.
- The index of offsets is saved 30 s after a change and when hidden, at `~/Library/Application Support/Zembil/agents-index.plist`.
  Agent runs and tests keep it in memory.
- While a session runs, a snapshot goes out at least once a minute, so "started 5 min ago" moves on.

## Memory

Files are read through 1 MB buffers mapped from the system (`mmap`), at most one kept per core while a scan runs and all
unmapped when it ends. With `[UInt8]` buffers of 4 MB, malloc kept about 85 MB of freed blocks dirty for reuse ("Malloc Large
(empty)" in `vmmap`), and the app runs all day. Dropping the in-memory index after the dashboard is hidden was tried and
measured: the footprint did not move (malloc keeps the small blocks), so it is not done.

| `agents-demo measure`, release, 2,862 files, 12.3 GB | before | now |
|---|---|---|
| Footprint after the first scan | 106–115 MB | 29–32 MB |
| Peak during the scan | about 148 MB | 72–73 MB |
| First full read | 2.14 s | 2.13–2.23 s |

In a debug agent run of the app (`ctl mem`): 338 MB before opening, 411 MB after the first scan, 424 MB after closing (the
checker measured 328 → 487 → 490 MB before the change).

## Numbers measured on this Mac (2026-12-18, counts and times only)

Release build of `agents-demo measure`, warm file cache, other lanes building at the same time:

| | |
|---|---|
| Files found | 2,848, in 77–107 ms |
| First full read | 12.2 GB in 2.3–3.3 s; first scan with snapshot 2.5–3.6 s; 7 snapshots on the way |
| Peak memory | about 148 MB then; 72–73 MB since the buffer change (see Memory) |
| Index | 1.5 MB, saved in about 55 ms; load 60 ms, ready snapshot 0.22 s |

In a debug build inside the app the same first scan took 26 s (unoptimised skimmer); the dashboard shows progress meanwhile.
Later looks read only what grew (6 files, 1 MB, < 10 ms in the live check).

## Layout

- **Tiles**: the label has its own row and may take two lines; it is never cut. Three tiles stand in a row from 330 pt, or
  from a width measured from the labels of the language shown when its words are longer (`DashboardLayout.compactBelow`).
  When one label needs two lines in the row, all three keep room for two so the numbers stay on one line across. Below
  that the tiles stand in a column, each with the pane's whole width.
- **Chart**: two charts share the days. The upper one holds every token; the lower one, on its own scale, the new tokens
  (input and output without the cache), which are about 5 % of the total and were a 1–2 px sliver in the old stacked bars.
  One scale per chart, no second axis. Day labels sit at noon, the middle of each day's bar; today is always labelled, as
  "Today" when the word fits, and its bars are in the full accent. Which days get a label is computed so that no two touch
  (`DayAxis.plan`): every other day at the opening width, every third at 190–240 pt.
- Model names: Claude ids become "Opus 5.5", GPT and Gemini ids "GPT-5 Codex", "Gemini 2.5 Pro"; dates at the end go.
- The price table's date is written as the user writes dates ("Nov 3, 2026", "3 Kas 2026").
- An agent without token counts on disk (Cursor) gets a line at the top of its tab that says so. The chips of the first
  version gave way to the tab strip.

## Cost estimate

`PriceTable.standard` is dated (2026-11-03) and holds list prices per million tokens for input, output and cache reads; cache
writes cost 1.25× input (5 minutes) or 2× (1 hour). It is an estimate at API list prices, labelled so, with the table's date;
tokens of models it does not know are counted and named as such. Subscriptions are not modelled.

## Seams with other lanes

- **Accounts**: none since feat/acct-settings (the owner, 2026-12-19: the account cards belong in the settings window's Claude
  accounts section). From pack6 to pack9 the dashboard hosted `AccountsSectionView` at the end of Claude Code's tab through
  `AgentDashboardView.accounts` and `DashboardSlotSizing`; both are gone, with `accountsHeightChanged()`, the model's slot, the
  Claude Code tab kept for the accounts (`DashboardTabs.available` has no `accounts:` any more), agents-demo's `--accounts`
  and the app's theme push. The cards live in the settings window (docs/v2/accounts.md, "The cards in the settings window").
- **Tool marks**: `AgentDashboardView.markImage: ((AgentKind) -> NSImage?)?`. A non-nil image replaces our own mark for that agent.
  Wired in pack6: `AppController.agentMark` gives `ToolMarkImage.make` of the `ToolMark` with the agent's own name (a template
  image), and `AgentMark` tints a template in the agent's colour (`AgentToolMarkTests`).
- **The focus on the dashboard**: the tab's title, tool mark, card and the folder of a new shell come from `Tab.shell`, the shell
  the focus came from (`SplitTree.focus(among:last:)`), not from the dashboard.
- **Languages**: the strings are in `AgentPanelKit`'s catalog (all 20 languages; 48 keys since the tabs, 34 before, each one used,
  which a test checks). The 14 keys of the tabs and SettingsKit's two ("Agents tab", "Summary") were written in all 18 other
  languages in the lane (2026-12-18, after the checker saw German read "Heute | 14 days"), with the words the catalog already
  used per language (Cache-Treffer, Sitzungen, "Letzte %lld Tage" …) and short labels where a table row is narrow (de "Cache
  gelesen", "Cache geschrieben" instead of one long compound). The app bundle must list `tr` in `CFBundleLocalizations`
  (the l10n lane does) or every resource bundle shows English; `agents-demo` links its own Info.plist for that reason.

## Known gaps

- Codex, OpenCode and Cursor files were not on this Mac: their readers are built from their published formats and tested with
  synthetic fixtures only.
- Cursor Agent CLI keeps no token counts on disk; it shows sessions only.
- The dashboard pane is sized in whole cells like a terminal (SplitKit's frame); a few points may stay empty at its edge.
- Glass is drawn by the window server; off-screen pictures show the chips without it.
- A shell can be dragged out to the strip only while another shell stays in the tab: the last one beside the dashboard flies
  back (the dashboard alone is no tab).
- No hover read-out on the chart yet (the values of a day under the pointer); the bars carry VoiceOver values.
- The Summary's Today | 14 days switch is not stored; the tab is.
- The tab strip's glass and the lens's travel were checked off screen (pictures without glass) and by tests of the spring and
  the lens's place; not by eye in the running app.
