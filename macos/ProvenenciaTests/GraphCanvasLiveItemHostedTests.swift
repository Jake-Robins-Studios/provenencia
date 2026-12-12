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

    // MARK: Secondary clicks

    /// A mouse event at `documentPoint` of the rig's document.
    private func mouseEvent(_ type: NSEvent.EventType, at documentPoint: CGPoint, modifiers: NSEvent.ModifierFlags, in rig: Rig) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(
            with: type, location: rig.document.convert(documentPoint, to: nil), modifierFlags: modifiers, timestamp: 0,
            windowNumber: rig.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ))
    }

    /// Item `b` is a hit target around `point`; the pointer's reports are collected.
    private func listen(_ rig: Rig, itemAt point: CGPoint) -> Reports {
        let reports = Reports()
        rig.document.pointer.hitTargets = [
            GraphCanvasHitTarget(
                id: "b", frame: CGRect(x: point.x - 50, y: point.y - 50, width: 100, height: 100), acceptsConnect: true
            ),
        ]
        rig.document.pointer.onSecondaryClick = { reports.clicks.append($0) }
        rig.document.pointer.onSelect = { reports.selected.append($0) }
        return reports
    }

    private final class Reports {
        var clicks: [GraphCanvasSecondaryClick] = []
        var selected: [String] = []
    }

    @Test func controlClickReportsAndNeverPresses() throws {
        let rig = rig()
        let point = CGPoint(x: 450, y: 150)
        let reports = listen(rig, itemAt: point)
        rig.window.makeFirstResponder(nil)

        let down = try mouseEvent(.leftMouseDown, at: point, modifiers: .control, in: rig)
        let up = try mouseEvent(.leftMouseUp, at: point, modifiers: .control, in: rig)
        rig.document.mouseDown(with: down)
        rig.document.mouseUp(with: up)

        #expect(reports.clicks.map(\.itemID) == ["b"])
        #expect(reports.selected.isEmpty)
        #expect(rig.window.firstResponder !== rig.document)
    }

    @Test func rightClickReportsAtTheScrollViewPoint() throws {
        let rig = rig()
        let point = CGPoint(x: 450, y: 150)
        let reports = listen(rig, itemAt: point)

        let event = try mouseEvent(.rightMouseDown, at: point, modifiers: [], in: rig)
        rig.document.rightMouseDown(with: event)

        #expect(reports.clicks.map(\.itemID) == ["b"])
        let inScroll = rig.scroll.convert(event.locationInWindow, from: nil)
        #expect(reports.clicks.first?.viewPoint == CGPoint(x: inScroll.x, y: rig.scroll.isFlipped ? inScroll.y : rig.scroll.bounds.height - inScroll.y))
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
