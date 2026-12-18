import AppKit

/// Base class of every ``GraphCanvasItem`` view.
///
/// A subclass draws in ``paint()``. The view is its own layer and shows an
/// image of that paint. ``updateLayer()`` runs on every pan and zoom step, so it
/// reuses the last image and paints again only when the pixel size at the
/// layer's `contentsScale` or the appearance changed, or after
/// ``invalidatePaint()``. A subclass whose content changed calls
/// ``invalidatePaint()``; `needsDisplay` alone shows the last image again.
///
/// The view is its content plus ``paintOutset`` on every side, so shadows and
/// halos that paint outside the content are not clipped. ``paint()`` draws in
/// content coordinates: (0, 0) is the content's top-left, not the view's.
class GraphCanvasItemView: NSView {
    /// Transparent margin around the content on every side.
    static let paintOutset: CGFloat = 24

    /// The size of the content, without the margin. It is ``builtContentSize``
    /// until ``resizeContent(to:)`` grows a live item.
    private(set) var contentSize: CGSize

    /// The content size the view was built with, or last adopted with
    /// (``adopt(contentSize:)``); what a live item returns to.
    private(set) var builtContentSize: CGSize

    /// The live controls the item hosts over its image, if any. See
    /// ``hostLive(_:)``.
    private(set) var liveContent: NSView?

    /// Whether the item hosts live controls. A subclass leaves out of
    /// ``paint()`` what those controls draw.
    var isLive: Bool { liveContent != nil }

    /// The item's VoiceOver children, one per labelled hit target, in order
    /// (``setAccessibilityElements(_:actions:standsIn:precedes:)``); empty when the item keeps its default.
    var accessibilityParts: [GraphCanvasAccessibilityElement] = []

    /// Where VoiceOver's focus is on this item: the item, or a part by its hit target's id. Setting
    /// it marks that element focused and posts the change; a host sets it from its own focus ring,
    /// so the two cannot disagree. Nil: VoiceOver keeps its own.
    var accessibilityFocus: GraphCanvasAccessibilityFocus? {
        didSet {
            guard accessibilityFocus != oldValue else { return }
            markAccessibilityFocus()
            postAccessibilityFocus()
        }
    }

    /// How many times a focus change was posted to VoiceOver, for tests.
    var accessibilityFocusPosts = 0

    override func isAccessibilityFocused() -> Bool {
        switch accessibilityFocus {
        case .item: true
        case .part: false
        case nil: super.isAccessibilityFocused()
        }
    }

    private struct PaintKey: Equatable {
        var pixelWidth: Int
        var pixelHeight: Int
        var appearance: NSAppearance.Name
        var colorSpace: String?
    }

    private var image: CGImage?
    private var imageKey: PaintKey?

    init(contentSize: CGSize) {
        self.contentSize = contentSize
        self.builtContentSize = contentSize
        super.init(frame: NSRect(origin: .zero, size: Self.frameSize(for: contentSize)))
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    /// The content plus the margin on every side, in whole points.
    static func frameSize(for contentSize: CGSize) -> NSSize {
        NSSize(
            width: ceil(contentSize.width + 2 * paintOutset),
            height: ceil(contentSize.height + 2 * paintOutset)
        )
    }

    @available(*, unavailable)
    override init(frame frameRect: NSRect) {
        fatalError("init(frame:) has not been implemented; use init(contentSize:)")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var wantsUpdateLayer: Bool { true }

    /// The content plus the margin on every side.
    final override var intrinsicContentSize: NSSize {
        Self.frameSize(for: contentSize)
    }

    /// Where live content sits in the view: the content rect, margin in.
    static func liveContentFrame(contentSize: CGSize) -> CGRect {
        CGRect(origin: CGPoint(x: paintOutset, y: paintOutset), size: contentSize)
    }

    /// The content size of a live item: the built width, and `height` when it
    /// is taller than the built height. A live item never shrinks below what it
    /// was built at.
    static func liveContentSize(height: CGFloat?, built: CGSize) -> CGSize {
        CGSize(width: built.width, height: max(built.height, height ?? built.height))
    }

    /// Resizes the content, keeping the view's top-left where it is, and
    /// repaints.
    final func resizeContent(to size: CGSize) {
        guard size != contentSize else { return }
        contentSize = size
        setFrameSize(Self.frameSize(for: size))
        invalidatePaint()
    }

    /// Puts live controls over the item's image, filling the content rect and
    /// following every resize. The image stays under them and is repainted;
    /// the controls are never in it.
    final func hostLive(_ content: NSView) {
        guard liveContent !== content else { return }
        liveContent?.removeFromSuperview()
        content.frame = Self.liveContentFrame(contentSize: contentSize)
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        liveContent = content
        invalidatePaint()
        didHostLive()
    }

    /// Runs at the end of ``hostLive(_:)``: a subclass places its live controls here.
    func didHostLive() {}

    /// Takes a new model while the item is live, as one view: the subclass paints from `model`
    /// and calls ``adopt(contentSize:)`` with the size it now has, then returns true. The
    /// default adopts nothing, and the layer holds the model until live ends, then rebuilds the
    /// view from it. Adopting keeps the view, so the live controls keep first responder.
    func adoptLive(model: any Equatable) -> Bool { false }

    /// The item's content is now `contentSize` and that is its built size: a live item
    /// grows and shrinks with its model, and leaving live finds it current. Repaints.
    final func adopt(contentSize: CGSize) {
        builtContentSize = contentSize
        resizeContent(to: contentSize)
        invalidatePaint()
    }

    /// Takes the live controls off the item and repaints its image.
    final func removeLive() {
        guard let content = liveContent else { return }
        content.removeFromSuperview()
        liveContent = nil
        invalidatePaint()
    }

    /// Draws the item in the current `NSGraphicsContext`, flipped, in content
    /// coordinates: (0, 0) is the content's top-left and `contentSize` its extent.
    func paint() {}

    /// Whole points on both sides, so `bounds` is integral and the image maps
    /// one to one onto pixels at an integer scale.
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(NSSize(width: ceil(newSize.width), height: ceil(newSize.height)))
    }

    /// Keeps `cacheDisplay`, printing and bitmap tests on the same paint.
    final override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current else { return }
        context.saveGraphicsState()
        context.cgContext.translateBy(x: Self.paintOutset, y: Self.paintOutset)
        paint()
        context.restoreGraphicsState()
    }

