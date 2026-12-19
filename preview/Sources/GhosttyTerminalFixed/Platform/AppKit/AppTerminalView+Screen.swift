// mac-terminal patch (whole screen): the screen with its scrollback, for Zembil's restored tabs. Additive.

#if !canImport(UIKit) && canImport(AppKit)
    import AppKit
    import GhosttyKit

    public extension AppTerminalView {
        /// Runs one of the engine's binding actions on this surface, in `keybind` syntax (`write_screen_file:open,vt`).
        /// false without a surface, or when the engine did not take it.
        @discardableResult
        func performEngineAction(_ action: String) -> Bool {
            surface?.performBindingAction(action) ?? false
        }

        /// The active screen with all of its scrollback as plain text: rows joined with "\n", soft-wrapped rows joined into
        /// one. nil without a surface.
        func readScreenText() -> String? {
            let top = ghostty_point_s(tag: GHOSTTY_POINT_SCREEN, coord: GHOSTTY_POINT_COORD_TOP_LEFT, x: 0, y: 0)
            let bottom = ghostty_point_s(tag: GHOSTTY_POINT_SCREEN, coord: GHOSTTY_POINT_COORD_BOTTOM_RIGHT, x: 0, y: 0)
            let selection = ghostty_selection_s(top_left: top, bottom_right: bottom, rectangle: false)
            return surface?.readGhosttyText { ghostty_surface_read_text($0, selection, $1) }?.text
        }
    }
#endif
