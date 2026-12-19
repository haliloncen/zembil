//
//  AppTerminalView.swift
//  libghostty-spm
//
//  Created by Lakr233 on 2026/3/16.
//

#if !canImport(UIKit) && canImport(AppKit)
    import AppKit
    import CoreGraphics
    import DisplayLink
    import Foundation
    import GhosttyKit
    import Metal
    import QuartzCore

    @MainActor
    open class AppTerminalView: NSView {
        let core = TerminalSurfaceCoordinator()
        lazy var inputHandler = TerminalKeyEventHandler(view: self)

        var markedTextState = TerminalMarkedTextState()
        var accumulatedTexts: [String]?
        var lastPerformKeyEvent: TimeInterval?
        var pointer = PointerSelectionState()
        var focusBridge = FocusBridgeState()
        var directTouch = DirectTouchState()

        /// Whether files (paths, staged images) drop here; true by default.
        public var acceptsFileDrops = true

        /// mac-terminal patch (image paste): the pasteboard ⌘V pastes from and a copy goes to. The general one; tests
        /// hand the view a private, named pasteboard so that they never read or write the user's clipboard.
        public var pasteboard: NSPasteboard {
            get { core.bridge.pasteboard }
            set { core.bridge.pasteboard = newValue }
        }

        /// mac-terminal patch (image paste): what ⌘V or Paste does when the pasteboard holds nothing a paste would type
        /// (a screenshot copied to the clipboard). Ghostty pastes nothing then, and ⌘V goes on to the program as a key.
        /// A host that knows the program in front reads the pasteboard itself on a key of its own returns that key
        /// (Claude Code's Ctrl+V); it is pressed instead, on the key path, so its bytes are exactly the key's. Nil, or a
        /// nil answer, keeps Ghostty's way. Asked only for the user's own paste, never for a program's clipboard read.
        public var keyForPasteWithoutText: ((NSPasteboard) -> TerminalKeyPress?)? {
            get { core.bridge.keyForPasteWithoutText }
            set { core.bridge.keyForPasteWithoutText = newValue }
        }

        /// Runs `body` as the user's own input: a clipboard read the engine makes meanwhile is the user's paste.
        func asUserInput(_ body: () -> Void) {
            core.bridge.userInputDepth += 1
            defer { core.bridge.userInputDepth -= 1 }
            body()
        }

        open weak var delegate: (any TerminalSurfaceViewDelegate)? {
            get { core.delegate }
            set { core.delegate = newValue }
        }

        open var controller: TerminalController? {
            get { core.controller }
            set { core.controller = newValue }
        }

        open var configuration: TerminalSurfaceOptions {
            get { core.configuration }
            set { core.configuration = newValue }
        }

        open func setSurfaceVisible(_ visible: Bool) {
            core.setDisplayVisible(visible)
        }

        /// Adjusts this surface's resize coalescing window without rebuilding
        /// it; pass `nil` to fall back to `TerminalSurfaceOptions.resizeThrottleMilliseconds`.
        open func setResizeThrottle(milliseconds: Double?) {
            core.resizeThrottleInterval = milliseconds.map { max(0, $0) / 1000 }
        }

        var surface: TerminalSurface? {
            core.surface
        }

        override public init(frame: NSRect) {
            super.init(frame: frame)
            commonInit()
        }

        @available(*, unavailable)
        public required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        func commonInit() {
            wantsLayer = true

            let metal = CAMetalLayer()
            metal.device = MTLCreateSystemDefaultDevice()
            metal.pixelFormat = .bgra8Unorm
            metal.framebufferOnly = true
            metal.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            metal.isOpaque = false
            metal.backgroundColor = NSColor.clear.cgColor
            layer = metal

            setupTrackingArea()
            registerForDraggedTypes(Self.dropTypes)
            core.bridge.pressKey = { [weak self] press in _ = self?.sendKey(press) }
            setupDirectTouchInput()

            core.isAttached = { [weak self] in self?.window != nil }
            core.displayLinkContext = .view(self)
            core.wakeupSkipsDraw = { [weak self] in self?.directTouchIsScrolling ?? false }
            core.scaleFactor = { [weak self] in self?.currentScaleFactor() ?? 2.0 }
            core.viewSize = { [weak self] in
                guard let self else { return (0, 0) }
                return (bounds.width, bounds.height)
            }
            core.platformSetup = { [weak self] config in
                guard let self else { return }
                config.platform_tag = GHOSTTY_PLATFORM_MACOS
                config.platform = ghostty_platform_u(
                    macos: ghostty_platform_macos_s(
                        nsview: Unmanaged.passUnretained(self).toOpaque(),
                    ),
                )
            }
            core.onMetricsUpdate = { [weak self] in self?.updateMetalLayerMetrics() }
            core.onPostRender = { [weak self] in self?.enforceMetalLayerScale() }
            // mac-terminal patch (main-thread draws)
            core.displayID = { [weak self] in
                (self?.window?.screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
            }
        }

        /// Offers Copy whenever Ghostty has a selection (matching upstream).
        open func selectionMenuPoint(at point: CGPoint) -> CGPoint? {
            let hasSelection = surface?.hasSelection() == true
            TerminalDebugLog.log(
                .input,
                "selection menu \(hasSelection ? "hit" : "miss") point=\(String(format: "%.2fx%.2f", point.x, point.y))",
            )
            return hasSelection ? point : nil
        }

        open func selectionContextMenu() -> NSMenu {
            let menu = NSMenu()
            let copyItem = NSMenuItem(
                title: String(localized: "Copy", bundle: .ghosttyTerminal),
                action: #selector(copy(_:)),
                keyEquivalent: "",
            )
            copyItem.target = self
            menu.addItem(copyItem)
            return menu
        }

        @discardableResult
        open func copySelectedTextToPasteboard() -> Bool {
            guard surface?.hasSelection() == true,
                  surface?.performBindingAction("copy_to_clipboard") == true
            else { return false }
            TerminalDebugLog.log(.input, "selection copied to clipboard")
            return true
        }

        /// Renders the view into an image via `cacheDisplay`. Best-effort on
        /// AppKit: a Metal layer's presented frame may not be included.
        public func snapshotImage() -> NSImage? {
            guard bounds.width > 0, bounds.height > 0,
                  let representation = bitmapImageRepForCachingDisplay(in: bounds)
            else { return nil }
            cacheDisplay(in: bounds, to: representation)
            let image = NSImage(size: bounds.size)
            image.addRepresentation(representation)
            return image
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }
    }
#endif
