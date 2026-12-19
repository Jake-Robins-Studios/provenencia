import AppKit
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasItemViewTests {
    private final class RedSquareView: GraphCanvasItemView {
        var paints = 0

        override func paint() {
            paints += 1
            NSColor.red.setFill()
            NSRect(x: 0, y: 0, width: 1, height: 1).fill()
        }
    }

    private func view(contentSize: CGSize = CGSize(width: 40, height: 30)) -> RedSquareView {
        let view = RedSquareView(contentSize: contentSize)
        view.layer?.contentsScale = 1
        return view
    }

    @Test func intrinsicContentSizeIsTheFrameSize() {
        let view = view(contentSize: CGSize(width: 40, height: 30.4))
        #expect(view.intrinsicContentSize == view.frame.size)
    }

    @Test func updateLayerPaintsOncePerCallAndSetsContents() {
        let view = view()
        view.updateLayer()
        #expect(view.paints == 1)
        #expect(view.layer?.contents != nil)
        view.updateLayer()
        #expect(view.paints == 1)
        #expect(view.layer?.contents != nil)
    }

    @Test func updateLayerRepaintsOnlyWhenTheKeyOrTheContentChanges() {
        let view = view()
        view.appearance = NSAppearance(named: .aqua)
        var counts: [Int] = []
        func step(_ change: () -> Void = {}) {
            change()
            view.updateLayer()
            counts.append(view.paints)
            #expect(view.layer?.contents != nil)
        }
        step()
        step()
        step { view.layer?.contentsScale = 2 }
        step { view.invalidatePaint() }
        step { view.appearance = NSAppearance(named: .darkAqua) }
        #expect(counts == [1, 1, 2, 3, 4])
    }

    @Test func renderImageIsScaledAndTheContentOriginIsRed() throws {
        let outset = GraphCanvasItemView.paintOutset
        let image = try #require(view().renderImage(scale: 2))
        #expect(image.width == Int((40 + 2 * outset) * 2))
        #expect(image.height == Int((30 + 2 * outset) * 2))

        let rep = NSBitmapImageRep(cgImage: image)
        let at = Int(outset * 2)
        let color = try #require(rep.colorAt(x: at, y: at))
        #expect(color.redComponent > 0.9)
        #expect(color.greenComponent < 0.1)
        #expect(color.blueComponent < 0.1)
        #expect((rep.colorAt(x: at - 1, y: at - 1)?.alphaComponent ?? 0) < 0.05)
    }

    @Test func emptyContentRendersNothing() {
        #expect(view(contentSize: .zero).renderImage(scale: 2) == nil)
    }

    @Test func sizeIsTheContentPlusTheOutsetOnEverySide() throws {
        let outset = GraphCanvasItemView.paintOutset
        let view = view()
        #expect(view.intrinsicContentSize == NSSize(width: 40 + 2 * outset, height: 30 + 2 * outset))
        #expect(view.frame.size == view.intrinsicContentSize)

        let image = try #require(view.renderImage(scale: 1))
        let pixel = try #require(NSBitmapImageRep(cgImage: image).colorAt(x: Int(outset), y: Int(outset)))
        #expect(pixel.redComponent > 0.9)
        #expect(pixel.greenComponent < 0.1)
    }

    private final class ShadowSquareView: GraphCanvasItemView {
        override func paint() {
            let shadow = NSShadow()
            shadow.shadowOffset = NSSize(width: 0, height: -4)
            shadow.shadowBlurRadius = 0
            shadow.shadowColor = .black
            shadow.set()
            NSColor.red.setFill()
            NSRect(x: 10, y: 10, width: 10, height: 10).fill()
        }
    }

    private final class LineView: GraphCanvasItemView {
        override func paint() {
            NSColor.black.setFill()
            NSRect(x: 0, y: 20, width: 40, height: 1).fill()
        }
    }

    @Test(arguments: [CGFloat(1), CGFloat(2)])
    func shadowOffsetKeepsItsPointSizeAtAnyScale(scale: CGFloat) throws {
        let outset = GraphCanvasItemView.paintOutset
        let view = ShadowSquareView(contentSize: CGSize(width: 40, height: 40))
        let image = try #require(view.renderImage(scale: scale))
        let rep = NSBitmapImageRep(cgImage: image)
        let column = Int((15 + outset) * scale)
        var lowest = -1
        for y in 0..<rep.pixelsHigh where (rep.colorAt(x: column, y: y)?.alphaComponent ?? 0) > 0.5 {
            lowest = y
        }
        // The square ends at y = 20; its shadow ends 4 pt below.
        #expect(CGFloat(lowest + 1) / scale == 24 + outset)
    }

    @Test func fractionalFrameHeightRoundsUpAndLineStaysCrisp() throws {
        let outset = GraphCanvasItemView.paintOutset
        let view = LineView(contentSize: CGSize(width: 40, height: 30.4))
        #expect(view.bounds.height == ceil(30.4 + 2 * outset))
        let image = try #require(view.renderImage(scale: 1))
        let rep = NSBitmapImageRep(cgImage: image)
        let line = 20 + Int(outset)
        func alpha(_ y: Int) -> CGFloat { rep.colorAt(x: Int(outset) + 5, y: y)?.alphaComponent ?? 0 }
        #expect(alpha(line) > 250.0 / 255)
        #expect(alpha(line - 1) < 5.0 / 255)
        #expect(alpha(line + 1) < 5.0 / 255)
    }

    // MARK: Live controls

    /// A subview that counts how often it is asked to draw.
    private final class DrawCounter: NSView {
        var draws = 0
        override func draw(_ dirtyRect: NSRect) { draws += 1 }
    }

    @Test func liveContentSizeKeepsWidthAndBuiltHeight() {
        let built = CGSize(width: 100, height: 80)
        #expect(GraphCanvasItemView.liveContentSize(height: 140, built: built) == CGSize(width: 100, height: 140))
        #expect(GraphCanvasItemView.liveContentSize(height: 60, built: built) == CGSize(width: 100, height: 80))
        #expect(GraphCanvasItemView.liveContentSize(height: nil, built: built) == CGSize(width: 100, height: 80))
    }

    @Test func resizeKeepsTheTopLeft() {
        let outset = GraphCanvasItemView.paintOutset
        let view = view(contentSize: CGSize(width: 100, height: 80))
        view.setFrameOrigin(CGPoint(x: 10, y: 10))
        view.updateLayer()
        let paints = view.paints

        view.resizeContent(to: CGSize(width: 100, height: 140))
        view.updateLayer()
        #expect(view.frame.origin == CGPoint(x: 10, y: 10))
        #expect(view.frame.size == CGSize(width: 100 + 2 * outset, height: 140 + 2 * outset))
        #expect(view.contentSize == CGSize(width: 100, height: 140))
        #expect(view.builtContentSize == CGSize(width: 100, height: 80))
        #expect(view.paints == paints + 1)
    }

    @Test func hostLiveAddsTheContentAtTheContentFrame() {
        let outset = GraphCanvasItemView.paintOutset
        let view = view(contentSize: CGSize(width: 100, height: 80))
        let content = NSView()
        view.hostLive(content)
        #expect(view.isLive)
        #expect(content.superview === view)
        #expect(content.frame == CGRect(x: outset, y: outset, width: 100, height: 80))

        view.resizeContent(to: CGSize(width: 100, height: 140))
        #expect(content.frame == CGRect(x: outset, y: outset, width: 100, height: 140))

        view.removeLive()
        #expect(!view.isLive)
        #expect(content.superview == nil)
    }

    @Test func liveControlsAreNotInTheImage() {
        let view = view()
        let counter = DrawCounter(frame: CGRect(x: 24, y: 24, width: 10, height: 10))
        view.hostLive(counter)
        _ = view.renderImage(scale: 1)
        #expect(counter.draws == 0)
    }

    /// T-12 (D-13): the accessibility focus marks the item or one of its parts, never both.
    @Test func accessibilityFocusMarksOneElement() {
        let item = view()
        let a = GraphCanvasAccessibilityElement(
            partID: "a", label: "Alpha", item: item, rectInItem: { CGRect(x: 0, y: 0, width: 10, height: 10) }, press: {}
        )
        let b = GraphCanvasAccessibilityElement(
            partID: "b", label: "Beta", item: item, rectInItem: { CGRect(x: 0, y: 10, width: 10, height: 10) }, press: nil
        )
        item.setAccessibilityElements([a, b], actions: [])
        #expect(!item.isAccessibilityFocused() && !a.isAccessibilityFocused() && !b.isAccessibilityFocused())

        item.accessibilityFocus = .item
        #expect(item.isAccessibilityFocused())
        #expect(!a.isAccessibilityFocused())

        item.accessibilityFocus = .part("a")
        #expect(!item.isAccessibilityFocused())
        #expect(a.isAccessibilityFocused() && !b.isAccessibilityFocused())

        item.accessibilityFocus = nil
        #expect(!a.isAccessibilityFocused() && !b.isAccessibilityFocused())

        item.accessibilityFocus = .part("b")
        // Rebuilt elements mark the same part again.
        let again = GraphCanvasAccessibilityElement(
            partID: "b", label: "Beta", item: item, rectInItem: { .zero }, press: nil
        )
        item.setAccessibilityElements([a, again], actions: [])
        #expect(again.isAccessibilityFocused() && !a.isAccessibilityFocused())
    }

    /// F-2: VoiceOver's focus is posted again only when the focused part's element is a new one.
    @Test func aKeptFocusedElementIsNotAnnouncedAgain() {
        let item = view()
        func element(_ id: String) -> GraphCanvasAccessibilityElement {
            GraphCanvasAccessibilityElement(
                partID: id, label: id, item: item, rectInItem: { .zero }, press: nil
            )
        }
        let a = element("a")
        item.setAccessibilityElements([a], actions: [])
        item.accessibilityFocus = .part("a")
        #expect(item.accessibilityFocusPosts == 1)

        item.setAccessibilityElements([a, element("b")], actions: [])
        #expect(item.accessibilityFocusPosts == 1)

        item.setAccessibilityElements([element("a")], actions: [])
        #expect(item.accessibilityFocusPosts == 2)
    }
}
