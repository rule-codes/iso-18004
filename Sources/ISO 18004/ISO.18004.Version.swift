extension ISO.`18004` {
    public struct Version: Sendable, Hashable, Comparable {
        let place: UInt8

        public init?(_ number: Cardinal) {
            guard let number = Int(exactly: number), (1...40).contains(number) else { return nil }
            place = UInt8(number - 1)
        }
    }
}

extension ISO.`18004`.Version {
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.place < rhs.place }
}

extension ISO.`18004`.Version {
    public static let all: [Self] = (UInt(1)...40).compactMap { Self(Cardinal($0)) }

    public var number: Int { Int(place) + 1 }

    public var size: Int { number * 4 + 17 }
}
