import Byte
import IETF_RFC_2045
import IETF_RFC_2046
import IETF_RFC_2183
import IETF_RFC_9110
import Testing

@testable import IETF_RFC_7578

enum `IETF.RFC.7578.Form.Data.Decoded+MediaType Tests` {}

private func multipartMediaType(
    _ type: String,
    _ subtype: String,
    parameters: [String: String] = [:]
) -> IETF.RFC.`9110`.MediaType {
    do throws(IETF.RFC.`6838`.MediaType.Name.Error) {
        return IETF.RFC.`9110`.MediaType(
            type: try .init(type),
            subtype: try .init(subtype),
            parameters: try parameters.map { entry throws(IETF.RFC.`6838`.MediaType.Name.Error) in
                .init(name: try .init(entry.key), value: entry.value)
            }
        )
    } catch {
        fatalError("\(error)")
    }
}

extension `IETF.RFC.7578.Form.Data.Decoded+MediaType Tests` {
    @Suite
    struct `IETF.RFC.7578 Form Data Decoded from Media Type Tests` {

        static let mediaType = multipartMediaType(
            "multipart",
            "form-data",
            parameters: ["boundary": "XyZ"]
        )

        static func body(_ lines: [String]) -> [UInt8] {
            Array(lines.joined(separator: "\r\n").utf8)
        }

        static let textAndFile = body([
            "--XyZ",
            "Content-Disposition: form-data; name=\"title\"",
            "",
            "Hello, world",
            "--XyZ",
            "Content-Disposition: form-data; name=\"upload\"; filename=\"notes.txt\"",
            "Content-Type: text/plain",
            "",
            "line one",
            "line two",
            "--XyZ--",
            "",
        ])

        @Suite
        struct Unit {
            @Test
            func `Decodes a text field and a file`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)

                #expect(decoded.fields.count == 1)
                #expect(decoded["title"] == "Hello, world")

                let file = try #require(decoded.file(named: "upload"))
                #expect(file.filename?.rawValue == "notes.txt")
                #expect(file.contentType?.type.description == "text")
                #expect(file.contentType?.subtype.description == "plain")
                #expect(file.content == Array("line one\r\nline two".utf8))
            }

            @Test
            func `Keeps file bytes that are not text as they are`() throws {
                var bytes = Array("--XyZ\r\nContent-Disposition: form-data; name=\"f\"; filename=\"a.bin\"\r\n\r\n".utf8)
                let content: [UInt8] = [0x00, 0xFF, 0x0D, 0x0A, 0x2D, 0x2D, 0x80]
                bytes += content
                bytes += Array("\r\n--XyZ--\r\n".utf8)

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                #expect(decoded.file(named: "f")?.content == content)
            }

            @Test
            func `Ignores the preamble, the epilogue and transport padding`() throws {
                let bytes = body([
                    "This is the preamble.",
                    "--XyZ \t",
                    "Content-Disposition: form-data; name=\"a\"",
                    "",
                    "1",
                    "--XyZ--",
                    "This is the epilogue.",
                ])

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                #expect(decoded.fields.map(\.name) == ["a"])
                #expect(decoded["a"] == "1")
            }

