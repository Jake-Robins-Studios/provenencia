import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasPickerListTests {
    private let font = PVFont.nsBody(size: 13)

    private struct Rig {
        let view: GraphCanvasPickerListView
        let window: NSWindow
        let layout: GraphCanvasPickerListLayout
    }

    private func rig(rows: [PVComboBoxOption], firstVisible: Int) -> Rig {
        let layout = GraphCanvasPickerListLayout(width: 200, font: font, rowCount: rows.count)
        let view = GraphCanvasPickerListView(font: font)
        view.frame = CGRect(origin: .zero, size: layout.size)
        view.show(
            rows: rows, highlighted: nil, firstVisible: firstVisible, query: "item",
            emptyLine: nil, layout: layout
        )
        let window = hostInBorderlessWindow(nsView: view, size: layout.size)
        return Rig(view: view, window: window, layout: layout)
    }

    private func event(_ type: NSEvent.EventType, at point: CGPoint, in rig: Rig) -> NSEvent {
        NSEvent.mouseEvent(
            with: type, location: rig.view.convert(point, to: nil), modifierFlags: [], timestamp: 0,
            windowNumber: rig.window.windowNumber, context: nil, eventNumber: 0,
            clickCount: 1, pressure: 1
        )!
    }

    private var rows: [PVComboBoxOption] {
        (1...20).map { PVComboBoxOption(value: "item-\($0)", label: "Item \($0)", isDisabled: $0 == 13) }
    }

    @Test func clicksAndHoverReportAbsoluteRows() {
        let rig = rig(rows: rows, firstVisible: 5)
        var picks: [Int] = []
        var hovers: [Int] = []
        rig.view.onPick = { picks.append($0) }
        rig.view.onHover = { hovers.append($0) }
        let point = CGPoint(x: 20, y: rig.layout.rowRect(slot: 2).midY)

        rig.view.mouseDown(with: event(.leftMouseDown, at: point, in: rig))
        #expect(picks == [7])
        rig.view.mouseMoved(with: event(.mouseMoved, at: point, in: rig))
        #expect(hovers == [7])

        // The padding above the first row is no row.
        rig.view.mouseDown(with: event(.leftMouseDown, at: CGPoint(x: 20, y: 1), in: rig))
        #expect(picks == [7])
    }

    @Test func disabledRowReportsNoPick() {
        // Item 13 is index 12: slot 2 with the list scrolled to start at 10.
        let rig = rig(rows: rows, firstVisible: 10)
        var picks: [Int] = []
        var hovers: [Int] = []
        rig.view.onPick = { picks.append($0) }
        rig.view.onHover = { hovers.append($0) }
        let point = CGPoint(x: 20, y: rig.layout.rowRect(slot: 2).midY)
        rig.view.mouseDown(with: event(.leftMouseDown, at: point, in: rig))
        rig.view.mouseMoved(with: event(.mouseMoved, at: point, in: rig))
        #expect(picks.isEmpty)
        #expect(hovers.isEmpty)
    }
}
