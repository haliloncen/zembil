import CoreGraphics
import Foundation
import Testing
@testable import PanelKit

/// The two displays of the owner's desk: built-in with notch at 2x, HP at 1x left of it and lower.
private let builtIn = PanelArea(screen: CGRect(x: 0, y: 0, width: 1728, height: 1117), menuBarHeight: 33, cell: CGSize(width: 8.5, height: 20))
private let hp = PanelArea(screen: CGRect(x: -1920, y: 210, width: 1920, height: 1080), menuBarHeight: 30, cell: CGSize(width: 9, height: 20))
private let displays = [builtIn, hp]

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
    }

    @Test func gridOfTheDesign() {
        let ust = builtIn.grid(builtIn.points(PanelPreset.ust.defaultSize))
        #expect(ust.rows == 32)
        #expect(ust.columns == 196) // 1668 pt of 8.5 pt cells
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

    @Test func samePercentOnBothDisplays() {
        for percent in stride(from: 28.0, through: 100, by: 3.7) {
            let size = PanelSize(width: percent, height: percent)
            for area in displays {
                let s = area.points(size)
                #expect(abs(s.width - area.usable.width * percent / 100) <= 1 || s.width == area.minimumSize.width)
                #expect(abs(s.height - area.usable.height * percent / 100) <= area.cell.height || s.height == area.minimumSize.height)
            }
        }
    }

    @Test func percentIsClamped() {
        #expect(PanelSize(width: 3, height: 400).clamped == PanelSize(width: 28, height: 100))
        #expect(PanelSize(width: .nan, height: -.infinity).clamped == PanelSize(width: 100, height: 100))
    }

    // MARK: snapping

    @Test(arguments: displays) func heightsHoldWholeRows(area: PanelArea) {
        for height in stride(from: 100.0, through: 1400, by: 3.3) {
            let fitted = area.fitted(CGSize(width: 900, height: height))
            #expect(isWholeRows(fitted.height, area) || (fitted.height == area.usable.height && height >= area.usable.height - area.cell.height))
            #expect(fitted.height <= area.usable.height)
            #expect(fitted.height >= area.minimumSize.height)
        }
    }

    @Test func widthsAreEven() {
        for width in stride(from: 500.0, through: 1704, by: 0.7) {
            let w = builtIn.fitted(CGSize(width: width, height: 500)).width
            #expect(w.truncatingRemainder(dividingBy: 2) == 0)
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

    @Test func rubberGivesALittleAndNeverMore() {
        let range: ClosedRange<CGFloat> = 300 ... 1000
        #expect(PanelArea.rubber(500, range) == 500)
        var last: CGFloat = 1000
        for over in stride(from: 1.0, through: 5000, by: 50) {
            let v = PanelArea.rubber(1000 + over, range)
            #expect(v >= last && v < 1010)
            last = v
        }
        #expect(PanelArea.rubber(-4000, range) > 290)
    }

    // MARK: pulling

    @Test(arguments: displays) func bothSidesMirror(area: PanelArea) {
        let start = area.frame(PanelSize(width: 70, height: 60), preset: .ust)
        let leftEdge = CGPoint(x: start.minX + 4, y: start.midY), rightEdge = CGPoint(x: start.maxX - 4, y: start.midY)
        let left = area.pulled(.left, to: CGPoint(x: leftEdge.x - 50, y: 0), grab: area.grabOffset(.left, pointer: leftEdge, sheet: start), from: start.size, preset: .ust)
        let right = area.pulled(.right, to: CGPoint(x: rightEdge.x + 50, y: 0), grab: area.grabOffset(.right, pointer: rightEdge, sheet: start), from: start.size, preset: .ust)
        #expect(abs(left.width - (start.width + 100)) < 1.01)
        #expect(abs(left.width - right.width) < 1.01)
        #expect(left.height == start.height)
        let frame = area.frame(area.fitted(left), preset: .ust)
        #expect(abs(frame.midX - area.usable.midX) <= 0.5)
        #expect(frame.maxY == start.maxY) // hangs from the same line
    }

    /// The pulled edge stays under the pointer: pulling by nothing changes nothing.
    @Test(arguments: PanelPreset.allCases) func noJumpAtTheStart(preset: PanelPreset) {
        for area in displays {
            let start = area.frame(preset.defaultSize, preset: preset)
            for edge in ResizeEdge.allCases {
                let pointer = CGPoint(x: edge == .left || edge == .bottomLeft ? start.minX + 7 : start.maxX - 7, y: start.minY + 6)
                let size = area.pulled(edge, to: pointer, grab: area.grabOffset(edge, pointer: pointer, sheet: start), from: start.size, preset: preset)
                #expect(abs(size.width - start.width) <= 1.01 && abs(size.height - start.height) <= 1.01, "\(edge) \(preset)")
            }
        }
    }

    @Test func ortaGrowsAroundItsMiddle() {
        let start = builtIn.frame(PanelSize(width: 60, height: 50), preset: .orta)
        let p = CGPoint(x: start.midX, y: start.minY + 5)
        let size = builtIn.pulled(.bottom, to: CGPoint(x: p.x, y: p.y - 40), grab: builtIn.grabOffset(.bottom, pointer: p, sheet: start), from: start.size, preset: .orta)
        #expect(abs(size.height - (start.height + 80)) <= 1.01) // 40 below and 40 above
        #expect(abs(builtIn.frame(builtIn.fitted(size), preset: .orta).midY - builtIn.usable.midY) <= 0.5)
    }

    @Test func pastALimitTheSheetGivesButTheSizeDoesNot() {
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

    @Test func sizesAreStoredAsPlainNumbers() throws {
        let size = PanelSize(width: 72, height: 66.4)
        let data = try JSONEncoder().encode(size)
        #expect(try JSONDecoder().decode(PanelSize.self, from: data) == size)
    }
}
