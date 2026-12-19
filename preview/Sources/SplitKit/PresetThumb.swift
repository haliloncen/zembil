import AppKit

/// A small picture of a preset: one rounded rectangle for every cell.
@MainActor
final class PresetThumb {
    enum Light: Equatable { case none, all, cell(Int) }

    let preset: SplitPreset
    let layer = CALayer()
    var look = SplitStyle() { didSet { paint() } }
    var light = Light.none { didSet { if light != oldValue { paint() } } }
    /// In the superlayer, y down, without the magnification.
    var frame = CGRect.zero { didSet { if frame != oldValue { arrange() } } }
    private let cells: [CALayer]

    init(_ preset: SplitPreset) {
        self.preset = preset
        cells = (0 ..< preset.cells).map { _ in CALayer() }
        for cell in cells {
            cell.cornerCurve = .continuous
            layer.addSublayer(cell)
        }
        paint()
    }

    /// The cell under a point of the picture, gaps included.
    func cell(at point: CGPoint) -> Int? {
        preset.frames(in: CGRect(origin: .zero, size: frame.size).insetBy(dx: -1, dy: -1)).firstIndex { $0.contains(point) }
    }

    private func arrange() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.bounds = CGRect(origin: .zero, size: frame.size)
        layer.position = CGPoint(x: frame.midX, y: frame.midY)
        for (cell, frame) in zip(cells, preset.frames(in: layer.bounds, gap: 2)) {
            cell.frame = frame
            cell.cornerRadius = min(4, min(frame.width, frame.height) / 4)
        }
        CATransaction.commit()
    }

    private func paint() {
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.12)
        for (index, cell) in cells.enumerated() {
            let lit = light == .all || light == .cell(index)
            cell.backgroundColor = (lit ? look.label : look.rest).cgColor
        }
        CATransaction.commit()
    }
}
