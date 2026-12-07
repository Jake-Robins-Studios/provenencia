import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasLiveContentHostedTests {
    private func rig() -> (window: NSWindow, content: GraphCanvasLiveContentView, inputs: [GraphCanvasInputView]) {
        let font = PVFont.nsBody(size: 13)
        let content = GraphCanvasLiveContentView(frame: CGRect(x: 0, y: 0, width: 240, height: 200))
        let inputs = (0..<3).map { index in
            let input = GraphCanvasInputView(
                layout: GraphCanvasInputLayout(width: 200, font: font),
                font: font, text: "", placeholder: "", accessibilityLabel: "Line \(index + 1)"
            )
            input.frame.origin = CGPoint(x: 12, y: 12 + 40 * CGFloat(index))
            content.addSubview(input)
            return input
        }
        content.stops = inputs.map(\.keyView)
        let window = hostInBorderlessWindow(nsView: content, size: content.frame.size)
        return (window, content, inputs)
    }

    /// The index of the stop that has focus (its field editor is first responder).
    private func focused(_ rig: (window: NSWindow, content: GraphCanvasLiveContentView, inputs: [GraphCanvasInputView])) -> Int? {
        let editor = rig.window.firstResponder as? NSText
        return rig.inputs.firstIndex { $0.keyView === editor?.delegate as? NSView }
    }

    @Test func tabCyclesTheStopsAndWraps() {
        let rig = rig()
        rig.content.focus(stopAt: 0)
        #expect(focused(rig) == 0)
        var seen: [Int?] = []
        for _ in 0..<3 {
            pressKey("\t", keyCode: 48, in: rig.window)
            seen.append(focused(rig))
        }
        #expect(seen == [1, 2, 0])
    }

    @Test func tabWithOneStopStaysInTheContent() {
        let font = PVFont.nsBody(size: 13)
        let content = GraphCanvasLiveContentView(frame: CGRect(x: 0, y: 0, width: 240, height: 60))
        let input = GraphCanvasInputView(
            layout: GraphCanvasInputLayout(width: 200, font: font),
            font: font, text: "", placeholder: "", accessibilityLabel: "Only line"
        )
        input.frame.origin = CGPoint(x: 12, y: 12)
        content.addSubview(input)
        content.stops = [input.keyView]
        let window = hostInBorderlessWindow(nsView: content, size: content.frame.size)
        content.focus(stopAt: 0)
        pressKey("\t", keyCode: 48, in: window)
        let editor = window.firstResponder as? NSText
        #expect(editor?.delegate as? NSView === input.keyView)
        #expect(input.state.isFocused)
        #expect(input.state.showsRing)
    }

    @Test func shiftTabGoesBack() {
        let rig = rig()
        rig.content.focus(stopAt: 0)
        pressKey("\u{19}", keyCode: 48, modifiers: .shift, in: rig.window)
        #expect(focused(rig) == 2)
    }

    @Test func backgroundClicksPassThrough() {
        let rig = rig()
        // `hitTest` takes a point in the superview's coordinates; the content is the window's content view.
        let background = CGPoint(x: 230, y: 190)
        let overInput = rig.content.convert(CGPoint(x: rig.inputs[0].frame.midX, y: rig.inputs[0].frame.midY), to: nil)
        #expect(rig.content.hitTest(background) == nil)
        #expect(rig.content.hitTest(overInput) === rig.inputs[0].keyView)
    }
}
