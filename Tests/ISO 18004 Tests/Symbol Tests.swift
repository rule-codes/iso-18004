import Testing

@testable import ISO_18004

enum `ISO.18004.Symbol Tests` {}

extension `ISO.18004.Symbol Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `ISO.18004.Symbol Tests`.Test.Unit {
    @Test
    func `the annex example 01234567 at 1-M gives the standard's data and error correction codewords`() throws {
        let version = try #require(ISO.`18004`.Version(1))
        let data = ISO.`18004`.Symbol.codewords(Array("01234567".utf8), mode: .numeric, level: .medium, version: version)
        #expect(data == [0x10, 0x20, 0x0C, 0x56, 0x61, 0x80, 0xEC, 0x11, 0xEC, 0x11, 0xEC, 0x11, 0xEC, 0x11, 0xEC, 0x11])
        let all = ISO.`18004`.Symbol.interleaved(data, level: .medium, version: version)
        #expect(Array(all.suffix(10)) == [0xA5, 0x24, 0xD4, 0xC1, 0xED, 0x36, 0xC7, 0x87, 0x2C, 0x55])
    }

    @Test
    func `capacities match the standard's table for versions 1 and 40`() throws {
        let one = try #require(ISO.`18004`.Version(1))
        let forty = try #require(ISO.`18004`.Version(40))
        let expected: [(ISO.`18004`.Correction.Level, [Cardinal], [Cardinal])] = [
            (.low, [41, 25, 17], [7089, 4296, 2953]),
            (.medium, [34, 20, 14], [5596, 3391, 2331]),
            (.quartile, [27, 16, 11], [3993, 2420, 1663]),
            (.high, [17, 10, 7], [3057, 1852, 1273]),
        ]
        for (level, first, last) in expected {
            #expect([ISO.`18004`.Mode.numeric, .alphanumeric, .byte].map { one.capacity($0, level) } == first)
            #expect([ISO.`18004`.Mode.numeric, .alphanumeric, .byte].map { forty.capacity($0, level) } == last)
        }
    }

    @Test
    func `the mode is the most compact one that holds the data`() {
        #expect(ISO.`18004`.Mode(Array("0123456789".utf8)) == .numeric)
        #expect(ISO.`18004`.Mode(Array("HELLO WORLD".utf8)) == .alphanumeric)
        #expect(ISO.`18004`.Mode(Array("hello".utf8)) == .byte)
    }

    @Test
    func `a symbol takes the smallest version that holds its data`() throws {
        #expect(ISO.`18004`.Symbol(Array("example.org".utf8), level: .medium)?.size == 21)
        #expect(ISO.`18004`.Symbol([UInt8](repeating: 0x61, count: 200), level: .medium)?.version.number == 10)
        #expect(ISO.`18004`.Symbol([UInt8](repeating: 0x61, count: 2953), level: .low)?.version.number == 40)
        #expect(ISO.`18004`.Symbol(Array(repeating: UInt8(ascii: "7"), count: 41), level: .low)?.version.number == 1)
    }

    @Test
    func `the extent adds a quiet zone of four modules on every side`() throws {
        let symbol = try #require(ISO.`18004`.Symbol(Array("example.org".utf8), level: .medium))
        #expect(symbol.extent == 29)
    }

    @Test
    func `the format information names the level and the mask`() throws {
        let symbol = try #require(ISO.`18004`.Symbol(Array("example.org".utf8), level: .low, mask: ISO.`18004`.Mask(4)))
        #expect(symbol.mask.reference == 4)
        let rows = symbol.modules
        let bits = (0...5).map { rows[$0][8] } + [rows[7][8], rows[8][8], rows[8][7]] + (9..<15).map { rows[8][14 - $0] }
        let read = bits.enumerated().reduce(0) { $0 | ($1.element ? 1 << $1.offset : 0) } ^ 0x5412
        #expect(read >> 10 == 0b01_100)
    }
    @Test
    func `every version from 1 to 40 makes a model 2 symbol at all four levels`() throws {
        #expect(ISO.`18004`.Version.all.map(\.number) == Array(1...40))
        #expect(ISO.`18004`.Correction.Level.allCases == [.low, .medium, .quartile, .high])
        let mask = try #require(ISO.`18004`.Mask(0))
        for version in ISO.`18004`.Version.all {
            for level in ISO.`18004`.Correction.Level.allCases {
                let symbol = ISO.`18004`.Symbol([], level: level, version: version, mask: mask)
                #expect(symbol?.size == version.number * 4 + 17)
            }
        }
    }

    @Test
    func `a symbol holds its data in one mode of numeric, alphanumeric or byte`() {
        #expect(ISO.`18004`.Mode.allCases == [.numeric, .alphanumeric, .byte])
        for mode in ISO.`18004`.Mode.allCases {
            #expect(ISO.`18004`.Symbol(Array("0123".utf8), level: .medium, mode: mode)?.mode == mode)
        }
    }

    @Test
    func `all eight mask patterns are provided`() {
        #expect(ISO.`18004`.Mask.all.map(\.reference) == Array(0...7))
        for mask in ISO.`18004`.Mask.all {
            #expect(ISO.`18004`.Symbol(Array("example.org".utf8), level: .medium, mask: mask)?.mask == mask)
        }
    }

    @Test
    func `without a mask a symbol takes the lowest penalty, ties going to the lower reference`() throws {
        for text in ["example.org", "01234567", "HELLO WORLD"] {
            let data = Array(text.utf8)
            let chosen = try #require(ISO.`18004`.Symbol(data, level: .medium))
            let penalties = try ISO.`18004`.Mask.all.map { mask in
                let symbol = try #require(ISO.`18004`.Symbol(data, level: .medium, mask: mask))
                return ISO.`18004`.Symbol.penalty(symbol.modules.flatMap { $0 }, size: symbol.size)
            }
            let lowest = try #require(penalties.min())
            #expect(chosen.mask.reference == penalties.firstIndex(of: lowest))
        }
    }

    @Test
    func `byte mode writes the bytes as given`() throws {
        let version = try #require(ISO.`18004`.Version(1))
        let data = ISO.`18004`.Symbol.codewords([0xC3, 0xA9], mode: .byte, level: .low, version: version)
        #expect(Array(data.prefix(4)) == [0x40, 0x2C, 0x3A, 0x90])
    }
}

extension `ISO.18004.Symbol Tests`.Test.`Edge Case` {
    @Test
    func `data no symbol holds is refused`() {
        #expect(ISO.`18004`.Symbol([UInt8](repeating: 0x61, count: 2954), level: .low) == nil)
        #expect(ISO.`18004`.Symbol([UInt8](repeating: 0x61, count: 1274), level: .high) == nil)
    }

    @Test
    func `a version or mode that cannot hold the data is refused`() throws {
        #expect(ISO.`18004`.Symbol([UInt8](repeating: 0x61, count: 200), level: .medium, version: ISO.`18004`.Version(9)) == nil)
        #expect(ISO.`18004`.Symbol(Array("abc".utf8), level: .medium, mode: .numeric) == nil)
        #expect(ISO.`18004`.Version(0) == nil)
        #expect(ISO.`18004`.Version(41) == nil)
        #expect(ISO.`18004`.Mask(8) == nil)
    }

    @Test
    func `empty data makes a version 1 symbol`() {
        #expect(ISO.`18004`.Symbol([], level: .high)?.version.number == 1)
    }
}
