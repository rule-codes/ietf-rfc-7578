import Byte
import IETF_RFC_2045
public import IETF_RFC_2046
import IETF_RFC_2183
import Standard_Library_Extensions

extension IETF.RFC.`7578`.Form.Data {

    public static func multipart(
        fields: [String: String],
        files: [IETF.RFC.`7578`.Form.Data.File] = [],
        boundary: String? = nil
    ) throws(IETF.RFC.`2046`.Multipart.Error)
        -> IETF.RFC.`2046`.Multipart
    {
        var ordered: [IETF.RFC.`7578`.Form.Data.Field] = []
        ordered.reserveCapacity(fields.count)
        for (name, value) in fields.sorted(by: { $0.key < $1.key }) {
            do throws(IETF.RFC.`7578`.Form.Data.Error) {
                ordered.append(try IETF.RFC.`7578`.Form.Data.Field(name: name, value: value))
            } catch {
                throw .invalidFormat("\(error)")
            }
        }
        return try multipart(ordered, files: files, boundary: boundary)
    }

    public static func multipart(
        _ fields: [IETF.RFC.`7578`.Form.Data.Field],
        files: [IETF.RFC.`7578`.Form.Data.File] = [],
        boundary: String? = nil
    ) throws(IETF.RFC.`2046`.Multipart.Error)
        -> IETF.RFC.`2046`.Multipart
    {
        var parts: [IETF.RFC.`2046`.BodyPart] = []
        parts.reserveCapacity(fields.count + files.count)

        for field in fields {
            var headers = IETF.RFC.`2046`.BodyPart.Headers()
            headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(name: try fieldName(field.name))
            headers.contentType = .textPlainUTF8
            parts.append(
                IETF.RFC.`2046`.BodyPart(
                    headers: headers,
                    content: IETF.RFC.`2046`.BodyPart.Content(field.value.utf8.map(Byte.init(bitPattern:)))
                )
            )
        }

        for file in files {

            var headers = IETF.RFC.`2046`.BodyPart.Headers()
            headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(
                name: try fieldName(file.fieldName),
                filename: file.filename
            )
            headers.contentType = file.contentType
            parts.append(
                IETF.RFC.`2046`.BodyPart(
                    headers: headers,
                    content: IETF.RFC.`2046`.BodyPart.Content(file.content.map(Byte.init(bitPattern:)))
                )
            )
        }

        let effectiveBoundary: IETF.RFC.`2046`.Boundary
        if let boundary {
            do throws(IETF.RFC.`2046`.Boundary.Error) {
                effectiveBoundary = try IETF.RFC.`2046`.Boundary(boundary)
            } catch {
                throw .invalidFormat("\(error)")
            }
            guard !occurs(effectiveBoundary, in: parts) else {
                throw .invalidFormat("boundary '\(boundary)' occurs in the content of a part")
            }
        } else {
            var candidate = IETF.RFC.`2046`.Boundary.random()
            while occurs(candidate, in: parts) {
                candidate = IETF.RFC.`2046`.Boundary.random()
            }
            effectiveBoundary = candidate
        }

        return try IETF.RFC.`2046`.Multipart(
            subtype: .formData,
            parts: parts,
            boundary: effectiveBoundary
        )
    }

    private static func occurs(
        _ boundary: IETF.RFC.`2046`.Boundary,
        in parts: [IETF.RFC.`2046`.BodyPart]
    ) -> Bool {
        var delimiter: [Byte] = []
        delimiter.reserveCapacity(2 + boundary.description.utf8.count)
        delimiter.append(Byte(bitPattern: 0x2D))
        delimiter.append(Byte(bitPattern: 0x2D))
        for byte in boundary.description.utf8 { delimiter.append(Byte(bitPattern: byte)) }
        return parts.contains { part in
            [Byte](part.content).range(of: delimiter) != nil
        }
    }

    private static func fieldName(
        _ name: String
    ) throws(IETF.RFC.`2046`.Multipart.Error) -> IETF.RFC.`2183`.ParameterValue {
        do throws(IETF.RFC.`2183`.ParameterValue.Error) {
            return try IETF.RFC.`2183`.ParameterValue(name)
        } catch {
            throw .invalidFormat("\(error)")
        }
    }
}
