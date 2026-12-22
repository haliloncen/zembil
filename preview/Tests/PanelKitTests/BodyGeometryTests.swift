import CoreGraphics
import Foundation
import Testing
@testable import PanelKit

/// The two displays of the owner's desk: built-in with notch at 2x, HP at 1x left of it and lower.
private let builtIn = PanelArea(screen: CGRect(x: 0, y: 0, width: 1728, height: 1117), menuBarHeight: 33, cell: CGSize(width: 8.5, height: 20))
private let hp = PanelArea(screen: CGRect(x: -1920, y: 210, width: 1920, height: 1080), menuBarHeight: 30, cell: CGSize(width: 9, height: 20))
/// A Dock that is always visible, at each of its three places.
private let docked = [DockRoom(left: 70), DockRoom(right: 71), DockRoom(bottom: 82)].map {
    PanelArea(screen: builtIn.screen, menuBarHeight: 33, dock: $0, cell: builtIn.cell)
}
/// The 14-inch MacBook: an odd height, so a panel in the middle stands half a point beside it.
private let small = PanelArea(screen: CGRect(x: 0, y: 0, width: 1512, height: 982), menuBarHeight: 33, cell: CGSize(width: 8.5, height: 20))
private let displays = [builtIn, hp, small] + docked

private func isWholeRows(_ height: CGFloat, _ area: PanelArea) -> Bool {
    let rows = (height - PanelArea.fixedHeight) / area.cell.height
    return abs(rows - rows.rounded()) < 1e-6
}

struct BodyGeometryTests {
    // MARK: the design's numbers

    @Test func designSizesOnTheBuiltInDisplay() {
        // docs/m0/panel.md: Üst 1704 x 704 at y 45, Orta 1226 x 744, Tam 1704 x 1060.
        let ust = builtIn.frame(PanelPreset.ust.defaultSize, preset: .ust)
        #expect(ust == CGRect(x: 12, y: 1117 - 45 - 704, width: 1704, height: 704))
        let orta = builtIn.frame(PanelPreset.orta.defaultSize, preset: .orta)
        #expect(orta.width == 1226 && orta.height == 744)
        #expect(abs(orta.midX - 864) < 0.51 && abs(orta.midY - builtIn.usable.midY) < 0.51)
        let tam = builtIn.frame(PanelPreset.tam.defaultSize, preset: .tam)
        #expect(tam == CGRect(x: 12, y: 12, width: 1704, height: 1060))
        let grid = builtIn.grid(ust.size)
        #expect(grid.rows == 32 && grid.columns == 196) // 1668 pt of 8.5 pt cells
    }

    // MARK: the Dock

    /// Full begins beside a visible Dock, wherever it stands, and nothing of any position lies under it.
    @Test func thePanelEndsBesideTheDock() {
        #expect(docked[0].frame(PanelPreset.tam.defaultSize, preset: .tam) == CGRect(x: 82, y: 12, width: 1634, height: 1060))
        #expect(docked[1].frame(PanelPreset.ust.defaultSize, preset: .ust).maxX == 1644) // 71 and the margin from the right, and a point for an even width
        #expect(docked[2].frame(PanelPreset.tam.defaultSize, preset: .tam) == CGRect(x: 12, y: 94, width: 1704, height: 978))
        for (area, dock) in zip(docked, [CGRect(x: 0, y: 0, width: 70, height: 1117), CGRect(x: 1657, y: 0, width: 71, height: 1117), CGRect(x: 0, y: 0, width: 1728, height: 82)]) {
            for preset in PanelPreset.allCases {
                for place in [0.0, 50, 100] {
                    let frame = area.frame(PanelSize(width: 100, height: 100, place: place, drop: place), preset: preset)
                    #expect(!frame.intersects(dock) && area.usable.contains(frame), "\(preset) \(place)")
                }
            }
        }
    }

