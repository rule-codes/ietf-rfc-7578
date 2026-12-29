# ietf-rfc-7578

An independent implementation of IETF RFC 7578. Not affiliated with, endorsed by or certified by the IETF.

Use this package when you build or read a multipart/form-data body, such as an HTML form submission with file uploads.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-7578", branch: "main")`
- `.product(name: "IETF RFC 7578", package: "ietf-rfc-7578")`
- `.product(name: "IETF RFC 7578 Foundation Integration", package: "ietf-rfc-7578")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 7578` (library)
- `IETF RFC 7578 Foundation Integration` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_7578

- `IETF.RFC.7578` (enum)
- `IETF.RFC.7578.Form` (enum)
- `IETF.RFC.7578.Form.Data` (enum)
- `IETF.RFC.7578.Form.Data.Decoded` (struct)
- `IETF.RFC.7578.Form.Data.Decoded.Error` (enum)
- `IETF.RFC.7578.Form.Data.Error` (enum)
- `IETF.RFC.7578.Form.Data.Field` (struct)
- `IETF.RFC.7578.Form.Data.File` (struct)
