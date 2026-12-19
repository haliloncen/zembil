// The two settings as one small group: the switch for the whole feature, and the editor for ⌘O as tiles with each
// installed editor's own icon. The app puts it into its settings; it keeps no state of its own.
import AppKit
import SwiftUI

public struct SmartSettingsView: View {
    public var settings: SmartSettings
    public var editors: [(Editor, URL)]
    public var accent: Color
    public var set: (SmartSettings) -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var still

    public init(settings: SmartSettings, editors: [(Editor, URL)], accent: Color, set: @escaping (SmartSettings) -> Void) {
        self.settings = settings
        self.editors = editors
        self.accent = accent
        self.set = set
    }

    private var spring: Animation? { still ? nil : .spring(response: 0.3, dampingFraction: 0.8) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(get: { settings.enabled }, set: { on in var next = settings; next.enabled = on; set(next) })) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(SmartKitStrings.settingTitle).font(.system(size: 13))
                    Text(SmartKitStrings.settingDetail).font(.system(size: 11.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .toggleStyle(.switch)
            .tint(accent)
            if settings.enabled {
                Text(SmartKitStrings.editorTitle).font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary).padding(.top, 4)
                if editors.isEmpty {
                    Text(SmartKitStrings.noEditors).font(.system(size: 11.5)).foregroundStyle(.tertiary)
                } else {
                    tiles
                }
            }
        }
        .animation(spring, value: settings.enabled)
    }

    private var tiles: some View {
        SmartEditorTiles(editorID: settings.editorID, editors: editors, accent: accent) { id in
            var next = settings
            next.editorID = id
            set(next)
        }
    }
}

/// The installed editors as icon tiles, the chosen one lit with the accent. Also used on its own by the app's settings,
/// which draw the switch with their own control.
public struct SmartEditorTiles: View {
    public var editorID: String
    public var editors: [(Editor, URL)]
    public var accent: Color
    /// Set: every editor in one row this wide, named tiles while they fit (four in the settings surface), icons alone
    /// beyond that (the name is the tile's help and VoiceOver label). nil: named tiles that wrap to a second row.
    public var oneRowWidth: CGFloat?
    public var choose: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var still

    public init(editorID: String, editors: [(Editor, URL)], accent: Color, oneRowWidth: CGFloat? = nil, choose: @escaping (String) -> Void) {
        self.editorID = editorID
        self.editors = editors
        self.accent = accent
        self.oneRowWidth = oneRowWidth
        self.choose = choose
    }

    /// The same fallback as ⌘O uses: an editor that is gone shows (and works as) the first installed one.
    private var chosen: String { EditorCatalog.effective(editorID, among: editors)?.id ?? editorID }

    static let spacing: CGFloat = 8
    /// A tile with its name under the icon; narrower than this, the name goes.
    static let namedWidth: CGFloat = 76

    /// Width of each tile in one row of `count` within `width` (the 2 pt padding on each side included).
    public static func tileWidth(count: Int, within width: CGFloat) -> CGFloat {
        guard count > 0 else { return namedWidth }
        return min(namedWidth, ((width - 4 - spacing * CGFloat(count - 1)) / CGFloat(count)).rounded(.down))
    }

    public var body: some View {
        Group {
            if let width = oneRowWidth {
                let tile = Self.tileWidth(count: editors.count, within: width)
                HStack(spacing: Self.spacing) { tiles(width: tile, named: tile >= Self.namedWidth) }
            } else {
                // Wraps to a second row instead of scrolling: eight editors at most.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.namedWidth, maximum: Self.namedWidth), spacing: Self.spacing, alignment: .leading)],
                          alignment: .leading, spacing: Self.spacing) {
                    tiles(width: Self.namedWidth, named: true)
                }
            }
        }
        .padding(2)
    }

    private func tiles(width: CGFloat, named: Bool) -> some View {
        ForEach(editors, id: \.0.id) { editor, app in
            EditorTile(name: editor.name, icon: NSWorkspace.shared.icon(forFile: app.path), isChosen: editor.id == chosen, accent: accent,
                       width: width, named: named) {
                withAnimation(still ? nil : .spring(response: 0.3, dampingFraction: 0.8)) { choose(editor.id) }
            }
        }
    }
}

private struct EditorTile: View {
    var name: String
    var icon: NSImage
    var isChosen: Bool
    var accent: Color
    var width: CGFloat = 76
    var named = true
    var choose: () -> Void
    @State private var isHovered = false

    var body: some View {
        let icon = min(34, width - 8)
        Button(action: choose) {
            VStack(spacing: 5) {
                Image(nsImage: self.icon).resizable().interpolation(.high).frame(width: icon, height: icon)
                if named {
                    Text(name).font(.system(size: 10.5, weight: isChosen ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundStyle(isChosen ? .primary : .secondary)
                }
            }
            .frame(width: width, height: named ? 70 : 52)
            .contentShape(.rect(cornerRadius: 14))
        }
        .help(named ? "" : name)
        .buttonStyle(.plain)
        .glassEffect(isChosen ? .regular.tint(accent.opacity(0.35)).interactive() : .clear.interactive(), in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(isChosen ? accent : .clear, lineWidth: 1.5))
        .scaleEffect(isHovered && !isChosen ? 1.03 : 1)
        .onHover { isHovered = $0 }
        .accessibilityLabel(name)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }
}