    /// `visibleFrame` leaves out the menu bar too, and a few points where a hidden Dock waits: neither is a Dock.
    @Test func onlyAVisibleDockTakesRoom() {
        let screen = CGRect(x: -103, y: 1117, width: 1920, height: 1080)
        func room(_ left: CGFloat, _ right: CGFloat, _ bottom: CGFloat) -> DockRoom {
            DockRoom(screen: screen, visible: CGRect(x: screen.minX + left, y: screen.minY + bottom, width: screen.width - left - right, height: screen.height - bottom - 30))
        }
        #expect(room(0, 0, 0) == .none)
        #expect(room(4, 0, 0) == .none && room(0, 0, 4) == .none)
        #expect(room(66, 0, 0) == DockRoom(left: 66) && room(0, 66, 0) == DockRoom(right: 66) && room(0, 0, 80) == DockRoom(bottom: 80))
    }

    // MARK: percent and points

    /// A size the user dragged must come back unchanged from its stored percent, on either display.
    @Test(arguments: displays) func percentRoundTrips(area: PanelArea) {
        for width in stride(from: area.minimumSize.width, through: area.usable.width, by: 37) {
            for height in stride(from: area.minimumSize.height, through: area.usable.height, by: 7) {
                let shown = area.fitted(CGSize(width: width, height: height))
                #expect(area.points(area.percent(shown)) == shown)
            }
        }
    }

    @Test func percentIsClamped() {
        #expect(PanelSize(width: 3, height: 400).clamped == PanelSize(width: 28, height: 100))
        #expect(PanelSize(width: .nan, height: -.infinity, place: .nan).clamped == PanelSize(width: 100, height: 100))
        #expect(PanelSize(width: 50, height: 50, place: 140, drop: -3).clamped == PanelSize(width: 50, height: 50, place: 100, drop: 0))
    }

    // MARK: snapping

    @Test(arguments: displays) func heightsHoldWholeRowsAndWidthsAreEven(area: PanelArea) {
        for height in stride(from: 100.0, through: 1400, by: 3.3) {
            let fitted = area.fitted(CGSize(width: 500 + height, height: height))
            #expect(fitted.width.truncatingRemainder(dividingBy: 2) == 0)
            #expect(isWholeRows(fitted.height, area) || (fitted.height == area.usable.height && height >= area.usable.height - area.cell.height))
            #expect(fitted.height <= area.usable.height)
            #expect(fitted.height >= area.minimumSize.height)
        }
    }

    // MARK: limits

    @Test func neverLessThanFortyBySix() {
        // A huge font: 40 columns need more than 28 % of the display.
        for cell in [CGSize(width: 8.5, height: 20), CGSize(width: 21, height: 52), CGSize(width: 15.5, height: 36)] {
            for screen in [builtIn.screen, hp.screen] {
                let area = PanelArea(screen: screen, menuBarHeight: 33, cell: cell)
                let grid = area.grid(area.fitted(.zero))
                #expect(grid.columns >= 40)
                #expect(grid.rows >= 6)
            }
        }
    }

    // MARK: a hand on the panel

    /// One hold on the sheet as `size` puts it: the pointer goes `by` from where it took it, in one step or more.
    private func pull(_ grip: PanelGrip, _ size: PanelSize, _ preset: PanelPreset = .free, in area: PanelArea, by steps: CGVector..., bothSides: Bool = false) -> (start: CGRect, pull: PanelPull) {
        let start = area.frame(size, preset: preset), from = CGPoint(x: start.midX, y: start.midY)
        var pull = PanelPull(grip, at: from, sheet: start, before: size, preset: preset)
        for step in steps { pull.follow(CGPoint(x: from.x + step.dx, y: from.y + step.dy), bothSides: bothSides, in: area) }
        return (start, pull)
    }

