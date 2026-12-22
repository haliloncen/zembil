import AppKit
@testable import EngineKit
import Foundation
import GhosttyTerminalFixed
import PtyKit
import RestoreKit
import Testing
import TestWaits

/// Restoring tabs at the engine (docs/v2/tabs.md, "Restoring tabs"): the screen read at the quit keeps its colours and
/// styles and leaves out a full-screen program's screen, the engine's file goes at once, and a restored pane's saved text
/// lands in the scrollback without anything of it reaching the side channel or the engine's callbacks.
///
/// The surface lives in a panel that is never ordered in; the "shell" is /bin/sleep, which prints nothing.
@MainActor @Suite(.serialized) struct EngineScreenTests {
    final class Rig {
        let tab: EngineTab
        let window: NSPanel
        var events: [String] = []
        var callbacks: [String] = []
        var outputs = 0

        @MainActor init(history: Data? = nil) throws {
            _ = NSApplication.shared
            let controller = EngineAppearance.makeController(theme: .wombat)
            controller.setTerminalConfiguration(EngineAppearance.isolatedOverrides())
            let launch = ShellLaunch(executable: "/bin/sleep", arguments: ["sleep", "30"], environment: [:], workingDirectory: "/tmp")
            tab = try EngineTab(controller: controller, launch: launch, history: history)
            window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 320), styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            tab.onEvent = { [unowned self] in events.append("\($0)") }
            tab.onEngineCallback = { [unowned self] in callbacks.append($0) }
            tab.wantsOutputNotice = true
            tab.onOutput = { [unowned self] in outputs += 1 }
            window.contentView = tab.view
            runLoopUntil { tab.grid != nil }
        }

        @MainActor func pump(_ seconds: Double) {
            let end = Date(timeIntervalSinceNow: seconds)
            while Date() < end { RunLoop.main.run(mode: .default, before: min(end, Date(timeIntervalSinceNow: 0.002))) }
        }

        /// As if the shell had printed it: through the session, past nothing of ours.
        @MainActor func show(_ text: String) {
            tab.session.receive(Data(text.utf8))
            _ = tab.session.waitForPendingOutput()
            pump(0.05)
        }

