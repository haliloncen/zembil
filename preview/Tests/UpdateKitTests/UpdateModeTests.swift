import Foundation
import Testing
@testable import UpdateKit

/// The package folder (preview/), from this file.
let packageFolder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

private let home = URL(fileURLWithPath: "/Users/someone", isDirectory: true)
nonisolated(unsafe) private let releaseInfo: [String: Any] = [
    UpdateInfoKey.channel: "release", UpdateInfoKey.feedURL: "https://zembil.halil.works/appcast.xml", UpdateInfoKey.publicKey: UpdateConfiguration.publicKey,
]
nonisolated(unsafe) private let developmentInfo: [String: Any] = [UpdateInfoKey.channel: "development", UpdateInfoKey.publicKey: UpdateConfiguration.publicKey]

@Suite("Updates: who runs the updater")
@MainActor
struct UpdateModeTests {
    @Test func agentRunsNeverUpdate() {
        for arguments in [["Zembil", "--no-hotkey"], ["Zembil", "--ctl-target", "upd"], ["Zembil", "--no-hotkey", "--ctl-target", "x"]] {
            #expect(UpdateMode.resolve(agentRun: false, arguments: arguments, info: releaseInfo, home: home) == .off("agent run"), "\(arguments)")
            #expect(UpdateMode.resolve(agentRun: false, arguments: arguments, info: developmentInfo, home: home) == .off("agent run"), "\(arguments)")
        }
    }

    /// The app's own answer counts too, whatever the arguments say (main.swift reads only --no-hotkey).
    @Test func theAppsAgentRunAnswerTurnsItOff() {
        #expect(UpdateMode.resolve(agentRun: true, arguments: ["Zembil"], info: releaseInfo, home: home) == .off("agent run"))
        #expect(UpdateMode.resolve(agentRun: true, arguments: ["Zembil"], info: developmentInfo, home: home) == .off("agent run"))
        #expect(UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: releaseInfo, home: home).isOn)
    }

    /// No Sparkle object, no check, no connection: the agent run's updater is the disabled one and Sparkle's is never made.
    @Test func anAgentRunMakesNoSparkleUpdater() {
        let before = SparkleUpdater.made
        let updater = Updaters.make(UpdateMode.resolve(agentRun: false, arguments: ["Zembil", "--no-hotkey"], info: releaseInfo, home: home))
        #expect(updater is DisabledUpdater)
        updater.start()
        updater.checkForUpdates()
        updater.checkInBackground()
        updater.setAutomatic(false)
        #expect(updater.installNow() == false)
        #expect(updater.state == .disabled)
        #expect(SparkleUpdater.made == before)
    }

    @Test func aBuildWithoutAChannelHasNothingToCheck() {
        #expect(UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: nil, home: home) == .off("no Info.plist"))
        #expect(UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: [:], home: home) == .off("no update channel in this build"))
        #expect(UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: [UpdateInfoKey.channel: "nightly"], home: home) == .off("no update channel in this build"))
        #expect(UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: [UpdateInfoKey.channel: "release"], home: home) == .off("no public key in this build"))
    }

    @Test func theReleaseChannelReadsTheWebsite() throws {
        guard case let .on(configuration) = UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: releaseInfo, home: home) else { Issue.record("off"); return }
        #expect(configuration.channel == .release)
        #expect(configuration.feedURL(devServerPort: nil) == URL(string: "https://zembil.halil.works/appcast.xml"))
        // The port of a development server plays no part.
        #expect(configuration.feedURL(devServerPort: 4321) == URL(string: "https://zembil.halil.works/appcast.xml"))
        #expect(UpdateConfiguration.releaseFeed.scheme == "https")
    }

    @Test func theDevelopmentChannelReadsTheLoopbackServer() throws {
        guard case let .on(configuration) = UpdateMode.resolve(agentRun: false, arguments: ["Zembil"], info: developmentInfo, home: home) else { Issue.record("off"); return }
        #expect(configuration.channel == .development)
        #expect(configuration.devFolder.path == "/Users/someone/Library/Application Support/Zembil/DevChannel")
        #expect(configuration.feedURL(devServerPort: nil) == nil)
        #expect(configuration.feedURL(devServerPort: 50123) == URL(string: "http://127.0.0.1:50123/appcast.xml"))
        var other = developmentInfo
        other[UpdateInfoKey.devFeedFolder] = "/tmp/feed"
        #expect(UpdateConfiguration(info: other, home: home)?.devFolder.path == "/tmp/feed")
        // A relative folder is not taken.
        other[UpdateInfoKey.devFeedFolder] = "feed"
        #expect(UpdateConfiguration(info: other, home: home)?.devFolder == UpdateConfiguration.defaultDevFolder(home: home))
    }

    /// What every packaged build carries; `bundle.sh` adds the channel, the feed and the build number.
    @Test func theAppsInfoPlistHasTheKeyAndTheDefaults() throws {
        let data = try Data(contentsOf: packageFolder.appendingPathComponent("bundle/Info.plist"))
        let info = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(info["SUPublicEDKey"] as? String == "226ZXy2XK/kIYBk3N3rRtwTaT2QY88sMs/zJ9KjjCJk=")
        #expect(info["SUPublicEDKey"] as? String == UpdateConfiguration.publicKey)
        #expect(Data(base64Encoded: UpdateConfiguration.publicKey)?.count == 32)
        #expect(info["SUEnableAutomaticChecks"] as? Bool == true)
        #expect(info["SUAutomaticallyUpdate"] as? Bool == true)
        #expect(info["SUScheduledCheckInterval"] as? Int == 86400)
        #expect(info["SUVerifyUpdateBeforeExtraction"] as? Bool == true)
        // Set at packaging time, never in the source plist.
        #expect(info[UpdateInfoKey.channel] == nil)
        #expect(info[UpdateInfoKey.feedURL] == nil)
    }
}
