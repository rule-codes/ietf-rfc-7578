#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_2046
    import IETF_RFC_7578
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.7578.Form.Data.multipart(fields:files:boundary:) builds a part of each field`() {
            // CEILING: each field becomes a part with headers, a content disposition and its bytes; a random boundary is checked against a copy of each part.
            Self.record("IETF.RFC.`7578`.Form.Data.multipart(fields:files:boundary:)", expected: 17) {
                do { Benchmark.consume(try IETF.RFC.`7578`.Form.Data.multipart(fields: ["name": "value"])) } catch {}
            }
        }
    }
#endif
