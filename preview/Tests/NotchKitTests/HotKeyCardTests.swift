import AppKit
import Testing
@testable import NotchKit

/// Zembil's word about its global key on the island (docs/v2/hotkey.md): a notice with the app's own pills
/// (`NotchAction`, the update notice's way): "F1 is in use by another app" with "Use F2" and "Change Shortcut…", a failed
/// notice; "Zembil stays on F2" with "Change Shortcut…", a done one. The app clears either after a while, so that no tab's
/// state stays hidden behind it. In the notch's card and the capsule's, drawn off screen.
@MainActor @Suite(.serialized) struct HotKeyCardTests {
    private static let tab = "hotkey"
    private static let pills = [NotchAction(id: "hotkey.useOther", title: "Use F2"), NotchAction(id: "hotkey.change", title: "Change Shortcut…")]

    private static func problem(into model: inout NotchModel, now: Double = 0) {
        model.apply(state: .failed, tab: tab, name: "Zembil’s shortcut", text: "", progress: nil, headline: "F1 is in use by another app",
                    actions: pills, now: now)
    }

    private static func presenter(plain: Bool) -> IslandPresenter {
        let screen = plain ? CGRect(x: -40000, y: 0, width: 1920, height: 1080) : CGRect(x: -40000, y: 0, width: 1512, height: 982)
        let bar: CGFloat = plain ? 30 : 37
        let visible = CGRect(x: screen.minX, y: 0, width: screen.width, height: screen.height - bar)
        let geometry = plain
            ? ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 0, left: nil, right: nil)
            : ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 32,
                                  left: CGRect(x: screen.minX, y: screen.maxY - 32, width: 664, height: 32),
                                  right: CGRect(x: screen.minX + 664 + 185, y: screen.maxY - 32, width: 663, height: 32))
        let p: IslandPresenter = plain ? CapsulePresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
            : IslandPresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
        p.offscreen = true
        return p
    }

    private static func views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(views) }
    private static func texts(_ p: IslandPresenter) -> [String] { views(p.root).compactMap { ($0 as? NSTextField)?.stringValue } }

    /// The notice is no question: the island does not wait on it. It peeks with its pills, then is a dot like any result;
    /// once the app clears it, the busy tab it stood in front of has the island and the menu bar item again.
    @Test func theNoticePeeksAndThenGivesTheIslandBack() throws {
        var model = NotchModel()
        model.apply(state: .busy, tab: "1", name: "web", text: "pnpm test", progress: nil, now: 0)
        Self.problem(into: &model, now: 1)
        let notice = try #require(model.focus)
        #expect(notice.tab == Self.tab && notice.state == .failed && notice.actions == Self.pills)
        #expect(model.view(hover: false, peek: true, suppressed: false) == .ask)
        #expect(model.view(hover: false, peek: false, suppressed: false) == .dot)
        model.clear(tab: Self.tab)
        #expect(model.focus?.tab == "1" && model.focus?.state == .busy)
        #expect(model.view(hover: true, peek: false, suppressed: false) == .list)
    }

    @Test func theCardShowsTheAppsPillsAndSaysWhichWasPressed() throws {
        var model = NotchModel()
        Self.problem(into: &model)
        for plain in [false, true] {
            let note: Comment = plain ? "capsule" : "notch"
            let p = Self.presenter(plain: plain)
            defer { p.tearDown() }
            var actions: [String] = [], other: [String] = []
            p.onAction = { actions.append("\($0) \($1)") }
            p.onAnswer = { other.append("answer \($0) \($1)") }
            p.onOpenRow = { other.append("open \($0)") }
            p.update(IslandScene(model: model, peek: true, keyLabel: "", details: true), animated: false)
            #expect(p.view == .ask, note)
            let texts = Self.texts(p)
            #expect(texts.contains("Use F2") && texts.contains("Change Shortcut…") && texts.contains("F1 is in use by another app"), "\(note) \(texts)")
            #expect(!texts.contains(NotchKitStrings.openTab), note)
            let use = try #require(p.buttons["hotkey.useOther"], note), change = try #require(p.buttons["hotkey.change"], note)
            #expect(use.frame.maxX < change.frame.minX && use.frame.minY == change.frame.minY, note)
            use.performClick()
            change.performClick()
            #expect(actions == ["hotkey hotkey.useOther", "hotkey hotkey.change"] && other.isEmpty, note)
        }
    }

    /// The key cap on a card is the island's `keyLabel`, whatever it is; empty leaves it out (the key is not ours).
    @Test func theKeyCapFollowsTheKeyLabel() {
        var done = NotchModel()
        done.apply(state: .done, tab: "1", name: "web", text: "pnpm test", progress: nil, now: 0)
        for label in ["F1", "⌃⌥Space", ""] {
            let p = Self.presenter(plain: false)
            defer { p.tearDown() }
            p.update(IslandScene(model: done, peek: true, keyLabel: label, details: true), animated: false)
            #expect(p.view == .toast)
            let caps = Self.views(p.root).filter { $0 is KeyCapView }
            if label.isEmpty {
                #expect(caps.isEmpty)
            } else {
                #expect(caps.count == 1 && Self.texts(p).contains(label), "\(label)")
            }
        }
    }

    /// With `ZEMBIL_NOTCH_PICTURES=<folder>`: Zembil's two words about its key, in the notch and in the capsule:
    /// `hotkey-problem-<notch|capsule><suffix>.png` (a failed notice with "Use F2" and "Change Shortcut…", no key cap: the
    /// key is not wholly ours) and `hotkey-stayed-<notch|capsule><suffix>.png` (the move to F1 met another app: a done
    /// notice with "Change Shortcut…"). The words come from `ZEMBIL_NOTCH_WORDS` ("title|name|use|change|stayed title|
    /// stayed name"; HotKeyKit's, which this target does not link), so that one run draws English and another Turkish;
    /// `ZEMBIL_NOTCH_SUFFIX` names the run.
    @Test func pictures() throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_NOTCH_PICTURES"], !folder.isEmpty else { return }
        let words = (ProcessInfo.processInfo.environment["ZEMBIL_NOTCH_WORDS"]
            ?? "F1 is in use by another app|Zembil’s shortcut|Use F2|Change Shortcut…|Zembil stays on F2|Another app uses F1").components(separatedBy: "|")
        try #require(words.count == 6)
        let suffix = ProcessInfo.processInfo.environment["ZEMBIL_NOTCH_SUFFIX"] ?? ""
        var problem = NotchModel(), stayed = NotchModel()
        problem.apply(state: .failed, tab: Self.tab, name: words[1], text: "", progress: nil, headline: words[0],
                      actions: [NotchAction(id: "hotkey.useOther", title: words[2]), NotchAction(id: "hotkey.change", title: words[3])], now: 0)
        stayed.apply(state: .done, tab: Self.tab, name: words[5], text: "", progress: nil, headline: words[4],
                     actions: [NotchAction(id: "hotkey.change", title: words[3])], now: 0)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        for (name, model, key) in [("problem", problem, ""), ("stayed", stayed, "F2")] {
            for plain in [false, true] {
                let image = try #require(IslandPicture.render(model, look: .card, plain: plain, keyLabel: key, size: CGSize(width: 560, height: 190)))
                let rep = NSBitmapImageRep(cgImage: image)
                try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder)
                    .appendingPathComponent("hotkey-\(name)-\(plain ? "capsule" : "notch")\(suffix).png"))
            }
        }
    }
}
