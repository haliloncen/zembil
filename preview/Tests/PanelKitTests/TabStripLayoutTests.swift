import CoreGraphics
import Testing
@testable import PanelKit

@Suite struct TabStripLayoutTests {
    /// Room between the capsule's left edge and the right edge of the + button, on the built-in display: 1704 - 8 - 8 - 114 - 8.
    let wide: CGFloat = 1566

    @Test func fewTabsKeepTheirLargestWidth() {
        let l = TabStripLayout(count: 5, room: wide)
        #expect(l.tabWidth == 212)
        #expect(l.capsuleWidth == CGFloat(5 * 212 + 6)) // 1066, as measured in the design
        #expect(!l.overflows)
        #expect(l.maxScroll == 0)
    }

    @Test func tabsShrinkToFitBeforeTheStripScrolls() {
        let l = TabStripLayout(count: 10, room: wide)
        #expect(!l.overflows)
        #expect(l.tabWidth < 212 && l.tabWidth >= 128)
        #expect(l.capsuleWidth <= wide - 44)
    }

    @Test func noTabGetsNarrowerThan128() {
        for count in 1...40 {
            for room in stride(from: 300 as CGFloat, through: 1900, by: 57) {
                let l = TabStripLayout(count: count, room: room)
                #expect(l.tabWidth >= 128, "\(count) tabs in \(room)")
                let used = l.capsuleWidth + 8 + 36 + (l.overflows ? 62 : 0)
                #expect(used <= room + 0.5, "\(count) tabs in \(room) use \(used)")
            }
        }
    }

    @Test func overflowStartsExactlyWhenTheSmallestTabsDoNotFit() {
        let fits = 11 * 128 + 6 + 44 as CGFloat
        #expect(!TabStripLayout(count: 11, room: fits).overflows)
        #expect(TabStripLayout(count: 11, room: fits - 1).overflows)
    }

    @Test func fourteenTabsLeaveRoomForTheCounter() {
        let l = TabStripLayout(count: 14, room: wide)
        #expect(l.overflows)
        #expect(l.capsuleWidth == wide - 44 - 62)
        #expect(l.tabWidth == 138)
        #expect(l.maxScroll == 14 * 138 + 6 - l.capsuleWidth)
    }

    @Test func aTinyPanelStillHasAStrip() {
        let l = TabStripLayout(count: 9, room: 40)
        #expect(l.tabWidth == 128)
        #expect(l.capsuleWidth >= 128 + 6)
    }

    @Test func widthIsHeldWhileTabsAreClosedOneAfterAnother() {
        let before = TabStripLayout(count: 10, room: wide)
        let after = TabStripLayout(count: 9, room: wide, held: before.tabWidth)
        #expect(after.tabWidth == before.tabWidth)
        #expect(TabStripLayout(count: 9, room: wide).tabWidth > before.tabWidth)
    }

    @Test func slotsAndPoints() {
        let l = TabStripLayout(count: 4, room: wide)
        #expect(l.slotX(0) == 3)
        #expect(l.slotX(2) == CGFloat(3 + 2 * 212))
        #expect(l.slot(atContentX: 2) == nil)
        #expect(l.slot(atContentX: 3) == 0)
        #expect(l.slot(atContentX: 3 + 212) == 1)
        #expect(l.slot(atContentX: 3 + 4 * 212) == nil)
    }