            @Test
            func `A line that only starts with the boundary is content`() throws {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"a\"",
                    "",
                    "--XyZabc",
                    "--XyZ--",
                ])

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                #expect(decoded["a"] == "--XyZabc")
            }

            @Test
            func `A body with only a close delimiter is an empty form`() throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(
                    body(["--XyZ--", ""]),
                    mediaType: mediaType
                )

                #expect(decoded.fields.isEmpty)
                #expect(decoded.files.isEmpty)
            }

            @Test
            func `Reads the boundary from a parsed Content-Type`() throws {
                let mediaType = try IETF.RFC.`9110`.MediaType("Multipart/Form-Data; Boundary=\"XyZ\"")

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)

                #expect(decoded["title"] == "Hello, world")
            }

            @Test
            func `Decodes what multipart(fields:files:boundary:) builds`() throws {
                let file = try IETF.RFC.`7578`.Form.Data.File(
                    fieldName: "avatar",
                    filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
                    contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
                    content: [0xFF, 0xD8, 0xFF, 0xE0]
                )
                let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
                    fields: ["name": "Ada", "city": "Zürich"],
                    files: [file]
                )
                let mediaType = multipartMediaType(
                    "multipart",
                    "form-data",
                    parameters: ["boundary": multipart.boundary.rawValue]
                )

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded([Byte](multipart).map(\.bitPattern), mediaType: mediaType)

                #expect(decoded == (try IETF.RFC.`7578`.Form.Data.Decoded(multipart)))
                #expect(decoded["city"] == "Zürich")
                #expect(decoded.file(named: "avatar")?.content == [0xFF, 0xD8, 0xFF, 0xE0])
            }
        }

        @Suite
        struct `Edge Case` {
            @Test
            func `A non-ASCII file name arrives percent-encoded (RFC 7578 §4.2)`() throws {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"cv\"; filename=\"résumé 日本.pdf\"",
                    "Content-Type: application/pdf",
                    "",
                    "%PDF",
                    "--XyZ--",
                ])

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                let file = try #require(decoded.file(named: "cv"))
                #expect(file.filename?.rawValue == "r%C3%A9sum%C3%A9 %E6%97%A5%E6%9C%AC.pdf")
                #expect(file.content == Array("%PDF".utf8))
            }

            @Test
            func `A file name sent percent-encoded decodes the same as one sent in UTF-8`() throws {
                func filename(_ spelling: String) throws -> String? {
                    let bytes = body([
                        "--XyZ",
                        "Content-Disposition: form-data; name=\"cv\"; filename=\"\(spelling)\"",
                        "",
                        "x",
                        "--XyZ--",
                    ])
                    return try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)
                        .file(named: "cv")?.filename?.rawValue
                }

                #expect(try filename("résumé.pdf") == "r%C3%A9sum%C3%A9.pdf")
                #expect(try filename("r%C3%A9sum%C3%A9.pdf") == "r%C3%A9sum%C3%A9.pdf")
            }

            @Test
            func `A non-ASCII text value decodes as UTF-8`() throws {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"greeting\"",
                    "",
                    "Grüße 👋",
                    "--XyZ--",
                ])

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                #expect(decoded["greeting"] == "Grüße 👋")
            }

            @Test
            func `Accepts bare LF line breaks`() throws {
                let bytes = Array(
                    "--XyZ\nContent-Disposition: form-data; name=\"a\"\n\nvalue\n--XyZ--\n".utf8
                )

                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)

                #expect(decoded["a"] == "value")
            }

            @Test
            func `A media type without a boundary fails`() {
                let mediaType = multipartMediaType("multipart", "form-data")

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingBoundary) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)
                }
            }

            @Test
            func `An empty boundary fails as missing`() {
                let mediaType = multipartMediaType(
                    "multipart",
                    "form-data",
                    parameters: ["boundary": ""]
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingBoundary) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)
                }
            }

            @Test
            func `A boundary longer than 70 characters fails`() {
                let boundary = String(repeating: "a", count: 71)
                let mediaType = multipartMediaType(
                    "multipart",
                    "form-data",
                    parameters: ["boundary": boundary]
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidBoundary(boundary)) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)
                }
            }

            @Test
            func `A media type that is not multipart/form-data fails`() {
                let mixed = multipartMediaType(
                    "multipart",
                    "mixed",
                    parameters: ["boundary": "XyZ"]
                )

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.notFormData("multipart/mixed; boundary=XyZ")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mixed)
                }
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.notFormData("application/json")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: multipartMediaType("application", "json"))
                }
            }

            @Test(arguments: [
                "--XyZ\r\nContent-Disposition: form-data; name=\"title\"\r\n\r\nHello",
                "--XyZ\r\nContent-Disposition: form-data; name=\"title\"\r\n\r\nHello\r\n--XyZ",
                "--XyZ\r\nContent-Disposition: form-data; name=\"title\"\r\n\r\nHello\r\n--XyZ-",
                "--XyZ\r\nContent-Disposition: form-da",
                "--XyZ",
                "",
            ])
            func `A body that ends before its close delimiter fails`(_ text: String) {
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.truncated) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(Array(text.utf8), mediaType: mediaType)
                }
            }

            @Test
            func `Every cut of a valid body before its close delimiter fails as truncated`() {
                let end = textAndFile.count - Array("--\r\n".utf8).count
                for length in textAndFile.indices.prefix(end) {
                    #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.truncated) {
                        try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile.prefix(length), mediaType: mediaType)
                    }
                }
            }

            @Test
            func `A part without an empty line after its header fields fails`() {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"a\"",
                    "--XyZ--",
                ])

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidBodyPart("header fields are not followed by an empty line")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)
                }
            }

            @Test(arguments: [
                ("--XyZ\rContent-Disposition: form-data; name=\"a\"\r\r1\r\n--XyZ--", "1"),
                ("--XyZ\nContent-Disposition: form-data; name=\"a\"\r\n\n1\n--XyZ--", "1"),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n\r\n--XyZ--", ""),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r\r\n--XyZ--", "1\r"),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\n\n--XyZ--", "1\n"),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r--XyZ--\r\n--XyZ--", "1\r--XyZ--"),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nx--XyZ--\r\n--XyZ--", "x--XyZ--"),
                ("--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n--XyZ-\r\n--XyZ--", "--XyZ-"),
                ("--XyZabc\r\n--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r\n--XyZ--", "1"),
                ("\r\n--XyZ\t \r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r\n--XyZ--x\r\n--XyZ", "1"),
            ])
            func `A field's value ends at the line break before its delimiter`(
                _ text: String,
                _ value: String
            ) throws {
                let decoded = try IETF.RFC.`7578`.Form.Data.Decoded(Array(text.utf8), mediaType: mediaType)

                #expect(decoded.fields.map(\.value) == [value])
            }

            @Test
            func `Two delimiters with nothing between them hold a part without header fields`() {
                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidBodyPart("header fields are not followed by an empty line")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(body(["--XyZ", "--XyZ--"]), mediaType: mediaType)
                }
            }

            @Test
            func `A header line without a colon fails`() {
                let bytes = body(["--XyZ", "no colon", "", "x", "--XyZ--"])

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.invalidBodyPart("Invalid header line (missing ':'): 'no colon'")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)
                }
            }

            @Test(arguments: ["7bit", "8bit", "binary"])
            func `An identity Content-Transfer-Encoding leaves the content as it is`(_ encoding: String) throws {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"a\"",
                    "Content-Transfer-Encoding: \(encoding)",
                    "",
                    "aGk=",
                    "--XyZ--",
                ])

                #expect(try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)["a"] == "aGk=")
            }

            @Test
            func `A type other than multipart fails, also with the subtype form-data`() {
                let mediaType = multipartMediaType("text", "form-data", parameters: ["boundary": "XyZ"])

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.notFormData("text/form-data; boundary=XyZ")) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)
                }
            }

            @Test
            func `The boundary is found beside other parameters`() throws {
                let mediaType = try IETF.RFC.`9110`.MediaType("multipart/form-data; charset=utf-8; boundary=XyZ")

                #expect(try IETF.RFC.`7578`.Form.Data.Decoded(textAndFile, mediaType: mediaType)["title"] == "Hello, world")
            }

            @Test
            func `A part without Content-Disposition fails`() {
                let bytes = body([
                    "--XyZ",
                    "Content-Type: text/plain",
                    "",
                    "x",
                    "--XyZ--",
                ])

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.missingContentDisposition) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)
                }
            }

            @Test
            func `A base64 Content-Transfer-Encoding fails (RFC 7578 §4.7)`() {
                let bytes = body([
                    "--XyZ",
                    "Content-Disposition: form-data; name=\"a\"",
                    "Content-Transfer-Encoding: base64",
                    "",
                    "aGk=",
                    "--XyZ--",
                ])

                #expect(throws: IETF.RFC.`7578`.Form.Data.Decoded.Error.self) {
                    try IETF.RFC.`7578`.Form.Data.Decoded(bytes, mediaType: mediaType)
                }
            }
        }
    }
}
