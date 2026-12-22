import AppKit
import AVFoundation
import LocaleKit
import SmartKit
import Testing
@testable import SmartCardKit

/// A player that plays nothing: the test moves its time.
@MainActor
final class FakePlayer: MediaPlaying {
    var time = 0.0
    let duration: Double
    private(set) var isPlaying = false
    var isMuted = false
    private(set) var interval: Double?
    private(set) var seeks: [Double] = []
    private(set) var closed = false
    var onTick: (() -> Void)?
    var onEnd: (() -> Void)?
    var onChange: (() -> Void)?
    var onFailure: (() -> Void)?

    init(duration: Double = 60) { self.duration = duration }

    func play() { isPlaying = true }
    func pause() { isPlaying = false }
    func seek(to time: Double) { seeks.append(time); self.time = time }
    func tick(every interval: Double?) { self.interval = interval }
    func close() { pause(); interval = nil; closed = true }

    /// The film goes on by so many seconds.
    func run(_ seconds: Double) {
        guard isPlaying else { return }
        time = min(duration, time + seconds)
        if interval != nil { onTick?() }
        if time >= duration { isPlaying = false; onEnd?() }
    }
}

/// Time that passes when the test says so.
@MainActor
final class FakeClock {
    var now = 100.0
    private var waiting: [(id: Int, at: Double, act: @MainActor () -> Void)] = []
    private var next = 0
    var timers: Int { waiting.count }

    var clock: MediaClock {
        MediaClock(now: { self.now }, after: { seconds, act in
            self.next += 1
            let id = self.next
            self.waiting.append((id, self.now + seconds, act))
            return { self.waiting.removeAll { $0.id == id } }
        })
    }

    func pass(_ seconds: Double) {
        let end = now + seconds
        while let due = waiting.filter({ $0.at <= end }).min(by: { $0.at < $1.at }) {
            waiting.removeAll { $0.id == due.id }
            now = max(now, due.at)
            due.act()
        }
        now = end
    }
}

@MainActor
@Suite("Smart card: what the bar under a film does")
struct MediaControlsTests {
    let player = FakePlayer(), clock = FakeClock()

    func make(fades: Bool = true) -> MediaControls { MediaControls(player: player, fades: fades, clock: clock.clock) }

    @Test func itWaitsForAPress() {
        let c = make()
        clock.pass(60)
        #expect(!c.isPlaying && c.barShown && c.time == 0)
        #expect(player.interval == nil && clock.timers == 0, "nothing runs while paused")
        c.toggle()
        #expect(c.isPlaying)
        c.toggle()
        #expect(!c.isPlaying && player.interval == nil && clock.timers == 0)
    }

    @Test func theBarFadesWhilePlayingAndComesBack() {
        let c = make()
        var shown: [Bool] = []
        c.onBar = { shown.append($0) }
        c.play()
        clock.pass(2.4)
        #expect(c.barShown)
        // The pointer moves: 2.5 s from there, with one timer however often it moves.
        for _ in 0 ..< 50 { c.stir() }
        #expect(clock.timers == 1)
        clock.pass(2.4)
        #expect(c.barShown)
        clock.pass(0.2)
        #expect(!c.barShown)
        #expect(player.interval == nil, "a bar nobody sees needs no ticks")
        c.stir()
        #expect(c.barShown && player.interval != nil)
        clock.pass(3)
        #expect(!c.barShown)
        c.step(5)
        #expect(c.barShown, "a key brings it back")
        clock.pass(3)
        c.pause()
        #expect(c.barShown, "and so does pausing")
        clock.pass(60)
        #expect(c.barShown)
        #expect(shown == [false, true, false, true, false, true])
    }

    @Test func aSoundsBarStays() {
        let c = make(fades: false)
        c.play()
        clock.pass(60)
        #expect(c.barShown && clock.timers == 0)
    }

