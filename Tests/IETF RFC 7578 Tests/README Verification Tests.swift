import IETF_RFC_2045
import IETF_RFC_2046
import IETF_RFC_2183
import Testing

@testable import IETF_RFC_7578

enum `README Verification Tests` {}

extension `README Verification Tests` {
    @Suite
    struct `README Verification` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `README Verification Tests`.`README Verification`.Unit {
    @Test
    func `Example from source: Creating Form Data with Fields`() throws {

        let formData = try IETF.RFC.`7578`.Form.Data.multipart(
            fields: [
                "username": "john_doe",
                "email": "john@example.com",
            ]
        )

        #expect(formData.subtype == .formData)
        #expect(formData.parts.count == 2)
    }

    @Test
    func `Example from source: Creating Form Data with File Upload`() throws {

        let imageData: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]

        let file = try IETF.RFC.`7578`.Form.Data.File(
            fieldName: "avatar",
            filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
            contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
            content: imageData
        )

        let formData = try IETF.RFC.`7578`.Form.Data.multipart(
            fields: ["username": "john_doe"],
            files: [file]
        )

        #expect(formData.parts.count == 2)
        #expect(formData.subtype == .formData)
    }

    @Test
    func `Validation: Empty Field Name Throws Error`() throws {
        let imageData: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]

        #expect(throws: IETF.RFC.`7578`.Form.Data.Error.emptyFieldName) {
            try IETF.RFC.`7578`.Form.Data.File(
                fieldName: "",
                filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
                contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
                content: imageData
            )
        }
    }

    @Test
    func `Validation: Invalid Filename Throws Error`() throws {

        #expect(throws: IETF.RFC.`2183`.Filename.Error.self) {
            _ = try IETF.RFC.`2183`.Filename("../etc/passwd")
        }
    }

    @Test
    func `Content-Disposition Escaping: Special Characters in Names`() throws {

        let formData = try IETF.RFC.`7578`.Form.Data.multipart(
            fields: ["field\"name": "value"]
        )

        let firstPart = formData.parts.first!
        let disposition = firstPart.headers.contentDisposition!

        #expect(disposition.name?.value == "field\"name")
    }

    @Test
    func `Multiple Files Upload`() throws {
        let imageData: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]
        let textData: [UInt8] = Array("test content".utf8)

        let imageFile = try IETF.RFC.`7578`.Form.Data.File(
            fieldName: "avatar",
            filename: try IETF.RFC.`2183`.Filename("photo.jpg"),
            contentType: try IETF.RFC.`2045`.ContentType("image/jpeg"),
            content: imageData
        )

        let textFile = try IETF.RFC.`7578`.Form.Data.File(
            fieldName: "document",
            filename: try IETF.RFC.`2183`.Filename("readme.txt"),
            contentType: try IETF.RFC.`2045`.ContentType("text/plain"),
            content: textData
        )

        let formData = try IETF.RFC.`7578`.Form.Data.multipart(
            fields: ["description": "My files"],
            files: [imageFile, textFile]
        )

        #expect(formData.parts.count == 3)
    }
}
