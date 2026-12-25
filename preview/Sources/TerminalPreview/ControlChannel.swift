import AccountViewKit
import AppKit
import LocaleKit
import EngineKit
import HotKeyKit
import NotchKit
import PanelKit
import SettingsKit
import SplitKit
import ZembilMenuKit

/// `ctl preview <cmd> [arg]`: drives the app without its global key (docs/development.md, tools/ctl). Agent runs only.
///
/// Panel and tabs: show [nokey] | hide | toggle | tab N | newtab | closetab [N] | movetab A B | preset ust|orta|tam | state | quit
/// Restoring:      session state | session text [TAB [PANE]] (the session as it would be kept; a pane's text, plain) |
///                 session alert quit|restart [LANG] | session alert close (the warning ordered in for a picture, agent runs)
/// Leaving:        focus [state] | focus on|off (the panel goes when another app gets the keyboard) | focus edge on|off (it leaves
///                 an edge then) | focus taken | lost | pressed [helper] | released [here] | front [PID] | settings (made-up events
///                 for its rule: the keyboard, a click in another app or in a helper's window, a drop into the panel, an app in
///                 front; AppController+Focus) |
///                 focus edge press|over|away (the edge the panel left, through its own handlers)
/// Panes:          split right|bottom|left|top | closepane | pane EDGE | nudge EDGE | zoom | equalize | agents open|close|toggle|menu|state
/// Smart:          smart state | smart click TEXT (a synthetic ⌘-click on TEXT in the focused pane) | smart open PATH |
///                 smart press NAME (a button of the card: play, mute, source, load, …) | smart list | smart close
/// Settings:       settings [index 0-4: görünüm, panel, kısayol, çentik, genel] | closesettings | set theme|backdrop|opacity|font|size|line|corner|tabtitle|width|height|mascot|energy V
/// Settings files: exportsettings PATH | importsettings PATH | importapply | importcancel | importundo | transfer
/// Open at login:  loginitem state | system STATUS | registersas STATUS | fail | refresh | turn on|off (the login item in memory)
/// Updates:        updates | updates fake ready|available|busy|none [VERSION] (a stand-in updater, never Sparkle, never the network)
/// Global key:     hotkey [state] | hotkey launch stored=f2|none|f5|space moved=0|1 others=f1,f2 fail=f1 | hotkey others f1,f2|none | hotkey fail f1|none |
///                 hotkey quit | hotkey take f1|f2|f5|space | hotkey answer use|change | hotkey press hotkey.useOther|hotkey.change | hotkey notch on|off | hotkey seconds N | hotkey panel
///                 (a script's keys, never the system's; AppController+HotKey)
/// Sounds:         sounds (settings, what the recording player heard, the router's last decisions) | sound EVENT [looking] [PANE]
///                 (needsYou|agentFinished|commandFinished|commandFailed|bell|accountSwitched|updateReady) | soundpreview NAME | togglesounds
/// About:          about | about press basket|bat|cat|flame|version|thanks|<link title> | about describe
/// Tour:           tour state|start|welcome|restart|later|never|close | tour event NAME | tour press later|never|close | tour render OUT.png
/// Pointer:        hoverat X Y | drag X Y X2 Y2 MS [hold]  (points from the sheet's top left corner; `hold` keeps the button down) | release
/// Test input:     type TEXT (\r \n \e \t) | island busy|done|failed|waiting|idle [text] | hover on|off | click |
///                 press open | screen auto|N | prime N | animscale V | key T|W|1-9|tab|shift-tab | clickat X Y |
///                 rename N | nametype TEXT | namekey return|esc | nameclear | tablist on|off | dblclick X Y | namestate |
///                 wheel X Y DY | menu [render OUT.png [light]] | mem | statusitem on|off | backplate RRGGBB|off | mascot menuinfo|rightclick|menuclose |
///                 settingslayout
@MainActor
final class ControlChannel {
    private unowned let app: AppController
    private var backplate: NSPanel?

    private var dragTimer: Timer?
    private var heldAt: NSPoint?

