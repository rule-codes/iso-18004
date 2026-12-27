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
    static func grid(_ symbol: ISO.`18004`.Symbol) -> ISO.`18004`.Symbol.Grid {
        var grid = ISO.`18004`.Symbol.Grid(symbol.version)
        for (row, modules) in symbol.modules.enumerated() {
            for (column, dark) in modules.enumerated() { grid.set(row: row, column: column, dark) }
        }
        return grid
    }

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
                return ISO.`18004`.Symbol.penalty(Self.grid(symbol))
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

extension `ISO.18004.Symbol Tests`.Test.Unit {
    @Test
    func `digits are written three in ten bits, two in seven and one in four`() throws {
        let version = try #require(ISO.`18004`.Version(1))
        let expected: [(String, [UInt8])] = [
            ("987", [0x10, 0x0F, 0xDB, 0x00]),
            ("98", [0x10, 0x0B, 0x10, 0x00]),
            ("9", [0x10, 0x06, 0x40, 0xEC]),
        ]
        for (text, bytes) in expected {
            let data = ISO.`18004`.Symbol.codewords(Array(text.utf8), mode: .numeric, level: .low, version: version)
            #expect(Array(data.prefix(4)) == bytes, "\(text)")
        }
    }

    @Test
    func `characters are written two in eleven bits and one in six`() throws {
        let version = try #require(ISO.`18004`.Version(1))
        let data = ISO.`18004`.Symbol.codewords(Array("AC-42".utf8), mode: .alphanumeric, level: .low, version: version)
        #expect(Array(data.prefix(6)) == [0x20, 0x29, 0xCE, 0xE7, 0x21, 0x00])
    }

    @Test
    func `short blocks come first, and codewords are taken from each block in turn`() throws {
        let version = try #require(ISO.`18004`.Version(5))
        let data = (0..<62).map(UInt8.init)
        let all = ISO.`18004`.Symbol.interleaved(data, level: .quartile, version: version)
        #expect(all.count == 134)
        #expect(Array(all.prefix(8)) == [0, 15, 30, 46, 1, 16, 31, 47])
        #expect(Array(all[56..<62]) == [14, 29, 44, 60, 45, 61])
        let divisor = ISO.`18004`.Symbol.divisor(18)
        let blocks = [data[0..<15], data[15..<30], data[30..<46], data[46..<62]].map { ISO.`18004`.Symbol.remainder(Array($0), divisor) }
        #expect(Array(all[62...]) == (0..<18).flatMap { position in blocks.map { $0[position] } })
    }

    @Test
    func `the generator polynomials of degree 7 and 10 are those of the standard's annex`() {
        func powers(_ exponents: [Int]) -> [UInt8] {
            exponents.map { exponent in (0..<exponent).reduce(UInt8(1)) { value, _ in ISO.`18004`.Symbol.product(value, 2) } }
        }
        #expect(ISO.`18004`.Symbol.divisor(7) == powers([87, 229, 146, 149, 238, 102, 21]))
        #expect(ISO.`18004`.Symbol.divisor(10) == powers([251, 67, 46, 61, 118, 70, 64, 94, 32, 45]))
    }

