import Foundation
import Testing
@testable import Provenencia

/// The keyboard's place among the cards: Tab, Return, Space and Escape through the graph's key policy,
/// and the parts each card kind declares.
@Suite(.serialized)
@MainActor
struct EvidenceGraphCardFocusTests {
    private let projectDir = ArtifactFileFixtures.uniqueProjectDir()
    private let graphID = "g-1"
    private typealias Graph = FocusGraph

    private func model(promoted: Bool = false) async throws -> EvidenceGraphModel {
        try await focusGraphModel(projectDir: projectDir, graphID: graphID, promoted: promoted)
    }

    @discardableResult
    private func press(_ model: EvidenceGraphModel, _ key: GraphCanvasKey) -> EvidenceGraphModel.KeyEffect {
        model.handleKey(key, paletteHasFocus: false)
    }

    private func tab(_ model: EvidenceGraphModel, _ times: Int = 1) {
        for _ in 0..<times { press(model, .tab) }
    }

    private func item(_ model: EvidenceGraphModel) -> String? { model.resolvedCardFocus.item }
    private func part(_ model: EvidenceGraphModel) -> String? { model.resolvedCardFocus.part }

    /// Tab to John and Return: inside, on Edit.
    private func enterJohn(_ model: EvidenceGraphModel) {
        tab(model)
        press(model, .return)
    }

    // MARK: Between cards

    @Test func tabVisitsTheCardsInReadingOrderAndWrapsWithoutSelecting() async throws {
        let model = try await model()
        var seen: [String?] = []
        for _ in 0..<4 {
            press(model, .tab)
            seen.append(item(model))
        }
        #expect(seen == [Graph.john, Graph.mary, Graph.census, Graph.john])
        #expect(model.selection.ids.isEmpty)
    }

    @Test func shiftTabFromNoFocusLandsOnTheLastThenTheOneBefore() async throws {
        let model = try await model()
        press(model, .backTab)
        #expect(item(model) == Graph.census)
        press(model, .backTab)
        #expect(item(model) == Graph.mary)
    }

    @Test func arrivalFocusesTheFirstOrLastAndKeepsAnExistingFocus() async throws {
        let model = try await model()
        model.keysChanged(.gained(arrival: .previous))
        #expect(model.canvasHasKeys)
        #expect(item(model) == Graph.census)
        model.keysChanged(.lost)
        #expect(!model.canvasHasKeys)
        model.keysChanged(.gained(arrival: .next))
        #expect(item(model) == Graph.census)
        let click = try await self.model()
        click.keysChanged(.gained(arrival: nil))
        #expect(item(click) == nil)
    }

    /// The Graph menu's Next and Previous Section from the cards: one request each, the card and the
    /// selection kept.
    @Test func sectionMovesFromTheCardsAskForTheToolbarAndKeepTheCard() async throws {
        let model = try await model()
        tab(model)
        model.pickCard(id: Graph.john)
        let selected = model.selection.ids
        model.moveSectionFromMenu(.next, floatSection: nil, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { _ in })
        #expect(model.sectionRequest?.section == .palette)
        #expect(model.sectionRequest?.arrival == .next)
        #expect(item(model) == Graph.john)
        #expect(model.selection.ids == selected)
        model.moveSectionFromMenu(.previous, floatSection: nil, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { _ in })
        #expect(model.sectionRequest?.section == .citations)
        #expect(model.sectionRequest?.arrival == .previous)
    }

    /// With the cards not holding the keys, the float that published itself is where a move starts;
    /// with neither, the cards.
    @Test func aSectionMoveStartsFromTheFloatThatHoldsTheKeyboard() async throws {
        let model = try await model()
        #expect(!model.canvasHasKeys)
        #expect(model.currentSection(floatSection: .citations) == .citations)
        #expect(model.currentSection(floatSection: nil) == .cards)
        model.moveSectionFromMenu(.next, floatSection: .citations, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { _ in })
        #expect(model.sectionRequest?.section == .cards)
        model.moveSectionFromMenu(.previous, floatSection: .palette, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { _ in })
        #expect(model.sectionRequest?.section == .cards)
        model.keysChanged(.gained(arrival: .next))
        #expect(model.currentSection(floatSection: .palette) == .cards)
    }

