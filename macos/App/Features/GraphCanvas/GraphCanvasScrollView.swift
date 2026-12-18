@preconcurrency import AppKit
import Observation
import QuartzCore
import SwiftUI

/// AppKit pan/zoom shell for any graph-style canvas (design note §7.2).
///
/// Product-agnostic tooling: SwiftUI `ScrollView` has no magnification, so
/// hosts compose this bridge with their own document content.
///
/// **Pointer ownership**
/// ``GraphCanvasDocumentView`` owns all canvas mouse sequences (select, drag,
/// place, empty-canvas pan, connect). Hosted SwiftUI is paint-only — update its
/// `rootView` freely; there is no SwiftUI `DragGesture` to cancel.
///
/// **Coordinate seams**
/// - Grid space: what hosts speak — item origins, hit targets, gesture points,
///   base-layer drawing input. Two hosts agree on a grid point whatever the
///   document's size or position.
/// - Document space: the AppKit document view's own coordinates. The document's
///   top-left stands on grid point ``contentOrigin``; the document view converts
///   each mouse event once, and places each item at `origin − contentOrigin`.
/// - Live pointer: AppKit `convert` on the document view
/// - Pure layout / unit tests: ``GraphCanvasCoordinates``
///
/// **Input mapping**
/// - Trackpad (precise scroll): two-finger pan (system default)
/// - Trackpad pinch: zoom (system magnification)
/// - Mouse wheel (line scroll): zoom toward the cursor
/// - Click-drag on empty document: pan (via ``GraphCanvasPointerController``)
struct GraphCanvasScrollView<Content: View>: NSViewRepresentable {
    var contentSize: CGSize
    /// Grid-space point the document's top-left stands on. Moving it shifts the
    /// scroll offset by the same delta so the viewport stays on the same content.
    var contentOrigin: CGPoint = .zero
    /// Stable identity for the document (e.g. source id). Changing it restores
    /// `restoredCamera`, or centers at 1× when that is nil. Keeping it stable
    /// preserves zoom, including when the document grows.
    var contentID: AnyHashable
    /// Applied when `contentID` changes. Nil opens centered at 1×.
    /// A content-size change does not apply this and does not recenter.
    var restoredCamera: GraphCanvasCamera? = nil
    /// Live pan and zoom. Hosts persist this; the scroll view does not.
    var onCameraChange: (GraphCanvasCamera) -> Void = { _ in }
    /// VoiceOver name for the canvas group that holds the items and their rotors.
    var accessibilityLabel: String = ""
    /// The host's answer to a key the canvas has as first responder (Return, Space, Escape, the
    /// arrows, and Tab and Shift-Tab while keyboard navigation is on): true when it used it, else the key goes up the responder chain.
    var onKey: (GraphCanvasKey) -> Bool = { _ in false }
    /// The canvas took or gave up the keys (first responder), with the direction Tab came from.
    var onKeysChanged: (GraphCanvasKeysChange) -> Void = { _ in }
    /// A host's ask that the canvas take the keys, as an arrival from the request's direction. Carried
    /// out when its generation changes; nil asks nothing, and one present as the view mounts is not
    /// carried out.
    var keysRequest: GraphCanvasKeysRequest?
    @ViewBuilder var content: () -> Content

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> GraphCanvasNSScrollView {
        let scrollView = GraphCanvasNSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.allowsMagnification = true
        scrollView.minMagnification = GraphCanvasCamera.minMagnification
        scrollView.maxMagnification = GraphCanvasCamera.maxMagnification
        scrollView.magnification = 1
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.onCameraChange = { [weak coordinator = context.coordinator] camera in
            coordinator?.onCameraChange(camera)
        }

        let coordinator = context.coordinator
        coordinator.onCameraChange = onCameraChange
        coordinator.viewport.scrollView = scrollView
        scrollView.viewport = coordinator.viewport
        coordinator.pointer.viewport = coordinator.viewport

        let document = GraphCanvasDocumentView(
            pointer: coordinator.pointer,
            frame: CGRect(origin: .zero, size: contentSize)
        )
        document.contentOrigin = contentOrigin
        document.onKey = onKey
        document.onKeysChanged = onKeysChanged
        document.setAccessibilityLabel(accessibilityLabel)
        document.installHostingRoot(hostedRoot(context: context, items: document.items, origin: contentOrigin))
        scrollView.documentView = document
        scrollView.items = document.items
        coordinator.documentView = document
        coordinator.installedContentID = contentID
        coordinator.installedContentSize = contentSize
        coordinator.keysGeneration = keysRequest?.generation

        let restored = restoredCamera
        DispatchQueue.main.async {
            scrollView.applyOpeningCamera(restored, contentSize: contentSize)
        }
        return scrollView
    }

