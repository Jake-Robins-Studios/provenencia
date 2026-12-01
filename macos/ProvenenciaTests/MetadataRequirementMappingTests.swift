import Foundation
import Testing
@testable import Provenencia

/// What a board entry's citation requirement maps to, and the mark and dismiss rules over it.
@Suite
struct MetadataRequirementMappingTests {
    private func wireEntry(_ requirement: Provenencia_Engine_V1_CitationRequirement?) -> Provenencia_Engine_V1_MetadataWorkspaceEntry {
        Provenencia_Engine_V1_MetadataWorkspaceEntry.with {
            $0.field = Provenencia_Engine_V1_MetadataField.with {
                $0.id = "jurisdiction"
                $0.key = "jurisdiction"
                $0.label = "Jurisdiction"
                $0.dataType = "text"
            }
            if let requirement { $0.requirement = requirement }
        }
    }

    @Test func mapsListBelow() {
        var wire = wireEntry(nil)
        #expect(!GoStore.mapMetadataEntry(wire).listBelow)
        wire.listBelow = true
        #expect(GoStore.mapMetadataEntry(wire).listBelow)
    }

    @Test func mapsTheRequirement() throws {
        let alternatives = [
            Provenencia_Engine_V1_CitationRequirementOption.with {
                $0.level = "source"
                $0.field = Provenencia_Engine_V1_MetadataField.with {
                    $0.id = "author"
                    $0.key = "author"
                    $0.label = "Author"
                    $0.dataType = "text"
                }
            },
            Provenencia_Engine_V1_CitationRequirementOption.with {
                $0.level = "source"
                $0.builtin = "date"
            },
        ]
        let needed = GoStore.mapMetadataEntry(wireEntry(.with {
            $0.need = .needed
            $0.metElsewhere = true
            $0.alternatives = alternatives
        }))
        let requirement = try #require(needed.requirement)
        #expect(requirement.need == .needed)
        #expect(requirement.metElsewhere)
        #expect(requirement.alternatives.count == 2)
        #expect(requirement.alternatives[0].field?.id == "author")
        #expect(requirement.alternatives[0].level == .source)
        #expect(requirement.alternatives[0].builtin == nil)
        #expect(requirement.alternatives[1].field == nil)
        #expect(requirement.alternatives[1].builtin == .sourceDate)
        #expect(requirement.alternatives[1].level == .source)

        let used = GoStore.mapMetadataEntry(wireEntry(.with { $0.need = .used }))
        #expect(used.requirement == CatalogCitationRequirement(need: .used, metElsewhere: false, alternatives: []))

        #expect(GoStore.mapMetadataEntry(wireEntry(nil)).requirement == nil)
        #expect(GoStore.mapMetadataEntry(wireEntry(.with { $0.need = .unspecified })).requirement == nil)
        #expect(GoStore.mapMetadataEntry(wireEntry(.with { $0.need = .UNRECOGNIZED(9) })).requirement == nil)

        // The preview's missing chains map their options through the same function.
        let option = GoStore.mapCitationOption(alternatives[0])
        #expect(option == requirement.alternatives[0])
        #expect(GoStore.mapCitationOption(.with { $0.level = "nowhere"; $0.builtin = "date" }) == nil)
        #expect(requirement.alternatives == alternatives.compactMap(GoStore.mapCitationOption))
    }

    @Test func markFollowsTheRequirement() {
        func requirement(_ need: CitationNeed, met: Bool = false) -> CatalogCitationRequirement {
            CatalogCitationRequirement(need: need, metElsewhere: met, alternatives: [])
        }
        let field = catalogMetadataField("jurisdiction", label: "Jurisdiction")
        func entry(_ need: CitationNeed?, met: Bool = false, value: String = "") -> CatalogMetadataEntry {
            catalogMetadataEntry(
                field, value, suggested: true, requirement: need.map { requirement($0, met: met) }
            )
        }
        #expect(entry(.needed).citationMark == .needed)
        #expect(entry(.needed, met: true).citationMark == .used)
        #expect(entry(.needed, value: "Calder County").citationMark == nil)
        #expect(entry(.used).citationMark == .used)
        #expect(entry(.used, value: "x").citationMark == nil)
        #expect(entry(nil).citationMark == nil)

        #expect(!entry(.needed).isDismissible)
        #expect(!entry(.needed, met: true).isDismissible)
        #expect(entry(.used).isDismissible)
        #expect(!entry(.used, value: "x").isDismissible)
        #expect(entry(nil).isDismissible)
    }