    @Test func theEndIsTheLastFrameAndPlayStartsOver() {
        let c = make()
        c.play()
        player.run(61)
        #expect(!c.isPlaying && c.time == 60 && c.barShown)
        #expect(player.seeks.isEmpty, "it stays on the last frame")
        c.toggle()
        #expect(c.isPlaying && c.time == 0 && player.seeks == [0])
    }

    @Test func theTrackIsHeldAndLetGo() {
        let c = make()
        c.play()
        c.beginScrub()
        #expect(!c.isPlaying, "the picture stands still under the pointer")
        clock.pass(10)
        #expect(c.barShown, "and the bar stays while it is held")
        c.scrub(to: 0.25)
        c.scrub(to: 0.5)
        #expect(player.seeks == [15, 30] && c.time == 30)
        c.endScrub()
        #expect(c.isPlaying)
        // To the end while playing: it stops there and does not start over by itself.
        c.beginScrub()
        c.scrub(to: 7)
        c.endScrub()
        #expect(!c.isPlaying && c.time == 60)
        // Paused before, paused after.
        c.beginScrub()
        c.scrub(to: -1)
        c.endScrub()
        #expect(!c.isPlaying && c.time == 0)
        // Out of sight while held: letting go starts nothing.
        c.play()
        c.beginScrub()
        c.stop()
        c.endScrub()
        #expect(!c.isPlaying)
    }

    @Test func stepsStayInsideAndMuteTurnsOver() {
        let c = make()
        c.step(-5)
        #expect(c.time == 0)
        c.step(5)
        #expect(c.time == 5)
        c.play()
        c.step(100)
        #expect(c.time == 60 && !c.isPlaying)
        c.toggleMute()
        #expect(c.isMuted)
        c.toggleMute()
        #expect(!c.isMuted)
    }

    @Test func ticksAreAsRareAsTheTrackAllows() {
        let c = make()
        c.play()
        #expect(player.interval == 0.1)
        let long = FakePlayer(duration: 7200), d = MediaControls(player: long, fades: true, clock: clock.clock)
        d.play()
        #expect(long.interval == 0.25)
    }

    @Test func timesReadInEveryLanguage() {
        LanguageScope.$code.withValue("en") {
            #expect(Strings.clock(7.9, hours: false) == "0:07")
            #expect(Strings.clock(754, hours: false) == "12:34")
            #expect(Strings.clock(7, hours: true) == "0:00:07")
            #expect(Strings.spoken(67) == "1 minute, 7 seconds")
        }
        LanguageScope.$code.withValue("tr") { #expect(Strings.spoken(67) == "1 dakika 7 saniye") }
    }
}

/// The card on a film in a panel like the app's: non-activating, never key, never active, off every screen. The events go
/// through the window, as the window server's do.
@MainActor
@Suite("Smart card: a film's controls in a panel that is never active", .serialized)
final class MediaCardTests {
    let r: Rig
    let clock = FakeClock()
    final class Players { var made: [FakePlayer] = [] }
    let players = Players()
    var player: FakePlayer { players.made.last! }
    var body: MediaBody? { r.presenter.card?.body as? MediaBody }
    var bar: MediaBar { body!.bar }

