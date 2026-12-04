extension ISO.`18004` {
    public struct Version: Sendable, Hashable, Comparable {
        public let number: Int

        public init?(_ number: Cardinal) {
            guard let number = Int(exactly: number), (1...40).contains(number) else { return nil }
            self.number = number
        }
    }
}

extension ISO.`18004`.Version {
    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: Version.init(Cardinal(UInt(exactly: $0) ?? .max))")
    public init?<Number: BinaryInteger>(_ number: Number) {
        self.init(Cardinal(UInt(exactly: number) ?? .max))
    }
}

extension ISO.`18004`.Version {
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.number < rhs.number }
}

extension ISO.`18004`.Version {
    public static let all: [Self] = (UInt(1)...40).compactMap { Self(Cardinal($0)) }

    public var size: Int { number * 4 + 17 }
}
