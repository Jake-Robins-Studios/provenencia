import Foundation
import SwiftProtobuf
import Testing
@testable import Provenencia

struct CoreInvokeErrorTests {
    private func payload(code: String, effects: Provenencia_Engine_V1_WriteEffects? = nil) throws -> Data {
        var error = Provenencia_Engine_V1_Error()
        error.code = code
        error.kind = .internal
        if let effects { error.effects = effects }
        return try error.serializedData()
    }

    /// D-1, D-7: `writes.saved_not_read` decodes with the effects it carries; any other code stays
    /// `.coded`; the toast's body is the error's copy.
    @Test func decodesASavedWriteWithItsEffects() throws {
        var effects = Provenencia_Engine_V1_WriteEffects()
        effects.handles = ["h-1"]
        effects.sourceScopes = ["s-1"]
        effects.revision = 12
        effects.revisionAt = "2026-12-10T00:00:00Z"
        let decoded = CoreInvokeError.decoded(status: 1, payload: try payload(code: "writes.saved_not_read", effects: effects))
        let expected = CatalogWriteEffects(
            handles: ["h-1"], sourceScopes: ["s-1"], activity: CatalogActivity(revision: 12, at: "2026-12-10T00:00:00Z")
        )
        #expect(decoded == .savedNotRead(effects: expected))
        #expect(decoded.code == "writes.saved_not_read")
        #expect(decoded.engineCode == .writesSavedNotRead)

        let other = CoreInvokeError.decoded(status: 1, payload: try payload(code: "sources.not_found"))
        #expect(other == .coded(status: 1, code: "sources.not_found", kind: .internal, params: []))

        #expect(CoreInvokeError.decoded(status: 1, payload: Data([0xff])) == .failed(status: 1))

        let body = L10n.string(L10n.Workspace.savedNotReadBody)
        #expect(L10n.Errors.message(for: CatalogSavedWithoutRow()) == body)
        #expect(L10n.Errors.message(for: decoded) == body)
    }
}