    init() {
        let panel = NSPanel(contentRect: CGRect(x: -30000, y: 0, width: 1200, height: 700), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.becomesKeyOnlyIfNeeded = true
        r = Rig(window: panel)
        let players = players
        r.presenter.mediaPlayer = { _ in
            players.made.append(FakePlayer())
            return players.made.last!
        }
        r.presenter.mediaClock = clock.clock
        // In front of nothing: no screen reaches there. A window that is not ordered in drops its clicks.
        panel.orderFrontRegardless()
    }

    isolated deinit { r.window.close() }

    /// Opens it and lets the card lay out.
    func open(_ url: URL = Rig.fixture("silent.mp4"), keys: Bool = false) async {
        await r.open(url)
        r.card.layoutSubtreeIfNeeded()
        if keys { _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25))) }
    }

    /// Through the window: down, the drags, up. The presenter's monitor sees each first, as in the app.
    func press(_ view: NSView, at p: CGPoint, to ends: [CGPoint] = []) {
        #expect(!NSApp.isActive && !r.window.isKeyWindow)
        func send(_ type: NSEvent.EventType, _ p: CGPoint) {
            let e = r.mouse(type, at: r.host.convert(p, from: view))
            if type == .leftMouseDown {
                // `sendEvent` does not ask, the app does: the view under the press takes the first click of a panel that is
                // neither key nor active.
                let hit = r.host.hitTest(r.host.superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow)
                #expect(hit?.acceptsFirstMouse(for: e) == true, "\(String(describing: hit))")
            }
            if !r.presenter.handle(mouse: e) { r.window.sendEvent(e) }
        }
        send(.leftMouseDown, p)
        ends.forEach { send(.leftMouseDragged, $0) }
        send(.leftMouseUp, ends.last ?? p)
    }
    func press(_ view: NSView) { press(view, at: CGPoint(x: view.bounds.midX, y: view.bounds.midY)) }

    /// The pointer moves over the card, as its tracking area reports it.
    func movePointer(_ p: CGPoint) {
        r.card.grips.mouseMoved(with: r.mouse(.mouseMoved, at: p))
    }

    @Test func theFirstClickOnEachControlWorks() async {
        await open()
        #expect(body?.controls?.isPlaying == false && bar.isShown, "it never starts by itself")
        press(bar.play)
        #expect(player.isPlaying)
        #expect(bar.play.accessibilityLabel() == Strings.pause)
        press(bar.play)
        #expect(!player.isPlaying)
        press(bar.mute)
        #expect(player.isMuted && bar.mute.accessibilityLabel() == Strings.unmute)
        press(bar.mute)
        #expect(!player.isMuted)
        // Anywhere on the track, also above and below the line; the knob is under the pointer.
        let track = bar.track
        press(track, at: CGPoint(x: track.bounds.midX, y: 4))
        #expect(abs(player.time - 30) < 0.2 && abs(track.knobCentre.x - track.bounds.midX) < 0.5)
        // Dragged, the picture follows; past the end it holds the end.
        press(track, at: CGPoint(x: track.bounds.midX, y: 20), to: [CGPoint(x: track.bounds.width / 4, y: 60), CGPoint(x: 6, y: -40)])
        #expect(player.time == 0 && player.seeks.count >= 4)
        press(track, at: track.knobCentre, to: [CGPoint(x: track.bounds.maxX + 300, y: 20)])
        #expect(player.time == 60 && !player.isPlaying)
        #expect(bar.elapsed.stringValue == bar.length.stringValue)
    }

    @Test func aClickOnThePicturePlaysAndPauses() async throws {
        await open()
        let body = try #require(body)
        press(body, at: CGPoint(x: body.bounds.midX, y: 60))
        #expect(player.isPlaying)
        // Between the controls the bar takes the click.
        press(bar, at: CGPoint(x: bar.elapsed.frame.midX, y: 20))
        #expect(player.isPlaying)
        // Once the bar is gone its place is the picture's.
        clock.pass(3)
        #expect(!bar.isShown && bar.alphaValue == 0)
        press(body, at: CGPoint(x: body.bounds.midX, y: bar.frame.midY))
        #expect(!player.isPlaying && bar.isShown && bar.alphaValue == 1)
        // Pressed on the picture and let go outside it: nothing.
        press(body, at: CGPoint(x: 50, y: 50), to: [CGPoint(x: -40, y: -200)])
        #expect(!player.isPlaying)
    }

    @Test func thePointerBringsTheBarBack() async {
        await open()
        press(bar.play)
        clock.pass(3)
        #expect(!bar.isShown)
        movePointer(r.onCard(90, 20)) // over the header too
        #expect(bar.isShown)
        clock.pass(2)
        movePointer(r.onCard(200, 200))
        clock.pass(2)
        #expect(bar.isShown)
        clock.pass(1)
        #expect(!bar.isShown)
    }

    @Test func theKeysPlayStepAndMuteOnceTheCardHasThem() async {
        await open()
        // The terminal has the keys: every one is the program's.
        for e in [r.space, r.key("m", code: 46), r.key("\u{F703}", code: 124), r.escape] { #expect(!r.presenter.handle(key: e)) }
        #expect(!player.isPlaying && r.card.header.status == Strings.keysInTerminal)
        await open(keys: true)
        #expect(r.card.header.status == Strings.spacePlaysEscCloses)
        #expect(r.presenter.handle(key: r.space))
        #expect(player.isPlaying && r.presenter.isCardOpen)
        // Held, Space does it once.
        let held = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                                    characters: " ", charactersIgnoringModifiers: " ", isARepeat: true, keyCode: 49)!
        #expect(r.presenter.handle(key: held))
        #expect(player.isPlaying)
        #expect(r.presenter.handle(key: r.key("\u{F703}", code: 124)))
        #expect(r.presenter.handle(key: r.key("\u{F703}", code: 124)))
        #expect(player.time == 10)
        #expect(r.presenter.handle(key: r.key("\u{F702}", code: 123)))
        #expect(player.time == 5)
        #expect(r.presenter.handle(key: r.key("m", code: 46)))
        #expect(player.isMuted)
        // The same key on a Russian layout.
        #expect(r.presenter.handle(key: r.key("ь", code: 46)))
        #expect(!player.isMuted && r.presenter.isCardOpen)
        #expect(r.pane.keys.isEmpty)
        // Another letter still closes the card and goes to the program.
        #expect(r.presenter.handle(key: r.key("q", code: 12)))
        #expect(!r.presenter.isCardOpen && r.pane.keys == ["q"])
        await open(keys: true)
        #expect(r.presenter.handle(key: r.escape))
        #expect(!r.presenter.isCardOpen)
    }

    @Test func otherCardsKeepSpace() async {
        await r.open(r.file)
        _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
        #expect(r.card.header.status == Strings.spaceEscCloses)
        #expect(r.presenter.handle(key: r.space))
        #expect(!r.presenter.isCardOpen)
    }

    @Test func voiceOverHearsAndMovesThem() async {
        await open()
        press(bar.play)
        player.run(7)
        #expect(bar.track.accessibilityRole() == .slider && bar.track.accessibilityLabel() == Strings.playbackPosition)
        #expect(bar.track.accessibilityValueDescription() == Strings.spoken(7))
        #expect(bar.track.accessibilityMaxValue() as? Double == 60)
        #expect(bar.track.accessibilityPerformIncrement())
        #expect(player.time == 12)
        #expect(bar.track.accessibilityPerformDecrement())
        #expect(player.time == 7)
        #expect(bar.play.accessibilityPerformPress())
        #expect(!player.isPlaying)
    }

    @Test func nothingJumpsWhileItPlays() async {
        await open()
        press(bar.play)
        bar.layoutSubtreeIfNeeded()
        let before = [bar.elapsed.frame, bar.track.frame, bar.length.frame]
        for _ in 0 ..< 59 {
            player.run(1)
            bar.layoutSubtreeIfNeeded()
            #expect([bar.elapsed.frame, bar.track.frame, bar.length.frame] == before)
            #expect(bar.elapsed.intrinsicContentSize.width <= bar.elapsed.frame.width)
        }
    }

    @Test func reduceMotionMeansNoFade() async throws {
        await open()
        CardAccessibility.reduceMotionOverride = true
        defer { CardAccessibility.reduceMotionOverride = nil }
        press(bar.play)
        clock.pass(3)
        #expect(!bar.isShown && bar.alphaValue == 0 && bar.layer?.animation(forKey: "bar") == nil)
        movePointer(r.onCard(200, 200))
        #expect(bar.isShown && bar.layer?.animation(forKey: "bar") == nil)
        CardAccessibility.reduceMotionOverride = false
        clock.pass(3)
        #expect(bar.layer?.animation(forKey: "bar") != nil)
    }

    // MARK: never unseen

    @Test func itNeverPlaysOnUnseen() async {
        let r = r
        // Closed, by each way out.
        for out in [{ r.presenter.close() }, { _ = r.presenter.press("close") }, { r.click(CGPoint(x: 20, y: 600)) }] as [() -> Void] {
            await open()
            press(bar.play)
            #expect(player.isPlaying)
            out()
            #expect(!r.presenter.isCardOpen && !player.isPlaying && player.closed && player.interval == nil)
        }
        // Another file in the same card.
        await open()
        press(bar.play)
        let first = player
        r.presenter.switchTo(target: r.target)
        #expect(!first.isPlaying && first.closed && r.presenter.isCardOpen)
        // The panel hides: paused where it was, and still paused when it is back.
        await open()
        press(bar.play)
        player.run(20)
        r.presenter.stopPlaying()
        #expect(!player.isPlaying && !player.closed && player.time == 20 && r.presenter.isCardOpen)
        clock.pass(60)
        #expect(!player.isPlaying && bar.isShown && clock.timers == 0)
        // Its view leaves the window without a word.
        press(bar.play)
        r.card.removeFromSuperview()
        #expect(!player.isPlaying)
    }

    @Test func theListsNextRowStopsIt() async {
        let other = r.scratch.put("notlar.txt", "bir\n")
        r.presenter.showList(targets: [SmartTarget(url: other, sourcePaneID: "p1"), SmartTarget(url: Rig.fixture("silent.mp4"), sourcePaneID: "p1")])
        let list = r.presenter.list!, film = list.items.firstIndex { $0.target.url.pathExtension == "mp4" }!
        let there = film == 0 ? r.key("\u{F700}", code: 126) : r.key("\u{F701}", code: 125), away = film == 0 ? r.key("\u{F701}", code: 125) : r.key("\u{F700}", code: 126)
        _ = r.presenter.handle(key: there)
        // Space in the list still opens and closes the preview.
        #expect(r.presenter.handle(key: r.space))
        await r.until { body?.controls != nil }
        #expect(body?.controls != nil, "\(r.presenter.describe)")
        body?.controls?.play()
        #expect(players.made.last?.isPlaying == true)
        _ = r.presenter.handle(key: away)
        #expect(players.made.last?.closed == true && r.presenter.codeBody != nil)
        _ = r.presenter.handle(key: there)
        await r.until { body?.controls != nil }
        body?.controls?.play()
        #expect(r.presenter.handle(key: r.space))
        #expect(!r.presenter.isCardOpen && r.presenter.isListOpen && players.made.last?.closed == true)
    }

    // MARK: the file

    @Test func theCardTakesTheFilmsShape() async throws {
        await open()
        let wide = r.card.frame.size
        #expect(abs((wide.height - 56) / (wide.width - 12) - 90.0 / 160) < 0.01, "\(wide)")
        await open(Rig.fixture("rotated.mp4"))
        #expect(body?.file?.size == CGSize(width: 90, height: 160), "a phone's upright film")
        #expect(r.card.frame.height == 560, "\(r.card.frame)")
        await open(Rig.fixture("silent.m4a"))
        #expect(r.card.frame.height < 220 && body?.file?.size == nil)
        press(bar.play)
        clock.pass(60)
        #expect(bar.isShown, "a sound's bar stays")
    }

    /// A film cut off after its first bytes.
    static let cutOff = Data([0, 0, 0, 0x20]) + Data("ftypisom".utf8) + Data(repeating: 0, count: 400)

    @Test func whatAVFoundationCannotPlayIsQuickLooks() async {
        let broken = r.scratch.put("bozuk.mp4", Self.cutOff)
        // The last one names a length of 2^63 seconds, which no clock can write.
        for url in [Rig.fixture("silent.webm"), broken, Rig.fixture("endless.mp4")] {
            await r.open(url)
            #expect(r.presenter.facts?.kind == .media)
            #expect(r.presenter.card?.body is QuickLookBody, "\(url.lastPathComponent)")
            // No dead bar, and the keys are Quick Look's again.
            _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
            #expect(r.card.header.status == Strings.spaceEscCloses)
            #expect(r.presenter.handle(key: r.space))
            #expect(!r.presenter.isCardOpen)
        }
        #expect(players.made.isEmpty)
    }

    /// A program still writes the film: Quick Look first, our player as soon as the file is whole.
    @Test func aFilmThatGetsWholeIsPlayedThen() async throws {
        let url = r.scratch.put("kayit.mp4", Self.cutOff)
        await r.open(url)
        #expect(r.presenter.card?.body is QuickLookBody)
        try Data(contentsOf: Rig.fixture("silent.mp4")).write(to: url, options: .atomic)
        await r.until(6) { body?.controls != nil }
        #expect(body?.controls?.isPlaying == false)
    }

    @Test func aNewFileUnderTheSameNameKeepsItsPlace() async throws {
        let film = try Data(contentsOf: Rig.fixture("silent.mp4"))
        let url = r.scratch.put("kayit.mp4", film)
        await open(url)
        press(bar.play)
        press(bar.mute)
        player.run(1.5)
        try Data(contentsOf: Rig.fixture("rotated.mp4")).write(to: url, options: .atomic)
        await r.until(6) { players.made.count == 2 }
        #expect(players.made[0].closed)
        #expect(player.time == 1.5 && player.isPlaying && player.isMuted, "\(player.time)")
        #expect(body?.file?.size == CGSize(width: 90, height: 160) && r.card.frame.height == 560)
        // The next one is shorter than that (two seconds): it begins at the beginning.
        player.run(20)
        try film.write(to: url, options: .atomic)
        await r.until(6) { players.made.count == 3 }
        #expect(player.time == 0 && player.isPlaying)
        // Gone: what is open stays open.
        try FileManager.default.removeItem(at: url)
        await r.settle(500)
        #expect(player.isPlaying && !player.closed && body != nil)
    }

    /// The names of the header's buttons do for the demo; the title of a sound is untrusted text.
    @Test func aTitleIsPlainText() {
        #expect(MediaFile.plain("  Şarkı\u{202E}gnp.exe\u{1B}[31m\n") == "Şarkıgnp.exe[31m")
        #expect(MediaFile.plain("\u{202E}\u{07} ") == nil)
        #expect(MediaFile.plain(String(repeating: "a", count: 5000))?.count == 200)
    }
}

