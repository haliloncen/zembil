import AppKit
import Testing
import TestWaits
@testable import PanelKit

/// The edge the panel leaves when it goes by itself. The display is made up and lies far outside the real ones, the clock is
/// stepped by hand, and the panel's way of taking the keyboard is only noted.
@MainActor @Suite(.serialized) struct PanelEdgeTests {
    @MainActor final class Rig {
        let panel: BodyPanelController
        var frame = CGRect(x: -40000, y: -40000, width: 1728, height: 1117)
        var dock = DockRoom.none
        var hiddenDock: EdgePlace.Side?
        var display: CGDirectDisplayID = 7
        var isFullScreen = false
        /// What the listeners of the panel heard, in order.
        var said: [String] = []
        private var clock = 1000.0

        init(_ size: PanelSize? = nil, still: Bool = false, content: NSView = NSView(), theme: PanelTheme = PanelTheme(background: 0x17_17_17, isDark: true)) {
            panel = BodyPanelController(content: content, theme: theme, sizes: size.map { [.free: $0] } ?? [:], preset: size == nil ? .ust : .free)
            panel.log = { _ in }
            panel.reduceMotionOverride = still
            panel.pacesDisplay = false
            panel.panel.becomesKeyOnlyIfNeeded = true
            panel.cornerRadius = 26
            panel.geometryOf = { [unowned self] _ in
                ScreenGeometry(id: display, frame: frame, menuBarHeight: 33, dock: dock, notchRect: CGRect(x: frame.midX - 100, y: frame.maxY - 32, width: 200, height: 32))
            }
            panel.hiddenDockSide = { [unowned self] in hiddenDock }
            panel.isFullScreen = { [unowned self] in $0 == frame && isFullScreen }
            panel.giveKeyboard = { [unowned self] in
                said.append("keyboard, panel \($0.isVisible), edge \(panel.edge.isVisible)")
                $0.orderFrontRegardless()
            }
            panel.onWillShow = { [unowned self] in said.append("willShow") }
            panel.onWillHide = { [unowned self] in said.append("willHide") }
            panel.onSettled = { [unowned self] in said.append($0 ? "rests" : "gone") }
            panel.leavesEdge = true
        }

        var edge: EdgeWindow { panel.edge }
        /// The sheet on the display, wherever it is now.
        var sheet: CGRect { panel.sheet.frame.offsetBy(dx: panel.panel.frame.minX, dy: panel.panel.frame.minY) }
        var level: NSWindow.Level { panel.panel.level }

        /// Frames at 120 Hz, as long as something moves.
        func frames(_ count: Int, every step: Double = 1.0 / 120, _ each: () -> Void = {}) {
            for _ in 0 ..< count where panel.isMoving {
                clock += step
                panel.tick(clock)
                each()
            }
        }

        func settle(_ each: () -> Void = {}) {
            frames(1000) { each() }
            #expect(!panel.isMoving)
            expectUnseen()
        }

        /// Whoever sits at the Mac sees none of it: asked when the windows are there, AppKit may have moved them.
        func expectUnseen(_ others: [NSWindow] = [], at place: SourceLocation = #_sourceLocation) {
            let all = [panel.panel, edge] + others
            for window in all + all.flatMap({ $0.childWindows ?? [] }) where window.isVisible {
                #expect(!NSScreen.screens.contains { $0.frame.intersects(window.frame) }, "\(window.frame)", sourceLocation: place)
            }
        }

        func open() {
            panel.show(makeKey: false)
            settle()
        }

        /// Out by the rule, to the end.
        func leave() {
            panel.hide(byItself: true)
            settle()
        }

