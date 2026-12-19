import AppKit
import IOKit.pwr_mgt

/// Whether somebody is presenting or sharing the screen, read from public signs without any permission, so that a stroll
/// does not walk into a talk or a call.
///
/// An app that keeps the display awake is not enough by itself: a browser does that for a film in a tab in the background,
/// Slack and Discord for a huddle, a voice channel or a clip, and the owner watched no stroll for a whole morning because of
/// signs like that (on 2026-12-18 Slack held one for eight minutes with nobody presenting). It counts only when
/// - the displays are mirrored (a projector, AirPlay),
/// - the app is in front and one of its windows covers the whole display, the menu bar included (a slideshow, a film in
///   full screen, a call or a share in full screen),
/// - or the app is one that keeps the display awake only while it presents or records (`presenters`: Keynote, PowerPoint,
///   Screen Sharing, OBS, Loom, CleanShot, the screenshot UI).
/// Call and chat apps (`callers`) get no rule of their own: only the first two signs count for them.
///
/// Not seen: a screen shared from a browser or from a call app in an ordinary window. Without the Screen Recording
/// permission nothing public tells that apart from a call (2026-12-18: a known gap).
enum StrollPresence {
    enum Sign: Equatable, Sendable {
        case mirrored
        case fullScreen(app: String)
        case sharing(app: String)

        var line: String {
            // l10n-scan: off (log words, not UI)
            switch self {
            case .mirrored: return "presenting: mirrored"
            case .fullScreen(let a): return "presenting: full screen \(a)"
            case .sharing(let a): return "presenting: \(a)"
            }
            // l10n-scan: on
        }
    }

    /// One app that keeps a display awake, as the power management lists it.
    struct Holder: Equatable, Sendable {
        /// The app's bundle id (a helper counts as the app around it).
        var app: String
        /// It is the frontmost app.
        var front = false
        /// One of its windows covers the whole display, menu bar included.
        var coversDisplay = false
    }

    // l10n-scan: off (bundle ids, not UI)
    /// Apps that keep the display awake only while they present, show a shared screen or record: that alone says enough.
    static let presenters: Set<String> = [
        "com.apple.iWork.Keynote", "com.microsoft.Powerpoint", "com.apple.ScreenSharing", "com.obsproject.obs-studio",
        "com.loom.desktop", "com.getcleanshot.app", "com.apple.screencaptureui",
    ]
    // l10n-scan: on

    // l10n-scan: off (bundle ids, not UI)
    /// Call and chat apps: they keep the display awake for any call, huddle, voice channel or clip, presenting or not. On
    /// their own they mean nothing; they count like every other app, in front and over the whole display. Listed for the
    /// tests and so that nobody moves them back into `presenters`.
    static let callers: Set<String> = [
        "com.apple.FaceTime", "us.zoom.xos", "com.microsoft.teams2", "com.microsoft.teams", "com.cisco.webexmeetingsapp",
        "com.webex.meetingmanager", "Cisco-Systems.Spark", "com.tinyspeck.slackmacgap", "com.hnc.Discord",
    ]
    // l10n-scan: on

    /// What the signs say. Pure.
    static func sign(mirrored: Bool, holders: [Holder]) -> Sign? {
        if mirrored { return .mirrored }
        for h in holders {
            if presenters.contains(h.app) { return .sharing(app: h.app) }
            if h.front, h.coversDisplay { return .fullScreen(app: h.app) }
        }
        return nil
    }

    /// The signs now, for the display the creature lives on. Asked only when a stroll is due: a look at the power
    /// assertions and, when one of them belongs to the app in front, at that app's windows.
    static func now(display: CGDirectDisplayID) -> Sign? {
        let mirrored = CGDisplayIsInMirrorSet(display) != 0
        if mirrored { return .mirrored }
        return sign(mirrored: false, holders: holders(display: display))
    }

    private static func holders(display: CGDirectDisplayID) -> [Holder] {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess, let byProcess = raw?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return [] }
        let awake: Set<String> = [kIOPMAssertPreventUserIdleDisplaySleep as String, "NoDisplaySleepAssertion"]
        let front = NSWorkspace.shared.frontmostApplication
        var out: [Holder] = []
        for (pid, list) in byProcess {
            guard list.contains(where: { awake.contains($0[kIOPMAssertionTypeKey as String] as? String ?? "") }),
                  let app = bundleID(pid.int32Value) else { continue }
            var h = Holder(app: app)
            if let front, front.bundleIdentifier == app {
                h.front = true
                h.coversDisplay = covers(display, owner: front.processIdentifier)
            }
            out.append(h)
        }
        return out
    }

    /// The bundle id of the app a process belongs to: a helper inside an app counts as that app.
    private static func bundleID(_ pid: pid_t) -> String? {
        guard let running = NSRunningApplication(processIdentifier: pid) else { return nil }
        guard let url = running.bundleURL else { return running.bundleIdentifier }
        // The outermost .app around it.
        var outer: URL?
        var u = url
        while u.pathComponents.count > 1 {
            if u.pathExtension == "app" { outer = u }
            u.deleteLastPathComponent()
        }
        return outer.flatMap { Bundle(url: $0)?.bundleIdentifier } ?? running.bundleIdentifier
    }

    /// A window of `owner` lies over the whole display, its menu bar included.
    private static func covers(_ display: CGDirectDisplayID, owner: pid_t) -> Bool {
        let screen = CGDisplayBounds(display)
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.contains { w in
            guard w[kCGWindowOwnerPID as String] as? Int32 == owner, let b = w[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b as CFDictionary) else { return false }
            return r.insetBy(dx: -2, dy: -2).contains(screen)
        }
    }
}
