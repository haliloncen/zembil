import AccountKit
import Bootstrap
import Darwin
import Foundation
import Testing
import TestWaits
@testable import CompanionKit

@Suite("Asked by another app: the messages")
struct LocalPortTests {
    let name = "works.halil.zembil.test.\(UUID().uuidString)"

    /// Asks in-process and gives back what came.
    func ask(_ words: Data, wait: mach_msg_timeout_t = 60000) -> LocalMessage.Receipt {
        var service = mach_port_t(0), mine = mach_port_t(0)
        guard bootstrap_look_up(LocalMessage.session, name, &service) == KERN_SUCCESS else { return .none(KERN_FAILURE) }
        mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &mine)
        defer { mach_port_mod_refs(mach_task_self_, mine, MACH_PORT_RIGHT_RECEIVE, -1); LocalMessage.drop(service) }
        let code = LocalMessage.send(words, to: service, remote: MACH_MSG_TYPE_COPY_SEND, answerTo: mine, timeout: 60000)
        return code == KERN_SUCCESS ? LocalMessage.receive(from: mine, timeout: wait) : .none(code)
    }

    func words(_ receipt: LocalMessage.Receipt) -> Data? { if case let .message(m) = receipt { m.words } else { nil } }

    @Test func wordsOfEveryLengthComeBack() throws {
        let port = try #require(LocalPort(name: name) { words, _, answer in answer(Data(words.reversed())) })
        defer { port.close() }
        for count in [0, 1, 2, 3, 4, 5, 1023, LocalMessage.most - 1, LocalMessage.most] {
            let sent = Data((0 ..< count).map { UInt8(truncatingIfNeeded: $0 &* 7) })
            #expect(words(ask(sent)) == Data(sent.reversed()))
        }
        guard case let .none(code) = ask(Data(count: LocalMessage.most + 1)) else { Issue.record("too long was sent"); return }
        #expect(code == MACH_SEND_TOO_LARGE)
    }

    @Test func aDroppedAnswerIsSaidAtOnce() throws {
        let port = try #require(LocalPort(name: name) { _, _, _ in })
        defer { port.close() }
        guard case .notOurs = ask(Data("?".utf8)) else { Issue.record("nothing said"); return }
    }

    /// Messages that are none of ours: wrong id, too short, too long, a length that lies, a port sent along, a right to
    /// answer again and again. None gets through, and the next question is answered.
    @Test func brokenMessagesAreThrownAway() throws {
        let got = Got()
        let port = try #require(LocalPort(name: name) { words, _, answer in got.add(words); answer(words) })
        defer { port.close() }
        var service = mach_port_t(0), mine = mach_port_t(0)
        try #require(bootstrap_look_up(LocalMessage.session, name, &service) == KERN_SUCCESS)
        mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &mine)
        mach_port_insert_right(mach_task_self_, mine, mine, mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND))
        defer { mach_port_destruct(mach_task_self_, mine, 0, 0); LocalMessage.drop(service) }
        func send(size: Int, id: mach_msg_id_t = LocalMessage.id, count: UInt32 = 0, local: Int32 = 0, port sent: Bool = false) -> kern_return_t {
            var bytes = [UInt64](repeating: 0, count: size / 8 + 1)
            return bytes.withUnsafeMutableBytes { b in
                var bits = LocalMessage.bits(remote: MACH_MSG_TYPE_COPY_SEND, local: local)
                if sent { bits |= MACH_MSGH_BITS_COMPLEX }
                b.storeBytes(of: mach_msg_header_t(msgh_bits: bits, msgh_size: mach_msg_size_t(size), msgh_remote_port: service,
                                                   msgh_local_port: local == 0 ? 0 : mine, msgh_voucher_port: 0, msgh_id: id), as: mach_msg_header_t.self)
                if size >= LocalMessage.wordsAt { b.storeBytes(of: sent ? 1 : count, toByteOffset: LocalMessage.headerSize, as: UInt32.self) }
                if sent {
                    b.storeBytes(of: mine, toByteOffset: LocalMessage.wordsAt, as: mach_port_t.self)
                    b.storeBytes(of: UInt32(MACH_MSG_TYPE_COPY_SEND) << 16, toByteOffset: LocalMessage.wordsAt + 8, as: UInt32.self)
                }
                return mach_msg(b.baseAddress!.assumingMemoryBound(to: mach_msg_header_t.self), MACH_SEND_MSG | MACH_SEND_TIMEOUT, mach_msg_size_t(size), 0, 0, 60000, 0)
            }
        }
        #expect(send(size: 64, id: 7) == KERN_SUCCESS)
        #expect(send(size: LocalMessage.headerSize) == KERN_SUCCESS)
        #expect(send(size: 20000) == KERN_SUCCESS)
        #expect(send(size: 64, count: 4000) == KERN_SUCCESS)
        #expect(send(size: 64, count: .max) == KERN_SUCCESS)
        #expect(send(size: 64, port: true) == KERN_SUCCESS)
        #expect(send(size: 64, local: MACH_MSG_TYPE_MAKE_SEND) == KERN_SUCCESS)
        #expect(words(ask(Data("still here".utf8))) == Data("still here".utf8))
        #expect(got.all == [Data("still here".utf8)])
    }

    final class Got: @unchecked Sendable {
        private let lock = NSLock()
        private var words: [Data] = []
        func add(_ w: Data) { lock.withLock { words.append(w) } }
        var all: [Data] { lock.withLock { words } }
    }

    /// Nothing is left behind by questions, answers and dropped answers.
    @Test func noPortsPileUp() throws {
        let port = try #require(LocalPort(name: name) { words, _, answer in if !words.isEmpty { answer(words) } })
        defer { port.close() }
        func names() -> Int {
            var list: mach_port_name_array_t?, kinds: mach_port_type_array_t?, a = mach_msg_type_number_t(0), b = mach_msg_type_number_t(0)
            mach_port_names(mach_task_self_, &list, &a, &kinds, &b)
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: list)), vm_size_t(a) * 4)
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: kinds)), vm_size_t(b) * 4)
            return Int(a)
        }
        for _ in 0 ..< 10 { _ = ask(Data("a".utf8)); _ = ask(Data()) }
        let before = names()
        for _ in 0 ..< 500 { _ = ask(Data("a".utf8)); _ = ask(Data()) }
        // Questions nobody takes: the queue is full after a few.
        var full = mach_port_t(0), mine = mach_port_t(0), late = 0
        mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &full)
        mach_port_insert_right(mach_task_self_, full, full, mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND))
        mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &mine)
        for _ in 0 ..< 500 where LocalMessage.send(Data("a".utf8), to: full, remote: MACH_MSG_TYPE_COPY_SEND, answerTo: mine, timeout: 1) == MACH_SEND_TIMED_OUT { late += 1 }
        mach_port_mod_refs(mach_task_self_, mine, MACH_PORT_RIGHT_RECEIVE, -1)
        mach_port_destruct(mach_task_self_, full, 0, 0)
        #expect(late > 400)
        #expect(names() < before + 100)
    }

    @MainActor
    @Test func theDoorOpensAgainAndWaitsForItsName() async throws {
        let trusts = try #require(ProgramSignature("identifier nobody"))
        let door = CompanionDoor(accounts: MadeUpAccounts(), name: name, trusts: trusts), other = CompanionDoor(accounts: MadeUpAccounts(), name: name, trusts: trusts)
        other.retry = .milliseconds(20)
        for _ in 0 ..< 50 {
            door.setOpen(true)
            await until { door.isOpen }
            #expect(door.isOpen)
            door.setOpen(false)
            #expect(!door.isOpen)
        }
        door.setOpen(true)
        await until { door.isOpen }
        var said: [String] = []
        other.onTrace = { said.append($0) }
        other.setOpen(true)
        #expect(!other.isOpen)
        try await Task.sleep(for: .milliseconds(100))
        #expect(!other.isOpen)
        door.setOpen(false)
        await until { other.isOpen }
        #expect(other.isOpen)
        #expect(said == ["companion: the name is taken, closed for now"])
        other.setOpen(false)
        // A build that trusts nobody never opens.
        let closed = CompanionDoor(accounts: MadeUpAccounts(), name: name, trusts: nil)
        closed.setOpen(true)
        #expect(!closed.isOpen)
    }
}
