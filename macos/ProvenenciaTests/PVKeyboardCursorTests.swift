import SwiftUI
import Testing
@testable import Provenencia

/// The one-stop cursor's pure rules: where the keyboard starts and what a key does.
struct PVKeyboardCursorTests {
    private let ids = ["a", "b", "c"]

    @Test func entryTakesTheFirstListedEnabledPreference() {
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: [nil, "b"]) == "b")
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: ["x"]) == "a")
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: ["c", "b"]) == "c")
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: ["a"], isDisabled: { $0 == "a" }) == "b")
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: [], isDisabled: { $0 == "a" }) == "b")
        #expect(PVKeyboardCursor.entry(ids: [String](), preferences: ["a"]) == nil)
        #expect(PVKeyboardCursor.entry(ids: ids, preferences: [], isDisabled: { _ in true }) == nil)
    }

    @Test func horizontalReadsLeftAndRightAsUpAndDown() {
        func action(_ key: KeyEquivalent, axis: Axis, index: Int = 1) -> PVListKeyAction {
            PVKeyboardCursor.action(for: key, option: false, axis: axis, index: index, ids: ids)
        }
        #expect(action(.rightArrow, axis: .horizontal) == .move(to: 2))
        #expect(action(.leftArrow, axis: .horizontal) == .move(to: 0))
        #expect(action(.downArrow, axis: .horizontal) == .ignore)
        #expect(action(.downArrow, axis: .vertical) == .move(to: 2))
        #expect(action(.upArrow, axis: .vertical) == .move(to: 0))
        #expect(action(.rightArrow, axis: .vertical) == .ignore)
        #expect(action(.return, axis: .horizontal) == .activate(1))
        #expect(action(.space, axis: .vertical) == .activate(1))
        #expect(action(.end, axis: .vertical, index: 0) == .move(to: 2))
        #expect(action(.home, axis: .vertical, index: 2) == .move(to: 0))
    }

    @Test func movesClampedSkippingDisabled() {
        func move(_ key: KeyEquivalent, from index: Int, disabled: Set<String> = []) -> PVListKeyAction {
            PVKeyboardCursor.action(
                for: key, option: false, axis: .horizontal, index: index, ids: ids, isDisabled: { disabled.contains($0) }
            )
        }
        #expect(move(.rightArrow, from: 2) == .move(to: 2))
        #expect(move(.leftArrow, from: 0) == .move(to: 0))
        #expect(move(.rightArrow, from: 0, disabled: ["b"]) == .move(to: 2))
        #expect(move(.leftArrow, from: 1, disabled: ["a"]) == .move(to: 1))
    }

    @Test func emptyListIgnores() {
        let none: [String] = []
        for key in [KeyEquivalent.upArrow, .downArrow, .leftArrow, .rightArrow, .home, .end, .return, .space] {
            #expect(PVKeyboardCursor.action(for: key, option: false, axis: .vertical, index: -1, ids: none) == .ignore)
            #expect(PVKeyboardCursor.action(for: key, option: false, axis: .horizontal, index: -1, ids: none) == .ignore)
        }
    }

    /// A key at an end of the list is handled and says nothing; a move elsewhere is spoken.
    @Test func aMoveOntoTheCursorsOwnRowSaysNothing() {
        func outcome(_ key: KeyEquivalent, from index: Int) -> PVKeyboardCursor.Outcome<String> {
            let action = PVKeyboardCursor.action(for: key, option: false, axis: .horizontal, index: index, ids: ids)
            return PVKeyboardCursor.outcome(of: action, cursor: ids[index], ids: ids)
        }
        #expect(outcome(.rightArrow, from: 2) == .move(to: "c", announces: false))
        #expect(outcome(.leftArrow, from: 0) == .move(to: "a", announces: false))
        #expect(outcome(.rightArrow, from: 0) == .move(to: "b", announces: true))
    }

    /// Return or Space on the cursor's row is spoken, and again each time it is pressed.
    @Test func anActivationIsSpokenEachTime() {
        let action = PVKeyboardCursor.action(for: .return, option: false, axis: .vertical, index: 1, ids: ids)
        #expect(PVKeyboardCursor.outcome(of: action, cursor: "b", ids: ids) == .activate("b"))
        let disabled = PVKeyboardCursor.outcome(of: action, cursor: "b", ids: ids, isDisabled: { $0 == "b" })
        #expect(disabled == .ignored)

        let first = PVKeyboardCursor.Announcement(id: "b")
        #expect(first.then("b") != first)
    }

    /// `keys` speaks a move and an activation; `everyMove` speaks a move and an activation's own speech
    /// is left to the selection it moves, and only it speaks the cursor following a changed entry.
    @Test func aSpeechSaysWhatItsOptionSays() {
        let move = PVKeyboardCursor.Outcome<String>.move(to: "b", announces: true)
        let stay = PVKeyboardCursor.Outcome<String>.move(to: "c", announces: false)
        let activate = PVKeyboardCursor.Outcome<String>.activate("b")
        #expect(PVKeyboardCursor.Speech.keys.spoken(move) == "b")
        #expect(PVKeyboardCursor.Speech.keys.spoken(activate) == "b")
        #expect(PVKeyboardCursor.Speech.everyMove.spoken(move) == "b")
        #expect(PVKeyboardCursor.Speech.everyMove.spoken(activate) == nil)
        for speech in [PVKeyboardCursor.Speech.keys, .everyMove] {
            #expect(speech.spoken(stay) == nil)
            #expect(speech.spoken(PVKeyboardCursor.Outcome<String>.ignored) == nil)
        }
        #expect(!PVKeyboardCursor.Speech.keys.speaksEntryChange)
        #expect(PVKeyboardCursor.Speech.everyMove.speaksEntryChange)
    }
}
