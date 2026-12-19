// mac-terminal patch (read text): reading cells without touching the selection, the pointer or the program. Additive.

#if !canImport(UIKit) && canImport(AppKit)
    import AppKit
    import GhosttyKit

    /// A visible cell; row 0 is the top row in view.
    public struct TerminalCell: Hashable, Sendable {
        public var column: Int, row: Int
        public init(column: Int, row: Int) {
            self.column = column
            self.row = row
        }
    }

    public extension AppTerminalView {
        /// Whether the engine has a selection.
        var hasTextSelection: Bool { surface?.hasSelection() ?? false }

        /// The selected text, without copying it anywhere.
        var selectedText: String? { surface?.readSelection() }

        /// Text between two visible cells, both included. Soft-wrapped rows come back joined, other rows with "\n".
        /// Measured not to change the selection (ghostty_surface_read_text).
        func readVisibleText(from: TerminalCell, to: TerminalCell) -> String? {
            func point(_ cell: TerminalCell) -> ghostty_point_s {
                ghostty_point_s(tag: GHOSTTY_POINT_VIEWPORT, coord: GHOSTTY_POINT_COORD_EXACT,
                                x: UInt32(clamping: cell.column), y: UInt32(clamping: cell.row))
            }
            let selection = ghostty_selection_s(top_left: point(from), bottom_right: point(to), rectangle: false)
            return surface?.readGhosttyText { ghostty_surface_read_text($0, selection, $1) }?.text
        }

        /// The cell under a point of this view.
        func cell(at point: NSPoint) -> TerminalCell? {
            guard let grid = gridMetrics, bounds.contains(point) else { return nil }
            let at = surfacePoint(point)
            let column = Int(at.x * gridScale / Double(grid.cellWidthPixels)), row = Int(at.y * gridScale / Double(grid.cellHeightPixels))
            guard column >= 0, column < Int(grid.columns), row >= 0, row < Int(grid.rows) else { return nil }
            return TerminalCell(column: column, row: row)
        }

        /// A run of cells in this view's coordinates.
        func frame(of cell: TerminalCell, columns: Int = 1) -> NSRect? {
            guard let grid = gridMetrics else { return nil }
            let width = Double(grid.cellWidthPixels) / gridScale, height = Double(grid.cellHeightPixels) / gridScale
            let top = Double(cell.row) * height - pointerRowOffset
            return NSRect(x: Double(cell.column) * width, y: bounds.height - top - height, width: width * Double(columns), height: height)
        }
    }
#endif
