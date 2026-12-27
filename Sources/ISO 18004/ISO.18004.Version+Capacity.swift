extension ISO.`18004`.Version {
    var codewords: Int {
        let whole = (16 * number + 128) * number + 64
        if number < 2 { return whole / 8 }
        let alignments = number / 7 + 2
        let aligned = whole - ((25 * alignments - 10) * alignments - 55)
        if number < 7 { return aligned / 8 }
        return (aligned - 36) / 8
    }

    func entry(_ table: [UInt8]) -> Int { Int(table[Int(place)]) }

    func data(_ level: ISO.`18004`.Correction.Level) -> Int {
        codewords - entry(level.correction) * entry(level.blocks)
    }

    func characters(_ mode: ISO.`18004`.Mode, _ level: ISO.`18004`.Correction.Level) -> Int {
        mode.characters(data(level) * 8 - 4 - Int(mode.count(self)))
    }

    public func capacity(_ mode: ISO.`18004`.Mode, _ level: ISO.`18004`.Correction.Level) -> Cardinal {
        Cardinal(UInt(characters(mode, level)))
    }
}
