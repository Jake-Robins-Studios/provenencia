import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Provenencia

@Suite
struct PVContextMenuStateTests {
    @Test func presentSetsOriginAndOpens() {
        var state = PVContextMenuState()
        state.present(at: CGPoint(x: 12, y: 34))
        #expect(state.isPresented)
        #expect(state.origin == CGPoint(x: 12, y: 34))
    }

    @Test func presentReplacesOriginWhileOpen() {
        var state = PVContextMenuState()
        state.present(at: CGPoint(x: 1, y: 2))
        state.present(at: CGPoint(x: 9, y: 8))
        #expect(state.isPresented)
        #expect(state.origin == CGPoint(x: 9, y: 8))
    }

    @Test func dismissClosesWithoutClearingOrigin() {
        var state = PVContextMenuState()
        state.present(at: CGPoint(x: 4, y: 5))
        state.dismiss()
        #expect(!state.isPresented)
        #expect(state.origin == CGPoint(x: 4, y: 5))
    }
}

@Suite
struct PVContextMenuKeyboardTests {
    @Test func inactiveHasNoRowsOrHighlight() {
        #expect(PVContextMenuKeyboard.inactive.itemCount == 0)
        #expect(PVContextMenuKeyboard.inactive.activeIndex == -1)
        #expect(PVContextMenuKeyboard.inactive.itemTitles.isEmpty)
    }

    @Test func typeSelectJumpsToMatchingTitle() {
        var nav = PVContextMenuKeyboard(
            itemCount: 4,
            activeIndex: 0,
            itemTitles: ["(none)", "Given name", "Surname", "Suffix"]
        )
        let moved = nav.applyTypeSelect("s")
        #expect(moved)
        #expect(nav.activeIndex == 2)
    }

    @Test func typeSelectCyclesRepeatedSingleLetters() {
        var nav = PVContextMenuKeyboard(
            itemCount: 3,
            activeIndex: 0,
            itemTitles: ["Prefix", "Suffix", "Surname"]
        )
        let start = Date()
        let first = nav.applyTypeSelect("s", now: start)
        #expect(first)
        #expect(nav.activeIndex == 1)
        let next = start.addingTimeInterval(PVTypeSelectMatcher.resetInterval + 0.01)
        let second = nav.applyTypeSelect("s", now: next)
        #expect(second)
        #expect(nav.activeIndex == 2)
    }

    @Test func typeSelectAccumulatesAPrefix() {
        var nav = PVContextMenuKeyboard(
            itemCount: 3,
            activeIndex: 0,
            itemTitles: ["Given name", "Suffix", "Surname"]
        )
        let start = Date()
        let first = nav.applyTypeSelect("s", now: start)
        #expect(first)
        #expect(nav.activeIndex == 1)
        let second = nav.applyTypeSelect("u", now: start.addingTimeInterval(0.1))
        #expect(second)
        #expect(nav.activeIndex == 1)
        let third = nav.applyTypeSelect("r", now: start.addingTimeInterval(0.2))
        #expect(third)
        #expect(nav.activeIndex == 2)
    }

    @Test func openedHighlightsNothingAndTypeSelectsTitles() {
        var nav = PVContextMenuKeyboard.opened(titles: ["Clear region", "Reset to entire artifact"])
        #expect(nav.itemCount == 2)
        #expect(nav.activeIndex == -1)
        #expect(nav.itemTitles == ["Clear region", "Reset to entire artifact"])
        let moved = nav.applyTypeSelect("r")
        #expect(moved)
        #expect(nav.activeIndex == 1)
        var empty = PVContextMenuKeyboard.opened(titles: [])
        #expect(empty.itemCount == 0)
        let emptyMoved = empty.applyTypeSelect("r")
        #expect(!emptyMoved)
    }

