import Byte
import IETF_RFC_2045
import IETF_RFC_2046
public import IETF_RFC_9110

extension IETF.RFC.`7578`.Form.Data.Decoded {

    /// Decodes the `multipart/form-data` body `body`, framed by the `boundary` parameter of `mediaType`.
    public init<Bytes: Swift::Collection>(
        _ body: Bytes,
        mediaType: IETF.RFC.`9110`.MediaType
    ) throws(Error) where Bytes.Element == UInt8 {
        guard mediaType.type == "multipart", mediaType.subtype == "form-data" else {
            throw .notFormData(mediaType.value)
        }
        guard
            let value = mediaType.parameters.first(where: { $0.key.lowercased() == "boundary" })?.value,
            !value.isEmpty
        else {
            throw .missingBoundary
        }
        do throws(IETF.RFC.`2046`.Boundary.Error) {
            _ = try IETF.RFC.`2046`.Boundary(value)
        } catch {
            throw .invalidBoundary(value)
        }

        var parts: [IETF.RFC.`2046`.BodyPart] = []
        for region in try Self.regions(of: body.map(Byte.init(bitPattern:)), delimiter: value) {
            parts.append(try Self.bodyPart(region))
        }
        try self.init(parts)
    }
}

extension IETF.RFC.`7578`.Form.Data.Decoded {

    private static let cr = Byte(bitPattern: 0x0D)
    private static let lf = Byte(bitPattern: 0x0A)
    private static let hyphen = Byte(bitPattern: 0x2D)
    private static let space = Byte(bitPattern: 0x20)
    private static let htab = Byte(bitPattern: 0x09)

    /// The bytes of each part between the delimiters of the valid boundary `delimiter`, throwing `.truncated` when no close delimiter ends them.
    private static func regions(
        of bytes: [Byte],
        delimiter boundary: String
    ) throws(Error) -> [ArraySlice<Byte>] {
        let dash: [Byte] = [hyphen, hyphen] + boundary.utf8.map(Byte.init(bitPattern:))

        var regions: [ArraySlice<Byte>] = []
        var search = bytes.startIndex
        var partStart: Int?

        while let delimiter = delimiterLine(in: bytes, from: search, dash: dash) {
            let afterDash = delimiter.lineStart + delimiter.prefixLength + dash.count
            let isClose = bytes[afterDash...].starts(with: [hyphen, hyphen])

            var index = afterDash
            if !isClose {
                while index < bytes.endIndex, bytes[index] == space || bytes[index] == htab {
                    index += 1
                }
                guard index < bytes.endIndex else { throw .truncated }
                guard bytes[index] == cr || bytes[index] == lf else {

                    search = afterDash
                    continue
                }
            }

            if let start = partStart {
                regions.append(bytes[start..<max(start, delimiter.lineStart)])
            }
            if isClose {
                return regions
            }

            let lineBreak = index
            if bytes[index] == cr { index += 1 }
            if index < bytes.endIndex, bytes[index] == lf { index += 1 }
            partStart = index
            search = lineBreak
        }
        throw .truncated
    }

    /// The next line from `start` that begins with `dash`, where `prefixLength` counts the line break before it.
    private static func delimiterLine(
        in bytes: [Byte],
        from start: Int,
        dash: [Byte]
    ) -> (lineStart: Int, prefixLength: Int)? {
        var index = start
        while index < bytes.endIndex {
            if index == bytes.startIndex, bytes[index...].starts(with: dash) {
                return (index, 0)
            }
            if bytes[index] == cr, bytes[(index + 1)...].starts(with: [lf] + dash) {
                return (index, 2)
            }
            if bytes[index] == lf, bytes[(index + 1)...].starts(with: dash) {
                return (index, 1)
            }
            index += 1
        }
        return nil
    }

    /// The part `region` holds: header fields up to the first empty line, then content.
    private static func bodyPart(
        _ region: ArraySlice<Byte>
    ) throws(Error) -> IETF.RFC.`2046`.BodyPart {
        var headerEnd: Int?
        var contentStart = region.endIndex
        var index = region.startIndex
        while index < region.endIndex {
            let lineStart = index
            while index < region.endIndex, region[index] != cr, region[index] != lf {
                index += 1
            }
            let lineEnd = index
            if index < region.endIndex, region[index] == cr { index += 1 }
            if index < region.endIndex, region[index] == lf { index += 1 }
            if lineStart == lineEnd, lineEnd < region.endIndex {
                headerEnd = lineStart
                contentStart = index
                break
            }
        }
        guard let headerEnd else {
            throw .invalidBodyPart("header fields are not followed by an empty line")
        }

        let headers: IETF.RFC.`2046`.BodyPart.Headers
        do throws(IETF.RFC.`2046`.BodyPart.Headers.Error) {
            headers = try IETF.RFC.`2046`.BodyPart.Headers(
                ascii: percentEncoded(region[region.startIndex..<headerEnd])
            )
        } catch {
            throw .invalidBodyPart("\(error)")
        }

        switch headers.contentTransferEncoding {
        case nil, .sevenBit?, .eightBit?, .binary?:
            break

        case let encoding?:
            throw .invalidBodyPart("Content-Transfer-Encoding \"\(encoding)\" is not supported (RFC 7578 §4.7)")
        }

        return IETF.RFC.`2046`.BodyPart(
            headers: headers,
            content: IETF.RFC.`2046`.BodyPart.Content([Byte](region[contentStart...]))
        )
    }

    /// `bytes` with each octet outside US-ASCII written as `%HH`, the encoding RFC 7578 §4.2 gives non-ASCII file names.
    private static func percentEncoded(_ bytes: ArraySlice<Byte>) -> [Byte] {
        let digits = Array("0123456789ABCDEF".utf8)
        var result: [Byte] = []
        result.reserveCapacity(bytes.count)
        for byte in bytes {
            let octet = byte.bitPattern
            guard octet >= 0x80 else {
                result.append(byte)
                continue
            }
            result.append(Byte(bitPattern: 0x25))
            result.append(Byte(bitPattern: digits[Int(octet >> 4)]))
            result.append(Byte(bitPattern: digits[Int(octet & 0x0F)]))
        }
        return result
    }
}