        func displayChanged() { NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: NSApp) }
        func anotherSpace() { NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: NSWorkspace.shared) }

        func close() {
            panel.leavesEdge = false
            panel.hide()
            panel.finish()
            edge.leave(fading: false)
            panel.panel.close()
            edge.close()
        }
    }

    nonisolated static let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    nonisolated static let atTheRight = PanelSize(width: 45, height: 66.4, place: 100)

    private static func sheet(_ size: PanelSize?, dock: DockRoom = .none) -> CGRect {
        let area = PanelArea(screen: screen, menuBarHeight: 33, dock: dock, cell: CGSize(width: 8.5, height: 20))
        return size.map { area.frame($0, preset: .free) } ?? area.frame(PanelPreset.ust.defaultSize, preset: .ust)
    }

    // MARK: where

    /// The left, unless the panel stands at the right. Never the Dock's side, also when the Dock hides.
    @Test func theSide() {
        let orta = PanelSize(width: 72, height: 70, drop: 50), left = DockRoom(left: 80), right = DockRoom(right: 80)
        for (size, room, hidden, side) in [
            (nil, .none, nil, .left), (orta, .none, nil, .left), (Self.atTheRight, .none, nil, .right), (PanelSize(width: 45, height: 60, place: 0), .none, nil, .left),
            (PanelSize(width: 90, height: 60, place: 100), .none, nil, .left), (nil, DockRoom(bottom: 80), nil, .left),
            (nil, left, nil, .right), (PanelSize(width: 45, height: 60, place: 0), left, nil, .right), (nil, right, nil, .left), (Self.atTheRight, right, nil, .left),
            (nil, .none, .left, .right), (Self.atTheRight, .none, .right, .left),
        ] as [(PanelSize?, DockRoom, EdgePlace.Side?, EdgePlace.Side)] {
            let rig = Rig(size)
            defer { rig.close() }
            (rig.dock, rig.hiddenDock) = (room, hidden)
            rig.open()
            rig.leave()
            #expect(rig.panel.edgeSide == side, "\(String(describing: size)) \(room) \(String(describing: hidden))")
        }
    }

    @Test func whereItStands() {
        let ust = Self.sheet(nil), free = Self.sheet(Self.atTheRight)
        #expect(ust == CGRect(x: 12, y: 368, width: 1704, height: 704) && free == CGRect(x: 950, y: 368, width: 766, height: 704))
        let left = EdgePlace(side: .left, sheet: ust, screen: Self.screen), right = EdgePlace(side: .right, sheet: free, screen: Self.screen)
        #expect(EdgePlace.side(for: ust, on: Self.screen, dock: nil) == .left && EdgePlace.side(for: free, on: Self.screen, dock: nil) == .right)
        #expect(left.visible() == CGRect(x: 0, y: 368, width: 12, height: 704) && left.visible(out: 4) == CGRect(x: 0, y: 368, width: 16, height: 704))
        #expect(right.visible() == CGRect(x: 1716, y: 368, width: 12, height: 704) && right.visible(out: 4) == CGRect(x: 1712, y: 368, width: 16, height: 704))
        #expect(left.travel == -1704 && left.slide(out: 4) == -1700 && right.travel == 766 && right.slide(out: 4) == 762)
        for (place, sheet) in [(left, ust), (right, free)] {
            for out in [CGFloat(0), 4] {
                #expect(sheet.offsetBy(dx: place.slide(out: out), dy: 0).intersection(Self.screen) == place.visible(out: out), "what is seen is the sheet's own end")
                #expect(Self.screen.contains(place.visible(out: out)))
            }
        }
        // And the window itself, on the rig's display.
        for size in [nil, Self.atTheRight] {
            let rig = Rig(size)
            defer { rig.close() }
            rig.open()
            let sheet = rig.sheet
            rig.leave()
            let window = rig.edge.frame
            #expect(window.width == 16 && window.minY == sheet.minY && window.height == sheet.height)
            #expect(size == nil ? window.minX == rig.frame.minX : window.maxX == rig.frame.maxX)
        }
    }

    // MARK: the way

    /// It slides as it is, among the other windows; for everybody who listens it is hidden, once, and shown, once. At the end
    /// of every turn exactly one of the two windows is there.
    @Test(arguments: [nil, atTheRight]) func outAndBack(size: PanelSize?) {
        let rig = Rig(size)
        defer { rig.close() }
        rig.open()
        let home = rig.sheet, sign: CGFloat = size == nil ? -1 : 1
        #expect(home == rig.panel.restingRect && rig.said == ["willShow", "rests"])
        rig.said = []
        rig.panel.hide(byItself: true)
        #expect(!rig.panel.wantShown && rig.said == ["willHide"])
        var last = home, before = home
        rig.settle {
            #expect(rig.panel.panel.isVisible != rig.edge.isVisible)
            guard rig.panel.isVisible else { return }
            last = rig.sheet
            #expect(last.size == home.size && last.minY == home.minY && rig.level == .floating)
            #expect((last.minX - before.minX) * sign > -1, "one way, at most a breath past the end")
            before = last
        }
        let strip = EdgePlace(side: size == nil ? .left : .right, sheet: home, screen: rig.frame).visible()
        #expect(abs(last.intersection(rig.frame).width - 12) < 0.5 && abs(last.intersection(rig.frame).minX - strip.minX) < 0.5)
        #expect(rig.panel.isEdgeOut && rig.edge.isVisible && rig.edge.alphaValue == 1 && !rig.panel.isVisible && rig.said == ["willHide", "gone"])

        rig.said = []
        rig.panel.show(makeKey: false)
        #expect(rig.panel.isVisible && !rig.edge.isVisible && !rig.panel.isEdgeOut, "in the turn that asked for it")
        #expect(rig.sheet.intersection(rig.frame) == strip)
        rig.settle {
            #expect(rig.sheet.size == home.size && rig.sheet.minY == home.minY && rig.level == .floating && !rig.edge.isVisible)
        }
        #expect(rig.sheet == home && rig.said == ["willShow", "rests"])
    }

    /// All that is in the sheet goes on the way and is back on the way home. For the last bit nothing but the plain sheet is
    /// there, with the shadow of the edge.
    @Test func thePlainSheetComesInTime() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        let plain = rig.panel.sheet.plainSheet, grips = rig.panel.sheet.grips, travel = 1704.0, home = rig.sheet.minX
        let shadows = try #require(rig.panel.panel.childWindows?.first?.contentView?.subviews)
        try #require(shadows.count == 2)
        func look() {
            guard rig.panel.isVisible else { return }
            let far = (home - rig.sheet.minX) / travel, alpha = plain.isHidden ? 0 : plain.alphaValue
            #expect(abs(alpha - min(1, max(0, (far - 0.70) / 0.25))) < 0.01, "\(far)")
            #expect(grips.isHidden == !plain.isHidden, "nothing to pull at")
            #expect(abs((shadows[1].isHidden ? 0 : shadows[1].alphaValue) - alpha) < 0.01 && abs((shadows[0].isHidden ? 0 : shadows[0].alphaValue) - (1 - alpha)) < 0.01)
            #expect(shadows[0].frame.insetBy(dx: 124, dy: 124) == shadows[1].frame.insetBy(dx: 40, dy: 40))
        }
        look()
        #expect(plain.isHidden)
        rig.panel.hide(byItself: true)
        rig.settle(look)
        rig.panel.show(makeKey: false)
        look()
        #expect(plain.alphaValue == 1 && !plain.isHidden)
        rig.settle(look)
        #expect(plain.isHidden && !grips.isHidden)
    }

    /// Whoever asks for the panel, it comes from the edge, and from where that is under the pointer. The keyboard comes when
    /// both windows have changed.
    @Test func anyShowComesFromTheEdge() {
        for (name, out, ask) in [
            ("toggle", 0, { $0.panel.toggle() }), ("show", 0, { $0.panel.show() }), ("quiet", 0, { $0.panel.show(makeKey: false) }),
            ("edge", 4, { $0.panel.showFromEdge() }), ("toggle", 4, { $0.panel.toggle() }),
        ] as [(String, CGFloat, (Rig) -> Void)] {
            let rig = Rig()
            defer { rig.close() }
            rig.open()
            rig.leave()
            if out > 0 { rig.edge.sendHover(true) }
            #expect(rig.edge.out == out)
            rig.said = []
            ask(rig)
            #expect(rig.sheet.intersection(rig.frame) == CGRect(x: rig.frame.minX, y: rig.sheet.minY, width: 12 + out, height: rig.sheet.height), "\(name) \(out)")
            #expect(rig.panel.sheet.plainSheet.isLit == (out > 0), "the grip as it was")
            #expect(rig.said == ["willShow"] + (name == "quiet" ? [] : ["keyboard, panel true, edge false"]))
            rig.settle()
            #expect(rig.sheet == rig.panel.restingRect && rig.said.last == "rests" && !rig.panel.isEdgeOut)
        }
    }

    /// Sent away by somebody it folds into the notch, from wherever it is, and an edge that is there goes. Nobody hears of a
    /// second leaving.
    @Test func onPurposeItGoesWhole() {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.said = []
        rig.panel.hide()
        #expect(rig.level == .statusBar)
        rig.settle { if rig.panel.isVisible { #expect(rig.panel.sheet.plainSheet.isHidden) } }
        #expect(!rig.panel.isVisible && !rig.panel.isEdgeOut && !rig.edge.isVisible && rig.said == ["willHide", "gone"])

        rig.open()
        rig.said = []
        rig.panel.hide(byItself: true)
        rig.frames(12)
        let there = rig.sheet
        rig.panel.hide()
        #expect(rig.sheet == there && rig.level == .statusBar)
        rig.settle()
        #expect(!rig.panel.isVisible && !rig.panel.isEdgeOut && !rig.edge.isVisible && rig.said == ["willHide", "gone"])

        rig.open()
        rig.leave()
        rig.said = []
        rig.panel.hide()
        #expect(!rig.panel.isEdgeOut && rig.edge.isVisible && rig.said.isEmpty, "it fades")
        // Out of the notch again, as ever.
        rig.panel.show(makeKey: false)
        #expect(rig.sheet.width <= 200 && rig.level == .statusBar)
    }

    /// Every way turned round into every other: the sheet goes on from where it is, as fast as it was, and is told of once.
    @Test func interruptions() {
        let rig = Rig()
        defer { rig.close() }
        var fastest: CGFloat = 0
        /// The change itself draws nothing new, and a thousandth of a second later the sheet has gone about as far as in the one
        /// before.
        func turn(_ change: () -> Void) {
            let was = rig.sheet
            rig.frames(1, every: 0.001)
            let way = CGVector(dx: rig.sheet.minX - was.minX, dy: rig.sheet.maxY - was.maxY), at = rig.sheet
            fastest = max(fastest, abs(way.dx))
            change()
            #expect(rig.sheet == at)
            rig.frames(1, every: 0.001)
            #expect(abs(rig.sheet.minX - at.minX - way.dx) < 5 && abs(rig.sheet.maxY - at.maxY - way.dy) < 5, "\(way) \(at) → \(rig.sheet)")
        }
        // Away, and back on the way.
        rig.open()
        let home = rig.sheet
        for frames in [1, 6, 14, 24, 40] {
            rig.said = []
            rig.panel.hide(byItself: true)
            rig.frames(frames)
            #expect(rig.panel.isVisible)
            turn { rig.panel.show(makeKey: false) }
            #expect(rig.panel.wantShown && rig.level == .floating)
            rig.settle { #expect(rig.panel.isVisible && !rig.edge.isVisible) }
            #expect(rig.sheet == home && rig.said == ["willHide", "willShow", "rests"], "\(frames): \(rig.said)")
        }
        // Coming in, and away again on the way: by itself to the side, on purpose into the notch.
        for byItself in [true, false] {
            rig.panel.hide(byItself: true)
            rig.settle()
            rig.said = []
            rig.panel.show(makeKey: false)
            rig.frames(10)
            turn { rig.panel.hide(byItself: byItself) }
            rig.settle()
            #expect(rig.panel.isEdgeOut == byItself && !rig.panel.isVisible && rig.said == ["willShow", "willHide", "gone"], "\(rig.said)")
            rig.open()
            #expect(rig.sheet == home)
        }
        // Folding out of the middle of the slide, and wanted after all: it stays above the menu bar it is behind.
        rig.panel.hide(byItself: true)
        rig.frames(12)
        turn { rig.panel.hide() }
        turn { rig.panel.show(makeKey: false) }
        #expect(rig.level == .statusBar)
        rig.settle()
        #expect(rig.sheet == home && rig.level == .floating)
        // By itself out of the middle of the drop, and out of a glide to another place.
        rig.panel.hide()
        rig.settle()
        rig.panel.show(makeKey: false)
        rig.frames(8)
        turn { rig.panel.hide(byItself: true) }
        rig.settle()
        #expect(rig.panel.isEdgeOut)
        rig.open()
        rig.panel.preset = .orta
        rig.frames(8)
        turn { rig.panel.hide(byItself: true) }
        rig.settle()
        #expect(rig.panel.isEdgeOut && rig.edge.frame.height == rig.panel.restingRect.height && rig.edge.frame.minY == rig.panel.restingRect.minY)
        #expect(fastest > 8, "turned round at full speed, or this says nothing")
        // On its way out on purpose it is not called back to leave an edge.
        rig.open()
        rig.said = []
        rig.panel.hide()
        rig.frames(5)
        rig.panel.hide(byItself: true)
        rig.settle()
        #expect(!rig.panel.isEdgeOut && rig.said == ["willHide", "gone"])
    }

    /// The panel changes its place while it slides away: the edge stands where the panel would be.
    @Test func aNewPlaceOnTheWay() {
        let rig = Rig()
        defer { rig.close() }
        for change in [{ $0.preset = .orta }, { $0.preset = .tam }] as [(BodyPanelController) -> Void] {
            rig.open()
            rig.panel.hide(byItself: true)
            rig.frames(10)
            change(rig.panel)
            var last = CGRect.zero
            rig.settle { if rig.panel.isVisible { last = rig.sheet } }
            #expect(abs(last.maxX - rig.frame.minX - 12) < 0.5 && last.minY == rig.edge.frame.minY && last.height == rig.edge.frame.height)
        }
        // The Dock comes to the left: to the other side then.
        rig.open()
        rig.panel.hide(byItself: true)
        rig.frames(10)
        rig.dock = DockRoom(left: 80)
        rig.displayChanged()
        rig.settle()
        #expect(rig.panel.edgeSide == .right && !rig.panel.isVisible)
        // "Hide" chosen meanwhile: whole.
        rig.open()
        rig.said = []
        rig.panel.hide(byItself: true)
        rig.frames(10)
        rig.panel.leavesEdge = false
        rig.settle()
        #expect(!rig.panel.isEdgeOut && !rig.edge.isVisible && rig.said == ["willHide", "gone"])
        // With Reduce Motion it goes on fading out, at the new place.
        let still = Rig(still: true)
        defer { still.close() }
        still.open()
        still.panel.hide(byItself: true)
        still.frames(5)
        var faint = still.panel.panel.alphaValue
        still.panel.preset = .orta
        still.settle {
            guard still.panel.isVisible else { return }
            #expect(still.panel.panel.alphaValue <= faint && still.sheet == still.panel.restingRect)
            faint = still.panel.panel.alphaValue
        }
        #expect(still.panel.isEdgeOut && still.edge.alphaValue < 1 && still.edge.frame.height == still.panel.restingRect.height)
    }

    // MARK: the mouse

    private final class Pad: NSView {
        var heard: [NSEvent.EventType] = []
        override func mouseDown(with event: NSEvent) { heard.append(event.type) }
        override func mouseDragged(with event: NSEvent) { heard.append(event.type) }
        override func mouseUp(with event: NSEvent) { heard.append(event.type) }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }

    /// The strip looks finished before the edge's window is there: a press on it turns the panel round. The terminal hears
    /// nothing of that click, not its end either: a program in it would be told of a button that came up and never went down.
    @Test func aClickWhileItLeaves() throws {
        let pad = Pad(), rig = Rig(content: pad)
        defer { rig.close() }
        rig.open()
        let whole: [NSEvent.EventType] = [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
        func click(_ phases: [NSEvent.EventType]) throws {
            for phase in phases {
                let p = CGPoint(x: rig.sheet.maxX - rig.panel.panel.frame.minX - 60, y: rig.sheet.midY - rig.panel.panel.frame.minY)
                let event = try #require(NSEvent.mouseEvent(with: phase, location: p, modifierFlags: [], timestamp: 0, windowNumber: rig.panel.panel.windowNumber,
                                                            context: nil, eventNumber: 0, clickCount: 1, pressure: phase == .leftMouseUp ? 0 : 1))
                rig.panel.panel.sendEvent(event)
            }
        }
        try click(whole)
        #expect(pad.heard == whole && rig.said == ["willShow", "rests"], "at rest it is the terminal's")
        for (frames, stillMoving) in [(3, true), (40, true), (40, false)] {
            pad.heard = []
            rig.said = []
            rig.panel.hide(byItself: true)
            rig.frames(frames)
            try click([.leftMouseDown])
            #expect(rig.panel.wantShown && pad.heard.isEmpty && rig.said == ["willHide", "willShow", "keyboard, panel true, edge false"])
            // The button comes up on the way back, or when the panel stands.
            if stillMoving { try click([.leftMouseDragged, .leftMouseUp]) }
            rig.settle()
            if !stillMoving { try click([.leftMouseDragged, .leftMouseUp]) }
            #expect(pad.heard.isEmpty, "\(frames) \(stillMoving): \(pad.heard.map(\.rawValue))")
            try click(whole)
            #expect(pad.heard == whole, "the next one is the terminal's")
        }
        // On its way into the notch it is as ever.
        rig.panel.hide()
        rig.frames(2)
        try click([.leftMouseDown])
        #expect(!rig.panel.wantShown)
    }

    @Test func theEdgeTakesAClick() {
        let rig = Rig()
        defer { rig.close() }
        let edge = rig.edge, inside = CGPoint(x: 6, y: 300), outside = CGPoint(x: 60, y: 300)
        #expect(!edge.canBecomeKey && !edge.canBecomeMain)
        rig.panel.clickEdge()
        #expect(!rig.panel.wantShown, "nothing stands there")
        rig.open()
        rig.leave()
        for phases in [[(.leftMouseDown, inside), (.leftMouseUp, outside)], [(.leftMouseUp, inside)], [(.leftMouseDown, inside)],
                       [(.rightMouseDown, inside), (.rightMouseUp, inside)]] as [[(NSEvent.EventType, CGPoint)]] {
            for (phase, point) in phases { edge.sendMouse(phase, at: point) }
            #expect(!rig.panel.wantShown && rig.panel.isEdgeOut, "\(phases)")
            edge.sendMouse(.leftMouseUp, at: outside)
        }
        rig.said = []
        for phase in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { edge.sendMouse(phase, at: inside) }
        #expect(rig.panel.wantShown && rig.said == ["willShow", "keyboard, panel true, edge false"])
        rig.settle()
        // VoiceOver has one button there, with a name.
        rig.leave()
        let button = edge.contentView
        #expect(button?.accessibilityRole() == .button && button?.accessibilityLabel() == PanelKitStrings.showZembil && button?.toolTip == PanelKitStrings.showZembil)
        #expect(edge.accessibilitySubrole() == .floatingWindow)
        #expect(button?.accessibilityPerformPress() == true && rig.panel.wantShown)
    }

    /// Under the pointer it comes out by 4 pt; the window stays where it is, and the pointer counts as on it for as far as it
    /// is out.
    @Test func underThePointer() async throws {
        for size in [nil, Self.atTheRight] {
            let rig = Rig(size)
            defer { rig.close() }
            rig.open()
            rig.leave()
            let edge = rig.edge, window = edge.frame, content = try #require(edge.contentView)
            /// The tooltip has areas of its own.
            func strip() -> CGRect? {
                let own = content.trackingAreas.filter { $0.owner === content }
                return own.count == 1 ? own.first?.rect : nil
            }
            #expect(strip() == CGRect(x: size == nil ? 0 : 4, y: 0, width: 12, height: window.height))
            edge.sendHover(true)
            #expect(edge.out == 4 && edge.isLit && edge.frame == window && strip() == CGRect(x: 0, y: 0, width: 16, height: window.height))
            await until { !Self.isAnimating(content.layer) }
            #expect(!Self.isAnimating(content.layer))
            edge.sendHover(false)
            #expect(edge.out == 0 && !edge.isLit && edge.frame == window && strip()?.width == 12)
        }
        let still = Rig(still: true)
        defer { still.close() }
        still.open()
        still.leave()
        still.edge.sendHover(true)
        #expect(still.edge.out == 0 && still.edge.isLit)
    }

    static func isAnimating(_ layer: CALayer?) -> Bool {
        guard let layer else { return false }
        return !(layer.animationKeys() ?? []).isEmpty || (layer.sublayers ?? []).contains(where: isAnimating)
    }

    // MARK: when there is none

    @Test func aFullScreenAppGetsNoEdge() {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.isFullScreen = true
        rig.panel.hide(byItself: true)
        #expect(rig.level == .statusBar)
        rig.settle()
        #expect(!rig.panel.isEdgeOut && !rig.edge.isVisible && !rig.panel.isVisible && rig.said == ["willShow", "rests", "willHide", "gone"])
    }

    /// Frame for frame what `hide()` does: raised, into the notch, nothing left.
    @Test(arguments: [false, true]) func withoutTheSetting(still: Bool) {
        func way(byItself: Bool) -> [CGRect] {
            let rig = Rig(still: still)
            defer { rig.close() }
            rig.panel.leavesEdge = false
            rig.open()
            rig.panel.hide(byItself: byItself)
            var frames = [rig.sheet, CGRect(x: rig.level.rawValue, y: 0, width: 0, height: 0)]
            rig.settle {
                frames.append(rig.sheet)
                frames.append(CGRect(x: rig.panel.panel.alphaValue, y: 0, width: 0, height: 0))
                #expect(!rig.edge.isVisible && rig.panel.sheet.plainSheet.isHidden && rig.level == .statusBar)
            }
            rig.panel.leavesEdge = true
            #expect(!rig.panel.isEdgeOut && !rig.edge.isVisible && !rig.panel.isVisible && rig.said == ["willShow", "rests", "willHide", "gone"])
            return frames
        }
        #expect(way(byItself: true) == way(byItself: false))
    }

    // MARK: while it stands

    @Test func whatChangesWhileItStands() {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.leave()
        rig.said = []
        let edge = rig.edge
        /// It stands, at once, where the panel would leave it now.
        func moved(_ side: EdgePlace.Side, _ what: String) {
            let rest = rig.panel.restingRect
            #expect(rig.panel.isEdgeOut && edge.isVisible && edge.alphaValue == 1 && rig.panel.edgeSide == side, "\(what)")
            #expect(edge.frame == CGRect(x: side == .left ? rig.frame.minX : rig.frame.maxX - 16, y: rest.minY, width: 16, height: rest.height), "\(what)")
        }
        moved(.left, "first")
        rig.dock = DockRoom(left: 80)
        rig.displayChanged()
        moved(.right, "the Dock at the left")
        rig.dock = .none
        rig.hiddenDock = .left
        rig.displayChanged()
        moved(.right, "the Dock at the left, hiding")
        rig.hiddenDock = nil
        rig.frame = CGRect(x: -40000, y: -40000, width: 1440, height: 900)
        rig.displayChanged()
        moved(.left, "a smaller display")
        var before = edge.frame
        rig.panel.sizes[.ust] = PanelSize(width: 100, height: 40)
        moved(.left, "another height")
        #expect(edge.frame != before)
        before = edge.frame
        rig.panel.preset = .orta
        moved(.left, "another arrangement")
        #expect(edge.frame != before)
        before = edge.frame
        rig.panel.cellSize = CGSize(width: 11, height: 27)
        moved(.left, "another font size")
        #expect(edge.frame != before)
        rig.panel.sizes[.free] = Self.atTheRight
        rig.panel.preset = .free
        moved(.right, "a panel at the right")
        #expect(!rig.panel.isVisible && rig.said.isEmpty)

        // Moved while the pointer is on it: the pointer is somewhere else then.
        edge.sendHover(true)
        rig.panel.preset = .tam
        #expect(edge.out == 0 && !edge.isLit)

        // Its display goes: it goes with it, at once.
        rig.display = 8
        rig.displayChanged()
        #expect(!rig.panel.isEdgeOut && !edge.isVisible && rig.said.isEmpty)
    }

    /// The Dock is away over an app in full screen, and the edge too. Back on the desktop it has not changed its side.
    @Test func theDockOverAFullScreenApp() {
        let rig = Rig()
        defer { rig.close() }
        rig.dock = DockRoom(left: 80)
        rig.open()
        rig.leave()
        let there = rig.edge.frame
        (rig.dock, rig.isFullScreen) = (.none, true)
        rig.anotherSpace()
        #expect(rig.edge.frame == there)
        rig.isFullScreen = false
        rig.anotherSpace()
        #expect(rig.panel.edgeSide == .left, "the Dock is really gone")
    }

    /// A Dock that hides itself takes no room before and none after it changed its side. The next look at it finds that too,
    /// also if macOS did not tell of a change.
    @Test func aHiddenDockChangesItsSide() {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.leave()
        #expect(rig.panel.edgeSide == .left)
        for (dock, side) in [(.left, .right), (.right, .left), (.left, .right), (nil, .left)] as [(EdgePlace.Side?, EdgePlace.Side)] {
            rig.hiddenDock = dock
            rig.anotherSpace()
            #expect(rig.panel.edgeSide == side && rig.panel.isEdgeOut, "\(String(describing: dock))")
        }
    }

    @Test func theSettingTurnedOff() async {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.leave()
        rig.said = []
        rig.panel.leavesEdge = false
        #expect(!rig.panel.isEdgeOut && rig.edge.isVisible && rig.said.isEmpty)
        rig.panel.clickEdge()
        #expect(!rig.panel.wantShown, "fading it takes no click")
        await until { !rig.edge.isVisible }
        #expect(!rig.edge.isVisible)
        rig.panel.leavesEdge = true
        #expect(!rig.panel.isEdgeOut && !rig.edge.isVisible, "only at the next leaving")
        // One that stands again before the last has faded out stays.
        rig.open()
        rig.leave()
        rig.panel.leavesEdge = false
        rig.panel.leavesEdge = true
        rig.open()
        rig.leave()
        #expect(rig.edge.isVisible && rig.edge.alphaValue == 1)
        let other = NSWindow(contentRect: CGRect(x: -39000, y: -39000, width: 10, height: 10), styleMask: [.borderless], backing: .buffered, defer: false)
        other.isReleasedWhenClosed = false
        var isOver = false // begun after that fade and longer: the fade's end has come by then
        NSAnimationContext.runAnimationGroup { $0.duration = 0.3; other.animator().alphaValue = 0 } completionHandler: { MainActor.assumeIsolated { isOver = true } }
        await until { isOver }
        #expect(rig.panel.isEdgeOut && rig.edge.isVisible && rig.edge.alphaValue == 1)
        other.close()
    }

    @Test func anotherDisplay() {
        let rig = Rig()
        defer { rig.close() }
        rig.open()
        rig.leave()
        let there = rig.edge.frame
        rig.display = 8
        rig.frame = rig.frame.offsetBy(dx: 4000, dy: 0)
        rig.said = []
        rig.panel.show(makeKey: false)
        #expect(!rig.panel.isEdgeOut && rig.edge.isVisible && rig.edge.frame == there, "it fades out where it is")
        #expect(rig.sheet.width <= 200 && abs(rig.sheet.maxY - rig.frame.maxY) < 1 && rig.level == .statusBar, "out of the notch, \(rig.sheet)")
        rig.settle { #expect(rig.panel.sheet.plainSheet.isHidden) }
        #expect(rig.sheet == rig.panel.restingRect && rig.said == ["willShow", "rests"])
        // Its display goes while it slides away: hidden, no edge on another one.
        rig.said = []
        rig.panel.hide(byItself: true)
        rig.frames(10)
        rig.display = 9
        rig.displayChanged()
        #expect(!rig.panel.isVisible && !rig.panel.isMoving && !rig.panel.isEdgeOut && !rig.edge.isVisible && rig.said == ["willHide", "gone"])
    }

    /// Behind the settings window: its edge takes the panel's place there, and the panel comes back there without the keyboard.
    @Test func behindAnotherWindow() {
        let rig = Rig()
        defer { rig.close() }
        let front = NSWindow(contentRect: CGRect(x: -40000, y: -39600, width: 300, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
        front.isReleasedWhenClosed = false
        front.level = .floating
        defer { front.close() }
        rig.open()
        front.orderFrontRegardless()
        rig.expectUnseen([front])
        rig.leave()
        #expect(lastingOrder(of: [front, rig.edge]) { $0 == [front, rig.edge] } == [front, rig.edge])
        rig.said = []
        rig.panel.show(makeKey: false, behind: front)
        #expect(rig.sheet.intersection(rig.frame).width == 12 && rig.said == ["willShow"])
        rig.settle()
        #expect(lastingOrder(of: [front, rig.panel.panel]) { $0 == [front, rig.panel.panel] } == [front, rig.panel.panel])
        #expect(rig.level == .floating && rig.said == ["willShow", "rests"])
    }

    // MARK: how it looks

    @Test func reduceMotion() async {
        let rig = Rig(still: true)
        defer { rig.close() }
        rig.open()
        let home = rig.sheet
        rig.said = []
        rig.panel.hide(byItself: true)
        #expect(rig.level == .floating)
        rig.settle { if rig.panel.isVisible { #expect(rig.sheet == home && rig.panel.sheet.plainSheet.isHidden && !rig.edge.isVisible) } }
        #expect(rig.panel.isEdgeOut && rig.edge.isVisible && rig.edge.alphaValue < 1 && rig.said == ["willHide", "gone"])
        await until { rig.edge.alphaValue == 1 }
        #expect(rig.edge.alphaValue == 1)
        rig.panel.show(makeKey: false)
        #expect(!rig.panel.isEdgeOut && rig.edge.isVisible && rig.panel.panel.alphaValue == 0 && rig.sheet == home && rig.level == .floating)
        rig.settle { #expect(rig.sheet == home) }
        await until { !rig.edge.isVisible }
        #expect(!rig.edge.isVisible && rig.panel.panel.alphaValue == 1 && rig.said == ["willHide", "gone", "willShow", "rests"])

        // Turned round in the middle of a fade it goes on from there, whichever of the two is fading.
        rig.said = []
        rig.panel.hide(byItself: true)
        rig.frames(5)
        let faint = rig.panel.panel.alphaValue
        #expect(faint > 0 && faint < 1)
        rig.panel.show(makeKey: false)
        #expect(rig.panel.panel.alphaValue == faint)
        rig.settle()
        #expect(!rig.panel.isEdgeOut && !rig.edge.isVisible && rig.panel.panel.alphaValue == 1 && rig.said == ["willHide", "willShow", "rests"])
        rig.leave()
        rig.panel.show(makeKey: false)
        rig.frames(5)
        rig.said = []
        rig.panel.hide(byItself: true)
        rig.settle()
        await until { rig.edge.alphaValue == 1 }
        #expect(rig.panel.isEdgeOut && rig.edge.isVisible && rig.edge.alphaValue == 1 && !rig.panel.isVisible && rig.said == ["willHide", "gone"])
        rig.panel.hide()
        #expect(!rig.panel.isEdgeOut)
        await until { !rig.edge.isVisible }
        #expect(!rig.edge.isVisible && rig.said == ["willHide", "gone"])
    }

    /// Turned on or off while the panel leaves, it changes nothing of that way: a strip that has slid there is there, and only a
    /// panel that has faded out leaves an edge that fades in.
    @Test(arguments: [false, true]) func reduceMotionInTheMiddle(still: Bool) {
        let rig = Rig(still: still)
        defer { rig.close() }
        rig.open()
        rig.panel.hide(byItself: true)
        rig.frames(12)
        rig.panel.reduceMotionOverride = !still
        rig.settle { if !rig.panel.isVisible { #expect(rig.edge.isVisible && (rig.edge.alphaValue < 1) == still, "\(rig.edge.alphaValue)") } }
        #expect(rig.panel.isEdgeOut)
        // The Dock comes to the left as well: the panel goes to the other side in the way it left.
        rig.panel.reduceMotionOverride = still
        rig.open()
        let home = rig.sheet
        rig.panel.hide(byItself: true)
        rig.frames(12)
        rig.panel.reduceMotionOverride = !still
        rig.dock = DockRoom(left: 80)
        rig.displayChanged()
        var last = CGRect.zero
        rig.settle { if rig.panel.isVisible { last = rig.sheet } }
        #expect(rig.panel.edgeSide == .right && last.size.height == home.height)
        #expect(still ? last == rig.panel.restingRect : abs(last.minX - (rig.frame.maxX - 12)) < 0.5, "\(last)")
    }

    /// What of the window's making the system answers to: in every space, still in Mission Control, not over a full-screen app,
    /// not hidden with the app; and no window that could be taken for one, or for a click on it. At rest nothing runs.
    @Test func theWindowsRecipe() async throws {
        let rig = Rig()
        defer { rig.close() }
        rig.panel.preset = .tam
        rig.open()
        rig.leave()
        let edge = rig.edge, shade = try #require(edge.childWindows?.first)
        for window in [edge, shade] {
            #expect(window.collectionBehavior == [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone])
            #expect(window.level == .floating && !window.isOpaque && !window.hasShadow && !window.hidesOnDeactivate && !window.isReleasedWhenClosed)
            #expect(!window.canBecomeKey && !window.canBecomeMain && window.animationBehavior == .none && window.styleMask.contains(.nonactivatingPanel))
            #expect(!window.canHide, "or Hide Others in another app takes it away")
            #expect(window.frame.width < rig.frame.width / 4 && rig.frame.contains(window.frame), "\(window.frame)")
        }
        #expect(!edge.ignoresMouseEvents && shade.ignoresMouseEvents && !edge.isMovable && edge.isExcludedFromWindowsMenu && edge.allowsToolTipsWhenApplicationIsInactive)
        await until { !Self.isAnimating(edge.contentView?.layer) && !Self.isAnimating(shade.contentView?.layer) }
        #expect(!Self.isAnimating(edge.contentView?.layer) && !Self.isAnimating(shade.contentView?.layer) && !rig.panel.isMoving)
        func views(_ view: NSView?) -> [NSView] { view.map { [$0] + $0.subviews.flatMap(views) } ?? [] }
        #expect(!views(edge.contentView).contains { $0 is NSVisualEffectView || $0 is NSGlassEffectView })
    }

    /// It wears what the panel wears, at once, also while the panel is away. The backdrop and the opacity are none of its
    /// business: it is always the theme's own colour.
    @Test func itWearsTheTheme() throws {
        let rig = Rig()
        defer { rig.close() }
        rig.panel.sheet.increaseContrastOverride = false
        rig.open()
        rig.leave()
        let strip = rig.edge.frame
        func look() throws -> Picture { try Picture(of: rig.edge, strip) }
        func colour(_ p: Picture) -> [UInt8] { p.pixel(x: 6, y: strip.height / 2 + 60) }
        let dark = try look()
        #expect(colour(dark) == [0x17, 0x17, 0x17, 255])
        #expect(dark.pixel(x: 14, y: strip.height / 2)[3] == 0, "a click beside the strip is the app's below")
        rig.panel.sheet.opacity = 0.4
        rig.panel.sheet.requestedMode = .opaque
        rig.panel.sheet.reduceTransparencyOverride = true
        #expect(try look().bytes == dark.bytes)
        rig.panel.setTheme(PanelTheme(background: 0xFA_FA_F5, isDark: false))
        let light = try look()
        #expect(colour(light) == [0xFA, 0xFA, 0xF5, 255])
        rig.panel.cornerRadius = 14
        let round = try look()
        #expect(light.pixel(x: 11, y: 14)[3] == 0 && round.pixel(x: 11, y: 14)[3] == 255, "the corner is the sheet's")
        rig.panel.sheet.increaseContrastOverride = true
        rig.panel.sheet.rebuildBackdrop() // as when macOS tells of it
        #expect(try look().pixel(x: 6, y: strip.height / 2)[0] < round.pixel(x: 6, y: strip.height / 2)[0], "a stronger grip")
        #expect(rig.panel.isEdgeOut && !rig.panel.isVisible)
    }

    // MARK: the swap

    struct Look: Sendable, CustomTestStringConvertible {
        var mode: BackdropMode, dark: Bool, right: Bool, contrast = false
        var testDescription: String { "\(mode.rawValue) \(dark ? "dark" : "light") \(right ? "right" : "left")\(contrast ? " contrast" : "")" }
        static let all = [BackdropMode.vev, .glass, .opaque].flatMap { mode in [true, false].flatMap { dark in [true, false].map { Look(mode: mode, dark: dark, right: $0) } } }
            + [Look(mode: .vev, dark: true, right: false, contrast: true)]
    }

    /// One window takes the other's place in one frame, so both must show the same: the sheet with its rim and grip, and the
    /// shadow. Whatever the backdrop is.
    @Test(arguments: Look.all) func theSwapIsTheSamePicture(look: Look) throws {
        let red = NSView()
        red.wantsLayer = true
        red.layer?.backgroundColor = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
        let rig = Rig(look.right ? Self.atTheRight : nil, content: red, theme: PanelTheme(background: look.dark ? 0x24_28_31 : 0xFA_FA_F5, isDark: look.dark))
        defer { rig.close() }
        rig.panel.sheet.requestedMode = look.mode
        rig.panel.sheet.opacity = 0.6
        rig.panel.sheet.increaseContrastOverride = look.contrast
        rig.panel.cornerRadius = 26
        rig.open()
        rig.leave()
        let strip = EdgePlace(side: look.right ? .right : .left, sheet: rig.panel.restingRect, screen: rig.frame).visible()
        let around = strip.insetBy(dx: -40, dy: -40).intersection(rig.frame)
        let edge = try Picture(of: rig.edge, strip), shade = try Picture(of: #require(rig.edge.childWindows?.first), around)
        rig.panel.show(makeKey: false)
        #expect(rig.panel.sheet.plainSheet.alphaValue == 1)
        let panel = try Picture(of: rig.panel.panel, strip), shadow = try Picture(of: #require(rig.panel.panel.childWindows?.first), around)

        // The colour, the grip on it and the rim around it are really there.
        let middle = strip.height / 2, grip = edge.pixel(x: 6, y: middle), fill = edge.pixel(x: 6, y: middle + 60)
        #expect(fill == (look.dark ? [0x24, 0x28, 0x31, 255] : [0xFA, 0xFA, 0xF5, 255]))
        #expect(look.dark ? grip[0] > fill[0] + 60 : grip[0] + 60 < fill[0], "\(grip) \(fill)")
        #expect(shade.pixel(x: look.right ? 39.5 : 12, y: around.height / 2)[3] > 40, "the hairline")
        #expect(shade.pixel(x: look.right ? 34 : 17, y: around.height / 2)[3] > 5, "the close shadow")

        let corner = Int(SheetArt.cap(26)) * 2
        for row in 0 ..< edge.height {
            let off = edge.differences(from: panel, row: row)
            #expect(off.count <= (row < corner || row >= edge.height - corner ? 2 : 0), "row \(row): \(off)")
        }
        #expect((0 ..< shade.height).allSatisfy { shade.differences(from: shadow, row: $0).isEmpty })
    }

    /// A font can have a cell of half a point, and the edge stands in whole ones. The sheet has the edge's height all the way,
    /// or the end of the strip would jump at the swap.
    @Test(arguments: [nil, atTheRight], [CGSize(width: 8.5, height: 17.5), CGSize(width: 7.5, height: 16.5)]) func aCellOfHalfPoints(size: PanelSize?, cell: CGSize) {
        let rig = Rig(size)
        defer { rig.close() }
        rig.panel.cellSize = cell
        rig.open()
        let home = rig.sheet
        #expect(rig.panel.restingRect.height != home.height, "or this says nothing")
        func look() { if rig.panel.isVisible { #expect(rig.sheet.minY == home.minY && rig.sheet.height == home.height, "\(rig.sheet)") } }
        rig.panel.hide(byItself: true)
        rig.settle(look)
        #expect(rig.edge.frame.minY == home.minY && rig.edge.frame.height == home.height)
        rig.panel.show(makeKey: false)
        look()
        rig.settle(look)
        #expect(rig.sheet == home)
    }

    /// A window's layers in a part of the display, twice as large as on it.
    struct Picture {
        let width: Int, height: Int
        private(set) var bytes: [UInt8]
        let image: CGImage

        @MainActor init(of window: NSWindow, _ part: CGRect, over plate: CGColor? = nil) throws {
            (width, height) = (Int(part.width) * 2, Int(part.height) * 2)
            let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let view = try #require(window.contentView), layer = try #require(view.layer)
            if let plate {
                context.setFillColor(plate)
                context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            }
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            CATransaction.flush() // the layers get what the views have for them
            context.scaleBy(x: 2, y: 2)
            context.translateBy(x: window.frame.minX - part.minX, y: window.frame.minY - part.minY)
            context.clip(to: view.bounds) // the window cuts what hangs over
            layer.render(in: context)
            image = try #require(context.makeImage())
            bytes = Array(UnsafeRawBufferPointer(start: context.data, count: width * 4 * height))
        }

        /// In points from the lower left corner.
        func pixel(x: CGFloat, y: CGFloat) -> [UInt8] {
            let at = ((height - 1 - Int(y * 2)) * width + Int(x * 2)) * 4
            return Array(bytes[at ..< at + 4])
        }

        /// The pixels of a row that are not the same, give or take the last bit or two.
        func differences(from other: Picture, row: Int) -> [Int] {
            guard width == other.width, height == other.height else { return Array(0 ..< width) }
            return (0 ..< width).filter { x in
                let at = (row * width + x) * 4
                return (at ..< at + 4).contains { abs(Int(bytes[$0]) - Int(other.bytes[$0])) > 2 }
            }
        }
    }
}
