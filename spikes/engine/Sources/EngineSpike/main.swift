// Engine spike: an accessory app with one non-activating NSPanel hosting libghostty surfaces
// (one per tab, only the active one visible). Driven by `ctl engine <cmd> [arg]`; never registers
// a global hot key and never activates itself.
//
// Commands: show [key] | hide | toggle | quit | tabs N | tab I | type TEXT | theme NAME |
//           opacity V | mem | frame x,y,w,h | rect | bench PATH | backdrop on|off|RRGGBB |
//           status | query7501 OUTFILE

import AppKit
import EngineKit
import Foundation
import PtyKit
import SideChannel

setvbuf(stdout, nil, _IOLBF, 0)

final class EnginePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class SpikeApp: NSObject, NSApplicationDelegate {
    let started = ContinuousClock.now
    var panel: EnginePanel!
    var backdrop: NSPanel!
    var backdropOn = false
    var tabs: [EngineTab] = []
    var active = 0
    var theme = EngineTheme.black
    var opacity = 1.0
    var bench: Bench?

    struct Bench {
        var path: String
        var sent: ContinuousClock.Instant
        var commandStart: ContinuousClock.Instant?
        var startBytes: UInt64 = 0
    }

    func log(_ text: String) {
        let elapsed = ContinuousClock.now - started
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "[%8.3f] ", seconds) + text)
    }

    func applicationDidFinishLaunching(_: Notification) {
        let args = CommandLine.arguments
        if let index = args.firstIndex(of: "--theme"), index + 1 < args.count,
           let named = EngineTheme.all.first(where: { $0.name == args[index + 1] }) { theme = named }
        if let index = args.firstIndex(of: "--opacity"), index + 1 < args.count, let value = Double(args[index + 1]) { opacity = value }
        log("engine spike pid=\(getpid()) hotkey=none (agent mode) theme=\(theme.name) opacity=\(opacity)")

        let frame = NSRect(x: 200, y: 200, width: 900, height: 520)
        panel = EnginePanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        let content = NSView(frame: NSRect(origin: .zero, size: frame.size))
        content.wantsLayer = true
        content.autoresizesSubviews = true
        panel.contentView = content

        backdrop = NSPanel(contentRect: frame.insetBy(dx: -20, dy: -20), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backdrop.level = .floating
        backdrop.ignoresMouseEvents = true
        backdrop.backgroundColor = .white
        backdrop.isOpaque = true
        backdrop.hasShadow = false
        backdrop.isReleasedWhenClosed = false

        let initialTabs = args.firstIndex(of: "--tabs").flatMap { Int(args[$0 + 1]) } ?? 1
        setTabCount(initialTabs)

        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("works.halil.terminal.ctl"), object: "engine", queue: .main
        ) { [weak self] note in
            let cmd = note.userInfo?["cmd"] as? String ?? ""
            let arg = note.userInfo?["arg"] as? String ?? ""
            MainActor.assumeIsolated { self?.handle(cmd: cmd, arg: arg) }
        }
        log("ready: listening for works.halil.terminal.ctl object=engine")
    }

    var terminalController: TerminalControllerBox!

    func setTabCount(_ count: Int) {
        if terminalController == nil {
            terminalController = TerminalControllerBox(EngineAppearance.makeController(theme: theme, opacity: opacity))
        }
        while tabs.count > max(1, count) {
            let tab = tabs.removeLast()
            tab.close()
        }
        while tabs.count < max(1, count) {
            do {
                let integration = try ZshIntegration.install(in: ZshIntegration.defaultDirectory)
                let launch = ShellLaunch.loginZsh(integrationDirectory: integration)
                let tab = try EngineTab(controller: terminalController.controller, launch: launch)
                let number = tabs.count
                tab.onEvent = { [weak self] event in self?.handleEvent(event, tab: number) }
                tab.onEngineCallback = { [weak self] text in self?.log("tab\(number) ghostty: \(text)") }
                tab.onExit = { [weak self] code in self?.log("tab\(number) shell exited code=\(code)") }
                tab.view.frame = panel.contentView!.bounds
                tab.view.autoresizingMask = [.width, .height]
                panel.contentView!.addSubview(tab.view)
                tabs.append(tab)
                log("tab\(number) spawned pid=\(tab.pty.pid)")
            } catch {
                log("tab spawn failed: \(error)")
                return
            }
        }
        active = min(active, tabs.count - 1)
        applyVisibility()
    }

    func applyVisibility() {
        for (index, tab) in tabs.enumerated() {
            let visible = index == active
            tab.view.isHidden = !visible
            // Nothing renders (and libghostty frees its GPU memory) while the panel is hidden.
            tab.isSurfaceVisible = visible && panel.isVisible
        }
    }

    func handleEvent(_ event: SideChannelEvent, tab: Int) {
        log("tab\(tab) scanner: \(event)")
        guard tab == active, var bench else { return }
        switch event {
        case .semanticPrompt(.commandStart):
            bench.commandStart = .now
            bench.startBytes = tabs[active].bytesForwarded
            self.bench = bench
        case .semanticPrompt(.commandEnd):
            let ptyDone = ContinuousClock.now
            let session = tabs[active].session
            let bytes = tabs[active].bytesForwarded - bench.startBytes
            let start = bench.commandStart ?? bench.sent
            let path = bench.path
            DispatchQueue.global().async {
                let drained = session.waitForPendingOutput()
                DispatchQueue.main.async { [self] in
                    let parsed = ContinuousClock.now
                    log("bench \(path): bytes=\(bytes) ptyDone=\(ptyDone - start) parsedDone=\(parsed - start) drained=\(drained) MB/s=\(String(format: "%.1f", Double(bytes) / 1_048_576 / seconds(parsed - start)))")
                    if let memory = ProcessMemory.current() { log("bench mem rss=\(memory.residentBytes >> 20)MB footprint=\(memory.physFootprintBytes >> 20)MB") }
                    self.bench = nil
                }
            }
        default: break
        }
    }

    func seconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }

    func screenRect() -> String {
        // screencapture -R wants points with a top-left origin on the main display.
        let frame = panel.frame
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        return "\(Int(frame.minX)),\(Int(mainHeight - frame.maxY)),\(Int(frame.width)),\(Int(frame.height))"
    }

    func handle(cmd: String, arg: String) {
        log("ctl \(cmd) \(arg)")
        switch cmd {
        case "show":
            if backdropOn { backdrop.orderFrontRegardless() }
            panel.orderFrontRegardless() // non-activating panel: our app does not activate
            if arg == "key" { panel.makeKey() } // owner tests only: takes keyboard focus
            tabs[active].view.window?.makeFirstResponder(tabs[active].view)
            applyVisibility()
            log("shown rect=\(screenRect()) key=\(panel.isKeyWindow) appActive=\(NSApp.isActive)")
        case "hide":
            panel.orderOut(nil)
            backdrop.orderOut(nil)
            applyVisibility()
        case "toggle":
            handle(cmd: panel.isVisible ? "hide" : "show", arg: arg)
        case "quit":
            for tab in tabs { tab.close() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NSApp.terminate(nil) }
        case "tabs":
            setTabCount(Int(arg) ?? 1)
            log("tabs=\(tabs.count) active=\(active)")
        case "tab":
            active = max(0, min(tabs.count - 1, Int(arg) ?? 0))
            applyVisibility()
            log("active=\(active)")
        case "key":
            let key: EngineTab.PromptKey? = switch arg {
            case "enter": .enter
            case "escape": .escape
            case "up": .up
            case "down": .down
            default: Int(arg).map { .digit($0) }
            }
            log("key \(arg) sent=\(key.map { tabs[active].press($0) } ?? false)")
        case "type":
            tabs[active].sendRaw(unescape(arg))
        case "theme":
            guard let named = EngineTheme.all.first(where: { $0.name == arg }) else { log("unknown theme"); return }
            theme = named
            log("theme applied=\(EngineAppearance.apply(theme: named, to: terminalController.controller))")
        case "opacity":
            opacity = Double(arg) ?? opacity
            log("opacity applied=\(EngineAppearance.apply(opacity: opacity, to: terminalController.controller)) value=\(opacity)")
        case "mem":
            if let memory = ProcessMemory.current() {
                log("mem tabs=\(tabs.count) rss=\(memory.residentBytes) footprint=\(memory.physFootprintBytes) (\(memory.residentBytes >> 20)MB / \(memory.physFootprintBytes >> 20)MB)")
            }
        case "frame":
            let parts = arg.split(separator: ",").compactMap { Double($0) }
            if parts.count == 4 {
                let rect = NSRect(x: parts[0], y: parts[1], width: parts[2], height: parts[3])
                panel.setFrame(rect, display: true)
                backdrop.setFrame(rect.insetBy(dx: -20, dy: -20), display: true)
            }
            log("rect=\(screenRect())")
        case "rect":
            log("rect=\(screenRect())")
        case "bench":
            bench = Bench(path: arg, sent: .now)
            tabs[active].sendRaw(Array("cat '\(arg)'\r".utf8))
        case "backdrop":
            switch arg {
            case "off": backdropOn = false; backdrop.orderOut(nil)
            case "on": backdropOn = true
            default:
                backdropOn = true
                if let value = UInt32(arg, radix: 16) {
                    backdrop.backgroundColor = NSColor(
                        srgbRed: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255,
                        blue: CGFloat(value & 0xFF) / 255, alpha: 1
                    )
                }
            }
            if backdropOn, panel.isVisible { backdrop.order(.below, relativeTo: panel.windowNumber) }
        case "status":
            let tab = tabs[active]
            log("status records=\(tab.statusStore.records.mapValues { "\($0.report.state.rawValue) kind=\($0.report.kind?.rawValue ?? "-") msg=\($0.report.message ?? "-")" }) cwd=\(tab.workingDirectory ?? "-") lastExit=\(tab.lastExitCode.map(String.init) ?? "-")")
        case "query7501":
            // Asks the terminal (us + libghostty) for 7501 support and DA1, records every reply byte.
            let out = arg.isEmpty ? "/tmp/mt-query7501.txt" : arg
            let script = "stty -echo -icanon min 0 time 10; printf '\\033]7501;?\\033\\\\\\033[c'; r=$(dd bs=1 count=600 2>/dev/null); stty sane; print -r -- ${(V)r} > '\(out)'\r"
            tabs[active].sendRaw(Array(script.utf8))
        default:
            log("unknown command")
        }
    }

    func unescape(_ text: String) -> [UInt8] {
        var out: [UInt8] = []
        var iterator = Array(text.utf8).makeIterator()
        while let byte = iterator.next() {
            guard byte == 0x5C, let next = iterator.next() else { out.append(byte); continue }
            switch next {
            case 0x72: out.append(0x0D)
            case 0x6E: out.append(0x0A)
            case 0x65: out.append(0x1B)
            case 0x74: out.append(0x09)
            default: out.append(next)
            }
        }
        return out
    }
}

/// Keeps the controller type out of the app's stored properties (one shared ghostty app).
@MainActor
final class TerminalControllerBox {
    let controller: EngineKitController
    init(_ controller: EngineKitController) { self.controller = controller }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = MainActor.assumeIsolated { SpikeApp() }
app.delegate = delegate
app.run()