    func updateNSView(_ scrollView: GraphCanvasNSScrollView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onCameraChange = onCameraChange
        scrollView.onCameraChange = { [weak coordinator] camera in
            coordinator?.onCameraChange(camera)
        }
        coordinator.viewport.scrollView = scrollView
        scrollView.viewport = coordinator.viewport
        coordinator.pointer.viewport = coordinator.viewport

        let idChanged = coordinator.installedContentID != contentID
        let sizeChanged = coordinator.installedContentSize != contentSize
        let previousOrigin = coordinator.documentView?.contentOrigin ?? contentOrigin
        let originDelta = CGSize(
            width: previousOrigin.x - contentOrigin.x,
            height: previousOrigin.y - contentOrigin.y
        )
        coordinator.installedContentID = contentID
        coordinator.installedContentSize = contentSize

        // The origin is set before the root, so the root and the items are
        // built against the new one. Paint updates every representable pass —
        // safe now that AppKit owns gestures.
        if let document = coordinator.documentView {
            document.contentOrigin = contentOrigin
            document.onKey = onKey
            document.onKeysChanged = onKeysChanged
            document.setAccessibilityLabel(accessibilityLabel)
            document.installHostingRoot(hostedRoot(context: context, items: document.items, origin: contentOrigin))
            if let keysRequest, keysRequest.generation != coordinator.keysGeneration {
                coordinator.keysGeneration = keysRequest.generation
                document.takeKeys(arrival: keysRequest.arrival)
            }
        }

        if sizeChanged {
            coordinator.documentView?.resizeDocument(to: contentSize)
        }
        // Identity change restores that document's camera. Growing the
        // document must not recenter or reset zoom. Moving the origin keeps
        // the same grid point in view.
        if originDelta != .zero, !idChanged {
            Self.shiftVisibleOrigin(in: scrollView, by: originDelta, contentSize: contentSize)
        }
        if idChanged {
            scrollView.applyOpeningCamera(restoredCamera, contentSize: contentSize)
        }
    }

    private func hostedRoot(context: Context, items: GraphCanvasItemLayer, origin: CGPoint) -> AnyView {
        AnyView(
            content()
                .environment(\.graphCanvasContentOrigin, origin)
                .environment(\.graphCanvasViewport, context.coordinator.viewport)
                .environment(\.graphCanvasPointer, context.coordinator.pointer)
                .environment(\.graphCanvasItems, items)
                .allowsHitTesting(false)
        )
    }

    /// Keeps the same grid point in view when the document's origin moves.
    private static func shiftVisibleOrigin(
        in scrollView: NSScrollView,
        by delta: CGSize,
        contentSize: CGSize
    ) {
        let clip = scrollView.contentView
        let origin = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: CGPoint(
                x: clip.bounds.origin.x + delta.width,
                y: clip.bounds.origin.y + delta.height
            ),
            documentSize: contentSize,
            visibleSize: clip.bounds.size
        )
        scrollView.scrollClip(to: origin)
    }

    final class Coordinator {
        var documentView: GraphCanvasDocumentView?
        var installedContentID: AnyHashable?
        var installedContentSize: CGSize?
        /// The generation of the last keys request carried out (or present at the mount).
        var keysGeneration: Int?
        var onCameraChange: (GraphCanvasCamera) -> Void = { _ in }
        let viewport: GraphCanvasViewportController
        let pointer: GraphCanvasPointerController

        @MainActor
        init() {
            viewport = GraphCanvasViewportController()
            pointer = GraphCanvasPointerController()
            pointer.viewport = viewport
        }
    }
}

