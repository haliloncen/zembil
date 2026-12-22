import Foundation
import IdentityKit
import Testing

/// The settings' move from an earlier bundle identifier, with throwaway preference domains only: names made for the test
/// (`works.halil.zembil.tests.move-<uuid>-…`), removed afterwards. Zembil's own domains are never read or written here.
@Suite struct SettingsMoveTests {
    /// Two fresh domains, the earlier one and the new one, and their removal.
    final class Domains {
        let old: String, new: String

        init() {
            let run = "works.halil.zembil.tests.move-\(UUID().uuidString.lowercased())"
            old = run + "-old"
            new = run + "-new"
        }

        func defaults(_ name: String) -> UserDefaults { UserDefaults(suiteName: name)! }
        /// What the domain itself holds, as `defaults read` would print it.
        func stored(_ name: String) -> [String: Any] { UserDefaults.standard.persistentDomain(forName: name) ?? [:] }

        /// Removed as the Sparkle probe's domain is (UpdateKitTests): emptied, deleted through cfprefsd (`defaults delete`),
        /// then its file, because on macOS 27 both leave an empty plist behind (measured).
        deinit {
            let preferences = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences")
            for name in [old, new] {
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

    @Test func everyValueOfTheEarlierDomainComesOverOnce() {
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
        // Changed afterwards on both sides: the new value stays, the old one does not come again.
        app.set("nord", forKey: "theme")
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

    // MARK: the identifier

    private static let package = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    @Test func theBundleCarriesTheIdentifierAndAPlainVersion() throws {
        let data = try Data(contentsOf: Self.package.appendingPathComponent("bundle/Info.plist"))
        let info = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(info["CFBundleIdentifier"] as? String == ZembilIdentity.bundleID)
        // A plain version number for Sparkle and Homebrew, in the form release.sh takes (1.0.0 for the first release).
        let version = try #require(info["CFBundleShortVersionString"] as? String)
        #expect(version.wholeMatch(of: /[0-9]+\.[0-9]+(\.[0-9]+)?/) != nil, "\(version)")
    }
}
