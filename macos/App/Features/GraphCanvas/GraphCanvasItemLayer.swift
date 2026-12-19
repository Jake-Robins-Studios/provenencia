@preconcurrency import AppKit

/// One item the host draws and the canvas positions in AppKit, such as a card.
///
/// Each item is a ``GraphCanvasItemView`` the host builds with ``makeView``, sized by its
/// `contentSize` plus ``GraphCanvasItemView/paintOutset`` on every side,
/// and a subview of ``GraphCanvasDocumentView`` above the host's base SwiftUI
/// layer. AppKit owns where items are: a drag moves one view's frame. A view is
/// rebuilt only when ``model`` changes, and not while it is live (see
/// ``GraphCanvasItemLayer/live``).
struct GraphCanvasItem {
    let id: String
    /// Grid-space top-leading corner of the item's content.
    var origin: CGPoint
    /// Drawn above every other item (the item being dragged or activated).
    var isRaised: Bool = false
    /// The VoiceOver rotor that lists this item, if any.
    var rotor: GraphCanvasRotorEntry?
    /// Everything the view draws. The view is rebuilt only when this changes
    /// (a live item is rebuilt when it stops being live), so a host can push
    /// every item on any state change.
    var model: any Equatable
    /// Builds the item's view for ``model``: a ``GraphCanvasItemView`` that
    /// paints in `paint()` and calls `invalidatePaint()` when its content
    /// changes. The view is paint plus accessibility; pointer input stays with
    /// ``GraphCanvasPointerController``.
    /// It sizes itself through `init(contentSize:)`.
    var makeView: @MainActor () -> GraphCanvasItemView
}

/// A translucent stand-in the host shows while it waits for the researcher,
/// such as the item a click would create. See ``GraphCanvasItemLayer/preview``.
struct GraphCanvasPreview {
    /// Grid-space top-leading corner of the preview's content.
    var origin: CGPoint
    /// Everything the view draws. The view is rebuilt only when this changes.
    var model: any Equatable
    /// Builds the preview's view for ``model``.
    var makeView: @MainActor () -> GraphCanvasItemView
}

/// The live controls one item hosts over its image: a text input in a card, say.
/// See ``GraphCanvasItemLayer/live``.
struct GraphCanvasLive {
    /// The id of the item that hosts the content.
    var id: String
    /// The controls; the host's ``GraphCanvasLiveContentView``. It fills the
    /// item's content rect and grows with it.
    var content: NSView
    /// The content height while live, when taller than the built height; nil
    /// is the built height.
    var height: CGFloat? = nil
    /// The id of the part (hit target) whose place the controls take among the item's VoiceOver
    /// children, so VoiceOver reads them where the part was. Nil: see ``precedes``.
    var standsIn: String? = nil
    /// When no part named `standsIn` has an element (the layout gave it no region while the controls
    /// are open), the controls come before the first of these parts that has one, else last.
    var precedes: [String] = []
}

/// An item's entry in a document-level VoiceOver rotor.
struct GraphCanvasRotorEntry: Equatable {
    /// The rotor's name ("Cards", say); items sharing it form one rotor.
    var rotor: String
    /// What VoiceOver reads for this item in the rotor.
    var label: String
}

/// Hosts ``GraphCanvasItem``s as AppKit subviews of the canvas document.
@MainActor
final class GraphCanvasItemLayer {
    /// The grid point the document's top-left stands on. Items are pushed at
    /// grid origins and placed at `origin − contentOrigin`; the document view
    /// wires this to its own ``GraphCanvasDocumentView/contentOrigin``.
    var contentOrigin: () -> CGPoint = { .zero }

    /// Tells the live content the visible area changed: a scroll, pan or zoom of the canvas.
    /// `byReveal` is true when the host's own reveal moved the camera, not the researcher.
    func viewportChanged(byReveal: Bool) {
        (live?.content as? GraphCanvasLiveContentView)?.viewportChanged(byReveal: byReveal)
    }

    /// Called when VoiceOver moves to an item through a rotor.
    var onRotorSelect: ((String) -> Void)?

