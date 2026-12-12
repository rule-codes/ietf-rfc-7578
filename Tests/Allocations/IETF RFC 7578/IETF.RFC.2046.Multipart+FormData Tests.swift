#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_2046
    import IETF_RFC_7578
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.2046.Multipart.formData(fields:files:boundary:) builds a part of each field`() {
            Self.record("IETF.RFC.`2046`.Multipart.formData(fields:files:boundary:)", expected: 1) {
                Benchmark.consume(try? IETF.RFC.`2046`.Multipart.formData(fields: ["name": "value"]))
            }
        }
    }
#endif
