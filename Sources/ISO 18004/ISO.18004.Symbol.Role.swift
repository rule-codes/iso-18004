extension ISO.`18004`.Symbol {
    public enum Role: Sendable, Hashable, CaseIterable {
        case finder
        case separator
        case alignment
        case timing
        case format
        case version
        case dark
        case data
    }
}
