import Foundation

/// One thing the tour asks the user to try. Each is done by the real event in the app, never by a click on the note.
public enum TourTask: String, CaseIterable, Codable, Sendable {
    /// Hide the panel with the global key and bring it back.
    case toggle
    case newTab
    /// Drag a tab along the row.
    case moveTab
    /// Drag a tab to an edge of the panel, or ⌘D.
    case split
    /// Drag the line between two panes, or the panel's own edge.
    case resize
    case rename
    /// Rest the pointer on the small dial of a tab.
    case resources
    /// Click the island on the notch (or the capsule in the menu bar).
    case island
    case settings
    case theme
    /// The finale: another mascot, or how lively it is.
    case mascot

    /// Whether the app offers what the task needs.
    public func isOffered(in context: TourContext) -> Bool {
        switch self {
        case .island: context.island != .none
        default: true
        }
    }

    /// The event that does this task.
    public func isDone(by event: TourEvent) -> Bool {
        switch (self, event) {
        case (.newTab, .tabOpened), (.moveTab, .tabMoved), (.split, .split), (.resize, .resized), (.rename, .tabRenamed),
             (.resources, .resourcesPeeked), (.island, .islandClicked), (.settings, .settingsOpened), (.theme, .themeChanged),
             (.mascot, .mascotChanged): true
        default: false // `.toggle` needs two events, the guide keeps track of them
        }
    }

    /// Where the mascot looks while it holds this note: x −1 left … 1 right, y −1 up … 1 down.
    public var glance: (x: Double, y: Double) {
        switch self {
        case .toggle: (0, -0.4)
        case .newTab, .moveTab, .rename, .resources: (-0.3, -1)
        case .split: (-1, -0.2)
        case .resize: (-0.6, 0.4)
        case .island: (-0.2, -1)
        case .settings, .theme, .mascot: (0.2, -1)
        }
    }
}

/// What happened in the app. Task events do tasks; the others tell the tour when to step aside. The settings are a window
/// of their own (feat/v2-sw-wire): opening them only does the settings task, and nothing covers the panel's note.
public enum TourEvent: Equatable, Sendable {
    case panelShown, panelHidden
    case tabOpened, tabMoved, split, resized, tabRenamed, resourcesPeeked, islandClicked
    case settingsOpened, themeChanged, mascotChanged
    /// A key went to the shell (no ⌘ or ⌃): the user is working.
    case typed
    /// A command started or ended in a pane on screen.
    case busy, free

    public static let all: [TourEvent] = [
        .panelShown, .panelHidden, .tabOpened, .tabMoved, .split, .resized, .tabRenamed, .resourcesPeeked, .islandClicked,
        .settingsOpened, .themeChanged, .mascotChanged, .typed, .busy, .free,
    ]

    /// The ctl and log form.
    public var name: String { "\(self)" }

    public init?(name: String) {
        guard let event = Self.all.first(where: { $0.name.lowercased() == name.lowercased() }) else { return nil }
        self = event
    }
}

/// Where the island lives, for the wording of its task; `.none` leaves the task out.
public enum TourIsland: String, Sendable { case notch, capsule, none }

/// What only the app knows, for wording and for which tasks are offered.
public struct TourContext: Equatable, Sendable {
    /// The global key as the app shows it ("F1"); empty while it is not Zembil's alone, and the toggle task names the menu.
    public var keyLabel: String
    public var tabCount: Int
    /// Panes in the tab on screen.
    public var paneCount: Int
    public var island: TourIsland

    public init(keyLabel: String = "F1", tabCount: Int = 1, paneCount: Int = 1, island: TourIsland = .notch) {
        self.keyLabel = keyLabel
        self.tabCount = tabCount
        self.paneCount = paneCount
        self.island = island
    }
}

