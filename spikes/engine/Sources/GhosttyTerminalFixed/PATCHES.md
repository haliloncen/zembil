# GhosttyTerminalFixed

`Sources/GhosttyTerminal` of [libghostty-spm](https://github.com/Lakr233/libghostty-spm) at tag
`2.2.2026121401` (MIT, `LICENSE-libghostty-spm`), copied without `Platform/UIKit` (every file
there is behind `#if canImport(UIKit)`). It links the prebuilt `GhosttyKit` product of the same
exact tag (binary `upstream.e92100b9874c`, Ghostty commit `e92100b9874c33aa8a1d6b27304a19758ca42e04`).

Why a copy: the wakeup callback that issue #128 is about is a module-level function the wrapper
passes to `ghostty_app_new`; a host cannot replace it from outside the module.

## Patches (all marked `mac-terminal patch` in the source)

1. **#128 main-thread self-deadlock.** `Controller/TerminalController+Callbacks.swift`,
   `terminalControllerWakeupCallback`: the `Thread.isMainThread` branch that ran
   `controller.handleWakeup()` (and so `ghostty_app_tick`) inline is gone. Every wakeup goes
   through `TerminalWakeupGate.schedule`, which queues at most one tick on a later main-queue
   turn and releases the gate before the tick runs, so a wakeup during the tick schedules the
   next one. Same direction as the fix linked from the issue
   (amine-kacem-dev/libghostty-spm@5a43f781), re-applied by hand to this tag.
2. `Controller/TerminalController.swift`: `TerminalWakeupGate.schedule(enqueue:perform:)` added.
3. Same file as 1: surface close and the clipboard confirmation callbacks use
   `terminalRunOnMainNextTurn` instead of `terminalRunOnMain`, so they never free a surface or
   open UI inside the draw or tick that reported them.
4. `Configuration/GhosttyRuntimeResources.swift`: the resource bundle lookup looks for
   `*_GhosttyTerminalFixed.bundle` (the target was renamed).

Tests: `Tests/GhosttyTerminalFixedTests/WakeupNeverInlineTests.swift`.

## Upgrading

Copy the new tag's `Sources/GhosttyTerminal` over this folder (minus `Platform/UIKit`), re-apply
the four patches, bump both exact pins in `Package.swift`. Drop the copy once upstream fixes #128.
