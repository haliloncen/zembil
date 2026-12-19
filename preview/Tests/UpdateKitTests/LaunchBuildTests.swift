import Foundation
import Testing
@testable import UpdateKit

/// The first launch of a newer build says "Zembil updated" on the island (owner, 2026-12-18).
struct LaunchBuildTests {
    @Test func aNewerBuildIsAnUpdate() {
        #expect(LaunchBuild.wasUpdated(last: "202612181629", current: "202612181654", updaterRanBefore: true))
        #expect(LaunchBuild.wasUpdated(last: "202612181629", current: "202612181654", updaterRanBefore: false))
        #expect(!LaunchBuild.wasUpdated(last: "202612181654", current: "202612181654", updaterRanBefore: true), "the same build again")
        #expect(!LaunchBuild.wasUpdated(last: "202612181654", current: "202612181629", updaterRanBefore: true), "an older copy put back")
        #expect(!LaunchBuild.wasUpdated(last: "x", current: "202612181654", updaterRanBefore: true))
        #expect(!LaunchBuild.wasUpdated(last: nil, current: "2", updaterRanBefore: false), "a first install")
        #expect(LaunchBuild.wasUpdated(last: nil, current: "202612181700", updaterRanBefore: true), "the builds before the rule kept no number")
        #expect(!LaunchBuild.wasUpdated(last: "1", current: "0.2", updaterRanBefore: true))
    }

    @Test func eachLaunchKeepsItsNumber() throws {
        let name = "zembil-launchbuild-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(!LaunchBuild.note(current: "202612181629", in: defaults), "first install")
        #expect(defaults.string(forKey: LaunchBuild.key) == "202612181629")
        #expect(!LaunchBuild.note(current: "202612181629", in: defaults))
        #expect(LaunchBuild.note(current: "202612181654", in: defaults))
        #expect(!LaunchBuild.note(current: "202612181654", in: defaults), "once")
        defaults.removeObject(forKey: LaunchBuild.key)
        defaults.set(Date(), forKey: LaunchBuild.sparkleLastCheck)
        #expect(LaunchBuild.note(current: "202612181700", in: defaults), "a copy from before the rule that the updater had run in")
    }

    @Test func theWordsAreTranslated() {
        #expect(UpdateKitStrings.updated == "Zembil updated")
    }
}
