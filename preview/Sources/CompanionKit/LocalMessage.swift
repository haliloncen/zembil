import Darwin
import Foundation

// One question and one answer between two programs of the same user on this Mac, as Mach messages. No socket, no file, no
// network. The kernel writes the sender's identity (its audit token) into the trailer of every message at the moment it is
// sent, and the token stops naming a process that has become another program since. A Unix socket cannot say that: it names
// whoever touched the connection last.

/// Who sent a message, in the kernel's words.
struct Sender: @unchecked Sendable {
    var token: audit_token_t
    var data: Data { withUnsafeBytes(of: token) { Data($0) } }
}

/// Header, length, words; the words are padded to 4 bytes and never longer than `most`.
enum LocalMessage {
    static let most = 4096
    static let headerSize = MemoryLayout<mach_msg_header_t>.size
    static let wordsAt = headerSize + 4
    /// Room for the largest message and the trailer the kernel adds behind it.
    static let room = wordsAt + most + MemoryLayout<mach_msg_audit_trailer_t>.size
    static let id: mach_msg_id_t = 0x5A42_0001
    /// `MACH_RCV_TRAILER_TYPE(MACH_MSG_TRAILER_FORMAT_0) | MACH_RCV_TRAILER_ELEMENTS(MACH_RCV_TRAILER_AUDIT)`: macros Swift does not see.
    static let auditTrailer = mach_msg_option_t(MACH_RCV_TRAILER_AUDIT) << 24

    /// The user's login session, where the names are. (The global `bootstrap_port` is a plain variable, which Swift 6 refuses.)
    static let session: mach_port_t = {
        var port = mach_port_t(0)
        return task_get_special_port(mach_task_self_, TASK_BOOTSTRAP_PORT, &port) == KERN_SUCCESS ? port : 0
    }()

    static func bits(remote: Int32, local: Int32 = 0) -> mach_msg_bits_t { mach_msg_bits_t(remote) | mach_msg_bits_t(local) << 8 }

    /// Sends `words` to `port`. A right that `remote` moves is used up when the message was sent or not taken in time.
    static func send(_ words: Data, to port: mach_port_t, remote: Int32, answerTo: mach_port_t = 0, timeout: mach_msg_timeout_t) -> kern_return_t {
        guard words.count <= most else { return MACH_SEND_TOO_LARGE }
        let size = wordsAt + (words.count + 3) & ~3
        return withUnsafeTemporaryAllocation(byteCount: size, alignment: 8) { buffer in
            memset(buffer.baseAddress!, 0, size)
            let header = mach_msg_header_t(msgh_bits: bits(remote: remote, local: answerTo == 0 ? 0 : MACH_MSG_TYPE_MAKE_SEND_ONCE), msgh_size: mach_msg_size_t(size),
                                           msgh_remote_port: port, msgh_local_port: answerTo, msgh_voucher_port: 0, msgh_id: id)
            buffer.storeBytes(of: header, as: mach_msg_header_t.self)
            buffer.storeBytes(of: UInt32(words.count), toByteOffset: headerSize, as: UInt32.self)
            words.withUnsafeBytes { UnsafeMutableRawBufferPointer(rebasing: buffer[wordsAt...]).copyMemory(from: $0) }
            let message = buffer.baseAddress!.assumingMemoryBound(to: mach_msg_header_t.self)
            let code = mach_msg(message, MACH_SEND_MSG | MACH_SEND_TIMEOUT, mach_msg_size_t(size), 0, 0, timeout, 0)
            // Not taken in time: the kernel hands the message and its rights back; `mach_msg_destroy` leaves the one to answer.
            if code == MACH_SEND_TIMED_OUT {
                let answer = message.pointee.msgh_local_port
                mach_msg_destroy(message)
                if answer != answerTo { drop(answer) }
            }
            return code
        }
    }

    struct Received {
        var words: Data
        var sender: Sender
        /// The right to answer once; 0 when the sender wants none.
        var answer: mach_port_t
    }

    enum Receipt {
        case message(Received)
        /// A message that is not one of these was taken out and thrown away.
        case notOurs
        case none(kern_return_t)
    }

    /// Takes one message out of `port`, waiting up to `timeout` ms.
    static func receive(from port: mach_port_t, timeout: mach_msg_timeout_t) -> Receipt {
        withUnsafeTemporaryAllocation(byteCount: room, alignment: 8) { buffer in
            memset(buffer.baseAddress!, 0, room)
            let message = buffer.baseAddress!.assumingMemoryBound(to: mach_msg_header_t.self)
            // Larger than `room`: the kernel throws it away and says so.
            let code = mach_msg(message, MACH_RCV_MSG | MACH_RCV_TIMEOUT | auditTrailer, 0, mach_msg_size_t(room), port, timeout, 0)
            guard code == KERN_SUCCESS else { return code == MACH_RCV_TOO_LARGE ? .notOurs : .none(code) }
            let header = message.pointee, size = Int(header.msgh_size)
            // Port rights or memory sent along are not wanted, nor another way to answer than once; whatever came is given back.
            let answer = Int32(header.msgh_bits & 0x1F)
            guard header.msgh_bits & MACH_MSGH_BITS_COMPLEX == 0, answer == MACH_MSG_TYPE_PORT_SEND_ONCE || header.msgh_remote_port == 0, header.msgh_id == id, size >= wordsAt, size <= wordsAt + most else {
                mach_msg_destroy(message)
                return .notOurs
            }
            let count = Int(buffer.loadUnaligned(fromByteOffset: headerSize, as: UInt32.self))
            // The trailer lies behind the message, rounded up to 4 bytes.
            let trailer = buffer.loadUnaligned(fromByteOffset: (size + 3) & ~3, as: mach_msg_audit_trailer_t.self)
            guard count <= size - wordsAt, trailer.msgh_trailer_type == MACH_MSG_TRAILER_FORMAT_0,
                  trailer.msgh_trailer_size >= MemoryLayout<mach_msg_audit_trailer_t>.size else {
                mach_msg_destroy(message)
                return .notOurs
            }
            let words = Data(UnsafeRawBufferPointer(rebasing: buffer[wordsAt ..< wordsAt + count]))
            return .message(Received(words: words, sender: Sender(token: trailer.msgh_audit), answer: header.msgh_remote_port))
        }
    }

    static func drop(_ right: mach_port_t) { if right != 0 { mach_port_deallocate(mach_task_self_, right) } }
}