    /// Keyboard navigation off: the menu item is the window's key view step, and asks the page for
    /// nothing (AC-1.7).
    @Test func aSectionMoveWithNavigationOffStepsTheKeyLoop() async throws {
        let model = try await model()
        var steps: [GraphCanvasFocus.Step] = []
        model.moveSectionFromMenu(.next, floatSection: .citations, keyboardNavigation: false, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { steps.append($0) })
        model.moveSectionFromMenu(.previous, floatSection: nil, keyboardNavigation: false, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { steps.append($0) })
        #expect(steps == [.next, .previous])
        #expect(model.sectionRequest == nil)
    }

    /// A sheet up, or the sidebar or window toolbar holding the keyboard: the key loop steps, the page
    /// is asked for nothing.
    @Test func aSectionMoveUnderASheetOrOutsideThePageStepsTheKeyLoop() async throws {
        let model = try await model()
        var steps: [GraphCanvasFocus.Step] = []
        model.moveSectionFromMenu(.next, floatSection: nil, keyboardNavigation: true, sheetUp: true, pageHoldsKeys: true, leaveByKeyLoop: { steps.append($0) })
        model.moveSectionFromMenu(.previous, floatSection: nil, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: false, leaveByKeyLoop: { steps.append($0) })
        #expect(steps == [.next, .previous])
        #expect(model.sectionRequest == nil)
        model.moveSectionFromMenu(.next, floatSection: nil, keyboardNavigation: true, sheetUp: false, pageHoldsKeys: true, leaveByKeyLoop: { steps.append($0) })
        #expect(steps.count == 2)
        #expect(model.sectionRequest?.section == .palette)
    }

    @Test func aCardsRequestArrivesLikeTab() async throws {
        let model = try await model()
        model.moveSection(from: .citations, .next)
        let toCards = try #require(model.sectionRequest)
        #expect(toCards.section == .cards)
        model.keysChanged(.gained(arrival: toCards.arrival))
        #expect(item(model) == Graph.john)

        let back = try await self.model()
        back.moveSection(from: .palette, .previous)
        let request = try #require(back.sectionRequest)
        #expect(request.section == .cards)
        back.keysChanged(.gained(arrival: request.arrival))
        #expect(item(back) == Graph.census)

        let focused = try await self.model()
        tab(focused, 2)
        focused.moveSection(from: .palette, .previous)
        focused.keysChanged(.gained(arrival: .previous))
        #expect(item(focused) == Graph.mary)
    }

    /// T-9 (D-9, AC-4.2, AC-4.5): a card's parts are read in their order, each from the one text.
    @Test func partsDeclareTheirSpokenNames() async throws {
        for promoted in [false, true] {
            let model = try await model(promoted: promoted)
            let placed = try #require(model.currentSnapshot()?.primary(id: Graph.john))
            let text = model.displayText
            let card = text[subject: placed]
            let parts = model.cardParts(id: Graph.john)
            func spoken(_ part: EvidenceCardPart) -> String? {
                text.spoken(
                    part, cardID: Graph.john, rows: EvidenceCardSpokenRows(placed.observations), availability: model.citeAvailability
                )
            }
            let rows = placed.observations.map {
                EvidenceCardRowLayout.spoken(for: $0, orders: model.session.nameFormat)
            }
            let footer = try #require(card.footerActionName)
            var expected = [L10n.string(L10n.EvidenceGraph.editAccessibility)] + rows
            expected += [L10n.string(L10n.EvidenceGraph.addProperty), card.deleteActionName, footer]
            if promoted { expected.append(L10n.string(L10n.Unpromote.button)) }
            #expect(parts.compactMap(spoken) == expected)
            #expect(rows.count == 2)
            // The card's own actions are the buttons, in the same order, and no row.
            let own = parts.filter(\.isItemAction).compactMap(spoken)
            #expect(own == expected.filter { !rows.contains($0) })
        }
    }

