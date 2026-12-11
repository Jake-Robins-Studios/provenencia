import Foundation
import Testing
@testable import Provenencia

/// `StyledFormat`: one translatable format whose arguments carry their own styling.
@Suite
struct StyledFormatTests {

    @Test func aFormatPlacesStyledArgumentsWhereTheTranslationPutsThem() {
        var bold = AttributeContainer()
        bold[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = .stronglyEmphasized
        let styled = StyledFormat.attributed(format: "%2$@ of %1$@, 100%% sure, %@", [
            .init(text: "A", attributes: bold), .init(text: "B"),
        ])
        #expect(String(styled.characters) == "B of A, 100% sure, A")
        let a = styled.runs.first { String(styled.characters[$0.range]) == "A" }
        #expect(a?[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] == .stronglyEmphasized)
        let b = styled.runs.first { String(styled.characters[$0.range]).hasPrefix("B of") }
        #expect(b?[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] == nil)
    }

    @Test func literalTextTakesTheLiteralAttributesAndArgumentsDoNot() {
        var muted = AttributeContainer()
        muted[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = .emphasized
        let styled = StyledFormat.attributed(format: "%1$@ joins %2$@", [.init(text: "A"), .init(text: "B")], literal: muted)
        #expect(String(styled.characters) == "A joins B")
        let intent = AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self
        #expect(styled.runs.first { String(styled.characters[$0.range]) == " joins " }?[intent] == .emphasized)
        #expect(styled.runs.first { String(styled.characters[$0.range]) == "A" }?[intent] == nil)
        #expect(styled.runs.first { String(styled.characters[$0.range]) == "B" }?[intent] == nil)
    }

    @Test func aFormatSplitsAroundItsArgument() {
        func around(_ format: String) -> [String] {
            let parts = StyledFormat.around(format: format)
            return [parts.before, parts.after]
        }
        #expect(around("via %@") == ["via", ""])
        #expect(around("%@ de") == ["", "de"])
        #expect(around("von %1$@ aus") == ["von", "aus"])
        #expect(around("via") == ["via", ""])
    }

    @Test func piecesReadLiteralsAndSlotOrder() {
        let swapped = StyledFormat.pieces(format: "%2$@ – %1$@", arguments: 2)
        #expect(swapped.literals == ["", " – ", ""])
        #expect(swapped.order == [1, 0])
        let plain = StyledFormat.pieces(format: "%1$@ · %2$@", arguments: 2)
        #expect(plain.literals == ["", " · ", ""])
        #expect(plain.order == [0, 1])
    }
}
