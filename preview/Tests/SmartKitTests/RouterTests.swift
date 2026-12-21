import AppKit
import Foundation
import Testing
@testable import SmartKit

/// Records what the card would have been asked.
@MainActor
final class FakePresenter: SmartPresenter, SmartPresenterState {
    var calls: [String] = []
    var isShowingCard = false
    var isShowingUnsaved = false
    func show(target: SmartTarget, from _: CGRect, in _: NSView, keysToCard: Bool) {
        calls.append("show \(target.url.lastPathComponent) line=\(target.line.map(String.init) ?? "-") keys=\(keysToCard) pane=\(target.sourcePaneID)")
        isShowingCard = true
    }

    func switchTo(target: SmartTarget) { calls.append("switch \(target.url.lastPathComponent)") }
    func showList(targets: [SmartTarget]) { calls.append("list \(targets.map(\.url.lastPathComponent).joined(separator: ","))") }
    func close() { calls.append("close"); isShowingCard = false }
}

/// A folder with one of each kind.
final class Things {
    let root: URL
    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "smartkit-router-\(getpid())-\(UUID().uuidString.prefix(6))")
        let fm = FileManager.default
        try fm.createDirectory(at: root.appending(path: "Klasör"), withIntermediateDirectories: true)
        try fm.createDirectory(at: root.appending(path: "Uygulama.app/Contents"), withIntermediateDirectories: true)
        try Data("let a = 1\n".utf8).write(to: root.appending(path: "a.swift"))
        try Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]).write(to: root.appending(path: "resim.png"))
        try Data("%PDF-1.4\n".utf8).write(to: root.appending(path: "belge.pdf"))
        try Data("<svg xmlns='http://www.w3.org/2000/svg'/>".utf8).write(to: root.appending(path: "ikon.svg"))
        try Data([0xCF, 0xFA, 0xED, 0xFE, 0, 0, 0, 0]).write(to: root.appending(path: "ikili"))
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.appending(path: "ikili").path)
        try Data("#!/bin/sh\necho hi\n".utf8).write(to: root.appending(path: "betik.sh"))
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.appending(path: "betik.sh").path)
    }

    func path(_ name: String) -> String { root.appending(path: name).standardizedFileURL.path }
    deinit { try? FileManager.default.removeItem(at: root) }
}

@MainActor
@Suite("What a ⌘-click does", .serialized)
struct RouterTests {
    let things: Things
    let opener = RecordingOpener()
    let presenter = FakePresenter()
    let router: SmartRouter
    let view = SmartTerminalView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
    var actions: [String] = []

    init() throws {
        things = try Things()
        router = SmartRouter(opener: opener)
        router.folderAction = .card // written for the card; Finder: FolderActionTests
        router.presenter = presenter
        view.paneID = "pane-1"
        view.router = router
    }

    func found(_ name: String, line: Int? = nil, folder: Bool = false) -> SmartFound {
        SmartFound(kind: .path(FoundPath(path: things.path(name), isFolder: folder, line: line, column: nil, spans: [])), spans: [])
    }

    func click(_ found: SmartFound) {
        router.activate(found, target: view.target(for: found)!, in: view, rect: .zero)
    }

    @Test func webOpensInTheBackground() {
        click(SmartFound(kind: .web("https://example.com/a?q=1"), spans: []))
        #expect(opener.take() == ["web https://example.com/a?q=1"])
    }

    @Test func otherSchemesAsk() {
        click(SmartFound(kind: .web("vscode://file/etc/hosts"), spans: []))
        #expect(opener.take().isEmpty)
        let question = view.subviews.compactMap { $0 as? LinkQuestionView }.first
        #expect(question != nil)
        question?.finish(true)
        #expect(opener.take() == ["url vscode://file/etc/hosts"])
        click(SmartFound(kind: .web("vscode://file/etc/hosts"), spans: []))
        view.subviews.compactMap { $0 as? LinkQuestionView }.last?.finish(false)
        #expect(opener.take().isEmpty)
    }

    @Test func codeSchemesNeverOpen() {
        router.openLink("javascript:alert(1)", shownText: nil, found: nil, in: view)
        router.openLink("smb://server/share", shownText: nil, found: nil, in: view)
        #expect(opener.take().isEmpty)
        #expect(view.subviews.compactMap { $0 as? LinkQuestionView }.isEmpty)
    }

    @Test func filesGoToTheCard() {
        click(found("a.swift", line: 12))
        #expect(presenter.calls == ["show a.swift line=12 keys=false pane=pane-1"])
        click(found("ikon.svg"))
        #expect(presenter.calls.last == "switch ikon.svg")
        click(found("Klasör", folder: true))
        #expect(presenter.calls.last == "switch Klasör")
        #expect(opener.take().isEmpty)
    }

