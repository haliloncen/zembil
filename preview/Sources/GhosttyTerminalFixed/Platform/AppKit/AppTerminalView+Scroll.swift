// mac-terminal patch (scrolled back): whether the viewport shows the end of the output, for the notch's sounds.

#if !canImport(UIKit) && canImport(AppKit)
    import AppKit

    public extension AppTerminalView {
        /// The user scrolled up into the scrollback: the newest lines are out of view. false without a surface.
        var isScrolledBack: Bool {
            guard let position = surface?.smoothScrollPosition() else { return false }
            return !position.isAtBottom
        }
    }
#endif
