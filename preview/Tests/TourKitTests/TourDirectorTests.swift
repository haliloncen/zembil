import AppKit
import NotchKit
import Testing
@testable import TourKit

/// A clock the tests move by hand.
@MainActor private final class Clock {
    var now: TimeInterval = 0
}

@MainActor private func director(_ clock: Clock, progress: TourProgress = TourProgress(welcomed: true)) -> TourDirector {
    let store = TourStore(defaults: nil)
    store.save(progress)
    return TourDirector(store: store, clock: { clock.now }, look: .dark, mascot: MascotKind.bat)
}

@Suite("Tour: the director")
@MainActor
struct TourDirectorTests {
    @Test func keysMatterOnlyWhileTheTourRuns() {
        let clock = Clock()
        let tour = director(clock)
        #expect(!tour.wantsKeys) // not started: an agent run waits for `ctl tour start`
        tour.start()
        #expect(tour.wantsKeys)
        tour.never()
        #expect(!tour.wantsKeys)
        tour.restart()
        #expect(tour.wantsKeys)

        let done = director(Clock(), progress: TourProgress(done: Set(TourTask.allCases), welcomed: true, finished: true))
        done.start()
        #expect(!done.wantsKeys) // the tour is over: the key monitor ignores every key
    }

    @Test func nothingWaitsWhileNobodyCanSeeTheScreen() {
        let clock = Clock()
        let tour = director(clock)
        tour.start()
        tour.handle(.panelShown)
        #expect(tour.describe.contains("timer=true")) // the first note is due
        tour.set(.screensAsleep, true)
        #expect(tour.isAsleep)
        #expect(tour.describe.contains("timer=false"))
        tour.handle(.free) // events still count, but arm nothing
        #expect(tour.describe.contains("timer=false"))
        tour.set(.sessionAway, true)
        tour.set(.screensAsleep, false) // the screens wake, but another user has the Mac
        #expect(tour.isAsleep)
        #expect(tour.describe.contains("timer=false"))
        tour.set(.sessionAway, false)
        #expect(!tour.isAsleep)
        #expect(tour.describe.contains("timer=true"))
    }

    @Test func theMascotRestsWhileTheScreensSleepEvenWithTheNoteUp() {
        let clock = Clock()
        let tour = director(clock)
        tour.start()
        tour.handle(.panelShown)
        #expect(tour.note.figureIsSeenForTesting == false) // no note yet
        clock.now = 5
        tour.refresh()
        #expect(tour.note.isPresent)
        #expect(tour.note.figureIsSeenForTesting == true)
        tour.set(.screensAsleep, true)
        #expect(tour.note.isPresent) // the note stays where it is
        #expect(tour.note.figureIsSeenForTesting == false)
        tour.set(.screensAsleep, false)
        #expect(tour.note.figureIsSeenForTesting == true)
        tour.set(.sessionAway, true)
        #expect(tour.note.figureIsSeenForTesting == false)
        tour.setMascot(.cat) // a new figure while away starts at rest
        #expect(tour.note.figureIsSeenForTesting == false)
        tour.set(.sessionAway, false)
        #expect(tour.note.figureIsSeenForTesting == true)
    }

    /// feat/v2-open-at-login: what a launch shows. Only the first ordinary launch brings the panel down for the welcome;
    /// a launch at login stays quiet and greets the first time the user opens the panel; any launch after the welcome
    /// (or with the tour muted) shows nothing until the user opens the panel, at login or not.
    @Test func aLaunchIsQuietUnlessItIsTheFirstOrdinaryOne() {
        for atLogin in [false, true] {
            let seen = director(Clock())
            #expect(!seen.launch(atLogin: atLogin), "welcomed, at login \(atLogin)")
            #expect(!seen.note.isPresent && seen.guide.note == nil)
            let muted = director(Clock(), progress: TourProgress(muted: true, welcomed: false))
            #expect(!muted.launch(atLogin: atLogin) && !muted.note.isPresent, "muted, at login \(atLogin)")
            let over = director(Clock(), progress: TourProgress(done: Set(TourTask.allCases), welcomed: true, finished: true))
            #expect(!over.launch(atLogin: atLogin) && !over.note.isPresent, "finished, at login \(atLogin)")
        }
        let first = director(Clock(), progress: TourProgress())
        #expect(first.needsWelcome)
        #expect(first.launch(atLogin: false)) // the panel comes down once, with the first note
        #expect(!first.needsWelcome)

        // At login: nothing on screen, and nothing waits for a moment while the panel is up.
        let clock = Clock()
        let login = director(clock, progress: TourProgress())
        #expect(!login.launch(atLogin: true))
        #expect(!login.note.isPresent && login.guide.note == nil && login.describe.contains("timer=false"))
        clock.now = 600
        login.refresh()
        #expect(!login.note.isPresent)
        // The user opens the panel: the greeting comes, as it would have at the first launch.
        login.handle(.panelShown)
        clock.now = 602
        login.refresh()
        #expect(login.note.isPresent && login.guide.note?.greets == true)
    }

    @Test func aNoteThatAppearsWhileAsleepKeepsItsMascotStill() {
        let clock = Clock()
        let tour = director(clock)
        tour.start()
        tour.handle(.panelShown)
        tour.set(.screensAsleep, true)
        clock.now = 5
        tour.refresh()
        #expect(tour.note.isPresent)
        #expect(tour.note.figureIsSeenForTesting == false)
    }
}

@Suite("Tour: looks")
struct TourLookTests {
    /// WCAG contrast ratio of two colours.
    private func contrast(_ a: NSColor, _ b: NSColor) -> CGFloat {
        let (hi, lo) = (max(a.brightness, b.brightness), min(a.brightness, b.brightness))
        return (hi + 0.05) / (lo + 0.05)
    }

    @Test(arguments: [
        TourLook.light,
        TourLook(isDark: false, background: 0xFDF6E3, foreground: 0x657B83, accent: 0x268BD2), // a warm light theme
        TourLook(isDark: false, background: 0xFFFFFF, foreground: 0x000000, accent: 0x0060DF),
    ])
    func theSolidCardStandsOffALightTerminal(look: TourLook) {
        var solid = look
        solid.reduceTransparency = true
        #expect(contrast(solid.solid, .tour(look.background)) >= 1.1, "the card melts into the terminal")
        #expect(solid.solid.brightness < NSColor.tour(look.background).brightness) // a shade darker, not lighter
        #expect(solid.solidRim.alphaComponent > 0.15)
    }

    @Test func theDarkCardIsUnchanged() {
        let look = TourLook.dark
        #expect(look.solid.brightness > NSColor.tour(look.background).brightness)
        #expect(look.solidRim.alphaComponent == look.rim.alphaComponent)
    }
}