    @Test func boardMarkKindFollowsTheRequirement() {
        let field = catalogMetadataField("jurisdiction", label: "Jurisdiction")
        let other = catalogMetadataField("author", label: "Author")
        let option = CatalogCitationOption(level: nil, field: other, builtin: nil)
        func entry(
            _ need: CitationNeed?, met: Bool = false, alternatives: [CatalogCitationOption] = [], value: String = ""
        ) -> CatalogMetadataEntry {
            catalogMetadataEntry(
                field, value, suggested: true,
                requirement: need.map {
                    CatalogCitationRequirement(need: $0, metElsewhere: met, alternatives: alternatives)
                }
            )
        }
        #expect(entry(.needed).boardMarkKind == .required)
        #expect(entry(.needed, alternatives: [option]).boardMarkKind == .possiblyRequired)
        #expect(entry(.needed, met: true).boardMarkKind == .covered)
        #expect(entry(.needed, met: true, alternatives: [option]).boardMarkKind == .covered)
        #expect(entry(.used).boardMarkKind == .optional)
        #expect(entry(.needed, value: "x").boardMarkKind == nil)
        #expect(entry(.used, value: "x").boardMarkKind == nil)
        #expect(entry(nil).boardMarkKind == nil)
    }

    @Test func markKindOfARequirementFollowsNeedAndValue() {
        let other = catalogMetadataField("author", label: "Author")
        let option = CatalogCitationOption(level: nil, field: other, builtin: nil)
        func requirement(
            _ need: CitationNeed, met: Bool = false, alternatives: [CatalogCitationOption] = []
        ) -> CatalogCitationRequirement {
            CatalogCitationRequirement(need: need, metElsewhere: met, alternatives: alternatives)
        }
        #expect(requirement(.needed).markKind(hasValue: false) == .required)
        #expect(requirement(.needed, alternatives: [option]).markKind(hasValue: false) == .possiblyRequired)
        #expect(requirement(.needed, met: true).markKind(hasValue: false) == .covered)
        #expect(requirement(.used).markKind(hasValue: false) == .optional)
        #expect(requirement(.needed).markKind(hasValue: true) == nil)
        #expect(requirement(.used).markKind(hasValue: true) == nil)
    }

    @Test func boardChainHintNamesTheAlternativesOfAPossiblyRequiredEntry() {
        let field = catalogMetadataField("jurisdiction", label: "Jurisdiction")
        let pages = CatalogCitationOption(level: nil, field: catalogMetadataField("pages", label: "Pages"), builtin: nil)
        func entry(
            _ need: CitationNeed?, met: Bool = false, alternatives: [CatalogCitationOption] = [], value: String = ""
        ) -> CatalogMetadataEntry {
            catalogMetadataEntry(
                field, value, suggested: true,
                requirement: need.map {
                    CatalogCitationRequirement(need: $0, metElsewhere: met, alternatives: alternatives)
                }
            )
        }
        #expect(entry(.needed, alternatives: [pages]).boardChainHint == "Or fill in Pages")
        #expect(entry(.needed).boardChainHint == nil)
        #expect(entry(.needed, met: true, alternatives: [pages]).boardChainHint == nil)
        #expect(entry(.used).boardChainHint == nil)
        #expect(entry(.needed, alternatives: [pages], value: "x").boardChainHint == nil)
        #expect(entry(nil).boardChainHint == nil)
    }

    @Test func aBoardEntryCarriesItsDisplayText() {
        var wire = wireEntry(nil)
        wire.displayText = "[Topeka]"
        #expect(GoStore.mapMetadataEntry(wire).displayText == "[Topeka]")
        #expect(GoStore.mapMetadataEntry(wireEntry(nil)).displayText == "")
    }

    @Test func aValueReadsAsTheCitationPrintsIt() {
        let unknownText = L10n.string(L10n.Sources.metadataUnknownValue)
        #expect(MetadataDisplayText.shown(displayText: "", valueText: "", mark: .unknown) == unknownText)
        #expect(MetadataDisplayText.shown(displayText: "n.p.", valueText: "", mark: .unknown) == "n.p.")
        #expect(MetadataDisplayText.shown(displayText: "", valueText: "Topeka", mark: .supplied) == "Topeka")
        #expect(MetadataDisplayText.shown(displayText: "", valueText: "FamilySearch", mark: .unknown) == "FamilySearch")
        #expect(MetadataDisplayText.shown(displayText: "[Topeka]", valueText: "Topeka", mark: .supplied) == "[Topeka]")
    }
}
