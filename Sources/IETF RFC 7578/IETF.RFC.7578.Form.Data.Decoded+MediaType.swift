import Byte
import IETF_RFC_2045
import IETF_RFC_2046
public import IETF_RFC_9110

extension IETF.RFC.`7578`.Form.Data.Decoded {

    public init<Bytes: Swift::Collection>(
        _ body: Bytes,
        mediaType: IETF.RFC.`9110`.MediaType
    ) throws(Error) where Bytes.Element == UInt8 {
        guard mediaType.type == .multipart, mediaType.subtype.description == "form-data" else {
            throw .notFormData(mediaType.description)
        }
        guard
            let value = mediaType.parameters.first(where: { $0.name.description == "boundary" })?.value,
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

    private static func regions(
        of bytes: [Byte],
        delimiter boundary: String
    ) throws(Error) -> [ArraySlice<Byte>] {
        let dash: [Byte] = [hyphen, hyphen] + boundary.utf8.map(Byte.init(bitPattern:))

        var regions: [ArraySlice<Byte>] = []
        var isInPart = false
        var rest = bytes[...]
        if let first = delimiter(at: rest, dash: dash) {
            guard !first.isClose else { return regions }
            isInPart = true
            rest = first.rest
        }

        var line = rest
        while let lineFeed = line.firstIndex(of: lf) {
            line = line[lineFeed...].dropFirst()
            guard let next = delimiter(at: line, dash: dash) else { continue }
            if isInPart {
                let text = rest.dropLast(line.count).dropLast()
                regions.append(droppingLineBreak(text.last == cr ? text.dropLast() : text))
            }
            guard !next.isClose else { return regions }
            isInPart = true
            rest = next.rest
            line = rest
        }
        throw .truncated
    }

    private static func delimiter(
        at line: ArraySlice<Byte>,
        dash: [Byte]
    ) -> (isClose: Bool, rest: ArraySlice<Byte>)? {
        guard line.starts(with: dash) else { return nil }
        let after = line.dropFirst(dash.count)
        guard !after.starts(with: [hyphen, hyphen]) else { return (true, after) }
        let rest = after.drop { $0 == space || $0 == htab }
        guard rest.first == cr || rest.first == lf else { return nil }
        return (false, rest)
    }

    private static func droppingLineBreak(_ text: ArraySlice<Byte>) -> ArraySlice<Byte> {
        let rest = text.first == cr ? text.dropFirst() : text
        return rest.first == lf ? rest.dropFirst() : rest
    }

    private static func bodyPart(
        _ region: ArraySlice<Byte>
    ) throws(Error) -> IETF.RFC.`2046`.BodyPart {
        var rest = region
        while !rest.isEmpty {
            let line = rest.prefix { $0 != cr && $0 != lf }
            let next = droppingLineBreak(rest.dropFirst(line.count))
            if line.isEmpty { return try bodyPart(header: region.dropLast(rest.count), content: next) }
            rest = next
        }
        throw .invalidBodyPart("header fields are not followed by an empty line")
    }

    private static func bodyPart(
        header: ArraySlice<Byte>,
        content: ArraySlice<Byte>
    ) throws(Error) -> IETF.RFC.`2046`.BodyPart {
        let headers: IETF.RFC.`2046`.BodyPart.Headers
        do throws(IETF.RFC.`2046`.BodyPart.Headers.Error) {
            headers = try IETF.RFC.`2046`.BodyPart.Headers(ascii: percentEncoded(header))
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
            content: IETF.RFC.`2046`.BodyPart.Content([Byte](content))
        )
    }

    private static func percentEncoded(_ bytes: some Swift::Collection<Byte>) -> [Byte] {
        var result: [Byte] = []
        result.reserveCapacity(bytes.count)
        for byte in bytes {
            let octet = byte.bitPattern
            guard octet >= 0x80 else {
                result.append(byte)
                continue
            }
            result.append(Byte(bitPattern: 0x25))
            result.append(hexadecimalDigit(low: octet >> 4))
            result.append(hexadecimalDigit(low: octet))
        }
        return result
    }

    private static func hexadecimalDigit(low octet: UInt8) -> Byte {
        let digit = octet & 0x0F
        return Byte(bitPattern: digit < 10 ? 0x30 + digit : 0x37 + digit)
    }
}
