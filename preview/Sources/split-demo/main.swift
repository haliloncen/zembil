// Split lane: real shells in nested splits, driven by `ctl split <cmd> [arg]` (docs/v2/split.md).
//
//   --zdotdir DIR     the shells read this folder's .zshrc instead of the user's own (neutral captures)
//   --pty-interval N  the shell hears of a new size at most every N ms (default 0 = every time)
//   --light           a light theme
import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let demo = SplitDemo(arguments: CommandLine.arguments)
app.delegate = demo
app.run()