    @Test func typeSelectIsANoOpWithoutTitles() {
        var nav = PVContextMenuKeyboard(itemCount: 2, activeIndex: 0)
        let moved = nav.applyTypeSelect("s")
        #expect(!moved)
        #expect(nav.activeIndex == 0)
    }

    // MARK: Keys with a disabled row (the composer's Clear menu)

    private static func clearMenu() -> PVContextMenuKeyboard {
        .opened(titles: ["Clear region", "Reset to entire artifact"], disabledRows: [0])
    }

    @Test func downSkipsADisabledFirstRow() {
        var nav = Self.clearMenu()
        #expect(nav.handle(.downArrow) == .move(to: 1))
        #expect(nav.activeIndex == 1)
    }

    @Test func homeEndAndUpLandOnTheOnlyEnabledRow() {
        for key in [KeyEquivalent.home, .end, .upArrow] {
            var nav = Self.clearMenu()
            #expect(nav.handle(key) == .move(to: 1))
            #expect(nav.activeIndex == 1)
        }
    }

    @Test func typeSelectNeverLandsOnADisabledRow() {
        var nav = Self.clearMenu()
        #expect(nav.handle(KeyEquivalent("c")) == .move(to: -1))
        #expect(nav.activeIndex == -1)
    }

    @Test func typeSelectReachesAnEnabledRow() {
        var nav = Self.clearMenu()
        #expect(nav.handle(KeyEquivalent("r")) == .move(to: 1))
        #expect(nav.activeIndex == 1)
    }

    @Test func returnOnNothingKeepsTheMenuOpen() {
        var nav = Self.clearMenu()
        #expect(nav.handle(.return) == .move(to: -1))
    }

    @Test func returnActivatesAnEnabledRow() {
        var nav = Self.clearMenu()
        nav.activeIndex = 1
        #expect(nav.handle(.return) == .activate(1))
    }

    @Test func returnOnADisabledRowKeepsTheMenuOpen() {
        var nav = Self.clearMenu()
        nav.activeIndex = 0
        #expect(nav.handle(.return) == .move(to: 0))
    }

    @Test func spaceIsIgnored() {
        var nav = PVContextMenuKeyboard(itemCount: 3, activeIndex: 0, itemTitles: ["Alpha", "Beta", "Gamma"])
        #expect(nav.handle(.space) == .ignore)
        #expect(nav.activeIndex == 0)
    }

    @Test func noRowsIgnoresEveryKey() {
        var nav = PVContextMenuKeyboard.inactive
        for key in [KeyEquivalent.downArrow, .upArrow, .home, .end, .return, KeyEquivalent("c")] {
            #expect(nav.handle(key) == .ignore)
        }
    }

    @Test func lettersWithoutTitlesAreIgnored() {
        var nav = PVContextMenuKeyboard(itemCount: 2, activeIndex: -1)
        #expect(nav.handle(KeyEquivalent("c")) == .ignore)
    }

    @Test func allEnabledMenuMovesAsBefore() {
        var nav = PVContextMenuKeyboard.opened(titles: ["A", "B", "C", "D"])
        _ = nav.handle(.downArrow)
        #expect(nav.activeIndex == 0)
        _ = nav.handle(.downArrow)
        #expect(nav.activeIndex == 1)
        _ = nav.handle(.end)
        #expect(nav.activeIndex == 3)
        _ = nav.handle(.home)
        #expect(nav.activeIndex == 0)
    }
}

@Suite
struct PVContextMenuActionRegistryTests {
    @Test func activateRunsTheRegisteredAction() {
        let registry = PVContextMenuActionRegistry()
        var fired = 0
        registry.register(0) { fired += 1 }
        registry.register(2) { fired += 10 }
        registry.activate(2)
        #expect(fired == 10)
    }

    @Test func activateOnMissingIndexIsANoOp() {
        let registry = PVContextMenuActionRegistry()
        var fired = false
        registry.register(0) { fired = true }
        registry.activate(3)
        #expect(!fired)
    }