    /// Called when VoiceOver presses a part of an item that is a stop: the item's id, then the hit
    /// target's. The document view wires it to the pointer's own `onItemAction`.
    var onItemAction: ((String, String) -> Void)?

    /// The host's custom VoiceOver actions for the part of an item: the item's id, then the hit
    /// target's (a row's menu items, say). Asked when VoiceOver reads a part's actions.
    var accessibilityActions: (String, String) -> [NSAccessibilityCustomAction] = { _, _ in [] }

    /// Called when the live item leaves and none replaces it: its control held the cursor, so the
    /// document view wires this to take the canvas's keys back.
    var onLiveLeft: (() -> Void)?

    private weak var container: NSView?
    private var views: [String: GraphCanvasItemView] = [:]
    private var models: [String: any Equatable] = [:]
    private var origins: [String: CGPoint] = [:]
    private var dragOffsets: [String: CGSize] = [:]
    /// Item ids in the host's order (bottom to top before raising).
    private var order: [String] = []
    /// Each item's place among the views, bottom to top; see ``stackIndex(of:)``.
    private var stackIndices: [String: Int] = [:]
    /// Item ids bottom to top, as last restacked.
    private var stack: [String] = []
    private var rotorEntries: [String: GraphCanvasRotorEntry] = [:]
    /// The hit targets last published, by item id: the source of every item's VoiceOver children.
    private var hitTargets: [String: GraphCanvasHitTarget] = [:]
    #if DEBUG
    /// How many times an item's VoiceOver children were rebuilt, for the render tests.
    private(set) var elementsApplied = 0
    #endif

    /// The scale every item's layer renders at. The scroll view sets it to the
    /// window's backing scale times the settled zoom past 1x. A first paint can
    /// be cached at 1x before the window's scale is known, so this puts every
    /// layer, even one AppKit reset, back; the new scale changes each view's paint
    /// key, so it repaints at it.
    var contentsScale: CGFloat = 1 {
        didSet {
            for view in views.values + (previewView.map { [$0] } ?? []) {
                guard let layer = view.layer,
                      abs(layer.contentsScale - contentsScale) > GraphCanvasCoordinates.magnificationTolerance
                else { continue }
                layer.contentsScale = contentsScale
                view.needsDisplay = true
            }
        }
    }

    /// The stand-in the host shows while it waits for the researcher (the item
    /// a click would create). It goes through the same build, scale and
    /// placement as an item, but is not one: it has no id, rotor entry or stack
    /// index, `update` never removes it, a drag never moves it, and it sits
    /// below every item, so a card covers it and its frame never lies over one. Its view is rebuilt only when its model changes, so
    /// moving it only moves the frame. Nil removes it.
    var preview: GraphCanvasPreview? {
        didSet { applyPreview(replacing: oldValue) }
    }

    /// The preview's view, for tests.
    private(set) var previewView: GraphCanvasItemView?

    /// The one item that hosts live controls over its image, set by the host
    /// from its own state, as ``preview`` is. Applied on set and after each
    /// ``update(_:)``; nil returns the item to its image.
    ///
    /// While an item is live its view is not rebuilt, whatever model is pushed,
    /// so the controls keep first responder; the latest pushed item is held and
    /// the view is rebuilt from it when live leaves the item, only if its model
    /// differs from the one the view was built from. A view that adopts the new
    /// model (``GraphCanvasItemView/adoptLive(model:)``) repaints in place and
    /// sets its own size, so the layer records the model and leaving live finds
    /// it current; a host of such a view leaves ``GraphCanvasLive/height`` nil. Otherwise a
    /// live item keeps its built width and never goes below its built height
    /// (``GraphCanvasItemView/liveContentSize(height:built:)``). The layer
    /// reports no sizes: the host knows each from that function.
    var live: GraphCanvasLive? {
        didSet { applyLive(replacing: oldValue) }
    }

    /// The latest item pushed with the live item's id, held for the rebuild
    /// when live leaves it.
    private var heldLiveItem: GraphCanvasItem?

