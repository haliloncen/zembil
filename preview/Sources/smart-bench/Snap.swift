// smart-bench snap DIR: the pictures of the smart view, drawn without a screen.
//   marks.png       ⌘ over a path in Claude Code's fullscreen view, dark above, light below
//   menu.png        ⌘-right-click on a path with text selected: Copy first, then Zembil's items
//   chip-ssh.png    ⌘ over a web link in an ssh session: links only
//   chip-local.png  ⌘ over a path while psql is in front: "local:"
//   narrow-chip.png, narrow-menu.png, narrow-question-dark.png, narrow-question-light.png
//                   a 24-column pane: the chip keeps the name, the menu and the link question stay inside
import AppKit
import Foundation
import SmartBench
import SmartKit

@MainActor func snap(into folder: URL, workspace: String) throws {
    SmartTerminalView.drawsGlassStandIn = true
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let dark = CGColor(srgbRed: 0x17 / 255, green: 0x17 / 255, blue: 0x17 / 255, alpha: 1)
    let light = CGColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 0xFD / 255, alpha: 1)

    // Marks, dark and light.
    var halves: [CGImage] = []
    for isDark in [true, false] {
        let host = try BenchHost(columns: 122, rows: 40, makeView: { SmartTerminalView(frame: $0) }, controller: isDark ? nil : BenchHost.lightController)
        defer { host.close() }
        host.feed(BenchWorkspace.fixture("claude-fullscreen") ?? Data())
        let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true)
        rig.view.theme = isDark ? .dark : .light
        guard let cell = host.find("src/a.swift", offset: 4) else { throw BenchHost.BenchError.noSurface }
        host.move(to: host.center(cell), flags: .command)
        host.pump(0.3)
        print("marks \(isDark ? "dark" : "light"): \(rig.take())")
        guard let image = host.picture(background: isDark ? dark : light) else { throw BenchHost.BenchError.noSurface }
        try BenchHost.write(image, to: folder.appending(path: isDark ? "marks-dark.png" : "marks-light.png"))
        halves.append(image)
    }
    if halves.count == 2 { try BenchHost.write(stack(halves), to: folder.appending(path: "marks.png")) }

    // The menu, with a selection, in the classic view (the mouse is the terminal's there).
    do {
        let host = try BenchHost(columns: 122, rows: 40, makeView: { SmartTerminalView(frame: $0) })
        defer { host.close() }
        host.feed(BenchWorkspace.fixture("claude-classic") ?? Data())
        let rig = BenchRig(host: host, program: .claude, workspace: workspace, enabled: true)
        rig.router.onNewTab = { _ in }
        guard let cell = host.find("src/a.swift", offset: 4), let words = host.find("README.md") else { throw BenchHost.BenchError.noSurface }
        host.drag(from: host.center(words), to: host.center(.init(column: words.column + 8, row: words.row)))
        host.rightClick(at: host.center(cell), flags: .command)
        host.pump(0.3)
        print("menu: \(rig.take()) selection \(host.view.hasTextSelection)")
        let menu = host.view.subviews.last { $0.frame.width > 200 && !$0.isHidden } ?? host.view
        let around = menu.frame.union(host.rect(of: "src/a.swift") ?? menu.frame).insetBy(dx: -150, dy: -50).intersection(host.view.bounds)
        guard let image = host.picture(background: dark, crop: around) else { throw BenchHost.BenchError.noSurface }
        try BenchHost.write(image, to: folder.appending(path: "menu.png"))
    }

    // ssh: only links. And psql: paths of this Mac are "local:".
    for (name, program, text, needle) in [
        ("chip-ssh.png", SmartScope.Program.remote("ssh"), Session.ssh, "example.com"),
        ("chip-local.png", .other("psql"), Session.psql, "src/a.swift"),
    ] {
        let host = try BenchHost(columns: 100, rows: 12, makeView: { SmartTerminalView(frame: $0) })
        defer { host.close() }
        host.feed(Data(text.utf8))
        let rig = BenchRig(host: host, program: program, workspace: workspace, enabled: true)
        guard let cell = host.find(needle, offset: 3) else { throw BenchHost.BenchError.noSurface }
        host.move(to: host.center(cell), flags: .command)
        host.pump(0.3)
        print("\(name): \(rig.take())")
        guard let image = host.picture(background: dark) else { throw BenchHost.BenchError.noSurface }
        try BenchHost.write(image, to: folder.appending(path: name))
    }
    // A narrow pane, 24 columns: the chip keeps the name and the line, the menu and the question fit.
    for isDark in [true, false] {
        let host = try BenchHost(columns: 24, rows: 9, makeView: { SmartTerminalView(frame: $0) }, controller: isDark ? nil : BenchHost.lightController)
        defer { host.close() }
        host.feed(Data(Session.narrow.utf8))
        let rig = BenchRig(host: host, program: .shell, workspace: workspace, enabled: true)
        rig.view.theme = isDark ? .dark : .light
        let background = isDark ? dark : light
        guard let cell = host.find("src/a.swift", offset: 3) else { throw BenchHost.BenchError.noSurface }
        if isDark {
            host.move(to: host.center(cell), flags: .command)
            host.pump(0.3)
            print("narrow chip: \(rig.take())")
            guard let chip = host.picture(background: background) else { throw BenchHost.BenchError.noSurface }
            try BenchHost.write(chip, to: folder.appending(path: "narrow-chip.png"))
            host.rightClick(at: host.center(cell), flags: .command)
            host.pump(0.3)
            print("narrow menu: \(rig.take())")
            guard let menu = host.picture(background: background) else { throw BenchHost.BenchError.noSurface }
            try BenchHost.write(menu, to: folder.appending(path: "narrow-menu.png"))
            rig.router.dismissPopups()
            host.pump(0.4)
        }
        // A link of another kind asks first; the app that would take it is the bench's pretend Visual Studio Code.
        _ = rig.router.engineWantsToOpen("vscode://file\(workspace)/src/a.swift:2", in: rig.view)
        host.pump(0.3)
        print("narrow question: \(rig.take())")
        guard let question = host.picture(background: background) else { throw BenchHost.BenchError.noSurface }
        try BenchHost.write(question, to: folder.appending(path: isDark ? "narrow-question-dark.png" : "narrow-question-light.png"))
    }
    print("snap: written to \(folder.path)")
}

