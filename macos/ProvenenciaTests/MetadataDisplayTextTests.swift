import Foundation
import Testing
@testable import Provenencia

@Suite
struct MetadataDisplayTextTests {
    /// One spoken label for a marked value, on a board row and in the Source page's details.
    @Test func aMarkedValueSpeaksItsFieldAndPrintedForm() {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let unknown = catalogMetadataEntry(place, "", mark: .unknown, displayText: "n.p.")
        #expect(
            MetadataDisplayText.spoken(field: place.label, entry: unknown)
                == L10n.Sources.metadataMarkedValueAccessibility(field: place.label, mark: .unknown, value: "n.p.")
        )
        let supplied = catalogMetadataEntry(place, "Topeka", mark: .supplied, displayText: "[Topeka]")
        #expect(
            MetadataDisplayText.spoken(field: place.label, entry: supplied)
                == L10n.Sources.metadataMarkedValueAccessibility(field: place.label, mark: .supplied, value: "[Topeka]")
        )
        #expect(MetadataDisplayText.spoken(field: place.label, entry: catalogMetadataEntry(place, "Topeka")) == nil)
    }
}
