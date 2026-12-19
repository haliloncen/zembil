import CoreServices
import Foundation

/// Whether this launch is the system opening Zembil at login.
///
/// The public way: when the system opens a login item it sends the app its 'oapp' Apple event (`kAEOpenApplication`)
/// with the property `keyAEPropData` set to `keyAELaunchedAsLogInItem` ('lgit'; AERegistry.h: "If present in a
/// kAEOpenApplication event, application was launched as a login item and probably shouldn't open up untitled documents").
/// AppKit hands that event over before `applicationDidFinishLaunching`; read it there, as `NSAppleEventManager`'s
/// current event. Any other launch (Finder, `open`, Spotlight, the Dock, guncelle.sh) has no such property.
public enum LoginLaunch {
    /// The test of one event; nil (no event at all, as in a bare executable) is no login launch.
    public static func isLoginLaunch(_ event: NSAppleEventDescriptor?) -> Bool {
        guard let event, event.eventClass == AEEventClass(kCoreEventClass), event.eventID == AEEventID(kAEOpenApplication),
              let property = event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData)) else { return false }
        return property.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
    }

    /// The event AppKit is handling now: call from `applicationDidFinishLaunching`, where that is the launch's 'oapp'.
    @MainActor public static func current() -> Bool { isLoginLaunch(NSAppleEventManager.shared().currentAppleEvent) }

    /// An 'oapp' event as the system sends it, for tests and `ctl`: with the login item's mark or without.
    public static func openEvent(asLoginItem: Bool) -> NSAppleEventDescriptor {
        let event = NSAppleEventDescriptor(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEOpenApplication), targetDescriptor: nil,
                                           returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        if asLoginItem {
            event.setParam(NSAppleEventDescriptor(enumCode: OSType(keyAELaunchedAsLogInItem)), forKeyword: AEKeyword(keyAEPropData))
        }
        return event
    }
}
