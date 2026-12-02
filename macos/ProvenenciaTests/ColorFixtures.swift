import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// A color as it paints in `appearance`: sRGB with alpha, to three places, so two colors compare as text.
@MainActor func colorKey(_ color: Color, in appearance: NSAppearance) throws -> String {
    let rgb = try #require(PVPainter.color(color, in: appearance).usingColorSpace(.sRGB))
    return String(format: "%.3f/%.3f/%.3f/%.3f", rgb.redComponent, rgb.greenComponent, rgb.blueComponent, rgb.alphaComponent)
}
