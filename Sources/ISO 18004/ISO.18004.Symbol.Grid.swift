extension ISO.`18004`.Symbol {
    struct Grid {
        let version: ISO.`18004`.Version
        private var modules: [Bool]

        init(_ version: ISO.`18004`.Version) {
            self.version = version
            modules = [Bool](repeating: false, count: version.size * version.size)
        }
    }
}

extension ISO.`18004`.Symbol.Grid {
    var dark: Int { modules.lazy.filter(\.self).count }

    var rows: [[Bool]] {
        (0..<version.size).map { row in (0..<version.size).map { column in isDark(row: row, column: column) } }
    }

    func isDark(row: Int, column: Int) -> Bool { modules[row * version.size + column] }

    mutating func set(row: Int, column: Int, _ dark: Bool) { modules[row * version.size + column] = dark }
}