    @Test func tabWithNoCardsIsLeftToTheKeyLoop() async throws {
        let model = try await model()
        reseedFocusGraph(model, removing: [Graph.john, Graph.mary, Graph.census])
        #expect(!press(model, .tab).handled)
        #expect(!press(model, .backTab).handled)
    }

    @Test func spaceOnTheFocusedCardSelectsIt() async throws {
        let model = try await model()
        tab(model, 2)
        let effect = press(model, .space)
        #expect(effect.handled)
        #expect(model.selection.ids == [Graph.mary])
        #expect(model.selection.activated == nil)
    }

    @Test func aPickMovesAnExistingFocusAndNeverMakesOne() async throws {
        let model = try await model()
        model.pickCard(id: Graph.mary)
        #expect(item(model) == nil)
        tab(model)
        model.pickCard(id: Graph.census)
        #expect(item(model) == Graph.census)
        #expect(model.selection.ids == [Graph.census])
        model.toggleSubjectInSelection(id: Graph.mary)
        #expect(item(model) == Graph.mary)
    }

    @Test func aDeletedFocusedCardGivesItsPlaceToTheNext() async throws {
        let model = try await model()
        tab(model, 2)
        reseedFocusGraph(model, removing: [Graph.mary])
        #expect(item(model) == Graph.census)
    }

    @Test func onlyKeyMovesAskTheCameraToFollowTheFocus() async throws {
        let model = try await model()
        var requests = model.focusRevealRequest
        func bumped() -> Bool {
            defer { requests = model.focusRevealRequest }
            return model.focusRevealRequest != requests
        }
        press(model, .tab)
        #expect(bumped())
        model.pickCard(id: Graph.census)
        #expect(item(model) == Graph.census)
        model.toggleSubjectInSelection(id: Graph.mary)
        #expect(!bumped())
        press(model, .backTab)
        #expect(bumped())
        press(model, .return)
        #expect(bumped())
        press(model, .escape)
        #expect(bumped())

        let arriving = try await self.model()
        let before = arriving.focusRevealRequest
        arriving.keysChanged(.gained(arrival: .next))
        #expect(arriving.focusRevealRequest == before + 1)

        let deleting = try await self.model()
        deleting.keysChanged(.gained(arrival: nil))
        tab(deleting, 2)
        let kept = deleting.focusRevealRequest
        deleting.settleCardFocus()
        #expect(deleting.focusRevealRequest == kept)
        reseedFocusGraph(deleting, removing: [Graph.mary])
        deleting.settleCardFocus()
        #expect(deleting.focusRevealRequest == kept + 1)
        deleting.settleCardFocus()
        #expect(deleting.focusRevealRequest == kept + 1)
    }

    @Test func navigationOffClearsTheFocusAndReturnTakesItsOldRule() async throws {
        let model = try await model()
        tab(model)
        #expect(item(model) == Graph.john)
        model.selectSubject(id: Graph.john)
        model.keysChanged(.gained(arrival: nil, navigation: false))
        #expect(item(model) == nil)
        press(model, .return)
        if case .edit = model.sheet {} else { Issue.record("Return on the selected card opens Edit") }
    }

    @Test func aCardOpenedBeforeAnyFocusTakesTheFirstTabOnItsEdit() async throws {
        let model = try await model()
        model.selectSubject(id: Graph.john)
        press(model, .space)
        press(model, .tab)
        #expect(item(model) == Graph.john)
        #expect(part(model) == EvidenceSubjectCard.editActionID)
    }

    // MARK: Inside a card

    @Test func returnEntersTheCardAtItsEditAndEscapeLeavesIt() async throws {
        let model = try await model()
        enterJohn(model)
        #expect(model.selection.activated == Graph.john)
        #expect(model.selection.ids == [Graph.john])
        #expect(part(model) == EvidenceSubjectCard.editActionID)

        #expect(press(model, .escape).handled)
        #expect(model.selection.activated == nil)
        #expect(model.selection.ids == [Graph.john])
        #expect(item(model) == Graph.john)
        #expect(part(model) == nil)

        press(model, .escape)
        #expect(model.selection.ids.isEmpty)
        #expect(item(model) == Graph.john)
    }

