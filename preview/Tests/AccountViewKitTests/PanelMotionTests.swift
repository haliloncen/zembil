import AccountKit
import AppKit
import Foundation
import Testing
@testable import AccountViewKit

/// fix/panel-motion (the owner: "the cards open and close smoothly, but the panel's outer container jumps to the new height
/// at once"): the panel's bottom edge moves with what lies above it. The tests give the display's frames themselves, one
/// hundredth of a second after another, and look at the panel after each.
@Suite("Accounts: the panel's edge moves with its page", .serialized)
@MainActor
struct PanelMotionTests {
    /// An open panel with room for `room` points on its screen, its motion in the test's hands.
    @MainActor
    private final class Moving {
        let rig = PanelToggleTests.Rig()
        let view: AccountsPanelView
        let window: NSWindow
        private var now: CFTimeInterval = 100

        init(room: CGFloat = 4000, reducedMotion: Bool = false) throws {
            // No reading changes the page meanwhile.
            rig.service.stop()
            rig.panel.visibleFrame = { _ in NSRect(x: -31000, y: -2000, width: 4000, height: room + 16) }
            rig.clickItem()
            view = rig.panel.view
            window = try #require(rig.panel.windowForTesting)
            view.setDisplayOptions(contrast: false, transparency: false, motion: reducedMotion)
            view.layoutSubtreeIfNeeded()
            view.motion.followsDisplay = false
            view.motion.clock = { [unowned self] in now }
        }

        /// The next frame; false when nothing moves any more.
        func frame() -> Bool {
            now += 0.01
            view.motion.step(at: now)
            return view.motion.isMoving
        }

        /// Every frame until the panel is at rest.
        func toRest(_ look: () -> Void) {
            var frames = 0
            repeat {
                look()
                frames += 1
            } while frame() && frames < 500
            // As the window does before it shows the last frame.
            view.layoutSubtreeIfNeeded()
            look()
            #expect(!view.motion.isMoving && frames > 10, "\(frames) frames")
        }

        /// Between the lowest thing on the page and the panel's edge.
        func foot(_ part: NSView) -> CGFloat { window.frame.height - part.convert(part.bounds, to: view).maxY }
        /// Between the card that opens and the next thing under it.
        func under(_ card: PanelRowView, _ next: NSView) -> CGFloat { next.frame.minY - card.frame.minY - card.plateHeight }
        /// Where a click on the middle of `part` goes: to it (or a part of it), else what took it.
        func click(on part: NSView) -> NSView? {
            let hit = view.hitTest(view.superview!.convert(NSPoint(x: part.bounds.midX, y: part.bounds.midY), from: part))
            return hit?.isDescendant(of: part) == true ? part : hit
        }
    }

