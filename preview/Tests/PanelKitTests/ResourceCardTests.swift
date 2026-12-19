import AppKit
@testable import PanelKit
import LocaleKit
import ResourceKit
import Testing

@Suite struct GaugePlaceTests {
    let load = TabLoad(level: 0.2), heavy = TabLoad(level: 0.7, isHeavy: true)
    func look(selected: Bool = false, hovered: Bool = false, active: Bool = false) -> TabCell.Look {
        var l = TabCell.Look()
        l.selected = selected
        l.hovered = hovered
        l.gaugeActive = active
        return l
    }
    func place(_ width: CGFloat, _ look: TabCell.Look, _ load: TabLoad?, words: CGFloat = 0, waiting: Bool = false, dot: Bool = false) -> GaugePlace? {
        GaugePlace.find(width: width, look: look, load: load, wordsWidth: words, isWaiting: waiting, hasDot: dot)
    }

    @Test func onARoomyTabItKeepsOnePlace() {
        let places = [place(200, look(selected: true), load), place(200, look(hovered: true), load), place(200, look(), heavy), place(200, look(active: true), load)]
        #expect(Set(places.map { $0?.fromRight }) == [39])
        #expect(TabCell.closeZone == GaugePlace.zone.lowerBound)
    }

    @Test func quietTabsOnlyWhenChosenOrPointedAt() {
        #expect(place(200, look(), load) == nil)
        #expect(place(200, look(), nil) == nil)
        #expect(place(200, look(selected: true), load, words: 30) == nil) // "%66" keeps its place
        #expect(place(200, look(selected: true), load, dot: true) == nil)
    }

    @Test func heavyStandsBesideTheWordsButNotBesideWaiting() {
        #expect(place(200, look(), heavy, words: 30)?.trailing == GaugePlace.wordsEnd + 38)
        let tight = place(170, look(), heavy, words: 30)
        #expect(tight?.trailing == GaugePlace.room && tight?.hidesWords == true) // the ring at the left still shows the progress
        #expect(place(200, look(), heavy, words: 58, waiting: true) == nil)
        #expect(place(200, look(active: true), load, words: 30)?.trailing == GaugePlace.wordsEnd + 38) // the card is open: the words stay clear
    }

    @Test func onANarrowTabOnlyAHeavyLoadAndNeverUnderThePointer() {
        #expect(place(140, look(selected: true), load) == nil)
        #expect(place(140, look(), heavy)?.fromRight == 18)
        #expect(place(140, look(hovered: true), heavy) == nil) // the close mark is there
        #expect(place(140, look(), heavy, dot: true) == nil)
        #expect(place(90, look(), heavy) == nil)
        #expect(place(140, look(active: true), load)?.fromRight == 18) // opened from the menu
    }

    @Test func loadsChangeOnlyInVisibleSteps() {
        #expect(TabLoad(level: 0.301) == TabLoad(level: 0.299))
        #expect(TabLoad(level: 0.3) != TabLoad(level: 0.33))
        #expect(TabLoad(level: 3).level == 1)
    }
}

@Suite struct CardIntentTests {
    @Test func restingOpensPassingDoesNot() {
        var i = CardIntent()
        i.pointer(.gauge("a"))
        #expect(i.wish == .open("a") && i.delay == CardIntent.openDelay)
        i.pointer(.elsewhere) // gone before the time is up
        #expect(i.wish == nil && i.tab == nil)
        i.pointer(.gauge("a"))
        i.fire()
        #expect(i.tab == "a" && !i.isPinned)
    }

    @Test func fromTheGaugeToTheCardAndBack() {
        var i = CardIntent()
        i.pointer(.gauge("a"))
        i.fire()
        i.pointer(.elsewhere)
        #expect(i.wish == .close)
        i.pointer(.card)
        #expect(i.wish == nil && i.tab == "a")
        i.pointer(.elsewhere)
        i.fire()
        #expect(i.tab == nil)
    }

    @Test func anOpenCardMovesOnWithoutClosing() {
        var i = CardIntent()
        i.pointer(.gauge("a"))
        i.fire()
        i.pointer(.elsewhere)
        i.pointer(.gauge("b"))
        #expect(i.wish == .open("b") && i.delay == CardIntent.switchDelay)
        i.fire()
        #expect(i.tab == "b")
    }

