// panel-spike: M0 panel lane test app. Accessory app, never activates, never registers a hot key.
// Driven only through the ctl channel: `ctl panel <cmd> [arg]` (distributed notification
// "works.halil.terminal.ctl", object "panel"). Every command is logged to stdout.
import AppKit
import ApplicationServices
import PanelKit

setlinebuf(stdout)

@MainActor
final class SpikeApp: NSObject, NSApplicationDelegate {
    let t0 = CACurrentMediaTime()
    let statePath: String
    let placeholder = PlaceholderTerminalView()
    var controller: BodyPanelController!
    let backplate = BackplatePanel()
    var backplateKind: BackplatePanel.Kind = .off
    var backplateImage: String?
    var loopRemaining = 0
    var loopMakesKey = false

    init(args: [String]) {
        var state = "/tmp/panel-spike-state.json"
        if let i = args.firstIndex(of: "--state"), i + 1 < args.count { state = args[i + 1] }
        statePath = state
        super.init()
    }

    func log(_ s: String) {
        print(String(format: "[%8.3f] ", CACurrentMediaTime() - t0) + s)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller = BodyPanelController(content: placeholder)
        controller.log = { [weak self] in self?.log($0) }
        controller.onSettled = { [weak self] shown in self?.settled(shown) }
        placeholder.onKeyEvent = { [weak self] e in
            self?.log("key event type=\(e.type.rawValue) keyCode=\(e.keyCode) chars=\(e.characters ?? "") flags=\(e.modifierFlags.rawValue)")
        }
        let c = controller.sheet.chrome
        c.onNewTab = { [weak self] in self?.log("chrome: + (new tab)") }
        c.onSplit = { [weak self] in self?.log("chrome: split") }
        c.onSettings = { [weak self] in self?.log("chrome: settings") }
        c.tabStrip.onSelect = { [weak self] i in self?.log("chrome: tab \(i)") }

        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--backdrop"), i + 1 < args.count, let m = BackdropMode(rawValue: args[i + 1]) {
            controller.sheet.requestedMode = m
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(onCtl(_:)), name: Notification.Name("works.halil.terminal.ctl"),
            object: "panel", suspensionBehavior: .deliverImmediately)
        let front = NSWorkspace.shared.frontmostApplication
        log("ready pid=\(getpid()) policy=accessory hotkey=none frontmost=\(front?.bundleIdentifier ?? "?") appActive=\(NSApp.isActive) fira=\(placeholder.usesFiraCode) font=\(placeholder.font.fontName) cell=\(placeholder.cellWidth)x\(placeholder.cellHeight) glassTint=\(UserDefaults.standard.object(forKey: "NSGlassTintAmount") ?? "unset") AXTrusted=\(AXIsProcessTrusted())")
        for (i, s) in NSScreen.screens.enumerated() {
            let g = ScreenGeometry(screen: s)
            log("screen \(i) \(g.name) frame=\(g.frame) visible=\(s.visibleFrame) safeTop=\(s.safeAreaInsets.top) menuBar=\(g.menuBarHeight) notch=\(g.notchRect.map { "\($0)" } ?? "none") maxFPS=\(g.maxFPS) mainScreen=\(s == NSScreen.main)")
        }
        writeState()
    }

    func logScreens() {
        for (i, s) in NSScreen.screens.enumerated() {
            log("screen \(i) \(s.localizedName) frame=\(s.frame) visible=\(s.visibleFrame) safeTop=\(s.safeAreaInsets.top) main=\(s == NSScreen.main) pointer=\(NSMouseInRect(NSEvent.mouseLocation, s.frame, false))")
        }
    }

    func settled(_ shown: Bool) {
        log(shown ? "settled shown key=\(controller.panel.isKeyWindow)" : "settled hidden")
        if loopRemaining > 0 {
            if shown {
                controller.hide()
            } else {
                loopRemaining -= 1
                if loopRemaining > 0 { controller.show(makeKey: loopMakesKey) } else { log("loop done") }
            }
        }
        writeState()
    }

    @objc func onCtl(_ n: Notification) {
        let cmd = n.userInfo?["cmd"] as? String ?? ""
        let arg = (n.userInfo?["arg"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        log("ctl \(cmd) \(arg)")
        handle(cmd, arg)
        writeState()
    }

    func frontmost() -> String {
        let f = NSWorkspace.shared.frontmostApplication
        return "\(f?.bundleIdentifier ?? "?")(\(f?.processIdentifier ?? 0))"
    }

    func q4Snapshot(_ tag: String) {
        let p = controller.panel
        log("q4 \(tag): frontmost=\(frontmost()) ourPid=\(getpid()) appActive=\(NSApp.isActive) panelKey=\(p.isKeyWindow) keyWindowIsPanel=\(NSApp.keyWindow === p) firstResponder=\(p.firstResponder.map { String(describing: type(of: $0)) } ?? "nil") firstResponderIsTerminal=\(p.firstResponder === placeholder) level=\(p.level.rawValue) visible=\(p.isVisible)")
    }

    func handle(_ cmd: String, _ arg: String) {
        switch cmd {
        case "show":
            q4Snapshot("before-show")
            controller.show(makeKey: arg != "nokey")
            q4Snapshot("after-show-call")
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(400))
                self.q4Snapshot("after-show+400ms")
                self.placeBackplate()
                self.writeState()
            }
        case "hide":
            controller.hide()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(400))
                self.q4Snapshot("after-hide+400ms")
            }
        case "toggle":
            controller.toggle()
        case "quit":
            placeholder.setScrolling(false)
            controller.panel.orderOut(nil)
            backplate.orderOut(nil)
            writeState()
            log("bye")
            NSApp.terminate(nil)
        case "backdrop":
            if let m = BackdropMode(rawValue: arg) { controller.sheet.requestedMode = m } else { log("unknown backdrop \(arg)") }
        case "material":
            let map: [String: NSVisualEffectView.Material] = [
                "under": .underWindowBackground, "hud": .hudWindow, "sidebar": .sidebar, "menu": .menu,
                "popover": .popover, "window": .windowBackground, "fullscreen": .fullScreenUI, "header": .headerView,
                "sheet": .sheet, "titlebar": .titlebar, "content": .contentBackground,
            ]
            if let m = map[arg] { controller.sheet.vevMaterial = m } else { log("unknown material \(arg)") }
        case "glassstyle":
            controller.sheet.glassStyle = arg == "clear" ? .clear : .regular
        case "opacity":
            if let v = Double(arg) { controller.sheet.opacity = CGFloat(v) }
        case "preset":
            if let p = PanelPreset(rawValue: arg) { controller.preset = p; placeBackplate() }
        case "screen":
            controller.forcedScreenIndex = Int(arg)
            if controller.isVisible {
                controller.relayout(on: controller.targetScreen())
                placeBackplate()
            }
        case "key":
            if arg == "0" {
                // non-key: give keyboard focus back to the frontmost app, keep the sheet on screen
                controller.panel.orderOut(nil)
                controller.panel.orderFrontRegardless()
            } else {
                controller.panel.makeKeyAndOrderFront(nil)
                controller.panel.makeFirstResponder(placeholder)
            }
            placeBackplate()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                self.q4Snapshot("after-key-\(arg)")
                self.writeState()
            }
        case "backplate":
            let parts = arg.split(separator: " ", maxSplits: 1).map(String.init)
            backplateKind = BackplatePanel.Kind(rawValue: parts.first ?? "off") ?? .off
            backplateImage = parts.count > 1 ? parts[1] : nil
            placeBackplate()
        case "scroll":
            placeholder.setScrolling(arg == "1")
        case "anim":
            controller.animationStyle = AnimationStyle(rawValue: arg) ?? .transform
        case "animscale":
            controller.animationScale = Double(arg) ?? 1
        case "freeze":
            controller.freeze(Double(arg) ?? 0.5)
            placeBackplate()
        case "fps":
            if arg == "default" {
                controller.frameRateRange = nil
            } else {
                let v = arg.split(separator: ",").compactMap { Float($0) }
                if v.count == 3 { controller.frameRateRange = CAFrameRateRange(minimum: v[0], maximum: v[1], preferred: v[2]) }
            }
        case "a11y":
            let parts = arg.split(separator: " ").map(String.init)
            guard parts.count == 2 else { return }
            let v: Bool? = parts[1] == "auto" ? nil : parts[1] == "1"
            switch parts[0] {
            case "rt": controller.sheet.reduceTransparencyOverride = v
            case "ic": controller.sheet.increaseContrastOverride = v
            case "rm": controller.reduceMotionOverride = v
            default: break
            }
        case "tab":
            controller.sheet.chrome.tabStrip.select(Int(arg) ?? 0)
        case "posmenu":
            controller.sheet.chrome.setPositionMenu(open: arg == "1")
        case "loop":
            // loop <n> [key]: n show/hide cycles; "key" also takes keyboard focus each time, like a real show
            let parts = arg.split(separator: " ").map(String.init)
            loopRemaining = Int(parts.first ?? "") ?? 10
            loopMakesKey = parts.count > 1 && parts[1] == "key"
            controller.show(makeKey: loopMakesKey)
        case "keytest":
            keyTest()
        case "q4":
            q4Snapshot("probe")
        case "shadow":
            controller.wantsShadow = arg != "off"
        case "screens":
            logScreens()
        case "state":
            break
        default:
            log("unknown command \(cmd)")
        }
    }

    func placeBackplate() {
        guard backplateKind != .off else { backplate.orderOut(nil); return }
        let wf = controller.panel.frame
        guard let screen = controller.geometry?.frame else { return }
        let cover = wf.insetBy(dx: -60, dy: -60).intersection(screen)
        backplate.set(kind: backplateKind, imagePath: backplateImage, cover: cover, below: controller.panel)
    }

    /// Q4: post synthetic key events only while our panel is key (AX trust is checked, never requested).
    func keyTest() {
        let p = controller.panel
        guard p.isVisible, p.isKeyWindow, NSApp.keyWindow === p, p.firstResponder === placeholder else {
            log("keytest: skipped, panel is not key")
            return
        }
        let ax = AXIsProcessTrusted()
        let post = CGPreflightPostEventAccess()
        log("keytest: AXIsProcessTrusted=\(ax) CGPreflightPostEventAccess=\(post) frontmost=\(frontmost())")
        guard ax || post else { log("keytest: not trusted, skipping synthetic events"); return }
        placeholder.resetKeyCounters()
        let src = CGEventSource(stateID: .hidSystemState)
        // Step 1: a bare Shift press (flagsChanged) is harmless wherever it lands.
        let d = CGEvent(keyboardEventSource: src, virtualKey: 56, keyDown: true)
        d?.flags = .maskShift
        d?.post(tap: .cghidEventTap)
        let u = CGEvent(keyboardEventSource: src, virtualKey: 56, keyDown: false)
        u?.flags = []
        u?.post(tap: .cghidEventTap)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            let fc = self.placeholder.flagsChangedCount
            self.log("keytest: flagsChanged reached our view: \(fc)")
            // Step 2: characters only if step 1 proved the keyboard focus is ours and we are still key.
            guard fc > 0, p.isKeyWindow, NSApp.keyWindow === p else {
                self.log("keytest: not posting characters")
                return
            }
            for code: CGKeyCode in [46, 29] {  // "m", "0"
                CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true)?.post(tap: .cghidEventTap)
                CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)?.post(tap: .cghidEventTap)
            }
            try? await Task.sleep(for: .milliseconds(300))
            self.log("keytest: keyDown reached our view: \(self.placeholder.keyDownCount) typed=\"\(self.placeholder.typed)\" frontmost=\(self.frontmost()) appActive=\(NSApp.isActive)")
            self.writeState()
        }
    }

    func writeState() {
        var d = controller.stateDictionary()
        d["pid"] = Int(getpid())
        d["frontmost"] = frontmost()
        d["glassTint"] = UserDefaults.standard.object(forKey: "NSGlassTintAmount") ?? NSNull()
        d["axTrusted"] = AXIsProcessTrusted()
        d["backplate"] = backplateKind.rawValue
        d["loopRemaining"] = loopRemaining
        d["t"] = CACurrentMediaTime() - t0
        do {
            let data = try JSONSerialization.data(withJSONObject: d, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: URL(fileURLWithPath: statePath), options: .atomic)
        } catch {
            log("state write failed: \(error)")
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = SpikeApp(args: CommandLine.arguments)
app.delegate = delegate
app.run()
