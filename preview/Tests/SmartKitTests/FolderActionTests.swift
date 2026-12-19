import AppKit
import Foundation
import LocaleKit
import Testing
@testable import SmartKit

/// "⌘-click on a folder" (feat/v2-folder-finder, the owner's request of 2026-12-18): a folder of this Mac opens in Finder
/// by default, the card stays one setting (or ⌥⌘-click) away, and the tip, the chip and the click are one decision
/// (`SmartRouter.outcome`), so they never disagree. Nothing leaves the process: the opener writes lines.
@MainActor
@Suite("⌘-click on a folder", .serialized)
struct FolderActionTests {
    let things: Things
    let opener = RecordingOpener()
    let presenter = FakePresenter()
    let router: SmartRouter
    let view = SmartTerminalView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
    var did: [String] = []

    init() throws {
        things = try Things()
        router = SmartRouter(opener: opener)
        router.presenter = presenter
        view.paneID = "pane-1"
        view.router = router
    }

    func found(_ name: String, folder: Bool = false) -> SmartFound {
        SmartFound(kind: .path(FoundPath(path: things.path(name), isFolder: folder, line: nil, column: nil, spans: [])), spans: [])
    }

    @discardableResult
    func click(_ found: SmartFound, card: Bool = false) -> HintKind? {
        router.activate(found, target: view.target(for: found)!, in: view, rect: .zero, card: card)
    }

    @Test func theDefaultIsFinderEverywhere() {
        // One default (the checker, 2026-12-18: the router's was the card, the settings' Finder, and a router made outside
        // `SmartFeature` would have shown the card under a Finder tip). The bench and the older tests set the card
        // themselves (`BenchRig(folders:)` defaults to it).
        #expect(SmartFolderAction.standard == .finder)
        #expect(SmartSettings().folderAction == .finder)
        #expect(SmartRouter().folderAction == .finder)
        #expect(SmartTerminalView(frame: .zero).outcome(of: found("Klasör", folder: true)) == .finder, "a view without a router")
        #expect(SmartFeature(settings: SmartSettings(), opener: RecordingOpener()).router.folderAction == .finder)
        let feature = SmartFeature(settings: SmartSettings(folderAction: .card), opener: RecordingOpener())
        #expect(feature.router.folderAction == .card)
        feature.settings.folderAction = .finder
        #expect(feature.router.folderAction == .finder)
        // Stored names: never renamed (settings files, `smartFolderAction`).
        #expect(SmartFolderAction.allCases.map(\.rawValue) == ["finder", "card"])
    }

    @Test func inFinderModeAFolderOpensInFinder() {
        router.folderAction = .finder
        var lines: [String] = []
        router.onAction = { lines.append($0) }
        let folder = found("Klasör", folder: true)
        #expect(click(folder) == .folderInFinder)
        // The folder itself, in Finder (not selected in its parent), and no card.
        #expect(opener.take() == ["folder \(things.path("Klasör"))"])
        #expect(lines == ["finder \(things.path("Klasör"))"])
        #expect(presenter.calls.isEmpty)
        // Everything else is as before: files to the card, pictures to Preview, apps and binaries only shown.
        #expect(click(found("a.swift")) == .file)
        #expect(presenter.calls == ["show a.swift line=- keys=false pane=pane-1"])
        #expect(click(found("resim.png")) == .picture)
        #expect(click(found("Uygulama.app", folder: true)) == .app)
        #expect(click(found("ikili")) == .app)
        #expect(opener.take() == ["open com.apple.Preview \(things.path("resim.png"))", "reveal \(things.path("Uygulama.app"))", "reveal \(things.path("ikili"))"])
    }

    @Test func theCardSettingIsTodaysBehaviour() {
        router.folderAction = .card
        #expect(click(found("Klasör", folder: true)) == .folder)
        #expect(presenter.calls == ["show Klasör line=- keys=false pane=pane-1"])
        #expect(opener.take().isEmpty)
        // ⌥⌘ is not ours in this setting: nothing to take.
        #expect(!router.opensCard(found("Klasör", folder: true), in: view))
    }

    /// ⌥⌘-click on a folder that ⌘-click opens in Finder: its card. Only there; a file, an app or the card setting are not
    /// taken (the gesture goes on to the program as before, `SmartTerminalView.wantsCard`).
    @Test func optionCommandClickStillShowsTheCard() {
        router.folderAction = .finder
        let folder = found("Klasör", folder: true)
        #expect(router.opensCard(folder, in: view))
        #expect(!router.opensCard(found("a.swift"), in: view))
        #expect(!router.opensCard(found("Uygulama.app", folder: true), in: view))
        #expect(!router.opensCard(SmartFound(kind: .web("https://example.com"), spans: []), in: view))
        // The kind it answered is the card's: the Finder tip stays until ⌘-click itself opened Finder.
        #expect(click(folder, card: true) == .folder)
        #expect(presenter.calls == ["show Klasör line=- keys=false pane=pane-1"])
        #expect(opener.take().isEmpty)
        // `card` means nothing for anything else.
        #expect(click(found("ikili"), card: true) == .app)
        #expect(opener.take() == ["reveal \(things.path("ikili"))"])
    }