    @Test func aClickKeepsItUntilTheNextClick() {
        var i = CardIntent()
        i.click("a")
        #expect(i.tab == "a" && i.isPinned)
        i.pointer(.elsewhere)
        i.pointer(.gauge("b"))
        #expect(i.wish == nil && i.tab == "a")
        i.click("b")
        #expect(i.tab == "b" && i.isPinned)
        i.click("b")
        #expect(i.tab == nil && !i.isPinned)
    }

    @Test func aClickOnAPeekKeepsIt() {
        var i = CardIntent()
        i.pointer(.gauge("a"))
        i.fire()
        i.pin()
        i.pointer(.elsewhere)
        #expect(i.wish == nil && i.isPinned)
    }
}

@Suite struct CardPlanTests {
    func resources(cpu: Double? = 0.4, processes: Int = 3, panes: Int = 1, command: Bool = false, unreadable: Int = 0) -> TabResources {
        let top = (0 ..< min(3, processes)).map { ProcessUse(pid: pid_t($0 + 1), name: "p\($0)", cpu: 0.1, memory: 1 << 20) }
        let frames = (0 ..< panes).map { TabResources.Pane("b\($0)", frame: CGRect(x: Double($0) / Double(panes), y: 0, width: 1 / Double(panes), height: 1)) }
        return TabResources(title: "t", openSeconds: 60, command: command ? .init("make", seconds: 3) : nil, panes: panes > 1 ? frames : [],
                            use: TabUse(total: ResourceUse(cpu: cpu, memory: 1 << 20, processes: processes, unreadable: unreadable, top: top), panes: Array(repeating: ResourceUse(), count: panes)))
    }

    @Test func aWaitingShellListsNothing() {
        let plan = CardPlan(resources(cpu: 0, processes: 1))
        #expect(plan.processes == 0 && plan.paneRows == 0 && !plan.hasCommand)
        #expect(plan.height < 180)
    }

    @Test func aBusyTabListsItsDearest() {
        let plan = CardPlan(resources(command: true))
        #expect(plan.processes == 3 && plan.hasCommand)
        #expect(plan.height > CardPlan(resources()).height)
    }

    @Test func manyPanesShareTheLastLine() {
        let plan = CardPlan(resources(panes: 8))
        #expect(plan.panes == 5 && plan.morePanes == 3 && plan.paneRows == 6)
        #expect(CardPlan(resources(panes: 6)).morePanes == 0)
        #expect(!CardPlan(resources(panes: 3, command: true)).hasCommand) // each pane says its own
    }

    @Test func itFitsAndOnlyGrowsWhileOpen() {
        let small = CardPlan(resources(panes: 8), room: 260)
        #expect(small.height <= 260)
        #expect(small.processes == 0 || small.paneRows < 6)
        let before = CardPlan(resources(processes: 3))
        #expect(CardPlan(resources(processes: 2), before: before).processes == 3)
        #expect(CardPlan(resources(processes: 2)).processes == 2)
    }

    @Test func whatCannotBeMeasuredIsSaid() {
        #expect(CardPlan(resources(unreadable: 1)).hasNote)
        #expect(!CardPlan(resources()).hasNote)
    }
}

@Suite struct LoadCurveTests {
    @Test func quietLooksQuiet() {
        #expect(LoadCurve.ceiling([LoadPoint(time: 100, seconds: 1, cpu: 0.05)], now: 100) == 1)
        #expect(LoadCurve.ceiling([LoadPoint(time: 100, seconds: 1, cpu: 2.5)], now: 100) == 4)
        #expect(LoadCurve.ceiling([LoadPoint(time: 10, seconds: 1, cpu: 9), LoadPoint(time: 100, seconds: 1, cpu: 0.5)], now: 100) == 1) // older than a minute
    }

    @Test func timeRunsFromLeftToRight() {
        let h = [LoadPoint(time: 70, seconds: 5, cpu: 0.5), LoadPoint(time: 100, seconds: 30, cpu: 1)]
        let p = LoadCurve.points(h, now: 100, size: CGSize(width: 60, height: 10), ceiling: 1)
        #expect(p.map { ($0.x * 100).rounded() / 100 } == [25, 30, 30.5, 60]) // the start, then a flat piece for the time nobody looked
        #expect(p.map { ($0.y * 100).rounded() / 100 } == [5, 5, 10, 10])
    }

