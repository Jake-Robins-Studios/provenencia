import Testing
@testable import Provenencia

@Suite
struct GraphCanvasSelectionTests {
    @Test func selectionRules() {
        var selection = GraphCanvasSelection()
        selection.select("a")
        selection.activate("a")
        selection.select("b")
        #expect(selection.ids == ["b"])
        #expect(selection.activated == nil)

        selection.toggle("c", within: ["b", "c"])
        #expect(selection.ids == ["b", "c"])
        #expect(selection.single == nil)

        selection.finishMarquee(["d"], additive: true, within: ["b", "c", "d"])
        #expect(selection.ids == ["b", "c", "d"])

        selection.replace(["x", "b"], within: ["b"])
        #expect(selection.ids == ["b"])
        #expect(selection.single == "b")

        selection.activate("b")
        selection.remove("b")
        #expect(selection.ids.isEmpty)
        #expect(selection.activated == nil)

        selection.replace(["p1", "b1"], within: ["p1", "b1"])
        selection.remove("p1")
        #expect(selection.ids == ["b1"])
        selection.activate("p1")
        selection.replace(["p1", "b1"], within: ["p1", "b1"])
        #expect(selection.activated == "p1")
        selection.remove("p1")
        #expect(selection.activated == nil)
        #expect(selection.ids == ["b1"])

        selection.replace(["b", "c"], within: ["b", "c", "d"])
        #expect(selection.dragSet(anchor: "c", order: ["b", "c", "d"]) == ["c", "b"])
        #expect(selection.ids == ["b", "c"])
        #expect(selection.dragSet(anchor: "d", order: ["b", "c", "d"]) == ["d"])
        #expect(selection.ids == ["d"])
    }
}
