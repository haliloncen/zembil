import Bootstrap
import Darwin
import Foundation

/// Answers questions under a name in the user's login session. While this lives nobody else can take the name; it is free
/// again when the program ends.
final class LocalPort: @unchecked Sendable {
    /// Called on a queue of its own, one message after the other. `answer` may be called later, once, from anywhere; nil or a
    /// dropped answer tells the other side that nobody answered.
    typealias Handler = @Sendable (_ words: Data, _ sender: Sender, _ answer: Answer) -> Void

    /// The right to answer one question once.
    final class Answer: @unchecked Sendable {
        private let lock = NSLock()
        private var right: mach_port_t
        init(_ right: mach_port_t) { self.right = right }
        func callAsFunction(_ words: Data) {
            let right = lock.withLock { let r = self.right; self.right = 0; return r }
            guard right != 0 else { return }
            // A full queue on the other side must not hold this one.
            let code = LocalMessage.send(words, to: right, remote: MACH_MSG_TYPE_MOVE_SEND_ONCE, timeout: 0)
            if code != KERN_SUCCESS, code != MACH_SEND_TIMED_OUT { LocalMessage.drop(right) }
        }
        deinit { LocalMessage.drop(right) }
    }

    private let closed = DispatchSemaphore(value: 0)
    private let source: any DispatchSourceMachReceive

    /// Nil when the name is taken.
    init?(name: String, handler: @escaping Handler) {
        var port = mach_port_t(0)
        guard bootstrap_check_in(LocalMessage.session, name, &port) == KERN_SUCCESS else { return nil }
        source = DispatchSource.makeMachReceiveSource(port: port, queue: DispatchQueue(label: name))
        source.setEventHandler {
            while true {
                switch LocalMessage.receive(from: port, timeout: 0) {
                case let .message(m): handler(m.words, m.sender, Answer(m.answer))
                case .notOurs: continue
                case .none: return
                }
            }
        }
        source.setCancelHandler { [closed] in
            mach_port_mod_refs(mach_task_self_, port, MACH_PORT_RIGHT_RECEIVE, -1)
            closed.signal()
        }
        source.activate()
    }

    /// Back when the name is free again. Once.
    func close() {
        source.cancel()
        closed.wait()
    }
}