    @Test func clearRemovesPriorRegistrations() {
        let registry = PVContextMenuActionRegistry()
        var fired = false
        registry.register(0) { fired = true }
        registry.clear()
        registry.activate(0)
        #expect(!fired)
    }

    @Test func registerOverwritesTheSameIndex() {
        let registry = PVContextMenuActionRegistry()
        var which = ""
        registry.register(1) { which = "first" }
        registry.register(1) { which = "second" }
        registry.activate(1)
        #expect(which == "second")
    }
}

@Suite
struct PVContextMenuPlacementTests {
    /// AppKit screen coordinates: y grows upward. Anchor sits with its bottom
    /// at y=400 and top at y=428 (28pt tall field).
    private let anchor = CGRect(x: 100, y: 400, width: 240, height: 28)

    @Test func panelSitsAtTopLeadingOriginInsideTheAnchor() {
        let frame = PVContextMenuPlacement.panelFrame(
            anchorOnScreen: anchor,
            origin: .zero,
            size: CGSize(width: 180, height: 120)
        )
        #expect(frame.minX == anchor.minX)
        #expect(frame.maxY == anchor.maxY)
        #expect(frame.width == 180)
        #expect(frame.height == 120)
    }

    @Test func panelDropsBelowTheTriggerUsingSwiftUIDownwardOrigin() {
        // PVSelect presents at (0, triggerHeight + gap) — top of menu below the field.
        let origin = CGPoint(x: 0, y: 30)
        let size = CGSize(width: 210, height: 96)
        let frame = PVContextMenuPlacement.panelFrame(
            anchorOnScreen: anchor,
            origin: origin,
            size: size
        )
        #expect(frame.minX == anchor.minX)
        #expect(frame.maxY == anchor.maxY - origin.y)
        #expect(frame.minY == anchor.maxY - origin.y - size.height)
        #expect(!frame.intersects(anchor), "menu should clear the trigger when origin is below it")
    }

    @Test func panelFollowsAHorizontalOriginOffset() {
        let origin = CGPoint(x: 40, y: 0)
        let frame = PVContextMenuPlacement.panelFrame(
            anchorOnScreen: anchor,
            origin: origin,
            size: CGSize(width: 180, height: 80)
        )
        #expect(frame.minX == anchor.minX + origin.x)
        #expect(frame.maxY == anchor.maxY)
    }

    @Test func panelClampsDegenerateSizeToAtLeastOnePoint() {
        let frame = PVContextMenuPlacement.panelFrame(
            anchorOnScreen: anchor,
            origin: .zero,
            size: .zero
        )
        #expect(frame.width == 1)
        #expect(frame.height == 1)
    }

    @Test func panelUsesNegativeOriginAsAboveTheAnchorTop() {
        // Right-click near the top edge can report a small negative local y
        // after layout rounding; screen top should move up with it.
        let origin = CGPoint(x: 0, y: -8)
        let frame = PVContextMenuPlacement.panelFrame(
            anchorOnScreen: anchor,
            origin: origin,
            size: CGSize(width: 180, height: 40)
        )
        #expect(frame.maxY == anchor.maxY - origin.y)
    }
}

@Suite
struct PVActionMenuItemTests {
    @Test func keyboardMarksDisabledRows() {
        let items = [
            PVActionMenuItem(title: "Clear region", isEnabled: false),
            PVActionMenuItem(title: "Reset"),
        ]
        let keyboard = PVActionMenuItem.keyboard(items)
        #expect(keyboard?.itemTitles == ["Clear region", "Reset"])
        #expect(keyboard?.disabledRows == [0])
        #expect(keyboard?.activeIndex == -1)
    }

