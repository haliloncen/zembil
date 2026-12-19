// Debug control for M0 spikes: posts a distributed notification that spike apps listen to,
// so agents can drive panels without pressing the owner's global F1.
// Usage: ctl <target> <cmd> [arg]   e.g. ctl panel toggle | ctl notch state waiting | ctl preview tab 3
import Foundation

let args = CommandLine.arguments.dropFirst()
guard args.count >= 2 else {
    FileHandle.standardError.write(Data("usage: ctl <target> <cmd> [arg]\n".utf8))
    exit(64)
}
let target = args[args.startIndex]
let cmd = args[args.startIndex + 1]
let arg = args.count > 2 ? args.dropFirst(2).joined(separator: " ") : ""
DistributedNotificationCenter.default().postNotificationName(
    Notification.Name("works.halil.terminal.ctl"),
    object: target,
    userInfo: ["cmd": cmd, "arg": arg],
    deliverImmediately: true
)
RunLoop.current.run(until: Date().addingTimeInterval(0.05))
