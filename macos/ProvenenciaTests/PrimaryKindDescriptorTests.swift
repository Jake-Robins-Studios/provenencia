import Foundation
import Testing
@testable import Provenencia

@Suite
struct PrimaryKindDescriptorTests {
    private static var fields: [(String, KeyPath<L10n.PrimaryKindCopy, LocalizedStringResource>)] { [
        ("promoteSection", \.promoteSection), ("promoteNew", \.promoteNew),
        ("promoteSearchPlaceholder", \.promoteSearchPlaceholder),
        ("promoteSearchNoMatches", \.promoteSearchNoMatches), ("promoteDuplicateBody", \.promoteDuplicateBody),
        ("graphTool", \.graphTool), ("graphArmedHint", \.graphArmedHint), ("graphAddTitle", \.graphAddTitle),
        ("graphEditTitle", \.graphEditTitle), ("graphDefaultLabel", \.graphDefaultLabel),
        ("openPage", \.openPage), ("openAccessibility", \.openAccessibility),
        ("unpromoteKeeps", \.unpromoteKeeps), ("unpromoteCheckFailed", \.unpromoteCheckFailed),
        ("unpromoteDeletes", \.unpromoteDeletes), ("searchHit", \.searchHit),
    ] }

    /// A kind's copy names the kind in every key, and no two kinds share one: a string cannot land on
    /// the wrong kind.
    @Test func eachKindsCopyNamesItsKind() {
        for (name, field) in Self.fields {
            var keys: [String] = []
            for kind in EvidencePrimaryKind.allCases {
                let resource = kind.descriptor.copy[keyPath: field]
                #expect(resource.key.lowercased().contains(kind.rawValue), "\(name) of \(kind.rawValue): \(resource.key)")
                #expect(!L10n.string(resource).isEmpty, "\(name) of \(kind.rawValue)")
                keys.append(resource.key)
            }
            #expect(Set(keys).count == EvidencePrimaryKind.allCases.count, "\(name) is shared: \(keys)")
        }
    }

    /// A kind's section and list read back the kind, the four sections are distinct, and the other sections
    /// have no kind.
    @Test func eachKindHasItsOwnSectionAndList() {
        for kind in EvidencePrimaryKind.allCases {
            #expect(kind.descriptor.section.primaryKind == kind, "\(kind.rawValue)")
            #expect(kind.listKind.primaryKind == kind, "\(kind.rawValue)")
        }
        let sections = EvidencePrimaryKind.allCases.map(\.descriptor.section)
        #expect(Set(sections).count == EvidencePrimaryKind.allCases.count)
        for section in [WorkspaceSection.sources, .sourceTypes, .metadata, .properties] {
            #expect(section.primaryKind == nil)
        }
    }
}
