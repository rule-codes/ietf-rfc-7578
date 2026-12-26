import IETF_RFC_2045
import IETF_RFC_2045_Foundation_Integration
public import IETF_RFC_7578

extension IETF.RFC.`7578`.Form.Data.Field: Encodable, Decodable {

    private enum CodingKeys: String, CodingKey {
        case name
        case value
        case contentType
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = try container.decode(String.self, forKey: .name)
        let value = try container.decode(String.self, forKey: .value)
        let contentType = try container.decodeIfPresent(IETF.RFC.`2045`.ContentType.self, forKey: .contentType)

        do throws(IETF.RFC.`7578`.Form.Data.Error) {
            try self.init(name: name, value: value, contentType: contentType)
        } catch {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: container.codingPath,
                    debugDescription: String(describing: error)
                )
            )
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(value, forKey: .value)
        try container.encodeIfPresent(contentType, forKey: .contentType)
    }
}