/// The real thing: AVPlayer on a two-second film without sound. A hosted Mac in a virtual machine has no sound output for
/// AVPlayer's clock to follow, so CI leaves this one out (docs/ci.md, "Which Swift tests run").
@MainActor
@Suite("Smart card: AVPlayer plays", .serialized, .enabled(if: ProcessInfo.processInfo.environment["CI"] == nil))
struct RealPlayerTests {
    @Test func playMovesTheTimeAndTheCardLetsEverythingGo() async throws {
        let r = Rig(window: NSPanel(contentRect: CGRect(x: -30000, y: 0, width: 1200, height: 700), styleMask: [.borderless, .nonactivatingPanel],
                                    backing: .buffered, defer: false))
        weak var player: AVPlayer?
        weak var item: AVPlayerItem?
        weak var gone: MediaBody?
        do {
            await r.open(Rig.fixture("silent.mp4"))
            let body = try #require(r.presenter.card?.body as? MediaBody), controls = try #require(body.controls)
            player = (controls.player as? SystemMediaPlayer)?.player
            item = player?.currentItem
            gone = body
            await r.settle(300)
            #expect(controls.time == 0 && !controls.isPlaying, "it never starts by itself")
            controls.toggleMute()
            #expect(body.bar.play.accessibilityPerformPress())
            await r.until { controls.time > 0.4 }
            #expect(controls.time > 0.4 && controls.isPlaying)
            r.presenter.stopPlaying()
            let stopped = controls.time
            await r.settle(300)
            #expect(abs(controls.time - stopped) < 0.1 && !controls.isPlaying)
            controls.beginScrub()
            for f in [0.1, 0.3, 0.6, 0.8] { controls.scrub(to: f) }
            controls.endScrub()
            #expect(abs(controls.time - 1.6) < 0.01, "where the newest seek goes")
            await r.settle(300)
            #expect(abs(controls.time - 1.6) < 0.11, "\(controls.time)")
            controls.play()
            await r.until { !controls.isPlaying }
            #expect(controls.time == controls.duration, "the last frame")
            controls.play()
            await r.until { controls.time > 0.2 && controls.time < 1.5 }
            #expect(controls.isPlaying && controls.time < 1.5, "from the beginning")
            r.presenter.close()
        }
        await r.until { gone == nil && player == nil && item == nil }
        #expect(gone == nil && player == nil && item == nil, "the player goes with the card")
    }
}

