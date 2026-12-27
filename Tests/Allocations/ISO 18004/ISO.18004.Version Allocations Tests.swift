#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_18004
    import Testing

    extension Allocations {
        @Test
        func `Version answers its size, capacity and order`() throws {
            let small = try #require(ISO.`18004`.Version(Cardinal.one))
            let large = try #require(ISO.`18004`.Version(Cardinal(40)))
            Self.record("ISO.`18004`.Version.size", expected: 0) {
                Benchmark.consume(large.size)
            }
            Self.record("ISO.`18004`.Version.number", expected: 0) {
                Benchmark.consume(large.number)
            }
            Self.record("ISO.`18004`.Version.capacity(_:_:)", expected: 0) {
                Benchmark.consume(large.capacity(.byte, .medium) as Cardinal)
            }
            Self.record("ISO.`18004`.Version.role(row:column:)", expected: 0) {
                Benchmark.consume(large.role(row: Ordinal(30), column: Ordinal(58)))
            }
            Self.record("ISO.`18004`.Version.<(_:_:)", expected: 0) {
                Benchmark.consume(small < large)
            }
        }

        @Test
        func `Symbol answers its size and extent`() throws {
            let symbol = try #require(ISO.`18004`.Symbol(Array("HELLO".utf8), level: .medium))
            Self.record("ISO.`18004`.Symbol.size", expected: 0) {
                Benchmark.consume(symbol.size)
            }
            Self.record("ISO.`18004`.Symbol.extent", expected: 0) {
                Benchmark.consume(symbol.extent)
            }
        }
    }
#endif
