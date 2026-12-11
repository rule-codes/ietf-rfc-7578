extension IETF.RFC.`7578`.Form.Data {

    @frozen public struct Field: Hashable, Sendable {

        public let name: String

        public let value: String

        public init(
            name: String,
            value: String
        ) throws(IETF.RFC.`7578`.Form.Data.Error) {
            guard !name.isEmpty else {
                throw IETF.RFC.`7578`.Form.Data.Error.emptyFieldName
            }

            self.name = name
            self.value = value
        }
    }
}
