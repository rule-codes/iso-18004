extension ISO.`18004`.Symbol {
    static func codewords(
        _ data: [UInt8],
        mode: ISO.`18004`.Mode,
        level: ISO.`18004`.Correction.Level,
        version: ISO.`18004`.Version
    ) -> [UInt8] {
        let capacity = version.data(level)
        var stream = Stream()
        stream.append(mode.indicator, 4)
        stream.append(data.count, mode.count(version))
        mode.write(data, to: &stream)
        for _ in (0..<4) where stream.bytes.count < capacity { stream.append(false) }
        while !stream.isAligned { stream.append(false) }
        var pad = 0xEC
        while stream.bytes.count < capacity {
            stream.append(pad, 8)
            pad = pad == 0xEC ? 0x11 : 0xEC
        }
        return stream.bytes
    }

    static func interleaved(
        _ data: [UInt8],
        level: ISO.`18004`.Correction.Level,
        version: ISO.`18004`.Version
    ) -> [UInt8] {
        let divisor = Self.divisor(version.entry(level.correction))
        var left = version.entry(level.blocks)
        var rest = data[...]
        var blocks: [[UInt8]] = []
        blocks.reserveCapacity(left)
        while left > 0 {
            let block = rest.prefix(rest.count / left)
            rest = rest.dropFirst(block.count)
            blocks.append(Array(block))
            left -= 1
        }
        var result: [UInt8] = []
        result.reserveCapacity(version.codewords)
        Self.interleave(blocks, into: &result, upTo: data.count)
        Self.interleave(blocks.map { Self.remainder($0, divisor) }, into: &result, upTo: version.codewords)
        return result
    }

    static func interleave(_ blocks: [[UInt8]], into result: inout [UInt8], upTo count: Int) {
        var position = 0
        while result.count < count {
            for block in blocks where position < block.count { result.append(block[position]) }
            position += 1
        }
    }

    static func product(_ x: UInt8, _ y: UInt8) -> UInt8 {
        var z = 0
        for shift in stride(from: 7, through: 0, by: -1) {
            z = (z << 1) ^ (((z >> 7) & 1) * 0x11D)
            z ^= ((Int(y) >> shift) & 1) * Int(x)
        }
        return UInt8(truncatingIfNeeded: z)
    }

    static func divisor(_ degree: Int) -> [UInt8] {
        var result: [UInt8] = []
        result.reserveCapacity(degree)
        var root: UInt8 = 1
        for _ in (0..<degree) {
            result.append(0)
            var carry = root
            for index in result.indices {
                let coefficient = result[index]
                result[index] = coefficient ^ carry
                carry = product(coefficient, root)
            }
            root = product(root, 2)
        }
        return result
    }

    static func remainder(_ data: [UInt8], _ divisor: [UInt8]) -> [UInt8] {
        var terms = divisor.reversed().map { (divisor: $0, rest: UInt8(0)) }
        for byte in data {
            if let last = terms.last {
                let factor = byte ^ last.rest
                var carry: UInt8 = 0
                for index in terms.indices {
                    let rest = terms[index].rest
                    terms[index].rest = carry ^ product(terms[index].divisor, factor)
                    carry = rest
                }
            }
        }
        return terms.reversed().map({ $0.rest })
    }
}
