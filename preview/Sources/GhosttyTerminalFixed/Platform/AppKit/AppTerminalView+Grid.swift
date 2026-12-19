// mac-terminal patch (grid metrics): what the host needs to size its window to whole cells.

#if !canImport(UIKit) && canImport(AppKit)
    import AppKit

    public extension AppTerminalView {
        /// The live grid and cell size in pixels; nil until the surface exists.
        var gridMetrics: TerminalGridMetrics? {
            guard let metrics = surface?.size(), metrics.cellWidthPixels > 0, metrics.cellHeightPixels > 0 else { return nil }
            return metrics
        }

        /// The scale `gridMetrics` was computed with.
        var gridScale: Double { core.syncedScale ?? currentScaleFactor() }

        /// Called after the cell size changed: another font, size or line height, or a display with another scale.
        var onCellSizeChange: (() -> Void)? {
            get { core.onCellSizeDidChange }
            set { core.onCellSizeDidChange = newValue }
        }

        /// Upstream's behaviour, for before/after measurements only.
        static var drawsOnMainThread: Bool {
            get { TerminalSurfaceCoordinator.drawsOnMainThread }
            set { TerminalSurfaceCoordinator.drawsOnMainThread = newValue }
        }
    }
#endif
