import IETF_RFC_9923
import Testing

@testable import ISO_18004

enum `ISO.18004.Vectors Tests` {}

extension `ISO.18004.Vectors Tests` {
    @Suite struct Test {
        @Suite struct Integration {}
    }
}

extension `ISO.18004.Vectors Tests` {
    struct Case: Sendable {
        let line: Substring
        let level: ISO.`18004`.Correction.Level
        let data: [UInt8]
        let version: Int
        let reference: ISO.`18004`.Mask
        let digest: UInt64
        let chosen: ISO.`18004`.Mask?
    }

    static let alphabets: [Substring: [String]] = [
        "digits": "0123456789".map { String($0) },
        "characters": "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".map { String($0) },
        "emoji": ["#️⃣", "🧜‍♂️", "🏎", "🔍", "🔻"],
    ]

    static let levels: [Substring: ISO.`18004`.Correction.Level] = ["L": .low, "M": .medium, "Q": .quartile, "H": .high]

    static func mask(_ field: Substring) -> ISO.`18004`.Mask? {
        UInt(field).flatMap { ISO.`18004`.Mask(Ordinal($0)) }
    }

    static func parsed(_ line: Substring) -> Case? {
        let fields = line.split(separator: " ")
        guard fields.count >= 6,
            let level = levels[fields[0]],
            let alphabet = alphabets[fields[1]],
            let length = Int(fields[2]),
            let version = Int(fields[3]),
            let reference = mask(fields[4]),
            let digest = UInt64(fields[5], radix: 16)
        else { return nil }
        let text = (0..<length).map { alphabet[$0 % alphabet.count] }.joined()
        return Case(
            line: line,
            level: level,
            data: Array(text.utf8),
            version: version,
            reference: reference,
            digest: digest,
            chosen: fields.count == 7 ? mask(fields[6]) : nil
        )
    }

    static func digest(_ modules: [[Bool]]) -> UInt64 {
        var hasher = IETF.RFC.`9923`.`FNV-1a`<UInt64>()
        for row in modules {
            for dark in row { hasher.update(with: dark ? 1 : 0) }
        }
        return hasher.value
    }

    static func scored(_ symbol: ISO.`18004`.Symbol, _ data: [UInt8]) -> ISO.`18004`.Mask? {
        let version = symbol.version
        let codewords = ISO.`18004`.Symbol.interleaved(
            ISO.`18004`.Symbol.codewords(data, mode: symbol.mode, level: symbol.level, version: version),
            level: symbol.level,
            version: version
        )
        let drawn = ISO.`18004`.Symbol.drawn(codewords, version: version)
        var unwritten: [(row: Int, column: Int)] = []
        for row in (0..<version.size) {
            for column in (0..<version.size) {
                switch version.role(row: Ordinal(UInt(row)), column: Ordinal(UInt(column))) {
                case .format, .version, .dark: unwritten.append((row, column))
                default: break
                }
            }
        }
        let total = version.size * version.size
        var lowest = Int.max
        var result: ISO.`18004`.Mask?
        for mask in ISO.`18004`.Mask.all {
            var grid = ISO.`18004`.Symbol.masked(drawn.dark, reserved: drawn.reserved, level: symbol.level, mask: mask)
            for place in unwritten { grid.set(row: place.row, column: place.column, false) }
            let deviation = abs(grid.dark * 20 - total * 10)
            let penalty =
                ISO.`18004`.Symbol.penalty(grid) - ((deviation + total - 1) / total - 1) * 10 + deviation / total * 10
            if penalty < lowest {
                lowest = penalty
                result = mask
            }
        }
        return result
    }
}

extension `ISO.18004.Vectors Tests`.Test.Integration {
    static let parts = 16

    @Test(arguments: 0..<parts)
    func `each public vector gives the reference's symbol, or differs only by the mask`(_ part: Int) throws {
        let lines = `ISO.18004.Vectors`.cases.split(separator: "\n")
        #expect(lines.count == 9281)
        for index in stride(from: part, to: lines.count, by: Self.parts) {
            let vector = try #require(`ISO.18004.Vectors Tests`.parsed(lines[index]))
            let symbol = try #require(ISO.`18004`.Symbol(vector.data, level: vector.level))
            #expect(symbol.version.number == vector.version, "\(vector.line)")
            #expect(symbol.mask == vector.chosen ?? vector.reference, "\(vector.line)")
            guard let chosen = vector.chosen else {
                #expect(`ISO.18004.Vectors Tests`.digest(symbol.modules) == vector.digest, "\(vector.line)")
                continue
            }
            #expect(chosen != vector.reference, "\(vector.line)")
            let other = try #require(ISO.`18004`.Symbol(vector.data, level: vector.level, mask: vector.reference))
            #expect(`ISO.18004.Vectors Tests`.digest(other.modules) == vector.digest, "\(vector.line)")
            #expect(`ISO.18004.Vectors Tests`.scored(symbol, vector.data) == vector.reference, "\(vector.line)")
        }
    }
}
