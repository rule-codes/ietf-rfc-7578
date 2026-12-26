#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_2046
    import IETF_RFC_7578
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.7578.Form.Data.multipart(fields:files:boundary:) builds a part of each field`() {
            // CEILING: each field becomes a part with headers, a content disposition and its bytes; a random boundary is checked against a copy of each part.
            Self.record("IETF.RFC.`7578`.Form.Data.multipart(fields:files:boundary:)", expected: 6) {
                do { Benchmark.consume(try IETF.RFC.`7578`.Form.Data.multipart(fields: ["name": "value"])) } catch {}
            }
        }

        @Test
        func `IETF.RFC.7578.Form.Data.multipart(_:files:boundary:) builds the parts of ordered fields`() {
            do {
                let fields = [try IETF.RFC.`7578`.Form.Data.Field(name: "name", value: "value")]
                Self.record("IETF.RFC.`7578`.Form.Data.multipart(_:files:boundary:)", expected: 3) {
                    do { Benchmark.consume(try IETF.RFC.`7578`.Form.Data.multipart(fields)) } catch {}
                }
            } catch {}
        }

        @Test
        func `IETF.RFC.7578.Form.Data.write(_:files:boundary:into:) prints a body into one buffer`() {
            guard let boundary = IETF.RFC.`2046`.Boundary(rawValue: "b") else { return }
            do {
                let fields = [try IETF.RFC.`7578`.Form.Data.Field(name: "name", value: "value")]
                Self.record("IETF.RFC.`7578`.Form.Data.write(_:files:boundary:into:)", expected: 1) {
                    var buffer: [Byte] = []
                    do { try IETF.RFC.`7578`.Form.Data.write(fields, boundary: boundary, into: &buffer) } catch {}
                    Benchmark.consume(buffer)
                }
            } catch {}
        }
    }
#endif
