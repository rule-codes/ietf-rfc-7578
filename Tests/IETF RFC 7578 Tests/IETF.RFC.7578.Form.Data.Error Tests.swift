import IETF_RFC_7578
import Testing

@Suite
struct `IETF.RFC.7578.Form.Data.Error Tests` {

    @Test
    func `An empty field name says what is wrong`() {
        #expect(
            IETF.RFC.`7578`.Form.Data.Error.emptyFieldName.description
                == "Form field name must not be empty (RFC 7578)"
        )
    }
}
