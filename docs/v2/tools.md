# Knowing the tools

Zembil knows the tools developers run in it: AI agents (Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI,
Amp, Crush), package managers and runners (npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest, jest),
containers and clusters (docker, docker compose, podman, kubectl, helm, k9s, terraform), git and its viewers, ssh and mosh, editors
and viewers (vim, nvim, helix, nano, emacs, less, man, htop, btop, top). Each gets a small mark of our own, drawn in code and tinted by
the theme, and its state in plain words: "Claude Code is waiting for you", "pnpm test · 214 passed", "kubectl logs · prod-eu".

## Files

| File | What |
|---|---|
| `ToolKit/Tool.swift` | `ToolFamily`, `ToolMark`, `Tool`, `ToolCatalog` (43 entries: programs, packages, ids in OSC 7501, title prefixes) |
| `ToolKit/Invocation.swift` | A shell-ish reader of a command line: quotes, `\|`, `;`, `&&`, assignments, `sudo`/`env`/`time`/`xcrun`…, `cd x &&` |
| `ToolKit/ToolMatch.swift` | `ToolRecognizer`: command line → tool, task, target; `npx`/`pnpm dlx`/`uvx`/`python -m`/`gh copilot`; process; title |
| `ToolKit/ToolSense.swift` | `ToolSense` (one per pane, fed every side-channel event), `ToolReading`, `ToolActivity` |
| `ToolKit/TestCounts.swift` | Passed/failed from the run's own output (the rows below its command line's last echo, at most 60): jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing, gradle |
| `ToolKit/ForegroundProbe.swift` | Who has the terminal: `tcgetpgrp`, `proc_name`, the first two arguments, the kernel's short name for set-uid programs |
| `ToolKit/ToolKitStrings.swift` + `Resources/Localizable.xcstrings` | Every word, English source and Turkish |
| `ToolMarks/ToolMarkPaths.swift` | The 15 marks as paths in the 18-point box of `MarkKit` |
| `ToolMarks/ToolMarkLayer.swift` | `ToolMarkLayer` (CALayer), `ToolMarkView`, `ToolMarkImage` (template images, bitmaps) |
| `NotchKit/IslandPicture.swift` | The island and the capsule drawn without the window server (pictures on a locked Mac) |
| `TerminalPreview/AppController+Tools.swift` | The wiring: `senseTool`, `probeTool`, `countTests`, `Pane.display`, `ctl tools` |
| `tools-demo/main.swift` | `marks`, `tabs`, `topics`, `island`, `metrics` pictures, off screen |