// MARK: - Mouse wheel zoom

/// `NSScrollView` that zooms on discrete mouse-wheel ticks while leaving
/// trackpad two-finger scrolling as pan.
final class GraphCanvasNSScrollView: NSScrollView {
    weak var viewport: GraphCanvasViewportController?
    var onCameraChange: ((GraphCanvasCamera) -> Void)?
    private var suppressCameraReport = false
    /// The camera the live content last heard of, so it hears only a real change.
    private var lastCamera: GraphCanvasCamera?
    private var isUpdatingMagnificationFloor = false
    /// The item layer whose render scale follows the settled zoom.
    weak var items: GraphCanvasItemLayer?
    /// How long the zoom must hold still before the items re-render at it.
    static let itemScaleSettleDelay: TimeInterval = 0.15
    private var itemScaleSettle: DispatchWorkItem?
    nonisolated(unsafe) private var liveMagnifyEndObserver: Any?

    deinit {
        if let liveMagnifyEndObserver { NotificationCenter.default.removeObserver(liveMagnifyEndObserver) }
    }

    override var magnification: CGFloat {
        didSet {
            guard abs(oldValue - magnification) > GraphCanvasCoordinates.magnificationTolerance else { return }
            scheduleItemContentsScale()
            let value = magnification
            let viewport = viewport
            MainActor.assumeIsolated {
                viewport?.magnification = value
            }
            reportCamera()
        }
    }

