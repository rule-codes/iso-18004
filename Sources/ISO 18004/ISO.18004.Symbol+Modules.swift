extension ISO.`18004`.Symbol {
    static func dark(row: Int, column: Int, version: ISO.`18004`.Version) -> Bool {
        switch version.role(row: row, column: column) {
        case .finder: return version.finder(row: row, column: column) != 2

        case .alignment: return version.alignment(row: row, column: column) != 1

        case .timing: return (row + column) % 2 == 0

        case .version:
            var remainder = version.number
            for _ in (0..<12) { remainder = (remainder << 1) ^ (((remainder >> 11) & 1) * 0x1F25) }
            let index = min(row, column) * 3 + max(row, column) - (version.size - 11)
            return ((version.number << 12 | remainder) >> index) & 1 == 1

        case .dark: return true

        case .separator, .format, .data: return false
        }
    }

    static func drawn(_ codewords: [UInt8], version: ISO.`18004`.Version) -> (dark: Grid, reserved: Grid) {
        let size = version.size
        var dark = Grid(version)
        var reserved = Grid(version)
        for row in (0..<size) {
            for column in (0..<size) {
                dark.set(row: row, column: column, Self.dark(row: row, column: column, version: version))
                reserved.set(row: row, column: column, version.role(row: row, column: column) != .data)
            }
        }
        var bytes = codewords.makeIterator()
        var byte: UInt8 = 0
        var bit: UInt8 = 0
        for pair in (0..<size / 2) {
            let even = size - 1 - 2 * pair
            let right = even > 6 ? even : even - 1
            for vertical in (0..<size) {
                let row = pair % 2 == 0 ? size - 1 - vertical : vertical
                for offset in (0..<2) where !reserved.isDark(row: row, column: right - offset) {
                    bit >>= 1
                    if bit == 0 {
                        byte = bytes.next() ?? 0
                        bit = 0x80
                    }
                    dark.set(row: row, column: right - offset, byte & bit != 0)
                }
            }
        }
        return (dark, reserved)
    }

    static func masked(
        _ dark: Grid,
        reserved: Grid,
        level: ISO.`18004`.Correction.Level,
        mask: ISO.`18004`.Mask
    ) -> Grid {
        let size = dark.version.size
        var result = dark
        for row in (0..<size) {
            for column in (0..<size) where !reserved.isDark(row: row, column: column) && mask.inverts(row: row, column: column) {
                result.set(row: row, column: column, !dark.isDark(row: row, column: column))
            }
        }
        let format = level.indicator << 3 | mask.reference
        var remainder = format
        for _ in (0..<10) { remainder = (remainder << 1) ^ (((remainder >> 9) & 1) * 0x537) }
        let bits = (format << 10 | remainder) ^ 0x5412
        func bit(_ index: Int) -> Bool { (bits >> index) & 1 == 1 }
        for index in (0...5) { result.set(row: index, column: 8, bit(index)) }
        result.set(row: 7, column: 8, bit(6))
        result.set(row: 8, column: 8, bit(7))
        result.set(row: 8, column: 7, bit(8))
        for index in (9..<15) { result.set(row: 8, column: 14 - index, bit(index)) }
        for index in (0..<8) { result.set(row: 8, column: size - 1 - index, bit(index)) }
        for index in (8..<15) { result.set(row: size - 15 + index, column: 8, bit(index)) }
        return result
    }

    static func penalty(_ grid: Grid) -> Int {
        let size = grid.version.size
        var result = 0
        for pass in (0..<2) {
            for line in (0..<size) {
                var seen = 0
                for index in (0..<size) {
                    let isDark = pass == 0 ? grid.isDark(row: line, column: index) : grid.isDark(row: index, column: line)
                    seen = seen << 1 | (isDark ? 1 : 0)
                    let (six, five, eleven) = (seen & 0x3F, seen & 0x1F, seen & 0x7FF)
                    if index >= 5, six == 0 || six == 0x3F {
                        result += 1
                    } else if index >= 4, five == 0 || five == 0x1F {
                        result += 3
                    }
                    if index >= 10, eleven == 0b101_1101_0000 || eleven == 0b000_0101_1101 { result += 40 }
                }
            }
        }
        for row in (0..<size - 1) {
            for column in (0..<size - 1) {
                let colour = grid.isDark(row: row, column: column)
                if colour == grid.isDark(row: row, column: column + 1),
                    colour == grid.isDark(row: row + 1, column: column),
                    colour == grid.isDark(row: row + 1, column: column + 1)
                {
                    result += 3
                }
            }
        }
        let total = size * size
        return result + ((abs(grid.dark * 20 - total * 10) + total - 1) / total - 1) * 10
    }
}
