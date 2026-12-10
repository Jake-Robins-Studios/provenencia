import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasLiveItemHostedTests {
    private final class CardView: GraphCanvasItemView {}

    @MainActor
    private struct Rig {
        let window: NSWindow
        let scroll: GraphCanvasNSScrollView
        let document: GraphCanvasDocumentView
        let content: GraphCanvasLiveContentView
        let input: GraphCanvasInputView
        var items: GraphCanvasItemLayer { document.items }
    }

    private func item(_ id: String, at origin: CGPoint, model: String = "v1") -> GraphCanvasItem {
        GraphCanvasItem(id: id, origin: origin, model: model, makeView: {
            CardView(contentSize: CGSize(width: 220, height: 120))
        })
    }

    /// A document in a scroll view with live item `a` holding one input, and plain item `b`.
    private func rig() -> Rig {
        let scroll = GraphCanvasNSScrollView(frame: CGRect(x: 0, y: 0, width: 800, height: 500))
        scroll.allowsMagnification = true
        scroll.minMagnification = 0.25
        scroll.maxMagnification = 2
        let document = GraphCanvasDocumentView(
            pointer: GraphCanvasPointerController(),
            frame: CGRect(x: 0, y: 0, width: 1_000, height: 600)
        )
        scroll.documentView = document
        let window = hostInBorderlessWindow(nsView: scroll, size: scroll.frame.size)

        let content = GraphCanvasLiveContentView()
        let input = makeCanvasInput(label: "Line 1", width: 196)
        input.frame.origin = CGPoint(x: 12, y: 36)
        content.addSubview(input)
        content.stops = [input.keyView]
        document.items.update([item("a", at: CGPoint(x: 100, y: 100)), item("b", at: CGPoint(x: 400, y: 100))])
        document.items.live = GraphCanvasLive(id: "a", content: content)
        return Rig(window: window, scroll: scroll, document: document, content: content, input: input)
    }

    /// `view`'s center as the document's `hitTest` takes it: in its superview's coordinates.
    private func hitPoint(_ view: NSView, _ rig: Rig, at point: CGPoint? = nil) -> CGPoint {
        let local = point ?? CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        return rig.scroll.contentView.convert(local, from: view)
    }

    @Test(arguments: [CGFloat(1), CGFloat(0.5)])
    func hitTestReturnsALiveControl(magnification: CGFloat) throws {
        let rig = rig()
        rig.scroll.magnification = magnification
        rig.scroll.layoutSubtreeIfNeeded()

        #expect(rig.document.hitTest(hitPoint(rig.input.keyView, rig)) === rig.input.keyView)
        // The live content's background, clear of the input, belongs to the document.
        let background = hitPoint(rig.content, rig, at: CGPoint(x: 4, y: 4))
        #expect(rig.document.hitTest(background) === rig.document)
        let other = try #require(rig.items.view(for: "b"))
        #expect(rig.document.hitTest(hitPoint(other, rig)) === rig.document)
    }

    @Test func aModelChangeKeepsTheInputFocused() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.input.keyView)
        let before = rig.window.firstResponder
        #expect(rig.input.state.isFocused)

        rig.items.update([item("a", at: CGPoint(x: 100, y: 100), model: "v2"), item("b", at: CGPoint(x: 400, y: 100))])
        #expect(rig.window.firstResponder === before)
        #expect(rig.input.state.isFocused)
        #expect(rig.input.keyView.window === rig.window)
    }

    @Test func typeThenEscapeLeavesLive() throws {
        let rig = rig()
        let view = try #require(rig.items.view(for: "a"))
        rig.input.onCommand = { [items = rig.items] command in
            if command == .cancel { items.live = nil }
        }
        rig.window.makeFirstResponder(rig.input.keyView)
        typeText("abc", in: rig.window)
        #expect(rig.input.text == "abc")

        pressKey(.escape, in: rig.window)
        #expect(view.subviews.isEmpty)
        let responder = rig.window.firstResponder as? NSView
        #expect(responder == nil || !responder!.isDescendant(of: view))
    }

    // MARK: A live item adopts a new model

    /// A card view that takes a new model while live: "tall" is 200 pt high, anything else 120.
    private final class AdoptingView: GraphCanvasItemView {
        private(set) var adopted: [String] = []

        override func adoptLive(model: any Equatable) -> Bool {
            guard let text = model as? String else { return false }
            adopted.append(text)
            adopt(contentSize: CGSize(width: 220, height: text == "tall" ? 200 : 120))
            return true
        }
    }

    private func adoptingItem(model: String) -> GraphCanvasItem {
        GraphCanvasItem(id: "a", origin: CGPoint(x: 100, y: 100), model: model, makeView: {
            AdoptingView(contentSize: CGSize(width: 220, height: 120))
        })
    }

    /// A document with live item `a` (an `AdoptingView`) holding one focused input.
    private func adoptingRig() throws -> (Rig, AdoptingView) {
        let rig = rig()
        rig.items.live = nil
        rig.items.update([adoptingItem(model: "short")])
        let content = GraphCanvasLiveContentView()
        let input = makeCanvasInput(label: "Line 1", width: 196)
        content.addSubview(input)
        content.stops = [input.keyView]
        rig.items.live = GraphCanvasLive(id: "a", content: content)
        rig.window.makeFirstResponder(input.keyView)
        let view = try #require(rig.items.view(for: "a") as? AdoptingView)
        return (Rig(window: rig.window, scroll: rig.scroll, document: rig.document, content: content, input: input), view)
    }

    @Test func adoptingViewRepaintsAndKeepsFocus() throws {
        let (rig, view) = try adoptingRig()
        let before = rig.window.firstResponder
        rig.items.update([adoptingItem(model: "again")])
        #expect(rig.items.view(for: "a") === view)
        #expect(view.adopted == ["again"])
        #expect(rig.window.firstResponder === before)
        #expect(rig.input.state.isFocused)
    }

    @Test func adoptedSizeGrowsAndShrinks() throws {
        let (rig, view) = try adoptingRig()
        rig.items.update([adoptingItem(model: "tall")])
        #expect(view.contentSize.height == 200)
        #expect(rig.content.frame.height == 200)
        rig.items.update([adoptingItem(model: "short")])
        #expect(view.contentSize.height == 120)
        #expect(rig.content.frame.height == 120)
    }

    @Test func leavingAfterAdoptKeepsTheNewSize() throws {
        let (rig, view) = try adoptingRig()
        rig.items.update([adoptingItem(model: "tall")])
        rig.items.live = nil
        #expect(rig.items.view(for: "a") === view)
        #expect(view.contentSize.height == 200)
        #expect(view.adopted == ["tall"])
    }

    @Test func nonAdoptingViewIsHeld() throws {
        let rig = rig()
        let before = try #require(rig.items.view(for: "a"))
        rig.items.update([item("a", at: CGPoint(x: 100, y: 100), model: "v2"), item("b", at: CGPoint(x: 400, y: 100))])
        #expect(rig.items.view(for: "a") === before)
        rig.items.live = nil
        #expect(rig.items.view(for: "a") !== before)
    }
}
