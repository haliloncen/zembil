// smart-bench hints DIR: hints on hover, drawn without a screen. The pointer rests (no ⌘) on a folder, a file with
// :line:column and a link in a made-up build log; each picture shows the dashed underline, the tip and a drawn arrow
// where the pointer is. Dark and light, English and Turkish (and German, the widest), one sheet per language. The folder
// twice, as "⌘-click on a folder" sets it: Finder (the app's default, `folder`) and the card (`folder-card`); and the ⌘ chip
// over it in both ways.
//   hints-<lang>-<kind>-<dark|light>.png, hints-<lang>.png (the sheet), hints-underline-only.png,
//   hints-<lang>-folder-chip-<finder|card>-<dark|light>.png
// smart-bench cost: what one look at rest costs, and the whole rest with the kind and the tip's layout, in this build, on
// Claude's recorded screens.
import AppKit
import Foundation
import GhosttyTerminalFixed
import LocaleKit
import SmartBench
import SmartKit

enum HintSession {
    /// A build in a made-up project: no real host, user or file of anybody's.
    static let log = """
    \u{1B}[1;34m~/proje\u{1B}[0m $ swift build\r
    Building for debugging...\r
    \u{1B}[1msrc/a.swift:2:9: \u{1B}[31merror:\u{1B}[39m cannot find 'c' in scope\u{1B}[0m\r
        let b = c\r
                \u{1B}[32m^\u{1B}[0m\r
    Build log written to çalışma/ and README.md updated.\r
    Help: https://example.com/docs/build-errors\r
    \u{1B}[1;34m~/proje\u{1B}[0m $ \r

    """

    /// What the pointer rests on: the needle, how far into it, the picture's name and what ⌘-click does with a folder.
    static let spots: [(name: String, needle: String, offset: Int, folders: SmartFolderAction)] = [
        ("folder", "çalışma/", 3, .finder),
        ("folder-card", "çalışma/", 3, .card),
        ("file", "src/a.swift:2:9", 5, .finder),
        ("link", "example.com/docs", 6, .finder),
    ]
}

@MainActor func hints(into folder: URL, workspace: String) throws {
    SmartTerminalView.drawsGlassStandIn = true
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let dark = CGColor(srgbRed: 0x17 / 255, green: 0x17 / 255, blue: 0x17 / 255, alpha: 1)
    let light = CGColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 0xFD / 255, alpha: 1)
    for language in ["en", "tr", "de"] {
        var sheet: [CGImage] = []
        for spot in HintSession.spots {
            var pair: [CGImage] = []
            for isDark in [true, false] {
                let image = try LanguageScope.$code.withValue(language) {
                    try picture(spot.needle, offset: spot.offset, dark: isDark, background: isDark ? dark : light, workspace: workspace, hints: .underlineAndTip,
                                folders: spot.folders)
                }
                try BenchHost.write(image, to: folder.appending(path: "hints-\(language)-\(spot.name)-\(isDark ? "dark" : "light").png"))
                pair.append(image)
            }
            sheet.append(try side(pair))
        }
        try BenchHost.write(stack(sheet), to: folder.appending(path: "hints-\(language).png"))
        // ⌘ held over the folder: the chip says what the click does.
        for mode in SmartFolderAction.allCases {
            for isDark in [true, false] {
                let image = try LanguageScope.$code.withValue(language) {
                    try picture("çalışma/", offset: 3, dark: isDark, background: isDark ? dark : light, workspace: workspace, hints: .underlineAndTip,
                                folders: mode, command: true, columns: 130)
                }
                try BenchHost.write(image, to: folder.appending(path: "hints-\(language)-folder-chip-\(mode.rawValue)-\(isDark ? "dark" : "light").png"))
            }
        }
    }
    // "Underline only": the same rest without the tip.
    let only = try picture("çalışma/", offset: 3, dark: true, background: dark, workspace: workspace, hints: .underline)
    try BenchHost.write(only, to: folder.appending(path: "hints-underline-only.png"))
    print("hints: written to \(folder.path)")
}