    @Test func dropSlotFollowsTheMiddleOfTheTab() {
        let l = TabStripLayout(count: 4, room: wide)
        for i in 0..<4 { #expect(l.dropSlot(draggedMidX: l.slotX(i) + 106) == i) }
        #expect(l.dropSlot(draggedMidX: l.slotX(1) - 1) == 0)
        #expect(l.dropSlot(draggedMidX: l.slotX(1) + 1) == 1)
        #expect(l.dropSlot(draggedMidX: -500) == 0)
        #expect(l.dropSlot(draggedMidX: 9999) == 3)
    }

    @Test func revealShowsTheTabWithAPieceOfItsNeighbours() {
        let l = TabStripLayout(count: 14, room: wide)
        #expect(l.scrollRevealing(0, from: 300) == 0)
        #expect(l.scrollRevealing(13, from: 0) == l.maxScroll)
        let s = l.scrollRevealing(11, from: 0)
        #expect(l.slotX(11) + l.tabWidth <= s + l.capsuleWidth)
        #expect(l.scrollRevealing(11, from: s) == s) // already in view: nothing moves
        #expect(TabStripLayout(count: 3, room: wide).scrollRevealing(2, from: 0) == 0)
    }

    @Test func fadesOnlyWhereSomethingIsHidden() {
        let l = TabStripLayout(count: 14, room: wide)
        #expect(l.fades(scroll: 0).left == 0 && l.fades(scroll: 0).right == 1)
        #expect(l.fades(scroll: l.maxScroll).left == 1 && l.fades(scroll: l.maxScroll).right == 0)
        #expect(TabStripLayout(count: 3, room: wide).fades(scroll: 0) == (0, 0))
    }

    @Test func autoScrollOnlyAtEdgesThatHideTabs() {
        let l = TabStripLayout(count: 14, room: wide)
        #expect(l.autoScrollSpeed(pointerX: 10, scroll: 0) == 0)
        #expect(l.autoScrollSpeed(pointerX: 10, scroll: 100) < 0)
        #expect(l.autoScrollSpeed(pointerX: 400, scroll: 100) == 0)
        #expect(l.autoScrollSpeed(pointerX: l.capsuleWidth - 5, scroll: 100) > 0)
        #expect(l.autoScrollSpeed(pointerX: l.capsuleWidth - 5, scroll: l.maxScroll) == 0)
        #expect(abs(l.autoScrollSpeed(pointerX: -300, scroll: 100)) <= 900)
    }

    @Test func aTabPushedAgainstAnEdgeScrollsBeforeThePointerGetsThere() {
        let l = TabStripLayout(count: 14, room: wide), w = l.tabWidth
        #expect(l.autoScrollSpeed(pointerX: 60, tab: -9...(w - 9), scroll: 100) == 0) // taken where it was half hidden
        #expect(l.autoScrollSpeed(pointerX: 60, tab: -40...(w - 40), scroll: 100) < 0)
        #expect(l.autoScrollSpeed(pointerX: 60, tab: -40...(w - 40), scroll: 0) == 0)
        let end = l.capsuleWidth
        #expect(l.autoScrollSpeed(pointerX: end - 60, tab: (end - 98)...(end + 40), scroll: 100) > 0)
        #expect(l.autoScrollSpeed(pointerX: end - 60, tab: (end - 98)...(end + 40), scroll: l.maxScroll) == 0)
    }

    @Test func movedReorders() {
        #expect(TabStripLayout.moved([0, 1, 2, 3], from: 0, to: 2) == [1, 2, 0, 3])
        #expect(TabStripLayout.moved([0, 1, 2, 3], from: 3, to: 0) == [3, 0, 1, 2])
        #expect(TabStripLayout.moved([0, 1, 2], from: 1, to: 1) == [0, 1, 2])
        #expect(TabStripLayout.moved([0, 1, 2], from: 9, to: 0) == [0, 1, 2])
        #expect(TabStripLayout.moved([0, 1, 2], from: 0, to: 99) == [1, 2, 0])
    }
}

@Suite struct TabDragMachineTests {
    let strip = CGRect(x: 0, y: 0, width: 600, height: 36)

    /// `#expect` takes no mutating calls, so the machine sits in a box.
    private final class Box {
        var m = TabDragMachine()
        var state: TabDragMachine.State { m.state }
        func move(to p: CGPoint, strip: CGRect) -> [TabDragMachine.Step] { m.move(to: p, strip: strip) }
        func release() -> TabDragMachine.Step? { m.release() }
        func cancel() -> TabDragMachine.Step? { m.cancel() }
        func resolve() -> Bool { m.resolve() }
    }

    private func pressed(at p: CGPoint = CGPoint(x: 100, y: 18)) -> Box {
        let box = Box()
        box.m.press(at: p)
        return box
    }

    @Test func aPressThatDoesNotMoveIsAClick() {
        let m = pressed()
        #expect(m.move(to: CGPoint(x: 103, y: 20), strip: strip) == [])
        #expect(m.release() == .clicked)
        #expect(m.state == .idle)
    }

    @Test func fivePointsLiftTheTab() {
        let m = pressed()
        #expect(m.move(to: CGPoint(x: 104.9, y: 18), strip: strip) == [])
        #expect(m.move(to: CGPoint(x: 105, y: 18), strip: strip) == [.lifted])
        #expect(m.move(to: CGPoint(x: 200, y: 18), strip: strip) == [.moved])
        #expect(m.release() == .dropped)
    }

    @Test func leavesAt24PointsAndComesBackNearer() {
        let m = pressed()
        _ = m.move(to: CGPoint(x: 120, y: 18), strip: strip)
        #expect(m.move(to: CGPoint(x: 120, y: -23.9), strip: strip) == [.moved])
        #expect(m.state == .reordering)
        #expect(m.move(to: CGPoint(x: 120, y: -24), strip: strip) == [.left])
        #expect(m.state == .outside)
        #expect(m.move(to: CGPoint(x: 120, y: -12), strip: strip) == [.moved]) // not yet: the border must not flicker
        #expect(m.move(to: CGPoint(x: 120, y: -4), strip: strip) == [.returned])
        #expect(m.state == .reordering)
        #expect(m.release() == .dropped)
    }

    @Test func leavesUpwardsToo() {
        let m = pressed()
        #expect(m.move(to: CGPoint(x: 100, y: 60), strip: strip) == [.lifted, .left])
    }

    @Test func aFastPullLiftsAndLeavesInOneEvent() {
        let m = pressed()
        #expect(m.move(to: CGPoint(x: 140, y: -200), strip: strip) == [.lifted, .left])
        #expect(m.release() == .droppedOutside)
        #expect(m.state == .resolving)
        #expect(m.resolve())
        #expect(!m.resolve())
        #expect(m.state == .idle)
    }

