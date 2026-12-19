import AppKit
import ResourceKit
import Testing
@testable import PanelKit

/// Where the tab titles (feat/v2-titles) meet the resource gauge (feat/v2-resources) in one tab. The window is never shown.
/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.language("tr")) struct TabSeamTests {
    @MainActor final class Rig {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1180, height: 520), styleMask: .borderless, backing: .buffered, defer: true)
        let chrome = ChromeView(dark: true)
        var strip: TabStripView { chrome.tabStrip }
        var names: [String] = [], selected: [Int] = []

        /// Four tabs of 212 pt from x = 11; tab 1 carries `item`.
        init(_ item: TabItem? = nil, loads: Bool = true) {
            window.isReleasedWhenClosed = false
            window.contentView = chrome
            chrome.frame = CGRect(x: 0, y: 0, width: 1180, height: 520)
            chrome.layoutSubtreeIfNeeded()
            strip.onSelect = { [unowned self] in selected.append($0) }
            strip.onRename = { [unowned self] in names.append("\($0)=\($1 ?? "-")") }
            chrome.resources = { id in
                TabResources(title: id, openSeconds: 100, use: TabUse(total: ResourceUse(cpu: 0.4, memory: 1 << 30, processes: 2, top: [])))
            }
            var items = (0 ..< 4).map { TabItem("sekme \($0)", id: "t\($0)") }
            if let item { items[1] = item }
            strip.update(items, selected: 0)
            if loads { showLoads() }
            chrome.layoutSubtreeIfNeeded()
        }

        func showLoads() {
            strip.show(loads: Dictionary(uniqueKeysWithValues: (0 ..< 4).map { ("t\($0)", TabLoad(level: 0.3, spoken: "CPU yüzde 40")) }))
        }

        func send(_ type: NSEvent.EventType, _ x: CGFloat, count: Int = 1) {
            let e = NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: 520 - 26), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                       context: nil, eventNumber: 0, clickCount: count, pressure: 1)!
            switch type {
            case .mouseMoved: strip.mouseMoved(with: e)
            case .leftMouseDown: strip.mouseDown(with: e)
            default: strip.mouseUp(with: e)
            }
        }

        func click(_ x: CGFloat, count: Int = 1) {
            send(.mouseMoved, x)
            send(.leftMouseDown, x, count: count)
            send(.leftMouseUp, x, count: count)
        }

        /// Middle of the gauge of tab `i`, and a point on its title.
        func gauge(_ i: Int) -> CGFloat { 8 + 3 + CGFloat(i + 1) * 212 - 39 }
        func title(_ i: Int) -> CGFloat { 11 + CGFloat(i) * 212 + 60 }
        var stripState: [String: Any] { chrome.debugState["strip"] as? [String: Any] ?? [:] }
        var shown: [String] { stripState["shown"] as? [String] ?? [] }
        var gauges: [String] { stripState["gauges"] as? [String] ?? [] }
    }

    private static let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
    private static func width(_ s: String) -> CGFloat { ceil((s as NSString).size(withAttributes: [.font: font]).width) + 1 }

    /// A title that fits a 212 pt tab beside the close mark but not beside the gauge.
    private static var between: String {
        let rest = 212 - TabCell.titleX - TabCell.closeZone, withGauge = 212 - TabCell.titleX - GaugePlace.room
        var s = "a"
        while width(s) <= withGauge { s += "a" }
        precondition(width(s) <= rest)
        return s
    }

    @Test func theTitleLeavesTheGaugeItsRoomAndStaysUnderThePointer() {
        var item = TabItem(Self.between, id: "t1")
        item.shorter = ["kısa"]
        let r = Rig(item, loads: false)
        // Without numbers there is no gauge, and the long form fits.
        #expect(r.shown[1] == Self.between)
        r.showLoads()
        #expect(r.shown[1] == "kısa")
        #expect(r.gauges[1] == "-")
        // The pointer brings the gauge; the words stay.
        r.send(.mouseMoved, r.title(1))
        #expect(r.gauges[1] == "0.3")
        #expect(r.shown[1] == "kısa")
        // Chosen: the gauge stays, the words too.
        r.strip.update(r.strip.tabs, selected: 1)
        r.send(.mouseMoved, 1170)
        #expect(r.gauges[1] == "0.3" && r.shown[1] == "kısa")
    }

    /// In every state that comes by itself or with the pointer, the title has at least the room its words were chosen for.
    /// One cell per width, and the main actor is given back between them: other tests wait on it with timers.
    @Test func theRoomAtRestIsNeverMoreThanTheRoomInAnyLook() async {
        let style = ChromeStyle(dark: true, increaseContrast: false)
        let accessories: [TabItem.Accessory] = [.none, .unread, .progress(0.66), .waiting("bekliyor"), .text("12 dk 40 sn")]
        let loads: [TabLoad?] = [nil, TabLoad(level: 0.3), TabLoad(level: 0.7, isHeavy: true)]
        var checked = 0
        for width in [90.0, 128, 160, 168, 212, 320] as [CGFloat] {
            await Task.yield()
            let cell = TabCell()
            cell.frame = CGRect(x: 0, y: 0, width: width, height: 36)
            cell.restWidth = width
            for accessory in accessories {
                for panes in [1, 2] {
                    for load in loads {
                        for (selected, hovered) in [(false, false), (true, false), (false, true), (true, true)] {
                            var look = TabCell.Look()
                            look.selected = selected
                            look.hovered = hovered
                            cell.show(load: load)
                            cell.show(TabItem("başlık", accessory: accessory, id: "a", paneCount: panes), look: look, style: style, animated: false)
                            #expect(cell.titleRoom + 0.5 >= cell.restRoom, "width \(width) \(accessory) panes \(panes) load \(String(describing: load)) selected \(selected) hovered \(hovered)")
                            checked += 1
                        }
                    }
                }
            }
        }
        #expect(checked == 720)
    }

    @Test func aHeavyLoadBesideTheWordsIsCountedAtRest() {
        let heavy = TabLoad(level: 0.7, isHeavy: true)
        #expect(GaugePlace.restTrailing(width: 212, load: nil, wordsWidth: 30, isWaiting: false) == 0)
        #expect(GaugePlace.restTrailing(width: 212, load: TabLoad(level: 0.3), wordsWidth: 30, isWaiting: false) == GaugePlace.room)
        // The words end clear of the dial's disc (`wordsEnd`), as `find` puts them.
        #expect(GaugePlace.restTrailing(width: 212, load: heavy, wordsWidth: 30, isWaiting: false) == GaugePlace.wordsEnd + 38)
        // "bekliyor" wins over the load; a title that would get too little loses the words instead.
        #expect(GaugePlace.restTrailing(width: 212, load: heavy, wordsWidth: 30, isWaiting: true) == GaugePlace.room)
        #expect(GaugePlace.restTrailing(width: 170, load: heavy, wordsWidth: 60, isWaiting: false) == GaugePlace.room)
        // Narrow tabs: only a heavy load stands where the dot would.
        #expect(GaugePlace.restTrailing(width: 140, load: heavy, wordsWidth: 0, isWaiting: false) == 30)
        #expect(GaugePlace.restTrailing(width: 140, load: TabLoad(level: 0.3), wordsWidth: 0, isWaiting: false) == 0)
    }

    /// The title is chosen for the room a heavy gauge beside the words leaves (`restTrailing`), and the gauge then takes
    /// exactly that (`find`): with words ending at `wordsEnd` instead of at the gauge's room, the two must move together.
    @Test func theRoomAtRestBesideTheWordsIsTheRoomTheGaugeTakes() {
        let heavy = TabLoad(level: 0.7, isHeavy: true)
        var checked = 0
        for width in stride(from: GaugePlace.roomy, through: 420, by: 2) {
            for words in [12, 24, 30, 45, 60, 80] as [CGFloat] {
                guard let place = GaugePlace.find(width: width, look: TabCell.Look(), load: heavy, wordsWidth: words, isWaiting: false, hasDot: false),
                      !place.hidesWords else { continue }
                #expect(GaugePlace.restTrailing(width: width, load: heavy, wordsWidth: words, isWaiting: false) == place.trailing, "width \(width) words \(words)")
                checked += 1
            }
        }
        #expect(checked > 300)
        // In a cell: the words of a heavy tab stand where `find` says, and the title is not chosen for more than it gets.
        let style = ChromeStyle(dark: true, increaseContrast: false)
        for width in [212, 260, 320] as [CGFloat] {
            let cell = TabCell()
            cell.frame = CGRect(x: 0, y: 0, width: width, height: 36)
            cell.restWidth = width
            cell.show(load: heavy)
            cell.show(TabItem("başlık", accessory: .progress(0.66), id: "a"), look: TabCell.Look(), style: style, animated: false)
            #expect(cell.gaugePlace?.hidesWords == false)
            #expect(abs(cell.titleRoom - cell.restRoom) < 0.5, "width \(width): \(cell.titleRoom) at rest \(cell.restRoom)")
        }
    }

    /// The name field's glass is the field (titles) also where the gauge stood (resources): a click there places the caret,
    /// neither ends the naming nor reaches the strip, where it would open the card.
    @Test func theNameFieldsGlassCoversTheGaugesPlace() throws {
        let r = Rig()
        r.strip.beginRename(at: 1)
        let parent = try #require(r.strip.superview)
        func hit(_ x: CGFloat) -> NSView? { r.strip.hitTest(parent.convert(CGPoint(x: x, y: 520 - 26), from: nil)) }
        #expect(r.strip.isInName(CGPoint(x: r.gauge(1), y: 520 - 26)))
        let field = try #require(hit(r.gauge(1)))
        #expect(field !== r.strip)
        // Another tab's gauge is still the strip's.
        #expect(!r.strip.isInName(CGPoint(x: r.gauge(2), y: 520 - 26)))
        #expect(hit(r.gauge(2)) === r.strip)
        #expect(!r.chrome.isResourceCardOpen && r.strip.isRenaming)
        r.strip.endRename(keep: false)
        #expect(hit(r.gauge(1)) === r.strip)
    }

    /// VoiceOver: the tab being named offers its name field, not its gauge, and a gauge element kept from before opens no
    /// card over the field. Afterwards the same element is back.
    @Test func voiceOverFindsTheNameFieldWhereTheGaugeWas() throws {
        let r = Rig()
        func children() -> [Any] { r.strip.accessibilityChildren() ?? [] }
        let gauge = try #require(children().compactMap { $0 as? GaugeElement }.first { $0.accessibilityLabel() == "Kaynaklar, sekme 1" })
        r.strip.beginRename(at: 1)
        let during = children()
        #expect(!during.contains { ($0 as? GaugeElement) === gauge })
        #expect(during.contains { ($0 as? NSTextField)?.accessibilityLabel() == "Sekmenin adı" })
        #expect(during.compactMap { $0 as? GaugeElement }.count == 3)
        #expect(gauge.accessibilityLabel() == nil && !gauge.accessibilityPerformPress())
        #expect(!r.chrome.isResourceCardOpen)
        r.strip.endRename(keep: false)
        let after = children()
        #expect(after.contains { ($0 as? GaugeElement) === gauge })
        #expect(!after.contains { $0 is NSTextField })
        #expect(gauge.accessibilityPerformPress() && r.chrome.isResourceCardOpen)
    }

    @Test func aDoubleClickOnTheGaugeNamesNothing() {
        let r = Rig()
        r.click(r.gauge(1))
        r.click(r.gauge(1), count: 2)
        #expect(!r.strip.isRenaming)
        // Half on the title, half on the gauge, in either order: no name either, also after an earlier click on the title.
        r.click(r.title(2))
        r.click(r.gauge(2), count: 2)
        #expect(!r.strip.isRenaming)
        r.click(r.title(3))
        r.click(r.gauge(3))
        r.click(r.title(3), count: 2)
        #expect(!r.strip.isRenaming)
        // Two clicks on the title still name it.
        r.click(r.title(3))
        r.click(r.title(3), count: 2)
        #expect(r.strip.isRenaming)
        r.strip.endRename(keep: false)
        #expect(r.names.isEmpty)
    }

    @Test func theFieldTakesTheGaugesPlaceAndItsCard() async throws {
        let r = Rig()
        r.click(r.gauge(0))
        #expect(r.chrome.isResourceCardOpen && r.gauges[0] == "0.3")
        r.strip.beginRename(at: 0)
        #expect(r.strip.isRenaming)
        #expect(!r.chrome.isResourceCardOpen)
        #expect(r.gauges[0] == "-")
        // Resting on the place of its gauge opens no card while the name is edited.
        r.send(.mouseMoved, r.gauge(0))
        try await Task.sleep(for: .seconds(0.6))
        #expect(!r.chrome.isResourceCardOpen)
        r.strip.endRename(keep: false)
        #expect(r.gauges[0] == "0.3")
    }

    @Test func escapeWhileNamingBelongsToTheName() throws {
        let r = Rig()
        r.strip.beginRename(at: 1)
        // VoiceOver can press another tab's gauge meanwhile.
        let gauges = r.strip.accessibilityChildren()?.compactMap { $0 as? GaugeElement } ?? []
        let other = try #require(gauges.first { $0.accessibilityLabel() == "Kaynaklar, sekme 2" })
        #expect(other.accessibilityPerformPress())
        #expect(r.chrome.isResourceCardOpen && r.strip.isRenaming)
        let esc = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: r.window.windowNumber, context: nil,
                                                characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53))
        #expect(!r.chrome.handleKey(esc))
        #expect(r.chrome.isResourceCardOpen)
        r.strip.endRename(keep: false)
        #expect(r.chrome.handleKey(esc))
        #expect(!r.chrome.isResourceCardOpen)
    }
}
