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
private let displays = [builtIn, hp] + docked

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
                    let frame = area.frame(PanelSize(width: 100, height: 100, place: place), preset: preset)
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
        #expect(PanelSize(width: 50, height: 50, place: 140).clamped.place == 100)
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

    // MARK: pulling

    /// One pull from the sheet as `size` puts it: the pointer goes `by` from the edge, in one step or more.
    private func pull(_ edge: ResizeEdge, _ size: PanelSize, _ preset: PanelPreset = .ust, in area: PanelArea, by steps: CGVector..., bothSides: Bool = false) -> (start: CGRect, pull: PanelPull) {
        let start = area.frame(size, preset: preset)
        let from = CGPoint(x: edge == .bottom ? start.midX : edge.isLeft ? start.minX + 4 : start.maxX - 4, y: edge.movesHeight ? start.minY + 5 : start.midY)
        var pull = PanelPull(edge, at: from, sheet: start, before: size, preset: preset, in: area)
        for step in steps { pull.follow(CGPoint(x: from.x + step.dx, y: from.y + step.dy), bothSides: bothSides, in: area) }
        return (start, pull)
    }

    /// Only the pulled side moves, and what is stored brings the same frame back.
    @Test(arguments: displays) func oneSideMovesTheOtherStays(area: PanelArea) {
        for place in [0.0, 20, 50, 100] {
            let size = PanelSize(width: 60, height: 60, place: place)
            for edge in [ResizeEdge.left, .right, .bottomLeft, .bottomRight] {
                let inwards: CGFloat = edge.isLeft ? 120 : -120
                let (start, pull) = pull(edge, size, in: area, by: CGVector(dx: inwards, dy: 0))
                let drawn = pull.drawn(in: area), stored = area.frame(pull.stored(in: area), preset: .ust)
                #expect(edge.isLeft ? drawn.maxX == start.maxX : drawn.minX == start.minX, "\(edge) \(place)")
                #expect(abs(drawn.width - (start.width - 120)) < 0.01)
                #expect(abs(stored.minX - drawn.minX) <= 1 && abs(stored.maxX - drawn.maxX) <= 1 && stored.maxY == start.maxY)
            }
        }
    }

    /// With ⌥ both sides move around the sheet's own middle.
    @Test(arguments: displays) func withOptionBothSidesMove(area: PanelArea) {
        for place in [50.0, 30] {
            let size = PanelSize(width: 60, height: 60, place: place)
            let (start, left) = pull(.left, size, in: area, by: CGVector(dx: 50, dy: 0), bothSides: true)
            let right = pull(.right, size, in: area, by: CGVector(dx: -50, dy: 0), bothSides: true).pull
            #expect(left.drawn(in: area) == right.drawn(in: area))
            #expect(abs(left.drawn(in: area).width - (start.width - 100)) < 0.01 && left.drawn(in: area).midX == start.midX)
            #expect(place != 50 || left.stored(in: area).place == 50)
            // Pressed on the way: the other side comes along from there on, and goes back when it is let go.
            var late = pull(.right, size, in: area, by: CGVector(dx: -50, dy: 0)).pull
            #expect(late.drawn(in: area).minX == start.minX)
            let pointer = CGPoint(x: start.maxX - 4 - 50, y: start.midY)
            late.follow(pointer, bothSides: true, in: area)
            #expect(late.drawn(in: area) == right.drawn(in: area))
            late.follow(pointer, bothSides: false, in: area)
            #expect(late.drawn(in: area).minX == start.minX)
        }
    }

    /// From one side to the other: a panel at the left stays there at any width, and on another display.
    @Test func aPanelAtASideStaysThere() {
        // The right side of a full one half way in: it stands at the left.
        let left = pull(.right, PanelSize(width: 100, height: 60), in: builtIn, by: CGVector(dx: -900, dy: 0)).pull.stored(in: builtIn)
        #expect(left.place == 0)
        let right = pull(.left, PanelSize(width: 100, height: 60), in: builtIn, by: CGVector(dx: 900, dy: 0)).pull.stored(in: builtIn)
        #expect(right.place == 100)
        for area in displays {
            for width in [30.0, 47, 80] {
                #expect(area.frame(PanelSize(width: width, height: 60, place: left.place), preset: .ust).minX == area.usable.minX)
                #expect(abs(area.frame(PanelSize(width: width, height: 60, place: right.place), preset: .ust).maxX - area.usable.maxX) <= 0.5)
            }
        }
        // As wide as the display it stands nowhere, and remembers where it stood. The display's side is no middle that catches.
        let toTheSide = builtIn.usable.maxX - builtIn.frame(PanelSize(width: 50, height: 60, place: 0), preset: .ust).maxX
        #expect(!pull(.right, PanelSize(width: 50, height: 60, place: 0), in: builtIn, by: CGVector(dx: toTheSide + 4, dy: 0)).pull.isCaught)
        #expect(pull(.right, PanelSize(width: 50, height: 60, place: 0), in: builtIn, by: CGVector(dx: 2000, dy: 0)).pull.stored(in: builtIn) == PanelSize(width: 100, height: 60, place: 0))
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

    /// The middle of the display catches the pulled edge. A centred panel leaves it without a jerk.
    @Test func theMiddleCatches() {
        let size = PanelSize(width: 40, height: 60, place: 20), start = builtIn.frame(size, preset: .ust)
        let toCentre = 2 * (builtIn.usable.midX - start.minX) - start.width
        for off: CGFloat in [-9, 0, 9] {
            let caught = pull(.right, size, in: builtIn, by: CGVector(dx: toCentre + off, dy: 0)).pull
            #expect(caught.isCaught && caught.stored(in: builtIn).place == 50 && caught.drawn(in: builtIn).midX == builtIn.usable.midX)
        }
        #expect(!pull(.right, size, in: builtIn, by: CGVector(dx: toCentre + 12, dy: 0)).pull.isCaught)
        let centred = PanelSize(width: 40, height: 60), width = builtIn.frame(centred, preset: .ust).width
        let leaving = pull(.right, centred, in: builtIn, by: CGVector(dx: 6, dy: 0)).pull
        #expect(!leaving.isCaught && leaving.drawn(in: builtIn).width == width + 6)
        #expect(pull(.right, centred, in: builtIn, by: CGVector(dx: 60, dy: 0), CGVector(dx: 6, dy: 0)).pull.isCaught) // and back
    }

    /// The pulled edge stays under the pointer: a press that does not move changes nothing.
    @Test(arguments: PanelPreset.allCases) func noJumpAtTheStart(preset: PanelPreset) {
        for area in displays {
            for edge in ResizeEdge.allCases {
                let (start, held) = pull(edge, preset.defaultSize, preset, in: area, by: CGVector(dx: 1, dy: 1))
                #expect(!held.moved && held.asked == start.size)
                let out: CGFloat = edge.isLeft ? 4 : -4
                let moving = pull(edge, preset.defaultSize, preset, in: area, by: CGVector(dx: out, dy: 4)).pull
                #expect(moving.moved && abs(moving.asked.width - start.width) <= 4.01 && abs(moving.asked.height - start.height) <= 8.01, "\(edge) \(preset)")
            }
        }
    }

    @Test func ortaGrowsAroundItsMiddle() {
        let (start, pull) = pull(.bottom, PanelSize(width: 60, height: 50, place: 10), .orta, in: builtIn, by: CGVector(dx: 0, dy: -40))
        #expect(abs(pull.asked.height - (start.height + 80)) <= 1.01) // 40 below and 40 above
        let frame = builtIn.frame(pull.stored(in: builtIn), preset: .orta)
        #expect(abs(frame.midY - builtIn.usable.midY) <= 0.5)
        #expect(frame.minX == start.minX && frame.width == start.width)
    }

    /// Pulling the bottom of Tam makes it an Üst of the same width at the same place.
    @Test func tamBecomesUstWhereItStands() {
        let (start, pull) = pull(.bottom, PanelSize(width: 50, height: 100, place: 100), .tam, in: builtIn, by: CGVector(dx: 0, dy: 300))
        #expect(pull.preset == .ust)
        let frame = builtIn.frame(pull.stored(in: builtIn), preset: .ust)
        #expect(frame.minX == start.minX && frame.width == start.width && frame.maxY == start.maxY && frame.height < start.height)
    }

    /// Past the display's side the sheet gives a little; at the other end it keeps its smallest width.
    @Test func aHeldSideLeavesTheRoomBesideIt() {
        let size = PanelSize(width: 50, height: 60, place: 30), usable = builtIn.usable
        let (start, out) = pull(.right, size, in: builtIn, by: CGVector(dx: 3000, dy: 0))
        let drawn = out.drawn(in: builtIn), stored = builtIn.frame(out.stored(in: builtIn), preset: .ust)
        #expect(drawn.minX == start.minX && drawn.maxX > usable.maxX && drawn.maxX < usable.maxX + 10)
        #expect(stored.maxX == usable.maxX && abs(stored.minX - start.minX) <= 1)
        let small = pull(.left, size, in: builtIn, by: CGVector(dx: 3000, dy: 0)).pull
        #expect(builtIn.frame(small.stored(in: builtIn), preset: .ust).width == builtIn.fitted(.zero).width)
        #expect(small.drawn(in: builtIn).maxX == start.maxX)
    }

    @Test func pastALimitTheSheetGivesButTheSizeDoesNot() {
        let inside = builtIn.fitted(CGSize(width: 900, height: 500))
        #expect(builtIn.drawn(inside, edge: .bottomRight) == inside)
        let drawn = builtIn.drawn(CGSize(width: 4000, height: 4000), edge: .bottomRight)
        #expect(drawn.width > builtIn.usable.width && drawn.width < builtIn.usable.width + 10)
        #expect(drawn.height > builtIn.usable.height && drawn.height < builtIn.usable.height + 10)
        #expect(builtIn.fitted(CGSize(width: 4000, height: 4000)) == builtIn.usable.size)
        let small = builtIn.drawn(CGSize(width: -300, height: -300), edge: .bottomLeft)
        #expect(small.width > builtIn.minimumSize.width - 10 && small.width < builtIn.minimumSize.width)
        // Crossing the middle with the pointer does not turn the sheet inside out.
        #expect(builtIn.fitted(CGSize(width: -300, height: -300)) == builtIn.minimumSize)
    }

    // MARK: zones

    @Test func zonesLieInTheMargins() {
        let sheet = CGRect(x: 12, y: 368, width: 1704, height: 704)
        let text = CGRect(x: sheet.minX + PanelMetrics.sidePad, y: sheet.minY + PanelMetrics.gridBottom,
                          width: sheet.width - 2 * PanelMetrics.sidePad, height: sheet.height - PanelArea.fixedHeight)
        for x in stride(from: text.minX, through: text.maxX, by: 9) {
            for y in stride(from: text.minY + 0.5, through: text.maxY, by: 9) {
                #expect(PanelArea.edge(at: CGPoint(x: x, y: y), sheet: sheet) == nil)
            }
        }
        #expect(PanelArea.edge(at: CGPoint(x: sheet.midX, y: sheet.minY + 3), sheet: sheet) == .bottom)
        #expect(PanelArea.edge(at: CGPoint(x: sheet.minX + 3, y: sheet.midY), sheet: sheet) == .left)
        #expect(PanelArea.edge(at: CGPoint(x: sheet.maxX - 3, y: sheet.midY), sheet: sheet) == .right)
        #expect(PanelArea.edge(at: CGPoint(x: sheet.minX + 20, y: sheet.minY + 3), sheet: sheet) == .bottomLeft)
        #expect(PanelArea.edge(at: CGPoint(x: sheet.maxX - 3, y: sheet.minY + 20), sheet: sheet) == .bottomRight)
        // The tab capsule and the tools keep their clicks.
        #expect(PanelArea.edge(at: CGPoint(x: sheet.minX + 3, y: sheet.maxY - 20), sheet: sheet) == nil)
        #expect(PanelArea.edge(at: CGPoint(x: sheet.midX, y: sheet.minY - 2), sheet: sheet) == nil)
    }

    // MARK: the way of the grip

    @Test func trackIsOneSmoothLine() {
        for radius: CGFloat in [14, 26, 34] {
            let track = RimTrack(size: CGSize(width: 900, height: 500), radius: radius, inset: 5.5)
            var last = track.point(at: 0)
            for s in stride(from: 1.0, through: track.length, by: 1) {
                let p = track.point(at: s)
                #expect(hypot(p.x - last.x, p.y - last.y) < 1.01)
                last = p
                #expect(abs(track.distance(nearest: p) - s) < 0.6)
            }
            let middle = track.point(at: track.bottomCentre)
            #expect(abs(middle.x - 450) < 0.01 && middle.y == 5.5)
        }
    }

    /// The drawn piece lies on the track, whichever corner it bends around.
    @Test func gripFollowsTheTrack() {
        let track = RimTrack(size: CGSize(width: 900, height: 500), radius: 26, inset: 6.5)
        for centre in stride(from: 40.0, through: track.length - 40, by: 23) {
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

    @Test(arguments: displays) func pullingASideKeepsTheOther(area: PanelArea) {
        let before = PanelSize(width: 70, height: 50)
        let points = area.points(before)
        let side = area.percent(CGSize(width: points.width - 120, height: points.height), pulledBy: .left, before: before)
        #expect(side.height == 50)
        #expect(side.width < 70)
        let bottom = area.percent(CGSize(width: points.width, height: points.height + 100), pulledBy: .bottom, before: before)
        #expect(bottom.width == 70)
        #expect(bottom.height > 50)
        let corner = area.percent(CGSize(width: points.width + 100, height: points.height + 100), pulledBy: .bottomRight, before: before)
        #expect(corner.width > 70 && corner.height > 50)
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
