import AppKit
import Foundation
import SwiftUI
import Testing
@testable import Provenencia

@Suite
@MainActor
struct KindColorsTests {
    private static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua]

    private func expectEqual(_ got: PVKindColors, _ want: PVKindColors, _ label: String) throws {
        for name in Self.appearances {
            let appearance = try #require(NSAppearance(named: name))
            let roles: [(String, Color, Color)] = [
                ("ink", got.ink, want.ink), ("tint", got.tint, want.tint), ("line", got.line, want.line),
                ("chip", got.chip, want.chip), ("band", got.band, want.band),
            ]
            for (role, gotColor, wantColor) in roles {
                #expect(
                    try colorKey(gotColor, in: appearance) == colorKey(wantColor, in: appearance),
                    "\(label) \(role) \(name.rawValue)"
                )
            }
        }
    }

    @Test func everyPrimaryKindHasASet() {
        #expect(
            Set(PVKindColorSet.allCases.map(\.rawValue)) == Set(EvidencePrimaryKind.allCases.map(\.rawValue))
        )
    }

    @Test func eachKindResolvesItsStatics() throws {
        try expectEqual(
            PVKindColors(typeKey: "person"),
            PVKindColors(
                ink: PVColor.subjectPersonInk, tint: PVColor.subjectPersonTint, line: PVColor.subjectPersonLine,
                chip: PVColor.subjectPersonChip, band: PVColor.subjectPersonBand
            ),
            "person"
        )
        try expectEqual(
            PVKindColors(typeKey: "event"),
            PVKindColors(
                ink: PVColor.subjectEventInk, tint: PVColor.subjectEventTint, line: PVColor.subjectEventLine,
                chip: PVColor.subjectEventChip, band: PVColor.subjectEventBand
            ),
            "event"
        )
        try expectEqual(
            PVKindColors(typeKey: "place"),
            PVKindColors(
                ink: PVColor.subjectPlaceInk, tint: PVColor.subjectPlaceTint, line: PVColor.subjectPlaceLine,
                chip: PVColor.subjectPlaceChip, band: PVColor.subjectPlaceBand
            ),
            "place"
        )
        try expectEqual(
            PVKindColors(typeKey: "organization"),
            PVKindColors(
                ink: PVColor.subjectOrganizationInk, tint: PVColor.subjectOrganizationTint,
                line: PVColor.subjectOrganizationLine, chip: PVColor.subjectOrganizationChip,
                band: PVColor.subjectOrganizationBand
            ),
            "organization"
        )
    }

    @Test func typeKeysWithoutASetAreNeutral() throws {
        for key in ["source", "relationship", ""] {
            try expectEqual(PVKindColors(typeKey: key), .neutral, key)
        }
    }
}
