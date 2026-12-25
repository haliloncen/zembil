// The settings window alone, with every callback logged (docs/v2/settingswindow.md). The panel's settings surface this
// demo showed over a drawn terminal is retired (feat/v2-settings-window); the window is the settings now.
//
//   settings-demo [--ctl-target NAME]   stays in the background until `ctl settings show` (`ctl NAME show`)
//   ctl settings show | hide | quit | state | ax | reset
//   ctl settings section NAME|1-9    theme ID | position ust|orta|tam | backdrop glass|blur|opaque
//   ctl settings opacity 0.6 | mascot ID|none   notch on|off
//   ctl settings click X Y | double X Y | press X Y | move X Y | release | drag X1 Y1 X2 Y2 [ms]
//   ctl settings hover X Y | hover off | wheel X Y DX DY | key CODE [mods] | type TEXT | record CODE MODS | hold MODS
//   ctl settings rm on|off|auto | ic on|off|auto
//   ctl settings watch | unwatch NAME (late frames in between)
//   ctl settings export PATH | import PATH | apply | cancel | undo | transfer   (settings files; no save or open panel)
//   ctl settings offshow (the window far off every display) | snap PATH (the window drawn into a PNG, no screen needed)
//   ctl settings lang CODE|system | language     (the language picker; kept in memory, never the app's preferences)
//   ctl settings popup (what an open list shows) | clickapp X Y (a click through the app's event queue, as the monitors see it)
//   ctl settings hotkeyproblem inuse|bothinuse|-50|off (the app's word that the key is not wholly ours) | hotkeyrecord ("Change Shortcut…" from elsewhere)
//   ctl settings window offshow|hide|section NAME|size W H|snap PATH|ax|state
//   settings-demo --window-pictures DIR [NAME…]   the settings window's pictures (only those named, if any), off screen, then quits
//
// X and Y are measured from the top left corner of the window's content. Nothing here touches the pointer or the
// keyboard: events are made by hand and handed to this window only. The window never activates the app.
import AppKit
import HotKeyKit
import LocaleKit
import NotchKit
import PanelKit
import SmartKit
import SoundKit
import SettingsKit
import SwiftUI

func log(_ text: String) {
    print(text)
    fflush(stdout)
}

/// Counts the frames on which the main thread came late, between `watch` and `unwatch`.
@MainActor
final class FrameWatch: NSObject {
    private var link: CADisplayLink?
    private var last = 0.0, frames = 0, late = 0, worst = 0.0, period = 0.0

    func start(_ view: NSView) {
        link?.invalidate()
        (last, frames, late, worst) = (0, 0, 0, 0)
        link = view.displayLink(target: self, selector: #selector(tick(_:)))
        link?.add(to: .main, forMode: .common)
    }

    func stop(_ name: String) {
        link?.invalidate()
        link = nil
        log(String(format: "frames %@: %d, late %d, worst %.1f ms, period %.1f ms", name, frames, late, worst * 1000, period * 1000))
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = CACurrentMediaTime()
        period = link.duration
        if last > 0 {
            frames += 1
            if now - last > period * 1.6 { late += 1 }
            worst = max(worst, now - last)
        }
        last = now
    }
}

/// Never key: an agent run must not take the owner's keyboard.
@MainActor
final class Demo: NSObject, NSApplicationDelegate {
    private let model = SettingsModel()
    /// What the app would say about its global key; set by `hotkeyproblem`.
    private let hotKeyStatus = HotKeyStatus()
    private var language: LanguagePreference!
    private var controller: SettingsWindowController!
    private var settings: SettingsWindowView { controller.view }
    private var window: NSWindow { controller.window }
    private var windowCommands: WindowDemo!
    private let frames = FrameWatch()
    /// `--ctl-target NAME`, so that two lanes' demos do not hear each other; "settings" by default.
    private static let target = CommandLine.arguments.firstIndex(of: "--ctl-target").flatMap { CommandLine.arguments.dropFirst($0 + 1).first } ?? "settings"