    /// A card that opens, and closes again: at every frame the foot is as far from the edge as at rest, what lies under the
    /// card as far from the card, and the top stands still. On the way the page neither scrolls nor shows a scroller.
    @Test func theEdgeAndTheFootMoveAsOne() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let card = try #require(p.view.rowView(AccountID("personal"))), foot = p.foot(p.view.addButton)
        let top = p.window.frame.maxY, low = p.window.frame.height
        let gap = p.under(card, p.view.rules)
        for opens in [true, false] {
            let from = p.window.frame.height
            p.view.toggleExpanded(AccountID("personal"))
            #expect(p.window.frame.height == from, "it starts from where it stands")
            var heights: Set<CGFloat> = []
            p.toRest {
                heights.insert(p.window.frame.height)
                #expect(abs(p.foot(p.view.addButton) - foot) < 0.51, "\(p.foot(p.view.addButton)) for \(foot) at \(p.window.frame.height)")
                #expect(abs(p.under(card, p.view.rules) - gap) < 0.51)
                #expect(p.window.frame.maxY == top)
                #expect(p.view.scroll.contentView.bounds.minY == 0 && p.view.scroll.verticalScroller?.isHidden != false)
            }
            #expect(heights.count > 15, "it goes there in steps: \(heights.sorted())")
            #expect(opens ? p.window.frame.height > low + 60 : p.window.frame.height == low)
            #expect(abs(p.window.frame.height - p.view.preferredHeight()) < 0.51)
        }
    }

    /// One card opens and the open one closes: neither lets go of what lies under it, nor the foot of the edge.
    @Test func oneOpensAsTheOtherCloses() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let work = try #require(p.view.rowView(AccountID("work"))), personal = try #require(p.view.rowView(AccountID("personal")))
        p.view.toggleExpanded(AccountID("work"))
        p.view.motion.finish()
        p.view.layoutSubtreeIfNeeded()
        let foot = p.foot(p.view.addButton), gap = p.under(personal, p.view.rules)
        p.view.toggleExpanded(AccountID("personal"))
        p.toRest {
            #expect(p.under(work, personal) == AccountsPanelView.rowGap && abs(p.under(personal, p.view.rules) - gap) < 0.51)
            #expect(abs(p.foot(p.view.addButton) - foot) < 0.51)
        }
        #expect(!work.isExpanded && personal.isExpanded)
    }

    /// A card opened while the one above it still closes: it keeps what lies under it all the way, as if it moved alone.
    @Test func aCardOpensUnderOneThatStillCloses() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let work = try #require(p.view.rowView(AccountID("work"))), personal = try #require(p.view.rowView(AccountID("personal")))
        p.view.toggleExpanded(AccountID("work"))
        p.view.motion.finish()
        p.view.layoutSubtreeIfNeeded()
        let foot = p.foot(p.view.addButton), gap = p.under(personal, p.view.rules)
        p.view.toggleExpanded(AccountID("work"))
        for _ in 0 ..< 6 { #expect(p.frame()) }
        p.view.toggleExpanded(AccountID("personal"))
        p.toRest {
            #expect(p.under(work, personal) == AccountsPanelView.rowGap)
            #expect(abs(p.under(personal, p.view.rules) - gap) < 0.51, "\(p.under(personal, p.view.rules)) for \(gap)")
            #expect(abs(p.foot(p.view.addButton) - foot) < 0.51)
        }
        #expect(!work.isExpanded && personal.isExpanded)
    }

    /// The last card opens over what lies under it: a click on what still shows there reaches it, not the card's details,
    /// which have not come that far.
    @Test func aClickReachesWhatShows() throws {
        let p = try Moving()
        defer { p.rig.close() }
        p.view.onOpenRules = {}
        p.view.layoutSubtreeIfNeeded()
        let card = try #require(p.view.rowView(AccountID("personal"))), rules = p.view.rules
        p.view.toggleExpanded(AccountID("personal"))
        p.toRest {
            for control in [rules.historyButton, rules.toggle] as [NSView] {
                #expect(p.click(on: control) === control, "\(p.click(on: control).map { "\(type(of: $0))" } ?? "nothing") at \(card.plateHeight) pt")
            }
            #expect(p.click(on: card.name) === card)
        }
        #expect(p.click(on: card.rotation) === card.rotation)
    }

    /// Closed again while it still opens: the panel turns round where it is.
    @Test func aSecondChangeStartsFromWhatShows() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let low = p.window.frame.height, foot = p.foot(p.view.addButton)
        p.view.toggleExpanded(AccountID("personal"))
        while p.window.frame.height < low + 40, p.frame() {}
        let half = p.window.frame.height
        #expect(half < p.view.preferredHeight() - 20, "still on its way")
        p.view.toggleExpanded(AccountID("personal"))
        #expect(p.window.frame.height == half)
        p.toRest {
            #expect(p.window.frame.height <= half && abs(p.foot(p.view.addButton) - foot) < 0.51)
        }
        #expect(p.window.frame.height == low)
    }

    /// To the history and back: the edge moves while the pages slide, and the page that left goes when both are there.
    @Test func theEdgeGoesWithATurnedPage() throws {
        let p = try Moving()
        defer { p.rig.close() }
        for i in 0 ..< 30 { p.rig.service.recordForTesting(.rescuedLogin, at: t0.addingTimeInterval(Double(i - 40) * 600)) }
        let accounts = p.window.frame.height
        p.view.showPage(.history, animated: true)
        #expect(p.window.frame.height == accounts && p.view.historyScroll.frame.minX == AccountsPanelView.width)
        var last = p.window.frame.height
        p.toRest {
            #expect(abs(p.window.frame.height - last) < 0.2 * abs(p.view.preferredHeight() - accounts), "no jump: \(last) to \(p.window.frame.height)")
            last = p.window.frame.height
            #expect(p.view.historyScroll.frame.minX == p.view.scroll.frame.maxX, "side by side")
        }
        let page = p.view.historyPage
        #expect(last > accounts + 100 && abs(last - p.view.preferredHeight()) < 0.51 && p.view.scroll.isHidden)

        // The foot asks: its buttons and the edge go down as one, and up again.
        let foot = p.foot(page.clearButton)
        page.clearButton.onPress?()
        p.toRest { #expect(abs(p.foot(page.confirmButton) - foot) < 0.51) }
        #expect(p.window.frame.height > last + 10)
        page.keepButton.onPress?()
        p.toRest { #expect(abs(p.foot(page.clearButton) - foot) < 0.51) }
        #expect(p.window.frame.height == last)

        p.view.showPage(.accounts, animated: true)
        p.toRest {}
        #expect(p.window.frame.height == accounts && p.view.historyScroll.isHidden)
    }

    /// Something happens while the history shows: the new entry comes in under the day card's upper edge and pushes the others
    /// down. No row lies over another on the way, the hairlines stay between them, and the foot stays with the edge.
    @Test func aNewEntryPushesTheOthersDown() throws {
        let p = try Moving()
        defer { p.rig.close() }
        for i in 0 ..< 4 { p.rig.service.recordForTesting(.rescuedLogin, at: t0.addingTimeInterval(Double(i - 10) * 6)) }
        p.view.showPage(.history, animated: false)
        p.view.layoutSubtreeIfNeeded()
        let page = p.view.historyPage, first = try #require(page.shownRows.first)
        let card = try #require(sequence(first: first as NSView, next: \.superview).first { $0 is HistoryDayCard })
        func place(_ v: NSView) -> CGRect { v.convert(v.bounds, to: card) }
        // (Each view's own thin layers: AppKit puts the layers of the views together only as it draws.)
        func hairlines(_ v: NSView) -> [CGFloat] {
            let own = (v.layer?.sublayers ?? []).filter { !$0.isHidden && $0.delegate == nil && $0.frame.height > 0 && $0.frame.height <= 1 }
            return own.map { v.convert(CGPoint(x: 0, y: $0.frame.midY), to: card).y } + v.subviews.flatMap(hairlines)
        }
        let height = p.window.frame.height, foot = p.foot(page.keptLabel)
        p.rig.service.recordForTesting(.rescuedLogin, at: t0.addingTimeInterval(-1))
        p.view.refresh(animated: true)
        let rows = page.shownRows
        #expect(rows.count == 5 && rows[1] === first && place(first).minY == 0 && p.window.frame.height == height, "it starts from what shows")
        p.toRest {
            for (above, below) in zip(rows, rows.dropFirst()) { #expect(place(below).minY == place(above).maxY) }
            let borders = rows.dropLast().map { place($0).maxY }, lines = hairlines(card).sorted()
            #expect(lines.count == borders.count && zip(lines, borders).allSatisfy { abs($0 - $1) <= 1 }, "\(lines) for \(borders)")
            #expect(place(rows[0]).minY == 0 || rows[0].convert(rows[0].visibleRect, to: card).minY >= 0, "nothing of it over the card's edge")
            #expect(abs(p.foot(page.keptLabel) - foot) < 0.51)
        }
        #expect(place(rows[0]).minY == 0 && p.window.frame.height == height + rows[0].frame.height)
    }

    /// The screen has room for the closed list alone. A card that opens makes the page scroll, not the panel taller; and when
    /// it closes under a page scrolled to its end, that end stays at the panel's edge all the way.
    @Test func theScreenCapsItAndThePageScrolls() throws {
        let height = try { let p = try Moving(); defer { p.rig.close() }; return p.window.frame.height }()
        let p = try Moving(room: height + 30)
        defer { p.rig.close() }
        let foot = p.foot(p.view.addButton), page = try #require(p.view.scroll.documentView)
        p.view.toggleExpanded(AccountID("personal"))
        p.toRest { #expect(p.window.frame.height <= height + 30 && p.view.scroll.contentView.bounds.minY == 0) }
        #expect(p.window.frame.height == height + 30 && page.frame.height > height + 60)

        let clip = p.view.scroll.contentView
        clip.scroll(to: NSPoint(x: 0, y: page.frame.height - clip.bounds.height))
        #expect(abs(p.foot(p.view.addButton) - foot) < 0.51, "scrolled to its end")
        p.view.toggleExpanded(AccountID("personal"))
        // (The spring swings a little past its place, and the scrolled page does not follow it there.)
        p.toRest { #expect(abs(p.foot(p.view.addButton) - foot) < 4, "\(p.foot(p.view.addButton)) for \(foot) at \(p.window.frame.height)") }
        #expect(p.window.frame.height == height && clip.bounds.minY == 0 && abs(p.foot(p.view.addButton) - foot) < 0.51)
    }

    /// Closed with a card open, and opened again where the screen has not quite the room for the closed list: when the list
    /// gets shorter the edge comes up with the foot, not after it.
    @Test func openedAgainTheEdgeStillGoesWithTheFoot() throws {
        let height = try { let p = try Moving(); defer { p.rig.close() }; return p.window.frame.height }()
        let p = try Moving(room: height - 20)
        defer { p.rig.close() }
        let foot = p.foot(p.view.addButton)
        p.view.toggleExpanded(AccountID("personal"))
        p.view.motion.finish()
        p.rig.panel.close(animated: false)
        p.rig.clickItem()
        // (The test's screen has less room than the one the panel opens on.)
        p.window.setFrame(NSRect(x: p.window.frame.minX, y: p.window.frame.maxY - height + 20, width: p.window.frame.width, height: height - 20), display: false)
        p.view.layoutSubtreeIfNeeded()
        var state = p.rig.service.state
        state.accounts.removeLast()
        p.rig.service.setStateForTesting(state)
        p.view.refresh(animated: true)
        p.toRest { #expect(p.foot(p.view.addButton) <= foot + 0.51, "\(p.foot(p.view.addButton)) for \(foot) at \(p.window.frame.height)") }
        #expect(p.window.frame.height < height - 20 && abs(p.foot(p.view.addButton) - foot) < 0.51)
    }

    /// The history's question where the screen has no more room, on a page that scrolled before and on one that just fitted:
    /// its buttons stay in sight, at the panel's edge.
    @Test(arguments: [false, true], [false, true]) func theQuestionStaysInSight(scrolls: Bool, reducedMotion: Bool) throws {
        func opened(room: CGFloat) throws -> Moving {
            let p = try Moving(room: room, reducedMotion: reducedMotion)
            for i in 0 ..< 30 { p.rig.service.recordForTesting(.rescuedLogin, at: t0.addingTimeInterval(Double(i - 40) * 600)) }
            p.view.showPage(.history, animated: false)
            p.view.layoutSubtreeIfNeeded()
            return p
        }
        let whole = try { let p = try opened(room: 4000); defer { p.rig.close() }; return p.window.frame.height }()
        let room = whole + (scrolls ? -200 : 10)
        let p = try opened(room: room)
        defer { p.rig.close() }
        let page = p.view.historyPage, clip = p.view.historyScroll.contentView
        clip.scroll(to: NSPoint(x: 0, y: page.frame.height - clip.bounds.height))
        let foot = p.foot(page.clearButton)
        #expect(p.window.frame.height == min(whole, room) && foot > 0 && foot < 40)
        page.clearButton.onPress?()
        if reducedMotion { p.view.layoutSubtreeIfNeeded() } else { p.toRest { #expect(abs(p.foot(page.confirmButton) - foot) < 0.51) } }
        #expect(p.window.frame.height == room && abs(p.foot(page.confirmButton) - foot) < 0.51)
        page.keepButton.onPress?()
        if reducedMotion { p.view.layoutSubtreeIfNeeded() } else { p.toRest { #expect(abs(p.foot(page.clearButton) - foot) < 0.51) } }
        #expect(abs(p.foot(page.clearButton) - foot) < 0.51)
    }

    /// Reduce Motion: the panel and its parts are in their places at once.
    @Test func reduceMotionIsThereAtOnce() throws {
        let p = try Moving(reducedMotion: true)
        defer { p.rig.close() }
        let low = p.window.frame.height, foot = p.foot(p.view.addButton)
        p.view.toggleExpanded(AccountID("personal"))
        #expect(!p.view.motion.isMoving && p.window.frame.height > low + 60 && abs(p.foot(p.view.addButton) - foot) < 0.51)
        p.view.toggleExpanded(AccountID("personal"))
        #expect(!p.view.motion.isMoving && p.window.frame.height == low)
    }

    /// Closed while a card opens: nothing goes on out of sight, and the next opening is in its own height at once.
    @Test func closedOnTheWayItStops() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let low = p.window.frame.height
        p.view.toggleExpanded(AccountID("personal"))
        while p.window.frame.height < low + 40, p.frame() {}
        p.rig.panel.close(animated: false)
        #expect(!p.view.motion.isMoving && !p.view.motion.isRunning)
        p.rig.clickItem()
        #expect(p.rig.isOpen && !p.view.motion.isMoving && p.window.frame.height == low && p.view.expandedID == nil)
    }

    /// Cards that made room for a carried one keep their places while something else on the page is laid out.
    @Test func roomForACarriedCardStays() throws {
        let p = try Moving()
        defer { p.rig.close() }
        let work = try #require(p.view.rowView(AccountID("work")))
        let first = work.frame.minY
        #expect(p.view.holdForTesting(AccountID("personal"), at: 0))
        p.toRest {
            p.view.needsLayout = true
            p.view.layoutSubtreeIfNeeded()
            #expect(work.frame.minY >= first)
        }
        #expect(work.frame.minY == first + PanelRowView.collapsedHeight + AccountsPanelView.rowGap)
        p.view.releaseForTesting()
    }
}
