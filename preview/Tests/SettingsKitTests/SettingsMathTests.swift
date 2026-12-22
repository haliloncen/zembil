import AppKit
import Testing
import Foundation
import CoreGraphics
import PanelKit
@testable import SettingsKit

@Suite("Slider maths")
struct SliderScaleTests {
    private let opacity = SliderScale(0.5 ... 1, step: 0.01, magnets: [0.7, 0.8, 0.9], reach: 0.03)
    private let points = SliderScale.stops(11 ... 20, step: 1)

    @Test func theTrackAndTheKeysGiveTheValuesOfTheScale() {
        #expect(opacity.fraction(of: 0.75) == 0.5)
        #expect(abs(opacity.value(at: 0.6) - 0.8) < 1e-12)
        #expect(opacity.value(at: -4) == 0.5)
        #expect(opacity.fraction(of: 7) == 1)
        // Stops are reached from halfway.
        #expect(points.settle(points.fraction(of: 14.4)) == 14)
        #expect(points.settle(points.fraction(of: 14.6)) == 15)
        // The keys have a step of their own and stay in the range.
        let width = SliderScale(28 ... 100, step: 0.1, keyStep: 1)
        #expect(width.stepped(66.4, by: 1) == 67.4)
        #expect(width.stepped(99.5, by: 1) == 100)
        #expect(width.stepped(28, by: -1) == 28)
    }

    @Test func stepsHaveNoBinaryDust() {
        let line = SliderScale(1.1 ... 1.8, step: 0.05)
        #expect(line.settle(line.fraction(of: 1.4)) == 1.4)
        #expect(line.stepped(1.35, by: 1) == 1.4)
        #expect((0 ... 14).map { line.quantised(1.1 + Double($0) * 0.05) }.map { "\($0)".count }.max()! <= 4)
    }

    @Test func magnetsHoldAndLetGo() {
        let at = opacity.fraction(of: 0.8)
        #expect(opacity.settle(at + 0.014) == 0.8)
        #expect(opacity.holding(at + 0.02) == nil)
        #expect(opacity.settle(at + 0.02) == 0.81)
        // The thumb lingers there, and further off it is under the finger.
        #expect(abs(opacity.pulled(at + 0.01) - at) < 0.004)
        #expect(opacity.pulled(at + 0.05) == at + 0.05)
    }

    @Test func theThumbNeverJumps() {
        for scale in [opacity, points, SliderScale(0 ... 60, step: 1, magnets: [0, 10, 30, 60])] {
            let places = (0 ... 4000).map { scale.pulled(Double($0) / 4000) }
            // Never backwards, and never a leap.
            let steps = zip(places, places.dropFirst()).map { $1 - $0 }
            #expect(steps.allSatisfy { $0 >= -1e-9 && $0 < 0.0015 }, "\(steps.min() ?? 0) … \(steps.max() ?? 0)")
            #expect(places.first == 0 && places.last == 1)
        }
    }

    @Test func theRubberBandGivesLessAndLess() {
        let pulls = [10.0, 40, 200, 5000].map { SliderScale.rubberBand($0, limit: 11) }
        #expect(pulls == pulls.sorted())
        #expect(pulls.allSatisfy { $0 > 0 && $0 < 11 })
        #expect(SliderScale.rubberBand(-40, limit: 11) == -pulls[1])
        #expect(SliderScale.rubberBand(0, limit: 11) == 0)
    }
}

@Suite("Contrast")
struct ContrastTests {
    @Test func knownRatios() {
        #expect(abs(Contrast.ratio(Contrast.luminance(0xFFFFFF), Contrast.luminance(0x000000)) - 21) < 0.001)
        #expect(abs(Contrast.ratio(Contrast.luminance(0x777777), Contrast.luminance(0xFFFFFF)) - 4.48) < 0.01)
    }

