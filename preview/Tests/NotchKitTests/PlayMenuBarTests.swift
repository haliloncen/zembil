import AppKit
@testable import NotchKit
import Testing

/// pack6 merged feat/v2-mascot-play's game with its own watch on the menu bar: a full-screen app may hide the bar without
/// a word, so right before the creature goes out to play the island takes one fresh look at the home display, and with
/// the bar hidden it stays home (the strolls are held by the creature's `mayMove`, which looks first too).
/// No island is made here: a real one would put its windows on the screen.
@MainActor
@Suite struct PlayMenuBarTests {
    @Test func theGameStaysHomeWhileTheMenuBarIsHidden() {
        var asked: [CGDirectDisplayID] = []
        var hidden = true
        let look: (CGDirectDisplayID) -> Bool = { asked.append($0); return hidden }
        // Without a home there is nowhere to come back to, and no look is needed.
        #expect(!NotchIsland.playMayGoOut(home: nil, menuBarHidden: look))
        #expect(asked.isEmpty)
        #expect(!NotchIsland.playMayGoOut(home: 7, menuBarHidden: look))
        hidden = false
        #expect(NotchIsland.playMayGoOut(home: 7, menuBarHidden: look))
        #expect(asked == [7, 7])
    }
}