    static func penalty(_ isDark: (_ row: Int, _ column: Int) -> Bool) throws -> Int {
        var grid = ISO.`18004`.Symbol.Grid(try #require(ISO.`18004`.Version(1)))
        for row in (0..<21) {
            for column in (0..<21) { grid.set(row: row, column: column, isDark(row, column)) }
        }
        return ISO.`18004`.Symbol.penalty(grid)
    }

    @Test
    func `the penalty counts runs, blocks, finder patterns and the share of dark modules`() throws {
        func checkered(_ row: Int, _ column: Int) -> Bool { (row + column) % 2 == 0 }
        #expect(try Self.penalty(checkered) == 0)
        #expect(try Self.penalty { _, _ in true } == 2 * 21 * 19 + 3 * 400 + 90)
        #expect(try Self.penalty { _, _ in false } == 2 * 21 * 19 + 3 * 400 + 90)
        #expect(try Self.penalty { $0 == 10 && $1 < 5 || checkered($0, $1) } == 3)
        #expect(try Self.penalty { $0 == 10 && $1 > 15 || checkered($0, $1) } == 3)
        #expect(try Self.penalty { $1 == 10 && $0 < 6 || checkered($0, $1) } == 5)
    }

    @Test(arguments: [0, 10])
    func `a finder pattern costs forty at both ends of a line, along rows and columns`(_ start: Int) throws {
        for pattern in ["10111010000", "00001011101"] {
            let cells = pattern.map { $0 == "1" }
            func isDark(_ row: Int, _ column: Int) -> Bool {
                row == 10 && (start..<start + 11).contains(column) ? cells[column - start] : (row + column) % 2 == 0
            }
            func plain(_ row: Int, _ column: Int) -> Bool {
                row == 10 && (start..<start + 11).contains(column) ? !cells[column - start] : (row + column) % 2 == 0
            }
            let along = try Self.penalty(isDark)
            #expect(try Self.penalty { isDark($1, $0) } == along)
            #expect(along >= 40)
            #expect(try Self.penalty(plain) < 40)
        }
    }
}

extension `ISO.18004.Symbol Tests`.Test.Unit {
    static let masked: [[UInt64]] = [
        [
            0x1FD87F, 0x105241, 0x17535D, 0x17505D, 0x17545D, 0x104441, 0x1FD57F, 0x001000, 0x0D615F, 0x081E11, 0x06EC58, 0x0DA6AE, 0x115775, 0x001A45, 0x1FD42C, 0x104B68, 0x17547F, 0x174AA2,
            0x1752E9, 0x10578B, 0x1FC2E1,
        ],
        [
            0x1FC27F, 0x104841, 0x17495D, 0x175A5D, 0x174E5D, 0x105E41, 0x1FD57F, 0x001A00, 0x0C4B68, 0x02B4BB, 0x0C46F2, 0x070C04, 0x1BFDDF, 0x0010EF, 0x1FCE86, 0x1041C2, 0x174ED5, 0x174008,
            0x175843, 0x105D21, 0x1FC84B,
        ],
        [
            0x1FD47F, 0x104141, 0x174F5D, 0x17435D, 0x17585D, 0x105741, 0x1FD57F, 0x000300, 0x0FED31, 0x10BD9F, 0x01F029, 0x150520, 0x164B04, 0x0019CB, 0x1FD85D, 0x1058E6, 0x17580E, 0x17592C,
            0x175E98, 0x105405, 0x1FCE90,
        ],
        [
            0x1FC47F, 0x105A41, 0x17525D, 0x17435D, 0x17435D, 0x104A41, 0x1FD57F, 0x000800, 0x0EC006, 0x10BD9F, 0x176B44, 0x0E2896, 0x164B04, 0x0012A6, 0x1FC5EB, 0x1058E6, 0x174363, 0x17549A,
            0x175E98, 0x105F68, 0x1FC326,
        ],
        [
            0x1FCC7F, 0x104941, 0x17585D, 0x17445D, 0x17505D, 0x105F41, 0x1FD57F, 0x000400, 0x0955B4, 0x1E857C, 0x107735, 0x04823C, 0x1873E7, 0x001128, 0x1FCF41, 0x104FFA, 0x1750ED, 0x1741CF,
            0x174984, 0x105319, 0x1FC673,
        ],
        [
            0x1FD27F, 0x105941, 0x174F5D, 0x174F5D, 0x17485D, 0x104F41, 0x1FD57F, 0x000B00, 0x087D83, 0x17A1EE, 0x01F029, 0x170D00, 0x1BFDDF, 0x0011EB, 0x1FD85D, 0x104497, 0x17480E, 0x17410C,
            0x174843, 0x105C25, 0x1FCE90,
        ],
        [
            0x1FC27F, 0x105941, 0x174B5D, 0x175F5D, 0x175A5D, 0x104941, 0x1FD57F, 0x001B00, 0x0BD9DA, 0x17A1EE, 0x056260, 0x168B18, 0x1BFDDF, 0x001128, 0x1FCCCF, 0x105497, 0x175A47, 0x175714,
            0x174843, 0x105CE6, 0x1FCA02,
        ],
        [
            0x1FD87F, 0x104641, 0x17515D, 0x17505D, 0x17405D, 0x105641, 0x1FD57F, 0x001400, 0x0AF3ED, 0x081E11, 0x0FC8CA, 0x0934E7, 0x115775, 0x001ED7, 0x1FD665, 0x105B68, 0x1740ED, 0x1758EB,
            0x1742E9, 0x105319, 0x1FC0A8,
        ],
    ]