    /// Restores `camera`, or centers at 1× when it is nil. Both stay at or above
    /// the magnification that still covers the window.
    func applyOpeningCamera(_ camera: GraphCanvasCamera?, contentSize: CGSize) {
        suppressCameraReport = true
        defer {
            suppressCameraReport = false
            reportCamera()
        }
        let floor = GraphCanvasCoordinates.magnificationThatFills(
            documentSize: contentSize,
            viewportSize: contentView.frame.size
        )
        minMagnification = floor
        magnification = GraphCanvasCoordinates.clampMagnification(camera?.magnification ?? 1, minimum: floor)
        let visible = contentView.bounds.size
        let proposed = camera?.contentOffset ?? CGPoint(
            x: (contentSize.width - visible.width) / 2,
            y: (contentSize.height - visible.height) / 2
        )
        let origin = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: proposed,
            documentSize: contentSize,
            visibleSize: visible
        )
        scrollClip(to: origin)
    }

    override func magnify(with event: NSEvent) {
        viewport?.stopReveal()
        super.magnify(with: event)
    }

    override func reflectScrolledClipView(_ clipView: NSClipView) {
        super.reflectScrolledClipView(clipView)
        reportCamera()
    }

    override func layout() {
        super.layout()
        updateMagnificationFloor()
    }

    /// Raises the zoom-out floor so the document keeps covering the clip.
    /// A larger document lowers the floor again without changing the current zoom.
    private func updateMagnificationFloor() {
        guard !isUpdatingMagnificationFloor, let document = documentView else { return }
        isUpdatingMagnificationFloor = true
        defer { isUpdatingMagnificationFloor = false }

        let floor = GraphCanvasCoordinates.magnificationThatFills(
            documentSize: document.frame.size,
            viewportSize: contentView.frame.size
        )
        if abs(minMagnification - floor) > GraphCanvasCoordinates.magnificationTolerance {
            minMagnification = floor
        }
        guard magnification + GraphCanvasCoordinates.magnificationTolerance < floor else { return }
        let clip = contentView
        let center = clip.convert(CGPoint(x: clip.bounds.midX, y: clip.bounds.midY), to: nil)
        zoom(to: floor, windowLocation: center)
    }

    private func reportCamera() {
        let camera = GraphCanvasCamera(magnification: magnification, contentOffset: documentVisibleRect.origin)
        if camera != lastCamera {
            lastCamera = camera
            items?.viewportChanged(byReveal: viewport?.isRevealing ?? false)
        }
        guard !suppressCameraReport, let onCameraChange else { return }
        onCameraChange(camera)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if liveMagnifyEndObserver == nil {
            liveMagnifyEndObserver = NotificationCenter.default.addObserver(
                forName: NSScrollView.didEndLiveMagnifyNotification,
                object: self,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleItemContentsScale() }
            }
        }
        applyItemContentsScale()
        scheduleItemContentsScale()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        applyItemContentsScale()
        scheduleItemContentsScale()
    }

    /// Applies the items' render scale once the zoom has held still for
    /// ``itemScaleSettleDelay``. A pinch, a wheel step and the spring-back all
    /// change `magnification`, and the end of a pinch is not a reliable event,
    /// so each change restarts a timer instead of waiting for an end. A live
    /// pinch does not call the `magnification` setter, so its end comes from
    /// `NSScrollView.didEndLiveMagnifyNotification`; wheel steps and the
    /// spring-back come through the setter. Every
    /// zoom source and a backing change share this one settle path, and it
    /// runs after AppKit's own backing-scale update.
    private func scheduleItemContentsScale() {
        itemScaleSettle?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                self?.applyItemContentsScale()
            }
        }
        itemScaleSettle = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.itemScaleSettleDelay, execute: work)
    }

    /// Sets the items' render scale at once. A window or backing-scale change
    /// calls this and then ``scheduleItemContentsScale()``, so a layer AppKit
    /// resets after this call is put back when the timer fires.
    private func applyItemContentsScale() {
        guard let window else { return }
        items?.contentsScale = GraphCanvasCoordinates.itemContentsScale(
            backingScale: window.backingScaleFactor,
            magnification: magnification
        )
    }

    override func scrollWheel(with event: NSEvent) {
        viewport?.stopReveal()
        if Self.isTrackpadOrMagicMouseScroll(event) {
            super.scrollWheel(with: event)
            return
        }
        guard allowsMagnification, documentView != nil else {
            super.scrollWheel(with: event)
            return
        }
        let sensitivity: CGFloat = 0.08
        let factor = exp(event.scrollingDeltaY * sensitivity)
        let target = GraphCanvasCoordinates.clampMagnification(
            magnification * factor,
            minimum: minMagnification
        )
        guard abs(target - magnification) > GraphCanvasCoordinates.magnificationTolerance else { return }
        zoom(to: target, windowLocation: event.locationInWindow)
    }

    /// Zooms so the document point under `windowLocation` stays under the cursor.
    func zoom(to newMagnification: CGFloat, windowLocation: CGPoint) {
        viewport?.stopReveal()
        guard documentView != nil else {
            magnification = newMagnification
            return
        }
        let oldMag = magnification
        let newMag = GraphCanvasCoordinates.clampMagnification(
            newMagnification,
            minimum: minMagnification
        )
        guard abs(newMag - oldMag) > GraphCanvasCoordinates.magnificationTolerance else { return }

        let clip = contentView
        let anchor = clip.convert(windowLocation, from: nil)

        magnification = newMag

        let after = clip.convert(windowLocation, from: nil)
        var origin = clip.bounds.origin
        origin.x -= after.x - anchor.x
        origin.y -= after.y - anchor.y

        let visible = clip.bounds.size
        let docSize = documentView?.frame.size ?? .zero
        origin = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: origin,
            documentSize: docSize,
            visibleSize: visible
        )

        scrollClip(to: origin)
    }

    static func isTrackpadOrMagicMouseScroll(_ event: NSEvent) -> Bool {
        GraphCanvasScrollInput.isTrackpadStyleScroll(
            hasPreciseScrollingDeltas: event.hasPreciseScrollingDeltas,
            hasPhase: event.phase != [],
            hasMomentumPhase: event.momentumPhase != []
        )
    }
}

// MARK: - Viewport bridge

/// Bridges pan deltas into the hosting `NSScrollView`.
@MainActor
@Observable
final class GraphCanvasViewportController {
    weak var scrollView: NSScrollView?
    /// Live `NSScrollView` magnification. Grid fade and screen-space strokes read this.
    var magnification: CGFloat = 1

