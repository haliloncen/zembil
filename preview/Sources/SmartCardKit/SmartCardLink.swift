import AppKit
import SmartKit

/// SmartKit's presenter for an app with panes: SmartKit hands over the pane the mention was found in, the card lives one
/// level up, in a host around every pane (Zembil: the sheet's terminal container, so that a plain click anywhere in the
/// terminal closes the card, the chrome stays above it and no split resizes it). The mention's rectangle comes along.
@MainActor
public final class SmartCardLink: SmartPresenter, SmartPresenterState {
    public let card: SmartCardPresenter
    private let host: () -> NSView?

    /// `host`: the view the card and the list live in; nil or not around the pane: the pane itself, as SmartKit asks.
    public init(card: SmartCardPresenter, host: @escaping () -> NSView?) {
        self.card = card
        self.host = host
    }

    public func show(target: SmartTarget, from rect: CGRect, in view: NSView, keysToCard: Bool) {
        guard let host = host(), view === host || view.isDescendant(of: host) else {
            return card.show(target: target, from: rect, in: view, keysToCard: keysToCard)
        }
        // A link the engine reported has no mention on screen: the card grows out of the pane's middle.
        let mention = rect == .zero || rect.isNull ? NSRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1) : rect
        card.show(target: target, from: host.convert(mention, from: view), in: host, keysToCard: keysToCard)
    }

    public func switchTo(target: SmartTarget) { card.switchTo(target: target) }
    public func showList(targets: [SmartTarget]) { card.showList(targets: targets) }
    public func close() { card.close() }
    public var isShowingUnsaved: Bool { card.isShowingUnsaved }
    public var isShowingCard: Bool { card.isCardOpen }
}
