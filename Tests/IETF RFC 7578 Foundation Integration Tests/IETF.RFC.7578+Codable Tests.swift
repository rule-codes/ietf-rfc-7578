import Foundation
import IETF_RFC_2045
import IETF_RFC_2183
import IETF_RFC_7578
import IETF_RFC_7578_Foundation_Integration
import Testing

@Suite
struct `IETF.RFC.7578+Codable Tests` {

    @Test
    func `a field codes as its name and value`() throws {
        let field = try IETF.RFC.`7578`.Form.Data.Field(name: "username", value: "john_doe")

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let encoded = try encoder.encode(field)

        #expect(
            String(decoding: encoded, as: UTF8.self)
                == #"{"name":"username","value":"john_doe"}"#
        )
        #expect(try JSONDecoder().decode(IETF.RFC.`7578`.Form.Data.Field.self, from: encoded) == field)
    }

    @Test
    func `a decoded form round-trips through JSON with its files`() throws {
        let decoded = IETF.RFC.`7578`.Form.Data.Decoded(
            fields: [try IETF.RFC.`7578`.Form.Data.Field(name: "username", value: "john_doe")],
            files: [
                try IETF.RFC.`7578`.Form.Data.File(
                    fieldName: "avatar",
                    filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
                    contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
                    content: [0xFF, 0xD8, 0xFF, 0xE0]
                )
            ]
        )

        let encoded = try JSONEncoder().encode(decoded)

        #expect(
            try JSONDecoder().decode(IETF.RFC.`7578`.Form.Data.Decoded.self, from: encoded) == decoded
        )
    }

    @Test
    func `a field with an empty name fails to decode`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(
                IETF.RFC.`7578`.Form.Data.Field.self,
                from: Data(#"{"name":"","value":"x"}"#.utf8)
            )
        }
    }

    @Test
    func `a file with an invalid filename fails to decode`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(
                IETF.RFC.`7578`.Form.Data.File.self,
                from: Data(#"{"fieldName":"avatar","filename":"../x","content":[]}"#.utf8)
            )
        }
    }

    @Test
    func `a file codes as its names, its type and its bytes`() throws {
        let file = try IETF.RFC.`7578`.Form.Data.File(
            fieldName: "avatar",
            filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
            content: [0xFF, 0xD8]
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys

        #expect(
            String(decoding: try encoder.encode(file), as: UTF8.self)
                == #"{"content":[255,216],"fieldName":"avatar","filename":"photo.jpg"}"#
        )
    }

    @Test
    func `a field with a content type round-trips through JSON`() throws {
        let field = try IETF.RFC.`7578`.Form.Data.Field(
            name: "vars",
            value: "{}",
            contentType: try IETF.RFC.`2045`.ContentType("application/json")
        )

        let encoded = try JSONEncoder().encode(field)

        #expect(try JSONDecoder().decode(IETF.RFC.`7578`.Form.Data.Field.self, from: encoded) == field)
    }

    @Test
    func `a file with an empty field name fails to decode at that name`() {
        let error = #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(
                IETF.RFC.`7578`.Form.Data.File.self,
                from: Data(#"{"fieldName":"","filename":"x","content":[]}"#.utf8)
            )
        }
        guard case .dataCorrupted(let context) = error else {
            Issue.record("\(String(describing: error))")
            return
        }
        #expect(context.codingPath.map(\.stringValue) == ["fieldName"])
    }
}