    func applicationDidFinishLaunching(_: Notification) {
        if let at = CommandLine.arguments.firstIndex(of: "--window-pictures"), let folder = CommandLine.arguments.dropFirst(at + 1).first {
            WindowPictures.run(folder, only: Set(CommandLine.arguments.dropFirst(at + 2)))
            exit(0)
        }
        model.onChange = { [unowned self] change in log("change \(change.setting.rawValue)\(change.isDragging ? " dragging" : "") \(value(change.setting))") }
        // The app's cast, its twelve shortcuts and made-up accounts in memory (WindowDemo.swift), with every callback logged.
        var context = WindowPictures.context(for: model)
        context.hotKeyStatus = hotKeyStatus
        context.suspendHotKey = { log("callback suspendHotKey") }
        context.resumeHotKey = { log("callback resumeHotKey") }
        context.registerHotKey = { combo in
            log("callback registerHotKey \(combo.label)")
            return combo.keyCode == 12 && combo.modifiers == .command ? "\(combo.label) uygulamadan çıkış için ayrılmış" : nil
        }
        context.showTour = { log("callback tour") }
        // Never a real sound: the demo only says what would have played.
        context.previewSound = { log("callback previewSound \($0)") }
        context.chooseExportFile = { name, done in log("callback chooseExportFile \(name)"); done(nil) }
        context.chooseImportFile = { done in log("callback chooseImportFile"); done(nil) }
        // The editors this Mac has, as in the app.
        context.smartEditors = EditorCatalog.installed(WorkspaceOpener())
        // In memory (WindowPictures.context): never the app's preferences.
        language = context.language
        language.onChange = { log("callback language \($0)") }
        model.mascotID = MascotKind.standard.rawValue
        let view = SettingsWindowView(model: model, context: context)
        controller = SettingsWindowController(view: view)
        controller.onClose = { log("callback onClose") }
        view.onSectionChange = { log("callback section \($0.rawValue)") }
        windowCommands = WindowDemo(controller: controller)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"), object: Self.target, suspensionBehavior: .deliverImmediately)
        log("ready pid=\(getpid())")
    }

    private func value(_ setting: SettingsChange.Setting) -> String {
        switch setting {
        case .theme: model.themeID
        case .fontFamily: model.fontFamily
        case .fontSize: "\(model.fontSize)"
        case .lineHeight: "\(model.lineHeight)"
        case .backdrop: model.backdrop.rawValue
        case .opacity: "\(model.opacity)"
        case .position: model.position.rawValue
        case .size: "\(model.position.rawValue) \(model.width)x\(model.height)"
        case .cornerRadius: "\(model.cornerRadius)"
        case .tabTitle: model.tabTitle.rawValue
        case .hotKey: model.hotKey.label
        case .mascot: model.mascotID ?? "none"
        case .mascotPlace: model.mascotPlace.rawValue
        case .mascotEnergy: model.mascotEnergy.rawValue
        case .notchStatus: "\(model.notchStatus)"
        case .notchHoverDetails: "\(model.notchHoverDetails)"
        case .notchMinimumSeconds: "\(model.notchMinimumSeconds)"
        case .notchCardSeconds: "\(model.notchCardSeconds)"
        case .capsuleWithoutNotch: "\(model.capsuleWithoutNotch)"
        case .claudeAccounts: "\(model.claudeAccounts)"
        case .accountsMenuBar: "\(model.accountsMenuBar)"
        case .accountsMenuBarShows: model.accountsMenuBarShows.rawValue
        case .accountsMenuBarName: "\(model.accountsMenuBarName)"
        case .accountsFiveHourLine: "\(model.accountsFiveHourLine)"
        case .accountsWeeklyLine: "\(model.accountsWeeklyLine)"
        case .accountsStrategy: model.accountsStrategy.rawValue
        case .accountsReturnToPriority: "\(model.accountsReturnToPriority)"
        case .accountsMinimumGain: "\(model.accountsMinimumGain)"
        case .accountsPauseMinutes: "\(model.accountsPauseMinutes)"
        case .accountsStaleMinutes: "\(model.accountsStaleMinutes)"
        case .smartLinks: "\(model.smartLinks)"
        case .smartEditor: model.smartEditor
        case .smartHints: model.smartHints.rawValue
        case .smartFolderAction: model.smartFolderAction.rawValue
        case .agentsTab: model.agentsTab.rawValue
        case .sounds: "\(model.soundsEnabled)"
        case .soundVolume: "\(model.soundVolume)"
        case .soundsWhenLooking: "\(model.soundsWhenLooking)"
        case .soundNeedsYou, .soundAgentFinished, .soundCommandFinished, .soundCommandFailed, .soundBell, .soundAccountSwitched, .soundUpdateReady:
            SoundEvent.allCases.first { SettingsModel.soundSetting($0) == setting }.map { "\(model[sound: $0].isOn ? "on" : "off"):\(model[sound: $0].name)" } ?? ""
        case .restoreTabs: "\(model.restoreTabs)"
        case .hideOnFocusLoss: "\(model.hideOnFocusLoss)"
        case .edgeOnFocusLoss: "\(model.edgeOnFocusLoss)"
        }
    }

