extension ISO.`18004` {
    public enum Mode: Sendable, Hashable, CaseIterable {
        case numeric
        case alphanumeric
        case byte
    }
}

extension ISO.`18004`.Mode {
    static let alphanumerics: [UInt8] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".utf8)

    public init(_ data: [UInt8]) {
        self = [Self.numeric, .alphanumeric].first { $0.holds(data) } ?? .byte
    }

    public func holds(_ data: [UInt8]) -> Bool {
        switch self {
        case .numeric: data.allSatisfy { (0x30...0x39).contains($0) }

        case .alphanumeric: data.allSatisfy { Self.alphanumerics.contains($0) }

        case .byte: true
        }
    }

    var indicator: Int {
        switch self {
        case .numeric: 0b0001
        case .alphanumeric: 0b0010
        case .byte: 0b0100
        }
    }

    func count(_ version: ISO.`18004`.Version) -> UInt8 {
        switch (self, version.number) {
        case (.numeric, ..<10): 10
        case (.numeric, ..<27): 12
        case (.numeric, _): 14
        case (.alphanumeric, ..<10): 9
        case (.alphanumeric, ..<27): 11
        case (.alphanumeric, _): 13
        case (.byte, ..<10): 8
        case (.byte, _): 16
        }
    }

    func characters(_ bits: Int) -> Int {
        switch self {
        case .numeric: 3 * (bits / 10) + (bits % 10 >= 7 ? 2 : bits % 10 >= 4 ? 1 : 0)
        case .alphanumeric: 2 * (bits / 11) + (bits % 11 >= 6 ? 1 : 0)
        case .byte: bits / 8
        }
    }

    func write(_ data: [UInt8], to stream: inout ISO.`18004`.Symbol.Stream) {
        switch self {
        case .numeric:
            var digits = data.lazy.map { $0 & 0x0F }.makeIterator()
            while let first = digits.next() {
                guard let second = digits.next() else { return stream.append(Int(first), 4) }
                guard let third = digits.next() else { return stream.append(Int(first) * 10 + Int(second), 7) }
                stream.append(Int(first) * 100 + Int(second) * 10 + Int(third), 10)
            }

        case .alphanumeric:
            var values = data.lazy.compactMap { Self.alphanumerics.firstIndex(of: $0) }.map { UInt8(truncatingIfNeeded: $0) }.makeIterator()
            while let first = values.next() {
                guard let second = values.next() else { return stream.append(Int(first), 6) }
                stream.append(Int(first) * 45 + Int(second), 11)
            }

        case .byte:
            for byte in data { stream.append(Int(byte), 8) }
        }
    }
}