    /// `cacheDisplay` and printing paint directly through ``draw(_:)`` instead
    /// of sampling the layer's image, so they are exact at any scale. The context
    /// arrives unflipped, so this flips it to the view's coordinates. Live
    /// controls are subviews and are never in the image, so `super` draws nothing.
    final override func displayIgnoringOpacity(_ rect: NSRect, in context: NSGraphicsContext) {
        let cg = context.cgContext
        cg.saveGState()
        cg.translateBy(x: 0, y: bounds.height)
        cg.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
        draw(rect)
        NSGraphicsContext.restoreGraphicsState()
        cg.restoreGState()
    }

    /// The paint, margin included, as an image `scale` pixels per point, top row
    /// first, or nil for empty content. Goes through `cacheDisplay` into a point-sized
    /// bitmap, so AppKit scales shadows and the screen, tests and printing
    /// share one path.
    func renderImage(scale: CGFloat) -> CGImage? {
        guard let size = pixelSize(scale: scale) else { return nil }
        // Tagged with the window's colour space, as the live controls are drawn in, so the image
        // and the controls show the same colours on a wide-colour screen.
        guard let untagged = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: size.width,
            pixelsHigh: size.height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ),
            let rep = untagged.retagging(with: colorSpace)
        else { return nil }
        rep.size = bounds.size
        effectiveAppearance.performAsCurrentDrawingAppearance {
            cacheDisplay(in: bounds, to: rep)
        }
        return rep.cgImage
    }

    /// The colour space the image is made in: the window's, else sRGB.
    private var colorSpace: NSColorSpace {
        window?.colorSpace ?? .sRGB
    }

    /// The image's size in pixels at `scale`; nil for empty content.
    private func pixelSize(scale: CGFloat) -> (width: Int, height: Int)? {
        guard contentSize.width > 0, contentSize.height > 0 else { return nil }
        return (
            max(1, Int((bounds.width * scale).rounded(.up))),
            max(1, Int((bounds.height * scale).rounded(.up)))
        )
    }

    /// Shows the last image, painting a new one only when there is none or the
    /// pixel size or appearance it was made for changed.
    override func updateLayer() {
        guard let layer else { return }
        let key = pixelSize(scale: layer.contentsScale).map {
            PaintKey(
                pixelWidth: $0.width, pixelHeight: $0.height, appearance: effectiveAppearance.name,
                colorSpace: colorSpace.cgColorSpace?.name as String?
            )
        }
        if image == nil || key != imageKey {
            image = renderImage(scale: layer.contentsScale)
            imageKey = image == nil ? nil : key
        }
        layer.contents = image
        layer.contentsGravity = .resize
    }

    /// Drops the image and asks for a repaint. A subclass calls it when the
    /// content it paints changed.
    final func invalidatePaint() {
        image = nil
        imageKey = nil
        needsDisplay = true
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        needsDisplay = true
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsDisplay = true
    }
}
