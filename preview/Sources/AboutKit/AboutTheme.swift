import AppKit

/// Colours of the page, from the terminal theme the user chose (as 0xRRGGBB).
public struct AboutTheme: Equatable, Sendable {
    public var isDark: Bool
    public var background: UInt32
    public var foreground: UInt32
    /// Links and focus rings: the theme's blue, readable on its background.
    public var accent: UInt32
    /// The second colour of the light behind the basket.
    public var accent2: UInt32

    public init(isDark: Bool, background: UInt32, foreground: UInt32, accent: UInt32, accent2: UInt32) {
        self.isDark = isDark
        self.background = background
        self.foreground = foreground
        self.accent = accent
        self.accent2 = accent2
    }

    /// Wombat, the default theme.
    public static let dark = AboutTheme(isDark: true, background: 0x171717, foreground: 0xCACACA, accent: 0x5DA9F6, accent2: 0x82FFF7)
    public static let light = AboutTheme(isDark: false, background: 0xFBFBFD, foreground: 0x1D1D1F, accent: 0x0054BD, accent2: 0x9229A6)
}

/// The one place where a link leaves the app. Tests and the demo replace it.
@MainActor
public enum AboutLinks {
    public static var open: (URL) -> Void = { NSWorkspace.shared.open($0) }
    /// Where the version report goes; tests and the demo keep it off the user's clipboard.
    public static var copy: (String) -> Void = {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString($0, forType: .string)
    }
}

/// The developer's picture: `developer.png` (or jpg, heic) in the app's resources. Without it the page draws a monogram.
@MainActor
enum AboutPortrait {
    static var image: NSImage? {
        if let image = Bundle.main.image(forResource: "developer") { return image }
        return AboutLicences.bundle?.image(forResource: "developer")
    }
}

extension NSColor {
    convenience init(rgb: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat(rgb >> 16 & 255) / 255, green: CGFloat(rgb >> 8 & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: alpha)
    }
}
