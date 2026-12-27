import IETF_RFC_7578
import Testing

@Suite
struct `IETF.RFC.7578.Form.Data.Decoded.Error Tests` {

    @Test(arguments: [
        (
            IETF.RFC.`7578`.Form.Data.Decoded.Error.missingContentDisposition,
            "Form-data part must have a Content-Disposition header (RFC 7578 §4.2)"
        ),
        (
            .invalidDispositionType("inline"),
            #"Form-data part must have Content-Disposition type "form-data", got "inline" (RFC 7578 §4.2)"#
        ),
        (
            .missingFieldName,
            #"Form-data part must have a non-empty "name" parameter in its Content-Disposition header (RFC 7578 §4.2)"#
        ),
        (
            .unsupportedCharset("KOI8-R"),
            #"Unsupported charset "KOI8-R" for form-data text part (RFC 7578 §5.1.1)"#
        ),
        (
            .invalidTextContent(fieldName: "a"),
            #"Content of form field "a" is not valid text in its effective charset (RFC 7578 §5.1)"#
        ),
        (
            .notFormData("text/plain"),
            #"Media type must be multipart/form-data, got "text/plain" (RFC 7578 §4)"#
        ),
        (
            .missingBoundary,
            #"multipart/form-data media type must have a "boundary" parameter (RFC 7578 §4.1)"#
        ),
        (
            .invalidBoundary("é"),
            #""é" is not a valid multipart boundary (RFC 2046 §5.1.1)"#
        ),
        (
            .truncated,
            "multipart/form-data body ends before its close delimiter (RFC 2046 §5.1.1)"
        ),
        (
            .invalidBodyPart("no header"),
            "Invalid form-data part: no header (RFC 7578 §4)"
        ),
    ])
    func `Each failure says what is wrong and which rule it breaks`(
        _ error: IETF.RFC.`7578`.Form.Data.Decoded.Error,
        _ text: String
    ) {
        #expect(error.description == text)
    }
}
