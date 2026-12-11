public import IETF_RFC_2045
public import IETF_RFC_2183

extension IETF.RFC.`7578`.Form.Data {

    @frozen public struct File: Hashable, Sendable {

        public let fieldName: String

        public let filename: IETF.RFC.`2183`.Filename

        public let contentType: IETF.RFC.`2045`.ContentType?

        public let content: [UInt8]

        public init(
            fieldName: String,
            filename: IETF.RFC.`2183`.Filename,
            contentType: IETF.RFC.`2045`.ContentType? = nil,
            content: [UInt8]
        ) throws(IETF.RFC.`7578`.Form.Data.Error) {
            guard !fieldName.isEmpty else {
                throw IETF.RFC.`7578`.Form.Data.Error.emptyFieldName
            }

            self.fieldName = fieldName
            self.filename = filename
            self.contentType = contentType
            self.content = content
        }
    }
}
