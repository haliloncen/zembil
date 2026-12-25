import AccountKit
import AppKit

/// What an account's card says of its login, in every place the same way: how long it lasts still, always in sight, with the
/// exact date under the pointer and for VoiceOver. Only a new sign-in makes a login last longer, so the days shown are the
/// days left to do it (the owner, 2026-12-25: logins ran out unseen and Zembil sat on the dead account).
public struct LoginLine: Equatable, Sendable {
    public enum Tone: Equatable, Sendable {
        /// More than three days: quiet.
        case fine
        /// Three days or less: the warning colour and a way to sign in again now.
        case soon
        /// Over: it cannot be used until it signs in again.
        case ended
        /// A login that does not say when it ends.
        case unknown
    }

    public var tone: Tone
    /// "Login: 24 days left", "Login ended", "Login end not known".
    public var text: String
    /// The date in one line, for the open card: "Login ends by Jan 18 at 11:41". For an unknown end `text` again: the closed
    /// card did not say it.
    public var date: String
    /// The date and what goes with it, in two lines: the tooltip, and VoiceOver's help.
    public var help: String

    public init(_ time: LoginTime, now: Date) {
        switch time {
        case let .fine(end), let .soon(end):
            if case .soon = time { tone = .soon } else { tone = .fine }
            text = AccountStrings.loginLeft(AccountFormat.loginLeft(end.timeIntervalSince(now)))
            date = AccountStrings.loginEndsBy(AccountFormat.dateAndTime(end, now: now))
            help = date + "\n" + AccountStrings.loginMayEndSooner
        case let .ended(at):
            tone = .ended
            text = AccountStrings.loginEnded
            date = at.map { AccountStrings.loginEndedAt(AccountFormat.dateAndTime($0, now: now)) } ?? AccountStrings.loginNotAccepted
            help = date + "\n" + AccountStrings.signInToUse
        case .unknown:
            tone = .unknown
            text = AccountStrings.loginEndUnknown
            date = text
            help = AccountStrings.loginEndUnknownDetail
        }
    }

    /// The date is known, or the login is over: worth a word on a one-line card and in VoiceOver's label.
    public var isKnown: Bool { tone != .unknown }

    // l10n-scan: off (SF Symbol names, not UI)
    static let key = "key.horizontal"
    /// The mark beside the words, so that the state is not told by colour alone; the panel's state marks.
    var symbol: String {
        switch tone {
        case .fine, .unknown: Self.key
        case .soon: "exclamationmark.triangle.fill"
        case .ended: "person.crop.circle.badge.exclamationmark"
        }
    }
    // l10n-scan: on

    @MainActor
    func color(_ style: AccountStyle) -> NSColor {
        switch tone {
        case .fine: style.label2
        case .soon: style.warning
        case .ended: style.coral
        case .unknown: style.label3
        }
    }
}

/// The login's line on a card: its mark, the words, and at the end of the line a way to sign in again when it is time to
/// ("Renew sign-in…"). When both do not fit on one line (long words, a narrow card) the button takes the line under.
@MainActor
final class LoginLineView: NSView {
    private let icon = NSImageView()
    let label = Label(font: AccountStyle.detail)
    let button: PillButton
    private(set) var line: LoginLine?
    /// Offers the sign-in at this moment (it is time, and the button elsewhere on the card does not offer it already).
    private(set) var offers = false
    private var showsDate = false
    var onPress: (() -> Void)? { didSet { button.onPress = onPress } }
    var style: AccountStyle { didSet { restyle() } }

    static let height: CGFloat = 16
    /// The button's own frame is taller than its words' line: it reaches into the room over and under them.
    private static let buttonHeight: CGFloat = 24
    private static let textX: CGFloat = 19

    init(style: AccountStyle) {
        self.style = style
        button = PillButton("", kind: .plain, style: style)
        super.init(frame: .zero)
        wantsLayer = true
        for v in [icon, label, button] as [NSView] { addSubview(v) }
        icon.setAccessibilityElement(false)
        // The card says these words itself; its button is an element of its own.
        label.setAccessibilityElement(false)
        restyle()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    /// `showsDate`: the date in place of the time left, with the key at every stage: the open card, whose line over it says
    /// the time left and whose state under it has a mark of its own. `action`: the button's words, nil for none.
    func set(_ line: LoginLine, showsDate: Bool = false, action: String?, enabled: Bool) {
        self.line = line
        self.showsDate = showsDate
        label.stringValue = showsDate ? line.date : line.text
        toolTip = line.help
        offers = action != nil
        if let action { button.text = action }
        button.isHidden = action == nil
        button.isEnabled = enabled
        restyle()
        needsLayout = true
    }

    private func restyle() {
        button.style = style
        guard let line else { return }
        label.textColor = line.color(style)
        icon.contentTintColor = line.color(style)
        icon.image = NSImage(systemSymbolName: showsDate ? LoginLine.key : line.symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 10.5, weight: .semibold))
    }

    private func wraps(_ w: CGFloat) -> Bool {
        offers && Self.textX + label.fittingWidth + 6 + button.intrinsicContentSize.width - 4 > w
    }

    func preferredHeight(width w: CGFloat) -> CGFloat { wraps(w) ? Self.height + 22 : Self.height }

    override func layout() {
        super.layout()
        let w = bounds.width, own = wraps(w)
        icon.frame = CGRect(x: 0, y: 1, width: 14, height: 14)
        let bw = min(button.intrinsicContentSize.width, w + 4)
        let room = w - Self.textX - (offers && !own ? bw + 2 : 0)
        label.frame = CGRect(x: Self.textX, y: 0.5, width: max(0, min(label.fittingWidth, room)), height: 15)
        // A plain button has 4 pt inside its frame: its words end where the card's bars do, or start where the line's do.
        button.frame = own ? CGRect(x: Self.textX - 4, y: Self.height - 1, width: bw, height: Self.buttonHeight)
            : CGRect(x: w + 5 - bw, y: (Self.height - Self.buttonHeight) / 2, width: bw, height: Self.buttonHeight)
    }

    /// The button reaches a little past the line above and below; its whole frame takes the click.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        if !button.isHidden, button.frame.contains(p) { return button }
        return super.hitTest(point)
    }
}
