import Byte
import IETF_RFC_2045
import IETF_RFC_2046
import IETF_RFC_2183
import IETF_RFC_7578
import Testing

@Suite
struct `IETF.RFC.7578.Form.Data+Multipart Tests` {

    static func file(content: [UInt8]) throws -> IETF.RFC.`7578`.Form.Data.File {
        try IETF.RFC.`7578`.Form.Data.File(
            fieldName: "cv",
            filename: try IETF.RFC.`2183`.Filename("a.txt"),
            contentType: try IETF.RFC.`2045`.ContentType("text/plain"),
            content: content
        )
    }

    @Test
    func `A body of a field and a file is written in the form of RFC 7578`() throws {
        var written: [Byte] = []
        try IETF.RFC.`7578`.Form.Data.write(
            [try IETF.RFC.`7578`.Form.Data.Field(name: "to", value: "Ada")],
            files: [try Self.file(content: Array("hi".utf8))],
            boundary: try IETF.RFC.`2046`.Boundary("b7"),
            into: &written
        )

        #expect(
            String(decoding: written.map(\.bitPattern), as: UTF8.self) == """
                --b7\r
                Content-Disposition: form-data; name="to"\r
                Content-Type: text/plain; charset=UTF-8\r
                \r
                Ada\r
                --b7\r
                Content-Disposition: form-data; filename="a.txt"; name="cv"\r
                Content-Type: text/plain\r
                \r
                hi\r
                --b7--\r

                """
        )
    }

    @Test
    func `Writing adds to what the buffer holds, and files alone make a body`() throws {
        var written = [Byte](utf8: "before")
        try IETF.RFC.`7578`.Form.Data.write(
            [],
            files: [try Self.file(content: [])],
            boundary: try IETF.RFC.`2046`.Boundary("b7"),
            into: &written
        )

        #expect(String(decoding: written.map(\.bitPattern), as: UTF8.self).hasPrefix("before--b7\r\n"))
    }

    @Test
    func `Writing neither a field nor a file fails`() throws {
        let boundary = try IETF.RFC.`2046`.Boundary("b7")
        var written: [Byte] = []

        #expect(throws: IETF.RFC.`2046`.Multipart.Error.emptyParts) {
            try IETF.RFC.`7578`.Form.Data.write([], boundary: boundary, into: &written)
        }
    }

    @Test(arguments: ["--b7", "x--b7y", "---b7", "-\r\n--b7"])
    func `A boundary that a file contains is refused, and nothing is written`(_ content: String) throws {
        let files = [try Self.file(content: Array(content.utf8))]
        let boundary = try IETF.RFC.`2046`.Boundary("b7")
        var written: [Byte] = []
        let error = IETF.RFC.`2046`.Multipart.Error.invalidFormat("boundary 'b7' occurs in the content of a part")

        #expect(throws: error) {
            try IETF.RFC.`7578`.Form.Data.write([], files: files, boundary: boundary, into: &written)
        }
        #expect(throws: error) {
            try IETF.RFC.`7578`.Form.Data.multipart([], files: files, boundary: "b7")
        }
        #expect(written.isEmpty)
    }

    @Test(arguments: ["b7", "-b7", "--b", "--b-7", "--"])
    func `Content without the whole delimiter does not refuse the boundary`(_ content: String) throws {
        let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
            [],
            files: [try Self.file(content: Array(content.utf8))],
            boundary: "b7"
        )

        #expect(multipart.boundary.rawValue == "b7")
    }

    @Test
    func `Named fields become parts in the order of their names`() throws {
        let multipart = try IETF.RFC.`7578`.Form.Data.multipart(
            fields: ["c": "3", "a": "1", "e": "5", "b": "2", "d": "4"]
        )

        #expect(try IETF.RFC.`7578`.Form.Data.Decoded(multipart).fields.map(\.name) == ["a", "b", "c", "d", "e"])
    }

    @Test
    func `A named field without a name fails`() {
        #expect(
            throws: IETF.RFC.`2046`.Multipart.Error.invalidFormat("Form field name must not be empty (RFC 7578)")
        ) {
            try IETF.RFC.`7578`.Form.Data.multipart(fields: ["": "x"])
        }
    }

    @Test
    func `A boundary outside the rule of RFC 2046 fails`() {
        #expect(throws: IETF.RFC.`2046`.Multipart.Error.invalidFormat("Boundary cannot be empty")) {
            try IETF.RFC.`7578`.Form.Data.multipart(fields: ["a": "1"], boundary: "")
        }
    }

    @Test
    func `A field name that a header cannot hold fails, and nothing is written`() throws {
        let fields = [
            try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1"),
            try IETF.RFC.`7578`.Form.Data.Field(name: "a\r\nb", value: "2"),
        ]
        let boundary = try IETF.RFC.`2046`.Boundary("b7")
        var written: [Byte] = []

        #expect(throws: IETF.RFC.`2046`.Multipart.Error.self) {
            try IETF.RFC.`7578`.Form.Data.write(fields, boundary: boundary, into: &written)
        }
        #expect(throws: IETF.RFC.`2046`.Multipart.Error.self) {
            try IETF.RFC.`7578`.Form.Data.multipart(fields)
        }
        #expect(written.isEmpty)
    }

    @Test
    func `A file's field name that a header cannot hold fails, and nothing is written`() throws {
        let files = [
            try IETF.RFC.`7578`.Form.Data.File(
                fieldName: "a\r\nb",
                filename: try IETF.RFC.`2183`.Filename("a.txt"),
                content: []
            )
        ]
        let boundary = try IETF.RFC.`2046`.Boundary("b7")
        let fields = [try IETF.RFC.`7578`.Form.Data.Field(name: "a", value: "1")]
        var written: [Byte] = []

        #expect(throws: IETF.RFC.`2046`.Multipart.Error.self) {
            try IETF.RFC.`7578`.Form.Data.write(fields, files: files, boundary: boundary, into: &written)
        }
        #expect(written.isEmpty)
    }
}
