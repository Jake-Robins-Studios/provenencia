import Foundation

/// The palette tool armed on the Evidence graph: at most one. Place and Connect
/// are the cite tools; Select writes nothing. A Shift-drag on empty canvas
/// draws the same rectangle without arming it; the pointer reads Shift at the press.
enum EvidenceGraphTool: Hashable {
    /// Place armed for one kind: a click on the empty canvas opens its create sheet.
    case place(EvidencePrimaryKind)
    /// Connect armed. `origin` is the first card picked, once there is one.
    case connect(origin: String?)
    /// Select armed: an empty-canvas drag draws a rectangle, and its release disarms it.
    case select

    var placingKind: EvidencePrimaryKind? {
        if case .place(let kind) = self { return kind }
        return nil
    }

    var connectOrigin: String? {
        if case .connect(let origin) = self { return origin }
        return nil
    }

    /// Place or Connect: the tools that cite, and that need an Artifact.
    var isCiteTool: Bool {
        switch self {
        case .place, .connect: true
        case .select: false
        }
    }

    /// The tool's name on the toolbar and in VoiceOver.
    var title: LocalizedStringResource {
        switch self {
        case .place(let kind): kind.descriptor.copy.graphTool
        case .connect: L10n.EvidenceGraph.toolConnect
        case .select: L10n.EvidenceGraph.toolSelect
        }
    }

    /// The toolbar's items in drawn order: a Place per kind, then Connect, then Select.
    static func paletteOrder(kinds: [EvidencePrimaryKind]) -> [EvidenceGraphTool] {
        kinds.map { .place($0) } + [.connect(origin: nil), .select]
    }

    /// The toolbar item this tool is: Connect with a first card picked is still the Connect item.
    var paletteItem: EvidenceGraphTool {
        if case .connect = self { return .connect(origin: nil) }
        return self
    }

    /// nil when `next` is the tool armed (same place kind, any connect, select); else `next`.
    static func toggling(_ current: EvidenceGraphTool?, to next: EvidenceGraphTool) -> EvidenceGraphTool? {
        switch (current, next) {
        case (.place(let armed)?, .place(let kind)) where armed == kind: nil
        case (.connect?, .connect): nil
        case (.select?, .select): nil
        default: next
        }
    }
}