        @MainActor func close() {
            tab.close()
            window.contentView = nil
            window.close()
        }
    }

    @Test func theScreenKeepsColoursAndStylesAndLeavesOutTheAlternateScreen() throws {
        let rig = try Rig()
        defer { rig.close() }
        var text = "plain line\r\n\u{1B}[31mred\u{1B}[0m and \u{1B}[1;4mbold under\u{1B}[0m\r\n"
        for i in 0 ..< 40 { text += "row \(i)\r\n" }
        rig.show(text + "\u{1B}[?1049h\u{1B}[HFULLSCREEN PROGRAM")
        let screen = try #require(rig.tab.takeScreen())
        #expect(screen.styled)
        let raw = String(decoding: screen.bytes, as: UTF8.self)
        #expect(raw.contains("plain line") && raw.contains("row 0") && raw.contains("row 39"))
        #expect(!raw.contains("FULLSCREEN"))
        // The palette colour comes as the theme's red in 24 bits; bold and underline stay.
        #expect(raw.range(of: "\u{1B}\\[[0-9;]*38;2;[0-9]+;[0-9]+;[0-9]+[0-9;]*mred", options: .regularExpression) != nil)
        #expect(raw.range(of: "\u{1B}\\[[0-9;]*1;[0-9;]*4[0-9;]*mbold under|\u{1B}\\[[0-9;]*4;[0-9;]*1[0-9;]*mbold under", options: .regularExpression) != nil
            || (raw.contains("\u{1B}[1m") && raw.contains("\u{1B}[4m")))
        // As it is kept: nothing but text and SGR.
        let kept = String(decoding: SavedOutput.prepare(screen.bytes), as: UTF8.self)
        #expect(kept.contains("red") && !kept.contains("\u{1B}]") && !kept.contains("FULLSCREEN"))
        // The engine's file and its folder are gone.
        let file = try #require(rig.tab.lastScreenFile)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        #expect(!FileManager.default.fileExists(atPath: file.deletingLastPathComponent().path)
            || file.deletingLastPathComponent().resolvingSymlinksInPath().path == FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path)
    }

    @Test func restoredTextLiesAboveTheNewShellAndSaysNothingToAnyone() throws {
        // What a hostile output file could hold, as the app would replay it after cleaning, and once raw: the engine path
        // alone must stay silent too (no events: the side channel never sees it).
        let e = "\u{1B}"
        let raw = "\(e)]7;file://host/etc\u{07}\(e)]133;A\u{07}\(e)]9;notify me\u{07}\(e)]7501;state=waiting\u{07}\u{07}"
            + "\(e)[32mgreen saved line\(e)[0m\r\nsecond saved line\r\n"
        let history = SavedOutput.prepare(Data(raw.utf8)) + SavedOutput.banner("Restored from 14:02")
        let rig = try Rig(history: history)
        defer { rig.close() }
        // First the text, then a moment for what must not come of it.
        runLoopUntil { rig.tab.screenText()?.contains("Restored from 14:02 —") == true }
        rig.pump(0.2)
        let text = try #require(rig.tab.screenText())
        #expect(text.contains("green saved line") && text.contains("second saved line") && text.contains("— Restored from 14:02 —"))
        #expect(rig.events.isEmpty, "\(rig.events)")
        #expect(!rig.callbacks.contains { $0.contains("bell") || $0.contains("notif") }, "\(rig.callbacks)")
        #expect(rig.outputs == 0)

        let rawRig = try Rig(history: Data(raw.utf8))
        defer { rawRig.close() }
        // Read, not seen: a raw prompt mark lets the engine clear these lines when it hears the pane's width.
        _ = rawRig.tab.session.waitForPendingOutput()
        rawRig.pump(0.2)
        #expect(rawRig.events.isEmpty, "\(rawRig.events)")
        #expect(rawRig.outputs == 0)
    }

    @Test func aRightHandPromptKeepsItsGapAndRowsLoseTheirPadding() throws {
        // A prompt with its right part placed by a cursor move (zsh's RPROMPT, a theme's clock), and a line padded with
        // spaces: the engine dumps the gap as a move; kept, the gap is spaces and the padding is gone.
        let rig = try Rig()
        defer { rig.close() }
        // The engine's own thread starts with a width of its own and hears the pane's a moment later.
        let columns = try #require(rig.tab.grid?.columns)
        runLoopUntil {
            rig.show("\r\u{1B}[2K\u{1B}[999G|")
            return rig.tab.screenText()?.components(separatedBy: "\n").contains { $0.count == columns && $0.hasSuffix("|") } == true
        }
        rig.show("\r\u{1B}[2K> $ cd x\u{1B}[50G\u{1B}[1mclock\u{1B}[0m\r\npadded" + String(repeating: " ", count: 30) + "\r\n\u{1B}[44m\u{1B}[K\u{1B}[0mafter")
        let screen = try #require(rig.tab.takeScreen())
        let rows = String(decoding: SavedOutput.prepare(screen.bytes), as: UTF8.self).components(separatedBy: "\r\n")
        let plain = rows.map { $0.replacingOccurrences(of: "\u{1B}\\[[0-9;:]*m", with: "", options: .regularExpression) }
        #expect(plain.first { $0.hasPrefix("> $ cd x") } == "> $ cd x" + String(repeating: " ", count: 41) + "clock", "\(rows)")
        #expect(plain.contains("padded"), "\(rows)")
        // The erased row keeps its background across the pane's width.
        #expect(rows.contains { $0.contains("48;2;") && $0.contains(String(repeating: " ", count: 40)) }, "\(rows)")
    }

    @Test func aPaneWithNothingShownGivesBackNothingVisible() throws {
        let rig = try Rig()
        defer { rig.close() }
        let screen = try #require(rig.tab.takeScreen())
        #expect(SavedOutput.prepare(screen.bytes).isEmpty)
    }
}