    init(container: NSView) {
        self.container = container
    }

    /// Replaces the item set: adds, removes, repositions, and rebuilds the
    /// view of items whose model changed.
    func update(_ items: [GraphCanvasItem]) {
        guard container != nil else { return }
        let ids = Set(items.map(\.id))
        let stack = items.filter { !$0.isRaised }.map(\.id) + items.filter(\.isRaised).map(\.id)
        for (id, view) in views where !ids.contains(id) {
            if live?.id == id { view.removeLive() }
            view.removeFromSuperview()
            views[id] = nil
            models[id] = nil
            if live?.id == id { heldLiveItem = nil }
            origins[id] = nil
            dragOffsets[id] = nil
            rotorEntries[id] = nil
            hitTargets[id] = nil
        }

        for item in items {
            let view: GraphCanvasItemView
            let isNewView: Bool
            let isLive = live?.id == item.id
            if isLive { heldLiveItem = item }
            if let existing = views[item.id] {
                if !isLive, let previous = models[item.id], !item.model.isEqual(to: previous) {
                    view = rebuild(item, replacing: existing, in: stack)
                    isNewView = true
                } else {
                    if isLive, let live, let previous = models[item.id], !item.model.isEqual(to: previous),
                       existing.adoptLive(model: item.model)
                    {
                        models[item.id] = item.model
                        sizeLive(live, view: existing)
                    }
                    view = existing
                    isNewView = false
                }
            } else {
                view = insert(item.makeView(), forID: item.id, in: stack)
                views[item.id] = view
                models[item.id] = item.model
                isNewView = true
            }
            origins[item.id] = item.origin
            rotorEntries[item.id] = item.rotor
            if isLive, isNewView, let live { enter(live, view: view) }
            place(item.id)
            if isNewView { applyElements(item.id) }
        }
        order = items.map(\.id)

        restack(stack)
    }

    /// Where `id` is drawn among the items, 0 at the bottom; nil for an id that
    /// is not an item. Follows the host's order with raised items last, so the
    /// pointer can pick the item drawn on top.
    func stackIndex(of id: String) -> Int? {
        stackIndices[id]
    }

    /// Puts the views in `stack` order (bottom to top), moving only the views
    /// that are out of place: the longest run already in order stays, so a
    /// raised item goes to the top and a lowered one back into place, and an
    /// unchanged order moves nothing.
    private func restack(_ stack: [String]) {
        guard let container else { return }
        self.stack = stack
        stackIndices = Dictionary(uniqueKeysWithValues: stack.enumerated().map { ($1, $0) })
        let desired = stack.compactMap { views[$0] }
        let currentIndex = Dictionary(
            uniqueKeysWithValues: container.subviews.enumerated().map { (ObjectIdentifier($1), $0) }
        )
        let positions = desired.map { currentIndex[ObjectIdentifier($0)] ?? Int.max }
        let stays = Set(Self.longestIncreasingRun(positions))
        for (index, view) in desired.enumerated() where !stays.contains(index) {
            if index > 0 {
                container.addSubview(view, positioned: .above, relativeTo: desired[index - 1])
            } else {
                container.addSubview(view, positioned: .below, relativeTo: desired.count > 1 ? desired[1] : nil)
            }
        }
        settlePreview()
    }

    /// The indices of a longest strictly increasing subsequence of `values`.
    private static func longestIncreasingRun(_ values: [Int]) -> [Int] {
        var tails: [Int] = []
        var previous = [Int?](repeating: nil, count: values.count)
        for (index, value) in values.enumerated() {
            var low = 0
            var high = tails.count
            while low < high {
                let mid = (low + high) / 2
                if values[tails[mid]] < value { low = mid + 1 } else { high = mid }
            }
            if low > 0 { previous[index] = tails[low - 1] }
            if low == tails.count { tails.append(index) } else { tails[low] = index }
        }
        var run: [Int] = []
        var cursor = tails.last
        while let at = cursor {
            run.append(at)
            cursor = previous[at]
        }
        return run
    }

