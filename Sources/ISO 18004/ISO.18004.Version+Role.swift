extension ISO.`18004`.Version {
    public func role(row: Ordinal, column: Ordinal) -> ISO.`18004`.Symbol.Role? {
        guard let row = Int(exactly: row), let column = Int(exactly: column), max(row, column) < size else { return nil }
        return role(row: row, column: column)
    }

    func role(row: Int, column: Int) -> ISO.`18004`.Symbol.Role {
        if let ring = finder(row: row, column: column) { return ring == 4 ? .separator : .finder }
        if alignment(row: row, column: column) != nil { return .alignment }
        if row == 6 || column == 6 { return .timing }
        if (row, column) == (size - 8, 8) { return .dark }
        let (near, far) = (min(row, column), max(row, column))
        if row == 8 || column == 8, far <= 8 || (near == 8 && far >= size - 8) { return .format }
        if number >= 7, near < 6, (size - 11..<size - 8).contains(far) { return .version }
        return .data
    }

    func finder(row: Int, column: Int) -> Int? {
        guard row < size - 8 || column < size - 8 else { return nil }
        let ring = max(abs(min(row, size - 1 - row) - 3), abs(min(column, size - 1 - column) - 3))
        return ring <= 4 ? ring : nil
    }

    func alignment(row: Int, column: Int) -> Int? {
        guard number > 1, let vertical = alignment(row), let horizontal = alignment(column) else { return nil }
        let last = size - 7
        switch (vertical.center, horizontal.center) {
        case (6, 6), (6, last), (last, 6): return nil

        default: return max(vertical.distance, horizontal.distance)
        }
    }

    private func alignment(_ position: Int) -> (center: Int, distance: Int)? {
        guard position > 8 else { return position >= 4 ? (6, abs(position - 6)) : nil }
        let count = number / 7 + 2
        let step = number == 32 ? 26 : (number * 4 + count * 2 + 1) / (count * 2 - 2) * 2
        let (index, rest) = (size - 5 - position).quotientAndRemainder(dividingBy: step)
        guard position <= size - 5, index < count - 1, rest <= 4 else { return nil }
        return (size - 7 - index * step, abs(rest - 2))
    }
}