    @Test func aFlickPastTheLastTabStaysInTheStrip() {
        let m = pressed()
        _ = m.move(to: CGPoint(x: 660, y: 18), strip: strip)
        #expect(m.state == .reordering)
        #expect(m.move(to: CGPoint(x: 680, y: 18), strip: strip) == [.left])
    }

    @Test func aLoneTabCannotLeave() {
        let m = pressed()
        m.m.canLeave = false
        #expect(m.move(to: CGPoint(x: 140, y: -200), strip: strip) == [.lifted])
        #expect(m.move(to: CGPoint(x: 140, y: -300), strip: strip) == [.moved])
        #expect(m.release() == .dropped)
    }

    @Test func escapeEndsEveryState() {
        var m = pressed()
        #expect(m.cancel() == .cancelled(wasOutside: false))
        #expect(m.cancel() == nil)
        m = pressed()
        _ = m.move(to: CGPoint(x: 140, y: -200), strip: strip)
        #expect(m.cancel() == .cancelled(wasOutside: true))
        #expect(m.move(to: CGPoint(x: 300, y: 18), strip: strip) == []) // the button is still down, but the drag is over
        #expect(m.release() == nil)
    }
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@Suite(.language("tr")) struct TabItemTests {
    @Test func accessoriesBecomeIconsAndWords() {
        #expect(TabItem("a").status == .idle)
        #expect(TabItem("a", accessory: .text("%66")).status == .running(0.66))
        #expect(TabItem("a", accessory: .text("%66")).trailing == "%66")
        #expect(TabItem("a", accessory: .text("…")).status == .running(nil))
        #expect(TabItem("a", accessory: .text("…")).trailing == "")
        #expect(TabItem("a", accessory: .progress(0.664)).trailing == "%66")
        #expect(TabItem("a", accessory: .progress(7)).status == .running(1))
        #expect(TabItem("a", accessory: .waiting("bekliyor")).trailing == "bekliyor")
        #expect(TabItem("a", accessory: .unread).isUnread)
        #expect(TabItem("a", accessory: .failed).status == .failed)
        #expect(TabItem.fraction(in: "66%") == 0.66)
        #expect(TabItem.fraction(in: "%12,5") == 0.125)
        #expect(TabItem.fraction(in: "66") == nil)
    }

    @Test func defaultsKeepOldCallersCompiling() {
        let item = TabItem("başlık", accessory: .none)
        #expect(item.id == "" && item.paneCount == 1 && item.detail == nil)
    }

    @MainActor @Test func keysFollowIdentityNotPosition() {
        var n = 0
        let fresh = { n += 1; return "#\(n)" }
        let a = TabStripView.keys(for: [TabItem("x", id: "1"), TabItem("y", id: "2")], reusing: [], fresh: fresh)
        #expect(a == ["1", "2"])
        // Without identity a tab keeps the key of its place.
        let b = TabStripView.keys(for: [TabItem("x"), TabItem("y")], reusing: [], fresh: fresh)
        #expect(TabStripView.keys(for: [TabItem("z"), TabItem("y"), TabItem("w")], reusing: b, fresh: fresh).prefix(2) == b.prefix(2))
        // Two tabs with one id must not share a cell.
        let c = TabStripView.keys(for: [TabItem("x", id: "1"), TabItem("y", id: "1")], reusing: [], fresh: fresh)
        #expect(Set(c).count == 2)
    }

    @MainActor @Test func theListPutsTabsThatNeedTheUserFirst() {
        let tabs = [TabItem("a"), TabItem("b", accessory: .progress(nil)), TabItem("c", accessory: .failed), TabItem("d", accessory: .waiting("bekliyor")), TabItem("e", accessory: .unread)]
        let groups = TabListView.groups(tabs)
        #expect(groups.map(\.title) == ["Seni bekliyor", "Çalışıyor", "Bitti", "Diğer"])
        #expect(groups.map { $0.rows.map(\.index) } == [[3], [1], [2], [0, 4]])
        #expect(TabListView.height(tabs) == CGFloat(16 + 4 * 31 + 5 * 32))
        #expect(TabListView.groups([TabItem("a")]).map(\.title) == ["Diğer"])
    }
}

@Suite(.language("en")) struct TabItemEnglishTests {
    @MainActor @Test func theListSpeaksEnglish() {
        let tabs = [TabItem("a"), TabItem("b", accessory: .waiting("needs approval")), TabItem("c", accessory: .progress(0.4)), TabItem("d", accessory: .done)]
        #expect(TabListView.groups(tabs).map(\.title) == ["Waiting for you", "Running", "Done", "Other"])
        #expect(TabItem("a", accessory: .progress(0.664)).trailing == "66%")
        #expect(PanelPreset.allCases.map(\.label) == ["Top", "Center", "Full"])
    }
}
