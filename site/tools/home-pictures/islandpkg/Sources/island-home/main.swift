// island-home OUTDIR [codes…]: the notch island and the menu bar capsule in each state, as Zembil draws them (NotchKit's
// IslandPicture, off screen, no window ordered in), over a plain made-up desktop with an empty menu bar. Every language
// Zembil ships in one run (LanguageScope), named by the app's codes: <code>-<picture>.png at 2x.
//
//   working   the island at rest while Claude Code works (the ring on the left, the tool's mark on the right)
//   waiting   the card that hangs down when Claude Code waits for an approval (Open Tab, the key cap)
//   done      the card when a command ends well (pnpm test · 214 passed)
//   failed    the card when a command fails (cargo test · 3 failed)
//   list      the hover list: everything that runs, with a progress figure
//   capsule   a display without a notch: the capsule in the middle of the menu bar while Claude Code works
//   update    the island's notice when an update is ready (Zembil 0.3 is ready, Restart Now, Release Notes)
//
// The update's words come from UpdateKit's catalog in the sources (UpdateKit links Sparkle; this tool does not).
import AppKit
import LocaleKit
import NotchKit
import SideChannel
import ToolKit
import ToolMarks

setvbuf(stdout, nil, _IOLBF, 0)
let args = Array(CommandLine.arguments.dropFirst().prefix { $0 != "-AppleLanguages" })
let out = args.first ?? "/tmp/island-home"
let codes = args.count > 1 ? Array(args.dropFirst()) : AppLanguages.codes
let only = ProcessInfo.processInfo.environment["ONLY"].map { Set($0.split(separator: ",").map(String.init)) }

@MainActor func reading(_ line: String, _ activity: ToolActivity? = nil, counts: TestCounts? = nil) -> ToolReading {
    var sense = ToolSense()
    sense.handle(.semanticPrompt(.commandStart(commandLine: line)))
    var r = sense.current!
    if let activity { r.activity = activity }
    r.counts = counts
    return r
}

@MainActor
func model(_ entries: [(NotchState, String, String, String, ToolReading?, Double?)]) -> NotchModel {
    var m = NotchModel()
    for (state, tab, name, text, r, progress) in entries {
        // As the app does: a result's line does not repeat the command its headline names.
        let line = state == .done || state == .failed ? r?.detail(text) ?? text : text
        m.apply(state: state, tab: tab, name: name, text: line, progress: progress, headline: r.map { $0.sentence }, what: r?.label,
                started: RunClock.now - 42, mark: r?.mark, status: r?.stateWords)
    }
    return m
}

/// UpdateKit's words, read from its catalog in the app's sources.
let updateStrings: [String: Any] = {
    // islandpkg/Sources/island-home → the app's Sources through the NotchKit link.
    let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("NotchKit").resolvingSymlinksInPath().deletingLastPathComponent()
    let url = sources.appendingPathComponent("UpdateKit/Resources/Localizable.xcstrings")
    guard let data = try? Data(contentsOf: url), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        print("no UpdateKit catalog at \(url.path)"); return [:]
    }
    return json["strings"] as? [String: Any] ?? [:]
}()

@MainActor func updateWord(_ key: String, _ code: String) -> String {
    let entry = updateStrings[key] as? [String: Any]
    let unit = ((entry?["localizations"] as? [String: Any])?[code] as? [String: Any])?["stringUnit"] as? [String: Any]
    if unit == nil, code != "en" { print("  missing \(code): \(key)") }
    return unit?["value"] as? String ?? key
}

/// A made-up desktop with an empty menu bar (no menus, no logo), the island drawn over it.
@MainActor func onDesktop(_ island: CGImage, bar: CGFloat) -> CGImage? {
    let w = island.width, h = island.height
    guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    let colors = [NSColor(red: 0.17, green: 0.29, blue: 0.40, alpha: 1), NSColor(red: 0.11, green: 0.17, blue: 0.23, alpha: 1)].map(\.cgColor)
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: CGFloat(w) * 0.3, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.setFillColor(NSColor(white: 0, alpha: 0.35).cgColor)
    ctx.fill(CGRect(x: 0, y: CGFloat(h) - bar * 2, width: CGFloat(w), height: bar * 2))
    ctx.draw(island, in: CGRect(x: 0, y: 0, width: w, height: h))
    return ctx.makeImage()
}

func write(_ image: CGImage, to path: String) {
    guard let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return print("cannot write \(path)") }
    CGImageDestinationAddImage(dest, image, nil)
    print("wrote \(path): \(CGImageDestinationFinalize(dest)) \(image.width)x\(image.height)")
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
let size = CGSize(width: 600, height: 200)
MainActor.assumeIsolated {
    for code in codes {
        LanguageScope.$code.withValue(code) {
            let claude = reading("claude", .working), passed = reading("pnpm test", .done, counts: TestCounts(passed: 214, failed: 0))
            var asks = reading("claude", .waiting)
            asks.asks = .permission
            let compose = reading("docker compose up"), failed = reading("cargo test", .failed, counts: TestCounts(passed: 211, failed: 3))
            var update = NotchModel()
            update.apply(state: .done, tab: "update", name: updateWord("It installs when you quit.", code), text: "", progress: nil,
                         headline: updateWord("Zembil %@ is ready", code).replacingOccurrences(of: "%@", with: "0.3"),
                         actions: [NotchAction(id: "restart", title: updateWord("Restart Now", code)), NotchAction(id: "notes", title: updateWord("Release Notes", code))],
                         now: 0)
            let jobs: [(String, NotchModel, IslandPicture.Look, Bool, Bool)] = [
                ("working", model([(.busy, "1", "web", "", claude, nil)]), .rest, false, false),
                ("waiting", model([(.waiting, "2", "api", "Bash: pnpm db:migrate --env test", asks, nil)]), .card, false, false),
                ("done", model([(.done, "3", "web", "pnpm test", passed, nil)]), .card, false, false),
                ("failed", model([(.failed, "6", "core", "cargo test", failed, nil)]), .card, false, false),
                ("list", model([(.busy, "1", "web", "", claude, nil), (.busy, "4", "infra", "docker compose up", compose, nil),
                                (.busy, "5", "web", "pnpm test", reading("pnpm test"), 0.4)]), .list, false, false),
                ("capsule", model([(.busy, "1", "web", "", claude, nil)]), .rest, true, false),
                ("update", update, .card, false, false),
            ]
            for (name, m, look, plain, telling) in jobs where only?.contains(name) ?? true {
                guard let island = IslandPicture.render(m, look: look, plain: plain, telling: telling, size: size),
                      let picture = onDesktop(island, bar: plain ? 30 : 37) else { print("failed \(code)-\(name)"); continue }
                write(picture, to: "\(out)/\(code)-\(name).png")
            }
        }
    }
}
