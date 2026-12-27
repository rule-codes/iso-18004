extension ISO.`18004`.Symbol {
    struct Stream {
        private(set) var bytes: [UInt8] = []
        private var pending: UInt16 = 1
    }
}

extension ISO.`18004`.Symbol.Stream {
    var isAligned: Bool { pending == 1 }

    mutating func append(_ bit: Bool) {
        pending = pending << 1 | (bit ? 1 : 0)
        if pending >= 0x100 {
            bytes.append(UInt8(truncatingIfNeeded: pending))
            pending = 1
        }
    }

    mutating func append(_ value: Int, _ width: UInt8) {
        for shift in stride(from: Int(width) - 1, through: 0, by: -1) { append((value >> shift) & 1 == 1) }
    }
}