    // MARK: ctl

    @objc private func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        let words = arg.split(separator: " ").map(String.init), numbers = words.compactMap(Double.init)
        switch cmd {
        case "show": show()
        case "hide": window.orderOut(nil)
        case "quit": NSApp.terminate(nil)
        case "state": log(SettingsChange.Setting.allCases.map { "\($0.rawValue)=\(value($0))" }.joined(separator: " ") + " window=\(window.frame) section=\(settings.section.rawValue)")
        case "ax": log(settings.describeForTesting())
        case "section":
            if let section = SettingsWindowSection(rawValue: arg) ?? Int(arg).flatMap(SettingsWindowSection.init(number:)) { settings.show(section) }
            log("section \(settings.section.rawValue)")
        case "lang":
            language.choose(arg == "system" ? .system : .language(arg))
            logLanguage()
        case "language": logLanguage()
        case "popup": log("popup \(settings.popUpSummary)")
        case "hotkeyproblem":
            // inuse: another app holds the key too; bothinuse: and the other plain key as well; a number: Carbon refused it.
            hotKeyStatus.problem = arg == "off" ? nil
                : arg.hasSuffix("inuse") ? .inUse(model.hotKey, offersAlternative: arg == "inuse") : HotKeyProblem(combo: model.hotKey, status: Int32(arg) ?? -50)
            log("hotkeyproblem \(hotKeyStatus.problem.map { "\($0.combo.label) \($0.status) other=\($0.alternative?.label ?? "-")" } ?? "none")")
        case "hotkeyrecord": hotKeyStatus.wantsRecording = true
        case "theme": model.themeID = arg
        case "position": PanelPreset(rawValue: arg).map { model.position = $0 }
        case "backdrop": SettingsBackdrop(rawValue: arg).map { model.backdrop = $0 }
        case "opacity": numbers.first.map { model.opacity = $0 }
        case "mascot": model.mascotID = arg == "none" ? nil : arg
        case "notch": model.notchStatus = arg == "on"
        case "watch": frames.start(settings)
        case "unwatch": frames.stop(arg)
        case "export": log("transfer export \(settings.exportSettings(to: URL(fileURLWithPath: arg))): \(settings.transferSummary)")
        case "import": settings.importSettings(from: URL(fileURLWithPath: arg)); log("transfer \(settings.transferSummary)")
        case "apply": settings.applyImport(); log("transfer \(settings.transferSummary)")
        case "cancel": settings.cancelImport(); log("transfer \(settings.transferSummary)")
        case "undo": settings.undoImport(); log("transfer \(settings.transferSummary)")
        case "transfer": log("transfer \(settings.transferSummary)")
        case "rm": settings.reduceMotionOverride = ["on": true, "off": false][arg]
        case "ic": settings.increaseContrastOverride = ["on": true, "off": false][arg]
        case "offshow": windowCommands.handle(["offshow"])
        case "snap": windowCommands.handle(["snap", arg])
        case "window": windowCommands.handle(words)
        default: if !input(cmd, words, numbers) { log("unknown \(cmd)") }
        }
    }

    private func logLanguage() {
        log("language choice=\(language.choice) running=\(language.running.code) system=\(language.systemLanguage.code) nextLaunch=\(language.takesEffectNextLaunch) shown=\(AppLocale.shown)")
    }

    /// On the display the pointer is not on, without activating the app.
    private func show() {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { !NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            window.setFrameOrigin(CGPoint(x: (area.maxX - window.frame.width - 40).rounded(), y: (area.midY - window.frame.height / 2).rounded()))
        }
        window.orderFrontRegardless()
        let frame = GlobalCoords.topLeft(window.frame)
        log("shown \(Int(frame.minX)),\(Int(frame.minY)),\(Int(frame.width)),\(Int(frame.height)) scale=\(screen?.backingScaleFactor ?? 0)")
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint { settings.convert(CGPoint(x: x, y: settings.bounds.height - y), to: nil) }

    private func mouse(_ type: NSEvent.EventType, _ p: CGPoint, clicks: Int = 1) {
        guard let event = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                             context: nil, eventNumber: 0, clickCount: clicks, pressure: type == .leftMouseUp ? 0 : 1) else { return }
        window.sendEvent(event)
    }

