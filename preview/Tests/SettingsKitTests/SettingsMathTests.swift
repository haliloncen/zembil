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

    @Test func fractionsAndValuesAreInverse() {
        #expect(opacity.fraction(of: 0.75) == 0.5)
        #expect(abs(opacity.value(at: 0.6) - 0.8) < 1e-12)
        #expect(opacity.value(at: -4) == 0.5)
        #expect(opacity.fraction(of: 7) == 1)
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
    }

    @Test func theThumbNeverJumps() {
        for scale in [opacity, points, SliderScale(0 ... 60, step: 1, magnets: [0, 10, 30, 60])] {
            var last = scale.pulled(0)
            for i in 1 ... 4000 {
                let next = scale.pulled(Double(i) / 4000)
                #expect(next >= last - 1e-9) // never backwards
                #expect(next - last < 0.0015) // and never a leap
                last = next
            }
            #expect(scale.pulled(0) == 0 && scale.pulled(1) == 1)
        }
    }

    @Test func theThumbLingersAtAMagnet() {
        let at = opacity.fraction(of: 0.8)
        #expect(abs(opacity.pulled(at + 0.01) - at) < 0.004)
        #expect(opacity.pulled(at + 0.05) == at + 0.05)
    }

    @Test func stopsAreReachedFromHalfway() {
        #expect(points.magnets.count == 10)
        #expect(points.settle(points.fraction(of: 14.4)) == 14)
        #expect(points.settle(points.fraction(of: 14.6)) == 15)
    }

    @Test func keysUseTheirOwnStep() {
        let width = SliderScale(28 ... 100, step: 0.1, keyStep: 1)
        #expect(width.stepped(66.4, by: 1) == 67.4)
        #expect(width.stepped(99.5, by: 1) == 100)
        #expect(width.stepped(28, by: -1) == 28)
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

    @Test func theWarningStartsWhereGlassGetsThin() {
        let wombat = ThemeCatalog.palette("wombat")
        #expect(Contrast.text(wombat, backdrop: .glass, opacity: 0.6) < Contrast.comfortable)
        #expect(Contrast.text(wombat, backdrop: .blur, opacity: 0.6) > Contrast.comfortable)
    }
}

@Suite("Themes")
struct ThemeCatalogTests {
    @Test func fortyCompleteThemes() {
        let all = ThemeCatalog.all
        #expect(all.count == 40)
        #expect(ThemeCatalog.dark.count == 28 && ThemeCatalog.light.count == 12)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(Set(all.map(\.name)).count == all.count)
        #expect(Set(all.map(\.label)).count == all.count)
        #expect(all.allSatisfy { $0.ansi.count == 16 && ($0.ansi + [$0.background, $0.foreground, $0.cursor]).allSatisfy { $0 <= 0xFFFFFF } })
    }

    /// The first view is the one of design B, and nothing in it is called after another terminal.
    @Test func theFirstViewStaysEightAndFour() {
        let first = ThemeCatalog.shown(all: false, chosen: ThemeCatalog.defaultID)
        #expect(first.dark.map(\.id) == ["wombat", "grafit", "nord", "gruvbox", "tokyo", "mocha", "rose", "dracula"])
        #expect(first.light.map(\.id) == ["gun", "kagit", "gacik", "buz"])
        #expect(!ThemeCatalog.all.contains { $0.name.localizedCaseInsensitiveContains("tabby") })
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
        #expect(open.dark.count + open.light.count == 40)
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
    }

    @Test func widthIsMirrored() {
        let size = SettingsSize(width: 100, height: 60)
        let left = mac.resized(.ust, from: size, edge: .left, to: CGPoint(x: 300, y: 0))
        let right = mac.resized(.ust, from: size, edge: .right, to: CGPoint(x: 1428, y: 0))
        #expect(left == right && left.height == 60)
        #expect(abs(mac.frame(.ust, left).minX - 300) < 2)
    }

