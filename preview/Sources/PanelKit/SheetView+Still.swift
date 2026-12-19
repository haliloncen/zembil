import AppKit

public extension SheetView {
    /// The open sheet in a window of somebody else (the demos), where no `BodyPanelController` lays it out.
    func standStill(in frame: CGRect, theme: PanelTheme) {
        self.theme = theme
        self.frame = frame
        let m = PanelMetrics.self
        place(grid: CGSize(width: frame.width - 2 * m.sidePad, height: frame.height - m.gridTop - m.gridBottom), shift: 0, progress: 1, cut: false, inkTop: nil)
    }
}
