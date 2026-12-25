import AppKit
import NotchKit
import PanelKit
import SettingsKit

/// "When you switch to another app" (docs/v2/body.md, "Leaving with the keyboard"): the panel stays, goes and leaves an edge at
/// the side of its display that brings it back, or goes whole. It stays by default, and then nothing here watches anything.
extension AppController {
    func setUpFocus() {
        focusWatch.log = { Log.life($0) }
        focusWatch.settings = { [weak self] in
            guard let self, isSettingsOpen else { return (false, false) }
            return (true, settingsLink.controller?.window.isKeyWindow ?? false)
        }
        focusWatch.comeBack = { [weak self] in
            guard let self else { return }
            panel.show(makeKey: false, behind: settingsLink.controller?.window)
        }
        let willShow = panel.onWillShow, willHide = panel.onWillHide, settled = panel.onSettled
        panel.onWillShow = { [weak self] in
            willShow?()
            self?.focusWatch.panelWillShow()
        }
        panel.onWillHide = { [weak self] in
            willHide?()
            self?.focusWatch.panelWillHide()
        }
        panel.onSettled = { [weak self] shown in
            settled?(shown)
            if shown { self?.focusWatch.panelRests() }
        }
        panel.isFullScreen = { NotchIsland.isFullScreen(on: $0) }
        focusSettingChanged()
    }

    func focusSettingChanged() {
        let model = settings.model
        focusWatch.isOn = model.hideOnFocusLoss
        panel.leavesEdge = model.hideOnFocusLoss && model.edgeOnFocusLoss
    }

    /// The hotkey, the island and the menu's Show and Hide. A panel that has just begun to go with the keyboard goes on: the
    /// key pressed at that moment, or the click that took the keyboard, meant to hide it too.
    func togglePanel() {
        if focusWatch.swallowsToggle { return Log.life("focus: the panel is on its way out already") }
        panel.toggle()
    }

    /// `ctl <target> focus …`, agent runs only. The events are made up: a run without the keyboard tries the rule with them.
    /// `on` and `off`, `edge on` and `edge off` are the setting's two values. `edge press` clicks the edge the panel left,
    /// `edge over` and `edge away` are the pointer. The answer is the watch's state and the side the edge stands at.
    func focusCommand(_ arg: String) -> String {
        let words = arg.split(separator: " ").map(String.init)
        let pid = words.dropFirst().first.flatMap(pid_t.init)
        switch words.first ?? "state" {
        case "on": settings.model.hideOnFocusLoss = true
        case "off": settings.model.hideOnFocusLoss = false
        case "taken": focusWatch.tell(.keyboardTaken)
        case "lost": focusWatch.tell(.keyboardLost(closed: false))
        case "pressed": focusWatch.tell(.pressed(on: words.last == "helper" ? .helper : .regularApp))
        case "released": focusWatch.tell(.released(intoZembil: words.last == "here"))
        case "front": focusWatch.tell(.activated(pid.map(FocusAway.Front.regular) ?? .helper))
        case "settings": focusWatch.tell(.settingsTaken)
        case "edge":
            switch words.last {
            case "on", "off": settings.model.edgeOnFocusLoss = words.last == "on"
            case "press": panel.clickEdge()
            case "over", "away": panel.pointAtEdge(words.last == "over")
            default: break
            }
        default: break
        }
        // l10n-scan: off (a line for the log, not UI)
        let state = focusWatch.state.merging(["panelShown": panel.wantShown, "edge": panel.edgeSide?.rawValue ?? "-"]) { $1 }
        return "focus " + state.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
        // l10n-scan: on
    }
}
