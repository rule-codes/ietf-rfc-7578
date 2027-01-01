import IETF_RFC_2045
import IETF_RFC_2045_Foundation_Integration
import IETF_RFC_2183
import IETF_RFC_2183_Foundation_Integration
public import IETF_RFC_7578

extension IETF.RFC.`7578`.Form.Data.File: Encodable, Decodable {

    private enum CodingKeys: String, CodingKey {
        case fieldName
        case filename
        case contentType
        case content
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fieldName = try container.decode(String.self, forKey: .fieldName)
        var filename: IETF.RFC.`2183`.Filename?
        if let text = try container.decodeIfPresent(String.self, forKey: .filename) {
            do throws(IETF.RFC.`2183`.Filename.Error) {
                filename = try IETF.RFC.`2183`.Filename(text)
            } catch {
                throw DecodingError.dataCorruptedError(
                    forKey: .filename,
                    in: container,
                    debugDescription: String(describing: error)
                )
            }
        }
        let contentType = try container.decodeIfPresent(
            IETF.RFC.`2045`.ContentType.self,
            forKey: .contentType
        )
        let content = try container.decode([UInt8].self, forKey: .content)

        do throws(IETF.RFC.`7578`.Form.Data.Error) {
            try self.init(
                fieldName: fieldName,
                filename: filename,
                contentType: contentType,
                content: content
            )
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: .fieldName,
                in: container,
                debugDescription: String(describing: error)
            )
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fieldName, forKey: .fieldName)
        try container.encodeIfPresent(filename, forKey: .filename)
        if let contentType { try container.encode(contentType, forKey: .contentType) }
        try container.encode(content, forKey: .content)
    }
}
