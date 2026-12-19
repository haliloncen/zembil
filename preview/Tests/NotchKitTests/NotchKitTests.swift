import CoreGraphics
import Testing
@testable import NotchKit

@Suite struct StatusTextTests {
    @Test func stripsControlAndBidi() {
        let raw = "ok\u{1B}[31m red\u{07} \u{202E}exe.txt\u{202C} \u{2066}x\u{2069}\u{200F}"
        let s = StatusText.sanitize(raw)
        #expect(!s.unicodeScalars.contains { $0.value < 0x20 || (0x202A...0x202E).contains($0.value) || (0x2066...0x2069).contains($0.value) || $0.value == 0x200F })
        #expect(s == "ok[31m red exe.txt x")
    }

    @Test func collapsesWhitespaceAndNewlines() {
        #expect(StatusText.sanitize("  a\n\n\tb\r\n c \u{2028} d  ") == "a b c d")
    }

    @Test func capsLength() {
        let s = StatusText.sanitize(String(repeating: "ğ", count: 500), limit: 20)
        #expect(s.count == 20)
        #expect(s.hasSuffix("…"))
        #expect(StatusText.sanitize("kısa", limit: 20) == "kısa")
    }

    @Test func keepsEmojiAndTurkish() {
        #expect(StatusText.sanitize("👨‍👩‍👧 çğıöşü İ") == "👨‍👩‍👧 çğıöşü İ")
    }

    @Test func capsCombiningStacks() {
        let zalgo = "a" + String(repeating: "\u{0301}", count: 200)
        let s = StatusText.sanitize(zalgo)
        #expect(s.unicodeScalars.count <= StatusText.maxScalarsPerGrapheme)
    }

    @Test func emptyAndHugeInput() {
        #expect(StatusText.sanitize(nil) == "")
        #expect(StatusText.sanitize("\u{1B}\u{07}\u{200B}") == "")
        let huge = String(repeating: "x", count: 1_000_000)
        #expect(StatusText.sanitize(huge).count == StatusText.defaultLimit)
    }
}

@Suite struct GeometryTests {
    // Values measured on this Mac (MacBook Pro M3 Max, macOS 27.3).
    let builtIn = ScreenGeometry.make(
        frame: CGRect(x: 0, y: 0, width: 1728, height: 1117), visibleFrame: CGRect(x: 0, y: 0, width: 1728, height: 1084), safeTop: 32,
        left: CGRect(x: 0, y: 1085, width: 771.5, height: 32), right: CGRect(x: 956.5, y: 1085, width: 771.5, height: 32))
    let hp = ScreenGeometry.make(
        frame: CGRect(x: -103, y: 1117, width: 1920, height: 1080), visibleFrame: CGRect(x: -103, y: 1117, width: 1920, height: 1080), safeTop: 0,
        left: nil, right: nil)

    @Test func notchRect() {
        #expect(builtIn.kind == .notch)
        #expect(builtIn.notchRect == CGRect(x: 771.5, y: 1085, width: 185, height: 32))
        #expect(builtIn.menuBarHeight == 33)
        #expect(builtIn.centerX == 864)
    }

    @Test func plainDisplay() {
        #expect(hp.kind == .plain)
        #expect(hp.notchRect == nil)
        #expect(hp.menuBarHeight == 0)
        #expect(hp.centerX == CGFloat(857))
    }

    @Test func idleHitRectIsTheCameraHousing() {
        let l = IslandLayout.make(.none, geometry: builtIn, focus: nil, listCount: 0)
        #expect(!l.visible)
        #expect(l.hitRect(in: builtIn) == builtIn.notchRect)
    }

    @Test func designBSizes() {
        func size(_ v: IslandView, _ g: ScreenGeometry, n: Int = 1) -> CGSize {
            let l = IslandLayout.make(v, geometry: g, focus: nil, listCount: n)
            return CGSize(width: l.width, height: l.height)
        }
        #expect(size(.nudge, builtIn) == CGSize(width: 197, height: 37))
        #expect(size(.mini, builtIn) == CGSize(width: 293, height: 32))
        #expect(size(.toast, builtIn) == CGSize(width: 440, height: 98))
        #expect(size(.ask, builtIn) == CGSize(width: 480, height: 154))
        #expect(size(.list, builtIn, n: 2) == CGSize(width: 440, height: 32 + 92 + 10))
        #expect(size(.mini, hp) == CGSize(width: 84, height: 20))
        let mini = IslandLayout.make(.mini, geometry: hp, focus: nil, listCount: 0)
        #expect(mini.top == 2)
        // Busy ears stay inside the menu bar height and clear of the camera housing's sides by 54 pt.
        let busy = IslandLayout.make(.mini, geometry: builtIn, focus: nil, listCount: 0).hitRect(in: builtIn)
        #expect(busy.minX == 771.5 - 54 - 5)
        #expect(busy.maxX == 956.5 + 54 + 5)
        #expect(busy.minY == CGFloat(1085))
    }

