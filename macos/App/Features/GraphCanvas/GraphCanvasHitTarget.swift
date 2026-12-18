import CoreGraphics
import Foundation

/// The press that runs a nested item action.
enum GraphCanvasActionTrigger: Equatable, Sendable {
    /// A single click (the default).
    case click
    /// A click whose count is 2 or more; a single click only selects the item.
    case doubleClick
    /// Only a secondary click finds it: a click, a double click and the pointer's hover
    /// pass over it, so the item underneath still selects and drags. A host marks a region
    /// that answers a right-click alone.
    case secondaryClick
}

/// Nested clickable region inside an item hit target (an edit pencil).
struct GraphCanvasActionTarget: Equatable, Sendable, Identifiable {
    var id: String
    var frame: CGRect
    /// Tool-tip text shown while the pointer is over this action; nil shows none.
    var help: String? = nil
    /// The press that runs the action.
    var trigger: GraphCanvasActionTrigger = .click
    /// What VoiceOver says for this region. Nil: it is no VoiceOver child of its item.
    var accessibilityLabel: String? = nil
    /// Whether it is one of the item's own VoiceOver actions (a button, not a row with a menu).
    var isItemAction = false
    /// Whether a VoiceOver press runs the action, as a Tab stop does. A region that is not a stop
    /// is read and offers its custom actions only.
    var isStop = true
}

/// A right-click or Control-click on the canvas: the topmost item under the
/// pointer, the action under it, and where it landed.
struct GraphCanvasSecondaryClick: Equatable, Sendable {
    /// The topmost item under the pointer; nil on empty canvas.
    var itemID: String?
    /// The action under the pointer inside that item; nil off any action.
    var actionID: String?
    /// The point in the enclosing scroll view's own top-left coordinates, for a
    /// host that presents something there (not grid space).
    var viewPoint: CGPoint
}

/// Grid-space hit rect for AppKit pointer routing (product-agnostic).
///
/// Among overlapping targets the one drawn on top wins: the highest item stack
/// index, then array order for targets that are not items.
struct GraphCanvasHitTarget: Equatable, Sendable, Identifiable {
    var id: String
    var frame: CGRect
    /// When `false`, connecting mode ignores this target (e.g. decorative items).
    var acceptsConnect: Bool
    /// Grid-space action zones; idle clicks prefer these over select.
    var actions: [GraphCanvasActionTarget] = []
}

/// Tool mode for ``GraphCanvasPointerController`` (product maps its own modes here).
enum GraphCanvasPointerToolMode: Equatable, Sendable {
    case idle
    case placing
    case connecting
    /// Item click, drag, and hover match ``idle``; an empty-canvas drag draws a
    /// selection rectangle instead of panning.
    case selecting
}

/// Pure hit-test / click-vs-drag helpers (unit-tested).
enum GraphCanvasPointerHitTesting {
    /// Movement (points) before a press becomes a drag.
    static let dragThreshold: CGFloat = 4

    /// Topmost target whose frame contains `point`, or `nil` on a miss.
    ///
    /// `stackIndex` is where the item with that id is drawn (higher is on top).
    /// A target with no stack index is base-layer content, under every item;
    /// ties go to the later target in the array.
    static func topmostTarget(
        at point: CGPoint,
        in targets: [GraphCanvasHitTarget],
        stackIndex: (String) -> Int?
    ) -> GraphCanvasHitTarget? {
        var best: (target: GraphCanvasHitTarget, rank: Int)?
        for target in targets where target.frame.contains(point) {
            let rank = stackIndex(target.id) ?? -1
            if best == nil || rank >= best!.rank {
                best = (target, rank)
            }
        }
        return best?.target
    }

    /// First action whose frame contains `point` (topmost action wins).
    static func action(
        at point: CGPoint,
        in target: GraphCanvasHitTarget
    ) -> GraphCanvasActionTarget? {
        for action in target.actions.reversed() {
            if action.frame.contains(point) {
                return action
            }
        }
        return nil
    }

    /// First action a click, a press or the hover can reach: `action(at:in:)` without the
    /// actions only a secondary click finds (`GraphCanvasActionTrigger.secondaryClick`).
    static func clickableAction(
        at point: CGPoint,
        in target: GraphCanvasHitTarget
    ) -> GraphCanvasActionTarget? {
        for action in target.actions.reversed() where action.trigger != .secondaryClick {
            if action.frame.contains(point) {
                return action
            }
        }
        return nil
    }

    /// Ids whose frame overlaps `rect`. A shared edge is not a hit.
    static func idsIntersecting(
        _ rect: CGRect,
        in targets: [GraphCanvasHitTarget]
    ) -> Set<String> {
        Set(targets.filter { $0.frame.intersects(rect) }.map(\.id))
    }

    /// `true` when the pointer has moved at least `threshold` from `start`.
    static func isDrag(
        from start: CGPoint,
        to current: CGPoint,
        threshold: CGFloat = dragThreshold
    ) -> Bool {
        hypot(current.x - start.x, current.y - start.y) >= threshold
    }
}