    /// docs/m0/panel.md, white desktop, Tabby's colours: the model has to give back what was measured on the screen.
    @Test(arguments: [(SettingsBackdrop.glass, 0.6, 6.45), (.glass, 0.7, 7.52), (.glass, 0.8, 8.68), (.glass, 0.85, 9.27),
                      (.blur, 0.6, 8.27), (.blur, 0.7, 8.99), (.blur, 0.8, 9.62), (.blur, 0.85, 9.98), (.opaque, 0.6, 10.99)])
    func matchesTheM0Measurements(backdrop: SettingsBackdrop, opacity: Double, measured: Double) {
        #expect(abs(Contrast.text(ThemeCatalog.palette("wombat"), backdrop: backdrop, opacity: opacity) - measured) < 0.12)
    }

    @Test func moreOpacityNeverReadsWorse() {
        for theme in ThemeCatalog.all {
            for backdrop in [SettingsBackdrop.glass, .blur] {
                let values = stride(from: 0.5, through: 1, by: 0.05).map { Contrast.text(theme, backdrop: backdrop, opacity: $0) }
                #expect(values == values.sorted(), "\(theme.name) \(backdrop)")
            }
        }
    }
}

@Suite("Themes")
struct ThemeCatalogTests {
    /// Every theme whole and told apart, and none called after another terminal.
    @Test func everyThemeIsComplete() {
        let all = ThemeCatalog.all
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(Set(all.map(\.name)).count == all.count)
        #expect(Set(all.map(\.label)).count == all.count)
        #expect(all.allSatisfy { $0.ansi.count == 16 && ($0.ansi + [$0.background, $0.foreground, $0.cursor]).allSatisfy { $0 <= 0xFFFFFF } })
        #expect(!all.contains { $0.name.localizedCaseInsensitiveContains("tabby") })
    }

    /// A theme from further down is in sight in the closed gallery, too: in the last place of its group.
    @Test func theChosenThemeIsAlwaysInSight() {
        for theme in ThemeCatalog.all {
            let closed = ThemeCatalog.shown(all: false, chosen: theme.id)
            #expect(closed.dark.count == 8 && closed.light.count == 4)
            #expect((closed.dark + closed.light).contains { $0.id == theme.id }, "\(theme.name)")
        }
        #expect(ThemeCatalog.shown(all: false, chosen: "nightowl").dark.last?.id == "nightowl")
        #expect(ThemeCatalog.shown(all: false, chosen: "latte").light.last?.id == "latte")
        let open = ThemeCatalog.shown(all: true, chosen: "nightowl")
        #expect(open.dark.count + open.light.count == ThemeCatalog.all.count)
    }

    @Test func theOldIdStillFindsItsTheme() {
        #expect(ThemeCatalog.find("tabby")?.id == "wombat")
        #expect(ThemeCatalog.find("wombat")?.background == 0x171717)
        #expect(ThemeCatalog.find("solarised") == nil)
        #expect(ThemeCatalog.palette("solarised").id == ThemeCatalog.defaultID)
    }

