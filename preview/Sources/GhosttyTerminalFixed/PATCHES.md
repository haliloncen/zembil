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
5. **No drawing on the main thread.** Upstream draws every frame twice: once on the surface's own render thread and once more
   from a main-thread display link with `ghostty_surface_draw`, which waits for the GPU (`waitUntilCompleted`).
   `Surface/TerminalSurfaceCoordinator.swift`: `requestImmediateTick`, `requestWakeupTick`, `holdDisplayLinkForScroll` and
   `renderImmediately` only ask the render thread for a frame (`requestRender` → `ghostty_surface_refresh`), and the
   surface learns its display (`displayID`, `TerminalSurface.setDisplayID`) so that this thread paces itself.
   `Platform/AppKit/AppTerminalView+Lifecycle.swift`: `needsDisplayOnBoundsChange` of Ghostty's layer is off, because
   that too drew synchronously on every change of size. The layer keeps its old contents at the top left, unscaled, until
   the new frame arrives. `TerminalSurfaceCoordinator.drawsOnMainThread` (or `MACTERM_MAIN_THREAD_DRAWS=1`) brings
   upstream's behaviour back for measurements. Numbers: `docs/v2/body.md`.
6. **Grid metrics.** New file `Platform/AppKit/AppTerminalView+Grid.swift`: the live grid, the cell size in pixels and a callback
   for changes of the cell size, so that the host can size its window to whole cells. Additive.

7. **Reading cells.** New file `Platform/AppKit/AppTerminalView+ReadText.swift`: text between two visible cells through
   `ghostty_surface_read_text` (does not touch the selection), the cell under a point, a cell's frame, whether there is a
   selection and its text (read, never copied). Used by SmartKit to find paths and links under ⌘. Additive.

8. **Languages.** `Resources/Localization/{nl,pl,uk,sv,cs}.lproj/Localizable.strings` with upstream's five words (Copy,
   Open Link, Paste, Select, Select All), so that this bundle, like every other in Zembil.app, has the 20 languages
   Zembil ships (docs/v2/i18n.md). Upstream's own folders stay as they are. Additive.

9. **Scrolled back.** New file `Platform/AppKit/AppTerminalView+Scroll.swift`: whether the viewport is above the newest
   line (`isScrolledBack`, from the same engine position the smooth scrolling reads). The notch's sounds treat a pane
   scrolled away as one the user is not looking at (feat/v2-sounds, docs/v2/sounds.md). Additive.

10. **⌘V of a picture.** Upstream's ⌘V asks the pasteboard for text only; with a picture alone it finds none, the binding
   (performable) counts as not done and ⌘V goes on to the program as a key (nothing, or `ESC [118;9u` under the kitty
   keyboard protocol). Claude Code reads pictures itself on its own key, Ctrl+V. The host may now name a key to press
   instead: `AppTerminalView.keyForPasteWithoutText` (the host's answer, given the pasteboard) and `pasteboard` (the one
   ⌘V and copying use, `.general` by default; tests give a private one). `InMemory/TerminalCallbackBridge.swift`: the
   pasteboard, `userInputDepth` (above zero only inside `keyDown` and `paste(_:)`, `asUserInput`), the answer and
   `pressKey`. `Controller/TerminalController+Callbacks.swift`, read callback: when the standard pasteboard has no text,
   the read is the user's own paste and the host names a key, the request is completed empty (writes nothing, counts as
   done) and the key is pressed through `sendKey` on the main run loop's next pass
   (`Platform/Shared/TerminalMainActor.swift`, `terminalRunOnMainRunLoopNextPass`). A program's OSC 52 read comes through
   the same callback but from the engine's tick, never inside key handling, so it can never press a key. The write callback
   and the text reading use the bridge's pasteboard. `Platform/Shared/TerminalPasteboardContent.swift`:
   `holdsImageWithoutText`. Text, files and bracketed paste are upstream's, byte for byte. Why and the evidence:
   `docs/v2/paste.md`.

11. **The screen for restored tabs.** New file `Platform/AppKit/AppTerminalView+Screen.swift`: `performEngineAction(_:)`
    runs a binding action on the surface (`ghostty_surface_binding_action`), and `readScreenText()` reads the whole screen,
    scrollback included, as plain text (`ghostty_surface_read_text` from the SCREEN's top left to its bottom right). EngineKit
    uses the first for `write_screen_file:open,vt` (the screen with its colours as VT, in a file the engine hands over as a
    link that is taken and never opened) and the second as its fallback (feat/session-restore, docs/v2/tabs.md, "Restoring
    tabs"). Additive.

12. **A program copies.** `Controller/TerminalController+Callbacks.swift`, write callback: after the host allowed a confirmed
    write, only the text it was shown goes to the pasteboard, not the other kinds of the same request (docs/v2/paste.md,
    "Programs and the clipboard").

Tests: `Tests/GhosttyTerminalFixedTests/WakeupNeverInlineTests.swift`, `ConfirmedCopyTests.swift`; reading cells through `Tests/SmartBenchTests`; ⌘V of a
picture in `Tests/SmartBenchTests/ImagePasteTests.swift`; the screen through `Tests/EngineKitTests`.

## Upgrading

Copy the new tag's `Sources/GhosttyTerminal` over this folder (minus `Platform/UIKit`), re-apply
the twelve patches, bump both exact pins in `Package.swift`. Drop the copy once upstream fixes #128.
