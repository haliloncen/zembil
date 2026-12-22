import Foundation
import PanelKit
import SettingsKit
import Testing
@testable import TerminalPreview

@MainActor
struct PanelPlaceStoreTests {
    /// What 1.0.1 stored has no place: the panel is centred as before. A place comes back, and the size stays readable for 1.0.1.
    @Test func thePlaceIsStoredBesideTheSize() throws {
        let name = "zembil.tests.place.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set([63.5, 41.5], forKey: "size.ust")
        #expect(Settings(defaults: defaults).panelSizes[.ust] == PanelSize(width: 63.5, height: 41.5, place: 50))

        let settings = Settings(defaults: defaults)
        settings.model.setSilently { $0.sizes[.ust] = SettingsSize(width: 40, height: 60, place: 0) }
        settings.store(.size)
        #expect(Settings(defaults: defaults).panelSizes[.ust] == PanelSize(width: 40, height: 60, place: 0))
        #expect(defaults.array(forKey: "size.ust") as? [Double] == [40, 60])
    }
}
