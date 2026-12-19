import AppKit

/// The thanks, opened: one row per work with its licence, the text of the licence under a row that was clicked, and the
/// words on Zembil's own licence once the source is public.
@MainActor
final class CreditsList: NSView {
    var style: AboutStyle { didSet { apply() } }
    let rows: [CreditRow]
    let texts: [Label]
    private let sites: [LinkControl]
    let own: Label?
    var onResize: (() -> Void)?

    init(credits: [AboutCredit], ownLicence: String?, style: AboutStyle) {
        self.style = style
        rows = credits.map { CreditRow($0, style: style) }
        texts = credits.map { Label($0.shownText ?? "", font: AboutStyle.licence) }
        sites = credits.map { LinkControl($0.link, style: style) }
        own = ownLicence.map { Label($0, font: AboutStyle.small) }
        super.init(frame: .zero)
        wantsLayer = true
        for (i, row) in rows.enumerated() {
            addSubview(row)
            texts[i].isHidden = true
            sites[i].isHidden = true
            sites[i].font = AboutStyle.smallStrong
            addSubview(texts[i])
            addSubview(sites[i])
            row.action = { [weak self] in self?.toggle(i) }
        }
        own.map { addSubview($0) }
        apply()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    var controls: [PageControl] {
        rows.enumerated().flatMap { i, row in row.isOpen ? [row, sites[i]] as [PageControl] : [row] }
    }

    var readingOrder: [NSView] {
        rows.enumerated().flatMap { i, row in row.isOpen ? [row, texts[i], sites[i]] as [NSView] : [row] } + (own.map { [$0] } ?? [])
    }

    private func apply() {
        rows.forEach { $0.style = style }
        sites.forEach { $0.style = style }
        texts.forEach { $0.paint(style.label2) }
        own?.paint(style.label3)
        needsLayout = true
    }

    func toggle(_ i: Int) {
        rows[i].isOpen.toggle()
        let open = rows[i].isOpen
        texts[i].isHidden = !open
        sites[i].isHidden = !open
        if open, !style.reducedMotion {
            for v in [texts[i], sites[i]] as [NSView] {
                let a = CABasicAnimation(keyPath: "opacity")
                a.fromValue = 0
                a.toValue = 1
                a.duration = 0.22
                v.layer?.add(a, forKey: "in")
            }
        }
        onResize?()
    }

    func height(width: CGFloat) -> CGFloat {
        var y: CGFloat = 0
        for (i, row) in rows.enumerated() {
            y += row.height(width: width) + 2
            if row.isOpen { y += texts[i].fit(width: width - 24).height + 8 + 26 + 10 }
        }
        if let own { y += 10 + own.fit(width: width - 24).height + 6 }
        return y
    }

    override func layout() {
        super.layout()
        let w = bounds.width
        var y: CGFloat = 0
        for (i, row) in rows.enumerated() {
            let rh = row.height(width: w)
            row.frame = CGRect(x: 0, y: y, width: w, height: rh)
            y += rh + 2
            if row.isOpen {
                let h = texts[i].fit(width: w - 24).height
                texts[i].frame = CGRect(x: 12, y: y, width: w - 24, height: h)
                y += h + 8
                sites[i].frame = CGRect(x: 4, y: y, width: sites[i].fittingWidth, height: 24)
                y += 26 + 10
            }
        }
        if let own {
            let h = own.fit(width: w - 24).height
            own.frame = CGRect(x: 12, y: y + 10, width: w - 24, height: h)
        }
    }
}
