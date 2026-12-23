extension ISO.`18004`.Symbol {
    static func dark(row: Int, column: Int, version: ISO.`18004`.Version) -> Bool {
        switch version.role(row: row, column: column) {
        case .finder: return version.finder(row: row, column: column) != 2

        case .alignment: return version.alignment(row: row, column: column) != 1

        case .timing: return (row + column) % 2 == 0

        case .version:
            var remainder = version.number
            for _ in (0..<12) { remainder = (remainder << 1) ^ ((remainder >> 11) * 0x1F25) }
            let index = min(row, column) * 3 + max(row, column) - (version.size - 11)
            return ((version.number << 12 | remainder) >> index) & 1 == 1

        case .dark: return true

        case .separator, .format, .data: return false
        }
    }

    static func drawn(_ codewords: [UInt8], version: ISO.`18004`.Version) -> (dark: [Bool], reserved: [Bool]) {
        let size = version.size
        var dark = [Bool](repeating: false, count: size * size)
        var reserved = [Bool](repeating: false, count: size * size)
        for row in (0..<size) {
            for column in (0..<size) {
                dark[row * size + column] = Self.dark(row: row, column: column, version: version)
                reserved[row * size + column] = version.role(row: row, column: column) != .data
            }
        }
        var index = 0
        var right = size - 1
        while right >= 1 {
            if right == 6 { right = 5 }
            for vertical in (0..<size) {
                for offset in (0..<2) {
                    let x = right - offset
                    let upward = (right + 1) & 2 == 0
                    let y = upward ? size - 1 - vertical : vertical
                    guard !reserved[y * size + x], index < codewords.count * 8 else { continue }
                    dark[y * size + x] = (codewords[index >> 3] >> (7 - UInt8(index & 7))) & 1 == 1
                    index += 1
                }
            }
            right -= 2
        }
        return (dark, reserved)
    }

    static func masked(
        _ dark: [Bool],
        reserved: [Bool],
        version: ISO.`18004`.Version,
        level: ISO.`18004`.Correction.Level,
        mask: ISO.`18004`.Mask
    ) -> [Bool] {
        let size = version.size
        var result = dark
        for y in (0..<size) {
            for x in (0..<size) {
                guard !reserved[y * size + x] && mask.inverts(row: y, column: x) else { continue }
                result[y * size + x].toggle()
            }
        }
        let format = level.indicator << 3 | mask.reference
        var remainder = format
        for _ in (0..<10) { remainder = (remainder << 1) ^ ((remainder >> 9) * 0x537) }
        let bits = (format << 10 | remainder) ^ 0x5412
        func bit(_ index: Int) -> Bool { (bits >> index) & 1 == 1 }
        func set(_ x: Int, _ y: Int, _ value: Bool) { result[y * size + x] = value }
        for index in (0...5) { set(8, index, bit(index)) }
        set(8, 7, bit(6))
        set(8, 8, bit(7))
        set(7, 8, bit(8))
        for index in (9..<15) { set(14 - index, 8, bit(index)) }
        for index in (0..<8) { set(size - 1 - index, 8, bit(index)) }
        for index in (8..<15) { set(8, size - 15 + index, bit(index)) }
        return result
    }

    static let finders: [[Bool]] = [
        [true, false, true, true, true, false, true, false, false, false, false],
        [false, false, false, false, true, false, true, true, true, false, true],
    ]

    static func penalty(_ modules: [Bool], size: Int) -> Int {
        var result = 0
        for pass in (0..<2) {
            let transposed = pass == 1
            for line in (0..<size) {
                func cell(_ index: Int) -> Bool {
                    transposed ? modules[index * size + line] : modules[line * size + index]
                }
                var run = 1
                for index in (1..<size) {
                    if cell(index) == cell(index - 1) {
                        run += 1
                        if run == 5 { result += 3 } else if run > 5 { result += 1 }
                    } else {
                        run = 1
                    }
                }
                if size >= 11 {
                    for start in (0...(size - 11)) {
                        for finder in finders where (0..<11).allSatisfy({ cell(start + $0) == finder[$0] }) {
                            result += 40
                        }
                    }
                }
            }
        }
        for y in (0..<size - 1) {
            for x in (0..<size - 1) {
                let colour = modules[y * size + x]
                if colour == modules[y * size + x + 1], colour == modules[(y + 1) * size + x], colour == modules[(y + 1) * size + x + 1] {
                    result += 3
                }
            }
        }
        let total = size * size
        let darkCount = modules.count(where: \.self)
        result += ((abs(darkCount * 20 - total * 10) + total - 1) / total - 1) * 10
        return result
    }
}