    /// Pans by a delta measured in **window / view** points (Y down).
    /// Divides by magnification so one screen pixel of drag moves one screen
    /// pixel of content.
    func panByViewDelta(_ delta: CGSize) {
        guard let scrollView, let document = scrollView.documentView else { return }
        stopReveal()
        let mag = max(scrollView.magnification, GraphCanvasCoordinates.minimumMagnification)
        let clip = scrollView.contentView
        var origin = clip.bounds.origin
        origin.x -= delta.width / mag
        origin.y -= delta.height / mag

        origin = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: origin,
            documentSize: document.frame.size,
            visibleSize: clip.bounds.size
        )

        scrollView.scrollClip(to: origin)
    }

    /// Scrolls so the grid point is at the center of the visible area, keeping the
    /// magnification. Deferred one main-queue turn, so it runs after the mount's deferred
    /// opening camera and once the view has a frame.
    func center(onGridPoint grid: CGPoint) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.centerNow(onGridPoint: grid) }
        }
    }

    /// Whether the system asks for less motion; a reveal then jumps. A test sets its own.
    @ObservationIgnored var reducesMotion: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    /// The seconds the next reveal animates over: none with Reduce Motion on.
    var revealDuration: TimeInterval { reducesMotion() ? 0 : PVMotion.durationReveal }
    /// The clock a reveal's frames read, in seconds; a test holds it still to keep a reveal running.
    @ObservationIgnored var clock: () -> CFTimeInterval = CACurrentMediaTime
    /// Whether a reveal is still moving the camera.
    var isRevealing: Bool { revealTimer != nil }
    @ObservationIgnored private var revealTimer: Timer?

    /// Where a running reveal starts and ends, and when it began.
    private struct RevealMotion {
        let startMagnification: CGFloat
        let finalMagnification: CGFloat
        let startOrigin: CGPoint
        let finalOrigin: CGPoint
        let zooms: Bool
        let began: CFTimeInterval
        let duration: TimeInterval
    }

    @ObservationIgnored private var revealMotion: RevealMotion?

    /// Brings a grid rectangle into view at `magnification`: sets the zoom only when it differs,
    /// then scrolls the least distance that shows the rectangle and `margin` around it (not at
    /// all when it is already in view). The host sizes the rectangle to everything it wants seen.
    /// Zoom and scroll move together over ``revealDuration`` (ease in and out), and a second
    /// reveal replaces one still moving; the camera report at the end holds the final camera.
    func reveal(gridRect: CGRect, margin: CGFloat, magnification target: CGFloat) {
        guard let scrollView, let document = scrollView.documentView as? GraphCanvasDocumentView else { return }
        stopReveal()
        let clip = scrollView.contentView
        let startMagnification = scrollView.magnification
        let startOrigin = clip.bounds.origin
        let finalMagnification = GraphCanvasCoordinates.clampMagnification(target, minimum: scrollView.minMagnification)
        let zooms = abs(startMagnification - finalMagnification) > GraphCanvasCoordinates.magnificationTolerance
        let magnification = zooms ? finalMagnification : startMagnification
        let startVisible = CGSize(
            width: clip.frame.width / max(startMagnification, GraphCanvasCoordinates.minimumMagnification),
            height: clip.frame.height / max(startMagnification, GraphCanvasCoordinates.minimumMagnification)
        )
        let visible = CGSize(
            width: clip.frame.width / max(magnification, GraphCanvasCoordinates.minimumMagnification),
            height: clip.frame.height / max(magnification, GraphCanvasCoordinates.minimumMagnification)
        )
        // A zoom keeps the middle of the view where it is, so the scroll is measured from there.
        let zoomedOrigin = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: CGPoint(
                x: startOrigin.x + (startVisible.width - visible.width) / 2,
                y: startOrigin.y + (startVisible.height - visible.height) / 2
            ),
            documentSize: document.frame.size,
            visibleSize: visible
        )
        let finalOrigin = GraphCanvasCoordinates.contentOffset(
            revealing: GraphCanvasCoordinates.documentRect(gridRect, origin: document.contentOrigin),
            margin: margin,
            currentOrigin: zoomedOrigin,
            visibleSize: visible,
            documentSize: document.frame.size
        )
        let motion = RevealMotion(
            startMagnification: startMagnification, finalMagnification: magnification,
            startOrigin: startOrigin, finalOrigin: finalOrigin, zooms: zooms,
            began: clock(), duration: revealDuration
        )
        guard motion.duration > 0, zooms || finalOrigin != startOrigin else {
            applyReveal(motion, progress: 1)
            return
        }
        revealMotion = motion
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.revealFrame() }
        }
        RunLoop.main.add(timer, forMode: .common)
        revealTimer = timer
    }

    /// One step of the running reveal; the last one ends it and tells the items once more.
    private func revealFrame() {
        guard let motion = revealMotion else { return }
        let time = min(1, (clock() - motion.began) / motion.duration)
        applyReveal(motion, progress: CGFloat(PVMotion.easeInOutProgress(time)))
        if time >= 1 {
            stopReveal()
            (scrollView as? GraphCanvasNSScrollView)?.items?.viewportChanged(byReveal: true)
        }
    }

    private func applyReveal(_ motion: RevealMotion, progress: CGFloat) {
        guard let scrollView else { return }
        if motion.zooms {
            scrollView.magnification = motion.startMagnification
                + (motion.finalMagnification - motion.startMagnification) * progress
        }
        let origin = CGPoint(
            x: motion.startOrigin.x + (motion.finalOrigin.x - motion.startOrigin.x) * progress,
            y: motion.startOrigin.y + (motion.finalOrigin.y - motion.startOrigin.y) * progress
        )
        if origin != scrollView.contentView.bounds.origin { scrollView.scrollClip(to: origin) }
    }

    /// Ends a running reveal where it is; a researcher's own move calls this first.
    func stopReveal() {
        revealTimer?.invalidate()
        revealTimer = nil
        revealMotion = nil
    }

    private func centerNow(onGridPoint grid: CGPoint) {
        guard let scrollView, let document = scrollView.documentView as? GraphCanvasDocumentView else { return }
        stopReveal()
        let clip = scrollView.contentView
        let origin = GraphCanvasCoordinates.contentOffset(
            centering: GraphCanvasCoordinates.documentPoint(grid, origin: document.contentOrigin),
            visibleSize: clip.frame.size,
            contentSize: document.frame.size,
            magnification: scrollView.magnification
        )
        scrollView.scrollClip(to: origin)
    }
}