    /// A pane that shows another host (ssh, a container, an OSC 7 from elsewhere) never sends a folder to Finder, whatever
    /// the setting: our rules verify no path there today, and this keeps it so if one ever is.
    @Test func aRemoteFolderNeverTriesFinder() {
        router.folderAction = .finder
        let folder = found("Klasör", folder: true)
        for scope in [SmartScope(program: .remote("ssh")), SmartScope(program: .shell, remoteHost: true), SmartScope(program: .remote("kubectl"))] {
            view.scope = { scope }
            #expect(view.outcome(of: folder) == .card(folder: true), "\(scope)")
            #expect(!router.opensCard(folder, in: view), "\(scope)")
            presenter.isShowingCard = false
            presenter.calls = []
            #expect(click(folder) == .folder, "\(scope)")
            #expect(presenter.calls == ["show Klasör line=- keys=false pane=pane-1"], "\(scope)")
            #expect(opener.take().isEmpty, "\(scope)")
            #expect(LanguageScope.$code.withValue("en") { view.tipText(HintKind(view.outcome(of: folder))) } == "⌘-click to look inside")
        }
        // The same decision without a view: remote keeps the card.
        #expect(SmartRouter.outcome(of: folder, folders: .finder, remote: true) == .card(folder: true))
        #expect(SmartRouter.outcome(of: folder, folders: .finder, remote: false) == .finder)
    }

    /// A symbolic link to a folder is a folder (the checker, 2026-12-18: /tmp, /etc, /var, Homebrew's `opt/<name>` and linked
    /// project folders showed the file card, a file icon and "⌘-click to preview"; URL resource values describe the link,
    /// not what it points to). Both settings, the tip, the chip, its icon, the menu and the click; a link to a file or to an
    /// app keeps the rules of what it points to.
    @Test func aLinkedFolderFollowsTheSettingToo() throws {
        let fm = FileManager.default
        try fm.createSymbolicLink(atPath: things.path("bağ"), withDestinationPath: things.path("Klasör"))
        try fm.createSymbolicLink(atPath: things.path("göreli"), withDestinationPath: "Klasör")
        try fm.createSymbolicLink(atPath: things.path("dosya-bağı.swift"), withDestinationPath: things.path("a.swift"))
        try fm.createSymbolicLink(atPath: things.path("uygulama-bağı"), withDestinationPath: things.path("Uygulama.app"))
        try fm.createSymbolicLink(atPath: things.path("zincir"), withDestinationPath: "bağ") // a link to a link
        try fm.createSymbolicLink(atPath: things.path("kırık"), withDestinationPath: "yok") // to nothing
        #expect(FileProbe.pointee(of: URL(filePath: things.path("zincir"))).path == URL(filePath: things.path("Klasör")).path)
        #expect(FileProbe.pointee(of: URL(filePath: things.path("a.swift"))) == URL(filePath: things.path("a.swift")), "not a link: as it is")
        #expect(FileProbe.nature(of: URL(filePath: things.path("kırık"))) == .file, "a broken link stays what it was")
        for name in ["bağ", "göreli", "zincir"] {
            let link = found(name, folder: true) // PathFinder's check follows the link (`stat`): a folder
            #expect(FileProbe.nature(of: URL(filePath: things.path(name))) == .folder)
            #expect(view.chipContent(for: link).icon == .folder, "\(name)")
            #expect(router.menuItems(for: link, target: view.target(for: link)!, selection: nil).map(\.id) == ["preview", "open-finder", "copy-path"])
            for (action, outcome, chip, english) in [
                (SmartFolderAction.finder, SmartRouter.Outcome.finder, SmartKitStrings.folderInFinderHint, "⌘-click to open in Finder"),
                (.card, .card(folder: true), SmartKitStrings.folderPreview, "⌘-click to look inside"),
            ] {
                router.folderAction = action
                #expect(view.outcome(of: link) == outcome, "\(name) \(action)")
                #expect(view.chipContent(for: link).hint == chip, "\(name) \(action)")
                #expect(LanguageScope.$code.withValue("en") { view.tipText(HintKind(view.outcome(of: link))) } == english)
                presenter.isShowingCard = false
                presenter.calls = []
                #expect(click(link) == HintKind(outcome), "\(name) \(action)")
                if action == .finder {
                    // The link as it was printed; the real opener opens the folder it points to.
                    #expect(opener.take() == ["folder \(things.path(name))"])
                    #expect(presenter.calls.isEmpty)
                    #expect(router.opensCard(link, in: view), "⌥⌘-click: its card")
                } else {
                    #expect(opener.take().isEmpty)
                    #expect(presenter.calls == ["show \(name) line=- keys=false pane=pane-1"])
                }
            }
        }
        // A link to a file is a file, a link to an app an app.
        router.folderAction = .finder
        #expect(view.outcome(of: found("dosya-bağı.swift")) == .card(folder: false))
        #expect(view.outcome(of: found("uygulama-bağı", folder: true)) == .reveal)
        #expect(view.chipContent(for: found("uygulama-bağı", folder: true)).icon == .app)
        // The system's own links, where the Mac has them.
        for system in ["/tmp", "/etc", "/var"] where (try? fm.destinationOfSymbolicLink(atPath: system)) != nil {
            let found = SmartFound(kind: .path(FoundPath(path: system, isFolder: true, line: nil, column: nil, spans: [])), spans: [])
            #expect(SmartRouter.outcome(of: found, folders: .finder, remote: false) == .finder, "\(system)")
            #expect(SmartRouter.outcome(of: found, folders: .card, remote: false) == .card(folder: true), "\(system)")
        }
    }

