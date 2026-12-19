// Zembil: menu bar only, one floating terminal panel, the notch island, the user's global key.
//
//   --no-hotkey          agent runs: registers no global key, keeps its settings in memory, shows no status item,
//                        logs to stdout and accepts the ctl commands that type into a shell.
//   --ctl-target NAME    the name this copy listens to (default "preview"), so that two agent copies can run side by side.
//
// Either flag makes the copy record its sounds instead of playing them (`SoundSafety.recordsSounds`): an agent's copy
// never makes a sound, also one started with a ctl target alone.
//
// The user's copy runs once: a second copy (a double relaunch after an update, another bundle with the same id or with
// Zembil's earlier one) leaves before it shows an icon or takes the key (`OneCopy`; the lock is in Zembil's support
// folder, whatever the bundle id). Agent copies run side by side and take no lock.
//
// Then, before anything reads a setting (AppKit's per-app language included), the settings of Zembil's earlier bundle id
// come over once (`SettingsMove`, docs/v2/settings.md). Agent copies keep their settings in memory and never move any.
import AppKit
import IdentityKit
import SoundKit
import UpdateKit

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = CommandLine.arguments
let agentRun = arguments.contains("--no-hotkey")
if !agentRun, let lock = OneCopy.defaultLock, !OneCopy.take(at: lock).runs {
    NSLog("zembil: another copy is running, this one leaves (pid %d)", getpid())
    exit(0)
}
if !agentRun, let id = Bundle.main.bundleIdentifier {
    let moved = SettingsMove.run(into: id, from: ZembilIdentity.earlierIDs)
    if moved != .alreadyDone { Log.life("settings: move into \(id): \(moved)") }
}
let target = arguments.firstIndex(of: "--ctl-target").flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil } ?? "preview"
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = AppController(agentRun: agentRun, ctlTarget: target,
                               recordsSounds: SoundSafety.recordsSounds(arguments: arguments))
app.delegate = controller
app.run()