    @Test func picturesGoToPreview() {
        click(found("resim.png"))
        click(found("belge.pdf"))
        #expect(opener.take() == ["open com.apple.Preview \(things.path("resim.png"))", "open com.apple.Preview \(things.path("belge.pdf"))"])
        #expect(presenter.calls.isEmpty)
    }

    @Test func nothingRuns() {
        click(found("Uygulama.app", folder: true))
        click(found("ikili"))
        #expect(opener.take() == ["reveal \(things.path("Uygulama.app"))", "reveal \(things.path("ikili"))"])
        // A text script is shown in the card, never run.
        click(found("betik.sh"))
        #expect(presenter.calls == ["show betik.sh line=- keys=false pane=pane-1"])
        #expect(opener.take().isEmpty)
    }

    @Test func handOffToTheEditor() {
        router.handOff(view.target(for: found("a.swift", line: 12))!, in: view)
        #expect(opener.take() == ["url vscode://file\(things.path("a.swift").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)!):12"])
        // No vscode: handler (an old install): its own tool.
        opener.handlers = [:]
        router.handOff(view.target(for: found("a.swift", line: 3))!, in: view)
        #expect(opener.take() == ["run /Applications/Visual Studio Code.app/Contents/Resources/app/bin/code -g \(things.path("a.swift")):3"])
        // Another editor from settings.
        router.editorID = "com.apple.TextEdit"
        opener.apps["com.apple.TextEdit"] = URL(filePath: "/System/Applications/TextEdit.app")
        router.handOff(view.target(for: found("a.swift", line: 3))!, in: view)
        #expect(opener.take() == ["open com.apple.TextEdit \(things.path("a.swift"))"])
    }

    @Test func menus() {
        let file = found("a.swift", line: 12)
        let target = view.target(for: file)!
        #expect(router.menuItems(for: file, target: target, selection: nil).map(\.id) == ["preview", "editor", "finder", "copy-path"])
        #expect(router.menuItems(for: file, target: target, selection: nil)[1].title == "Open in Visual Studio Code at line 12")
        let withSelection = router.menuItems(for: file, target: target, selection: "let a")
        #expect(withSelection.map(\.id) == ["copy", "preview", "editor", "finder", "copy-path"])
        #expect(withSelection[1].startsGroup)
        let folder = found("Klasör", folder: true)
        #expect(router.menuItems(for: folder, target: view.target(for: folder)!, selection: nil).map(\.id) == ["preview", "open-finder", "copy-path"])
        router.onNewTab = { _ in }
        #expect(router.menuItems(for: folder, target: view.target(for: folder)!, selection: nil).map(\.id) == ["preview", "open-finder", "new-tab", "copy-path"])
        let picture = found("resim.png")
        #expect(router.menuItems(for: picture, target: view.target(for: picture)!, selection: nil).map(\.id) == ["open-preview", "finder", "copy-path"])
        let web = SmartFound(kind: .web("https://example.com"), spans: [])
        #expect(router.menuItems(for: web, target: view.target(for: web)!, selection: nil).map(\.id) == ["browser", "copy-link"])
        let app = found("Uygulama.app", folder: true)
        #expect(router.menuItems(for: app, target: view.target(for: app)!, selection: nil).map(\.id) == ["finder", "copy-path"])
    }

    /// Every kind of file the card or Preview shows has "Show in Finder" in the menu, and it only selects the file (the
    /// owner, 2026-12-21). A folder has "Open in Finder", which opens the folder itself.
    @Test func everyFileCanBeShownInFinder() throws {
        let fm = FileManager.default
        for name in ["film.mp4", "ses.m4a", "BENIOKU.md", "fiyat.csv", "sayfa.html", "kayit.bin"] {
            try Data([0, 1, 2]).write(to: things.root.appending(path: name))
        }
        try fm.createDirectory(at: things.root.appending(path: "belge.rtfd"), withIntermediateDirectories: true)
        for (name, folder) in [("a.swift", false), ("ikon.svg", false), ("resim.png", false), ("belge.pdf", false), ("film.mp4", false), ("ses.m4a", false),
                               ("BENIOKU.md", false), ("fiyat.csv", false), ("sayfa.html", false), ("kayit.bin", false), ("betik.sh", false),
                               ("belge.rtfd", true), ("Uygulama.app", true)] {
            let file = found(name, folder: folder), target = view.target(for: file)!
            let items = router.menuItems(for: file, target: target, selection: nil)
            let item = items.first { $0.id == "finder" }
            #expect(item?.title == SmartKitStrings.showInFinder, "\(name): \(items.map(\.id))")
            guard let item else { continue }
            router.perform(item, found: file, target: target, selection: nil, rect: .zero, in: view)
            #expect(opener.take() == ["reveal \(target.url.path)"], "\(name)")
        }
    }