    @Test func forcePlainOnBuiltIn() {
        let g = ScreenGeometry.make(frame: CGRect(x: 0, y: 0, width: 1728, height: 1117), visibleFrame: CGRect(x: 0, y: 0, width: 1728, height: 1084), safeTop: 32,
                                    left: CGRect(x: 0, y: 1085, width: 771.5, height: 32), right: CGRect(x: 956.5, y: 1085, width: 771.5, height: 32), forcePlain: true)
        #expect(g.kind == .plain)
        #expect(g.centerX == 864)
        let card = IslandLayout.make(.toast, geometry: g, focus: nil, listCount: 0)
        #expect(card.top == CGFloat(41))
    }

    @Test func shapePathBounds() {
        let p = NotchShape.path(width: 293, height: 32, radius: 11, fillet: 5)
        let b = p.boundingBoxOfPath
        #expect(abs(b.minX - -5) < 0.01 && abs(b.maxX - 298) < 0.01)
        #expect(abs(b.minY) < 0.01 && abs(b.maxY - 32) < 0.01)
    }
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@Suite(.language("tr")) struct ModelTests {
    @Test func priorityAndViews() {
        var m = NotchModel()
        #expect(m.view(hover: false, peek: false, suppressed: false) == .none)
        #expect(m.view(hover: true, peek: false, suppressed: false) == .nudge)
        m.apply(state: .busy, tab: "1", name: "pnpm test", text: nil, progress: 0.66)
        #expect(m.focus?.shortValue == "%66")
        #expect(m.view(hover: false, peek: false, suppressed: false) == .mini)
        #expect(m.view(hover: true, peek: false, suppressed: false) == .list)
        let isNew = m.apply(state: .done, tab: "2", name: "test", text: "ok", progress: nil)
        #expect(isNew)
        #expect(m.focus?.tab == "2")
        #expect(m.view(hover: false, peek: true, suppressed: false) == .toast)
        #expect(m.view(hover: false, peek: false, suppressed: false) == .dot)
        m.apply(state: .waiting, tab: "3", name: "claude", text: "Bu komutu çalıştırayım mı?", progress: nil)
        #expect(m.focus?.tab == "3")
        #expect(m.view(hover: false, peek: true, suppressed: false) == .ask)
        #expect(m.view(hover: false, peek: false, suppressed: false) == .mini)
        #expect(m.view(hover: false, peek: true, suppressed: true) == .none)
        #expect(m.active.map(\.tab) == ["3", "2", "1"])
        m.apply(state: .idle, tab: "3", name: nil, text: nil, progress: nil)
        #expect(m.focus?.tab == "2")
    }

    @Test func progressTicksKeepFocusAndSkipRedraws() {
        var m = NotchModel()
        m.apply(state: .busy, tab: "1", name: "a", text: nil, progress: 0.10)
        m.apply(state: .busy, tab: "2", name: "b", text: nil, progress: 0.20)
        #expect(m.focus?.tab == "2")
        let before = m.items["1"]
        m.apply(state: .busy, tab: "1", name: nil, text: nil, progress: 0.104)
        #expect(m.focus?.tab == "2")
        #expect(NotchModel.looksSame(before, m.items["1"]))
        m.apply(state: .busy, tab: "1", name: nil, text: nil, progress: 0.11)
        #expect(!NotchModel.looksSame(before, m.items["1"]))
        m.apply(state: .done, tab: "1", name: nil, text: nil, progress: nil)
        #expect(m.focus?.tab == "1")
    }

    @Test func sanitisesInputs() {
        var m = NotchModel()
        m.apply(state: .waiting, tab: "4", name: "cla\u{202E}ude", text: "rm -rf\u{1B}[2J /tmp/x\n", progress: 5)
        let it = m.items["4"]!
        #expect(it.name == "claude")
        #expect(it.text == "rm -rf[2J /tmp/x")
        #expect(it.progress == nil)
        m.apply(state: .busy, tab: "5", name: nil, text: nil, progress: 7)
        #expect(m.items["5"]?.progress == 1)
        #expect(m.items["5"]?.name == "5")
    }
}
