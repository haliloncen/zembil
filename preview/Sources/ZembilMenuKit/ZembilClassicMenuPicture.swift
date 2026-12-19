import AppKit

extension ZembilClassicMenu {
    /// The classic menu's rows drawn on a plate like the system's menu, with a margin of the theme's dark or light, for
    /// pictures without a screen (`ctl preview menu render`, `zembilmenu-demo menu`). The system's own menu cannot be
    /// drawn off screen; the plate stands in for it.
    @MainActor public static func picture(of items: [NSMenuItem], dark: Bool) -> NSBitmapImageRep? {
        let plate = MenuPlate(items: items, dark: dark)
        plate.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let frame = NSView(frame: plate.frame.insetBy(dx: -16, dy: -16).offsetBy(dx: 16, dy: 16))
        frame.wantsLayer = true
        frame.layer?.backgroundColor = (dark ? NSColor(white: 0.08, alpha: 1) : NSColor(white: 0.82, alpha: 1)).cgColor
        plate.setFrameOrigin(NSPoint(x: 16, y: 16))
        frame.addSubview(plate)
        guard let rep = frame.bitmapImageRepForCachingDisplay(in: frame.bounds) else { return nil }
        frame.cacheDisplay(in: frame.bounds, to: rep)
        return rep
    }
}

/// A menu's rows on a plate like the system's: separators, images (symbols in the text's colour), titles, a disabled item
/// greyed. For pictures only.
final class MenuPlate: NSView {
    let items: [NSMenuItem]
    let dark: Bool

    init(items: [NSMenuItem], dark: Bool) {
        self.items = items
        self.dark = dark
        let font = NSFont.menuFont(ofSize: 0)
        let widest = items.map { ($0.title as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        super.init(frame: NSRect(x: 0, y: 0, width: max(240, widest + 64), height: items.reduce(10) { $0 + ($1.isSeparatorItem ? 11 : 22) }))
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    override func draw(_: NSRect) {
        let plate = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 10, yRadius: 10)
        (dark ? NSColor(white: 0.17, alpha: 1) : NSColor(white: 0.97, alpha: 1)).setFill()
        plate.fill()
        NSColor(white: dark ? 1 : 0, alpha: dark ? 0.16 : 0.12).setStroke()
        plate.stroke()
        let text = NSColor(white: dark ? 1 : 0, alpha: 0.88)
        var y: CGFloat = 5
        for item in items {
            let height: CGFloat = item.isSeparatorItem ? 11 : 22
            defer { y += height }
            if item.isSeparatorItem {
                NSColor(white: dark ? 1 : 0, alpha: 0.12).setFill()
                NSRect(x: 12, y: y + 5, width: bounds.width - 24, height: 1).fill()
                continue
            }
            if var image = item.image {
                if image.isTemplate, let tinted = image.withSymbolConfiguration(.init(paletteColors: [text])) { image = tinted }
                let side: CGFloat = 15, scale = min(side / max(image.size.width, 1), side / max(image.size.height, 1), 1)
                let size = NSSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: NSRect(x: 12 + (side - size.width) / 2, y: y + (height - size.height) / 2, width: size.width, height: size.height))
            }
            NSAttributedString(string: item.title, attributes: [.font: NSFont.menuFont(ofSize: 0),
                                                                .foregroundColor: item.isEnabled ? text : text.withAlphaComponent(0.3)])
                .draw(at: NSPoint(x: 36, y: y + (height - 17) / 2))
        }
    }
}
