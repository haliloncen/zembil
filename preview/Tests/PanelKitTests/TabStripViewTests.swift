import AppKit
import Testing
@testable import PanelKit

/// The strip and the chrome as a user drives them, in a window that is never shown: every spring arrives at once.
@MainActor @Suite struct TabStripViewTests {
    @MainActor final class Rig {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        var strip: TabStripView { chrome.tabStrip }
        var selected: [Int] = [], closed: [Int] = [], moves: [[Int]] = [], drags: [String] = []

        init(_ count: Int, selected sel: Int = 0) {
            window.isReleasedWhenClosed = false
            window.contentView = chrome
            chrome.onSplit = { _ in }
            chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
            chrome.layoutSubtreeIfNeeded()
            strip.onSelect = { [unowned self] in selected.append($0) }
            strip.onClose = { [unowned self] in closed.append($0) }
            strip.onMove = { [unowned self] in moves.append([$0, $1]) }
            strip.onDragOut = { [unowned self] in drags.append("\($0.tabID) \($0.phase)") }
            strip.update((0..<count).map { TabItem("sekme \($0)", id: "t\($0)") }, selected: sel)
            chrome.layoutSubtreeIfNeeded()
        }

        /// Points from the top left corner, like the demo.
        func send(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat) {
            let e = NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: 520 - y), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                       context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            switch type {
            case .mouseMoved: strip.mouseMoved(with: e)
            case .leftMouseDown: strip.mouseDown(with: e)
            case .leftMouseDragged: strip.mouseDragged(with: e)
            default: strip.mouseUp(with: e)
            }
        }
        var ids: [String] { strip.tabs.map(\.id) }
    }

    @Test func aClickSelectsOnRelease() {
        let r = Rig(4) // 212 pt each, the first starts at 11
        r.send(.leftMouseDown, 300, 26)
        #expect(r.selected.isEmpty)
        r.send(.leftMouseDragged, 302, 27)
        r.send(.leftMouseUp, 302, 27)
        #expect(r.selected == [1])
        #expect(r.moves.isEmpty && r.drags.isEmpty)
    }

    @Test func theCloseMarkClosesAndDoesNotSelectOrDrag() {
        let r = Rig(4)
        let x: CGFloat = 8 + 3 + 2 * 212 - 14
        r.send(.mouseMoved, x, 26)
        r.send(.leftMouseDown, x, 26)
        r.send(.leftMouseDragged, x + 3, 26)
        r.send(.leftMouseUp, x + 3, 26)
        #expect(r.closed == [1])
        #expect(r.selected.isEmpty && r.moves.isEmpty)
    }

    @Test func draggingReordersOnceAndKeepsTheSelection() {
        let r = Rig(4, selected: 1)
        r.send(.leftMouseDown, 100, 26)
        for x in stride(from: CGFloat(110), through: 560, by: 30) { r.send(.leftMouseDragged, x, 26) }
        #expect(r.strip.isDragging)
        #expect(r.moves.isEmpty)
        r.send(.leftMouseUp, 560, 26)
        #expect(r.moves == [[0, 2]])
        #expect(r.ids == ["t1", "t2", "t0", "t3"])
        #expect(r.strip.selected == 0) // t1 is still the selected tab
        #expect(r.selected.isEmpty)
        #expect(!r.strip.isDragging)
    }

    @Test func droppingInPlaceMovesNothing() {
        let r = Rig(4)
        r.send(.leftMouseDown, 100, 26)
        r.send(.leftMouseDragged, 160, 26)
        r.send(.leftMouseDragged, 104, 26)
        r.send(.leftMouseUp, 104, 26)
        #expect(r.moves.isEmpty && r.selected.isEmpty)
    }

    @Test func titlesAndStatesMayChangeUnderTheDrag() {
        let r = Rig(4)
        r.send(.leftMouseDown, 100, 26)
        r.send(.leftMouseDragged, 400, 26)
        var items = r.strip.tabs
        items[0].title = "yeni başlık"
        items[2].accessory = .waiting("bekliyor")
        r.strip.update(items, selected: 0)
        #expect(r.strip.isDragging)
        r.send(.leftMouseUp, 400, 26)
        #expect(r.moves == [[0, 1]])
        #expect(r.strip.tabs[1].title == "yeni başlık")
    }

    @Test func aTabThatEndsUnderThePointerEndsTheDrag() {
        let r = Rig(4)
        r.send(.leftMouseDown, 100, 26)
        r.send(.leftMouseDragged, 200, 200)
        #expect(r.drags == ["t0 began"])
        r.strip.update(Array(r.strip.tabs.dropFirst()), selected: 0)
        #expect(!r.strip.isDragging)
        #expect(r.drags.last == "t0 cancelled")
        r.send(.leftMouseDragged, 300, 200)
        r.send(.leftMouseUp, 300, 200)
        #expect(r.drags == ["t0 began", "t0 cancelled"])
        #expect(r.moves.isEmpty)
    }

    @Test func leavingTheStripClosesTheSlotAndReports() {
        let r = Rig(4)
        r.send(.leftMouseDown, 300, 26)
        r.send(.leftMouseDragged, 320, 30)
        #expect(r.strip.layoutInfo.count == 4)
        r.send(.leftMouseDragged, 400, 200)
        #expect(r.drags == ["t1 began"])
        #expect(r.strip.layoutInfo.count == 3)
        r.send(.leftMouseDragged, 420, 220)
        r.send(.leftMouseDragged, 420, 40) // back on the strip
        #expect(r.drags == ["t1 began", "t1 moved", "t1 cancelled"])
        #expect(r.strip.layoutInfo.count == 4)
        r.send(.leftMouseUp, 420, 40)
        // Grabbed 77 pt into the second tab, dropped with the pointer at 420: the middle of the tab is over slot 2.
        #expect(r.moves == [[1, 2]])
        #expect(r.ids == ["t0", "t2", "t1", "t3"])
        #expect(r.drags.count == 3)
    }

    @Test func aRefusedDropGoesBackToItsPlace() {
        let r = Rig(4)
        r.send(.leftMouseDown, 300, 26)
        r.send(.leftMouseDragged, 400, 300)
        r.send(.leftMouseUp, 400, 300)
        #expect(r.drags.last == "t1 ended")
        #expect(r.strip.isDragging) // waits for the answer
        r.strip.completeDragOut(accepted: false)
        #expect(!r.strip.isDragging)
        #expect(r.ids == ["t0", "t1", "t2", "t3"])
        #expect(r.strip.layoutInfo.count == 4)
        #expect(r.moves.isEmpty)
    }

    @Test func anAcceptedDropLeavesWhetherTheTabsAreUpdatedBeforeOrAfter() {
        for before in [true, false] {
            let r = Rig(4)
            r.strip.onDragOut = { [unowned r] d in
                r.drags.append("\(d.phase)")
                guard d.phase == .ended else { return }
                let rest = r.strip.tabs.filter { $0.id != d.tabID }
                if before { r.strip.update(rest, selected: 0) }
                r.strip.completeDragOut(accepted: true)
                if !before { r.strip.update(rest, selected: 0) }
            }
            r.send(.leftMouseDown, 300, 26)
            r.send(.leftMouseDragged, 400, 300)
            r.send(.leftMouseUp, 400, 300)
            #expect(r.drags == ["began", "ended"])
            #expect(!r.strip.isDragging)
            #expect(r.ids == ["t0", "t2", "t3"])
            #expect(r.strip.layoutInfo.count == 3)
        }
    }

    @Test func cancelPutsTheTabBackFromOutside() {
        let r = Rig(4)
        r.send(.leftMouseDown, 300, 26)
        r.send(.leftMouseDragged, 400, 300)
        r.strip.cancelDrag()
        #expect(r.drags == ["t1 began", "t1 cancelled"])
        r.send(.leftMouseDragged, 500, 300)
        r.send(.leftMouseUp, 500, 300)
        #expect(r.drags.count == 2 && r.moves.isEmpty && r.selected.isEmpty)
        #expect(r.ids == ["t0", "t1", "t2", "t3"])
    }

    @Test func arrowsSelectAndWithOptionMoveTheTab() {
        let r = Rig(3, selected: 1)
        func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) {
            r.strip.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: r.window.windowNumber,
                                                   context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code)!)
        }
        key(124)
        #expect(r.selected == [2])
        key(123, .option)
        #expect(r.moves == [[1, 0]])
        #expect(r.ids == ["t1", "t0", "t2"])
        #expect(r.strip.selected == 0)
        key(123, .option) // already first
        #expect(r.moves.count == 1)
    }

    @Test func theWheelScrollsOnlyWhenTabsAreHidden() {
        for (count, scrolls) in [(4, false), (14, true)] {
            let r = Rig(count)
            let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: -200, wheel3: 0)!
            r.strip.scrollWheel(with: NSEvent(cgEvent: cg)!)
            #expect(((r.strip.debugState["scroll"] as? Double ?? 0) > 0) == scrolls)
        }
    }

    @Test func aPaneOverTheStripFindsItsPlaceAndOpensAGap() {
        let r = Rig(4)
        func index(_ x: CGFloat, _ y: CGFloat) -> Int? { r.strip.insertionIndex(atWindowPoint: CGPoint(x: x, y: 520 - y)) }
        #expect(index(30, 26) == 0)
        #expect(index(8 + 3 + 212 + 20, 26) == 1)
        #expect(index(8 + 3 + 4 * 212 + 20, 26) == 4) // over the + button: at the end
        #expect(index(30, 120) == nil)
        r.strip.showInsertion(at: 1)
        #expect(r.strip.layoutInfo.count == 5)
        #expect(index(8 + 3 + 212 + 20, 26) == 1) // the open gap does not move the answer
        r.strip.showInsertion(at: nil)
        #expect(r.strip.layoutInfo.count == 4)
    }

    @Test func manyTabsScrollAndTheHiddenOnesAreReported() {
        let r = Rig(14)
        #expect(r.strip.layoutInfo.overflows)
        #expect(r.strip.hiddenAttention == nil)
        var items = r.strip.tabs
        items[12].accessory = .failed
        r.strip.update(items, selected: 0)
        #expect(r.strip.hiddenAttention == .failed)
        items[13].accessory = .waiting("bekliyor")
        r.strip.update(items, selected: 0)
        #expect(r.strip.hiddenAttention == .waiting)
        r.strip.update(items, selected: 13) // scrolled into view
        #expect(r.strip.hiddenAttention == nil)
        #expect((r.strip.debugState["scroll"] as? Double ?? 0) > 0)
    }

    @Test func theSurfaceMakesRoomAndGivesItBack() {
        let r = Rig(5)
        let before = r.strip.layoutInfo.capsuleWidth
        var dismissed = 0
        r.chrome.onSurfaceDismissed = { dismissed += 1 }
        let page = NSView()
        r.chrome.presentSurface(page, size: CGSize(width: 372, height: 900), animated: false)
        #expect(r.chrome.isSurfaceOpen)
        #expect(page.frame.size == CGSize(width: 372, height: 504)) // the panel minus 8 pt on both sides
        #expect(r.strip.layoutInfo.capsuleWidth < before)
        r.chrome.presentSurface(page, size: CGSize(width: 372, height: 300), animated: false)
        #expect(page.frame.height == 300)
        r.chrome.dismissSurface(animated: false)
        r.chrome.dismissSurface(animated: false)
        #expect(dismissed == 1)
        #expect(page.superview == nil)
        #expect(r.strip.layoutInfo.capsuleWidth == before)
    }

    @Test func escapeClosesWhatIsOpenUnlessItIsHeld() {
        let r = Rig(5)
        let esc = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                                   characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53)!
        #expect(!r.chrome.handleKey(esc)) // nothing open: the terminal gets it
        r.chrome.setPositionMenu(open: true)
        #expect(r.chrome.handleKey(esc))
        #expect(!r.chrome.isPositionMenuOpen)
        r.chrome.presentSurface(NSView(), size: CGSize(width: 372, height: 300), animated: false)
        r.chrome.mayDismissSurface = { false }
        #expect(!r.chrome.handleKey(esc))
        #expect(r.chrome.isSurfaceOpen)
        r.chrome.mayDismissSurface = nil
        #expect(r.chrome.handleKey(esc))
        #expect(!r.chrome.isSurfaceOpen)
    }

    @Test func themesSwitchWithEverythingOpen() {
        let r = Rig(14)
        r.chrome.setTabList(open: true)
        r.chrome.apply(dark: false)
        #expect(!r.chrome.isDark && r.chrome.isTabListOpen)
        r.chrome.setPositionMenu(open: true)
        #expect(!r.chrome.isTabListOpen)
        r.chrome.apply(dark: true)
        #expect(r.chrome.isPositionMenuOpen)
    }

    @Test func clicksOutsideTheGlassReachTheTerminal() {
        let r = Rig(3)
        #expect(r.chrome.hitTest(CGPoint(x: 500, y: 200)) == nil)
        #expect(r.chrome.hitTest(CGPoint(x: 1000, y: 520 - 26)) == nil) // between + and the tools
        #expect(r.chrome.hitTest(CGPoint(x: 100, y: 520 - 26)) === r.strip)
        #expect(r.chrome.hitTest(CGPoint(x: 1180 - 8 - 20, y: 520 - 26)) is GearButton)
    }
}
