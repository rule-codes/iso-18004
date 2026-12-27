extension ISO.`18004` {
    public struct Mask: Sendable, Hashable {
        public let reference: Int

        public init?(_ reference: Ordinal) {
            guard let reference = Int(exactly: reference), (0...7).contains(reference) else { return nil }
            self.reference = reference
        }

        private init() { reference = 0 }
    }
}

extension ISO.`18004`.Mask {
    static let first = Self()

    public static let all: [Self] = (UInt(0)...7).compactMap { Self(Ordinal($0)) }

    func inverts(row i: Int, column j: Int) -> Bool {
        switch reference {
        case 0: (i + j) % 2 == 0
        case 1: i % 2 == 0
        case 2: j % 3 == 0
        case 3: (i + j) % 3 == 0
        case 4: (i / 2 + j / 3) % 2 == 0
        case 5: i * j % 2 + i * j % 3 == 0
        case 6: (i * j % 2 + i * j % 3) % 2 == 0
        default: ((i + j) % 2 + i * j % 3) % 2 == 0
        }
    }
}
