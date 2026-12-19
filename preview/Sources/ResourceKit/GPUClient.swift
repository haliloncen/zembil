// GPU time per process, from the graphics driver's entries in the IO registry. The calls are public and need no permission;
// the two keys are not documented. When they go away, so does the number.

import Darwin
import IOKit

public struct GPUClient: Sendable, Equatable {
    /// The registry's own number for this connection; a process can have several.
    public var id: UInt64
    public var pid: pid_t
    /// ns since the connection was made.
    public var time: UInt64

    public init(id: UInt64, pid: pid_t, time: UInt64) {
        self.id = id
        self.pid = pid
        self.time = time
    }

    /// nil when no entry has both keys. The window server always has a connection, so that means: this system does not tell.
    static func readAll() -> [GPUClient]? {
        var services: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &services) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(services) }
        var out: [GPUClient] = []
        while case let service = IOIteratorNext(services), service != 0 {
            defer { IOObjectRelease(service) }
            var children: io_iterator_t = 0
            guard IORegistryEntryGetChildIterator(service, kIOServicePlane, &children) == KERN_SUCCESS else { continue }
            defer { IOObjectRelease(children) }
            while case let child = IOIteratorNext(children), child != 0 {
                defer { IOObjectRelease(child) }
                func property(_ key: String) -> Any? { IORegistryEntryCreateCFProperty(child, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() }
                guard let creator = property("IOUserClientCreator") as? String, let pid = pid(in: creator),
                      let usage = property("AppUsage") as? [[String: Any]] else { continue }
                var id: UInt64 = 0
                guard IORegistryEntryGetRegistryEntryID(child, &id) == KERN_SUCCESS else { continue }
                out.append(GPUClient(id: id, pid: pid, time: usage.reduce(0) { $0 &+ (($1["accumulatedGPUTime"] as? UInt64) ?? 0) }))
            }
        }
        return out.isEmpty ? nil : out
    }

    /// "pid 1234, name"
    static func pid(in creator: String) -> pid_t? {
        guard creator.hasPrefix("pid ") else { return nil }
        return pid_t(creator.dropFirst(4).prefix { $0.isNumber })
    }
}
