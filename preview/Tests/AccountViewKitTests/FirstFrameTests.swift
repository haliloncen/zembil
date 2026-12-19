import AccountKit
import AppKit
import Foundation
import Testing
@testable import AccountViewKit

/// The panel looked faded until a switch in it was clicked (the owner, 2026-12-18). Root cause: the panel did not become
/// key when it opened (`becomesKeyOnlyIfNeeded`), and only a control that accepts first responder (a switch, the segments,
/// a slider) made it key; an inactive window draws its glass and shadow in the system's inactive look. Our own drawing
/// never depended on it. These pin both halves: what we draw at first sight is what we draw after a switch click (dark,
/// light, Reduce Transparency, Increase Contrast), and a click-opened panel is made key before its first frame
/// (`PanelToggleTests.openedByAClickItIsKeyFromTheFirstFrame`).
@Suite("Accounts: the panel's first frame", .serialized)
@MainActor
struct FirstFrameTests {
    struct Look: CustomStringConvertible, Sendable {
        var dark: Bool, contrast: Bool, transparency: Bool
        var description: String { "\(dark ? "dark" : "light")\(contrast ? "+contrast" : "")\(transparency ? "+solid" : "")" }
    }

    nonisolated static let looks = [Look(dark: true, contrast: false, transparency: false), Look(dark: false, contrast: false, transparency: false),
                        Look(dark: true, contrast: false, transparency: true), Look(dark: false, contrast: true, transparency: false),
                        Look(dark: true, contrast: true, transparency: true)]

    func service() -> AccountService {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("accounts-first-frame-\(UUID().uuidString)")
        let env = AccountEnvironment(home: ClaudeHome(home: dir, userName: "tester"), claudeKeychain: MemoryKeychain(), vaultKeychain: MemoryKeychain(),
                                     vaultService: "works.halil.zembil.test.firstframe", transport: FakeTransport(), stateFile: AccountStateFile(url: nil),
                                     swapTool: FixedSwapTool(running: false), signInDirectory: dir.appendingPathComponent("signin"),
                                     clock: { t0 })
        let s = AccountService(environment: env)
        var state = AccountsState()
        state.settings.enabled = true
        state.settings.autoSwitch = true
        state.accounts = [Account(id: AccountID("work"), name: "Work", identity: AccountIdentity(email: "w@example.com"), plan: Plan(kind: .max20x)),
                          Account(id: AccountID("personal"), name: "Personal", identity: AccountIdentity(email: "p@example.com"), plan: Plan(kind: .pro))]
        s.setStateForTesting(state)
        s.setActiveForTesting(AccountID("work"))
        for (id, five, week) in [("work", 64.0, 41.0), ("personal", 12.0, 83.0)] {
            s.setUsageForTesting(AccountID(id), UsageReading(fiveHour: UsageWindow(percent: five, resetsAt: t0.addingTimeInterval(3 * 3600)),
                                                             weekly: UsageWindow(percent: week, resetsAt: t0.addingTimeInterval(3 * 86400)), fetchedAt: t0))
        }
        return s
    }

    /// The view drawn as the layer tree holds it (what the window server composites), RGBA bytes.
    func render(_ view: NSView) -> [UInt8] {
        let scale: CGFloat = 1, b = view.bounds
        let w = Int(b.width * scale), h = Int(b.height * scale)
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        bytes.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let layer = view.layer else { return }
            ctx.translateBy(x: 0, y: b.height * scale)
            ctx.scaleBy(x: scale, y: -scale)
            CATransaction.flush()
            layer.render(in: ctx)
        }
        return bytes
    }

    @Test(arguments: looks) func theFirstFrameIsTheLookAfterASwitchClick(look: Look) async throws {
        let s = service()
        let view = AccountsPanelView(service: s, theme: look.dark ? .dark : .light)
        view.now = { t0 }
        view.stillGlass = true
        view.setDisplayOptions(contrast: look.contrast, transparency: look.transparency, motion: true)
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: view.preferredHeight())
        // In a window, as on screen (off it, never shown, never key).
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        let first = render(view)

        // The owner's click: a row's switch, off and on again, so the content is what it was.
        let row = try #require(view.rowView(AccountID("personal")))
        let event = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        row.rotation.mouseDown(with: event)
        #expect(!row.rotation.isOn)
        row.rotation.mouseDown(with: event)
        #expect(row.rotation.isOn)
        try await Task.sleep(for: .milliseconds(150))
        view.refresh(animated: false)
        view.layoutSubtreeIfNeeded()
        let after = render(view)

        #expect(first.count == after.count)
        var differing = 0
        for i in stride(from: 0, to: min(first.count, after.count), by: 4) {
            if (0 ..< 4).contains(where: { abs(Int(first[i + $0]) - Int(after[i + $0])) > 2 }) { differing += 1 }
        }
        #expect(differing == 0, "\(look): \(differing) pixels differ")
        // The panel's appearance is set from the first frame, not left to the window's activation.
        #expect(view.appearance?.bestMatch(from: [.darkAqua, .aqua]) == (look.dark ? .darkAqua : .aqua))
        window.contentView = nil
        window.close()
        s.stop()
    }
}