    /// An OSC 8 `file://` link to a folder of this Mac follows the setting as a printed path does.
    @Test func aFolderLinkFollowsTheSetting() {
        let link = URL(filePath: things.path("Klasör"), directoryHint: .isDirectory).absoluteString
        router.folderAction = .finder
        #expect(router.engineWantsToOpen(link, in: view))
        #expect(opener.take() == ["folder \(things.path("Klasör"))"])
        #expect(presenter.calls.isEmpty)
        router.folderAction = .card
        #expect(router.engineWantsToOpen(link, in: view))
        #expect(opener.take().isEmpty)
        #expect(presenter.calls == ["show Klasör line=- keys=false pane=pane-1"])
        // A file link is the card's in both settings.
        router.folderAction = .finder
        presenter.isShowingCard = false
        #expect(router.engineWantsToOpen(URL(filePath: things.path("a.swift")).absoluteString, in: view))
        #expect(presenter.calls.last == "show a.swift line=- keys=false pane=pane-1")
        #expect(opener.take().isEmpty)
    }

    /// The hover tip, the ⌘ chip and the click say and do the same thing in both settings.
    @Test func theTipAndTheChipSayWhatTheClickDoes() {
        let folder = found("Klasör", folder: true)
        for (action, kind, chip, english, turkish) in [
            (SmartFolderAction.finder, HintKind.folderInFinder, SmartKitStrings.folderInFinderHint, "⌘-click to open in Finder", "Finder'da açmak için ⌘ ile tıkla"),
            (.card, .folder, SmartKitStrings.folderPreview, "⌘-click to look inside", "İçine bakmak için ⌘ ile tıkla"),
        ] {
            router.folderAction = action
            let outcome = view.outcome(of: folder)
            #expect(HintKind(outcome) == kind, "\(action)")
            #expect(view.chipContent(for: folder).hint == chip, "\(action)")
            #expect(LanguageScope.$code.withValue("en") { view.tipText(HintKind(outcome)) } == english)
            #expect(LanguageScope.$code.withValue("tr") { view.tipText(HintKind(outcome)) } == turkish)
            presenter.isShowingCard = false
            #expect(click(folder) == kind, "\(action): the click answers the tip it showed")
        }
        #expect(HintKind.folderInFinder.icon == .folder)
        LanguageScope.$code.withValue("en") {
            #expect(SmartKitStrings.folderInFinderHint == "opens the folder in Finder")
            #expect(SmartKitStrings.folderActionTitle == "⌘-click on a folder")
            #expect(SmartFolderAction.allCases.map(\.label) == ["Opens in Finder", "Shows the preview card"])
        }
        LanguageScope.$code.withValue("tr") {
            #expect(SmartKitStrings.folderInFinderHint == "klasörü Finder'da açar")
            #expect(SmartKitStrings.folderActionTitle == "Klasöre ⌘-tık")
            #expect(SmartFolderAction.allCases.map(\.label) == ["Finder'da açar", "Önizleme kartını gösterir"])
        }
    }

    /// Each way is its own tip: opening Finder with ⌘-click retires the Finder tip, not the card's, and the other way round.
    @Test func eachWayRetiresOnlyItsOwnTip() {
        let book = HintTipBook()
        router.folderAction = .finder
        let folder = found("Klasör", folder: true)
        click(folder).map(book.open)
        #expect(!book.allows(.folderInFinder) && book.allows(.folder))
        let other = HintTipBook()
        click(folder, card: true).map(other.open)
        #expect(other.allows(.folderInFinder) && !other.allows(.folder))
    }

    @Test func theSettingReadsOldFiles() throws {
        let old = try JSONDecoder().decode(SmartSettings.self, from: Data(#"{"enabled": true, "editorID": "dev.zed.Zed", "hints": "underline"}"#.utf8))
        #expect(old.folderAction == .finder)
        let unknown = try JSONDecoder().decode(SmartSettings.self, from: Data(#"{"folderAction": "sparkles"}"#.utf8))
        #expect(unknown.folderAction == .finder)
        let card = SmartSettings(folderAction: .card)
        #expect(try JSONDecoder().decode(SmartSettings.self, from: JSONEncoder().encode(card)) == card)
    }
}