    static let seventh: [UInt64] = [
        0x1FDF_7C59_597F, 0x104D_A814_0A41, 0x1753_9FCC_DA5D, 0x174D_3E23_BB5D, 0x1758_03F3_475D,
        0x1046_8910_A041, 0x1FD5_5555_557F, 0x0018_511B_F800, 0x00C1_79F0_4C55, 0x14AD_66B8_5746,
        0x1B50_9244_86C8, 0x038A_4911_7115, 0x0644_E45A_7011, 0x10A0_6F01_7125, 0x1D7F_47C8_84F6,
        0x1D06_0A70_E747, 0x0CDA_A169_CA09, 0x0114_1A74_D13D, 0x124B_4AFA_923D, 0x0493_929E_D9BF,
        0x1BF3_71F3_2BF0, 0x0D1D_E515_7F16, 0x0557_995A_5D5C, 0x0119_E110_511C, 0x13FB_F1FB_55FB,
        0x1AA4_F3D8_B80F, 0x12F9_909E_4CB8, 0x0BAE_E9CD_2F34, 0x1867_DC3C_C518, 0x033C_962F_D18F,
        0x0968_257F_916F, 0x101B_96DE_FA46, 0x0F52_67BD_499A, 0x0D3D_AD50_8796, 0x015F_C7D4_C50C,
        0x0F29_7742_B2E4, 0x1371_F7FA_B7F2, 0x0015_831B_231D, 0x1FCF_CD55_A55E, 0x1051_AD1E_2F1C,
        0x1740_D9FE_41F0, 0x174A_DD03_8AB4, 0x1745_DF17_EBF9, 0x104E_3E41_D30C, 0x1FC4_25E5_ADF2,
    ]

    static func lines(_ symbol: ISO.`18004`.Symbol) -> [UInt64] {
        symbol.modules.map { row in row.reduce(0) { $0 << 1 | ($1 ? 1 : 0) } }
    }

    @Test(arguments: ISO.`18004`.Mask.all)
    func `HELLO WORLD at 1-Q is the symbol two other encoders draw, under every mask`(_ mask: ISO.`18004`.Mask) throws {
        let symbol = try #require(ISO.`18004`.Symbol(Array("HELLO WORLD".utf8), level: .quartile, mask: mask))
        #expect(Self.lines(symbol) == Self.masked[mask.reference])
    }

    @Test
    func `a full symbol 7-H, with version information, is the one two other encoders draw`() throws {
        let data = Array(String(repeating: "0123456789abcdef", count: 4).utf8)
        let symbol = try #require(ISO.`18004`.Symbol(data, level: .high, mask: ISO.`18004`.Mask(5)))
        #expect(symbol.version.number == 7)
        #expect(Self.lines(symbol) == Self.seventh)
    }
}

extension `ISO.18004.Symbol Tests`.Test.`Edge Case` {
    @Test(arguments: ISO.`18004`.Correction.Level.allCases)
    func `a symbol filled to its capacity ends in data, with no room for a terminator`(_ level: ISO.`18004`.Correction.Level) throws {
        for number in [1, 9, 10, 26, 27, 40] as [Cardinal] {
            let version = try #require(ISO.`18004`.Version(number))
            for (mode, character) in [(ISO.`18004`.Mode.numeric, "7"), (.alphanumeric, "Z"), (.byte, "a")] {
                let count = try #require(Int(exactly: version.capacity(mode, level)))
                let data = [UInt8](repeating: Array(character.utf8)[0], count: count)
                #expect(ISO.`18004`.Symbol.codewords(data, mode: mode, level: level, version: version).count == version.data(level))
                #expect(ISO.`18004`.Symbol(data, level: level, mode: mode, mask: .first)?.version == version)
                #expect(ISO.`18004`.Symbol(data + data.prefix(1), level: level, mode: mode, version: version) == nil)
            }
        }
    }

    @Test
    func `a remainder by no divisor is empty`() {
        #expect(ISO.`18004`.Symbol.divisor(0) == [])
        #expect(ISO.`18004`.Symbol.remainder([1, 2, 3], []) == [])
    }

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