    private var held: CGPoint?

    private func input(_ cmd: String, _ words: [String], _ n: [Double]) -> Bool {
        switch cmd {
        case "click" where n.count == 2, "double" where n.count == 2:
            let p = point(n[0], n[1])
            for clicks in cmd == "double" ? [1, 2] : [1] {
                mouse(.leftMouseDown, p, clicks: clicks)
                mouse(.leftMouseUp, p, clicks: clicks)
            }
        case "press" where n.count == 2:
            held = point(n[0], n[1])
            mouse(.leftMouseDown, held!)
        case "move" where n.count == 2:
            held = point(n[0], n[1])
            mouse(.leftMouseDragged, held!)
        case "release":
            if let held { mouse(.leftMouseUp, held) }
            held = nil
        case "drag" where n.count >= 4:
            let from = point(n[0], n[1]), to = point(n[2], n[3]), steps = max(2, Int((n.count > 4 ? n[4] : 250) / 8))
            mouse(.leftMouseDown, from)
            Task {
                for i in 1 ... steps {
                    try? await Task.sleep(for: .milliseconds(8))
                    let t = Double(i) / Double(steps), e = t * t * (3 - 2 * t)
                    mouse(.leftMouseDragged, CGPoint(x: from.x + (to.x - from.x) * e, y: from.y + (to.y - from.y) * e))
                }
                mouse(.leftMouseUp, to)
                log("drag done")
            }
        case "hover": settings.hoverForTesting(atWindowPoint: n.count == 2 ? point(n[0], n[1]) : nil)
        case "wheel" where n.count == 4: wheel(at: point(n[0], n[1]), dx: n[2], dy: n[3])
        case "key" where !n.isEmpty: key(UInt16(n[0]), flags(n.count > 1 ? Int(n[1]) : 0), viaApp: false)
        case "record" where n.count == 2: key(UInt16(n[0]), flags(Int(n[1])), viaApp: true)
        case "hold" where n.count == 1:
            if let event = NSEvent.keyEvent(with: .flagsChanged, location: .zero, modifierFlags: flags(Int(n[0])), timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                            context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 55) { NSApp.postEvent(event, atStart: false) }
        case "type": for character in words.joined(separator: " ") { key(0, [], characters: String(character), viaApp: false) }
        case "clickapp" where n.count == 2:
            // Through our own queue: local event monitors (an open list's click outside) see it first.
            let p = point(n[0], n[1])
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                if let event = NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                                  context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1) { NSApp.postEvent(event, atStart: false) }
            }
        default: return false
        }
        return true
    }

    private func flags(_ bits: Int) -> NSEvent.ModifierFlags {
        var out: NSEvent.ModifierFlags = []
        if bits & 1 != 0 { out.insert(.command) }
        if bits & 2 != 0 { out.insert(.option) }
        if bits & 4 != 0 { out.insert(.control) }
        if bits & 8 != 0 { out.insert(.shift) }
        return out
    }

    /// `viaApp` goes through our own event queue, where the recorder's monitor listens; otherwise straight to the
    /// focused control. The window server sees neither.
    private func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags, characters: String = "", viaApp: Bool) {
        guard let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                           context: nil, characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code) else { return }
        if viaApp { NSApp.postEvent(event, atStart: false) } else { window.firstResponder?.keyDown(with: event) }
    }

    private func wheel(at p: CGPoint, dx: Double, dy: Double) {
        guard let source = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: Int32(dy), wheel2: Int32(dx), wheel3: 0) else { return }
        // Made, never posted: it only carries the numbers to our own view.
        source.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        guard let event = NSEvent(cgEvent: source) else { return }
        var view = window.contentView?.hitTest(window.contentView!.convert(p, from: nil))
        while let next = view, NSStringFromClass(type(of: next)).contains("PointerSurfaceView") == false { view = next.superview }
        view?.scrollWheel(with: event)
        log("wheel sent to \(view.map { NSStringFromClass(type(of: $0)) } ?? "-")")
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let demo = Demo()
app.delegate = demo
app.run()
