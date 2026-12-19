// body-demo: the panel body alone, with real shells, driven by `ctl body <cmd> [arg]` (docs/v2/body.md).
//
//   --tabs N       shells to open (default 3)
//
// Registers no global key, stores nothing, hides its panel after 55 s, and takes the keyboard only when the owner
// has not touched keyboard or pointer for 120 s.
import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let arguments = CommandLine.arguments
let tabCount = arguments.firstIndex(of: "--tabs").flatMap { arguments.indices.contains($0 + 1) ? Int(arguments[$0 + 1]) : nil } ?? 3
let demo = DemoApp(tabCount: tabCount)
app.delegate = demo
app.run()
