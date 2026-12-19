import AppKit
import LocaleKit
import SmartKit
import SoundKit
import Testing
@testable import SettingsKit

/// The notch's sounds in the settings (feat/v2-sounds): the model's values and their changes, the file, and the sounds page
/// (reached from the speaker capsule on the Notch section's stage) with its glass controls, in every language at the default
/// height. Previews go to a closure that records; nothing is ever played.
@MainActor @Suite(.turkish) final class SettingsSoundsTests {
    static let catalog = SoundCatalog(system: ["Basso", "Blow", "Bottle", "Frog", "Glass", "Hero", "Ping", "Purr", "Sosumi", "Submarine", "Tink"], user: ["Kedi"])

    final class Previews { var names: [String] = [] }
    let previews = Previews()

    private func settle(_ view: NSView) {
        for _ in 0 ..< 4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
    }

    /// The settings window on Sounds (or on Notch, `section`), at the size it opens at. Since feat/v2-settings-window the
    /// sounds are a section of their own (the panel's surface and its page are retired); their room is
    /// `SettingsWindowTests.soundsFitsTheFirstSize`'s.
    private func surface(section: SettingsWindowSection = .sounds, theme: String = ThemeCatalog.defaultID,
                         model configure: (SettingsModel) -> Void = { _ in }) -> (SettingsWindowView, NSWindow) {
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: [MascotChoice(id: "bat", name: "Yarasa", canHang: true)])
        context.showTour = {}
        context.sounds = Self.catalog
        context.screen = { SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32)) }
        let previews = previews
        context.previewSound = { previews.names.append($0) }
        let model = SettingsModel()
        model.themeID = theme
        model.mascotID = "bat"
        configure(model)
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = section
        let size = SettingsWindowMetrics.defaultSize
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        settle(view)
        return (view, window)
    }

    private func control(_ label: String, in view: SettingsWindowView) throws -> PointerSurfaceView {
        try #require(view.focusOrder().first { $0.accessibilityLabel() == label }, "\(label) in \(view.focusOrder().compactMap { $0.accessibilityLabel() })")
    }

    private func press(_ label: String, in view: SettingsWindowView) throws {
        #expect(try control(label, in: view).accessibilityPerformPress())
        settle(view)
    }

    // MARK: the model

    @Test func theyComeOnWithCalmDistinctSounds() {
        let model = SettingsModel()
        #expect(model.soundsEnabled && model.soundVolume == 0.6 && !model.soundsWhenLooking)
        #expect(model.sounds == SoundSettings())
        #expect(model.soundsAreDefault)
        let names = SoundEvent.allCases.map { model[sound: $0].name }
        #expect(names == ["Glass", "Hero", "Bottle", "Basso", "Tink", "Purr", "Submarine"])
        #expect(Set(names).count == names.count)
        // Everything but the accounts' switch, which only matters while that feature is on.
        #expect(SoundEvent.allCases.filter { model[sound: $0].isOn } == [.needsYou, .agentFinished, .commandFinished, .commandFailed, .bell, .updateReady])
    }

    @Test func everyChoiceReportsItsOwnSetting() {
        let model = SettingsModel()
        var heard: [SettingsChange.Setting] = []
        model.onChange = { heard.append($0.setting) }
        for event in SoundEvent.allCases {
            model[sound: event] = EventSound(isOn: !event.isOnByDefault, name: "Ping")
            #expect(heard.last == SettingsModel.soundSetting(event))
            #expect(model[keyPath: SettingsModel.soundPath(event)] == EventSound(isOn: !event.isOnByDefault, name: "Ping"))
        }
        #expect(Set(heard).count == SoundEvent.allCases.count)
        // The same value again is no change.
        heard = []
        model[sound: .bell] = model[sound: .bell]
        model.soundVolume = model.soundVolume
        #expect(heard.isEmpty)
        // The volume stays between silent and the Mac's own level.
        model.soundVolume = 1.7
        #expect(model.soundVolume == 1)
    }

    @Test func defaultSoundsBringEverythingBackButTheMainSwitch() {
        let model = SettingsModel()
        model.soundsEnabled = false
        model.soundVolume = 0.2
        model.soundsWhenLooking = true
        model.soundNeedsYou = EventSound(isOn: false, name: "Ping")
        model.soundBell.name = ""
        #expect(!model.soundsAreDefault)
        var heard: [SettingsChange.Setting] = []
        model.onChange = { heard.append($0.setting) }
        model.resetSounds()
        #expect(model.soundsAreDefault && !model.soundsEnabled)
        #expect(heard == [.soundVolume, .soundsWhenLooking, .soundNeedsYou, .soundBell])
        #expect(SettingsModel().sounds == { () -> SoundSettings in var s = model.sounds; s.enabled = true; return s }())
    }

    // MARK: the file

    private let fileCatalog = TransferCatalog(fontFamilies: ["Fira Code", "Menlo"], mascots: [MascotChoice(id: "bat", name: "Yarasa")], sounds: catalog.all)

    private func json(_ settings: String) -> Data {
        Data(#"{"format": "\#(SettingsTransfer.format)", "formatVersion": 1, "appVersion": "1", "settings": {\#(settings)}}"#.utf8)
    }

    /// What "Apply" does with a file read before (`TransferState.apply`), without the surface.
    private func apply(_ file: SettingsImport, to model: SettingsModel) {
        let now = SettingsSnapshot(model)
        var target = now
        for change in file.changes { target.values[change.setting] = file.value(of: change.setting, over: now) }
        SettingsTransfer.write(target, over: now, to: model)
    }

    @Test func theSoundsTravelByStableNames() throws {
        let source = SettingsModel()
        source.soundsEnabled = false
        source.soundVolume = 0.35
        source.soundsWhenLooking = true
        source.soundNeedsYou = EventSound(isOn: true, name: "Ping")
        source.soundCommandFinished = EventSound(isOn: false, name: "")
        source.soundAccountSwitched.isOn = true
        let data = SettingsTransfer.export(source, appVersion: "0.2")
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\n    \"sounds\": false,\n    \"soundVolume\": 0.35,\n    \"soundsWhenLooking\": true,\n"), "\(text)")
        #expect(text.contains("\"soundNeedsYou\": { \"on\": true, \"sound\": \"Ping\" }"))
        #expect(text.contains("\"soundCommandFinished\": { \"on\": false, \"sound\": \"\" }"))
        #expect(text.contains("\"soundAccountSwitched\": { \"on\": true, \"sound\": \"Purr\" },\n"))
        // Not the last line any more: "restoreTabs" follows it (feat/session-restore).
        #expect(text.contains("\"soundUpdateReady\": { \"on\": true, \"sound\": \"Submarine\" },\n    \"restoreTabs\": true\n"))
        let target = SettingsModel()
        var heard: [SettingsChange.Setting] = []
        target.onChange = { heard.append($0.setting) }
        let file = try SettingsTransfer.read(data, into: target, catalog: fileCatalog).get()
        #expect(file.changes.map { "\($0.title)  \($0.from) → \($0.to)" } == [
            "Ses çal  Açık → Kapalı", "Ses düzeyi  %60 → %35", "Baktığım sekmede de  Kapalı → Açık", "Ses: Seni bekliyor  Glass → Ping",
            "Ses: Uzun komut bitti  Bottle → Kapalı", "Ses: Hesap değişti  Kapalı → Purr",
        ])
        #expect(file.remarks.isEmpty)
        apply(file, to: target)
        #expect(SettingsSnapshot(target) == SettingsSnapshot(source))
    }

    @Test func aPartOfAChoiceChangesOnlyThatPart() throws {
        let target = SettingsModel()
        let file = try SettingsTransfer.read(json(#""soundBell": {"on": false}, "soundAgentFinished": {"sound": "Blow"}"#), into: target, catalog: fileCatalog).get()
        apply(file, to: target)
        #expect(target.soundBell == EventSound(isOn: false, name: "Tink"))
        #expect(target.soundAgentFinished == EventSound(isOn: true, name: "Blow"))
        // "None" is a choice too.
        let none = try SettingsTransfer.read(json(#""soundCommandFailed": {"on": true, "sound": ""}"#), into: target, catalog: fileCatalog).get()
        #expect(none.changes.map(\.to) == ["Ses yok"])
    }

    @Test func aSoundThisMacLacksKeepsTheChoiceAndSaysSo() throws {
        let target = SettingsModel()
        let file = try SettingsTransfer.read(json(#""soundNeedsYou": {"on": true, "sound": "Submarine2"}"#), into: target, catalog: fileCatalog).get()
        #expect(file.changes.isEmpty)
        #expect(file.remarks == ["“Submarine2” sesi bu Mac'te yok; ses aynı kaldı."])
        #expect(target.soundNeedsYou == SoundEvent.needsYou.defaultChoice)
        // The switch beside a sound this Mac lacks still travels: an event the file turns off is off here too.
        let partly = try SettingsTransfer.read(json(#""soundBell": {"on": false, "sound": "Submarine2"}"#), into: target, catalog: fileCatalog).get()
        #expect(partly.changes.map(\.to) == [SettingsKitStrings.off])
        #expect(partly.remarks == ["“Submarine2” sesi bu Mac'te yok; ses aynı kaldı."])
        apply(partly, to: target)
        #expect(target.soundBell == EventSound(isOn: false, name: "Tink"))
        // Without a list of this Mac's sounds a clean name travels; a damaged one does not.
        let open = TransferCatalog(fontFamilies: ["Menlo"], mascots: [])
        #expect(try SettingsTransfer.read(json(#""soundNeedsYou": {"sound": "Submarine2"}"#), into: target, catalog: open).get().changes.count == 1)
        let title = SettingsKitStrings.title(of: .soundNeedsYou).lowercased(with: Locale(identifier: "tr_TR"))
        #expect(SettingsTransfer.read(json(#""soundNeedsYou": "Glass""#), into: target, catalog: fileCatalog) == .failure(.damaged(title)))
        #expect(SettingsTransfer.read(json(#""soundNeedsYou": {"on": "yes"}"#), into: target, catalog: fileCatalog) == .failure(.damaged(title)))
        #expect(SettingsTransfer.read(json(#""soundNeedsYou": {"sound": 3}"#), into: target, catalog: fileCatalog) == .failure(.damaged(title)))
    }

    // MARK: the page

    /// The pointer's shortcut on the stage: no stop for the keyboard or VoiceOver (the row under the stage is that).
    private func capsule(in view: SettingsWindowView) throws -> PointerSurfaceView {
        try #require(view.surfaces(in: view).first { $0.surface.voice.label == SettingsKitStrings.sounds && $0.surface.voice.role == .button })
    }

    /// The stage's speaker capsule opens the Sounds section, by the pointer, the keyboard and VoiceOver (pack9: the row
    /// under the stage's states it replaced cost Notch 52 pt), as the user's choice (the window remembers it). It is one
    /// stop, says whether the sounds play, and is in sight as Notch opens. (In the surface it opened a page of Notch with
    /// "‹ Notch" back; in the window the sidebar leads back.)
    @Test func theStagesCapsuleOpensTheSoundsSection() throws {
        let S = SettingsKitStrings.self
        let (view, window) = surface(section: .notch)
        defer { window.close() }
        var chosen: [SettingsWindowSection] = []
        view.onSectionChange = { chosen.append($0) }
        let capsule = try control(S.sounds, in: view)
        #expect(capsule.isAccessibilityElement() && capsule.acceptsFirstResponder)
        #expect(capsule.accessibilityValue() as? String == S.on)
        #expect(view.focusOrder().filter { $0.accessibilityLabel() == S.sounds }.count == 1)
        #expect(view.surfaces(in: view).filter { $0.surface.voice.label == S.sounds }.count == 1, "no second way that VoiceOver would meet")
        // On the stage, in its lower right corner, before the mascot and the switches.
        let frame = capsule.convert(capsule.bounds, to: view)
        let stage = try stage(in: view)
        #expect(stage.contains(frame) && frame.midX > stage.midX && frame.midY < stage.midY, "\(frame) on \(stage)")
        #expect(abs(frame.height - SoundsCapsule.height) < 0.5)
        let order = view.focusOrder().compactMap { $0.accessibilityLabel() }
        #expect((order.firstIndex(of: S.sounds) ?? .max) < (order.firstIndex(of: S.showStatusWhileHidden) ?? -1), "\(order)")
        try press(S.sounds, in: view)
        #expect(view.section == .sounds && chosen == [.sounds])
        view.show(.notch)
        settle(view)
        // The pointer's way.
        #expect(try self.capsule(in: view).accessibilityPerformPress())
        settle(view)
        #expect(view.section == .sounds)
        view.show(.notch)
        settle(view)
        // Off, the capsule says so.
        view.model.soundsEnabled = false
        settle(view)
        #expect(try control(S.sounds, in: view).accessibilityValue() as? String == S.off)
    }

    /// The stage (the desktop picture with the island), in the view's coordinates.
    private func stage(in view: SettingsWindowView) throws -> CGRect {
        let stage = try #require(view.surfaces(in: view).first { $0.surface.voice.label == SettingsKitStrings.notchPreview })
        return stage.convert(stage.bounds, to: view)
    }

    /// The main switch, the volume, a line per event (the accounts' only while that feature is on), "Also when I'm
    /// looking" and the default sounds, every one a control with its name.
    /// The names of the page's controls, as VoiceOver reads them.
    static func pageLabels(accounts: Bool) -> [String] {
        let S = SettingsKitStrings.self
        var wanted = [S.notch, S.playSounds, S.volume]
        for event in SoundsPage.events(accounts: accounts) {
            wanted += [S.playSound(event.defaultSound), S.soundFor(S.name(of: event)), S.name(of: event)]
        }
        return wanted + [S.alsoWhenLooking, S.defaultSounds]
    }

    @Test func thePageHasEveryControl() throws {
        for accounts in [false, true] {
            let (view, window) = surface { $0.claudeAccounts = accounts }
            defer { window.close() }
            let labels = view.focusOrder().compactMap { $0.accessibilityLabel() }
            let S = SettingsKitStrings.self
            // No "‹ Notch" in the window: Sounds is a section of its own.
            let wanted = Self.pageLabels(accounts: accounts).filter { $0 != S.notch }
            #expect(wanted.allSatisfy(labels.contains), "\(labels)")
            #expect(labels.contains(S.soundFor(S.name(of: .accountSwitched))) == accounts)
        }
    }

    @Test func aChipPlaysItsSoundAndItsListChoosesAnother() throws {
        let (view, window) = surface()
        defer { window.close() }
        let S = SettingsKitStrings.self
        try press(S.playSound("Glass"), in: view)
        #expect(previews.names == ["Glass"])
        try press(S.soundFor(S.name(of: .needsYou)), in: view)
        let list = try #require(view.openListForTesting())
        let rows = try #require(list.accessibilityChildren() as? [NSAccessibilityElement]).compactMap { $0.accessibilityLabel() }
        #expect(rows == [S.noSound] + Self.catalog.system + Self.catalog.user)
        let open = try #require(view.state.popUp)
        // The list is wider than the chip and keeps its right edge, inside the window.
        #expect(open.placement.frame.width > open.anchor.width && abs(open.placement.frame.maxX - open.anchor.maxX) < 0.5)
        #expect(open.placement.frame.minX >= PopUpMetrics.margin - 0.5)
        #expect(open.items.compactMap(\.groupTitle) == ["macOS", S.yourSounds])
        let ping = try #require((list.accessibilityChildren() as? [NSAccessibilityElement])?.first { $0.accessibilityLabel() == "Ping" })
        #expect(ping.accessibilityPerformPress())
        settle(view)
        #expect(view.model.soundNeedsYou == EventSound(isOn: true, name: "Ping"))
        #expect(previews.names == ["Glass", "Ping"])
        // A sound for an event that was off turns it on; "No sound" keeps the switch as it is and plays nothing.
        view.model.soundBell.isOn = false
        settle(view)
        try press(S.soundFor(S.name(of: .bell)), in: view)
        let hero = try #require((view.openListForTesting()?.accessibilityChildren() as? [NSAccessibilityElement])?.first { $0.accessibilityLabel() == "Hero" })
        #expect(hero.accessibilityPerformPress())
        settle(view)
        #expect(view.model.soundBell == EventSound(isOn: true, name: "Hero"))
        try press(S.soundFor(S.name(of: .bell)), in: view)
        let none = try #require((view.openListForTesting()?.accessibilityChildren() as? [NSAccessibilityElement])?.first { $0.accessibilityLabel() == S.noSound })
        #expect(none.accessibilityPerformPress())
        settle(view)
        #expect(view.model.soundBell == EventSound(isOn: true, name: ""))
        #expect(previews.names == ["Glass", "Ping", "Hero"])
        #expect(!view.focusOrder().contains { $0.accessibilityLabel() == S.playSound("") })
    }

    @Test func aChosenSoundThisMacLacksStaysListedAndSaysSo() {
        let list = SoundChip.items(catalog: Self.catalog, chosen: "Submarine2")
        #expect(list.names.prefix(2) == ["", "Submarine2"] && list.selected == 1)
        #expect(list.items[1].trailing == SettingsKitStrings.notOnThisMac)
        let known = SoundChip.items(catalog: Self.catalog, chosen: "Kedi")
        #expect(known.names[known.selected] == "Kedi" && known.items[known.selected].groupTitle == SettingsKitStrings.yourSounds)
        let none = SoundChip.items(catalog: .empty, chosen: "")
        #expect(none.names == [""] && none.selected == 0)
    }

    @Test func switchesAndTheVolumeWrite() throws {
        let (view, window) = surface()
        defer { window.close() }
        let S = SettingsKitStrings.self
        try press(S.name(of: .bell), in: view)
        #expect(!view.model.soundBell.isOn)
        try press(S.alsoWhenLooking, in: view)
        #expect(view.model.soundsWhenLooking)
        try press(S.defaultSounds, in: view)
        #expect(view.model.soundBell.isOn && !view.model.soundsWhenLooking)
        // The volume moves by the keyboard's step, and the level is heard once, as the first event's sound.
        let volume = try control(S.volume, in: view)
        #expect(volume.accessibilityPerformIncrement())
        settle(view)
        #expect(abs(view.model.soundVolume - 0.65) < 0.001)
        #expect(previews.names == ["Glass"])
        try press(S.playSounds, in: view)
        #expect(!view.model.soundsEnabled)
    }

    /// The lines a text needs at a width, as TextKit breaks it.
    static func lines(_ text: String, size: CGFloat, width: CGFloat) -> Int {
        let storage = NSTextStorage(string: text, attributes: [.font: NSFont.systemFont(ofSize: size)])
        let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        let layout = NSLayoutManager()
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)
        var lines = 0, index = 0
        while index < layout.numberOfGlyphs {
            var range = NSRange()
            layout.lineFragmentRect(forGlyphAt: index, effectiveRange: &range)
            index = max(index + 1, NSMaxRange(range))
            lines += 1
        }
        return lines
    }

    /// pack9: the stage's capsule with its words lies inside the stage's lower right corner, under the island's card, in
    /// every shipped language and the pseudo one, with the sounds on and off. (The surface's `notchFitsInEveryLanguage`
    /// held Notch to 688 pt; the window's room is `SettingsWindowTests.notchFitsTheFirstSize`'s.)
    @Test(arguments: AppLanguages.codes + ["pseudo"]) func theStagesCapsuleKeepsItsWordsInEveryLanguage(language code: String) throws {
        let language = try #require(code == "pseudo" ? PseudoLanguage.make() : SettingsKitStrings.Language.shipped(code))
        try LanguageScope.$code.withValue(code == "pseudo" ? "en" : code) { try SettingsKitStrings.$language.withValue(language) {
            for on in [true, false] {
                let note: Comment = "\(code), sounds \(on ? "on" : "off")"
                let (view, window) = surface(section: .notch) { $0.soundsEnabled = on }
                defer { window.close() }
                let stage = try stage(in: view)
                let capsule = try control(SettingsKitStrings.sounds, in: view)
                let frame = capsule.convert(capsule.bounds, to: view)
                #expect(stage.insetBy(dx: 4, dy: 4).contains(frame), "\(note): \(frame) on \(stage)")
                // Under the island's card (98 pt from the stage's top; AppKit's y goes up) and in its right half.
                #expect(frame.maxY <= stage.maxY - 98 && frame.midX > stage.midX, "\(note): \(frame) on \(stage)")
                // Its words whole: 10 + the speaker (≈ 14) + 5 + the name + 5 + the state + 5 + the chevron (≈ 6) + 10.
                let name = (SettingsKitStrings.sounds as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .semibold)]).width
                let state = ((on ? SettingsKitStrings.on : SettingsKitStrings.off) as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .medium)]).width
                #expect(frame.width + 0.5 >= 10 + 5 + name + 5 + state + 5 + 10, "\(note): \(name) + \(state) in \(frame.width)")
            }
        } }
    }

    // MARK: pictures

    /// With `ZEMBIL_SETTINGS_PICTURES=<folder>`: the page in English and Turkish, dark (wombat) and light (gun), a chip's
    /// list open, sounds off, and the Notch section with the stage's sounds capsule (also with the sounds off).
    @Test func pictures() throws {
        guard ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"]?.isEmpty == false else { return }
        for code in ["en", "tr"] {
            let language = try #require(SettingsKitStrings.Language.shipped(code))
            try LanguageScope.$code.withValue(code) { try SettingsKitStrings.$language.withValue(language) {
                for theme in ["wombat", "gun"] {
                    let (view, window) = surface(theme: theme) { $0.claudeAccounts = true }
                    try picture(view, name: "sounds-page-\(code)-\(theme)")
                    window.close()
                    let (list, listWindow) = surface(theme: theme)
                    try picture(list, name: "sounds-list-\(code)-\(theme)") {
                        try self.press(SettingsKitStrings.soundFor(SettingsKitStrings.name(of: .agentFinished)), in: list)
                    }
                    listWindow.close()
                    let (notch, notchWindow) = surface(section: .notch, theme: theme)
                    try Pictures.write(notch, name: "sounds-notch-\(code)-\(theme)")
                    notchWindow.close()
                }
                let (off, window) = surface(theme: "wombat") { $0.soundsEnabled = false }
                try picture(off, name: "sounds-off-\(code)")
                window.close()
                let (notchOff, notchOffWindow) = surface(section: .notch, theme: "wombat") { $0.soundsEnabled = false }
                try Pictures.write(notchOff, name: "sounds-notch-off-\(code)")
                notchOffWindow.close()
            } }
        }
    }

    /// As `Pictures.write`, kept in the window (a list goes when the view leaves it), then `action`.
    private func picture(_ view: SettingsWindowView, name: String, then action: () throws -> Void = {}) throws {
        guard let folder = ProcessInfo.processInfo.environment["ZEMBIL_SETTINGS_PICTURES"], !folder.isEmpty else { return }
        let frame = NSView(frame: view.bounds.insetBy(dx: -12, dy: -12).offsetBy(dx: 12, dy: 12))
        frame.wantsLayer = true
        frame.layer?.backgroundColor = NSColor(white: 0.13, alpha: 1).cgColor
        let window = view.window
        window?.contentView?.addSubview(frame)
        frame.addSubview(view)
        view.setFrameOrigin(CGPoint(x: 12, y: 12))
        settle(view)
        try action()
        frame.layoutSubtreeIfNeeded()
        let rep = try #require(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        frame.cacheDisplay(in: frame.bounds, to: rep)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }
}