private struct GraphCanvasViewportKey: EnvironmentKey {
    static let defaultValue: GraphCanvasViewportController? = nil
}

private struct GraphCanvasPointerKey: EnvironmentKey {
    static let defaultValue: GraphCanvasPointerController? = nil
}

private struct GraphCanvasContentOriginKey: EnvironmentKey {
    static let defaultValue: CGPoint = .zero
}

private struct GraphCanvasItemsKey: EnvironmentKey {
    static let defaultValue: GraphCanvasItemLayer? = nil
}

extension EnvironmentValues {
    var graphCanvasViewport: GraphCanvasViewportController? {
        get { self[GraphCanvasViewportKey.self] }
        set { self[GraphCanvasViewportKey.self] = newValue }
    }

    var graphCanvasPointer: GraphCanvasPointerController? {
        get { self[GraphCanvasPointerKey.self] }
        set { self[GraphCanvasPointerKey.self] = newValue }
    }

    /// The grid point the canvas document's top-left stands on. The host's base
    /// view draws grid-space input at `grid − origin`
    /// (``GraphCanvasCoordinates/documentRect(_:origin:)``).
    var graphCanvasContentOrigin: CGPoint {
        get { self[GraphCanvasContentOriginKey.self] }
        set { self[GraphCanvasContentOriginKey.self] = newValue }
    }

    /// The canvas item layer, so the host's base view can push its items.
    var graphCanvasItems: GraphCanvasItemLayer? {
        get { self[GraphCanvasItemsKey.self] }
        set { self[GraphCanvasItemsKey.self] = newValue }
    }
}

private extension NSScrollView {
    /// Scrolls the clip to `origin` and reflects it, so the scrollers and the reported camera follow.
    func scrollClip(to origin: CGPoint) {
        contentView.scroll(to: origin)
        reflectScrolledClipView(contentView)
    }
}