/// One rest, cropped around the target and the tip, with the arrow drawn where the pointer is. `command`: ⌘ held instead
/// (the mark and the chip).
@MainActor private func picture(_ needle: String, offset: Int, dark: Bool, background: CGColor, workspace: String, hints: SmartHoverHints,
                                folders: SmartFolderAction = .finder, command: Bool = false, columns: Int = 76) throws -> CGImage
{
    // The chip gives its hint up first when the path is long (the bench folder is a temporary one): wider for ⌘.
    let host = try BenchHost(columns: columns, rows: 10, makeView: { SmartTerminalView(frame: $0) }, controller: dark ? nil : BenchHost.lightController)
    defer { host.close() }
    host.feed(Data(HintSession.log.utf8))
    let rig = BenchRig(host: host, program: .shell, workspace: workspace, enabled: true, hints: hints, folders: folders)
    rig.view.theme = dark ? .dark : .light
    guard let cell = host.find(needle, offset: offset) else { throw BenchHost.BenchError.noSurface }
    let pointer = host.center(cell)
    host.move(to: NSPoint(x: 2, y: 2))
    if command {
        host.move(to: pointer, flags: .command)
        host.pump(0.3)
    } else {
        host.move(to: pointer)
        host.pump(SmartTerminalView.restSeconds + 0.3)
    }
    print("\(needle) \(folders.rawValue)\(command ? " ⌘" : "") \(dark ? "dark" : "light") \(LanguageScope.code ?? "en"): \(rig.take())")
    guard let whole = host.picture(background: background) else { throw BenchHost.BenchError.noSurface }
    return try withArrow(whole, at: pointer, in: host.view.bounds)
}

/// The system's arrow, drawn at the pointer's place (a picture has no real pointer).
private func withArrow(_ image: CGImage, at point: NSPoint, in bounds: NSRect) throws -> CGImage {
    let scale = CGFloat(image.width) / bounds.width
    guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw BenchHost.BenchError.noSurface }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let arrow = NSCursor.arrow
    if let cg = arrow.image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
        let size = arrow.image.size, hot = arrow.hotSpot
        // The hot spot is from the image's top left; the context's origin is bottom left.
        let rect = CGRect(x: (point.x - hot.x) * scale, y: (point.y - (size.height - hot.y)) * scale, width: size.width * scale, height: size.height * scale)
        context.draw(cg, in: rect)
    }
    guard let out = context.makeImage() else { throw BenchHost.BenchError.noSurface }
    return out
}

func side(_ images: [CGImage]) throws -> CGImage {
    let gap = 24, width = images.map(\.width).reduce(0, +) + gap * (images.count - 1), height = images.map(\.height).max() ?? 0
    guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw BenchHost.BenchError.noSurface }
    context.setFillColor(CGColor(gray: 0.5, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    var x = 0
    for image in images {
        context.draw(image, in: CGRect(x: x, y: height - image.height, width: image.width, height: image.height))
        x += image.width + gap
    }
    guard let out = context.makeImage() else { throw BenchHost.BenchError.noSurface }
    return out
}

/// Looks at rest on the recorded screens of Claude Code, each target and plain text, timed one by one.
@MainActor func cost(workspace: String) throws {
    var times: [Double] = [], rests: [Double] = []
    for (fixture, needles) in [("claude-fullscreen", ["src/a.swift", "README.md", "plain sentences", "CokUzun"]), ("claude-classic", ["src/a.swift", "README.md", "example.com"])] {
        let host = try BenchHost(columns: 122, rows: 40, makeView: { SmartTerminalView(frame: $0) })
        defer { host.close() }
        host.feed(BenchWorkspace.fixture(fixture) ?? Data())
        let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true, hints: .underlineAndTip)
        for _ in 0 ..< 25 {
            for needle in needles {
                guard let cell = host.find(needle, offset: 2) else { continue }
                host.move(to: NSPoint(x: 2, y: 2))
                host.move(to: host.center(cell))
                rig.view.restHoverNow()
            }
        }
        times += rig.view.hoverLookSeconds
        rests += rig.view.hoverRestSeconds
    }
    times.sort()
    rests.sort()
    func ms(_ list: [Double], _ q: Double) -> String { String(format: "%.3f", list[min(list.count - 1, Int(Double(list.count) * q))] * 1000) }
    print("cost: \(times.count) looks at rest, median \(ms(times, 0.5)) ms, 90th \(ms(times, 0.9)) ms, worst \(ms(times, 1)) ms")
    print("cost: the whole rest (look, kind, tip), median \(ms(rests, 0.5)) ms, 90th \(ms(rests, 0.9)) ms, worst \(ms(rests, 1)) ms")
}
