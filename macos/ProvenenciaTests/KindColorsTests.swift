import AppKit
import Foundation
import SwiftUI
import Testing
@testable import Provenencia

@Suite
@MainActor
struct KindColorsTests {
    private static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua]

    private func key(_ color: Color, in appearance: NSAppearance) throws -> String {
        let rgb = try #require(PVPainter.color(color, in: appearance).usingColorSpace(.sRGB))
        return String(format: "%.3f/%.3f/%.3f/%.3f", rgb.redComponent, rgb.greenComponent, rgb.blueComponent, rgb.alphaComponent)
    }

    private func expectEqual(_ got: PVKindColors, _ want: PVKindColors, _ label: String) throws {
        for name in Self.appearances {
            let appearance = try #require(NSAppearance(named: name))
            let roles: [(String, Color, Color)] = [
                ("ink", got.ink, want.ink), ("tint", got.tint, want.tint), ("line", got.line, want.line),
                ("chip", got.chip, want.chip), ("band", got.band, want.band),
            ]
            for (role, gotColor, wantColor) in roles {
                #expect(
                    try key(gotColor, in: appearance) == key(wantColor, in: appearance),
                    "\(label) \(role) \(name.rawValue)"
                )
            }
        }
    }

    private func presentation(_ typeKey: String, role: String = "root", colorSet: String) -> CatalogSubjectTypePresentation {
        catalogSubjectTypePresentation(typeKey, role: role, sort: 0, colorSet: colorSet)
    }

    @Test func eachSetResolvesItsStatics() throws {
        try expectEqual(
            PVKindColorSet.person.colors,
            PVKindColors(
                ink: PVColor.subjectPersonInk, tint: PVColor.subjectPersonTint, line: PVColor.subjectPersonLine,
                chip: PVColor.subjectPersonChip, band: PVColor.subjectPersonBand
            ),
            "person"
        )
        try expectEqual(
            PVKindColorSet.event.colors,
            PVKindColors(
                ink: PVColor.subjectEventInk, tint: PVColor.subjectEventTint, line: PVColor.subjectEventLine,
                chip: PVColor.subjectEventChip, band: PVColor.subjectEventBand
            ),
            "event"
        )
        try expectEqual(
            PVKindColorSet.place.colors,
            PVKindColors(
                ink: PVColor.subjectPlaceInk, tint: PVColor.subjectPlaceTint, line: PVColor.subjectPlaceLine,
                chip: PVColor.subjectPlaceChip, band: PVColor.subjectPlaceBand
            ),
            "place"
        )
        for set in PVKindColorSet.allCases {
            try expectEqual(PropertiesTypeChrome.colors(presentation: presentation(set.rawValue, colorSet: set.rawValue)), set.colors, set.rawValue)
        }
    }

    @Test func unknownSetIsNeutral() throws {
        try expectEqual(PropertiesTypeChrome.colors(presentation: nil), .neutral, "nil")
        try expectEqual(
            PropertiesTypeChrome.colors(presentation: presentation("organization", colorSet: "organization")), .neutral,
            "organization"
        )
        try expectEqual(PropertiesTypeChrome.colors(presentation: presentation("person", colorSet: "")), .neutral, "empty")
    }

    @Test func bridgeAndSourceReadTheirOwnSet() throws {
        let relationship = presentation("relationship", role: "bridge", colorSet: "person")
        let source = presentation("source", role: "reification", colorSet: "person")
        try expectEqual(PropertiesTypeChrome.colors(presentation: relationship), PVKindColorSet.person.colors, "relationship")
        try expectEqual(PropertiesTypeChrome.colors(presentation: source), PVKindColorSet.person.colors, "source")
    }
}
