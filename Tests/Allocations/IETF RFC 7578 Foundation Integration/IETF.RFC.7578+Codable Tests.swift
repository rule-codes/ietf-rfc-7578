#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import IETF_RFC_2183
    import IETF_RFC_7578
    import IETF_RFC_7578_Foundation_Integration
    import Testing

    extension Allocations {
        @Test
        func `A field is written to JSON and read back`() {
            do {
                let field = try IETF.RFC.`7578`.Form.Data.Field(name: "name", value: "value")
                let encoder = JSONEncoder()
                let decoder = JSONDecoder()
                let json = try encoder.encode(field)
                // CEILING: Foundation's encoder keeps a container and a box of each value.
                Self.record("IETF.RFC.`7578`.Form.Data.Field.encode(to:)", expected: 8) {
                    do { Benchmark.consume(try encoder.encode(field)) } catch {}
                }
                // CEILING: Foundation's decoder scans the text into a map and keeps a container of it.
                Self.record("IETF.RFC.`7578`.Form.Data.Field.init(from:)", expected: 11) {
                    do { Benchmark.consume(try decoder.decode(IETF.RFC.`7578`.Form.Data.Field.self, from: json)) } catch {}
                }
            } catch {}
        }

        @Test
        func `A file is written to JSON and read back`() {
            do {
                let file = try IETF.RFC.`7578`.Form.Data.File(
                    fieldName: "cv",
                    filename: try IETF.RFC.`2183`.Filename("a.txt"),
                    content: [0x68, 0x69]
                )
                let encoder = JSONEncoder()
                let decoder = JSONDecoder()
                let json = try encoder.encode(file)
                // CEILING: Foundation's encoder keeps a container and a box of each value and of each byte.
                Self.record("IETF.RFC.`7578`.Form.Data.File.encode(to:)", expected: 10) {
                    do { Benchmark.consume(try encoder.encode(file)) } catch {}
                }
                // CEILING: Foundation's decoder scans the text into a map and keeps a container of it and of the bytes.
                Self.record("IETF.RFC.`7578`.Form.Data.File.init(from:)", expected: 19) {
                    do { Benchmark.consume(try decoder.decode(IETF.RFC.`7578`.Form.Data.File.self, from: json)) } catch {}
                }
            } catch {}
        }
    }
#endif
