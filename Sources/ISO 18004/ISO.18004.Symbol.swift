extension ISO.`18004` {
    public struct Symbol: Sendable, Hashable {
        public let version: ISO.`18004`.Version
        public let level: ISO.`18004`.Correction.Level
        public let mode: ISO.`18004`.Mode
        public let mask: ISO.`18004`.Mask
        public let modules: [[Bool]]

        public init?(
            _ data: [UInt8],
            level: ISO.`18004`.Correction.Level,
            mode: ISO.`18004`.Mode? = nil,
            version: ISO.`18004`.Version? = nil,
            mask: ISO.`18004`.Mask? = nil
        ) {
            let mode = mode ?? ISO.`18004`.Mode(data)
            guard mode.holds(data),
                let smallest = ISO.`18004`.Version.all.first(where: { $0.characters(mode, level) >= data.count })
            else { return nil }
            let version = version ?? smallest
            guard version >= smallest else { return nil }
            let codewords = Self.interleaved(
                Self.codewords(data, mode: mode, level: level, version: version),
                level: level,
                version: version
            )
            let drawn = Self.drawn(codewords, version: version)
            var chosen = mask ?? .first
            var best = Self.masked(drawn.dark, reserved: drawn.reserved, level: level, mask: chosen)
            if mask == nil {
                var lowest = Self.penalty(best)
                for candidate in ISO.`18004`.Mask.all.dropFirst() {
                    let masked = Self.masked(drawn.dark, reserved: drawn.reserved, level: level, mask: candidate)
                    let penalty = Self.penalty(masked)
                    if penalty < lowest {
                        lowest = penalty
                        best = masked
                        chosen = candidate
                    }
                }
            }
            self.version = version
            self.level = level
            self.mode = mode
            self.mask = chosen
            self.modules = best.rows
        }
    }
}

extension ISO.`18004`.Symbol {
    public var size: Int { version.size }

    public var extent: Int { size + 2 * Self.quiet }
}

extension ISO.`18004`.Symbol {
    public static var quiet: Int { 4 }
}