    private func isNear(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) <= 1 && abs(a.maxX - b.maxX) <= 1 && abs(a.minY - b.minY) <= 1 && abs(a.maxY - b.maxY) <= 1
    }

    /// Only what is pulled moves, wherever the panel stands; it is free then, and what is stored brings the same frame back.
    @Test(arguments: displays) func onlyThePulledSideMoves(area: PanelArea) {
        for (place, drop) in [(0.0, 0.0), (20, 70), (50, 50), (100, 100)] {
            for edge in ResizeEdge.allCases {
                // Inwards, by whole rows.
                let step = CGVector(dx: edge.isLeft ? 120 : -120, dy: edge.isTop ? -3 * area.cell.height : 3 * area.cell.height)
                let (start, pull) = pull(.edge(edge), PanelSize(width: 60, height: 60, place: place, drop: drop), in: area, by: step)
                let drawn = pull.drawn(in: area), result = pull.result(in: area)
                #expect(result.preset == .free && isNear(area.frame(result.size, preset: .free), drawn), "\(edge) \(place)")
                #expect(edge.movesWidth ? (edge.isLeft ? drawn.maxX == start.maxX : drawn.minX == start.minX) : (drawn.minX, drawn.width) == (start.minX, start.width), "\(edge) \(place)")
                #expect(edge.movesHeight ? (edge.isTop ? drawn.minY == start.minY : drawn.maxY == start.maxY) : (drawn.minY, drawn.height) == (start.minY, start.height), "\(edge) \(place)")
                #expect(abs(drawn.width - (start.width - (edge.movesWidth ? 120 : 0))) < 0.01)
                #expect(abs(drawn.height - (start.height - (edge.movesHeight ? 3 * area.cell.height : 0))) < 0.01)
            }
        }
    }

    /// The panel goes with the pointer in every direction, as it is, and stays inside the display.
    @Test(arguments: displays) func theWholePanelIsCarried(area: PanelArea) {
        let size = PanelSize(width: 40, height: 40, place: 20, drop: 20), usable = area.usable
        let (start, carried) = pull(.body, size, in: area, by: CGVector(dx: 130, dy: -90))
        #expect(carried.drawn(in: area) == start.offsetBy(dx: 130, dy: -90))
        let result = carried.result(in: area)
        #expect(result.preset == .free && result.size.width == 40 && result.size.height == 40)
        #expect(isNear(area.frame(result.size, preset: .free), carried.drawn(in: area)))
        // Into each corner and beyond: it gives a little, and let go it stands exactly at the sides.
        for (x, y) in [(-1.0, 1.0), (1, 1), (-1, -1), (1, -1)] {
            let out = pull(.body, size, in: area, by: CGVector(dx: x * 5000, dy: y * 5000)).pull
            #expect(!usable.contains(out.drawn(in: area)) && usable.insetBy(dx: -10, dy: -10).contains(out.drawn(in: area)))
            let stored = out.result(in: area).size
            #expect(stored.place == (x < 0 ? 0 : 100) && stored.drop == (y > 0 ? 0 : 100))
            #expect(usable.contains(area.frame(stored)))
        }
    }

    /// Taken in Üst, Orta or Tam it is free as soon as it is somewhere else. Back where it was, or let go so near to it that
    /// nobody meant to move it, it is what it was.
    @Test func anArrangementIsLeftByMovingAwayFromIt() {
        for preset in PanelPreset.arrangements {
            let size = preset.defaultSize
            #expect(pull(.edge(.bottom), size, preset, in: builtIn, by: CGVector(dx: 0, dy: 200)).pull.result(in: builtIn).preset == .free)
            #expect(pull(.edge(.left), size, preset, in: builtIn, by: CGVector(dx: 80, dy: 0), CGVector(dx: 0, dy: 0)).pull.result(in: builtIn).preset == preset)
        }
        #expect(pull(.body, PanelPreset.orta.defaultSize, .orta, in: builtIn, by: CGVector(dx: 60, dy: 0)).pull.result(in: builtIn).preset == .free)
        // Üst as wide as the display has room only downwards, Tam none.
        let ust = pull(.body, PanelPreset.ust.defaultSize, .ust, in: builtIn, by: CGVector(dx: 300, dy: -100)).pull.result(in: builtIn)
        #expect(ust.preset == .free && ust.size.width == 100 && ust.size.place == 50 && ust.size.drop > 0)
        #expect(pull(.body, PanelPreset.tam.defaultSize, .tam, in: builtIn, by: CGVector(dx: 300, dy: -300)).pull.result(in: builtIn).preset == .tam)
    }

    /// Nobody means to move the panel by a press that slips: it stays the arrangement it is, on every display, also one that
    /// almost fills the display and has both sides and the middle within reach.
    @Test(arguments: displays) func aPressThatSlipsLeavesTheArrangement(area: PanelArea) {
        for preset in PanelPreset.arrangements {
            for size in [preset.defaultSize, PanelSize(width: 99, height: 99), PanelSize(width: 98, height: 98)] {
                for (dx, dy) in [(3.0, 0.0), (0, 3), (-3, -3), (4, -4)] {
                    for grip in ResizeEdge.allCases.map(PanelGrip.edge) + [.body] {
                        let (start, slip) = pull(grip, size, preset, in: area, by: CGVector(dx: dx, dy: dy))
                        #expect(slip.result(in: area).preset == preset && slip.settled(in: area) == start, "\(grip) \(preset) \(size.width) \(dx) \(dy)")
                    }
                }
                let nudged = pull(.body, size, preset, in: area, by: CGVector(dx: 7, dy: -8)).pull.result(in: area)
                #expect(nudged.preset == preset && nudged.size == preset.placed(size))
            }
        }
    }

    /// A free panel that almost fills the display stays at the side it stands at; the nearest place catches, not the first.
    @Test func aWidePanelStaysAtItsSide() {
        for (place, room) in [(100.0, 98.8), (0, 98.8), (50, 98), (100, 99.4), (0, 99.4)] {
            let size = PanelSize(width: room, height: 50, place: place, drop: 0)
            #expect(pull(.body, size, in: builtIn, by: CGVector(dx: 0, dy: -200)).pull.result(in: builtIn).size.place == place, "\(place) \(room)")
        }
    }

    /// No tick where the panel cannot be: the middle is out of reach for a panel that would be too narrow there.
    @Test func whatHasNoRoomDoesNotCatch() {
        let size = PanelSize(width: 35, height: 40, place: 62), start = builtIn.frame(size), least = builtIn.fitted(.zero).width
        let centred = 2 * (builtIn.usable.midX - start.minX)
        #expect(centred < least)
        #expect(pull(.edge(.right), size, in: builtIn, by: CGVector(dx: -40, dy: 0), CGVector(dx: centred - start.width, dy: 0)).pull.caught == 0)
        // Half the display from here would end beyond its side.
        for (place, caught) in [(62.0, 1), (90, 0)] {
            let size = PanelSize(width: 35, height: 40, place: place), start = builtIn.frame(size)
            var half = PanelPull(.edge(.right), at: .zero, sheet: start, before: size, preset: .free, stops: [0.5])
            half.follow(CGPoint(x: builtIn.usable.width / 2 - start.width, y: 0), bothSides: false, in: builtIn)
            #expect(half.caught == caught)
        }
    }

    /// Wherever an old file or a wrong hand puts them, the three stand where they stand.
    @Test func anArrangementHasNoPlaceOfItsOwn() {
        let stray = PanelSize(width: 50, height: 50, place: 0, drop: 100), usable = builtIn.usable
        #expect(builtIn.frame(stray, preset: .ust).midX == usable.midX && builtIn.frame(stray, preset: .ust).maxY == usable.maxY)
        #expect(builtIn.frame(stray, preset: .orta).midX == usable.midX && abs(builtIn.frame(stray, preset: .orta).midY - usable.midY) <= 0.5)
        #expect(builtIn.frame(stray, preset: .free).origin == usable.origin)
    }

    /// With ⌥ both sides move around the sheet's own middle, from side to side and up and down.
    @Test(arguments: displays) func withOptionBothSidesMove(area: PanelArea) {
        let size = PanelSize(width: 60, height: 60, place: 30, drop: 40), rows = 2 * area.cell.height
        let (start, left) = pull(.edge(.topLeft), size, in: area, by: CGVector(dx: 50, dy: -rows), bothSides: true)
        let right = pull(.edge(.bottomRight), size, in: area, by: CGVector(dx: -50, dy: rows), bothSides: true).pull
        #expect(left.drawn(in: area) == right.drawn(in: area))
        #expect(isNear(left.drawn(in: area), start.insetBy(dx: 50, dy: rows)))
        // A panel in the middle can be pulled open to the whole display.
        #expect(pull(.edge(.topRight), PanelPreset.orta.defaultSize, .orta, in: area, by: CGVector(dx: 2000, dy: 2000), bothSides: true).pull.result(in: area).size == PanelSize(width: 100, height: 100, drop: 50))
        // Pressed on the way: the other side comes along from there on, and goes back when it is let go.
        var late = pull(.edge(.right), size, in: area, by: CGVector(dx: -50, dy: 0)).pull
        let pointer = CGPoint(x: start.midX - 50, y: start.midY)
        late.follow(pointer, bothSides: true, in: area)
        #expect(late.drawn(in: area).width == start.width - 100 && late.drawn(in: area).midX == start.midX)
        late.follow(pointer, bothSides: false, in: area)
        #expect(late.drawn(in: area).minX == start.minX)
    }

    /// A panel at a side stays there at any size and on another display. As wide as the display it stands nowhere, and
    /// remembers where it stood; the display's side is no middle that catches.
    @Test func aPanelAtASideStaysThere() {
        for area in displays {
            for width in [30.0, 47, 80] {
                let low = area.frame(PanelSize(width: width, height: width, place: 100, drop: 100)), high = area.frame(PanelSize(width: width, height: width, place: 0, drop: 0))
                #expect(abs(low.maxX - area.usable.maxX) <= 0.5 && abs(low.minY - area.usable.minY) <= 0.5)
                #expect(high.minX == area.usable.minX && high.maxY == area.usable.maxY)
            }
        }
        let left = PanelSize(width: 50, height: 60, place: 0, drop: 100)
        let wide = pull(.edge(.right), left, in: builtIn, by: CGVector(dx: 2000, dy: 0)).pull
        #expect(wide.caught == 0 && wide.result(in: builtIn).size == PanelSize(width: 100, height: 60, place: 0, drop: 100))
        #expect(pull(.edge(.top), left, in: builtIn, by: CGVector(dx: 0, dy: 2000)).pull.result(in: builtIn).size == PanelSize(width: 50, height: 100, place: 0, drop: 100))
    }

    /// The middle of the display catches a pulled side and a carried panel. What begins there leaves without a jerk.
    @Test func theMiddleCatches() {
        let size = PanelSize(width: 40, height: 40, place: 20, drop: 20), start = builtIn.frame(size), usable = builtIn.usable
        let toCentre = 2 * (usable.midX - start.minX) - start.width
        for off: CGFloat in [-9, 0, 9] {
            let side = pull(.edge(.right), size, in: builtIn, by: CGVector(dx: toCentre + off, dy: 0)).pull
            #expect(side.caught == 1 && side.result(in: builtIn).size.place == 50 && side.drawn(in: builtIn).midX == usable.midX)
            let body = pull(.body, size, in: builtIn, by: CGVector(dx: usable.midX - start.midX + off, dy: usable.midY - start.midY - off)).pull
            #expect(body.caught == 2 && body.drawn(in: builtIn).midX == usable.midX && body.drawn(in: builtIn).midY == usable.midY)
            #expect(body.result(in: builtIn).size == PanelSize(width: 40, height: 40, place: 50, drop: 50))
        }
        #expect(pull(.edge(.right), size, in: builtIn, by: CGVector(dx: toCentre + 12, dy: 0)).pull.caught == 0)
        let centred = PanelSize(width: 40, height: 60), width = builtIn.frame(centred).width
        let leaving = pull(.edge(.right), centred, in: builtIn, by: CGVector(dx: 6, dy: 0)).pull
        #expect(leaving.caught == 0 && leaving.drawn(in: builtIn).width == width + 6)
        #expect(pull(.edge(.right), centred, in: builtIn, by: CGVector(dx: 60, dy: 0), CGVector(dx: 6, dy: 0)).pull.caught == 1) // and back
        #expect(pull(.body, centred, in: builtIn, by: CGVector(dx: 6, dy: 0)).pull.drawn(in: builtIn).midX == usable.midX + 6)
    }

    /// A press that does not move changes nothing; the first points of a movement are no jump.
    @Test(arguments: PanelPreset.allCases) func noJumpAtTheStart(preset: PanelPreset) {
        for area in displays {
            for grip in ResizeEdge.allCases.map(PanelGrip.edge) + [.body] {
                let (start, held) = pull(grip, preset.defaultSize, preset, in: area, by: CGVector(dx: 1, dy: 1))
                #expect(!held.moved && held.drawn(in: area) == start && held.result(in: area).preset == preset, "\(grip)")
                let drawn = pull(grip, preset.defaultSize, preset, in: area, by: CGVector(dx: 4, dy: 4)).pull.drawn(in: area)
                #expect(abs(drawn.midX - start.midX) <= 4.01 && abs(drawn.width - start.width) <= 4.01, "\(grip) \(preset)")
                #expect(abs(drawn.midY - start.midY) <= 10 && abs(drawn.height - start.height) <= 20, "\(grip) \(preset)") // up to a row
            }
        }
    }

    /// Past a limit the sheet gives a little; what is stored does not. Crossing the other side with the pointer does not turn
    /// it inside out.
    @Test func pastALimitTheSheetGivesButTheSizeDoesNot() {
        let size = PanelSize(width: 50, height: 60, place: 30, drop: 50), usable = builtIn.usable, least = builtIn.fitted(.zero)
        for edge in [ResizeEdge.topLeft, .topRight, .bottomLeft, .bottomRight] {
            let out: (x: CGFloat, y: CGFloat) = (edge.isLeft ? -3000 : 3000, edge.isTop ? 3000 : -3000)
            let (start, far) = pull(.edge(edge), size, in: builtIn, by: CGVector(dx: out.x, dy: out.y))
            let drawn = far.drawn(in: builtIn), stored = builtIn.frame(far.result(in: builtIn).size)
            #expect(!usable.contains(drawn) && usable.insetBy(dx: -10, dy: -10).contains(drawn) && usable.contains(stored))
            #expect(edge.isLeft ? stored.minX == usable.minX : stored.maxX == usable.maxX)
            // As many whole rows as there is room for.
            #expect(abs((edge.isTop ? usable.maxY - stored.maxY : stored.minY - usable.minY)) <= builtIn.cell.height && isWholeRows(stored.height, builtIn))
            let (_, small) = pull(.edge(edge), size, in: builtIn, by: CGVector(dx: -out.x, dy: -out.y))
            let tiny = small.drawn(in: builtIn)
            #expect(small.settled(in: builtIn).size == least && tiny.width < least.width && tiny.width > least.width - 10 && tiny.height < least.height && tiny.height > least.height - 10)
            #expect(edge.isLeft ? tiny.maxX == start.maxX : tiny.minX == start.minX)
            #expect(edge.isTop ? tiny.minY == start.minY : tiny.maxY == start.maxY)
        }
    }

    /// What was not pulled keeps its percent: rounded to this display's rows it would lose a row on another one.
    @Test(arguments: displays) func whatIsNotPulledKeepsItsPercent(area: PanelArea) {
        let before = PanelSize(width: 70.3, height: 50.7, place: 31, drop: 12)
        let side = pull(.edge(.left), before, in: area, by: CGVector(dx: 120, dy: 0)).pull.result(in: area).size
        #expect(side.height == before.height && side.drop == before.drop && side.width < before.width)
        let bottom = pull(.edge(.bottom), before, in: area, by: CGVector(dx: 0, dy: -100)).pull.result(in: area).size
        #expect(bottom.width == before.width && bottom.place == before.place && bottom.height > before.height)
        let moved = pull(.body, before, in: area, by: CGVector(dx: 70, dy: -70)).pull.result(in: area).size
        #expect(moved.width == before.width && moved.height == before.height && moved.place > before.place && moved.drop > before.drop)
    }

    /// Over a full-screen app the Dock's window is away, though macOS still counts its room.
    @Test func theDockIsOutOnlyWhereItsWindowIs() {
        func window(_ pid: Int32, _ level: CGWindowLevelKey, _ frame: CGRect) -> [String: Any] {
            [kCGWindowOwnerPID as String: pid, kCGWindowLayer as String: Int(CGWindowLevelForKey(level)), kCGWindowBounds as String: frame.dictionaryRepresentation]
        }
        let main = CGRect(x: 0, y: 0, width: 1728, height: 1117), beside = CGRect(x: 1728, y: 0, width: 1920, height: 1080)
        let desktop = [window(9, .normalWindow, main), window(5, .dockWindow, main)]
        #expect(DockRoom.isOut(on: main, dock: 5, desktop) && !DockRoom.isOut(on: beside, dock: 5, desktop))
        // Another app's window at that level, and the Dock's own at another one, are no Dock.
        #expect(!DockRoom.isOut(on: main, dock: 5, [window(9, .dockWindow, main), window(5, .desktopWindow, main)]))
    }

    // MARK: zones

    @Test func zonesLieInTheMargins() {
        let sheet = CGRect(x: 12, y: 368, width: 1704, height: 704)
        let text = CGRect(x: sheet.minX + PanelMetrics.sidePad, y: sheet.minY + PanelMetrics.gridBottom,
                          width: sheet.width - 2 * PanelMetrics.sidePad, height: sheet.height - PanelArea.fixedHeight)
        for x in stride(from: text.minX, through: text.maxX, by: 9) {
            for y in stride(from: text.minY + 0.5, through: text.maxY, by: 9) {
                #expect(PanelArea.grip(at: CGPoint(x: x, y: y), sheet: sheet) == nil)
            }
        }
        func grip(_ x: CGFloat, _ y: CGFloat) -> PanelGrip? { PanelArea.grip(at: CGPoint(x: x, y: y), sheet: sheet) }
        #expect(grip(sheet.midX, sheet.minY + 3) == .edge(.bottom) && grip(sheet.midX, sheet.maxY - 3) == .edge(.top))
        #expect(grip(sheet.minX + 3, sheet.midY) == .edge(.left) && grip(sheet.maxX - 3, sheet.midY) == .edge(.right))
        #expect(grip(sheet.minX + 20, sheet.minY + 3) == .edge(.bottomLeft) && grip(sheet.maxX - 3, sheet.minY + 20) == .edge(.bottomRight))
        #expect(grip(sheet.minX + 3, sheet.maxY - 20) == .edge(.topLeft) && grip(sheet.maxX - 20, sheet.maxY - 3) == .edge(.topRight))
        // The rest of the top bar carries the panel.
        #expect(grip(sheet.midX, sheet.maxY - 20) == .body && grip(sheet.midX, sheet.maxY - 50) == .body)
        #expect(grip(sheet.midX, sheet.minY - 2) == nil)
    }

    // MARK: the way of the grip

    /// Once around the sheet and on again, without a corner or a jump, also where the round begins and ends.
    @Test func trackIsOneSmoothRound() {
        for radius: CGFloat in [14, 26, 34] {
            let track = RimTrack(size: CGSize(width: 900, height: 500), radius: radius, inset: 4.5), half = track.length / 2
            var last = track.point(at: -half - 20)
            for s in stride(from: -half - 19, through: half + 20, by: 1) {
                let p = track.point(at: s)
                #expect(hypot(p.x - last.x, p.y - last.y) < 1.01)
                last = p
                let back = track.distance(nearest: p)
                #expect(abs(back) <= half + 0.01 && abs(track.nearest(back - s)) < 0.6)
            }
            #expect(track.point(at: 0) == CGPoint(x: 450, y: 4.5))
            let top = track.point(at: half)
            #expect(abs(top.x - 450) < 0.01 && abs(top.y - 495.5) < 0.01)
        }
    }

    /// The drawn piece lies on the track, whichever corner it bends around, and across both ends of the round.
    @Test func gripFollowsTheTrack() {
        let track = RimTrack(size: CGSize(width: 900, height: 500), radius: 26, inset: 4.5), half = track.length / 2
        for centre in stride(from: -half - 30, through: half + 30, by: 23) {
            let path = track.piece(centre: centre, span: 72, origin: .zero)
            for end in [centre - 36, centre + 36] {
                #expect(path.boundingRect.insetBy(dx: -0.1, dy: -0.1).contains(track.point(at: end)))
            }
            #expect(path.boundingRect.width <= 72.2 && path.boundingRect.height <= 72.2)
            #expect(abs((path.currentPoint?.x ?? -1) - track.point(at: centre + 36).x) < 0.1)
            #expect(abs((path.currentPoint?.y ?? -1) - track.point(at: centre + 36).y) < 0.1)
        }
    }

    // MARK: unfolding and the concentric radii

    @Test func unfoldsFromTheNotchToTheFrame() {
        let notch = CGRect(x: 771.5, y: 1085, width: 185, height: 32), frame = builtIn.frame(PanelPreset.ust.defaultSize, preset: .ust)
        #expect(BodyPanelController.unfold(notch, frame, 0, 0) == notch)
        #expect(BodyPanelController.unfold(notch, frame, 1, 1) == frame)
        var last = BodyPanelController.unfold(notch, frame, 0, 0)
        for t: CGFloat in stride(from: 0.02, through: 1, by: 0.02) {
            let r = BodyPanelController.unfold(notch, frame, t, t)
            #expect(r.width >= last.width && r.height >= last.height && r.maxY <= last.maxY)
            last = r
        }
    }

    @Test func innerRadiiShareTheCentre() {
        #expect(PanelMetrics.concentric(26, inset: 8, height: 36) == 18)
        #expect(PanelMetrics.concentric(34, inset: 8, height: 36) == 18) // never past a capsule
        #expect(PanelMetrics.concentric(14, inset: 8, height: 36) == 6)
        #expect(PanelMetrics.concentric(14, inset: 12, height: 36) == 4)
    }

    @Test func aNewTargetKeepsPlaceAndSpeed() {
        var spring = Spring(0, response: 0.34, damping: 0.84)
        spring.animate(to: 100)
        for _ in 0 ..< 10 { spring.step(1 / 120) }
        let (value, velocity) = (spring.value, spring.velocity)
        #expect(value > 1 && value < 100 && velocity > 0)
        spring.animate(to: -50)
        #expect(spring.value == value && spring.velocity == velocity)
        spring.step(1 / 120)
        #expect(abs(spring.value - value) < abs(velocity) / 60) // turns round without a jump
        for _ in 0 ..< 240 { spring.step(1 / 120) }
        #expect(spring.value == -50 && !spring.isLive)
    }
}
