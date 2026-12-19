import AppKit
import Carbon.HIToolbox
import HotKeyKit
import LocaleKit
import Testing
@testable import SettingsKit

/// The shortcut row with the default F1 (docs/v2/hotkey.md): the way back to F1, and while another app holds the key the
/// problem in its line with "Use F2" and "Change Shortcut…". The app's registration is a closure here that refuses what it
/// is told to; nothing registers a real key. Controls are pressed as VoiceOver presses them; the window is never shown.
/// Since feat/v2-settings-window in the settings window's Shortcuts section (the panel's surface is retired); its room is
/// `SettingsWindowSectionsTests.shortcutsFitTheFirstSize`'s.
@MainActor @Suite struct SettingsHotKeyTests {
    private let settle = SettingsLanguageTests.settle
    private let space = HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option])

    /// What the row asked of the app.
    final class Calls {
        var registered: [HotKeyCombo] = []
        var suspended = 0
        var resumed = 0
    }

    /// `refusing`: keys the app's registration refuses; `sharing`: keys it takes although another app holds them too (it then
    /// says so in the status, as `HotKeyStatus.take` does).
    private func shortcutRow(key: HotKeyCombo = .standard, problem: HotKeyProblem? = nil, wantsRecording: Bool = false, refusing: Set<HotKeyCombo> = [],
                             sharing: Set<HotKeyCombo> = [],
                             size: CGSize = SettingsWindowMetrics.defaultSize, theme: String = ThemeCatalog.defaultID) -> (SettingsWindowView, NSWindow, SettingsModel, HotKeyStatus, Calls) {
        let calls = Calls()
        let status = HotKeyStatus(problem: problem)
        status.wantsRecording = wantsRecording
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: [],
                                      suspendHotKey: { calls.suspended += 1 },
                                      registerHotKey: { combo in
                                          calls.registered.append(combo)
                                          if refusing.contains(combo) { return HotKeyProblem(combo: combo, status: -50).message }
                                          if sharing.contains(combo) { status.problem = .inUse(combo) }
                                          return nil
                                      },
                                      resumeHotKey: { calls.resumed += 1 },
                                      functionKeysNeedFn: false)
        context.hotKeyStatus = status
        let model = SettingsModel()
        model.themeID = theme
        model.setSilently { $0.hotKey = key }
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = .shortcuts
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        settle(view)
        return (view, window, model, status, calls)
    }

    private func control(_ label: String, in view: SettingsWindowView) -> PointerSurfaceView? {
        view.focusOrder().first { $0.accessibilityLabel() == label }
    }

    private func press(_ label: String, in view: SettingsWindowView) throws {
        let button = try #require(control(label, in: view), "no \(label) in \(view.describeForTesting())")
        #expect(button.accessibilityPerformPress())
        settle(view)
    }

    private var inUse: HotKeyProblem { HotKeyProblem(combo: .f1, failure: .inUse) }

    // MARK: the default

    @Test func aFreshModelHoldsF1() {
        #expect(SettingsModel().hotKey == .f1)
    }

    @Test(.english) func theWayBackSaysUseF1() throws {
        let (atDefault, _, _, _, _) = shortcutRow()
        #expect(control("Use F1", in: atDefault) == nil, "F1 is the default already")
        #expect(control("Use F2", in: atDefault) == nil)

        let (view, _, model, _, calls) = shortcutRow(key: space)
        try press("Use F1", in: view)
        #expect(calls.registered == [.f1] && model.hotKey == .f1)
        #expect(control("Use F1", in: view) == nil)
    }

    @Test(.turkish) func theWayBackInTurkish() {
        let (view, _, _, _, _) = shortcutRow(key: .f2)
        #expect(control("F1 yap", in: view) != nil)
    }

    // MARK: a key another app holds

    @Test(.english) func theRowNamesTheProblemAndOffersTwoWaysOut() throws {
        let (view, _, _, _, _) = shortcutRow(problem: inUse)
        let key = try #require(control("Shortcut that shows and hides the panel", in: view))
        #expect(key.accessibilityValue() as? String == "F1 is in use by another app")
        #expect(control("Use F2", in: view) != nil && control("Change Shortcut…", in: view) != nil)
        // The way back to F1 would only meet the same problem.
        #expect(control("Use F1", in: view) == nil)
    }

    @Test(.turkish) func theProblemInTurkish() throws {
        let (view, _, _, _, _) = shortcutRow(problem: inUse)
        let key = try #require(control("Paneli açıp kapatan kısayol", in: view))
        #expect(key.accessibilityValue() as? String == "F1 başka bir uygulamada kullanılıyor")
        #expect(control("F2 yap", in: view) != nil && control("Kısayolu Değiştir…", in: view) != nil)
    }

    @Test(.english) func useF2TakesTheOtherKeyAndTheProblemGoes() throws {
        let (view, _, model, status, calls) = shortcutRow(problem: inUse)
        try press("Use F2", in: view)
        #expect(calls.registered == [.f2])
        #expect(model.hotKey == .f2 && status.problem == nil)
        #expect(control("Use F2", in: view) == nil && control("Change Shortcut…", in: view) == nil)
        #expect(!view.wantsEveryKey)
        // F2 is not the default: the way back to F1 is there again.
        #expect(control("Use F1", in: view) != nil)
    }

    @Test(.english) func useF2RefusedTooKeepsListeningAndSaysWhy() throws {
        let (view, _, model, status, calls) = shortcutRow(problem: inUse, refusing: [.f2])
        try press("Use F2", in: view)
        #expect(calls.registered == [.f2] && model.hotKey == .f1)
        #expect(status.problem == inUse)
        #expect(view.wantsEveryKey, "the key listens for another one")
        let key = try #require(control("Shortcut that shows and hides the panel", in: view))
        #expect(key.accessibilityValue() as? String == "Press the new shortcut")
    }

    /// Another app holds F2 as well: only another key helps, and only "Change Shortcut…" is offered.
    @Test(.english) func onlyChangeShortcutWhenF2IsInUseToo() throws {
        let (view, _, _, _, _) = shortcutRow(problem: .inUse(.f1, offersAlternative: false))
        let key = try #require(control("Shortcut that shows and hides the panel", in: view))
        #expect(key.accessibilityValue() as? String == "F1 is in use by another app")
        #expect(control("Use F2", in: view) == nil && control("Use F1", in: view) == nil)
        #expect(control("Change Shortcut…", in: view) != nil)
    }

    /// A key another app holds too, chosen on purpose: the app takes it (shared) and says so; the row keeps that word and
    /// shows the ways out, while a problem with the key before is over.
    @Test(.english) func aSharedKeyChosenInTheRowKeepsTheAppsWord() throws {
        let (view, _, model, status, calls) = shortcutRow(key: .f2, problem: HotKeyProblem(combo: .f2, status: -50), sharing: [.f1])
        try press("Use F1", in: view)
        #expect(calls.registered == [.f1] && model.hotKey == .f1)
        #expect(status.problem == .inUse(.f1))
        let key = try #require(control("Shortcut that shows and hides the panel", in: view))
        #expect(key.accessibilityValue() as? String == "F1 is in use by another app")
        #expect(control("Use F2", in: view) != nil && control("Change Shortcut…", in: view) != nil)
    }

    @Test(.english) func changeShortcutStartsRecording() throws {
        let (view, _, model, _, calls) = shortcutRow(problem: inUse)
        try press("Change Shortcut…", in: view)
        #expect(calls.suspended == 1 && view.wantsEveryKey)
        #expect(control("Use F2", in: view) == nil, "the ways out step aside while recording")
        #expect(control("Cancel", in: view) != nil)
        // Cancelling asks the app for the old key again.
        try press("Cancel", in: view)
        #expect(calls.resumed == 1 && !view.wantsEveryKey && model.hotKey == .f1)
        #expect(control("Use F2", in: view) != nil)
    }

    @Test(.english) func aRequestFromElsewhereRecordsAsSoonAsTheRowShows() throws {
        // Asked before the settings were shown (the island's "Change Shortcut…").
        let (view, _, _, status, calls) = shortcutRow(problem: inUse, wantsRecording: true)
        #expect(view.wantsEveryKey && calls.suspended == 1 && !status.wantsRecording)
        // Asked while they are shown.
        let (shown, _, _, later, laterCalls) = shortcutRow(problem: inUse)
        #expect(!shown.wantsEveryKey)
        later.wantsRecording = true
        settle(shown)
        #expect(shown.wantsEveryKey && laterCalls.suspended == 1 && !later.wantsRecording)
    }

    @Test(.english) func aProblemWithAnotherKeyIsNotThisOne() {
        // The app's status names F1, the settings hold F5 now: nothing to say.
        let (view, _, _, _, _) = shortcutRow(key: HotKeyCombo(keyCode: kVK_F5), problem: inUse)
        #expect(control("Use F2", in: view) == nil && control("Change Shortcut…", in: view) == nil)
        #expect(control("Use F1", in: view) != nil)
    }

    @Test(.english) func theProblemFollowsTheStatusLive() {
        let (view, _, _, status, _) = shortcutRow()
        #expect(control("Use F2", in: view) == nil)
        status.problem = inUse
        settle(view)
        #expect(control("Use F2", in: view) != nil)
        status.problem = nil
        settle(view)
        #expect(control("Use F2", in: view) == nil)
    }

    /// The two buttons stand side by side inside the window's pane, below the key, in every language (German, French and
    /// Russian are the longest), at the size the window opens at and at its smallest.
    @Test func theWaysOutFitEveryLook() throws {
        for code in AppLanguages.all.map(\.code) {
            for size in [SettingsWindowMetrics.defaultSize, SettingsWindowMetrics.minimumSize] {
                try LanguageScope.$code.withValue(code) {
                    let (view, window, _, _, _) = shortcutRow(problem: inUse, size: size)
                    defer { window.close() }
                    let use = try #require(control(HotKeyKitStrings.use("F2"), in: view)), change = try #require(control(HotKeyKitStrings.changeShortcut, in: view))
                    let key = try #require(control(SettingsKitStrings.globalKey, in: view))
                    let a = use.convert(use.bounds, to: view), b = change.convert(change.bounds, to: view), k = key.convert(key.bounds, to: view)
                    let note: Comment = "\(code) \(size)"
                    let left = SettingsWindowMetrics.columnLeft(window: size.width), right = left + SettingsWindowMetrics.contentWidth(window: size.width)
                    #expect(a.minX >= left - 0.5 && b.maxX <= right + 0.5 && a.maxX <= b.minX, note)
                    #expect(abs(a.midY - b.midY) < 1, note)
                    // Below the key (AppKit's y goes up).
                    #expect(a.maxY <= k.minY + 0.5, note)
                }
            }
        }
    }

    // MARK: settings files

    /// The key travels as before, under `hotKey`, by key code: a file from before the move (F2) brings F2 to a Zembil on F1,
    /// a file with F1 brings F1, and the default writes F1.
    @Test(.english) func theShortcutTravelsAsBefore() throws {
        let catalog = TransferCatalog(fontFamilies: [], mascots: [])
        let fresh = SettingsModel()
        let text = String(decoding: SettingsTransfer.export(fresh, appVersion: "0.2"), as: UTF8.self)
        #expect(text.contains(#""hotKey": { "keyCode": 122, "modifiers": [], "label": "F1" }"#))
        func file(_ code: Int) -> Data {
            Data(#"{"format": "zembil-settings", "formatVersion": 1, "appVersion": "0.2", "settings": {"hotKey": {"keyCode": \#(code), "modifiers": []}}}"#.utf8)
        }
        let old = try SettingsTransfer.read(file(120), into: fresh, catalog: catalog).get()
        #expect(old.changes.map { "\($0.from) → \($0.to)" } == ["F1 → F2"])
        #expect(old.after.values[.hotKey] != old.before.values[.hotKey])
        let same = try SettingsTransfer.read(file(122), into: fresh, catalog: catalog).get()
        #expect(same.changesNothing)
        let onF2 = SettingsModel()
        onF2.hotKey = .f2
        #expect(try SettingsTransfer.read(file(122), into: onF2, catalog: catalog).get().changes.map(\.to) == ["F1"])
    }

    // MARK: pictures

    /// With `ZEMBIL_SETTINGS_PICTURES=<folder>`: the shortcut row with F1 held by another app, in English and Turkish,
    /// dark (Wombat) and light (Gün), as `hotkey-<lang>-<theme>.png`, the row after "Use F2" as `hotkey-<lang>-<theme>-f2.png`,
    /// and F1 with F2 held elsewhere too (only "Change Shortcut…") as `hotkey-<lang>-<theme>-only.png`.
    /// Drawn off screen into a bitmap; the system's glass is not drawn that way, the rest is.
    @Test func pictures() throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty else { return }
        for code in ["en", "tr"] {
            for theme in ["wombat", "gun"] {
                try LanguageScope.$code.withValue(code) {
                    let (view, _, _, _, _) = shortcutRow(problem: inUse, theme: theme)
                    try write(view, name: "hotkey-\(code)-\(theme)", folder: folder)
                    try press(HotKeyKitStrings.use("F2"), in: view)
                    try write(view, name: "hotkey-\(code)-\(theme)-f2", folder: folder)
                    let (only, _, _, _, _) = shortcutRow(problem: .inUse(.f1, offersAlternative: false), theme: theme)
                    try write(only, name: "hotkey-\(code)-\(theme)-only", folder: folder)
                }
            }
        }
    }

    private func write(_ view: SettingsWindowView, name: String, folder: String) throws {
        let frame = NSView(frame: view.bounds.insetBy(dx: -12, dy: -12).offsetBy(dx: 12, dy: 12))
        frame.wantsLayer = true
        frame.layer?.backgroundColor = NSColor(white: 0.13, alpha: 1).cgColor
        let superview = view.superview
        frame.addSubview(view)
        view.setFrameOrigin(CGPoint(x: 12, y: 12))
        defer {
            superview?.addSubview(view)
            view.setFrameOrigin(.zero)
        }
        settle(view)
        frame.layoutSubtreeIfNeeded()
        let rep = try #require(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        frame.cacheDisplay(in: frame.bounds, to: rep)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }
}
