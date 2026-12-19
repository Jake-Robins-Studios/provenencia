import Observation
import SwiftUI

/// The hit map of one graph card: its size and the rect of each piece, which
/// ``EvidenceSubjectCardLayout`` and ``EvidenceBridgeCardLayout`` produce as
/// their `hitMap` from the same parts ``EvidenceCardView`` paints.
///
/// Cards are paint-only: AppKit (``GraphCanvasPointerController``) owns every
/// click and routes it through grid-space hit rects. Those rects come
/// from this layout, so a hit target moves with the painted piece it belongs
/// to — wrapped titles, wrapped values, and taller rows included. Coordinates
/// are card-local (origin = the card's top-leading corner, before any drag offset).
struct EvidenceCardLayout: Equatable, Sendable {
    /// Painted card size.
    var size: CGSize
    /// Action id → painted rect of that piece.
    var regions: [String: CGRect]
    /// Saved row's observation id → what VoiceOver reads for it, as the card's row layout built it
    /// (its conflict note included): the one place a row's spoken name is made.
    var spokenRows: [String: String] = [:]

    /// Grid-space frame of the whole card whose top-leading corner sits at `origin`.
    func cardFrame(origin: CGPoint) -> CGRect {
        CGRect(origin: origin, size: size)
    }

    /// Grid-space hit band for a region: full card width, at the
    /// region's painted top and height. `nil` when the region is not painted.
    func band(_ id: String, origin: CGPoint) -> CGRect? {
        guard let rect = regions[id] else { return nil }
        return CGRect(x: origin.x, y: origin.y + rect.minY, width: size.width, height: rect.height)
    }

    /// Grid-space hit for a region, the region itself translated to the card's `origin`.
    /// `nil` when the region is not painted.
    func hit(_ id: String, origin: CGPoint) -> CGRect? {
        regions[id]?.offsetBy(dx: origin.x, dy: origin.y)
    }
}

/// A card's layout, by kind: the one way from an ``EvidenceCanvasCard`` to its
/// laid-out parts. ``EvidenceCardView`` paints it, and its ``hitMap`` is what hit
/// targets, edges and the pointer read.
enum EvidenceCardShape: Equatable, Sendable {
    case subject(EvidenceSubjectCardLayout)
    case bridge(EvidenceBridgeCardLayout)

    @MainActor
    init(card: EvidenceCanvasCard) {
        switch card.placed {
        case .subject(let placed):
            self = .subject(EvidenceSubjectCardLayout(
                placed: placed, connectingFrom: card.state.isConnectingFrom, orders: card.nameOrders,
                cardinalityByKey: card.cardinalityByKey, openRow: card.state.openRow
            ))
        case .bridge(let placed):
            self = .bridge(EvidenceBridgeCardLayout(
                placed: placed, summary: card.text.summary ?? "", orders: card.nameOrders,
                cardinalityByKey: card.cardinalityByKey, openRow: card.state.openRow
            ))
        }
    }

    /// A live card's open row at its place in the card; nil while the card has no open row.
    var openRow: EvidenceCardPlaced<EvidenceCardOpenRowLayout>? {
        switch self {
        case .subject(let layout): layout.openRow
        case .bridge(let layout): layout.openRow
        }
    }

    /// The property rows of the card, in order.
    var rows: [EvidenceCardPlaced<EvidenceCardRowLayout>] {
        switch self {
        case .subject(let layout): layout.rows
        case .bridge(let layout): layout.rows
        }
    }

    @MainActor
    var hitMap: EvidenceCardLayout {
        switch self {
        case .subject(let layout): layout.hitMap
        case .bridge(let layout): layout.hitMap
        }
    }
}

/// Latest hit map per card id for one graph. Hit targets, edges and the connect
/// rubber band read it; a card whose view is not built yet has none, and no
/// target, edge or rubber band touches it.
@MainActor
@Observable
final class EvidenceCardLayoutStore {
    private(set) var layouts: [String: EvidenceCardLayout] = [:]

    func layout(for cardID: String) -> EvidenceCardLayout? {
        layouts[cardID]
    }

    func record(_ layout: EvidenceCardLayout, for cardID: String) {
        guard layouts[cardID] != layout else { return }
        layouts[cardID] = layout
    }

    /// Drops layouts for cards no longer on the graph.
    func retain(only cardIDs: Set<String>) {
        let stale = layouts.keys.filter { !cardIDs.contains($0) }
        guard !stale.isEmpty else { return }
        for id in stale { layouts[id] = nil }
    }
}
