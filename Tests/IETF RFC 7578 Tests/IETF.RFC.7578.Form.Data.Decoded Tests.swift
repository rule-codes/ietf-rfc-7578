import Byte
import IETF_RFC_2045
import IETF_RFC_2046
import IETF_RFC_2183
import Testing

@testable import IETF_RFC_7578

enum `IETF.RFC.7578.Form.Data.Decoded Tests` {}

extension `IETF.RFC.7578.Form.Data.Decoded Tests` {
    @Suite
    struct `IETF.RFC.7578 Form Data Decoded Tests` {

        static func fieldPart(
            name: String,
            content: [UInt8],
            contentType: IETF.RFC.`2045`.ContentType? = nil
        ) throws -> IETF.RFC.`2046`.BodyPart {
            var headers = IETF.RFC.`2046`.BodyPart.Headers()
            headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(name: try IETF.RFC.`2183`.ParameterValue(name))
            headers.contentType = contentType
            return IETF.RFC.`2046`.BodyPart(
                headers: headers,
                content: IETF.RFC.`2046`.BodyPart.Content(content.map(Byte.init(bitPattern:)))
            )
        }

        static func fieldPart(
            name: String,
            value: String,
            contentType: IETF.RFC.`2045`.ContentType? = nil
        ) throws -> IETF.RFC.`2046`.BodyPart {
            try fieldPart(name: name, content: Array(value.utf8), contentType: contentType)
        }

        static func filePart(
            name: String,
            filename: String,
            contentType: IETF.RFC.`2045`.ContentType? = nil,
            content: [UInt8]
        ) throws -> IETF.RFC.`2046`.BodyPart {
            var headers = IETF.RFC.`2046`.BodyPart.Headers()
            headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(
                name: try IETF.RFC.`2183`.ParameterValue(name),
                filename: try IETF.RFC.`2183`.Filename(filename)
            )
            headers.contentType = contentType
            return IETF.RFC.`2046`.BodyPart(
                headers: headers,
                content: IETF.RFC.`2046`.BodyPart.Content(content.map(Byte.init(bitPattern:)))
            )
        }

