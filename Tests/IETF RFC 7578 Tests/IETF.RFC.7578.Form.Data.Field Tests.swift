import IETF_RFC_2045
import Testing

@testable import IETF_RFC_7578

enum `IETF.RFC.7578.Form.Data.Field Tests` {}

extension `IETF.RFC.7578.Form.Data.Field Tests` {
    @Suite
    struct `IETF.RFC.7578 Form Data Field Tests` {

        @Suite
        struct Unit {
            @Test
            func `Creates a field with name and value`() throws {
                let field = try IETF.RFC.`7578`.Form.Data.Field(name: "username", value: "john_doe")
                #expect(field.name == "username")
                #expect(field.value == "john_doe")
            }

            @Test
            func `A field of a stated content type is written with it and read back`() throws {
                let json = try IETF.RFC.`2045`.ContentType(type: "application", subtype: "json")
                let field = try IETF.RFC.`7578`.Form.Data.Field(name: "vars", value: "{}", contentType: json)
                let multipart = try IETF.RFC.`7578`.Form.Data.multipart([field], boundary: "edge")

                let read = try IETF.RFC.`7578`.Form.Data.Decoded(multipart)

                #expect(read.fields == [field])
            }

            @Test
            func `Fields are equatable and hashable`() throws {
                let a = try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1")
                let b = try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1")
                #expect(a == b)
                #expect(Set([a, b]).count == 1)
            }
        }

        @Suite
        struct `Edge Case` {
            @Test
            func `Empty field name throws`() {
                #expect(throws: IETF.RFC.`7578`.Form.Data.Error.emptyFieldName) {
                    try IETF.RFC.`7578`.Form.Data.Field(name: "", value: "value")
                }
            }

            @Test
            func `Empty value is allowed`() throws {
                let field = try IETF.RFC.`7578`.Form.Data.Field(name: "empty", value: "")
                #expect(field.value.isEmpty)
            }
        }

        @Suite
        struct Integration {}
    }
}
