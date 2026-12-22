import AppKit
import Testing
@testable import SettingsKit

/// The scrollers a Mac shows (`NSScroller.preferredScrollerStyle`): overlay ones with a trackpad, legacy ones with a mouse
/// or with "Show scroll bars: Always" (a hosted CI runner has no trackpad). A legacy scroller takes its width from the
/// scroll view's clip while the page scrolls. The window's layout tests pin the style on the window they make, so that
/// what they measure is never the machine's.
extension SettingsWindowView {
    /// Every scroll view in the window: the pane's (SwiftUI's), then any a page holds.
    var scrollViewsForTesting: [NSScrollView] { Self.scrollViews(in: host) }

    /// The pane's scroll view: the outermost one.
    var paneScrollViewForTesting: NSScrollView? { scrollViewsForTesting.first }

    private static func scrollViews(in view: NSView) -> [NSScrollView] {
        view.subviews.flatMap { ($0 as? NSScrollView).map { [$0] + scrollViews(in: $0) } ?? scrollViews(in: $0) }
    }

    /// Gives every scroll view in the window `style` for good, and has the page laid out again in the clip that leaves:
    /// SwiftUI asks its page again when the window's width changes, not when the scroller's style does (the page would keep
    /// the width it had under the machine's scrollers).
    func pinScrollers(_ style: NSScroller.Style) {
        layoutSubtreeIfNeeded()
        let views = scrollViewsForTesting, others = views.contains { $0.scrollerStyle != style }
        views.forEach { PinnedScrollers.pin($0, to: style) }
        guard others else { return }
        let size = frame.size
        setFrameSize(CGSize(width: size.width + 1, height: size.height))
        layoutSubtreeIfNeeded()
        setFrameSize(size)
        layoutSubtreeIfNeeded()
    }

    /// The pane's scroller where it takes room from the page (a legacy one while the page scrolls), from the window's
    /// top left; nil while it takes none (an overlay one, or a page that fits).
    var legacyScrollerFrameForTesting: CGRect? {
        guard let scroll = paneScrollViewForTesting, scroll.scrollerStyle == .legacy, let scroller = scroll.verticalScroller,
              !scroller.isHidden, scroll.contentView.frame.width < scroll.frame.width else { return nil }
        return scroller.convert(scroller.bounds, to: host)
    }
}

/// Scroll views that keep the style a test gave them. SwiftUI sets the Mac's own on its scroll view whenever the view's
/// properties change, also after the test has set another; and a hosted runner says "overlay" until the first window of a
/// process is up, then "legacy" (no trackpad). So `setScrollerStyle` gives a pinned view its own style, whoever calls it.
@MainActor private enum PinnedScrollers {
    private static var key: UInt8 = 0

    private static let setter: Void = {
        let selector = #selector(setter: NSScrollView.scrollerStyle)
        guard let method = class_getInstanceMethod(NSScrollView.self, selector) else { return }
        let set = unsafeBitCast(method_getImplementation(method), to: (@convention(c) (NSScrollView, Selector, Int) -> Void).self)
        let pinned: @convention(block) (NSScrollView, Int) -> Void = { view, style in
            set(view, selector, objc_getAssociatedObject(view, &key) as? Int ?? style)
        }
        method_setImplementation(method, imp_implementationWithBlock(pinned))
    }()

    static func pin(_ view: NSScrollView, to style: NSScroller.Style) {
        _ = setter
        objc_setAssociatedObject(view, &key, style.rawValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        view.scrollerStyle = style
    }
}

extension NSScroller.Style: @retroactive CustomTestStringConvertible {
    public var testDescription: String { self == .legacy ? "legacy" : "overlay" }
}
