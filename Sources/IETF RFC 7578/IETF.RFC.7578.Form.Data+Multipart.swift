public import Byte
import IETF_RFC_2045
public import IETF_RFC_2046
import IETF_RFC_2183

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
            parts.append(
                IETF.RFC.`2046`.BodyPart(
                    headers: try headers(field),
                    content: IETF.RFC.`2046`.BodyPart.Content(field.value.utf8.map(Byte.init(bitPattern:)))
                )
            )
        }

        for file in files {
            parts.append(
                IETF.RFC.`2046`.BodyPart(
                    headers: try headers(file),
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
            guard !occurs(effectiveBoundary, in: parts) else { throw collision(effectiveBoundary) }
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

    public static func write<Buffer: RangeReplaceableCollection<Byte>>(
        _ fields: [IETF.RFC.`7578`.Form.Data.Field],
        files: [IETF.RFC.`7578`.Form.Data.File] = [],
        boundary: IETF.RFC.`2046`.Boundary,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`2046`.Multipart.Error) {
        guard !fields.isEmpty || !files.isEmpty else { throw .emptyParts }
        var size = boundary.description.utf8.count + 6
        for field in fields {
            _ = try fieldName(field.name)
            guard !occurs(boundary, in: field.value.utf8) else { throw collision(boundary) }
            size += framing(boundary) + field.name.utf8.count * 2 + field.value.utf8.count
        }
        for file in files {
            _ = try fieldName(file.fieldName)
            guard !occurs(boundary, in: file.content) else { throw collision(boundary) }
            size += framing(boundary) + (file.fieldName.utf8.count + file.filename.value.utf8.count) * 2 + file.content.count
        }
        buffer.reserveCapacity(buffer.count + size)
        for field in fields {
            IETF.RFC.`2046`.Multipart.write(
                try headers(field),
                content: field.value.utf8.lazy.map(Byte.init(bitPattern:)),
                boundary: boundary,
                into: &buffer
            )
        }
        for file in files {
            IETF.RFC.`2046`.Multipart.write(
                try headers(file),
                content: file.content.lazy.map(Byte.init(bitPattern:)),
                boundary: boundary,
                into: &buffer
            )
        }
        IETF.RFC.`2046`.Multipart.close(boundary, into: &buffer)
    }

    private static func headers(
        _ field: IETF.RFC.`7578`.Form.Data.Field
    ) throws(IETF.RFC.`2046`.Multipart.Error) -> IETF.RFC.`2046`.BodyPart.Headers {
        var headers = IETF.RFC.`2046`.BodyPart.Headers()
        headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(name: try fieldName(field.name))
        headers.contentType = field.contentType ?? .textPlainUTF8
        return headers
    }

    private static func headers(
        _ file: IETF.RFC.`7578`.Form.Data.File
    ) throws(IETF.RFC.`2046`.Multipart.Error) -> IETF.RFC.`2046`.BodyPart.Headers {
        var headers = IETF.RFC.`2046`.BodyPart.Headers()
        headers.contentDisposition = IETF.RFC.`2183`.ContentDisposition.formData(
            name: try fieldName(file.fieldName),
            filename: file.filename
        )
        headers.contentType = file.contentType
        return headers
    }

    private static func framing(_ boundary: IETF.RFC.`2046`.Boundary) -> Int {
        boundary.description.utf8.count + 192
    }

    private static func collision(_ boundary: IETF.RFC.`2046`.Boundary) -> IETF.RFC.`2046`.Multipart.Error {
        .invalidFormat("boundary '\(boundary)' occurs in the content of a part")
    }

    private static func occurs(
        _ boundary: IETF.RFC.`2046`.Boundary,
        in parts: [IETF.RFC.`2046`.BodyPart]
    ) -> Bool {
        parts.contains { occurs(boundary, in: [Byte]($0.content).lazy.map(\.bitPattern)) }
    }

    private static func occurs<Content: Swift::Collection<UInt8>>(
        _ boundary: IETF.RFC.`2046`.Boundary,
        in content: Content
    ) -> Bool {
        var rest = content[...]
        while let dash = rest.firstIndex(of: 0x2D) {
            let after = rest[dash...].dropFirst()
            if after.first == 0x2D, after.dropFirst().starts(with: boundary.description.utf8) { return true }
            rest = after
        }
        return false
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