    /// The lowest item view, which the preview sits directly below.
    private var lowestItemView: GraphCanvasItemView? {
        stack.first.flatMap { views[$0] }
    }

    /// Keeps the preview directly below the lowest item view, so cards cover it.
    private func settlePreview() {
        guard let container, let previewView, let lowest = lowestItemView,
              let at = container.subviews.firstIndex(of: lowest),
              at == 0 || container.subviews[at - 1] !== previewView
        else { return }
        container.addSubview(previewView, positioned: .below, relativeTo: lowest)
    }

    /// Builds, moves or removes the preview view for the new ``preview``.
    private func applyPreview(replacing previous: GraphCanvasPreview?) {
        guard let item = preview else {
            previewView?.removeFromSuperview()
            previewView = nil
            return
        }
        if let previewView, let previous, item.model.isEqual(to: previous.model) {
            place(previewView, at: item.origin, offset: .zero)
            return
        }
        previewView?.removeFromSuperview()
        let view = item.makeView()
        if let lowest = lowestItemView {
            container?.addSubview(view, positioned: .below, relativeTo: lowest)
        } else {
            container?.addSubview(view, positioned: .above, relativeTo: nil)
        }
        view.layer?.contentsScale = contentsScale
        previewView = view
        place(view, at: item.origin, offset: .zero)
    }

    /// Hosts, resizes, swaps or removes the live content for the new ``live``.
    private func applyLive(replacing previous: GraphCanvasLive?) {
        // The live controls are among the item's children, so both items' children are built again.
        defer {
            for id in Set([previous?.id, live?.id].compactMap { $0 }) { applyElements(id) }
        }
        if let previous, let live, previous.id == live.id {
            guard let view = views[live.id] else { return }
            if previous.content !== live.content {
                view.removeLive()
                enter(live, view: view)
            } else if previous.height != live.height {
                sizeLive(live, view: view)
            }
            return
        }
        if let previous { leave(previous) }
        if let live, let view = views[live.id] { enter(live, view: view) }
        if previous != nil, live == nil { onLiveLeft?() }
    }

    /// Hosts the content in `view` and sizes it for the live height.
    private func enter(_ live: GraphCanvasLive, view: GraphCanvasItemView) {
        view.hostLive(live.content)
        sizeLive(live, view: view)
    }

    /// Sizes the item's content for the live height.
    private func sizeLive(_ live: GraphCanvasLive, view: GraphCanvasItemView) {
        view.resizeContent(to: GraphCanvasItemView.liveContentSize(
            height: live.height, built: view.builtContentSize
        ))
    }

    /// Replaces `old` with a view built from `item`, in its place among the views.
    private func rebuild(
        _ item: GraphCanvasItem, replacing old: GraphCanvasItemView, in stack: [String]
    ) -> GraphCanvasItemView {
        old.removeFromSuperview()
        let view = insert(item.makeView(), forID: item.id, in: stack)
        views[item.id] = view
        models[item.id] = item.model
        return view
    }

    /// Takes the content off the item, then rebuilds it from the latest pushed
    /// item if its model changed while live, else returns it to its built size.
    private func leave(_ previous: GraphCanvasLive) {
        let held = heldLiveItem
        heldLiveItem = nil
        guard let view = views[previous.id] else { return }
        view.removeLive()
        if let held, let built = models[previous.id], !held.model.isEqual(to: built) {
            _ = rebuild(held, replacing: view, in: stack)
            place(previous.id)
            settlePreview()
        } else {
            view.resizeContent(to: view.builtContentSize)
        }
    }

    /// The live content's own hit-test result at a point in the container's
    /// coordinates, nil when nothing is live or the point is over no control.
    /// The document view lets a click over a live control reach it.
    func liveHitView(atDocumentPoint point: CGPoint) -> NSView? {
        guard let live, let view = views[live.id], let content = view.liveContent,
              let container, view.superview === container
        else { return nil }
        return content.hitTest(view.convert(point, from: container))
    }

