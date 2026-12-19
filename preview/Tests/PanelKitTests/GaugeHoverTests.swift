import AppKit
@testable import PanelKit
import ResourceKit
import Testing
import ToolKit

/// The pointer on a tab's resource dial, with the events the window server sends for the tracking areas (`TrackingPointer`)
/// and the glass moving frame by frame (`ChromeMotion.advanceFrames`), as on screen: the card grows out of the dial, under
/// the pointer, and away from it. The pointer never rests quite still, as a hand on a mouse does not. Reduce Motion is off
/// in the rig's window whatever the Mac says (hosted CI runners have it on, and with it nothing grows); its twins pin it on.
@MainActor @Suite(.language("tr")) struct GaugeHoverTests {
    struct Setup: Sendable, CustomTestStringConvertible {
        var name: String
        var count = 4
        var width: CGFloat = 1180
        var dark = true
        var tool = false
        var renamed = false
        var agents = false
        /// The tab pointed at.
        var tab = 1
        var testDescription: String { name }
    }

    nonisolated static let setups: [Setup] = [
        Setup(name: "four tabs"),
        Setup(name: "tool mark", tool: true),
        Setup(name: "renamed tab", renamed: true),
        Setup(name: "light theme", dark: false),
        Setup(name: "agents dashboard open", agents: true),
        Setup(name: "one tab", count: 1, tab: 0),
        Setup(name: "twelve roomy tabs, the last", count: 12, width: 2600, tab: 11),
        Setup(name: "twelve tabs, scrolling strip", count: 12, tab: 3),
        Setup(name: "narrow strip", count: 4, width: 760, tab: 2),
        Setup(name: "just roomy enough", count: 4, width: 864, tab: 3),
    ]

    @MainActor final class Rig {
        let window: NSWindow
        let chrome: ChromeView
        let pointer: TrackingPointer
        var strip: TabStripView { chrome.tabStrip }
        var selected: [Int] = [], cards: [String] = []
        let ids: [String]

        init(_ s: Setup = Setup(name: ""), clip: TrackingPointer.Clip = .asReported, reduceMotion: Bool = false) {
            window = NSWindow(contentRect: CGRect(x: -30000, y: 0, width: s.width, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            chrome = ChromeView(dark: s.dark)
            window.contentView = chrome
            chrome.frame = CGRect(x: 0, y: 0, width: s.width, height: 520)
            chrome.onSplit = { _ in }
            if s.agents {
                chrome.onAgents = {}
                chrome.isAgentsOpen = true
            }
            ids = (0 ..< s.count).map { "t\($0)" }
            let items = ids.enumerated().map { i, id in
                var item = TabItem("sekme \(i)", id: id)
                if s.tool { item.tool = .claude }
                if s.renamed, i == s.tab {
                    item.title = "derleme"
                    item.automatic = "zsh"
                }
                return item
            }
            pointer = TrackingPointer(window, clip: clip)
            chrome.layoutSubtreeIfNeeded()
            strip.onSelect = { [unowned self] in selected.append($0) }
            chrome.onResourceCard = { [unowned self] in cards.append($0 ?? "-") }
            chrome.resources = { id in
                TabResources(title: id, openSeconds: 100, use: TabUse(total: ResourceUse(cpu: 0.4, memory: 1 << 30, processes: 2, top: [ProcessUse(pid: 1, name: "node", cpu: 0.4, memory: 1 << 30)])))
            }
            strip.update(items, selected: 0, animated: false)
            strip.show(loads: Dictionary(uniqueKeysWithValues: ids.map { ($0, TabLoad(level: 0.3, spoken: "CPU yüzde 40")) }))
            chrome.layoutSubtreeIfNeeded()
            // From here on the glass moves only frame by frame, or, with Reduce Motion, arrives at once.
            ChromeMotion.framesByHand(in: window, reduceMotion: reduceMotion)
            pointer.settle()
        }

        /// Where the dial of a tab stands, in window coordinates.
        func dial(_ i: Int) throws -> CGPoint {
            let r = try #require(strip.gaugeRect(of: ids[i]))
            let w = strip.convert(r, to: nil)
            return CGPoint(x: w.midX, y: w.midY)
        }

        var roomy: Bool { strip.layoutInfo.tabWidth >= GaugePlace.roomy }
        var isOpen: Bool { chrome.isResourceCardOpen }
        var isPinned: Bool { (chrome.debugState["card"] as? [String: Any])?["pinned"] as? Bool ?? false }
        /// Where the card's host thinks the pointer is: "card", a tab's id, or "-".
        var pointerSeen: String { (chrome.debugState["card"] as? [String: Any])?["pointer"] as? String ?? "?" }
        /// The card's glass in window coordinates.
        var card: CGRect { chrome.convert(chrome.card.surface.glass.frame, to: nil) }
        var tip: String { chrome.debugState["tip"] as? String ?? "?" }
        var cardExits: Int { pointer.log.filter { $0 == "exit ResourceCardView" }.count }

        /// One frame of the display, 1/60 s.
        func frame() {
            ChromeMotion.advanceFrames(1.0 / 60, in: window)
            pointer.settle()
        }

        /// Rests on `p` frame by frame until `done`, at most `limit` seconds. A point this way or that each frame.
        func rest(at p: CGPoint, until done: () -> Bool, limit: Double = 3) async {
            let end = ContinuousClock.now.advanced(by: .seconds(limit))
            var i = 0
            while ContinuousClock.now < end, !done() {
                jiggle(p, i)
                frame()
                try? await Task.sleep(for: .milliseconds(16))
                i += 1
            }
        }

        /// Rests on `p` for `frames` frames and at least `seconds` of real time: the timers count real time.
        func rest(at p: CGPoint, frames: Int, seconds: Double) async {
            let end = ContinuousClock.now.advanced(by: .seconds(seconds))
            var i = 0
            while i < frames || ContinuousClock.now < end {
                jiggle(p, i)
                frame()
                try? await Task.sleep(for: .milliseconds(16))
                i += 1
            }
        }

        private func jiggle(_ p: CGPoint, _ i: Int) {
            pointer.move(to: CGPoint(x: p.x + [0, 1, 0, -1][i % 4], y: p.y + [0, 0, 1, 0][i % 4]))
        }

        /// From `a` to `b` in steps of at most `step` points, a frame each, without waiting between them: a quick hand.
        func sweep(from a: CGPoint, to b: CGPoint, step: CGFloat = 4) {
            let n = max(1, Int((hypot(b.x - a.x, b.y - a.y) / step).rounded(.up)))
            for k in 1 ... n {
                let t = CGFloat(k) / CGFloat(n)
                pointer.move(to: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                frame()
            }
        }

        /// Rests until the card opened and its glass came to rest below the strip.
        func openByResting(on p: CGPoint) async {
            await rest(at: p, until: { self.isOpen })
            await rest(at: p, frames: 40, seconds: 0)
        }
    }

    nonisolated static let clips = TrackingPointer.Clip.allCases

    /// The owner's bug: the card came after the rest on the dial and went away at once, with the pointer still on the dial.
    /// The glass grew out of the dial under the pointer and away from it; the card heard the pointer leave and closed, and the
    /// strip, which tells only changes, had nothing new to say.
    @Test(arguments: clips) func aCardOpenedByRestingStaysWhileThePointerRests(clip: TrackingPointer.Clip) async throws {
        let r = Rig(clip: clip)
        let dial = try r.dial(1)
        let start = ContinuousClock.now
        await r.rest(at: dial, until: { r.isOpen })
        #expect(r.isOpen)
        #expect(ContinuousClock.now - start >= .seconds(CardIntent.openDelay))
        await r.rest(at: dial, frames: 45, seconds: CardIntent.closeDelay + 0.3)
        #expect(r.isOpen)
        #expect(r.cards == ["t1"], "\(r.pointer.log)") // opened once, never closed
        #expect(r.tip == "-")
        // What made it close is still there: the glass left the pointer, and the card heard it go.
        #expect(r.card.maxY < dial.y - GaugePlace.targetHalfHeight)
        #expect(r.cardExits >= 1, "\(r.pointer.log)")
    }

    /// The same rest with Reduce Motion: nothing grows, the card stands at its place below the strip at once, the pointer
    /// on the dial is never in it, and it stays.
    @Test(arguments: clips) func withReduceMotionACardOpenedByRestingStaysToo(clip: TrackingPointer.Clip) async throws {
        let r = Rig(clip: clip, reduceMotion: true)
        let dial = try r.dial(1)
        let start = ContinuousClock.now
        await r.rest(at: dial, until: { r.isOpen })
        #expect(r.isOpen)
        #expect(ContinuousClock.now - start >= .seconds(CardIntent.openDelay))
        #expect(abs(r.card.width - CardPlan.width) < 1 && r.card.maxY < dial.y - GaugePlace.targetHalfHeight, "\(r.card)")
        await r.rest(at: dial, frames: 45, seconds: CardIntent.closeDelay + 0.3)
        #expect(r.isOpen)
        #expect(r.cards == ["t1"], "\(r.pointer.log)")
        #expect(r.tip == "-")
        #expect(r.cardExits == 0, "\(r.pointer.log)")
    }

    @Test(arguments: clips) func fromTheDialIntoTheCardAndOutOfBoth(clip: TrackingPointer.Clip) async throws {
        let r = Rig(clip: clip)
        let dial = try r.dial(1)
        await r.openByResting(on: dial)
        let inCard = CGPoint(x: dial.x, y: r.card.maxY - 40)
        r.sweep(from: dial, to: inCard)
        await r.rest(at: inCard, frames: 30, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.cards == ["t1"], "\(r.pointer.log)")
        // Out through its lower edge, onto the terminal.
        let below = CGPoint(x: inCard.x, y: r.card.minY - 30)
        r.sweep(from: inCard, to: below)
        let left = ContinuousClock.now
        await r.rest(at: below, until: { !r.isOpen })
        #expect(!r.isOpen && r.cards == ["t1", "-"])
        #expect(ContinuousClock.now - left >= .seconds(CardIntent.closeDelay))
    }

    /// The gap between the dial and the card: a hand that takes its time there still finds the card.
    @Test func aSlowHandCrossesTheGap() async throws {
        let r = Rig()
        let dial = try r.dial(1)
        await r.openByResting(on: dial)
        let offDial = CGPoint(x: dial.x, y: dial.y - GaugePlace.targetHalfHeight - 2)
        let inGap = CGPoint(x: dial.x, y: r.card.maxY + 3)
        r.sweep(from: dial, to: offDial)
        let left = ContinuousClock.now
        try await Task.sleep(for: .milliseconds(60))
        r.sweep(from: offDial, to: inGap, step: 2)
        try await Task.sleep(for: .milliseconds(60))
        let arrived = ContinuousClock.now
        r.sweep(from: inGap, to: CGPoint(x: dial.x, y: r.card.maxY - 20))
        // The time in the gap is real time; a main thread held by other tests can stretch it past the grace.
        if arrived - left < .seconds(CardIntent.closeDelay) {
            await r.rest(at: CGPoint(x: dial.x, y: r.card.maxY - 20), frames: 20, seconds: CardIntent.closeDelay + 0.1)
            #expect(r.isOpen && r.cards == ["t1"], "\(r.pointer.log)")
        }
    }

    @Test func leavingTheDialAlongTheStripClosesItOrMovesItOn() async throws {
        let r = Rig()
        let dial = try r.dial(1)
        await r.openByResting(on: dial)
        // Onto the title of the same tab.
        let title = CGPoint(x: dial.x - 90, y: dial.y)
        r.sweep(from: dial, to: title)
        await r.rest(at: title, until: { !r.isOpen })
        #expect(!r.isOpen && r.cards == ["t1", "-"])
        // Rested on again, then on to the next dial: the card glides there.
        await r.openByResting(on: dial)
        let next = try r.dial(2)
        r.sweep(from: dial, to: next, step: 12)
        await r.rest(at: next, until: { r.cards.last == "t2" })
        await r.rest(at: next, frames: 30, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.cards == ["t1", "-", "t1", "t2"], "\(r.pointer.log)")
    }

    @Test(arguments: clips) func aClickPinsItAndASecondClickLetsItGo(clip: TrackingPointer.Clip) async throws {
        let r = Rig(clip: clip)
        let dial = try r.dial(1)
        await r.openByResting(on: dial)
        r.pointer.click()
        #expect(r.isOpen && r.isPinned && r.selected.isEmpty, "\(r.pointer.log)")
        // Pinned, it stays when the pointer goes.
        let away = CGPoint(x: dial.x, y: 120)
        r.sweep(from: dial, to: away, step: 12)
        await r.rest(at: away, frames: 20, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.isPinned)
        r.sweep(from: away, to: dial, step: 12)
        r.pointer.click()
        #expect(!r.isOpen && r.cards == ["t1", "-"])
        // Closed by a click, it does not come back under the pointer that closed it, while the glass shrinks into the dial.
        await r.rest(at: dial, frames: 50, seconds: CardIntent.openDelay + 0.3)
        #expect(!r.isOpen && r.cards == ["t1", "-"], "\(r.pointer.log)")
    }

    /// A click while the glass still grows over the dial lands on the card, and pins it as well.
    @Test func aClickWhileItGrowsPinsIt() async throws {
        let r = Rig()
        let dial = try r.dial(1)
        await r.rest(at: dial, until: { r.isOpen })
        r.frame()
        #expect(r.card.contains(dial))
        r.pointer.click()
        #expect(r.isOpen && r.isPinned && r.selected.isEmpty, "\(r.pointer.log)")
        let away = CGPoint(x: dial.x, y: 120)
        r.sweep(from: dial, to: away, step: 12)
        await r.rest(at: away, frames: 40, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.isPinned)
    }

    /// With Reduce Motion nothing grows over the dial: a click right after the card opened lands on the dial, and pins the
    /// card all the same.
    @Test func withReduceMotionAClickOnTheDialPinsIt() async throws {
        let r = Rig(reduceMotion: true)
        let dial = try r.dial(1)
        await r.rest(at: dial, until: { r.isOpen })
        r.frame()
        #expect(!r.card.contains(dial) && abs(r.card.width - CardPlan.width) < 1, "\(r.card)")
        r.pointer.click()
        #expect(r.isOpen && r.isPinned && r.selected.isEmpty, "\(r.pointer.log)")
        let away = CGPoint(x: dial.x, y: 120)
        r.sweep(from: dial, to: away, step: 12)
        await r.rest(at: away, frames: 40, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.isPinned)
    }

    struct Return: Sendable, CustomTestStringConvertible {
        var name: String
        /// Where the pointer waits for the card to close: on the title of the same tab, else just below the card.
        var fromTitle = false
        /// Frames it stays there once the card closed, while the glass shrinks into its dial.
        var wait = 0
        /// The tab whose dial it comes back to.
        var tab = 1
        var testDescription: String { name }
    }

    nonisolated static let returns: [Return] = [
        Return(name: "up from the terminal at once"),
        Return(name: "up from the terminal three frames later", wait: 3),
        Return(name: "up from the terminal to the next dial", tab: 2),
        Return(name: "along the strip from the title", fromTitle: true),
    ]

    /// The card closed as the pointer left it, and a quick hand comes back onto a dial while the glass still shrinks into its
    /// own: on the way the pointer goes into the glass of a card that is no longer open, and is still in it when the strip
    /// says "on the dial". Resting there opens that dial's card. Before, the glass counted as "on the card" and the card
    /// stayed closed under a pointer at rest on the dial, the owner's symptom once more.
    @Test(arguments: returns) func backOnADialWhileTheGlassShrinks(_ c: Return) async throws {
        let r = Rig()
        let dial = try r.dial(1), target = try r.dial(c.tab)
        await r.openByResting(on: dial)
        let off = c.fromTitle ? CGPoint(x: dial.x - 60, y: dial.y) : CGPoint(x: dial.x - 4, y: r.card.minY - 10)
        r.sweep(from: dial, to: off, step: c.fromTitle ? 4 : 20)
        await r.rest(at: off, until: { !r.isOpen })
        #expect(!r.isOpen && r.cards == ["t1", "-"])
        for _ in 0 ..< c.wait {
            r.pointer.move(to: off)
            r.frame()
        }
        r.sweep(from: off, to: target, step: c.fromTitle ? 3 : 30)
        await r.rest(at: target, until: { r.isOpen })
        await r.rest(at: target, frames: 40, seconds: CardIntent.closeDelay + 0.3)
        #expect(r.isOpen && r.cards == ["t1", "-", r.ids[c.tab]], "\(r.pointer.log.suffix(8))")
    }

    /// A capture's pointer (`simulateHover`, tabs-demo and the app's control channel) tells only its own changes. A card
    /// closed and opened again is a new view that nothing is on: the same pointer on it is news again, else the host would
    /// take the card for empty under it.
    @Test func aCapturesPointerOnACardOpenedAgainCounts() {
        let r = Rig()
        r.chrome.showResources(of: "t1")
        for _ in 0 ..< 40 { r.frame() }
        let inCard = CGPoint(x: r.card.midX, y: r.card.midY)
        r.chrome.simulateHover(atWindowPoint: inCard)
        #expect(r.isOpen && r.pointerSeen == "card")
        r.chrome.closeResources(animated: false)
        #expect(!r.isOpen && r.pointerSeen == "-")
        r.chrome.showResources(of: "t1")
        for _ in 0 ..< 40 { r.frame() }
        #expect(r.card.contains(inCard))
        r.chrome.simulateHover(atWindowPoint: inCard)
        #expect(r.isOpen && r.pointerSeen == "card")
        r.chrome.simulateHover(atWindowPoint: nil)
        #expect(r.pointerSeen == "-")
    }

    @Test(arguments: setups) func everywhere(_ s: Setup) async throws {
        let r = Rig(s)
        let dial = try r.dial(s.tab)
        guard r.roomy else {
            // A tab this narrow has no dial under the pointer: the card opens from the menu only.
            await r.rest(at: dial, frames: 30, seconds: CardIntent.openDelay + 0.3)
            #expect(!r.isOpen && r.cards.isEmpty)
            r.chrome.showResources(of: r.ids[s.tab])
            let away = CGPoint(x: dial.x, y: 120)
            r.sweep(from: dial, to: away, step: 12)
            await r.rest(at: away, frames: 20, seconds: CardIntent.closeDelay + 0.2)
            #expect(r.isOpen && r.isPinned)
            return
        }
        let id = r.ids[s.tab]
        await r.openByResting(on: dial)
        await r.rest(at: dial, frames: 20, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.cards == [id], "\(r.pointer.log)")
        #expect(r.tip == "-")
        #expect(abs(r.card.width - CardPlan.width) < 1 && r.card.minX >= 0 && r.card.maxX <= s.width)
        let inCard = CGPoint(x: dial.x, y: r.card.maxY - 40)
        r.sweep(from: dial, to: inCard)
        await r.rest(at: inCard, frames: 20, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.cards == [id])
        let below = CGPoint(x: inCard.x, y: r.card.minY - 30)
        r.sweep(from: inCard, to: below)
        await r.rest(at: below, until: { !r.isOpen })
        #expect(!r.isOpen && r.cards == [id, "-"])
        // Back on the dial, and a click keeps it.
        r.sweep(from: below, to: dial, step: 12)
        await r.openByResting(on: dial)
        r.pointer.click()
        #expect(r.isOpen && r.isPinned && r.selected.isEmpty)
        r.sweep(from: dial, to: below, step: 12)
        await r.rest(at: below, frames: 20, seconds: CardIntent.closeDelay + 0.2)
        #expect(r.isOpen && r.isPinned && r.cards == [id, "-", id])
    }
}
