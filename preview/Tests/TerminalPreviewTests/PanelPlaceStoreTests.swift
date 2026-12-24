import Foundation
import PanelKit
import SettingsKit
import Testing
@testable import TerminalPreview

@MainActor
struct PanelPlaceStoreTests {
    /// What 1.0.1 stored comes back as it was: the arrangement and its size. A free panel is stored beside them, under names
    /// 1.0.1 does not read, and comes back where it was left.
    @Test func aFreePanelIsStoredBesideTheArrangements() throws {
        let name = "zembil.tests.place.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set([63.5, 41.5], forKey: "size.orta")
        defaults.set("orta", forKey: "preset")
        let settings = Settings(defaults: defaults)
        #expect(settings.model.position == .orta && settings.model.size == PanelSize(width: 63.5, height: 41.5, place: 50, drop: 50))
        #expect(settings.model.sizes[.free] == nil)

        let free = PanelSize(width: 40, height: 60, place: 0, drop: 72.5)
        settings.model.setSilently {
            $0.sizes[.free] = free
            $0.position = .free
        }
        settings.store(.size)
        settings.store(.position)
        let again = Settings(defaults: defaults).model
        #expect(again.position == .free && again.size == free)
        #expect(defaults.array(forKey: "size.orta") as? [Double] == [63.5, 41.5])
        // Taken back ("Geri al"): there was none.
        settings.model.setSilently { $0.sizes[.free] = nil }
        settings.store(.size)
        #expect(Settings(defaults: defaults).model.sizes[.free] == nil)
    }

    /// "Hide when you switch to another app" is off until it was turned on, and stays as it was left.
    @Test func theLeavingPanelIsStored() throws {
        let name = "zembil.tests.leaving.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = Settings(defaults: defaults)
        #expect(!settings.model.hideOnFocusLoss)
        for on in [true, false] {
            settings.model.setSilently { $0.hideOnFocusLoss = on }
            settings.store(.hideOnFocusLoss)
            #expect(Settings(defaults: defaults).model.hideOnFocusLoss == on)
        }
    }
}
