#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_18004
    import Testing

    extension Allocations {
        @Test
        func `Symbol encodes, draws and masks its modules`() {
            Self.record("ISO.`18004`.Symbol.init(_:level:mode:version:mask:)", expected: 47) {
                Benchmark.consume(ISO.`18004`.Symbol(Array("HELLO".utf8), level: .medium))
            }
        }
    }
#endif