    @Test func actionMenuKeyboardFollowsRowChanges() {
        let building = [
            PVActionMenuItem(title: "Building…", isEnabled: false),
            PVActionMenuItem(title: "A"),
            PVActionMenuItem(title: "B"),
        ]
        let ready = [
            PVActionMenuItem(title: "Copy…"),
            PVActionMenuItem(title: "A"),
            PVActionMenuItem(title: "B"),
        ]
        #expect(PVActionMenuItem.keyboard(building) != PVActionMenuItem.keyboard(ready))
        #expect(PVActionMenuItem.keyboard(building)?.disabledRows == [0])
        #expect(PVActionMenuItem.keyboard(ready)?.disabledRows.isEmpty == true)
    }

    @Test func rowChangeKeepsTheHighlightOnAnEnabledRow() {
        let building = [
            PVActionMenuItem(title: "Building…", isEnabled: false),
            PVActionMenuItem(title: "A"),
            PVActionMenuItem(title: "B"),
        ]
        let ready = [
            PVActionMenuItem(title: "Copy…"),
            PVActionMenuItem(title: "A"),
            PVActionMenuItem(title: "B"),
        ]
        var current = PVActionMenuItem.keyboard(building)
        current?.activeIndex = 1
        #expect(PVActionMenuItem.keyboard(ready, keeping: current)?.activeIndex == 1)

        // Row 0 is disabled in the new rows: the highlight cannot stay there.
        current?.activeIndex = 0
        #expect(PVActionMenuItem.keyboard(building, keeping: current)?.activeIndex == -1)
        // Out of range of the new rows.
        current?.activeIndex = 5
        #expect(PVActionMenuItem.keyboard(ready, keeping: current)?.activeIndex == -1)
        // Nothing was highlighted.
        #expect(PVActionMenuItem.keyboard(ready, keeping: PVActionMenuItem.keyboard(building))?.activeIndex == -1)
    }

    @Test func keyboardIsNilWhenNothingIsEnabled() {
        let items = [PVActionMenuItem(title: "Default icon is in use", isEnabled: false)]
        #expect(PVActionMenuItem.keyboard(items) == nil)
        #expect(PVActionMenuItem.keyboard([]) == nil)
    }
}

@Suite
struct PVContextMenuOriginTests {
    /// T-9
    @Test func originBelowATriggerOnEachEdge() {
        let leading = PVContextMenuPlacement.origin(
            belowTriggerWidth: 22, height: 22, edge: .leading, panelWidth: 180, gap: 0
        )
        #expect(leading == CGPoint(x: 0, y: 22))
        let trailing = PVContextMenuPlacement.origin(
            belowTriggerWidth: 22, height: 22, edge: .trailing, panelWidth: 180, gap: 0
        )
        #expect(trailing == CGPoint(x: -158, y: 22))
        // The help icon's 25-point frame and 260-point card, as `toggle` placed them before.
        let help = PVContextMenuPlacement.origin(
            belowTriggerWidth: 25, height: 25, edge: .trailing, panelWidth: 260, gap: PVSpacing.space1
        )
        #expect(help == CGPoint(x: 25 - 260, y: 25 + PVSpacing.space1))
    }
}

@Suite
@MainActor
struct PVMenuButtonPlacementTests {
    /// A link button has no fixed height (its text is 16 pt tall), but the menu hangs where a
    /// small button's would: 22 pt below the top, so the composer's Clear menu keeps its anchor.
    @Test func originUsesTheControlHeightNotTheMeasuredOne() {
        let link = PVMenuButton.menuOrigin(
            buttonSize: CGSize(width: 40, height: 16), controlSize: .sm, edge: .leading
        )
        #expect(link.y == PVSpacing.controlHeightSmall)
        let ghost = PVMenuButton.menuOrigin(
            buttonSize: CGSize(width: 22, height: 22), controlSize: .sm, edge: .trailing
        )
        #expect(ghost.y == PVSpacing.controlHeightSmall)
        #expect(ghost.x == 22 - PVContextMenuPanel<EmptyView>.defaultWidth)
    }
}
