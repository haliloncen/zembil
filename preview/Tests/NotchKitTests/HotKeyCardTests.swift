import AppKit
import Testing
@testable import NotchKit

/// Zembil's word about its global key on the island (docs/v2/hotkey.md): "F1 is in use by another app" with "Use F2" and
/// "Change Shortcut…", a failed notice; "Zembil stays on F2" with "Change Shortcut…", a done one. How a notice with pills
/// behaves is in `NoticeActionTests`.
@MainActor @Suite(.serialized) struct HotKeyCardTests {
    private static let tab = "hotkey"

    /// The key cap on a card is the island's `keyLabel`, whatever it is; empty leaves it out (the key is not ours).
    @Test func theKeyCapFollowsTheKeyLabel() {
        var done = NotchModel()
        done.apply(state: .done, tab: "1", name: "web", text: "pnpm test", progress: nil, now: 0)
        for label in ["F1", "⌃⌥Space", ""] {
            let p = offscreenIsland(plain: false)
            defer { p.tearDown() }
            p.update(IslandScene(model: done, peek: true, keyLabel: label, details: true), animated: false)
            #expect(p.view == .toast)
            let caps = allViews(p.root).filter { $0 is KeyCapView }
            if label.isEmpty {
                #expect(caps.isEmpty)
            } else {
                #expect(caps.count == 1 && allTexts(p.root).contains(label), "\(label)")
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
