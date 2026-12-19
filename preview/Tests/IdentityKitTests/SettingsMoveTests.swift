import Foundation
import IdentityKit
import LoginItemKit
import Testing

/// The settings' move from an earlier bundle identifier, with throwaway preference domains only: names made for the test
/// (`works.halil.zembil.tests.move-<uuid>-…`), removed afterwards. Zembil's own domains are never read or written here.
@Suite struct SettingsMoveTests {
    /// Two fresh domains, the earlier one and the new one, and their removal.
    final class Domains {
        let old: String, new: String
        private var made: [String]

        init(_ extra: Int = 0) {
            let run = "works.halil.zembil.tests.move-\(UUID().uuidString.lowercased())"
            old = run + "-old"
            new = run + "-new"
            made = [old, new] + (0..<extra).map { "\(run)-earlier\($0)" }
        }

        func extra(_ index: Int) -> String { made[2 + index] }
        func defaults(_ name: String) -> UserDefaults { UserDefaults(suiteName: name)! }
        /// What the domain itself holds, as `defaults read` would print it.
        func stored(_ name: String) -> [String: Any] { UserDefaults.standard.persistentDomain(forName: name) ?? [:] }

        /// Removed as the Sparkle probe's domain is (UpdateKitTests): emptied, deleted through cfprefsd (`defaults delete`),
        /// then its file, because on macOS 27 both leave an empty plist behind (measured).
        deinit {
            let preferences = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences")
            for name in made {
                UserDefaults.standard.removePersistentDomain(forName: name)
                CFPreferencesAppSynchronize(name as CFString)
                let delete = Process()
                delete.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
                delete.arguments = ["delete", name]
                delete.standardOutput = FileHandle.nullDevice
                delete.standardError = FileHandle.nullDevice
                if (try? delete.run()) != nil { delete.waitUntilExit() }
                try? FileManager.default.removeItem(at: preferences.appendingPathComponent("\(name).plist"))
            }
        }
    }

    /// A little of everything the app stores: words, numbers, flags, lists, dictionaries, data, a date, AppKit's own keys.
    private nonisolated(unsafe) static let sample: [String: Any] = [
        "theme": "dracula", "fontSize": 15.5, "notchStatus": false, "accountsMenuBarShowsVersion": 2,
        "size.top": [900.0, 420.0], "hotKey": ["keyCode": 122, "modifiers": 0], "smartHintTips": Data([1, 2, 3]),
        "loginItem.registeredBy": "works.halil.terminal.preview", "ZembilLastLaunchedBuild": "202612190900",
        "AppleLanguages": ["tr"], "NSStatusItem Preferred Position Item-0": 1342.0, "SULastCheckTime": Date(timeIntervalSince1970: 1_766_000_000),
    ]

    private func fill(_ name: String, in domains: Domains, with values: [String: Any] = sample) {
        let defaults = domains.defaults(name)
        for (key, value) in values { defaults.set(value, forKey: key) }
    }