Shared files got small hooks only: `NotchModel` (`NotchItem.mark`, `.status`; `apply(…, mark:, status:)`), `NotchIsland.show(…, mark:,
status:)`, `IslandPresenter` (mark before the card's title, in the list rows and in the right ear of the mini; `offscreen`),
`CapsuleContent`/`CapsuleView` (`CapsuleFit.toolX`, a 13 pt mark before the words), `CapsulePresenter` (`offscreen`),
`TabStripView` (`TabItem.tool`, `TabCell.toolMark`), `ResourceCard` (`TabResources.tool`, `.toolWords`), `TabTitle`
(`TabFacts.toolTitles`, `.setAgent`), `Tab.swift` (`Pane.tool`, `Tab.display` uses `Pane.display`), `AppController+Tabs` (`senseTool` in
`handle`, the probe after the title delay, `pane.tool.seen()`, the tool's words in `announce`, `TabItem.tool` in `tabItems`;
`isSeen` no longer private), `AppController+Titles`, `AppController+Resources`, `ControlChannel` (`tools`), `Package.swift`.

## How a tool is known

1. **The command line** (OSC 133 `commandStart`), the cheapest and most precise: `pnpm --filter web test -- --watch` is pnpm, task
   `test`; `docker compose -f dev.yml up -d` is docker compose `up`; `kubectl --context prod-eu logs -f api` is kubectl `logs` with
   context `prod-eu`; `ssh -p 2222 deploy@build-01` is ssh to `build-01`; `npx -y @anthropic-ai/claude-code` is Claude Code.
2. **The process** that has the terminal, when the line did not say (an alias, a function, a script): read 0.42 s after the
   command started and on title changes, at most three times per command, only while nothing is known. Only the program's name and
   its first two arguments are read (Claude Code's kernel name is its version, its first argument is `claude`). Set-user-ID programs
   (`top`) give only the kernel's short name.
3. **The title** (OSC 0/2): an agent that started some other way is known by its own title prefix ("✳ ", "OC | ", "Gemini - ").
   A prefix that is a word must end there: "opencode: web" is OpenCode, "opencode-site" and "aider-notes" are not.
4. **OSC 7501**: the app id says which agent; the reports say working / blocked / done / error.

The kubectl context is taken only from `--context`/`--kube-context` on the command line. No kubeconfig and no `KUBECONFIG` is read.

The catalog gives the mark and the family. A label names the program the user ran: other programs of a kind keep their own name
(`man git`, `bat · x.swift`, `more · log`, `vi · README.md`, `btm`, `oc get`, `tofu plan`, `autossh · host`); spellings of the same
program take the tool's (`docker-compose up` is "docker compose up", `./gradlew` is "gradle").

## What it says

- Agents: idle, working, waiting, done, error. Waiting says what for when the agent said it: OSC 7501's kind gives "needs
  approval", "has a question", "needs you to sign in" (Turkish "onay bekliyor", "soru soruyor", "giriş bekliyor", as before ToolKit),
  else "is waiting for you". From OSC 7501 when the agent reports itself; else from OSC 9;4 progress, from the status sign at the
  start of its title (spinner → working, ✳/◇/○ after working → done, ✋/⚠/? → waiting), and from notifications (OSC 9/777) that ask.
  A notification asks only in whole words and in the shapes agents ask in: "needs your permission", "approval needed", "action
  required", "do you want", a sentence that starts with "Approve"/"Allow"/"Confirm", "<agent> wants to …", a question with
  "proceed"/"allow"/"approve". "All tests passed, allowing merge" and "Fixed file permissions" do not ask. A question by notification
  is kept as the card's text until the agent works again or somebody looks. A turn that ends while somebody looks at the pane is not
  told.
- Package managers and runners: the script or target while it runs ("pnpm test", "make build", "cargo nextest"); at the end done or
  failed by the exit code, and for test runs the counted numbers ("214 passed", "3 failed"). Only the run's own output is counted:
  the rows below the last echo of its command line (compared without spaces, so a wrapped line and a right prompt still match; when
  the echo has scrolled away, the whole screen is the run's). A test run that counted failures is failed even if its exit code was 0;
  a run that failed without a failed test (stopped with Ctrl-C, crashed, a step after the tests) says "failed", never "N passed".
  The card's second line does not repeat the command its headline names: "pnpm test · 12 s" becomes "12 s", a bare "pnpm test"
  gives its place to the folder.
- Containers and clusters: the subcommand and, for kubectl/helm/k9s, the context named on the line.
- git: the subcommand. ssh/mosh: the host; once the remote shell sets its own title (`me@host: ~/src`), the tab shows that title and
  "ssh · host" is only its shorter form. An agent over there turns a sign in that title too: the sign is left out (one that asks,
  ✋/⚠/?, stays), so the strip stands still (`ToolReading.still`). Editors and viewers: the file or page.

Where: the tab's leading glyph shows the tool's mark while the tab has no ring or disc (state marks say more and win), with a 0.2 s
cross-fade; with the Otomatik title way the tab is named by the tool, an agent's by its topic alone ("Fix login"; before the first
prompt "Claude Code"), and two tabs with the same title are told apart by their folders (`docs/v2/tabs.md`). The island and the
capsule show the mark before the words and the tool's sentence, and name the tab as the strip does; the resource card shows the
mark before the title and the state before the tab's age. All text from outside (titles, topics, notification bodies) goes
through `StatusText.sanitize` in `NotchModel` and the title rules; ToolKit cuts topics to 80 and questions to 160 characters.

### The topic

`ToolSense.topic(of:tool:folder:line:)` takes what an agent works on out of its terminal title. Claude Code writes a sign (✳ at
rest, a turning braille letter while it works) and the topic, about 25 letters and at most 40; the name given with `/rename` or
`--name` takes the topic's place; before the first prompt the title is "✳ Claude Code". Left out are the sign, the agent's own name
where it stands apart ("OC | Parser", "opencode: web"; "Claude Code hooks" is a topic), and what says nothing of the work: the
agent's name or its command line, a bare version number ("2.1.132", older versions of Claude Code), the folder's name or path, an
empty title. The others write more than topics into their titles, so for them a state ("Working…", "Action Required") and the name of
a folder above go too, and each part of a title with bars is looked at alone (Codex: "Fix login | web"; Gemini CLI: "Ready (web)").
Claude Code writes only the topic or the name its user gave: `/rename web` in `~/web/app` and "api | web" stay whole. When nothing is
left there is no topic, and the agent's name stays.

## Public API

```swift
var sense = ToolSense()                 // one per pane, 464 bytes
sense.handle(event)                     // every SideChannelEvent
sense.observe(ForegroundProbe.read(terminal: masterFD))   // while sense.wantsProbe
sense.count(screen: viewportText)       // while sense.wantsCounts, after the command ended: reads below the run's own line
sense.seen(); sense.seenWhileDone()
sense.current  -> ToolReading?          // the tool at work: .tool, .mark, .activity, .label, .topic, .stateWords, .sentence, .question, .asks
reading.titles(programTitle:)           // the tool's name; a remote shell's own title before it
reading.still(programTitle)             // that title without a turning sign
reading.detail(text)                    // a result's line without the command the headline names
sense.finished -> ToolReading?          // the last command that ended, with its counts
ToolRecognizer.match(commandLine:) -> ToolMatch?
ToolMarkLayer(side: 18).show(.claude, ink: color, animated: true)
ToolMarkImage.make(.tests, size: 16)    // template NSImage
IslandPicture.render(model, look: .card, plain: false)    // CGImage, no window
```

## Numbers

- Recognition cost (Apple M3 Max, from `CostAndWordsTests`): `ToolSense.handle` 0.51 µs per event in release, 1.76 µs in debug
  (26 400 recorded events); `ToolRecognizer.match` 2.7 µs per command line in release, 11.3 µs in debug; `ToolSense` 448 bytes per
  pane after the checker's fixes (it keeps the run's command line for the counts; test bound 512). These are the first measurement;
  after the fixes the debug run gave 2.7 µs per event and 13.9 µs per command line (one run, other builds on the machine). A 20 000-character command line is cut at 2 048 characters (test bound 5 ms). The probe is three system
  calls, at most three times per command.
- Test counts: one viewport read of the pane 60 ms after a test run ended (only the numbers are kept; the command line is kept in
  memory only to find its echo, never shown or logged).
- Marks: 15 (6 family marks, 9 own), coverage 0.12–0.31 at 13 and 16 pt; at 1x every mark has at least 19 pixels over half ink,
  at 2x at least 65 solid pixels; any two marks differ in more than 30 % of their ink at 13 pt 1x and 40 % at 16 pt 2x (intersection over union,
  `ToolMarksTests`).
- Strings: 19, English source and Turkish, two with plural variations.

## Pictures

`swift run tools-demo marks|tabs|topics|island PATH` draws them without a window (on a locked Mac too). Glass does not render off screen; the
pictures put a plate of the glass's tint in its place.

## Known problems and what was not seen

- Not seen on a real screen (the Mac was locked); the pictures are off-screen renders with glass stand-ins.
- No real agent was run. Titles, signs and notifications come from public descriptions; a live run used a fake `claude` shell
  function that prints a spinner title, "✳ Fix login" and a permission notification: the island said "Claude Code is working",
  "Claude Code is done", "Claude Code is waiting for you" with the question. In a later run (the bundled app, 2026-12-22) the title
  "✳ Fix the login form" made the tab "Fix the login form" with Claude Code's mark. Gemini, Codex, OpenCode, Cursor, Aider, Amp and Crush title
  formats may differ from what we expect; unknown titles leave the tool idle with its mark (it is still known by its command line).
- `pytest`, `git`, `top` (by command line and by process) were seen live; the others only in tests.
- The tool mark replaces the prompt only when the tab's status is idle; a busy agent with OSC 7501 shows the busy ring as before.
- Codex and several others ask through the bell or their own UI only; those questions are not seen as "waiting".
- The "✳ " title prefix still names Claude Code when a command we do not know sets such a title (a script printing "✳ deploy").
  It stays because a wrapper script that runs `claude` is known only by it: the process probe sees the script's shell there.
- Test counts need the echo of the command line on the screen or scrolled away; a prompt that rewrites the line (a transient
  prompt that shows something else) or a multi-line command with continuation prompts falls back to the whole screen.
- 1x displays and VoiceOver were not tried live. The tab's VoiceOver label is the title, with the agent's name
  before a topic.
- A session named after the folder its shell is in, or like a version number, has no topic for us: the tab says "Claude Code".
- While an agent works its tab shows the turning ring in the mark's place (above); the tip and VoiceOver still name the agent.
