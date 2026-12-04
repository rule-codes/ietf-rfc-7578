# ietf-rfc-7578

Use this package when you build or read a `multipart/form-data` body, such as an HTML form submission with file uploads. To build one, call `IETF.RFC.`2046`.Multipart.formData(fields:files:boundary:)` with `IETF.RFC.`7578`.Form.Data.File` values for the uploads. To read one, start from `IETF.RFC.`7578`.Form.Data.Decoded`, which splits the parts into text fields and files. To read a request body, call `IETF.RFC.`7578`.Form.Data.Decoded(body, mediaType:)` with the RFC 9110 media type of its `Content-Type`. For other multipart subtypes, use swift-rfc-2046 directly. For `Codable`, add the `IETF RFC 7578 Foundation Integration` product.

## Laws

- When building, text fields are written first, sorted by name, each as `text/plain` in UTF-8. Files follow in the order given.
- Without an explicit boundary, a random boundary is chosen that occurs in no part's content. An explicit boundary that occurs in a part's content fails.
- When reading, every part must have a `form-data` Content-Disposition with a non-empty name. A part with a filename becomes a file and keeps its bytes as they are. Every other part becomes a text field.
- A text field is decoded with the charset of its own Content-Type. If it has none, the value of a `_charset_` field is used, and otherwise UTF-8. The `_charset_` field is still returned as a field.
- The charsets understood are UTF-8, US-ASCII, ISO-8859-1 and UTF-16 (BE, LE, or with a byte order mark, big-endian when there is none). Text that isn't valid in its charset fails, rather than being repaired.
- Reading a body needs a `multipart/form-data` media type, or it fails with `notFormData`. The `boundary` parameter must be present and not empty (`missingBoundary`) and must be a valid RFC 2046 boundary (`invalidBoundary`).
- The preamble, the epilogue and transport padding after a delimiter are ignored. Line breaks are CRLF or bare LF. A line that only starts with the boundary is content. A body that ends before its close delimiter fails with `truncated`. A body that is only a close delimiter is an empty form.
- Octets outside US-ASCII in a part's header fields are percent-encoded, as RFC 7578 §4.2 gives for file names. So the file name `résumé.pdf`, sent in UTF-8 or percent-encoded, reads as `r%C3%A9sum%C3%A9.pdf`.
- A part with a `base64` or `quoted-printable` Content-Transfer-Encoding fails (RFC 7578 §4.7). File bytes are kept as they are.
- Fields and files keep the order of the parts, including repeated names. `IETF.RFC.`7578`.Form.Data.Decoded` subscripted by name returns the first value.
- With `IETF RFC 7578 Foundation Integration`, a field encodes as its `name` and `value`, a file as its `fieldName`, `filename`, optional `contentType` and `content` bytes, and a decoded form as its `fields` and `files`. An empty name or an unsafe filename such as `../x` fails to decode.