/// Made-up sessions; no real host, user or file.
enum Session {
    static let ssh = """
    \u{1B}[1;32mdeploy@build-01\u{1B}[0m:\u{1B}[1;34m~/app\u{1B}[0m$ cat NOTES.md\r
    Deploy notes for the app.\r
    Logs: /var/log/app/server.log:120\r
    Guide: https://example.com/deploy/guide?step=3\r
    Settings live in src/config/settings.yaml\r
    \u{1B}[1;32mdeploy@build-01\u{1B}[0m:\u{1B}[1;34m~/app\u{1B}[0m$ \r

    """
    static let narrow = """
    $ cat yollar.txt\r
    src/a.swift:2\r
    README.md\r
    $ \r

    """
    static let psql = """
    bench=# \\copy users TO 'yollar.txt' CSV\r
    COPY 3\r
    bench=# \\i src/a.swift\r
    psql:src/a.swift:1: ERROR:  syntax error at or near "let"\r
    bench=# \r

    """
}

func stack(_ images: [CGImage]) throws -> CGImage {
    let gap = 24, width = images.map(\.width).max() ?? 0, height = images.map(\.height).reduce(0, +) + gap * (images.count - 1)
    guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw BenchHost.BenchError.noSurface }
    context.setFillColor(CGColor(gray: 0.5, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    var y = height
    for image in images {
        y -= image.height
        context.draw(image, in: CGRect(x: 0, y: y, width: image.width, height: image.height))
        y -= gap
    }
    guard let out = context.makeImage() else { throw BenchHost.BenchError.noSurface }
    return out
}