    @Test func theEdgeStaysUnderThePointer() {
        let size = SettingsSize(width: 72, height: 70)
        let hung = mac.resized(.ust, from: size, edge: .bottom, to: CGPoint(x: 0, y: 640))
        #expect(abs(mac.frame(.ust, hung).maxY - 640) < 2)
        let centred = mac.resized(.orta, from: size, edge: .bottomRight, to: CGPoint(x: 1350, y: 900))
        #expect(abs(mac.frame(.orta, centred).maxY - 900) < 2 && abs(mac.frame(.orta, centred).maxX - 1350) < 2)
        let top = mac.resized(.orta, from: size, edge: .top, to: CGPoint(x: 0, y: 200))
        #expect(abs(mac.frame(.orta, top).minY - 200) < 2)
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

    @Test func gridMatchesTheDesign() {
        // Design B: Fira Code 14 at 1.4 is 193 × 32 in Üst.
        let grid = GridEstimate(panel: CGSize(width: 1704, height: 704), cellWidth: 8.62, fontSize: 14, lineHeight: 1.4)
        #expect(grid == GridEstimate(columns: 193, rows: 32))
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
    }

    @Test func deleting() {
        var entry = NumberEntry("14", decimals: 0)
        entry.deleteBackward()
        #expect(entry.text.isEmpty && entry.value == nil)
        entry.deleteBackward()
        entry.type("9")
        #expect(entry.value == 9)
    }

    @Test(.turkish) func turkishReadouts() {
        #expect(Readout.plain(1.4, decimals: 2) == "1,40")
        #expect(Readout.percent(79.6) == "%80")
        #expect(Readout.seconds(0, zero: "Kapalı") == "Kapalı")
        #expect(Readout.seconds(5) == "5 sn")
        #expect(Readout.contrast(6.98) == "6,9 : 1") // never rounded up to the limit
    }
}

@MainActor
@Suite("Cards", .turkish)
struct CardTests {
    @Test func galleryFitsFourAcross() {
        let layout = GalleryLayout(dark: 8, light: 4, width: 340)
        #expect(layout.frames.count == 12)
        #expect(layout.captions.map(\.text) == ["Koyu", "Açık"])
        #expect(abs(layout.frames[3].maxX - 340) < 0.01)
        for (i, a) in layout.frames.enumerated() { for b in layout.frames[(i + 1)...] { #expect(!a.intersects(b)) } }
    }

    private func fit(open: Bool, _ width: CGFloat, _ height: CGFloat) -> GalleryFit {
        GalleryFit(isOpen: open, dark: 28, light: 12, closed: (8, 4), available: CGSize(width: width, height: height), others: 280)
    }

    @Test func theClosedGalleryIgnoresTheRoom() {
        let closed = fit(open: false, 1712, 1100)
        #expect(closed == fit(open: false, 400, 300))
        #expect(closed.layout == GalleryLayout(dark: 8, light: 4, width: 340))
        #expect(closed.surfaceWidth == 372 && !closed.scrolls && closed.frames.count == 12)
        #expect(closed.height == closed.layout.height)
    }

    @Test func theOpenGalleryTakesTheRoomThereIs() {
        let large = fit(open: true, 1712, 1101)
        #expect(large.columns == 7 && !large.scrolls && large.frames.count == 40)
        let low = fit(open: true, 1712, 650)
        #expect(low.columns == 7 && low.scrolls)
        #expect(low.height + 280 <= 650) // the controls below stay in sight
        let narrow = fit(open: true, 380, 1101)
        #expect(narrow.columns == 4 && narrow.surfaceWidth <= 380 && narrow.scrolls)
        #expect(fit(open: true, 560, 1101).surfaceWidth <= 560)
        // A panel without room to grow: as tall as before, and it scrolls.
        #expect(fit(open: true, 1712, 400).height == fit(open: false, 1712, 400).height)
    }

    @Test func arrowsMoveByGeometry() {
        let frames = GalleryLayout(dark: 8, light: 4, width: 340).frames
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

/// Since feat/v2-settings-window in the settings window (the panel's surface is retired; the surface's own test of the
/// gallery that widened it, `moreThemesGrowTheSurfaceOnlyWhileItIsOpen`, went with it: the window's are
/// `SettingsWindowTests.moreThemesTakesItsClick` and `theThemeGridHoldsItsCaptions`).
@MainActor
@Suite("Settings window: controls")
struct SettingsViewTests {
    private func window(_ view: SettingsWindowView) -> NSWindow {
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize)
        window.contentView?.addSubview(view)
        SettingsLanguageTests.settle(view)
        return window
    }

    /// Every section but About (AboutKit's page, which the app hosts) has controls in its pane, every one named.
    @Test func everySectionHasNamedControls() {
        for section in SettingsWindowSection.allCases where section != .about {
            let view = SettingsWindowView(model: SettingsModel(), context: SettingsContext(fontFamilies: ["Menlo", "Monaco"], mascots: [MascotChoice(id: "a", name: "A")]))
            view.reduceMotionOverride = true
            view.section = section
            let holder = window(view)
            defer { holder.close() }
            let order = view.focusOrder()
            let pane = order.filter { $0.surface.voice.role != .tabGroup && $0.readingGroup != .sidebarFoot }
            #expect(pane.count >= 1, "\(section)")
            #expect(order.allSatisfy { !($0.accessibilityLabel() ?? "").isEmpty }, "\(section)")
        }
    }

    @Test(.turkish) func aMissingFontKeepsItsCard() {
        let model = SettingsModel()
        model.fontFamily = "Yok Böyle Yazı"
        let view = SettingsWindowView(model: model, context: SettingsContext(fontFamilies: ["Menlo"]))
        view.reduceMotionOverride = true
        let holder = window(view)
        defer { holder.close() }
        let fonts = view.focusOrder().first { $0.accessibilityLabel() == "Yazı tipi" }
        #expect(fonts?.accessibilityValue() as? String == "Yok Böyle Yazı")
        #expect(fonts?.accessibilityChildren()?.count == 2)
    }
}