    /// Moves items by live drag offsets (a delta, the same in grid and document space). Items missing from
    /// `offsets` return to their pushed origin.
    func applyDragOffsets(_ offsets: [String: CGSize]) {
        let changed = Set(dragOffsets.keys).union(offsets.keys)
        dragOffsets = offsets
        for id in changed {
            place(id)
        }
    }

    /// Places every item again, after the content origin moved.
    func placeAll() {
        for id in views.keys {
            place(id)
        }
        if let previewView, let preview {
            place(previewView, at: preview.origin, offset: .zero)
        }
    }

    /// The hit targets were published: the VoiceOver children of each item whose target was added,
    /// removed or changed follow them. The rest keep their elements.
    func hitTargetsChanged(_ targets: [GraphCanvasHitTarget]) {
        let published = Dictionary(targets.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let changed = Set(published.keys).union(hitTargets.keys).filter { published[$0] != hitTargets[$0] }
        hitTargets = published
        for id in changed { applyElements(id) }
    }

    /// Builds item `id`'s VoiceOver children from its hit target: an element for each region that
    /// has a label, framed from the region and pressing as its trigger does when it is a stop, with
    /// the host's custom actions; and the item's own custom actions, the labelled regions that are
    /// item actions. An item with no target, or none labelled, keeps its default children.
    private func applyElements(_ id: String) {
        #if DEBUG
        elementsApplied += 1
        #endif
        guard let view = views[id] else { return }
        let labelled = (hitTargets[id]?.actions ?? []).filter { $0.accessibilityLabel != nil }
        // An element VoiceOver already holds is kept and told what it reads now.
        let kept = Dictionary(view.accessibilityParts.map { ($0.partID, $0) }, uniquingKeysWith: { first, _ in first })
        let elements = labelled.map { action in
            let rect: () -> CGRect = { [weak self, weak view] in
                guard let self, let view else { return .zero }
                return self.rect(of: action.frame, in: view)
            }
            let press: (() -> Void)? = action.isStop ? { [weak self] in self?.onItemAction?(id, action.id) } : nil
            let actions: () -> [NSAccessibilityCustomAction] = { [weak self] in
                self?.accessibilityActions(id, action.id) ?? []
            }
            if let element = kept[action.id] {
                element.update(label: action.accessibilityLabel ?? "", rectInItem: rect, press: press, actions: actions)
                return element
            }
            return GraphCanvasAccessibilityElement(
                partID: action.id, label: action.accessibilityLabel ?? "", item: view,
                rectInItem: rect, press: press, actions: actions
            )
        }
        let actions = labelled.filter(\.isItemAction).map { action in
            NSAccessibilityCustomAction(name: action.accessibilityLabel ?? "") { [weak self] in
                self?.onItemAction?(id, action.id)
                return true
            }
        }
        view.setAccessibilityElements(elements, actions: actions, standsIn: live?.id == id ? live?.standsIn : nil,
            precedes: live?.id == id ? live?.precedes ?? [] : [])
    }

    /// A grid-space rect in `view`'s own coordinates, where it is now.
    private func rect(of gridRect: CGRect, in view: GraphCanvasItemView) -> CGRect {
        GraphCanvasCoordinates.documentRect(gridRect, origin: contentOrigin())
            .offsetBy(dx: -view.frame.minX, dy: -view.frame.minY)
    }

    /// What VoiceOver's focus is on among the items: the part's element, else the item's view. Nil
    /// when no item holds it.
    var focusedAccessibilityElement: NSObject? {
        for view in views.values {
            switch view.accessibilityFocus {
            case .item?: return view
            case .part(let id)?: return view.accessibilityParts.first { $0.partID == id } ?? view
            case nil: continue
            }
        }
        return nil
    }

    /// The view for an item, for accessibility targets and tests.
    func view(for id: String) -> GraphCanvasItemView? {
        views[id]
    }

    /// Rotor names in the order their first item appears.
    var rotorNames: [String] {
        var names: [String] = []
        for id in order {
            if let rotor = rotorEntries[id]?.rotor, !names.contains(rotor) {
                names.append(rotor)
            }
        }
        return names
    }

    /// Items listed in `rotor`, in host order.
    func rotorItems(named rotor: String) -> [(id: String, label: String)] {
        order.compactMap { id in
            guard let entry = rotorEntries[id], entry.rotor == rotor else { return nil }
            return (id, entry.label)
        }
    }

    /// Adds the item's view (its own layer, ``GraphCanvasItemView``, painted
    /// when built, when its pixel size or appearance changes, or on
    /// `invalidatePaint()`, so a pan or a zoom step composites cached layers)
    /// at the current ``contentsScale``, straight into its place in `stack`:
    /// below the next item already placed, else above the last one before it.
    private func insert(_ view: GraphCanvasItemView, forID id: String, in stack: [String]) -> GraphCanvasItemView {
        if let container, let position = stack.firstIndex(of: id) {
            func placed(_ ids: some Sequence<String>) -> GraphCanvasItemView? {
                ids.lazy.compactMap { self.views[$0] }.first { $0.superview === container }
            }
            if let next = placed(stack[(position + 1)...]) {
                container.addSubview(view, positioned: .below, relativeTo: next)
            } else {
                container.addSubview(view, positioned: .above, relativeTo: placed(stack[..<position].reversed()))
            }
        }
        view.layer?.contentsScale = contentsScale
        return view
    }

    private func place(_ id: String) {
        guard let view = views[id], let origin = origins[id] else { return }
        place(view, at: origin, offset: dragOffsets[id] ?? .zero)
    }

    /// Puts `view` at the grid `origin`, shown relative to the content origin.
    private func place(_ view: GraphCanvasItemView, at origin: CGPoint, offset: CGSize) {
        let document = GraphCanvasCoordinates.documentPoint(origin, origin: contentOrigin())
        view.setFrameOrigin(CGPoint(
            x: document.x + offset.width - GraphCanvasItemView.paintOutset,
            y: document.y + offset.height - GraphCanvasItemView.paintOutset
        ))
    }
}

private extension Equatable {
    func isEqual(to other: any Equatable) -> Bool {
        (other as? Self) == self
    }
}

/// Searches one document-level VoiceOver rotor over ``GraphCanvasItemLayer`` items.
///
/// AppKit calls rotor searches on the main thread; the `@preconcurrency`
/// conformance checks that at runtime.
@MainActor
final class GraphCanvasRotorSearch: NSObject, @preconcurrency NSAccessibilityCustomRotorItemSearchDelegate {
    let name: String
    private weak var layer: GraphCanvasItemLayer?

