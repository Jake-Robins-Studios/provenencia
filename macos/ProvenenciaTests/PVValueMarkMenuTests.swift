import Foundation
import Testing
@testable import Provenencia

@Suite
struct PVValueMarkMenuTests {
    private func items(_ shown: CatalogValueMark?, _ chosen: @escaping (CatalogValueMark?) -> Void = { _ in }) -> [PVActionMenuItem] {
        PVValueMarkMenu.items(shown: shown, identifierPrefix: "p.f", onChoose: chosen)
    }

    /// T-8
    @Test func itemsFollowTheShownMark() {
        let plain = items(nil)
        #expect(plain.map { L10n.string($0.title) } == [L10n.string(L10n.ValueMark.unknown), L10n.string(L10n.ValueMark.supplied)])
        #expect(plain.allSatisfy { $0.isEnabled })
        #expect(plain.map(\.accessibilityIdentifier) == ["p.f.valueMark.unknown", "p.f.valueMark.supplied"])

        let unknown = items(.unknown)
        #expect(unknown.map(\.isEnabled) == [false, true, true])
        #expect(unknown.last?.accessibilityIdentifier == "p.f.valueMark.remove")
        #expect(L10n.string(unknown[2].title) == L10n.string(L10n.ValueMark.remove))

        let supplied = items(.supplied)
        #expect(supplied.map(\.isEnabled) == [true, false, true])
        #expect(supplied.last?.accessibilityIdentifier == "p.f.valueMark.remove")
    }

    @Test func eachItemHandsItsMarkToTheChooser() {
        var chosen: [CatalogValueMark?] = []
        let all = items(.supplied) { chosen.append($0) }
        all[0].action()
        all[1].action()
        all[2].action()
        #expect(chosen == [.unknown, .supplied, nil])
    }
}
