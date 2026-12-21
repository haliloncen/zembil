import AppKit
import PanelKit
@testable import SmartCardKit
import SmartKit
import SplitKit
import Testing
@testable import TerminalPreview

/// A film in the card never plays on unseen, the app's side: the panel hides, another tab comes to the front. The app is
/// made, not launched; its panel is never ordered in and the player plays nothing.
@MainActor @Suite(.serialized) struct CardWiringTests {
    final class Player: MediaPlaying {
        var time = 3.0
        let duration = 60.0
        private(set) var isPlaying = false
        var isMuted = false
        private(set) var closed = false
        var onTick: (() -> Void)?
        var onEnd: (() -> Void)?
        var onChange: (() -> Void)?
        var onFailure: (() -> Void)?
        func play() { isPlaying = true }
        func pause() { isPlaying = false }
        func seek(to time: Double) { self.time = time }
        func tick(every _: Double?) {}
        func close() { pause(); closed = true }
    }

    static let film = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("SmartCardKitTests/Fixtures/silent.mp4")

    /// The card on a film from pane "1", playing.
    func playing(_ app: AppController, in host: NSView) async throws -> (Player, MediaControls) {
        let player = Player()
        app.card.stillGlass = true
        app.card.mediaPlayer = { _ in player }
        app.card.show(target: SmartTarget(url: Self.film, sourcePaneID: "1"), from: CGRect(x: 10, y: 10, width: 60, height: 16), in: host, keysToCard: false)
        for _ in 0 ..< 200 where (app.card.card?.body as? MediaBody)?.controls == nil { try await Task.sleep(for: .milliseconds(20)) }
        let controls = try #require((app.card.card?.body as? MediaBody)?.controls)
        controls.play()
        #expect(player.isPlaying)
        return (player, controls)
    }

    @Test func thePanelHidesAndTheFilmWaits() async throws {
        let app = AppController(agentRun: true, ctlTarget: "card-wiring-test", recordsSounds: false)
        let panel = BodyPanelController(content: NSView(), theme: app.settings.panelTheme)
        app.cardGoesWithPanel(panel)
        let window = NSWindow(contentRect: CGRect(x: -30000, y: 0, width: 1000, height: 640), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let host = try #require(window.contentView)
        let (player, _) = try await playing(app, in: host)
        panel.onWillHide?()
        #expect(!player.isPlaying && !player.closed && app.card.isCardOpen)
        // Back again: paused where it was.
        panel.onWillShow?()
        panel.onSettled?(true)
        #expect(!player.isPlaying && player.time == 3)
        app.card.close()
    }

    @Test func anotherTabStopsIt() async throws {
        let app = AppController(agentRun: true, ctlTarget: "card-wiring-test", recordsSounds: false)
        let shells = RestoreWiringTests.Shells()
        defer { shells.close() }
        let source = Tab(id: "t1", pane: try shells.pane("1", in: "/")), other = Tab(id: "t2", pane: try shells.pane("2", in: "/"))
        let window = NSWindow(contentRect: CGRect(x: -30000, y: 0, width: 1000, height: 640), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let host = try #require(window.contentView)
        let (player, controls) = try await playing(app, in: host)
        app.cardFollowsTab(to: source)
        #expect(!player.isPlaying && app.card.isCardOpen, "the card's own tab again: it waits, paused")
        controls.play()
        app.cardFollowsTab(to: other)
        #expect(!player.isPlaying && player.closed && !app.card.isCardOpen)
    }

    /// `ctl … smart press play`, as an agent run checks a film: the card's own button, and the state says what became of it.
    @Test func aScriptPressesTheCardsOwnButtons() async throws {
        let app = AppController(agentRun: true, ctlTarget: "card-wiring-test", recordsSounds: false)
        let window = NSWindow(contentRect: CGRect(x: -30000, y: 0, width: 1000, height: 640), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let (player, _) = try await playing(app, in: try #require(window.contentView))
        #expect(app.smartState.contains("media playing=true time=3.00 of 60.00"))
        app.smartCommand("press play")
        #expect(!player.isPlaying)
        #expect(app.smartState.contains("media playing=false time=3.00 of 60.00"))
        app.smartCommand("press play")
        #expect(player.isPlaying)
        #expect(!app.smartState.contains("silent"), "counts and kinds only, never a name")
        app.smartCommand("press close")
        #expect(!app.card.isCardOpen && !app.smartState.contains("media"))
    }
}