    @Test func everyValueOfTheEarlierDomainComesOver() {
        let d = Domains()
        fill(d.old, in: d)
        let before = d.stored(d.old)
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .moved(from: d.old, keys: Self.sample.count))
        let moved = d.stored(d.new)
        for (key, value) in Self.sample {
            #expect((moved[key] as? NSObject) == (value as? NSObject), "\(key)")
        }
        #expect(moved[SettingsMove.markerKey] as? String == d.old)
        #expect(moved.count == Self.sample.count + 1)
        // Read through UserDefaults as the app reads them, types kept.
        let app = d.defaults(d.new)
        #expect(app.string(forKey: "theme") == "dracula" && app.double(forKey: "fontSize") == 15.5 && app.object(forKey: "notchStatus") as? Bool == false)
        #expect(app.data(forKey: "smartHintTips") == Data([1, 2, 3]) && app.stringArray(forKey: "AppleLanguages") == ["tr"])
        // The earlier domain is only read.
        #expect(NSDictionary(dictionary: d.stored(d.old)) == NSDictionary(dictionary: before))
    }

    @Test func itRunsOnce() {
        let d = Domains()
        fill(d.old, in: d)
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .moved(from: d.old, keys: Self.sample.count))
        // Changed afterwards on both sides: the new value stays, the old one does not come again.
        d.defaults(d.new).set("nord", forKey: "theme")
        d.defaults(d.old).set("solarized", forKey: "theme")
        d.defaults(d.old).set(true, forKey: "restoreTabs")
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .alreadyDone)
        #expect(d.defaults(d.new).string(forKey: "theme") == "nord")
        #expect(d.stored(d.new)["restoreTabs"] == nil)
    }

    /// What the system wrote into the new domain before the first launch is kept; the rest comes over.
    @Test func aValueTheNewDomainHasIsNeverOverwritten() {
        let d = Domains()
        fill(d.old, in: d)
        fill(d.new, in: d, with: ["NSStatusItem Preferred Position Item-0": 200.0, "AppleLanguages": ["de"]])
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .moved(from: d.old, keys: Self.sample.count - 2))
        let moved = d.stored(d.new)
        #expect(moved["NSStatusItem Preferred Position Item-0"] as? Double == 200)
        #expect(moved["AppleLanguages"] as? [String] == ["de"])
        #expect(moved["theme"] as? String == "dracula" && moved["fontSize"] as? Double == 15.5)
    }

    /// Somebody used Zembil under the new identifier already: two sets of settings are not mixed.
    @Test func aNewDomainWithSettingsOfItsOwnGetsNothing() {
        let d = Domains()
        fill(d.old, in: d)
        fill(d.new, in: d, with: ["theme": "nord"])
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .keptOwnSettings)
        let kept = d.stored(d.new)
        #expect(kept["theme"] as? String == "nord" && kept["fontSize"] == nil && kept["loginItem.registeredBy"] == nil)
        #expect(kept[SettingsMove.markerKey] as? String == "")
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .alreadyDone)
    }

    @Test func anEmptyEarlierDomainMovesNothingAndMarksIt() {
        let d = Domains()
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .nothingEarlier)
        #expect(d.stored(d.new).keys.sorted() == [SettingsMove.markerKey])
        #expect(d.stored(d.new)[SettingsMove.markerKey] as? String == "")
        #expect(d.stored(d.old).isEmpty)
        // Settings that turn up in the earlier domain later (an old build opened again) stay there.
        fill(d.old, in: d, with: ["theme": "dracula"])
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .alreadyDone)
        #expect(d.stored(d.new)["theme"] == nil)
    }

    @Test func theMarkerIsWhatKeepsItToOnce() {
        let d = Domains()
        fill(d.old, in: d, with: ["theme": "dracula"])
        fill(d.new, in: d, with: [SettingsMove.markerKey: ""])
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .alreadyDone)
        #expect(d.stored(d.new)["theme"] == nil)
        // An earlier domain's own marker (a move before it) is not carried along: the new one names its source.
        let e = Domains()
        fill(e.old, in: e, with: ["theme": "dracula", SettingsMove.markerKey: "works.halil.example.older"])
        #expect(SettingsMove.run(into: e.new, from: [e.old]) == .moved(from: e.old, keys: 1))
        #expect(e.stored(e.new)[SettingsMove.markerKey] as? String == e.old)
        // The marker and the system's keys are not Zembil's settings; everything else is.
        #expect(!SettingsMove.isZembilKey(SettingsMove.markerKey))
        for key in ["NSWindow Frame x", "AppleLanguages", "com.apple.something", "SUHasLaunchedBefore", "WebKitDeveloperExtras"] {
            #expect(!SettingsMove.isZembilKey(key), "\(key)")
        }
        for key in ["theme", "loginItem.registeredBy", "ZembilLastLaunchedBuild", "settingsWindow.frame", "hotKeyMovedToF1"] {
            #expect(SettingsMove.isZembilKey(key), "\(key)")
        }
    }

    /// Newest first: the first earlier domain that has anything is the one copied, and only that one.
    @Test func theNewestEarlierDomainWithSettingsIsCopied() {
        let d = Domains(2)
        let newest = d.extra(0), older = d.extra(1)
        fill(older, in: d, with: ["theme": "solarized", "fontSize": 12.0])
        #expect(SettingsMove.run(into: d.new, from: [newest, older]) == .moved(from: older, keys: 2))
        let e = Domains(2)
        fill(e.extra(0), in: e, with: ["theme": "dracula"])
        fill(e.extra(1), in: e, with: ["theme": "solarized", "fontSize": 12.0])
        #expect(SettingsMove.run(into: e.new, from: [e.extra(0), e.extra(1)]) == .moved(from: e.extra(0), keys: 1))
        #expect(e.stored(e.new)["fontSize"] == nil)
    }

    /// An old build (its identifier is an earlier one) neither reads nor writes anything.
    @Test func anEarlierIdentifierIsNotMovedIntoItself() {
        let d = Domains()
        fill(d.old, in: d, with: ["theme": "dracula"])
        #expect(SettingsMove.run(into: d.old, from: [d.old]) == .notMoving)
        #expect(d.stored(d.old).keys.sorted() == ["theme"])
        #expect(SettingsMove.run(into: "", from: [d.old]) == .notMoving)
    }

    /// After the move the login item's note is in the new domain: a user who had "open at login" on under the old
    /// identifier gets it registered once under the new one, without the old domain being asked.
    @MainActor @Test func theLoginItemFollowsTheMovedSettings() {
        let d = Domains()
        fill(d.old, in: d, with: ["theme": "dracula", LoginItemLedger.Key.registeredBy: d.old])
        #expect(SettingsMove.run(into: d.new, from: [d.old]) == .moved(from: d.old, keys: 2))
        var asked: [String] = []
        let ledger = LoginItemLedger(notes: d.defaults(d.new), bundleID: d.new, earlierIDs: [d.old], readEarlier: { asked.append($0); return nil })
        let system = MemoryLoginItemService(status: .notFound)
        let preference = LoginItemPreference(service: system)
        preference.onChange = { ledger.note($0) }
        #expect(ledger.carryOver(preference) == d.old)
        #expect(system.registerCalls == 1 && preference.isOn && asked.isEmpty)
        #expect(d.defaults(d.new).string(forKey: LoginItemLedger.Key.registeredBy) == d.new)
        // The earlier domain still says what it said.
        #expect(d.defaults(d.old).string(forKey: LoginItemLedger.Key.registeredBy) == d.old)
        // Off under the old identifier (no note): nothing is registered.
        let e = Domains()
        fill(e.old, in: e, with: ["theme": "dracula"])
        SettingsMove.run(into: e.new, from: [e.old])
        let quiet = MemoryLoginItemService(status: .notFound)
        let off = LoginItemLedger(notes: e.defaults(e.new), bundleID: e.new, earlierIDs: [e.old], readEarlier: { _ in nil })
        #expect(off.carryOver(LoginItemPreference(service: quiet)) == nil && quiet.registerCalls == 0)
    }

    // MARK: the identifiers

    private static let package = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    @MainActor @Test func theBundleCarriesTheIdentifierAndTheEarlierOnesAreKnown() throws {
        let data = try Data(contentsOf: Self.package.appendingPathComponent("bundle/Info.plist"))
        let info = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(info["CFBundleIdentifier"] as? String == ZembilIdentity.bundleID)
        #expect(ZembilIdentity.earlierIDs == ["works.halil.terminal.preview"])
        #expect(!ZembilIdentity.earlierIDs.contains(ZembilIdentity.bundleID))
        // The login item's carry-over and the settings' move know the same earlier identifiers.
        #expect(LoginItemLedger.earlierIDs == ZembilIdentity.earlierIDs)
        // A plain version number for Sparkle and Homebrew, in the form release.sh takes (1.0.0 for the first release).
        let version = try #require(info["CFBundleShortVersionString"] as? String)
        #expect(version.wholeMatch(of: /[0-9]+\.[0-9]+(\.[0-9]+)?/) != nil, "\(version)")
    }
}