/// Pictures, when asked for (ZEMBIL_CARD_PICTURES=DIR): a film paused and playing, a sound with and without artwork, code
/// with the Finder button and Markdown at 380 pt, in Turkish and German. DIR/film.mp4 and DIR/sound.m4a, where they are,
/// stand in for the tiny fixtures.
@MainActor
@Suite("Smart card: film and Finder pictures", .serialized)
struct MediaPictureTests {
    @Test(arguments: ["tr", "de"]) func pictures(_ language: String) async throws {
        guard let dir = ProcessInfo.processInfo.environment["ZEMBIL_CARD_PICTURES"] else { return }
        let out = URL(fileURLWithPath: dir)
        func sample(_ name: String, _ fixture: String) -> URL {
            let own = out.appendingPathComponent(name)
            return FileManager.default.fileExists(atPath: own.path) ? own : Rig.fixture(fixture)
        }
        for dark in [true, false] {
            let r = Rig()
            r.presenter.theme = dark ? .wombat : .gun
            r.window.setContentSize(NSSize(width: 1640, height: 900)) // a card of 656 pt, where the keys pill has room
            r.window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            r.presenter.mediaPlayer = { FakePlayer(duration: $0.duration) }
            func write(_ name: String) async throws {
                try await LanguageScope.$code.withValue(language) {
                    await r.settle(500)
                    r.presenter.refreshStyle()
                    if let body = r.presenter.card?.body as? MediaBody, let controls = body.controls { body.bar.show(controls) }
                    r.card.layoutSubtreeIfNeeded()
                    r.card.header.layoutSubtreeIfNeeded()
                    try FolderCardTests().write(r, to: out.appendingPathComponent("card-\(name)-\(language)-\(dark ? "dark" : "light").png"), dark: dark)
                }
            }
            await r.open(sample("film.mp4", "silent.mp4"))
            _ = r.presenter.handle(mouse: r.mouse(.leftMouseDown, at: r.onCard(80, 25)))
            try await write("film-paused")
            let controls = try #require((r.presenter.card?.body as? MediaBody)?.controls), player = try #require(controls.player as? FakePlayer)
            controls.play()
            player.run(player.duration * 0.4)
            try await write("film-playing")
            await r.open(sample("sound.m4a", "silent.m4a"))
            try await write("sound")
            await r.open(Rig.fixture("silent.m4a"))
            try await write("sound-plain")
            await r.open(r.file, line: 40)
            try await write("code-finder")
            await r.open(r.scratch.put("BENIOKU.md", "# Kurulum\n\n1. Depoyu klonla\n2. `make kur` çalıştır\n\nSorun olursa günlük dosyasına bak.\n"))
            #expect(r.presenter.press("source"))
            await r.until { r.presenter.codeView?.string.isEmpty == false }
            r.card.setFrameSize(NSSize(width: SmartCardPresenter.narrowest, height: 300))
            try await write("markdown-380")
        }
    }
}
