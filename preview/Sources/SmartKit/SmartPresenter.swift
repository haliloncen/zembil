import AppKit

/// What a ⌘ gesture points at: a file or folder on this Mac, or a web address, and where it was seen.
public struct SmartTarget: Hashable, Sendable {
    /// An absolute file URL, or an http(s) URL.
    public var url: URL
    /// 1-based line and column from the mention (`path:12:5`); nil when the mention names none.
    public var line: Int?
    public var column: Int?
    /// The mention's rectangle in screen coordinates.
    public var screenRect: CGRect
    /// The pane the mention was found in.
    public var sourcePaneID: String

    public init(url: URL, line: Int? = nil, column: Int? = nil, screenRect: CGRect = .zero, sourcePaneID: String = "") {
        self.url = url
        self.line = line
        self.column = column
        self.screenRect = screenRect
        self.sourcePaneID = sourcePaneID
    }

    public var isWeb: Bool { url.scheme == "http" || url.scheme == "https" }
}

/// Shows targets: the card beside a mention and the ⌘Y list. SmartKit finds and verifies, SmartCardKit presents.
@MainActor
public protocol SmartPresenter: AnyObject {
    /// Opens the card for `target`, growing out of `rect` (in `view`'s coordinates) inside `view`. The card takes keys
    /// only when `keysToCard` is true or after the user clicks into it.
    func show(target: SmartTarget, from rect: CGRect, in view: NSView, keysToCard: Bool)
    /// A ⌘-click on another target while the card is open: the card moves to it.
    func switchTo(target: SmartTarget)
    /// The ⌘Y list of what is on screen, in the order of the answer.
    func showList(targets: [SmartTarget])
    func close()
    /// The card holds edits that are not saved.
    var isShowingUnsaved: Bool { get }
}