    @Test func menuActions() {
        let file = found("a.swift", line: 12)
        let target = view.target(for: file)!
        router.showMenu(for: file, target: target, selection: "secili", at: NSPoint(x: 100, y: 200), in: view)
        let menu = view.subviews.compactMap { $0 as? SmartMenuView }.first
        #expect(menu?.items.first?.id == "copy")
        menu?.choose(0)
        #expect(opener.take() == ["copy secili"])
        router.perform(SmartMenuItem(id: "copy-path", title: "", symbol: ""), found: file, target: target, selection: nil, rect: .zero, in: view)
        router.perform(SmartMenuItem(id: "finder", title: "", symbol: ""), found: file, target: target, selection: nil, rect: .zero, in: view)
        #expect(opener.take() == ["copy \(things.path("a.swift"))", "reveal \(things.path("a.swift"))"])
        // The menu sits inside the pane.
        router.showMenu(for: file, target: target, selection: nil, at: NSPoint(x: 590, y: 10), in: view)
        let edge = view.subviews.compactMap { $0 as? SmartMenuView }.last!
        #expect(view.bounds.contains(edge.frame))
        #expect(router.dismissPopups())
        #expect(!router.dismissPopups())
    }

    @Test func engineLinks() {
        // OSC 8 under ⌘-click goes through the same rules.
        #expect(router.engineWantsToOpen("https://example.com/x", in: view))
        #expect(opener.take() == ["web https://example.com/x"])
        #expect(router.engineWantsToOpen("javascript:alert(1)", in: view))
        #expect(opener.take().isEmpty)
        // A path the engine guessed that does not exist opens nothing.
        #expect(router.engineWantsToOpen("yok/boyle/bir.swift", in: view))
        #expect(opener.take().isEmpty)
        #expect(presenter.calls.isEmpty)
    }

    @Test func noCardYet() {
        router.presenter = nil
        click(found("a.swift"))
        #expect(opener.take().isEmpty)
        #expect(!router.listsTargets)
    }

    @Test func settingsReadOld() throws {
        let decoded = try JSONDecoder().decode(SmartSettings.self, from: Data("{}".utf8))
        #expect(decoded == SmartSettings(enabled: true, editorID: "com.microsoft.VSCode"))
        let off = try JSONDecoder().decode(SmartSettings.self, from: JSONEncoder().encode(SmartSettings(enabled: false, editorID: "dev.zed.Zed")))
        #expect(off.enabled == false && off.editorID == "dev.zed.Zed")
    }

    /// pack6: the card's buttons (SmartCardKit's `onAction`) go through the same doors and rules as a ⌘ gesture: the editor
    /// at the line, links by LinkPolicy (a code scheme never opens), pictures only to Preview, Finder only shows.
    @Test func theCardsButtonsUseTheSameRules() {
        let file = URL(filePath: things.path("a.swift"))
        router.openInEditor(SmartTarget(url: file, line: 7, column: 2, sourcePaneID: "pane-1"))
        #expect(opener.take() == ["url vscode://file\(things.path("a.swift").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)!):7:2"])
        router.openInBrowser(URL(string: "https://example.com/b")!)
        #expect(opener.take() == ["web https://example.com/b"])
        router.openInBrowser(URL(string: "javascript:alert(1)")!)
        #expect(opener.take().isEmpty)
        // An HTML file's card: the file itself in the browser; Finder where there is none.
        router.openInBrowser(URL(filePath: things.path("sayfa.html")))
        #expect(opener.take() == ["browser \(things.path("sayfa.html"))"])
        opener.hasBrowser = false
        router.openInBrowser(URL(filePath: things.path("sayfa.html")))
        #expect(opener.take() == ["reveal \(things.path("sayfa.html"))"])
        router.openInPreview(URL(filePath: things.path("resim.png")))
        #expect(opener.take() == ["open com.apple.Preview \(things.path("resim.png"))"])
        opener.apps["com.apple.Preview"] = nil
        router.openInPreview(URL(filePath: things.path("belge.pdf")))
        #expect(opener.take() == ["reveal \(things.path("belge.pdf"))"])
        router.revealInFinder(URL(filePath: things.path("ikili")))
        #expect(opener.take() == ["reveal \(things.path("ikili"))"])
        // No editor at all: nothing opens.
        opener.apps = [:]
        opener.handlers = [:]
        router.openInEditor(SmartTarget(url: file, line: 1, sourcePaneID: "pane-1"))
        #expect(opener.take().isEmpty)
    }
}
