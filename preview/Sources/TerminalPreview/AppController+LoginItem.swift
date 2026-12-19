import AppKit
import LoginItemKit

/// "Open at login" (feat/v2-open-at-login): the switch in General reads and turns `loginItem`; here the app reads it again
/// when it may have changed outside (`LoginItemWatch`: the app becomes active; while the settings window is open, another
/// app comes forward or the window becomes key; and each time the window opens), keeps the note for the carry-over to a
/// new bundle id, and gives agent runs a way to drive the one in memory.
extension AppController {
    func setUpLoginItem() {
        loginItem.onFailure = { Log.life("login item: the system said \(($0 as NSError).domain) \(($0 as NSError).code)") }
        // Who had it on, in Zembil's own defaults: only beside the system's login item, never beside one in memory (agent
        // runs, `--ctl-target` alone included), whose "off" would delete the note.
        loginLedger = LoginItemLedger.forApp(loginItem.service, bundleID: Bundle.main.bundleIdentifier)
        loginItem.onChange = { [weak self] status in self?.loginLedger?.note(status) }
        if let from = loginLedger?.carryOver(loginItem) {
            Log.life("login item: carried over from \(from): \(loginItem.status.rawValue)")
        }
        loginLedger?.note(loginItem.status)
        // From launch the app's activation is watched; the settings window's own key changes join when it is made
        // (`makeSettingsLink`, which makes this watch again with the window). Until then no settings can be shown.
        loginWatch = LoginItemWatch(preference: loginItem, panel: panel.panel) { false }
        // A log line, not UI. l10n-scan: off
        Log.life("login item: \(loginItem.status.rawValue) (\(loginItem.service.isSystem ? "the system's" : "in memory"))"
            + (launchedAtLogin ? ", opened at login: nothing comes on screen by itself" : ""))
        // l10n-scan: on
    }

    /// `ctl <target> loginitem state | system enabled|notRegistered|requiresApproval|notFound | registersas STATUS | fail | refresh | turn on|off`
    /// Agent runs only, and only on the login item in memory: `system` changes it as System Settings would (read on the
    /// next refresh), `fail` makes the next turn fail, `turn` is the switch.
    func loginItemCommand(_ arg: String) {
        let words = arg.split(separator: " ").map(String.init)
        guard let memory = loginItem.service as? MemoryLoginItemService else { return Log.life("loginitem: not in memory, nothing done") }
        switch words.first ?? "state" {
        case "system": if let status = words.dropFirst().first.flatMap(LoginItemStatus.init(rawValue:)) { memory.status = status }
        case "registersas": if let status = words.dropFirst().first.flatMap(LoginItemStatus.init(rawValue:)) { memory.registersAs = status }
        case "fail": memory.failNext = .init(code: 2)
        case "refresh": loginItem.refresh()
        case "turn": loginItem.turn(words.dropFirst().first != "off")
        default: break
        }
        Log.life("loginitem status=\(loginItem.status.rawValue) on=\(loginItem.isOn) problem=\(loginItem.problem?.rawValue ?? "-")"
            + " system=\(memory.status.rawValue) calls register=\(memory.registerCalls) unregister=\(memory.unregisterCalls) open=\(memory.openCalls)"
            + " atLogin=\(launchedAtLogin)")
    }
}
