import AppKit

/// The accounts panel's design language for another menu bar panel (Zembil's own, feat/v2-zembil-panel): its colours,
/// type and glass for a theme and the accessibility options, read from `AccountStyle` and `PanelGlass`, so both panels
/// look alike and change together. Read-only; nothing here changes how the accounts panel draws.
@MainActor
public struct PanelLook {
    let style: AccountStyle

    /// `contrast`, `transparency`, `motion`: fixed values (pictures, tests), or nil for the system's.
    public init(theme: AccountTheme, contrast: Bool? = nil, transparency: Bool? = nil, motion: Bool? = nil) {
        style = AccountStyle(theme: theme, options: DisplayOptions.system().overriding(contrast: contrast, transparency: transparency, motion: motion))
    }

    /// The panels' theme for an appearance: the system's, as menus take it.
    public static func theme(for appearance: NSAppearance) -> AccountTheme { AccountsPanelController.theme(for: appearance) }

    public var theme: AccountTheme { style.theme }
    public var isDark: Bool { style.dark }
    public var increasedContrast: Bool { style.increasedContrast }
    public var reducedTransparency: Bool { style.reducedTransparency }
    public var reducedMotion: Bool { style.reducedMotion }

    public var label: NSColor { style.label }
    public var label2: NSColor { style.label2 }
    public var label3: NSColor { style.label3 }
    public var hairline: NSColor { style.hairline }
    public var accent: NSColor { style.accent }
    public var card: NSColor { style.card }
    public var cardHover: NSColor { style.cardHover }
    public var rim: NSColor { style.rim }
    public var activeRim: NSColor { style.activeRim }
    public var sheen: [CGColor] { style.sheen }
    public var warning: NSColor { style.warning }
    public var track: NSColor { style.track }
    /// A bar's colour by how close it is to its line: the accent, amber near it, coral at it.
    public func fill(percent: Double, line: Double) -> NSColor { style.fill(percent: percent, line: line) }

    public static var titleFont: NSFont { AccountStyle.title }
    public static var nameFont: NSFont { AccountStyle.name }
    public static var detailFont: NSFont { AccountStyle.detail }
    public static var smallFont: NSFont { AccountStyle.small }
    public static var buttonFont: NSFont { AccountStyle.button }
    public static var figureFont: NSFont { AccountStyle.figure }
    /// The accounts panel's corner radius, its glass's own.
    public static var radius: CGFloat { PanelGlass.standardRadius }
}

/// The accounts panel's glass behind another panel: Liquid Glass on screen, solid with Reduce Transparency, a drawn
/// stand-in for pictures. Takes no clicks.
@MainActor
public final class PanelGlassView: NSView {
    private let glass = PanelGlass()

    override public init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        glass.frame = bounds
        glass.autoresizingMask = [.width, .height]
        addSubview(glass)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override public var isFlipped: Bool { true }
    override public func hitTest(_: NSPoint) -> NSView? { nil }

    public var radius: CGFloat {
        get { glass.radius }
        set { glass.radius = newValue }
    }

    /// `still`: the drawn stand-in (pictures made without a screen).
    public func apply(_ look: PanelLook, still: Bool) { glass.apply(look.style, still: still) }

    /// Which body shows: "glass", "solid" or "still" (tests).
    public var modeName: String {
        switch glass.mode {
        case .glass: "glass"
        case .solid: "solid"
        case .still: "still"
        }
    }
}