    @Test func theRoundLineStaysInsideWhatWasMeasured() {
        let p = [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 40), CGPoint(x: 11, y: 0), CGPoint(x: 30, y: 40), CGPoint(x: 31, y: 40)]
        let box = LoadCurve.path(p).boundingBoxOfPath
        #expect(box.minY >= -0.01 && box.maxY <= 40.01)
    }

    @Test func nearNeighboursKeepTheirPlaces() {
        let a = ProcessUse(pid: 1, name: "a", cpu: 0.30, memory: 0), b = ProcessUse(pid: 2, name: "b", cpu: 0.32, memory: 0), c = ProcessUse(pid: 3, name: "c", cpu: 0.9, memory: 0)
        #expect(ProcessOrder.settle([b, a], after: [1, 2]).map(\.pid) == [1, 2])
        #expect(ProcessOrder.settle([c, a], after: [1, 3]).map(\.pid) == [3, 1])
        #expect(ProcessOrder.settle([b, a, c], after: []).map(\.pid) == [2, 1, 3])
    }
}

/// The strip and the card as a user drives them, in a window that is never shown.
/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.language("tr")) struct ResourceCardTests {
    @MainActor final class Rig {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        var strip: TabStripView { chrome.tabStrip }
        var selected: [Int] = [], cards: [String] = []

        init(_ count: Int = 4) {
            window.isReleasedWhenClosed = false
            window.contentView = chrome
            chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
            chrome.layoutSubtreeIfNeeded()
            strip.onSelect = { [unowned self] in selected.append($0) }
            chrome.onResourceCard = { [unowned self] in cards.append($0 ?? "-") }
            chrome.resources = { id in
                TabResources(title: id, openSeconds: 100, use: TabUse(total: ResourceUse(cpu: 0.4, memory: 1 << 30, processes: 2, top: [ProcessUse(pid: 1, name: "node", cpu: 0.4, memory: 1 << 30)])))
            }
            strip.update((0 ..< count).map { TabItem("sekme \($0)", id: "t\($0)") }, selected: 0)
            strip.show(loads: Dictionary(uniqueKeysWithValues: (0 ..< count).map { ("t\($0)", TabLoad(level: 0.3, spoken: "CPU yüzde 40")) }))
            chrome.layoutSubtreeIfNeeded()
        }

        /// Points from the top left corner. The tabs are 212 pt wide and start at 11.
        func send(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat = 26) {
            if type == .mouseExited {
                return strip.mouseExited(with: NSEvent.enterExitEvent(with: .mouseExited, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                                                      context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)!)
            }
            let e = NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: 520 - y), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                       context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            switch type {
            case .mouseMoved: strip.mouseMoved(with: e)
            case .leftMouseDown: strip.mouseDown(with: e)
            default: strip.mouseUp(with: e)
            }
        }

        func click(_ x: CGFloat, _ y: CGFloat = 26) {
            send(.mouseMoved, x, y)
            send(.leftMouseDown, x, y)
            send(.leftMouseUp, x, y)
        }

        /// Middle of the gauge of tab `i`.
        func gauge(_ i: Int) -> CGFloat { 8 + 3 + CGFloat(i + 1) * 212 - 39 }
        var state: [String: Any] { chrome.debugState["card"] as? [String: Any] ?? [:] }
    }

    @Test func theSelectedTabShowsItsGaugeAndOthersOnlyWhenHeavy() throws {
        let r = Rig()
        let gauges = try #require((r.chrome.debugState["strip"] as? [String: Any])?["gauges"] as? [String])
        #expect(gauges == ["0.3", "-", "-", "-"])
        r.strip.show(loads: ["t0": TabLoad(level: 0.3), "t2": TabLoad(level: 0.7, isHeavy: true)])
        let after = try #require((r.chrome.debugState["strip"] as? [String: Any])?["gauges"] as? [String])
        #expect(after == ["0.3", "-", "0.7!", "-"])
    }

    @Test func aClickOnTheGaugeOpensTheCardAndDoesNotChooseTheTab() {
        let r = Rig()
        r.click(r.gauge(2))
        #expect(r.selected.isEmpty)
        #expect(r.chrome.isResourceCardOpen)
        #expect(r.state["tab"] as? String == "t2" && r.state["pinned"] as? Bool == true)
        #expect(r.cards == ["t2"])
        // It grows below its gauge.
        let frame = r.state["frame"] as? [Double] ?? []
        #expect(frame.count == 4 && frame[1] == 52 && abs(frame[0] + frame[2] / 2 - Double(r.gauge(2))) < 1)
        r.click(r.gauge(2))
        #expect(!r.chrome.isResourceCardOpen && r.cards == ["t2", "-"])
    }

    @Test func onlyTheDialOpensTheCardTheRestOfTheTabChoosesIt() {
        let r = Rig()
        r.click(r.gauge(2) + 8) // near its edge
        #expect(r.chrome.isResourceCardOpen && r.selected.isEmpty)
        r.chrome.closeResources(animated: false)
        r.click(r.gauge(2) - 11) // right of the title, where the zone of the gauge once began
        #expect(r.selected == [2] && !r.chrome.isResourceCardOpen)
        r.click(r.gauge(1), 26 - 15) // above the dial
        r.click(r.gauge(3), 26 + 15) // below it
        #expect(r.selected == [2, 1, 3] && !r.chrome.isResourceCardOpen && r.cards == ["t2", "-"])
    }

    @Test func theTabsTipDoesNotComeWithTheCard() async throws {
        let r = Rig()
        r.send(.mouseMoved, r.gauge(1))
        try await Task.sleep(for: .seconds(0.75))
        #expect(r.chrome.isResourceCardOpen)
        #expect(r.chrome.debugState["tip"] as? String == "-")
        r.send(.mouseExited, 0, 0)
        try await Task.sleep(for: .seconds(0.4))
        #expect(!r.chrome.isResourceCardOpen)
    }

    /// The rest on a gauge counts from the pointer's arrival, not from the moment the main thread is free to start the
    /// count: a busy main thread (other tests, a heavy layout) does not add its own time to the delay.
    private static func keepBusy(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    @Test func theRestCountsFromThePointerNotFromABusyMainThread() async throws {
        let r = Rig()
        r.send(.mouseMoved, r.gauge(1))
        Self.keepBusy(CardIntent.openDelay + 0.1) // nothing else runs on the main thread meanwhile
        #expect(!r.chrome.isResourceCardOpen)
        try await Task.sleep(for: .seconds(0.05))
        #expect(r.chrome.isResourceCardOpen)
        #expect(r.cards == ["t1"])
    }

    @Test func crossingTheStripOpensNothing() async throws {
        let r = Rig()
        for x in stride(from: CGFloat(20), through: 800, by: 12) { r.send(.mouseMoved, x); try await Task.sleep(for: .milliseconds(4)) }
        r.send(.mouseExited, 0, 0)
        try await Task.sleep(for: .seconds(0.4))
        #expect(r.cards.isEmpty)
    }

    @Test func escAndAClickOutsideClose() {
        let r = Rig()
        r.chrome.showResources(of: "t1")
        #expect(r.chrome.isResourceCardOpen)
        let esc = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                                   characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53)!
        #expect(r.chrome.handleKey(esc))
        #expect(!r.chrome.isResourceCardOpen)
        #expect(!r.chrome.handleKey(esc)) // the next one is the terminal's
        r.chrome.showResources(of: "t1")
        r.chrome.card.closeFor(click: CGPoint(x: Double(r.gauge(1)), y: 494))
        #expect(r.chrome.isResourceCardOpen) // its own gauge
        r.chrome.card.closeFor(click: CGPoint(x: 900, y: 200))
        #expect(!r.chrome.isResourceCardOpen)
    }

    @Test func aTabThatGoesTakesItsCard() {
        let r = Rig()
        r.chrome.showResources(of: "t3")
        r.strip.update(Array(r.strip.tabs.prefix(3)), selected: 0)
        #expect(!r.chrome.isResourceCardOpen)
    }

    @Test func aDragTakesTheCardAway() {
        let r = Rig()
        r.chrome.showResources(of: "t0")
        r.send(.leftMouseDown, 100)
        let e = NSEvent.mouseEvent(with: .leftMouseDragged, location: CGPoint(x: 160, y: 494), modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber,
                                   context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        r.strip.mouseDragged(with: e)
        #expect(r.strip.isDragging && !r.chrome.isResourceCardOpen)
    }

    @Test func voiceOverFindsTheGaugeWithItsValue() throws {
        let r = Rig()
        let children = try #require(r.strip.accessibilityChildren())
        let gauge = try #require(children.compactMap { $0 as? GaugeElement }.first)
        #expect(children.count == 8) // every tab with numbers, also where its gauge does not show
        #expect(gauge.accessibilityValue() as? String == "CPU yüzde 40")
        #expect(gauge.accessibilityLabel() == "Kaynaklar, sekme 0")
        #expect(gauge.accessibilityPerformPress())
        #expect(r.chrome.isResourceCardOpen)
    }

    /// A client asks for the children first and reads them afterwards: each must still be there, and the same.
    @Test func voiceOverKeepsOneGaugeElementPerTab() throws {
        let r = Rig()
        func gauges() throws -> [GaugeElement] { try #require(r.strip.accessibilityChildren()).compactMap { $0 as? GaugeElement } }
        let first = try gauges(), again = try gauges()
        #expect(first.count == 4 && again.count == 4)
        #expect(zip(first, again).allSatisfy { $0 === $1 })
        #expect(first.map { $0.accessibilityRole() } == Array(repeating: .button, count: 4))
        #expect(first.allSatisfy { $0.isAccessibilityElement() && ($0.accessibilityParent() as AnyObject?) === r.strip })
        // Where the dial stands once it shows, also on a tab that does not show it now.
        let frame = first[2].accessibilityFrame()
        #expect(frame.width == LoadGauge.size && abs(frame.midX - r.window.convertToScreen(CGRect(x: r.gauge(2), y: 0, width: 0, height: 0)).minX) < 1, "\(frame)")

        // New numbers and a new name: the element that was handed out says them.
        r.strip.show(loads: ["t1": TabLoad(level: 0.5, spoken: "CPU yüzde 90"), "t3": TabLoad(level: 0.3, spoken: "CPU yüzde 40")])
        var items = r.strip.tabs
        items[1].title = "derleme"
        r.strip.update(items, selected: 0)
        #expect(try gauges().map(ObjectIdentifier.init) == [first[1], first[3]].map(ObjectIdentifier.init))
        #expect(first[1].accessibilityValue() as? String == "CPU yüzde 90")
        #expect(first[1].accessibilityLabel() == "Kaynaklar, derleme")
        #expect(first[0].accessibilityValue() == nil && !first[0].accessibilityPerformPress()) // no numbers now

        // A closed tab takes its element along; one kept from before says nothing and opens nothing.
        r.strip.update(items.filter { $0.id != "t1" }, selected: 0)
        #expect(try gauges().map(ObjectIdentifier.init) == [ObjectIdentifier(first[3])])
        #expect(first[1].accessibilityLabel() == nil && !first[1].accessibilityPerformPress())
        #expect(!r.chrome.isResourceCardOpen)
        #expect(first[3].accessibilityPerformPress() && r.chrome.isResourceCardOpen && r.cards == ["t3"])
    }

    @Test func aNarrowTabsCardOpensFromTheMenu() {
        let r = Rig(9)
        #expect(r.strip.layoutInfo.tabWidth < GaugePlace.roomy)
        r.chrome.showResources(of: "t4")
        #expect(r.chrome.isResourceCardOpen)
        let gauges = (r.chrome.debugState["strip"] as? [String: Any])?["gauges"] as? [String]
        #expect(gauges?[4] == "0.3")
    }

    @Test func newNumbersGrowTheCardButNeverShrinkIt() throws {
        let r = Rig()
        var processes = 3
        r.chrome.resources = { id in
            let top = (0 ..< processes).map { ProcessUse(pid: pid_t($0 + 1), name: "p\($0)", cpu: 0.3, memory: 1 << 20) }
            return TabResources(title: id, openSeconds: 1, use: TabUse(total: ResourceUse(cpu: 0.9, memory: 1 << 20, processes: processes, top: top)))
        }
        r.chrome.showResources(of: "t0")
        let tall = try #require((r.state["frame"] as? [Double])?.last)
        processes = 2
        r.chrome.resourcesChanged()
        #expect((r.state["frame"] as? [Double])?.last == tall)
    }
}

/// Words that would be cut, and words that would touch the gauge.
/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.language("tr")) struct ResourceWordsRoomTests {
    func card(cores: Double) -> ResourceCardView {
        let use = TabUse(total: ResourceUse(cpu: cores, memory: 6 << 30, processes: 40), isHeavy: cores > 1)
        return ResourceCardView(TabResources(title: "make -j", openSeconds: 70, use: use), style: ChromeStyle(dark: true, increaseContrast: false), room: 600)
    }

    func caption(_ card: ResourceCardView) throws -> NSTextField {
        try #require(card.subviews.compactMap { $0 as? NSTextField }.first { $0.stringValue.hasPrefix("CPU") })
    }

    @Test func theCardIsOneSentenceForVoiceOver() {
        let view = card(cores: 2.4)
        #expect(view.accessibilityChildren()?.isEmpty == true)
        #expect(view.accessibilityRole() == .staticText && (view.accessibilityValue() as? String)?.hasPrefix("CPU %240") == true)
    }

    @Test func theCoresUnderTheBigFigureAreNeverCut() throws {
        for cores in [2.0, 9.6, 12.4, 16, 20, 32, 64] {
            let field = try caption(card(cores: cores))
            // A label draws its text 2 pt inside its frame on either side.
            #expect(ceil(field.attributedStringValue.size().width) <= field.frame.width - 4, "\(field.stringValue)")
            #expect((field.font?.pointSize ?? 0) >= 9.5)
        }
        #expect(try caption(card(cores: 2)).font?.pointSize == 11.5) // only shrinks where it must
        #expect(try caption(card(cores: 0.4)).stringValue == "CPU")
    }

    @Test func wordsBesideTheGaugeStayClearOfItsDisc() throws {
        let style = ChromeStyle(dark: true, increaseContrast: false)
        var checked = 0
        for item in [TabItem("vitest", accessory: .waiting("bekliyor")), TabItem("cargo build", accessory: .progress(0.66))] {
            for width in stride(from: CGFloat(168), through: 420, by: 4) {
                for active in [true, false] {
                    var look = TabCell.Look()
                    look.hovered = !active
                    look.gaugeHovered = !active
                    look.gaugeActive = active
                    let cell = TabCell()
                    cell.frame = CGRect(x: 0, y: 0, width: width, height: 30)
                    cell.show(load: TabLoad(level: 0.7, isHeavy: true))
                    cell.show(item, look: look, style: style, animated: false)
                    let layers = cell.layer?.sublayers ?? []
                    let gauge = try #require(layers.compactMap { $0 as? LoadGauge }.first)
                    let words = try #require(layers.compactMap { $0 as? CATextLayer }.first { $0.string as? String == item.trailing })
                    guard words.opacity > 0, gauge.opacity > 0 else { continue }
                    #expect(words.frame.maxX <= gauge.position.x - LoadGauge.discRadius - 5, "\(item.trailing) \(width)")
                    checked += 1
                }
            }
        }
        #expect(checked > 50)
    }
}

