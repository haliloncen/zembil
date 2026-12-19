import Foundation

/// Where each line starts, in UTF-16 units (what the text system counts in). Lines end at \n, like the highlighter's.
struct LineMap {
    private(set) var starts: [Int] = [0]
    private(set) var length = 0

    init(_ text: NSString) { reset(text) }

    mutating func reset(_ text: NSString) {
        starts = [0]
        length = text.length
        scan(text, 0 ..< length) { starts.append($0) }
    }

    var count: Int { starts.count }

    func line(at location: Int) -> Int {
        var low = 0, high = starts.count - 1
        while low < high { let mid = (low + high + 1) / 2; if starts[mid] <= location { low = mid } else { high = mid - 1 } }
        return low
    }

    func range(of line: Int) -> NSRange { NSRange(starts[line] ..< (line + 1 < starts.count ? starts[line + 1] : length)) }

    /// After an edit: `edited` is the new range in `text`, `delta` the change in length.
    mutating func edit(_ text: NSString, edited: NSRange, delta: Int) {
        let first = line(at: edited.location), oldEnd = edited.location + edited.length - delta
        var last = first
        while last + 1 < starts.count, starts[last + 1] <= oldEnd { last += 1 }
        var fresh: [Int] = []
        scan(text, edited.location ..< edited.location + edited.length) { fresh.append($0) }
        starts.replaceSubrange(first + 1 ..< last + 1, with: fresh)
        if delta != 0 {
            let from = first + 1 + fresh.count
            starts.withUnsafeMutableBufferPointer { p in var i = from; while i < p.count { p[i] += delta; i += 1 } }
        }
        length = text.length
    }

    private func scan(_ text: NSString, _ range: Range<Int>, _ found: (Int) -> Void) {
        var buffer = [unichar](repeating: 0, count: 8192), at = range.lowerBound
        while at < range.upperBound {
            let n = min(buffer.count, range.upperBound - at)
            text.getCharacters(&buffer, range: NSRange(location: at, length: n))
            for i in 0 ..< n where buffer[i] == 10 { found(at + i + 1) }
            at += n
        }
    }
}
