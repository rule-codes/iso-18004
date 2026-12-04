extension ISO.`18004`.Version {
    var modules: Int {
        var result = (16 * number + 128) * number + 64
        if number >= 2 {
            let alignments = number / 7 + 2
            result -= (25 * alignments - 10) * alignments - 55
            if number >= 7 { result -= 36 }
        }
        return result
    }

    var codewords: Int { modules / 8 }

    func data(_ level: ISO.`18004`.Correction.Level) -> Int {
        codewords - level.correction[number - 1] * level.blocks[number - 1]
    }

    func characters(_ mode: ISO.`18004`.Mode, _ level: ISO.`18004`.Correction.Level) -> Int {
        mode.characters(data(level) * 8 - 4 - mode.count(self))
    }

    /// The most characters of `mode` a symbol of this version holds at `level`.
    public func capacity(_ mode: ISO.`18004`.Mode, _ level: ISO.`18004`.Correction.Level) -> Cardinal {
        Cardinal(UInt(characters(mode, level)))
    }

    @_disfavoredOverload
    @available(*, deprecated, message: "capacity(_:_:) returns a Cardinal; where an Int is needed, convert it with Int(exactly:)")
    public func capacity(_ mode: ISO.`18004`.Mode, _ level: ISO.`18004`.Correction.Level) -> Int {
        characters(mode, level)
    }
}