/// The gauge in its states, enlarged, for the eye: ZEMBIL_GAUGE_ART=/path/out.png swift test --filter gaugeArt
@MainActor @Suite struct GaugeArt {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZEMBIL_GAUGE_ART"] != nil)) func gaugeArt() throws {
        let scale: CGFloat = 4, cellSize = CGSize(width: 200, height: 30)
        struct State { var item: TabItem; var look: TabCell.Look; var load: TabLoad; var width: CGFloat = 200 }
        func look(_ f: (inout TabCell.Look) -> Void) -> TabCell.Look { var l = TabCell.Look(); f(&l); return l }
        let states = [
            State(item: TabItem("katalog"), look: look { $0.selected = true }, load: TabLoad(level: 0.04)),
            State(item: TabItem("pnpm test"), look: look { $0.selected = true }, load: TabLoad(level: 0.42)),
            State(item: TabItem("pnpm dev"), look: look { $0.hovered = true }, load: TabLoad(level: 0.3)),
            State(item: TabItem("pnpm dev"), look: look { $0.hovered = true; $0.gaugeHovered = true }, load: TabLoad(level: 0.3)),
            State(item: TabItem("cargo build", accessory: .progress(0.66)), look: TabCell.Look(), load: TabLoad(level: 0.84, isHeavy: true)),
            State(item: TabItem("cargo build"), look: TabCell.Look(), load: TabLoad(level: 0.84, isHeavy: true), width: 140),
        ]
        let rows = [true, false]
        let size = CGSize(width: cellSize.width * CGFloat(states.count) + 10 * CGFloat(states.count + 1), height: (cellSize.height + 10) * CGFloat(rows.count) + 10)
        let context = try #require(CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.scaleBy(x: scale, y: scale)
        for (r, dark) in rows.enumerated() {
            let style = ChromeStyle(dark: dark, increaseContrast: false)
            context.setFillColor(NSColor(white: dark ? 0.16 : 0.93, alpha: 1).cgColor)
            context.fill(CGRect(x: 0, y: CGFloat(rows.count - 1 - r) * (cellSize.height + 10), width: size.width, height: cellSize.height + 20))
            for (i, state) in states.enumerated() {
                let cell = TabCell()
                cell.setScale(scale)
                cell.frame = CGRect(origin: .zero, size: CGSize(width: state.width, height: cellSize.height))
                cell.show(load: state.load)
                cell.show(state.item, look: state.look, style: style, animated: false)
                let lens = CALayer()
                lens.frame = cell.bounds
                lens.cornerRadius = 15
                lens.backgroundColor = (state.look.selected ? style.lensFill : NSColor.clear).cgColor
                context.saveGState()
                context.translateBy(x: 10 + CGFloat(i) * (cellSize.width + 10), y: 10 + CGFloat(rows.count - 1 - r) * (cellSize.height + 10))
                lens.render(in: context)
                cell.layer?.render(in: context)
                context.restoreGState()
            }
        }
        let image = try #require(context.makeImage())
        let data = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
        try data.write(to: URL(fileURLWithPath: ProcessInfo.processInfo.environment["ZEMBIL_GAUGE_ART"]!))
    }
}