    /// Our first twelve are comfortable. The others keep their makers' colours; none is under what WCAG asks for text.
    @Test func everyThemeReadsWellWhenOpaque() {
        for theme in ThemeCatalog.featured { #expect(Contrast.text(theme, backdrop: .opaque, opacity: 1) >= Contrast.comfortable, "\(theme.name)") }
        for theme in ThemeCatalog.more { #expect(Contrast.text(theme, backdrop: .opaque, opacity: 1) >= 4.5, "\(theme.name)") }
    }

    /// The accent of the controls is the theme's blue; as a graphic it needs 3:1 on the theme's background.
    @Test func everyAccentStandsOut() {
        for theme in ThemeCatalog.all { #expect(Contrast.ratio(Contrast.luminance(theme.accent), Contrast.luminance(theme.background)) >= 3, "\(theme.name)") }
        for theme in ThemeCatalog.featured { #expect(theme.accent == theme.ansi[4], "\(theme.name)") }
    }
}

@Suite("Panel placement")
struct PanelPlacementTests {
    private let mac = PanelPlacement(screen: CGSize(width: 1728, height: 1117), menuBar: 33)

    @Test func sameFramesAsThePanel() {
        #expect(mac.frame(.ust, SettingsModel.defaultSizes[.ust]!) == CGRect(x: 12, y: 45, width: 1704, height: 704))
        #expect(mac.frame(.tam, SettingsModel.defaultSizes[.tam]!) == CGRect(x: 12, y: 45, width: 1704, height: 1060))
        let orta = mac.frame(.orta, SettingsModel.defaultSizes[.orta]!)
        #expect(orta.midX == 864 && abs(orta.midY - 575) <= 1)
        // Design B: Fira Code 14 at 1.4 is 193 × 32 in the panel at the top.
        #expect(GridEstimate(panel: CGSize(width: 1704, height: 704), cellWidth: 8.62, fontSize: 14, lineHeight: 1.4) == GridEstimate(columns: 193, rows: 32))
    }

    /// The same place as the panel's own geometry gives, beside every Dock and at every place; only whole rows are its own.
    @Test func theDockAndThePlaceAsInThePanel() {
        for dock in [DockRoom.none, DockRoom(left: 70), DockRoom(right: 71), DockRoom(bottom: 82)] {
            let mini = PanelPlacement(screen: CGSize(width: 1728, height: 1117), menuBar: 33, dock: dock)
            let real = PanelArea(screen: CGRect(x: 0, y: 0, width: 1728, height: 1117), menuBarHeight: 33, dock: dock, cell: CGSize(width: 8.5, height: 20))
            for position in PanelPreset.allCases {
                for place in [0.0, 35, 50, 100] {
                    let a = mini.frame(position, SettingsSize(width: 60, height: 100, place: place))
                    let b = real.frame(PanelSize(width: 60, height: 100, place: place), preset: position)
                    #expect(a.minX == b.minX && a.width == b.width && abs(a.minY - (1117 - b.maxY)) <= 1 && abs(a.height - b.height) <= 1, "\(dock) \(position) \(place)")
                }
            }
        }
    }

    @Test func theEdgeStaysUnderThePointer() {
        let size = SettingsSize(width: 72, height: 70)
        let hung = mac.resized(.ust, from: size, edge: .bottom, to: CGPoint(x: 0, y: 640))
        #expect(abs(mac.frame(.ust, hung).maxY - 640) < 2)
        let centred = mac.resized(.orta, from: size, edge: .bottomRight, to: CGPoint(x: 1350, y: 900))
        #expect(abs(mac.frame(.orta, centred).maxY - 900) < 2 && abs(mac.frame(.orta, centred).maxX - 1350) < 2)
        let top = mac.resized(.orta, from: size, edge: .top, to: CGPoint(x: 0, y: 200))
        #expect(abs(mac.frame(.orta, top).minY - 200) < 2)
        // With ⌥ either side gives the same panel.
        let full = SettingsSize(width: 100, height: 60)
        let left = mac.resized(.ust, from: full, edge: .left, to: CGPoint(x: 300, y: 0), bothSides: true)
        #expect(left == mac.resized(.ust, from: full, edge: .right, to: CGPoint(x: 1428, y: 0), bothSides: true) && left.height == 60 && left.place == 50)
        #expect(abs(mac.frame(.ust, left).minX - 300) < 2)
    }

    /// Without ⌥ the other side stands still, over a whole drag.
    @Test func oneEdgeLeavesTheOtherWhereItIs() {
        for edge in [PanelPlacement.Edge.left, .right, .bottomLeft, .bottomRight] {
            var size = SettingsSize(width: 60, height: 60, place: 30)
            let isLeft = edge == .left || edge == .bottomLeft, start = mac.frame(.ust, size)
            for step in 1 ... 60 {
                let x = isLeft ? start.minX + CGFloat(step * 5) : start.maxX - CGFloat(step * 5)
                size = mac.resized(.ust, from: size, edge: edge, to: CGPoint(x: x, y: start.maxY))
                let now = mac.frame(.ust, size)
                #expect(isLeft ? abs(now.maxX - start.maxX) <= 1 : abs(now.minX - start.minX) <= 1, "\(edge) \(step)")
            }
        }
        // To the display's side and no further; the middle catches.
        let left = SettingsSize(width: 40, height: 60, place: 0)
        #expect(mac.resized(.ust, from: left, edge: .right, to: CGPoint(x: 9000, y: 0)).width == 100)
        #expect(mac.resized(.ust, from: SettingsSize(width: 40, height: 60, place: 50), edge: .right, to: CGPoint(x: 9000, y: 0)).place == 100)
        let off = SettingsSize(width: 40, height: 60, place: 20), mirror = 1728 - mac.frame(.ust, off).minX
        #expect(mac.resized(.ust, from: off, edge: .right, to: CGPoint(x: mirror + 15, y: 0)).place == 50)
    }

    /// As the pointer comes, step by step: a panel at a side is at that side again after it filled the screen.
    @Test func aPanelAtASideKeepsItsPlaceAtTheFullWidth() {
        for (place, edge) in [(0.0, PanelPlacement.Edge.right), (100, .left)] {
            var size = SettingsSize(width: 60, height: 60, place: place), catches = false
            let start = mac.frame(.ust, size)
            for step in 1 ... 130 {
                let x = edge == .right ? start.maxX + CGFloat(step * 6) : start.minX - CGFloat(step * 6)
                size = mac.resized(.ust, from: size, edge: edge, to: CGPoint(x: x, y: 0), catches: &catches)
            }
            #expect(size == SettingsSize(width: 100, height: 60, place: place))
        }
    }

    /// A centred panel follows the pointer from the first points on; the middle catches it only on the way back.
    @Test func aCentredPanelLeavesTheMiddleWithoutAJerk() {
        var size = SettingsSize(width: 60, height: 60), catches = false
        let start = mac.frame(.ust, size)
        for dx in stride(from: 4.0, through: 80, by: 4) {
            size = mac.resized(.ust, from: size, edge: .right, to: CGPoint(x: start.maxX + dx, y: 0), catches: &catches)
            #expect(abs(mac.frame(.ust, size).maxX - (start.maxX + dx)) <= 2, "\(dx)")
        }
        #expect(size.place != 50)
        size = mac.resized(.ust, from: size, edge: .right, to: CGPoint(x: start.maxX + 12, y: 0), catches: &catches)
        #expect(size.place == 50 && mac.frame(.ust, size) == start)
    }

    @Test func sizesSnapAndStayInRange() {
        #expect(PanelPlacement.magnet(99, at: [50, 100]) == 100)
        #expect(PanelPlacement.magnet(51.2, at: [50, 100]) == 50)
        #expect(PanelPlacement.magnet(66.44, at: [50, 100]) == 66.4)
        #expect(mac.resized(.ust, from: SettingsSize(width: 50, height: 50), edge: .right, to: CGPoint(x: 870, y: 0)).width == 28)
        #expect(mac.resized(.ust, from: SettingsSize(width: 50, height: 50), edge: .bottom, to: CGPoint(x: 0, y: 9000)).height == 100)
    }

    @Test func edgesAreFoundCornersFirst() {
        let frame = CGRect(x: 50, y: 20, width: 100, height: 60)
        func edge(_ x: CGFloat, _ y: CGFloat, _ position: PanelPreset = .ust) -> PanelPlacement.Edge? { PanelPlacement.edge(at: CGPoint(x: x, y: y), of: frame, position: position) }
        #expect(edge(100, 81) == .bottom)
        #expect(edge(48, 82) == .bottomLeft)
        #expect(edge(152, 78) == .bottomRight)
        #expect(edge(50, 50) == .left)
        #expect(edge(100, 50) == nil)
        #expect(edge(100, 20) == nil) // a panel at the top hangs there
        #expect(edge(100, 20, .orta) == .top)
        #expect(edge(100, 95) == nil)
    }

    @Test func theScreenHasThreeBands() {
        #expect([100, 500, 1000].map { mac.position(at: CGPoint(x: 800, y: CGFloat($0))) } == [.ust, .orta, .tam])
    }
}

@Suite("Typed numbers")
struct NumberEntryTests {
    @Test func theFirstDigitReplacesTheOldValue() {
        var entry = NumberEntry("14", decimals: 0)
        #expect(entry.value == 14)
        entry.type("1")
        entry.type("8")
        #expect(entry.text == "18" && entry.value == 18)
    }

    @Test func commaAndPointAreTheSame() {
        var entry = NumberEntry("1,40", decimals: 2)
        entry.type("1.555")
        #expect(entry.text == "1,55" && entry.value == 1.55)
        var english = NumberEntry("1.40", decimals: 2, mark: ".")
        #expect(english.value == 1.4)
        english.type("1,5")
        #expect(english.text == "1.5" && english.value == 1.5)
        var bare = NumberEntry("", decimals: 1)
        bare.type(",5")
        #expect(bare.text == "0,5")
    }

    @Test func nothingElseGetsIn() {
        var entry = NumberEntry("14", decimals: 0)
        entry.type("ab-e½٣")
        #expect(entry.text == "14" && entry.isFresh)
        entry.type("1,5")
        #expect(entry.text == "15")
        entry.type("99999999")
        #expect(entry.text.count == 6)
        // All of a fresh value goes with ⌫, and an empty field takes one more.
        var fresh = NumberEntry("14", decimals: 0)
        fresh.deleteBackward()
        #expect(fresh.text.isEmpty && fresh.value == nil)
        fresh.deleteBackward()
        fresh.type("9")
        #expect(fresh.value == 9)
    }
}

@MainActor
@Suite("Cards")
struct CardTests {
    @Test func arrowsMoveByGeometry() {
        // Three rows of four, a wider gap over the last.
        let frames = (0 ..< 12).map { CGRect(x: CGFloat($0 % 4) * 86, y: CGFloat($0 / 4) * 70 + ($0 >= 8 ? 24 : 0), width: 78, height: 50) }
        #expect(ChoiceSurface.neighbour(of: 1, .down, in: frames) == 5)
        #expect(ChoiceSurface.neighbour(of: 6, .down, in: frames) == 10)
        #expect(ChoiceSurface.neighbour(of: 10, .up, in: frames) == 6)
        #expect(ChoiceSurface.neighbour(of: 0, .up, in: frames) == nil)
        #expect(ChoiceSurface.neighbour(of: 11, .right, in: frames) == nil)
        #expect(ChoiceSurface.neighbour(of: 4, .left, in: frames) == 3)
    }

    @Test func fontsFormARing() {
        let all = (0 ..< 6).map { FontCarousel.distance($0, from: 0, count: 6, isRing: true) }
        #expect(all[5] == -1 && all[1] == 1)
        #expect(all.allSatisfy { abs($0) <= 3 })
        #expect(FontCarousel.distance(0, from: 5.9, count: 6, isRing: true) < 0.11)
        #expect(FontCarousel.distance(0, from: 2, count: 3, isRing: false) == -2)
    }
}

@MainActor
@Suite("Settings window: controls")
struct SettingsViewTests {
    @Test(.turkish) func aMissingFontKeepsItsCard() {
        let model = SettingsModel()
        model.fontFamily = "Yok Böyle Yazı"
        let view = SettingsWindowView(model: model, context: SettingsContext(fontFamilies: ["Menlo"]))
        view.reduceMotionOverride = true
        let size = SettingsWindowMetrics.defaultSize
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        settleNew(view)
        let fonts = view.focusOrder().first { $0.accessibilityLabel() == "Yazı tipi" }
        #expect(fonts?.accessibilityValue() as? String == "Yok Böyle Yazı")
        #expect(fonts?.accessibilityChildren()?.count == 2)
    }
}