    init(app: AppController, target: String) {
        self.app = app
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"),
            object: target, suspensionBehavior: .deliverImmediately)
    }

    @objc private func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        Log.life("ctl: \(cmd) \(arg)")
        if !handle(cmd, arg), !handlePanes(cmd, arg), !handleSettings(cmd, arg), !handleTestInput(cmd, arg) { Log.life("ctl: unknown command \(cmd)") }
    }

    private func handle(_ cmd: String, _ arg: String) -> Bool {
        switch cmd {
        case "show": app.panel.show(makeKey: arg != "nokey")
        case "hide": app.panel.hide()
        case "toggle": app.togglePanel()
        case "tab": app.select((Int(arg) ?? 1) - 1)
        case "newtab": app.newTab()
        case "closetab": app.closeTab(at: Int(arg).map { $0 - 1 } ?? app.selected)
        case "movetab":
            let n = arg.split(separator: " ").compactMap { Int($0) }
            if n.count == 2 { app.moveTab(from: n[0] - 1, to: n[1] - 1) }
        case "preset": PanelPreset(rawValue: arg).map { app.panel.preset = $0 }
        case "state": Log.life("state \(stateJSON())")
        // session state | text [TAB [PANE]] | alert …: restoring tabs (AppController+Restore), what would be kept, a pane's
        // text, the warning with its box for a picture.
        case "session": Log.life(app.sessionCommand(arg))
        case "focus": Log.life(app.focusCommand(arg))
        case "quit": NSApp.terminate(nil)
        default: return false
        }
        return true
    }

    private func handlePanes(_ cmd: String, _ arg: String) -> Bool {
        let edge = PaneEdge(rawValue: arg)
        switch cmd {
        case "split": app.split(edge ?? .right)
        case "closepane": app.closePane()
        case "pane": if let edge { _ = app.focusPane(toward: edge) }
        case "nudge": if let edge { app.editTree { $0.nudge($0.focused, toward: edge) } }
        case "zoom": app.editTree { $0.zoom($0.zoomed == nil ? $0.focused : nil) }
        case "arrange": SplitPreset(rawValue: arg).map { app.arrange($0) }
        case "closetabs": if let group = AppController.TabGroup(rawValue: arg) { app.closeTabs(group, how: .again) }
        case "tabmenu": app.showTabMenuForTesting(Int(arg).map { $0 - 1 } ?? app.selected)
        // resources N|off: the card of tab N, as the menu opens it; `resources state` logs what was measured.
        // tools: what ToolKit knows about every pane (ids and states only).
        case "tools": Log.life("tools " + app.toolsSummary)
        case "resources":
            if arg == "off" { app.chrome.closeResources() } else if arg == "state" {
                Log.life("resources " + app.tabs.map { t in "\(t.id): \(app.resourceUses[t.id].map { "cpu=\($0.total.cpu.map { String(format: "%.3f", $0) } ?? "-") mem=\($0.total.memory >> 20)MB n=\($0.total.processes) heavy=\($0.isHeavy) top=\($0.total.top.map(\.name)) job=\($0.total.job?.name ?? "-")" } ?? "-")" }.joined(separator: " | ")
                    + " card=\(app.chrome.debugState["card"] ?? "-") pace=\(app.resourcePace) looks=\(app.resourceLooks)"
                    + " model=\(app.current.flatMap { app.resources(of: $0.id) }.map { "command=\($0.command?.text ?? "-") panes=\($0.panes.count) tool=\($0.tool?.rawValue ?? "-")" } ?? "-")")
            } else if let n = Int(arg), app.tabs.indices.contains(n - 1) { app.chrome.showResources(of: app.tabs[n - 1].id) }
        case "equalize": app.editTree { $0.equalize() }
        // smart state|click TEXT|open PATH|list|close: paths and links, and the card (AppController+Smart).
        case "smart": app.smartCommand(arg)
        // agents open|close|toggle|menu|state|tab:NAME|next|previous: the dashboard pane; `state` logs counts only, never
        // names; `tab:claude` chooses a tab as a click does (`tab:summary` the summary), `next`/`previous` as → and ← do.
        case "agents":
            switch arg {
            case "open": app.setAgents(open: true)
            case "close": app.setAgents(open: false)
            case "menu": app.perform(.agents)
            case "state": Log.life("agents state " + app.agentsState)
            case "next", "previous": app.stepAgentsTab(arg == "next" ? 1 : -1)
            case _ where arg.hasPrefix("tab:"): app.chooseAgentsTab(String(arg.dropFirst(4)))
            default: app.toggleAgents()
            }
        default: return false
        }
        return true
    }

    private func handleSettings(_ cmd: String, _ arg: String) -> Bool {
        let model = app.settings.model
        switch cmd {
        case "accounts": Log.life("accounts state " + app.accountsState)
        // The updater's state; in an agent run it is the disabled one: no check, no connection. `updates fake …` puts a
        // stand-in in its place (FakeUpdater), so the panel's and the menus' update rows can be drawn and pressed.
        case "updates":
            let words = arg.split(separator: " ").map(String.init)
            if words.first == "fake" { Log.life(app.fakeUpdates(Array(words.dropFirst()))) }
            Log.life(app.updatesState)
        // sounds: the sounds' settings, what the recorder heard and the router's last decisions; sound <event> [looking]
        // [pane]: a moment as a pane reports it; soundpreview <name>: the settings' preview; togglesounds: the menu's mute.
        case "sounds": Log.life("sounds " + app.soundsState)
        case "sound": if !app.soundCommand(arg.split(separator: " ").map(String.init)) { return false }
        case "soundpreview": Log.life("sound preview \(arg): \(app.sounds.preview(arg))")
        case "togglesounds": app.perform(.toggleSounds)
        // The settings window (feat/v2-sw-wire): settings [NAME|1-9] opens it on a section (its name, or its ⌘ number;
        // nothing: the one chosen last) as the app's doors do, without activating an agent run; settings offshow puts it
        // far off every display (pictures, layout); settings state; closesettings.
        case "settings":
            switch arg {
            case "offshow":
                let window = app.settingsLink.window.window
                window.setFrameOrigin(CGPoint(x: -30000, y: -30000))
                window.orderFrontRegardless()
            case "state": break
            case "": app.openSettings(section: nil, byKeyboard: false)
            default:
                guard let section = SettingsWindowSection(rawValue: arg) ?? Int(arg).flatMap(SettingsWindowSection.init(number:)) else {
                    Log.life("settings: one of \(SettingsWindowSection.allCases.map(\.rawValue)) or 1-9")
                    return true
                }
                app.openSettings(.section(section))
            }
            Log.life("settings " + app.settingsWindowState)
        case "closesettings": app.settingsLink.close()
        // popup: what an open list shows; popup press: the section's pop-up button pressed as VoiceOver does (no keyboard).
        case "popup":
            if arg == "press" { Log.life("popup press: \(app.settingsLink.window.view.pressPopUpForTesting())") }
            Log.life("popup \(app.settingsLink.window.view.popUpSummary)")
        // settingslayout: the shown section's controls (VoiceOver's names, frames from the window's top left), in Tab order.
        case "settingslayout": Log.life("settings layout\n" + app.settingsLink.window.view.describeForTesting())
        case "loginitem": app.loginItemCommand(arg)
        case "hotkey": app.hotKeyCommand(arg)
        case "tour": app.tourCommand(arg)
        case "about":
            // about | about press basket|version|thanks|<link title> | about describe
            let words = arg.split(separator: " ", maxSplits: 1).map(String.init)
            switch words.first {
            case "press": Log.life("about press: \(app.aboutPage?.pressForTesting(words.count > 1 ? words[1] : "") ?? false)")
            case "describe": Log.life("about\n" + (app.aboutPage?.describeForTesting ?? "-"))
            default: app.showAbout()
            }
        // Settings files, without the save and open panels: exportsettings PATH | importsettings PATH | importapply | importcancel | importundo | transfer
        case "exportsettings":
            let view = app.settingsLink.window.view
            Log.life("transfer export \(view.exportSettings(to: URL(fileURLWithPath: arg))): \(view.transferSummary)")
        case "importsettings":
            // Only the window's state: showing it is `settings offshow`, so that nothing takes the keyboard.
            app.settingsLink.window.view.importSettings(from: URL(fileURLWithPath: arg))
            Log.life("transfer \(app.settingsLink.window.view.transferSummary)")
        case "importapply", "importcancel", "importundo", "transfer":
            let view = app.settingsLink.window.view
            switch cmd {
            case "importapply": view.applyImport()
            case "importcancel": view.cancelImport()
            case "importundo": view.undoImport()
            default: break
            }
            Log.life("transfer \(view.transferSummary) | " + app.settingsWindowState)
        case "set":
            let words = arg.split(separator: " ", maxSplits: 1).map(String.init)
            guard words.count == 2 else { return false }
            let value = words[1], number = Double(value)
            switch words[0] {
            case "theme": model.themeID = value
            case "font": model.fontFamily = value
            case "backdrop": SettingsBackdrop(rawValue: value).map { model.backdrop = $0 }
            case "opacity": number.map { model.opacity = $0 }
            case "size": number.map { model.fontSize = $0 }
            case "line": number.map { model.lineHeight = $0 }
            case "tabtitle": SettingsTabTitle(rawValue: value).map { model.tabTitle = $0 }
            case "corner": number.map { model.cornerRadius = $0 }
            case "width": number.map { model.width = $0 }
            case "height": number.map { model.height = $0 }
            case "mascot": model.mascotID = value == "yok" ? nil : value
            case "place": SettingsMascotPlace(rawValue: value).map { model.mascotPlace = $0 }
            case "energy": SettingsMascotEnergy(rawValue: value).map { model.mascotEnergy = $0 }
            default: return false
            }
        default: return false
        }
        return true
    }

    private func handleTestInput(_ cmd: String, _ arg: String) -> Bool {
        let words = arg.split(separator: " ").map(String.init)
        switch cmd {
        case "type": app.current?.shell?.engine.sendRaw(unescape(arg))
        case "island":
            guard let first = words.first, let state = NotchState(rawValue: first), let pane = app.current?.shell else { return false }
            app.island.show(state, tab: pane.id.raw, name: pane.activity.folderName, text: words.dropFirst().joined(separator: " "),
                            progress: state == .busy ? 0.66 : nil)
        // mascot menuinfo | rightclick (its menu opens, as a right click on it) | menuclose (closed without a choice)
        case "mascot":
            if arg == "rightclick" { app.island.clickMascotForTesting(right: true) }
            if arg == "menuclose" { app.island.closeMascotMenuForTesting() }
            Log.life("mascot \(app.island.mascotMenuInfo)")
        case "hover": app.island.setHoverForTesting(arg != "off")
        case "click": app.island.clickForTesting()
        case "press": Log.life("press \(arg): \(app.island.pressForTesting(arg))")
        case "screen": app.panel.forcedScreenIndex = Int(arg)
        case "prime": app.panel.primeFrames = Int(arg) ?? 2
        case "animscale": app.panel.animationScale = Double(arg) ?? 1
        case "key": key(arg)
        case "clickat": if words.count == 2, let x = Double(words[0]), let y = Double(words[1]) { click(x: x, y: y) }
        case "hoverat": if words.count == 2, let x = Double(words[0]), let y = Double(words[1]) { send(.mouseMoved, at: inWindow(x, y)) }
        case "rename": app.strip.beginRename(at: (Int(arg) ?? 1) - 1)
        case "nametype": (app.panel.panel.firstResponder as? NSTextView)?.insertText(arg, replacementRange: NSRange(location: NSNotFound, length: 0))
        case "namekey": (app.panel.panel.firstResponder as? NSTextView)?.doCommand(by: arg == "esc" ? #selector(NSResponder.cancelOperation(_:)) : #selector(NSResponder.insertNewline(_:)))
        case "nameclear": (app.panel.panel.firstResponder as? NSTextView)?.deleteBackward(nil)
        case "tablist": app.chrome.setTabList(open: arg != "off")
        case "dblclick": if words.count == 2, let x = Double(words[0]), let y = Double(words[1]) { doubleClick(at: inWindow(x, y)) }
        case "namestate":
            Log.life("names \(app.strip.debugState["shown"] ?? "") renaming=\(app.strip.debugState["renaming"] ?? "") tip=\(app.chrome.debugState["tip"] ?? "") key=\(app.panel.panel.isKeyWindow)"
                + " responder=\(app.panel.panel.firstResponder.map { "\(type(of: $0))" } ?? "-") island=\(app.island.model.active.map { "\($0.name): \($0.state)" }) menu=\(app.tabMenu(for: app.selected)?.items.prefix(4).map(\.title) ?? [])")
        case "wheel":
            let n = words.compactMap(Double.init)
            if n.count == 3 { wheel(x: n[0], y: n[1], by: n[2]) }
        case "drag":
            let n = words.compactMap(Double.init)
            if n.count >= 5 { drag(from: inWindow(n[0], n[1]), to: inWindow(n[2], n[3]), seconds: n[4] / 1000, hold: words.last == "hold") }
        case "release": if let heldAt { send(.leftMouseUp, at: heldAt); self.heldAt = nil }
        // menu: the status menu as text; menu render OUT.png [light]: drawn on a plate (pictures, never opened).
        case "menu":
            if words.first == "render", words.count >= 2 {
                let rep = app.statusMenu.picture(dark: words.dropFirst(2).first != "light")
                let wrote = (try? rep?.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: words[1]))) != nil
                Log.life("menu render \(words[1]): \(wrote)")
            }
            Log.life("menu\n\(app.statusMenu.describe())")
        case "mem":
            if let m = ProcessMemory.current() {
                Log.life("mem tabs=\(app.tabs.count) panes=\(app.tabs.reduce(0) { $0 + $1.tree.count }) visible=\(app.panel.isVisible) rss=\(m.residentBytes >> 20)MB footprint=\(m.physFootprintBytes >> 20)MB")
            }
        case "statusitem": app.statusMenu.showStatusItem(arg != "off")
        case "zpanel": zpanel(words)
        case "backplate": setBackplate(arg)
        default: return false
        }
        return true
    }

    // MARK: Zembil's menu bar panel (docs/v2/zembilpanel.md)

    /// `zpanel open [x y]` (below that point, off every screen by default; never with the keyboard) | close | toggle |
    /// outside (a click elsewhere) | state | key down|up|left|right|tab|backtab|return|space|esc|cmd-q|cmd-t|cmd-comma |
    /// press N (the N-th choice, from 0, as a click) | render PATH (a PNG of the open panel) | classic (the right-click menu) |
    /// trace (both menu bar panels' last click decisions, `MenuBarTrace`)
    private func zpanel(_ words: [String]) {
        let menu = app.statusMenu, controller = menu.controller
        switch words.first ?? "state" {
        case "open":
            let n = words.dropFirst().compactMap(Double.init)
            menu.openForScript(at: n.count == 2 ? NSPoint(x: n[0], y: n[1]) : nil)
        case "close": controller.close(animated: false)
        case "toggle": if controller.isOpen { controller.close(animated: false) } else { menu.openForScript(at: nil) }
        case "outside": controller.mouseDownElsewhere(in: nil)
        case "key": zpanelKey(words.dropFirst().first ?? "")
        case "press":
            let actions = controller.view.state.actions
            guard let n = words.dropFirst().first.flatMap(Int.init), actions.indices.contains(n) else { return Log.life("zpanel press: no such choice") }
            Log.life("zpanel press \(actions[n]): \(controller.view.press(actions[n]))")
        case "render":
            let path = words.dropFirst().joined(separator: " ")
            Log.life("zpanel render \(path): \(menu.renderPanel(to: path))")
        case "classic": Log.life("zpanel classic\n\(menu.describe())")
        case "trace": Log.life("zpanel trace\n\(MenuBarTrace.shared.text())")
        default: break
        }
        Log.life(menu.describePanel())
    }

    private func zpanelKey(_ name: String) {
        let keys: [String: (code: UInt16, text: String, flags: NSEvent.ModifierFlags)] = [
            "down": (125, "", []), "up": (126, "", []), "left": (123, "", []), "right": (124, "", []), "tab": (48, "\t", []),
            "backtab": (48, "\u{19}", .shift), "return": (36, "\r", []), "space": (49, " ", []), "esc": (53, "\u{1b}", []),
            "cmd-q": (12, "q", .command), "cmd-t": (17, "t", .command), "cmd-comma": (43, ",", .command),
        ]
        let controller = app.statusMenu.controller
        guard let key = keys[name], let window = controller.windowForTesting, let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: key.flags, timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, characters: key.text, charactersIgnoringModifiers: key.text,
            isARepeat: false, keyCode: key.code)
        else { return Log.life("zpanel key \(name): no such key or no panel") }
        // Esc is the window's (it closes the panel); the rest the panel's view takes, as from the keyboard.
        if name == "esc" { window.keyDown(with: event) } else { _ = controller.view.handleKey(event) }
    }

    // MARK: input without touching the owner's keyboard or pointer

    /// Sends a key event to our window object only; the window server never sees it.
    private func key(_ name: String) {
        let keys: [String: (code: UInt16, text: String, flags: NSEvent.ModifierFlags)] = [
            "T": (17, "t", .command), "W": (13, "w", .command), "tab": (48, "\t", .control), "shift-tab": (48, "\u{19}", [.control, .shift]),
            "1": (18, "1", .command), "2": (19, "2", .command), "3": (20, "3", .command), "4": (21, "4", .command), "5": (23, "5", .command),
            "6": (22, "6", .command), "7": (26, "7", .command), "8": (28, "8", .command), "9": (25, "9", .command),
        ]
        guard let key = keys[name], let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: key.flags, timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: app.panel.panel.windowNumber, context: nil, characters: key.text, charactersIgnoringModifiers: key.text,
            isARepeat: false, keyCode: key.code)
        else { return }
        if key.flags.contains(.command) { _ = app.panel.panel.performKeyEquivalent(with: event) } else { app.panel.panel.sendEvent(event) }
        Log.life("key \(name): tab \(app.selected + 1) of \(app.tabs.count)")
    }

    private func inWindow(_ x: Double, _ y: Double) -> NSPoint {
        let sheet = app.panel.sheetRectInWindow
        return NSPoint(x: sheet.minX + x, y: sheet.maxY - y)
    }

    /// To our own window only, through the same path as real events, monitors included.
    private func send(_ type: NSEvent.EventType, at point: NSPoint) {
        let window = app.panel.panel
        guard let event = NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp || type == .mouseMoved ? 0 : 1)
        else { return }
        // Tracking areas do not see injected moves, so hand the hover on.
        guard type == .mouseMoved else { return NSApp.sendEvent(event) }
        app.strip.mouseMoved(with: event)
        app.current?.host.hover(atWindowPoint: point)
        app.chrome.simulateHover(atWindowPoint: point)
        app.panel.sendPull(.mouseMoved, at: window.convertPoint(toScreen: point))
    }

    /// Scrolls by `by` points what lies under the point, up for positive values.
    private func wheel(x: Double, y: Double, by: Double) {
        let window = app.panel.panel, point = inWindow(x, y)
        guard let content = window.contentView, let view = content.hitTest(content.superview?.convert(point, from: nil) ?? point),
              let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(by), wheel2: 0, wheel3: 0), let event = NSEvent(cgEvent: cg)
        else { return }
        view.scrollWheel(with: event)
        Log.life("wheel \(x),\(y) \(by): \(type(of: view))")
    }

    private func click(x: Double, y: Double) {
        let point = inWindow(x, y)
        for type in [NSEvent.EventType.mouseMoved, .leftMouseDown, .leftMouseUp] { send(type, at: point) }
        Log.life("clickat \(x),\(y): tab \(app.selected + 1) of \(app.tabs.count)")
    }

    /// Straight to the strip: sent through the app, a press would give the panel the keyboard.
    private func doubleClick(at point: NSPoint) {
        for count in 1 ... 2 {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                guard let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                     windowNumber: app.panel.panel.windowNumber, context: nil, eventNumber: 0, clickCount: count, pressure: 1) else { return }
                if type == .leftMouseDown { app.strip.mouseDown(with: event) } else { app.strip.mouseUp(with: event) }
            }
        }
    }

    /// Presses, moves in an ease-in-out at 120 Hz, lets go.
    private func drag(from: NSPoint, to: NSPoint, seconds: Double, hold: Bool) {
        dragTimer?.invalidate()
        send(.mouseMoved, at: from)
        send(.leftMouseDown, at: from)
        // The window grows while an edge is pulled, so the way is kept in screen points.
        let window = app.panel.panel, start = window.convertPoint(toScreen: from), end = window.convertPoint(toScreen: to)
        let begun = ProcessInfo.processInfo.systemUptime
        let timer = Timer(timeInterval: 1 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let t = min(1, (ProcessInfo.processInfo.systemUptime - begun) / max(0.01, seconds)), s = t * t * (3 - 2 * t)
                self.send(.leftMouseDragged, at: window.convertPoint(fromScreen: NSPoint(x: start.x + (end.x - start.x) * s, y: start.y + (end.y - start.y) * s)))
                guard t >= 1 else { return }
                self.dragTimer?.invalidate()
                let last = window.convertPoint(fromScreen: end)
                if hold { self.heldAt = last } else { self.send(.leftMouseUp, at: last) }
                Log.life("drag \(hold ? "held" : "done"): tab \(self.app.selected + 1) of \(self.app.tabs.count)")
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        dragTimer = timer
    }

    /// A plain colour behind the panel, for legibility captures.
    private func setBackplate(_ arg: String) {
        guard let value = UInt32(arg, radix: 16) else {
            backplate?.orderOut(nil)
            return
        }
        let plate = backplate ?? NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backplate = plate
        plate.isReleasedWhenClosed = false
        plate.ignoresMouseEvents = true
        plate.hidesOnDeactivate = false
        plate.level = .floating
        plate.backgroundColor = NSColor(hex: value)
        plate.setFrame(app.panel.panel.frame, display: true)
        plate.order(.below, relativeTo: app.panel.panel.windowNumber)
    }

    // MARK: state

    private func stateJSON() -> String {
        let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-"
        let state: [String: Any] = [
            "panel": app.panel.stateDictionary(),
            "front": front,
            "menuBarOwner": NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "-",
            "selected": app.selected + 1,
            "tabs": app.tabs.map { tab in
                ["id": tab.id, "focused": tab.tree.focused.raw, "zoomed": tab.tree.zoomed?.raw ?? "-",
                 "panes": tab.ordered.map { pane in
                     ["id": pane.id.raw, "shell": Int(pane.engine.pty.pid), "cwd": pane.engine.workingDirectory ?? "-", "display": "\(pane.activity.display)",
                      "grid": pane.engine.grid.map { "\($0.columns)x\($0.rows)" } ?? "-", "surfaceVisible": pane.engine.isSurfaceVisible] as [String: Any]
                 }] as [String: Any]
            },
            "frames": (app.current?.host.paneFramesInWindow ?? [:]).reduce(into: [String: String]()) { out, entry in
                let sheet = app.panel.sheetRectInWindow, r = entry.value
                out[entry.key.raw] = rect(CGRect(x: r.minX - sheet.minX, y: sheet.maxY - r.maxY, width: r.width, height: r.height))
            },
            // The settings and About are a window of their own; the panel's surface is never theirs any more.
            "settingsOpen": app.isSettingsOpen,
            "surface": app.chrome.isSurfaceOpen ? "other" : "-",
            "aboutSize": app.aboutPage.map { "\(Int($0.bounds.width))x\(Int($0.bounds.height))" } ?? "-",
            "strip": app.panel.sheet.chrome.tabStrip.tabs.map { "\($0.title) [\($0.accessory)]" },
            // The tool mark each tab shows in its icon's place ("-": the prompt or a state mark).
            "marks": (app.chrome.debugState["strip"] as? [String: Any])?["marks"] ?? [],
            "settingsSection": app.isSettingsOpen ? app.settingsLink.window.view.section.rawValue : "-",
            "settingsWindow": app.settingsWindowState,
            "language": AppLocale.shown,
            "island": app.island.presenterInfo.map { info in
                ["screen": info.screenIndex, "view": info.view.rawValue, "shape": rect(info.shapeFrame), "clicks": info.clickRects.map(rect)] as [String: Any]
            },
            "hotKey": app.settings.model.hotKey.label,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: state, options: [.sortedKeys]) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    private func rect(_ r: CGRect) -> String { "\(r.minX),\(r.minY),\(r.width),\(r.height)" }

    private func unescape(_ text: String) -> [UInt8] {
        var out: [UInt8] = []
        var bytes = Array(text.utf8).makeIterator()
        while let byte = bytes.next() {
            guard byte == 0x5C, let next = bytes.next() else { out.append(byte); continue }
            switch next {
            case 0x72: out.append(0x0D)
            case 0x6E: out.append(0x0A)
            case 0x65: out.append(0x1B)
            case 0x74: out.append(0x09)
            default: out += [0x5C, next] // any other backslash belongs to the shell
            }
        }
        return out
    }
}