    init(name: String, layer: GraphCanvasItemLayer) {
        self.name = name
        self.layer = layer
    }

    func rotor(
        _ rotor: NSAccessibilityCustomRotor,
        resultFor searchParameters: NSAccessibilityCustomRotor.SearchParameters
    ) -> NSAccessibilityCustomRotor.ItemResult? {
        result(for: searchParameters)
    }

    func result(for searchParameters: NSAccessibilityCustomRotor.SearchParameters) -> NSAccessibilityCustomRotor.ItemResult? {
        guard let layer else { return nil }
        let query = TextMatch.Query(searchParameters.filterString)
        let items = layer.rotorItems(named: name).filter { query.matches($0.label) }
        guard !items.isEmpty else { return nil }

        let current = searchParameters.currentItem?.targetElement as? NSView
        let currentIndex = items.firstIndex { layer.view(for: $0.id) === current }
        let index: Int
        switch (searchParameters.searchDirection, currentIndex) {
        case (.next, nil): index = 0
        case (.previous, nil): index = items.count - 1
        case (.next, let i?): index = i + 1
        case (.previous, let i?): index = i - 1
        @unknown default: return nil
        }
        guard items.indices.contains(index), let view = layer.view(for: items[index].id) else { return nil }

        let result = NSAccessibilityCustomRotor.ItemResult(targetElement: view)
        result.customLabel = items[index].label
        layer.onRotorSelect?(items[index].id)
        return result
    }
}
