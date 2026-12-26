public import IETF_RFC_2045

extension IETF.RFC.`7578`.Form.Data {

    @frozen public struct Field: Hashable {

        public let name: String

        public let value: String

        public let contentType: IETF.RFC.`2045`.ContentType?

        public init(
            name: String,
            value: String,
            contentType: IETF.RFC.`2045`.ContentType? = nil
        ) throws(IETF.RFC.`7578`.Form.Data.Error) {
            guard !name.isEmpty else {
                throw IETF.RFC.`7578`.Form.Data.Error.emptyFieldName
            }

            self.name = name
            self.value = value
            self.contentType = contentType
        }
    }
}
