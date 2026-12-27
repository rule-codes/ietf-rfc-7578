#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_7578
    import IETF_RFC_9110
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.7578.Form.Data.Decoded.init(_:mediaType:) reads a form of a field and a file`() {
            let body = Array(
                """
                --b7\r
                Content-Disposition: form-data; name="to"\r
                \r
                Ada\r
                --b7\r
                Content-Disposition: form-data; name="cv"; filename="résumé.txt"\r
                \r
                hi\r
                --b7--\r

                """.utf8
            )
            do {
                let mediaType = try IETF.RFC.`9110`.MediaType("multipart/form-data; boundary=b7")
                // CEILING: the body, its delimiter, the list of parts and each part's content are copied, and the header fields of each part are parsed into text, names and values.
                Self.record("IETF.RFC.`7578`.Form.Data.Decoded.init(_:mediaType:)", expected: 182) {
                    do { Benchmark.consume(try IETF.RFC.`7578`.Form.Data.Decoded(body, mediaType: mediaType)) } catch {}
                }
            } catch {}
        }
    }
#endif
