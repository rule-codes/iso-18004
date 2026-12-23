import ISO_18004
import Testing

@Suite struct `ISO.18004.Version+Role Tests` {
    static let functions = [
        202, 235, 243, 251, 259, 267, 390, 398, 406, 414, 422, 430, 438, 611, 619, 627, 635, 643, 651, 659,
        882, 890, 898, 906, 914, 922, 930, 1203, 1211, 1219, 1227, 1235, 1243, 1251, 1574, 1582, 1590, 1598, 1606, 1614,
    ]

    static let codewords = [
        26, 44, 70, 100, 134, 172, 196, 242, 292, 346, 404, 466, 532, 581, 655, 733, 815, 901, 991, 1085,
        1156, 1258, 1364, 1474, 1588, 1706, 1828, 1921, 2051, 2185, 2323, 2465, 2611, 2761, 2876, 3034, 3196, 3362, 3532, 3706,
    ]

    static let remainders = [
        0, 7, 7, 7, 7, 7, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3, 3, 3, 3,
        4, 4, 4, 4, 4, 4, 4, 3, 3, 3, 3, 3, 3, 3, 0, 0, 0, 0, 0, 0,
    ]

    static let alignments = [
        [], [6, 18], [6, 22], [6, 26], [6, 30], [6, 34],
        [6, 22, 38], [6, 24, 42], [6, 26, 46], [6, 28, 50], [6, 30, 54], [6, 32, 58], [6, 34, 62],
        [6, 26, 46, 66], [6, 26, 48, 70], [6, 26, 50, 74], [6, 30, 54, 78], [6, 30, 56, 82], [6, 30, 58, 86], [6, 34, 62, 90],
        [6, 28, 50, 72, 94], [6, 26, 50, 74, 98], [6, 30, 54, 78, 102], [6, 28, 54, 80, 106], [6, 32, 58, 84, 110],
        [6, 30, 58, 86, 114], [6, 34, 62, 90, 118],
        [6, 26, 50, 74, 98, 122], [6, 30, 54, 78, 102, 126], [6, 26, 52, 78, 104, 130], [6, 30, 56, 82, 108, 134],
        [6, 34, 60, 86, 112, 138], [6, 30, 58, 86, 114, 142], [6, 34, 62, 90, 118, 146],
        [6, 30, 54, 78, 102, 126, 150], [6, 24, 50, 76, 102, 128, 154], [6, 28, 54, 80, 106, 132, 158],
        [6, 32, 58, 84, 110, 136, 162], [6, 26, 54, 82, 110, 138, 166], [6, 30, 58, 86, 114, 142, 170],
    ]

    static func roles(_ version: ISO.`18004`.Version) -> [[ISO.`18004`.Symbol.Role?]] {
        (0..<UInt(version.size)).map { row in
            (0..<UInt(version.size)).map { version.role(row: Ordinal(row), column: Ordinal($0)) }
        }
    }

    @Test(arguments: ISO.`18004`.Version.all)
    func `each role has as many modules as the standard's tables give it`(_ version: ISO.`18004`.Version) {
        let roles = Self.roles(version).flatMap { $0 }
        func count(_ role: ISO.`18004`.Symbol.Role) -> Int { roles.count { $0 == role } }
        let index = version.number - 1
        let positions = Self.alignments[index].count
        #expect(count(.finder) == 3 * 49)
        #expect(count(.separator) == 3 * 15)
        #expect(count(.alignment) == (positions == 0 ? 0 : 25 * (positions * positions - 3)))
        #expect(count(.finder) + count(.separator) + count(.alignment) + count(.timing) == Self.functions[index])
        #expect(count(.format) == 30)
        #expect(count(.dark) == 1)
        #expect(count(.version) == (version.number < 7 ? 0 : 36))
        #expect(count(.data) == Self.codewords[index] * 8 + Self.remainders[index])
    }

    @Test(arguments: ISO.`18004`.Version.all)
    func `alignment patterns stand at the positions of the standard's table`(_ version: ISO.`18004`.Version) {
        let positions = Self.alignments[version.number - 1]
        let last = version.size - 7
        var expected: Set<[Int]> = []
        for row in positions {
            for column in positions where ![[6, 6], [6, last], [last, 6]].contains([row, column]) {
                for dy in (-2...2) {
                    for dx in (-2...2) { expected.insert([row + dy, column + dx]) }
                }
            }
        }
        var found: Set<[Int]> = []
        for (row, roles) in Self.roles(version).enumerated() {
            for (column, role) in roles.enumerated() where role == .alignment { found.insert([row, column]) }
        }
        #expect(found == expected)
    }

    @Test(arguments: ISO.`18004`.Version.all)
    func `other data and another mask change only data and format modules`(_ version: ISO.`18004`.Version) throws {
        let one = try #require(ISO.`18004`.Symbol([], level: .low, version: version, mask: ISO.`18004`.Mask(0)))
        let other = try #require(ISO.`18004`.Symbol([0xA5], level: .high, version: version, mask: ISO.`18004`.Mask(3)))
        var changed: Set<ISO.`18004`.Symbol.Role?> = []
        for (row, roles) in Self.roles(version).enumerated() {
            for (column, role) in roles.enumerated() where one.modules[row][column] != other.modules[row][column] {
                changed.insert(role)
            }
        }
        #expect(changed == [.data, .format])
    }

    @Test
    func `the dark module is dark and stands beside the lower left separator`() throws {
        for version in ISO.`18004`.Version.all {
            let symbol = try #require(ISO.`18004`.Symbol([], level: .low, version: version, mask: ISO.`18004`.Mask(0)))
            let row = 4 * version.number + 9
            #expect(version.role(row: Ordinal(UInt(row)), column: Ordinal(8)) == .dark)
            #expect(symbol.modules[row][8])
        }
    }

    @Test(arguments: ISO.`18004`.Version.all)
    func `the quiet zone is four modules wide in every version`(_ version: ISO.`18004`.Version) throws {
        let symbol = try #require(ISO.`18004`.Symbol([], level: .low, version: version, mask: ISO.`18004`.Mask(0)))
        #expect(ISO.`18004`.Symbol.quiet == 4)
        #expect(symbol.extent == version.size + 8)
    }

    @Test
    func `a place outside the symbol has no role`() throws {
        let version = try #require(ISO.`18004`.Version(1))
        for (row, column) in [(21, 0), (0, 21), (.max, 0)] as [(UInt, UInt)] {
            #expect(version.role(row: Ordinal(row), column: Ordinal(column)) == nil)
        }
        #expect(version.role(row: Ordinal(20), column: Ordinal(20)) == .data)
    }
}