/// What is kept between launches.
public struct TourProgress: Equatable, Sendable {
    public var done: Set<TourTask>
    /// "Do not show again".
    public var muted: Bool
    /// The first launch opened the panel for the welcome.
    public var welcomed: Bool
    /// The last note was seen.
    public var finished: Bool

    public init(done: Set<TourTask> = [], muted: Bool = false, welcomed: Bool = false, finished: Bool = false) {
        self.done = done
        self.muted = muted
        self.welcomed = welcomed
        self.finished = finished
    }
}

/// Reads and writes the progress. With no defaults (agent runs) it lives in memory only.
@MainActor
public final class TourStore {
    public enum Key {
        public static let done = "tour.done"
        public static let muted = "tour.muted"
        public static let welcomed = "tour.welcomed"
        public static let finished = "tour.finished"
        public static let all = [done, muted, welcomed, finished]
    }

    private let defaults: UserDefaults?
    private var memory = TourProgress()

    public init(defaults: UserDefaults?) {
        self.defaults = defaults
    }

    public func load() -> TourProgress {
        guard let defaults else { return memory }
        // Names this version does not know are dropped.
        let done = (defaults.stringArray(forKey: Key.done) ?? []).compactMap(TourTask.init(rawValue:))
        return TourProgress(done: Set(done), muted: defaults.bool(forKey: Key.muted), welcomed: defaults.bool(forKey: Key.welcomed),
                            finished: defaults.bool(forKey: Key.finished))
    }

    public func save(_ progress: TourProgress) {
        guard let defaults else { memory = progress; return }
        // In the tour's order, so that the stored list reads like the tour.
        defaults.set(TourTask.allCases.filter(progress.done.contains).map(\.rawValue), forKey: Key.done)
        defaults.set(progress.muted, forKey: Key.muted)
        defaults.set(progress.welcomed, forKey: Key.welcomed)
        defaults.set(progress.finished, forKey: Key.finished)
    }
}

/// Tells a split and a resize apart from the tiles of a tab (any unit rectangle), whatever route the change took:
/// a shortcut, the split button, a tab dropped on an edge, a divider dragged, a preset.
///
/// Panes that are no shells (the agents dashboard) come as `aside`: one coming or going is neither a split nor a resize,
/// so the shells are compared in the room they share; a divider moved between them and a pane aside that stays is a resize.
public struct TourLayoutWatch: Sendable {
    private struct Look: Sendable {
        var tiles: [String: CGRect]
        var room: CGRect
        var aside: Set<String>
    }

    private var last: [String: Look] = [:]

    public init() {}

    /// The tab's panes and their tiles now; returns what changed since the last look at this tab.
    public mutating func see(tab: String, tiles: [String: CGRect], aside: [String: CGRect] = [:]) -> TourEvent? {
        let room = tiles.values.reduce(CGRect.null) { $0.union($1) }
        let shells = room.isNull || room.width <= 0 || room.height <= 0 ? tiles : tiles.mapValues { r in
            CGRect(x: (r.minX - room.minX) / room.width, y: (r.minY - room.minY) / room.height, width: r.width / room.width, height: r.height / room.height)
        }
        let now = Look(tiles: shells, room: room, aside: Set(aside.keys))
        defer { last[tab] = now }
        // A tab seen for the first time had one pane before.
        guard let before = last[tab] else { return tiles.count > 1 ? .split : nil }
        if shells.count > before.tiles.count { return .split }
        guard Set(shells.keys) == Set(before.tiles.keys) else { return nil }
        if shells.count > 1, shells.contains(where: { key, rect in before.tiles[key].map { Self.differ($0, rect) } ?? true }) { return .resized }
        if !now.aside.isEmpty, now.aside == before.aside, !room.isNull, !before.room.isNull, Self.differ(room, before.room) { return .resized }
        return nil
    }

    private static func differ(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) + abs(a.minY - b.minY) + abs(a.width - b.width) + abs(a.height - b.height) > 0.004
    }

    public mutating func forget(tab: String) { last[tab] = nil }
}
