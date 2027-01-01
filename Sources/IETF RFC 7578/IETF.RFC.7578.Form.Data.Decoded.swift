import Byte
import IANA_Media_Types
import IETF_RFC_2045
public import IETF_RFC_2046
import IETF_RFC_2183

extension IETF.RFC.`7578`.Form.Data {

    @frozen public struct Decoded: Hashable {

        public let fields: [Field]

        public let files: [File]

        public init(fields: [Field], files: [File]) {
            self.fields = fields
            self.files = files
        }
    }
}

extension IETF.RFC.`7578`.Form.Data.Decoded {

    public init(_ multipart: IETF.RFC.`2046`.Multipart) throws(Error) {
        try self.init(multipart.parts)
    }

    public init(_ parts: [IETF.RFC.`2046`.BodyPart]) throws(Error) {

        let defaultCharset = try Self.defaultCharset(of: parts)

        var fields: [IETF.RFC.`7578`.Form.Data.Field] = []
        var files: [IETF.RFC.`7578`.Form.Data.File] = []

        for part in parts {
            let (name, filename) = try Self.disposition(of: part)

            if filename != nil || !Self.isText(part.headers.contentType) {

                let file: IETF.RFC.`7578`.Form.Data.File
                do throws(IETF.RFC.`7578`.Form.Data.Error) {
                    file = try IETF.RFC.`7578`.Form.Data.File(
                        fieldName: name,
                        filename: filename,
                        contentType: part.headers.contentType,
                        content: [Byte](part.content).map { $0.bitPattern }
                    )
                } catch {

                    throw .missingFieldName
                }
                files.append(file)
            } else {

                let charset =
                    part.headers.contentType?.charset
                    ?? defaultCharset
                    ?? .utf8
                guard let value = Self.text([Byte](part.content), charset: charset)
                else {
                    guard !Self.isSupported(charset) else {
                        throw .invalidTextContent(fieldName: name)
                    }
                    throw .unsupportedCharset(charset.rawValue)
                }
                let field: IETF.RFC.`7578`.Form.Data.Field
                do throws(IETF.RFC.`7578`.Form.Data.Error) {
                    field = try IETF.RFC.`7578`.Form.Data.Field(
                        name: name,
                        value: value,
                        contentType: part.headers.contentType.flatMap { Self.isPlain($0) ? nil : $0 }
                    )
                } catch {

                    throw .missingFieldName
                }
                fields.append(field)
            }
        }

        self.init(fields: fields, files: files)
    }
}

extension IETF.RFC.`7578`.Form.Data.Decoded {

    public subscript(_ name: String) -> String? {
        fields.first(where: { $0.name == name })?.value
    }

    public func fields(named name: String) -> [IETF.RFC.`7578`.Form.Data.Field] {
        fields.filter { $0.name == name }
    }

    public func file(named name: String) -> IETF.RFC.`7578`.Form.Data.File? {
        files.first(where: { $0.fieldName == name })
    }

    public func files(named name: String) -> [IETF.RFC.`7578`.Form.Data.File] {
        files.filter { $0.fieldName == name }
    }
}

extension IETF.RFC.`7578`.Form.Data.Decoded {

    private static func disposition(
        of part: IETF.RFC.`2046`.BodyPart
    ) throws(Error) -> (name: String, filename: IETF.RFC.`2183`.Filename?) {
        guard let disposition = part.headers.contentDisposition else {
            throw .missingContentDisposition
        }
        guard disposition.type == IETF.RFC.`2183`.DispositionType.formData else {

            throw .invalidDispositionType(disposition.type.description)
        }
        guard let name = disposition.name?.value else {
            throw .missingFieldName
        }
        return (name, disposition.filename)
    }
}

extension IETF.RFC.`7578`.Form.Data.Decoded {

    private static let charsetFieldName = "_charset_"

    private static func isText(_ type: IETF.RFC.`2045`.ContentType?) -> Bool {
        guard let type else { return true }
        return type.mediaType.isTextual || type.charset != nil
    }

    private static func isPlain(_ type: IETF.RFC.`2045`.ContentType) -> Bool {
        type.mediaType.description == "text/plain"
    }

    private static func defaultCharset(
        of parts: [IETF.RFC.`2046`.BodyPart]
    ) throws(Error) -> IETF.RFC.`2045`.Charset? {
        for part in parts {
            guard
                let disposition = part.headers.contentDisposition,
                disposition.type == IETF.RFC.`2183`.DispositionType.formData,
                disposition.name?.value == charsetFieldName,
                disposition.filename == nil
            else {
                continue
            }

            guard let label = text([Byte](part.content), charset: .utf8) else {
                throw .invalidTextContent(fieldName: charsetFieldName)
            }
            do throws(IETF.RFC.`2045`.Charset.Error) {
                return try IETF.RFC.`2045`.Charset(label)
            } catch {
                throw .unsupportedCharset(label)
            }
        }
        return nil
    }

    private static func isSupported(_ charset: IETF.RFC.`2045`.Charset) -> Bool {

        switch charset.description.uppercased() {
        case "UTF-8", "US-ASCII", "ASCII", "ISO-8859-1", "LATIN1",
            "UTF-16", "UTF-16BE", "UTF-16LE":
            return true

        default:
            return false
        }
    }

    private static func text(
        _ bytes: [Byte],
        charset: IETF.RFC.`2045`.Charset
    ) -> String? {
        let octets = bytes.map { $0.bitPattern }

        switch charset.description.uppercased() {
        case "UTF-8":
            return String(validating: octets, as: UTF8.self)

        case "US-ASCII", "ASCII":
            guard octets.allSatisfy({ $0 < 0x80 }) else { return nil }
            return String(validating: octets, as: UTF8.self)

        case "ISO-8859-1", "LATIN1":

            return String(
                String.UnicodeScalarView(
                    octets.lazy.compactMap { Unicode.Scalar(UInt32($0)) }
                )
            )

        case "UTF-16":

            if octets.count >= 2, octets[0] == 0xFF, octets[1] == 0xFE {
                return utf16Text(octets.dropFirst(2), bigEndian: false)
            }
            if octets.count >= 2, octets[0] == 0xFE, octets[1] == 0xFF {
                return utf16Text(octets.dropFirst(2), bigEndian: true)
            }
            return utf16Text(octets[octets.startIndex...], bigEndian: true)

        case "UTF-16BE":
            return utf16Text(octets[octets.startIndex...], bigEndian: true)

        case "UTF-16LE":
            return utf16Text(octets[octets.startIndex...], bigEndian: false)

        default:
            return nil
        }
    }

    private static func utf16Text(
        _ octets: ArraySlice<UInt8>,
        bigEndian: Bool
    ) -> String? {
        guard octets.count.isMultiple(of: 2) else { return nil }
        var codeUnits: [UInt16] = []
        codeUnits.reserveCapacity(octets.count / 2)
        var iterator = octets.makeIterator()
        while let first = iterator.next(), let second = iterator.next() {
            let (high, low) = bigEndian ? (first, second) : (second, first)
            codeUnits.append(UInt16(high) << 8 | UInt16(low))
        }
        return String(validating: codeUnits, as: UTF16.self)
    }
}