        @Suite
        struct Unit {
            @Test
            func `Projects text parts to named fields`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "username", value: "john_doe"),
                    try fieldPart(name: "email", value: "john@example.com"),
                ])

                #expect(decoded.fields.count == 2)
                #expect(decoded.files.isEmpty)
                #expect(decoded["username"] == "john_doe")
                #expect(decoded["email"] == "john@example.com")
            }

            @Test
            func `Projects parts with filename to files`() throws {
                let bytes: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try filePart(
                        name: "avatar",
                        filename: "photo.jpg",
                        contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
                        content: bytes
                    )
                ])

                #expect(decoded.fields.isEmpty)
                let file = try #require(decoded.file(named: "avatar"))
                #expect(file.fieldName == "avatar")
                #expect(file.filename?.rawValue == "photo.jpg")
                #expect(file.contentType?.type.description == "image")
                #expect(file.contentType?.subtype.description == "jpeg")
                #expect(file.content == bytes)
            }

            @Test
            func `Preserves duplicate field names in part order`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "tag", value: "swift"),
                    try fieldPart(name: "tag", value: "rfc7578"),
                ])

                #expect(decoded.fields(named: "tag").map(\.value) == ["swift", "rfc7578"])
                #expect(decoded["tag"] == "swift")
            }

            @Test
            func `Projects multiple files sharing a field name`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try filePart(name: "attachments", filename: "a.txt", content: [0x61]),
                    try filePart(name: "attachments", filename: "b.txt", content: [0x62]),
                ])

                let files = decoded.files(named: "attachments")
                #expect(files.count == 2)
                #expect(files.map(\.filename?.rawValue) == ["a.txt", "b.txt"])
            }

            @Test
            func `Decodes text per explicit ISO-8859-1 charset parameter`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(
                        name: "city",
                        content: [0x4C, 0x69, 0xE8, 0x67, 0x65],
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=ISO-8859-1")
                    )
                ])

                #expect(decoded["city"] == "Liège")
            }

            @Test
            func `Decodes text per explicit UTF-16BE charset parameter`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(
                        name: "greeting",
                        content: [0x00, 0x48, 0x00, 0x69],
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=UTF-16BE")
                    )
                ])

                #expect(decoded["greeting"] == "Hi")
            }

            @Test
            func `Applies the _charset_ field as default charset per section 5-1-1`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "_charset_", value: "ISO-8859-1"),
                    try fieldPart(name: "city", content: [0xE9]),
                ])

                #expect(decoded["city"] == "é")
                #expect(decoded["_charset_"] == "ISO-8859-1")
            }

            @Test
            func `Explicit charset parameter overrides the _charset_ default`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "_charset_", value: "UTF-16BE"),
                    try fieldPart(
                        name: "name",
                        value: "plain",
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=UTF-8")
                    ),
                ])

                #expect(decoded["name"] == "plain")
            }

            @Test
            func `Defaults to UTF-8 when no charset is declared`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "emoji", value: "héllo ✓")
                ])

                #expect(decoded["emoji"] == "héllo ✓")
            }

            @Test
            func `Multipart decode entry projects fields and files`() throws {
                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
                    fields: ["username": "john_doe"]
                )

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(multipart)
                #expect(decoded["username"] == "john_doe")
            }

            @Test
            func `Ordered fields keep their order and their repeated names`() throws {
                let fields = [
                    try IETF.RFC.`7578`.Form.Data.Field(name: "to", value: "b@example.com"),
                    try IETF.RFC.`7578`.Form.Data.Field(name: "to", value: "a@example.com"),
                    try IETF.RFC.`7578`.Form.Data.Field(name: "subject", value: "Hi"),
                ]
                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(fields, boundary: "b7")

                #expect(try IETF.RFC.`7578`.Form.Data.Decoded(multipart).fields == fields)
            }

            @Test
            func `Writing straight into a buffer prints the same bytes as the built multipart`() throws {
                let fields = [try IETF.RFC.`7578`.Form.Data.Field(name: "to", value: "b--b6")]
                let files = [
                    try IETF.RFC.`7578`.Form.Data.File(
                        fieldName: "file",
                        filename: try IETF.RFC.`2183`.Filename("a.txt"),
                        contentType: .textPlainUTF8,
                        content: [0x2D, 0x2D, 0x62]
                    )
                ]
                let built = try IETF.RFC.`7578`.Form.Data.multipart(fields, files: files, boundary: "b7")
                var written: [Byte] = []
                try IETF.RFC.`7578`.Form.Data.write(fields, files: files, boundary: built.boundary, into: &written)

                #expect(written == [Byte](built))
            }

            @Test
            func `Writing refuses a boundary that a part contains and writes nothing`() throws {
                let fields = [try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "x\r\n--b7\r\n")]
                let boundary = try IETF.RFC.`2046`.Boundary("b7")
                var written: [Byte] = []

                #expect(throws: IETF.RFC.`2046`.Multipart.Error.self) {
                    try IETF.RFC.`7578`.Form.Data.write(fields, boundary: boundary, into: &written)
                }
                #expect(written.isEmpty)
            }
        }

        @Suite
        struct `Edge Case` {
            @Test
            func `Part without Content-Disposition throws`() throws {
                let part = IETF.RFC.`2046`.BodyPart(
                    headers: IETF.RFC.`2046`.BodyPart.Headers(),
                    content: IETF.RFC.`2046`.BodyPart.Content("orphan")
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingContentDisposition) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Part with non-form-data disposition throws`() throws {
                var headers = IETF.RFC.`2046`.BodyPart.Headers()
                headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.attachment(
                    filename: try IETF.RFC.`2183`.Filename("a.txt")
                )
                let part = IETF.RFC.`2046`.BodyPart(
                    headers: headers,
                    content: IETF.RFC.`2046`.BodyPart.Content("a")
                )

                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidDispositionType("attachment")
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Part without a name parameter throws`() throws {
                var headers = IETF.RFC.`2046`.BodyPart.Headers()
                headers.contentDisposition = try IETF.RFC.`2183`.ContentDisposition("form-data")
                let part = IETF.RFC.`2046`.BodyPart(
                    headers: headers,
                    content: IETF.RFC.`2046`.BodyPart.Content("nameless")
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingFieldName) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Invalid UTF-8 content throws invalidTextContent`() throws {
                let part = try fieldPart(name: "broken", content: [0xC3, 0x28])

                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidTextContent(
                        fieldName: "broken"
                    )
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Non-ASCII bytes under US-ASCII charset throw invalidTextContent`() throws {
                let part = try fieldPart(
                    name: "ascii",
                    content: [0xE9],
                    contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=US-ASCII")
                )

                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidTextContent(
                        fieldName: "ascii"
                    )
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Unsupported charset throws unsupportedCharset`() throws {
                let part = try fieldPart(
                    name: "legacy",
                    content: [0x61],
                    contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=KOI8-R")
                )

                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.unsupportedCharset("KOI8-R")
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Unsupported _charset_ default throws when applied`() throws {
                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.unsupportedCharset("EBCDIC")
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([
                        try fieldPart(name: "_charset_", value: "EBCDIC"),
                        try fieldPart(name: "field", content: [0x61]),
                    ])
                }
            }

            @Test
            func `UTF-16 honors a little-endian BOM`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(
                        name: "bom",
                        content: [0xFF, 0xFE, 0x48, 0x00, 0x69, 0x00],
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=UTF-16")
                    )
                ])

                #expect(decoded["bom"] == "Hi")
            }

            @Test
            func `UTF-16 without BOM defaults to big-endian`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(
                        name: "nobom",
                        content: [0x00, 0x48, 0x00, 0x69],
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=UTF-16")
                    )
                ])

                #expect(decoded["nobom"] == "Hi")
            }

            @Test(
                arguments: [
                    ("UTF-16", [0xFE, 0xFF, 0x20, 0xAC], "€"),
                    ("UTF-16", [0xFF, 0xFE], ""),
                    ("UTF-16", [], ""),
                    ("UTF-16", [0xFF, 0x48], "\u{FF48}"),
                    ("UTF-16", [0xFE, 0x48], "\u{FE48}"),
                    ("UTF-16", [0x01, 0xFE], "\u{01FE}"),
                    ("UTF-16", [0x01, 0xFF], "\u{01FF}"),
                    ("UTF-16BE", [0xD8, 0x3D, 0xDC, 0x4B], "👋"),
                    ("UTF-16LE", [0xAC, 0x20, 0x48, 0x00], "€H"),
                    ("US-ASCII", [0x00, 0x7F], "\u{00}\u{7F}"),
                    ("ASCII", [0x48, 0x69], "Hi"),
                    ("latin1", [0x7F, 0x80, 0xFF], "\u{7F}\u{80}\u{FF}"),
                    ("utf-8", [0xE2, 0x82, 0xAC], "€"),
                ] as [(String, [UInt8], String)]
            )
            func `Each supported charset decodes to its text`(
                _ charset: String,
                _ content: [UInt8],
                _ text: String
            ) throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(
                        name: "a",
                        content: content,
                        contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=\(charset)")
                    )
                ])

                #expect(decoded["a"] == text)
            }

            @Test(
                arguments: [
                    ("UTF-16", [0xFF, 0xFE, 0x48]),
                    ("UTF-16", [0x48]),
                    ("UTF-16", [0xFF]),
                    ("UTF-16BE", [0xD8, 0x3D]),
                    ("UTF-16LE", [0x3D, 0xD8]),
                    ("US-ASCII", [0x80]),
                    ("ASCII", [0xC3, 0xA9]),
                    ("UTF-8", [0xE2, 0x82]),
                ] as [(String, [UInt8])]
            )
            func `Content outside its supported charset throws invalidTextContent`(
                _ charset: String,
                _ content: [UInt8]
            ) throws {
                let part = try fieldPart(
                    name: "a",
                    content: content,
                    contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=\(charset)")
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidTextContent(fieldName: "a")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `A field or a file with an empty name throws missingFieldName`() throws {
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingFieldName) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([try fieldPart(name: "", value: "x")])
                }
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingFieldName) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([try filePart(name: "", filename: "a.txt", content: [])])
                }
            }

            @Test
            func `A _charset_ field that is not UTF-8 or names no charset throws`() throws {
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidTextContent(fieldName: "_charset_")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([try fieldPart(name: "_charset_", content: [0xFF])])
                }
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.unsupportedCharset("a b")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([try fieldPart(name: "_charset_", value: "a b")])
                }
            }

            @Test
            func `A file named _charset_ sets no default charset`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try filePart(name: "_charset_", filename: "a.txt", content: Array("ISO-8859-1".utf8)),
                    try fieldPart(name: "a", value: "é"),
                ])

                #expect(decoded["a"] == "é")
            }

            @Test
            func `A field keeps a content type that is not text-plain`() throws {
                let html = try IETF.RFC.`2045`.ContentType("text/html")
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "a", value: "1", contentType: html),
                    try fieldPart(name: "b", value: "2", contentType: .textPlainUTF8),
                ])

                #expect(decoded.fields.map(\.contentType) == [html, nil])
            }

            @Test
            func `Odd-length UTF-16 content throws invalidTextContent`() throws {
                let part = try fieldPart(
                    name: "odd",
                    content: [0x00, 0x48, 0x00],
                    contentType: try IETF.RFC.`2045`.ContentType("text/plain; charset=UTF-16BE")
                )

                #expect(
                    throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidTextContent(fieldName: "odd")
                ) {
                    try IETF.RFC.`7578`.Form.Data.Decoded([part])
                }
            }

            @Test
            func `Empty part list decodes to empty projection`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([])
                #expect(decoded.fields.isEmpty)
                #expect(decoded.files.isEmpty)
            }

            @Test
            func `Empty field content decodes to empty string`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "empty", content: [])
                ])
                #expect(decoded["empty"]?.isEmpty == true)
            }

            @Test
            func `Missing field or file lookups return nil`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([
                    try fieldPart(name: "present", value: "yes")
                ])
                #expect(decoded["absent"] == nil)
                #expect(decoded.file(named: "absent") == nil)
                #expect(decoded.fields(named: "absent").isEmpty)
                #expect(decoded.files(named: "absent").isEmpty)
            }

            @Test
            func `Default boundary does not occur in the content`() throws {
                let content = "--------FormData1text and ----Part_ prefix"
                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(fields: ["a": content])
                let delimiter = "--\(multipart.boundary.rawValue)"
                #expect(!content.contains(delimiter))
                #expect(try IETF.RFC.`7578`.Form.Data.Decoded(multipart)["a"] == content)
            }

            @Test
            func `Default boundary is not predictable`() throws {
                let first = try IETF.RFC.`7578`.Form.Data.multipart(fields: ["a": "1"])
                let second = try IETF.RFC.`7578`.Form.Data.multipart(fields: ["a": "1"])
                #expect(first.boundary.rawValue != second.boundary.rawValue)
            }

            @Test
            func `Explicit boundary occurring in the content is rejected`() {
                #expect(throws: IETF.RFC.`2046`.Multipart.Error.self) {
                    try IETF.RFC.`7578`.Form.Data.multipart(
                        fields: ["a": "before\r\n--fixed\r\nafter"],
                        boundary: "fixed"
                    )
                }
            }
        }

        @Suite
        struct Integration {
            @Test
            func `Encode-decode round-trip preserves fields and files`() throws {
                let imageBytes: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]
                let file = try IETF.RFC.`7578`.Form.Data.File(
                    fieldName: "avatar",
                    filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
                    contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
                    content: imageBytes
                )

                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
                    fields: [
                        "username": "john_doe",
                        "email": "john@example.com",
                    ],
                    files: [file]
                )

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(multipart)

                #expect(decoded["username"] == "john_doe")
                #expect(decoded["email"] == "john@example.com")
                #expect(decoded.file(named: "avatar") == file)
            }

            @Test
            func `Decoded projection replaces JSON-round-trip extraction (B2-09)`() throws {

                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
                    fields: ["a": "1", "b": "two", "c": "✓"]
                )

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(multipart)
                let mapping = Dictionary(
                    decoded.fields.map { ($0.name, $0.value) },
                    uniquingKeysWith: { first, _ in first }
                )
                #expect(mapping == ["a": "1", "b": "two", "c": "✓"])
            }
        }
    }
}