    @Test func tabInsideCyclesTheParts() async throws {
        let model = try await model()
        enterJohn(model)
        var seen: [String?] = []
        for _ in 0..<6 {
            press(model, .tab)
            seen.append(part(model))
        }
        #expect(seen == [
            Graph.johnBirth, Graph.johnName, EvidenceSubjectCard.addPropertyActionID,
            EvidenceSubjectCard.deleteActionID, EvidenceSubjectCard.promoteActionID, EvidenceSubjectCard.editActionID,
        ])
        #expect(item(model) == Graph.john)
    }

    @Test func withNoFocusReturnAndSpaceKeepTheirRules() async throws {
        let model = try await model()
        model.selectSubject(id: Graph.john)
        press(model, .return)
        if case .edit = model.sheet {} else { Issue.record("Return on the selected card opens Edit") }
        model.sheet = nil
        press(model, .space)
        #expect(model.selection.activated == Graph.john)
    }

    @Test func aDeletedRowGivesItsPlaceToTheNextPart() async throws {
        let model = try await model()
        enterJohn(model)
        tab(model, 2)
        #expect(part(model) == Graph.johnName)
        reseedFocusGraph(model, removingRows: ["obs-name"])
        #expect(part(model) == EvidenceSubjectCard.addPropertyActionID)
    }

    @Test func unpromoteGivesItsPlaceToPromote() async throws {
        let model = try await model(promoted: true)
        enterJohn(model)
        tab(model, 6)
        #expect(part(model) == EvidenceSubjectCard.unpromoteActionID)
        reseedFocusGraph(model, promoted: false)
        #expect(part(model) == EvidenceSubjectCard.promoteActionID)
    }

    @Test func addPropertyGoingUnavailableGivesItsPlaceToDelete() async throws {
        let model = try await model()
        enterJohn(model)
        tab(model, 3)
        #expect(part(model) == EvidenceSubjectCard.addPropertyActionID)
        model.session.setQueryValue(
            model.session.evidenceGraphsKey,
            value: [CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: "src-1", name: "Default", description: "", artifactIDs: []
            )]
        )
        #expect(model.citeAvailability == .unavailable)
        #expect(part(model) == EvidenceSubjectCard.deleteActionID)
    }

    @Test func aClickOnAnotherCardLeavesNoPart() async throws {
        let model = try await model()
        enterJohn(model)
        model.pickCard(id: Graph.mary)
        #expect(item(model) == Graph.mary)
        #expect(part(model) == nil)
    }

    // MARK: Pressing a part

    @Test func returnOnPartsRunsTheirActions() async throws {
        let model = try await model()
        enterJohn(model)
        tab(model, 2)
        #expect(part(model) == Graph.johnName)
        #expect(press(model, .return).handled)
        #expect(model.entry.editingObservationID == "obs-name")

        let add = try await self.model()
        enterJohn(add)
        tab(add, 3)
        #expect(press(add, .space).handled)
        #expect(add.entry.liveSubjectID == Graph.john)

        let promote = try await self.model()
        enterJohn(promote)
        tab(promote, 5)
        let effect = press(promote, .return)
        #expect(effect.handled)
        #expect(effect.location != nil)
        #expect(effect.location == promote.locations.promoteLocation(for: Graph.john))

        let edit = try await self.model()
        enterJohn(edit)
        press(edit, .return)
        if case .edit = edit.sheet {} else { Issue.record("Return on Edit opens the Edit sheet") }
    }

    @Test func anArmedToolLeavesReturnAndSpaceUnhandled() async throws {
        let model = try await model()
        enterJohn(model)
        model.tool = .select
        #expect(!press(model, .return).handled)
        #expect(!press(model, .space).handled)
    }

    @Test func theMarkShowsOnlyWhileTheCanvasHasTheKeys() async throws {
        let model = try await model()
        tab(model)
        #expect(model.focusMark(for: Graph.john, resolved: model.resolvedCardFocus) == nil)
        model.keysChanged(.gained(arrival: nil))
        #expect(model.focusMark(for: Graph.john, resolved: model.resolvedCardFocus) == .card)
        #expect(model.focusMark(for: Graph.mary, resolved: model.resolvedCardFocus) == nil)
        press(model, .return)
        #expect(model.focusMark(for: Graph.john, resolved: model.resolvedCardFocus) == .part(EvidenceSubjectCard.editActionID))
        model.keysChanged(.lost)
        #expect(model.focusMark(for: Graph.john, resolved: model.resolvedCardFocus) == nil)
    }

    // MARK: Parts

    @Test func aSubjectsPartsAreTheStopsInTabOrder() {
        let cited = placedSubject(rows: 2)
        func stops(_ placed: EvidenceGraphPlacedSubject, _ availability: EvidenceCiteAvailability = .ready) -> [String] {
            EvidenceSubjectCard.parts(for: placed, availability: availability).filter(\.isStop).map(\.id)
        }
        #expect(stops(cited) == [
            "edit", EvidenceSubjectCard.editPropertyActionID(observationID: "o0"),
            EvidenceSubjectCard.editPropertyActionID(observationID: "o1"), "addProperty", "delete", "promote",
        ])
        #expect(stops(placedSubject(rows: 2, promoted: true)).suffix(3) == ["delete", "openHandle", "unpromote"])
        #expect(!stops(cited, .unavailable).contains("addProperty"))
        #expect(stops(placedSubject(rows: 0)) == ["edit", "addProperty", "delete", "promote"])
    }

    @Test func aBridgesSentenceIsAStopOnlyWithATerm() {
        func bridge(_ kind: EvidenceBridgeKind, keys: [String]) -> EvidenceGraphPlacedBridge {
            EvidenceGraphPlacedBridge(
                subject: CatalogSubject(
                    id: "b", ref: "CPA-3RN7K", sourceID: "x", subjectTypeID: "t", label: "", description: ""
                ),
                kind: kind, typeLabel: "Bridge", gridX: 4, gridY: 4, isCited: true,
                observations: keys.enumerated().map { index, key in
                    var row = observation(index)
                    row.propertyKey = key
                    return row
                },
                rule: CatalogConnectRule.bridge(kind.rawValue, in: CatalogConnectRule.productMatrix)
            )
        }
        let marriage = bridge(.participation, keys: ["person", "event", "role", "other"])
        let parts = EvidenceBridgeCard.parts(for: marriage, availability: .ready)
        #expect(parts.filter(\.isStop).map(\.id) == [
            "sentence", EvidenceSubjectCard.editPropertyActionID(observationID: "o3"), "addProperty", "delete",
        ])
        #expect(parts.first?.action == EvidenceBridgeCard.editTermActionID)
        #expect(parts.first?.trigger == .secondaryClick)

        let noTerm = bridge(.location, keys: ["event", "place"])
        let noTermParts = EvidenceBridgeCard.parts(for: noTerm, availability: .ready)
        #expect(noTermParts.first?.id == "sentence")
        #expect(noTermParts.first?.isStop == false)
        #expect(noTermParts.filter(\.isStop).map(\.id) == ["addProperty", "delete"])
    }

    @Test func actionTargetsAreThePartsThatHaveARegion() {
        let placed = placedSubject(rows: 2, promoted: true)
        let layout = restingHitMap(placed)
        let targets = EvidenceSubjectCard.actionTargets(for: placed, availability: .ready, layout: layout)
        let expected = EvidenceSubjectCard.parts(for: placed, availability: .ready)
            .filter { layout.regions[$0.id] != nil }.map(\.id)
        #expect(targets.map(\.id) == expected)
        #expect(targets.first { $0.id == "unpromote" }?.help == "Unpromote")
    }
}