@MainActor @Suite(.language("en")) struct ResourceCardEnglishTests {
    private func card(cores: Double, unreadable: Int = 0) -> ResourceCardView {
        let use = TabUse(total: ResourceUse(cpu: cores, memory: 2 << 30, processes: 3, unreadable: unreadable), isHeavy: cores > 1)
        return ResourceCardView(TabResources(title: "make -j", openSeconds: 70, use: use), style: ChromeStyle(dark: true, increaseContrast: false), room: 600)
    }

    @Test func theCardSpeaksEnglishAndNothingIsCut() throws {
        let view = card(cores: 12.4, unreadable: 2)
        #expect((view.accessibilityValue() as? String)?.hasPrefix("CPU 1,240%") == true)
        let fields = view.subviews.compactMap { $0 as? NSTextField }
        let caption = try #require(fields.first { $0.stringValue.hasPrefix("CPU") })
        #expect(caption.stringValue == "CPU · 12 cores")
        #expect(ceil(caption.attributedStringValue.size().width) <= caption.frame.width - 4)
        for word in ["Memory", "Processes", "GPU"] {
            guard let field = fields.first(where: { $0.stringValue == word }) else { continue }
            #expect(ceil(field.attributedStringValue.size().width) <= field.frame.width - 4, "\(word)")
        }
        #expect(fields.contains { $0.stringValue == "2 processes run as administrator and are not counted." })
        #expect(fields.contains { $0.stringValue == "Opened 1 min ago" })
    }
}

@MainActor @Suite struct ResourceCardFigureTests {
    /// Ten busy cores make a four-digit percentage with a group separator in both languages; it is never cut.
    @Test(arguments: ["tr", "en", "de"]) func theBigFigureFitsInEveryLanguage(code: String) throws {
        try LanguageScope.$code.withValue(code) {
            for cores in [0.42, 9.96, 12.4, 15.9] {
                let use = TabUse(total: ResourceUse(cpu: cores, memory: 6 << 30, processes: 40), isHeavy: cores > 1)
                let view = ResourceCardView(TabResources(title: "make -j", openSeconds: 70, use: use), style: ChromeStyle(dark: true, increaseContrast: false), room: 600)
                let big = try #require(view.subviews.compactMap { $0 as? NSTextField }.first { $0.attributedStringValue.string.contains("%") && $0.frame.minY < 90 })
                #expect(ceil(big.attributedStringValue.size().width) <= big.frame.width - 4, "\(code) \(big.stringValue)")
            }
        }
    }
}
