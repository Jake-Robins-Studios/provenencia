import CoreGraphics
import Testing
@testable import Provenencia

@Suite
struct GraphCanvasFocusTests {
    private typealias Focus = GraphCanvasFocus

    private func parts(_ id: String) -> [String] {
        ["edit", "row", "add"]
    }

    private func step(
        _ focus: inout Focus, _ order: [String], _ direction: Focus.Step = .next, activated: String? = nil
    ) -> String? {
        _ = focus.step(direction, order: order, parts: parts, activated: activated)
        return focus.resolved(order: order, parts: parts, activated: activated).item
    }

    @Test func orderIsTopThenLeftThenID() {
        let items = [
            Focus.Item(id: "low", origin: CGPoint(x: 0, y: 340)),
            Focus.Item(id: "right", origin: CGPoint(x: 500, y: 100)),
            Focus.Item(id: "left", origin: CGPoint(x: 100, y: 100)),
        ]
        #expect(Focus.order(items) == ["left", "right", "low"])
        let tied = [
            Focus.Item(id: "b", origin: CGPoint(x: 10, y: 10)),
            Focus.Item(id: "a", origin: CGPoint(x: 10, y: 10)),
        ]
        #expect(Focus.order(tied) == ["a", "b"])
        let nearby = [
            Focus.Item(id: "lowerLeft", origin: CGPoint(x: 0, y: 101)),
            Focus.Item(id: "upperRight", origin: CGPoint(x: 900, y: 100)),
        ]
        #expect(Focus.order(nearby) == ["upperRight", "lowerLeft"])
    }

    @Test func tabLeavesAtTheEnds() {
        let order = ["a", "b", "c"]
        var last = Focus()
        #expect(step(&last, order) == "a")
        #expect(step(&last, order) == "b")
        #expect(step(&last, order) == "c")
        let leftNext = last.step(.next, order: order, parts: parts, activated: nil)
        #expect(!leftNext)
        #expect(last.itemID == nil)
        #expect(last.resolved(order: order, parts: parts, activated: nil).item == nil)

        var first = Focus()
        #expect(step(&first, order) == "a")
        let leftPrevious = first.step(.previous, order: order, parts: parts, activated: nil)
        #expect(!leftPrevious)
        #expect(first.itemID == nil)

        var backwards = Focus()
        #expect(step(&backwards, order, .previous) == "c")
        #expect(step(&backwards, order, .previous) == "b")

        var opened = Focus()
        #expect(step(&opened, order, activated: "a") == "a")
        _ = opened.step(.next, order: order, parts: parts, activated: "a")
        _ = opened.step(.next, order: order, parts: parts, activated: "a")
        #expect(opened.resolved(order: order, parts: parts, activated: "a").part == "add")
        let stayed = opened.step(.next, order: order, parts: parts, activated: "a")
        #expect(stayed)
        #expect(opened.resolved(order: order, parts: parts, activated: "a").part == "edit")
    }

    @Test func nothingToVisitReturnsFalse() {
        var focus = Focus()
        let moved = focus.step(.next, order: [], parts: parts, activated: nil)
        #expect(!moved)
        #expect(focus.resolved(order: [], parts: parts, activated: nil).item == nil)
    }

    @Test func stepsAmongPartsOfTheActivatedItemAndWraps() {
        let order = ["a", "b"]
        var focus = Focus()
        #expect(step(&focus, order, activated: "a") == "a")
        #expect(focus.resolved(order: order, parts: parts, activated: "a").part == "edit")
        var seen: [String?] = []
        for _ in 0..<4 {
            _ = focus.step(.next, order: order, parts: parts, activated: "a")
            seen.append(focus.resolved(order: order, parts: parts, activated: "a").part)
        }
        #expect(seen == ["row", "add", "edit", "row"])
        _ = focus.step(.previous, order: order, parts: parts, activated: "a")
        #expect(focus.resolved(order: order, parts: parts, activated: "a").part == "edit")
    }

    @Test func arriveFocusesOnlyWhenNothingIsFocused() {
        let order = ["a", "b", "c"]
        var first = Focus()
        first.arrive(.next, order: order)
        #expect(first.itemID == "a")
        var last = Focus()
        last.arrive(.previous, order: order)
        #expect(last.itemID == "c")
        var held = Focus()
        _ = step(&held, order)
        _ = step(&held, order)
        held.arrive(.next, order: order)
        #expect(held.itemID == "b")
    }

    @Test func followMovesAnExistingFocusAndKeepsThePartOnTheSameItem() {
        let order = ["a", "b", "c"]
        var none = Focus()
        none.follow("b", order: order)
        #expect(none.itemID == nil)

        var focus = Focus()
        _ = step(&focus, order, activated: "a")
        _ = focus.step(.next, order: order, parts: parts, activated: "a")
        focus.follow("a", order: order)
        #expect(focus.resolved(order: order, parts: parts, activated: "a").part == "row")
        focus.follow("c", order: order)
        #expect(focus.itemID == "c")
        #expect(focus.resolved(order: order, parts: parts, activated: "c").part == "edit")
    }

    @Test func aGoneItemGivesTheOneAtItsIndexClamped() {
        var focus = Focus()
        let order = ["a", "b", "c"]
        _ = step(&focus, order)
        _ = step(&focus, order)
        #expect(focus.resolved(order: ["a", "c"], parts: parts, activated: nil).item == "c")
        #expect(focus.resolved(order: ["a"], parts: parts, activated: nil).item == "a")
        #expect(focus.resolved(order: [], parts: parts, activated: nil).item == nil)
        var last = Focus()
        _ = step(&last, order, .previous)
        #expect(last.resolved(order: ["a", "b"], parts: parts, activated: nil).item == "b")
    }

    @Test func aGonePartGivesTheOneAtItsIndex() {
        var focus = Focus()
        let order = ["a"]
        _ = step(&focus, order, activated: "a")
        _ = focus.step(.next, order: order, parts: parts, activated: "a")
        _ = focus.step(.next, order: order, parts: parts, activated: "a")
        #expect(focus.resolved(order: order, parts: parts, activated: "a").part == "add")
        let fewer: (String) -> [String] = { _ in ["edit", "delete"] }
        #expect(focus.resolved(order: order, parts: fewer, activated: "a").part == "delete")
    }

    @Test func noPartWhenAnotherCardIsActivated() {
        var focus = Focus()
        _ = step(&focus, ["a", "b"])
        #expect(focus.resolved(order: ["a", "b"], parts: parts, activated: "b").part == nil)
    }

    @Test func reorderingKeepsTheFocusedID() {
        var focus = Focus()
        _ = step(&focus, ["a", "b", "c"])
        _ = step(&focus, ["a", "b", "c"])
        #expect(focus.resolved(order: ["c", "b", "a"], parts: parts, activated: nil).item == "b")
        #expect(step(&focus, ["c", "b", "a"]) == "a")
    }
}
