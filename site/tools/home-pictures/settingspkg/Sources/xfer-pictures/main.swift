// xfer-pictures FILE OUTDIR [codes…]: the settings window with a settings file read and waiting (the card at the foot of
// the pane: what the file would change, Cancel and Apply), drawn as settings-demo's --window-pictures draws the window
// (WindowDemo.swift: the same context, bitmap and made-up desktop), in dark and light, for the sections in SECTIONS
// (default "general,appearance"). Names: <code>-<dark|light>-<section>.png, the app's language codes.
import AppKit
import LocaleKit
import NotchKit
import SettingsKit

func log(_ text: String) {
    print(text)
    fflush(stdout)
}

let args = Array(CommandLine.arguments.dropFirst().prefix { !$0.hasPrefix("-") })
guard args.count >= 2 else { log("usage: xfer-pictures FILE OUTDIR [codes…]"); exit(2) }
let file = URL(fileURLWithPath: args[0]), out = args[1]
let codes = args.count > 2 ? Array(args.dropFirst(2)) : AppLanguages.codes
let sections = (ProcessInfo.processInfo.environment["SECTIONS"] ?? "general,appearance").split(separator: ",").compactMap { SettingsWindowSection(rawValue: String($0)) }

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
MainActor.assumeIsolated {
    for code in codes {
        for dark in [true, false] {
            for section in sections {
                LanguageScope.$code.withValue(code) {
                    let model = SettingsModel()
                    model.themeID = "wombat"
                    model.mascotID = MascotKind.standard.rawValue
                    model.claudeAccounts = true
                    let view = SettingsWindowView(model: model, context: WindowPictures.context(for: model, lang: code))
                    view.reduceMotionOverride = true
                    view.section = section
                    let controller = SettingsWindowController(view: view)
                    controller.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                    controller.window.setContentSize(SettingsWindowMetrics.defaultSize)
                    let frame = controller.window.contentView?.superview ?? view
                    frame.layoutSubtreeIfNeeded()
                    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                    view.importSettings(from: file)
                    for _ in 0 ..< 8 {
                        frame.layoutSubtreeIfNeeded()
                        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    }
                    log("\(code) \(dark ? "dark" : "light") \(section.rawValue): \(view.transferSummary)")
                    defer { controller.window.close() }
                    guard let window = WindowPictures.bitmap(of: frame), let picture = WindowPictures.onDesktop(window, dark: dark) else { return log("failed") }
                    let path = "\(out)/\(code)-\(dark ? "dark" : "light")-\(section.rawValue).png"
                    log("picture \(WindowPictures.write(picture, to: path) ? path : "failed") \(picture.pixelsWide)x\(picture.pixelsHigh)")
                }
            }
        }
    }
}
