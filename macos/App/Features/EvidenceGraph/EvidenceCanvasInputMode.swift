import SwiftUI

/// Exclusive pointer policy for the Evidence graph document (canvas health refactor).
enum EvidenceCanvasInputMode: Equatable {
    case idle
    case placing(EvidencePrimaryKind)
    case connecting
    /// Select armed or Shift held: an empty-canvas drag draws a rectangle.
    case selecting
}

extension EvidenceGraphModel {
    /// Idle when no tool is armed (or while a create/edit dialog is open).
    var inputMode: EvidenceCanvasInputMode {
        guard sheet == nil else { return .idle }
        switch tool {
        case .connect: return .connecting
        case .place(let kind): return .placing(kind)
        case .select: return .selecting
        case nil: return shiftSelectHeld ? .selecting : .idle
        }
    }
}

extension EvidencePrimaryKind {
    /// The kind's mark: the subject mark of its type key (`PVGlyphTests` pins the rule).
    var markKey: PVMarkKey { PVMarkKey(subjectTypeKey: rawValue) ?? .fallback }
}

extension EvidenceBridgeKind {
    var markKey: PVMarkKey { PVMarkKey(subjectTypeKey: rawValue) ?? .fallback }
}
