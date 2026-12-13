#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_2046
    import IETF_RFC_7578
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.2046.Multipart.formData(fields:files:boundary:) builds a part of each field`() {
            // CEILING: each field becomes a part with headers, a content disposition and its bytes; a random boundary is checked against a copy of each part.
            Self.record("IETF.RFC.`2046`.Multipart.formData(fields:files:boundary:)", expected: 17) {
                do { Benchmark.consume(try IETF.RFC.`2046`.Multipart.formData(fields: ["name": "value"])) } catch {}
            }
        }
    }
#endif
