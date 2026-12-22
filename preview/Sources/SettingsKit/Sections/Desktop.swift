import AppKit
import PanelKit
import SwiftUI

/// The desktop behind the miniatures: a dusk over water, or the user's own picture.
struct DesktopPicture: View {
    var image: NSImage?
    var dark: Bool

    var body: some View {
        if let image {
            Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
        } else {
            let colors: [UInt32] = dark
                ? [0x16304F, 0x24476E, 0x1B3A5E,
                   0x4F5C86, 0xC97F6B, 0x6A5E8E,
                   0x2A2743, 0x6B3F57, 0x1F2238]
                : [0x9CC8EE, 0xBFDDF5, 0xA9CDEB,
                   0xF3D3BE, 0xF7B79B, 0xE3C4D8,
                   0x8FB2CF, 0xB9A3C4, 0x86A6C9]
            MeshGradient(width: 3, height: 3,
                         points: [[0, 0], [0.5, 0], [1, 0], [0, 0.42], [0.62, 0.5], [1, 0.36], [0, 1], [0.45, 1], [1, 1]],
                         colors: colors.map { Color(hex: $0) })
        }
    }
}

/// Two windows of other apps, so there is something for the glass to blur.
struct OtherWindows: View {
    var dark: Bool

    var body: some View {
        Canvas { context, size in
            func window(_ r: CGRect, _ body: UInt32, _ rows: [UInt32]) {
                context.fill(Path(roundedRect: r, cornerRadius: 4), with: .color(Color(hex: body)))
                for (i, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
                    context.fill(Path(ellipseIn: CGRect(x: r.minX + 4 + CGFloat(i) * 5, y: r.minY + 4, width: 3, height: 3)), with: .color(Color(hex: UInt32(color))))
                }
                var y = r.minY + 13
                var i = 0
                while y < r.maxY - 5 {
                    let width = r.width * [0.55, 0.36, 0.7, 0.48, 0.62][i % 5]
                    context.fill(Path(roundedRect: CGRect(x: r.minX + 8 + CGFloat(i % 3) * 5, y: y, width: width, height: 2.4), cornerRadius: 1.2), with: .color(Color(hex: rows[i % rows.count]).opacity(0.85)))
                    y += 6.5
                    i += 1
                }
            }
            let w = size.width, h = size.height
            window(CGRect(x: w * 0.06, y: h * 0.22, width: w * 0.44, height: h * 0.62), dark ? 0x22242B : 0xF4F5F8, dark ? [0x7AA2F7, 0x9ECE6A, 0xA9B1D6, 0xE0AF68] : [0x1F5FA8, 0x1F6B45, 0x66727F, 0xB3233A])
            let right = CGRect(x: w * 0.52, y: h * 0.34, width: w * 0.42, height: h * 0.56)
            context.fill(Path(roundedRect: right, cornerRadius: 4), with: .color(dark ? Color(hex: 0x1B1D22) : .white))
            for (i, color) in [0xB9CBD6, 0xC98746, 0xE9E2D2, 0x2E4A66].enumerated() {
                let card = CGRect(x: right.minX + 6 + CGFloat(i) * (right.width - 8) / 4, y: right.minY + 8, width: (right.width - 8) / 4 - 4, height: right.height - 16)
                context.fill(Path(roundedRect: card, cornerRadius: 2), with: .color(Color(hex: UInt32(color))))
            }
        }
    }
}

/// The inside of the panel at a small scale: tab capsule, buttons and coloured lines of output.
struct MiniOutput: View {
    var theme: TerminalPalette
    /// Points of the miniature for one point of the screen.
    var scale: CGFloat

    private static let pattern: [[(CGFloat, Int)]] = [
        [(58, 4), (22, 5), (90, 16)], [(150, 16)], [(34, 3), (120, 16)], [(210, 1)], [(230, 2)], [(180, 2)],
        [(64, 4), (22, 5), (40, 16)], [(44, 6), (170, 16)], [(90, 16), (60, 3)], [(260, 16)], [(58, 4), (22, 5), (130, 16)], [(120, 2), (70, 16)],
    ]

    var body: some View {
        Canvas { context, size in
            let soft = theme.isDark ? Color.white : .black
            let u = scale
            let chrome = CGRect(x: 8 * u, y: 8 * u, width: min(size.width * 0.62, 760 * u), height: 36 * u)
            context.fill(Path(roundedRect: chrome, cornerRadius: chrome.height / 2), with: .color(soft.opacity(0.14)))
            context.fill(Path(roundedRect: CGRect(x: chrome.minX + 3 * u, y: chrome.minY + 3 * u, width: min(170 * u, chrome.width * 0.4), height: 30 * u), cornerRadius: 15 * u), with: .color(soft.opacity(0.26)))
            context.fill(Path(roundedRect: CGRect(x: size.width - 122 * u, y: 8 * u, width: 114 * u, height: 36 * u), cornerRadius: 18 * u), with: .color(soft.opacity(0.14)))
            let pitch = max(4.2, 24 * u), thick = max(1.5, 8 * u)
            var y = 56 * u + pitch * 0.2, row = 0
            while y + thick < size.height - 8 * u {
                var x = 18 * u
                for (length, color) in Self.pattern[row % Self.pattern.count] {
                    let width = length * u * 2.1
                    context.fill(Path(roundedRect: CGRect(x: x, y: y, width: width, height: thick), cornerRadius: thick / 2),
                                 with: .color(Color(hex: color == 16 ? theme.foreground : theme.ansi[color], opacity: color == 16 ? 0.72 : 0.9)))
                    x += width + 14 * u
                }
                y += pitch
                row += 1
            }
        }
    }
}

/// A Dock that is always visible: it says why the panel ends beside it. Nothing while the Dock hides.
struct MiniDock: View {
    var room: DockRoom
    var scale: CGFloat
    var dark: Bool

    var body: some View {
        Canvas { context, size in
            let isUpright = room.bottom == 0
            let depth = max(room.left, room.right, room.bottom) * scale
            guard depth > 0 else { return }
            let tile = depth * 0.56, step = tile * 1.3, count = 9
            let length = step * CGFloat(count) + tile * 0.4, thick = depth * 0.84
            let along = ((isUpright ? size.height : size.width) - length) / 2
            let across = room.left > 0 ? depth * 0.06 : (isUpright ? size.width : size.height) - depth * 0.06 - thick
            func rect(_ a: CGFloat, _ c: CGFloat, _ l: CGFloat, _ t: CGFloat) -> CGRect {
                isUpright ? CGRect(x: c, y: a, width: t, height: l) : CGRect(x: a, y: c, width: l, height: t)
            }
            context.fill(Path(roundedRect: rect(along, across, length, thick), cornerRadius: thick * 0.3), with: .color(.white.opacity(dark ? 0.24 : 0.5)))
            for i in 0 ..< count {
                let icon = rect(along + tile * 0.35 + CGFloat(i) * step, across + (thick - tile) / 2, tile, tile)
                context.fill(Path(roundedRect: icon, cornerRadius: tile * 0.26), with: .color(Color(hex: Self.colors[i % Self.colors.count])))
            }
        }
        .allowsHitTesting(false)
    }

    private static let colors: [UInt32] = [0x4A90D9, 0x7AC16F, 0xE0AF68, 0xD9674A, 0x9A86D6, 0x5FB7B0]
}
