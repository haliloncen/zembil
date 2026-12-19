// Measuring helper for the verification scripts (not part of the app).
//   preview-probe front                       frontmost app and menu bar owner
//   preview-probe at X Y                      who owns the window a click at X,Y would reach (AppKit global points)
//   preview-probe scan Y X0 X1 STEP PID       which points on a horizontal line belong to PID
//   preview-probe idle                        seconds since the user last touched keyboard or pointer
import AppKit

let args = Array(CommandLine.arguments.dropFirst())
_ = NSApplication.shared // NSScreen and window lookups are only right with an application object

@MainActor func owner(_ point: CGPoint) -> (number: Int, name: String, pid: Int, layer: Int) {
    let number = NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0)
    let info = (CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(number)) as? [[String: Any]])?.first
    return (number, info?[kCGWindowOwnerName as String] as? String ?? "-", info?[kCGWindowOwnerPID as String] as? Int ?? 0, info?[kCGWindowLayer as String] as? Int ?? 0)
}

switch args.first {
case "front":
    print("front=\(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-") menuBar=\(NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "-")")
case "at" where args.count == 3:
    let hit = owner(CGPoint(x: Double(args[1]) ?? 0, y: Double(args[2]) ?? 0))
    print("window=\(hit.number) owner=\(hit.name) pid=\(hit.pid) layer=\(hit.layer)")
case "scan" where args.count == 6:
    let values = args.dropFirst().compactMap(Double.init)
    let pid = Int(values[4])
    let xs = Array(stride(from: values[1], to: values[2], by: values[3]))
    let ours = xs.filter { owner(CGPoint(x: $0, y: values[0])).pid == pid }
    print("points=\(xs.count) ours=\(ours.count) range=\(ours.first.map { "\($0)" } ?? "-")...\(ours.last.map { "\($0)" } ?? "-")")
case "idle":
    let types: [CGEventType] = [.keyDown, .mouseMoved, .leftMouseDown, .scrollWheel, .flagsChanged]
    print(types.map { CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) }.min() ?? 0)
default:
    print("usage: preview-probe front | at X Y | scan Y X0 X1 STEP PID | idle")
    exit(64)
}
