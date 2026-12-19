import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// The real Evidence graph in a hosted window: the canvas's keys reach it through the responder
/// chain, and an open row's field gets its own keys first.
@Suite(.hostedWindows, .serialized)
@MainActor
struct EvidenceGraphKeyRoutingHostedTests {
    private let projectDir = "/tmp/evidence-graph-key-routing.provenencia"
    private let graphID = "g-1"
    private let sourceID = "src-1"
    private let personID = "sub-person-1"

    @MainActor
    private struct Rig {
        let store: FakeStore
        let model: EvidenceGraphModel
        let navigation: WorkspaceNavigation
        let window: NSWindow
        let host: NSView
        let document: GraphCanvasDocumentView
        let personID: String

        var controller: EvidenceCardEntryController { model.entry }
        var cell: CatalogGridCell? {
            model.displaySnapshot.primary(id: personID).map { CatalogGridCell(gridX: $0.gridX, gridY: $0.gridY) }
        }
        var writes: [String] { store.recordedCalls.filter { $0.hasPrefix("addObservationsToCitation") } }
        var hasCanvasKeys: Bool { window.firstResponder === document }

        /// Waits out the camera move a row's opening starts, for a test that reads the final camera.
        func settleReveal() async {
            let viewport = (document.enclosingScrollView as? GraphCanvasNSScrollView)?.viewport
            await settle { !(viewport?.isRevealing ?? false) }
            await settle()
        }

        func settle(until condition: () -> Bool = { true }) async {
            _ = await eventually(host, condition)
            await mainQueueTurn()
        }
    }

    /// The Artifact and Citation the Add property row writes to, set after the graph's own reads
    /// have settled so they are not replaced.
    private func seedCitations(_ session: WorkspaceSession, store: FakeStore) {
        let key = session.projectKey
        let source = CatalogSource(
            id: sourceID, ref: "SRC-1", sourceTypeID: "stype", title: "Census", description: "", hasArtifact: true
        )
        session.setQueryValue(CatalogQueryKey.sourcesList(project: key), value: [source])
        session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: key, sourceId: sourceID),
            value: CatalogSourceWorkspace(
                source: source, notes: [], metadata: [],
                artifacts: [catalogFileArtifact("P1", sourceID: sourceID, label: "Page 23")], credibility: nil
            )
        )
        session.setQueryValue(
            session.evidenceGraphsKey,
            value: [
                CatalogEvidenceGraph(
                    id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "",
                    artifactIDs: ["P1"]
                ),
            ]
        )
        session.setQueryValue(CatalogQueryKey.citationCounts(project: key, graphId: graphID), value: [String: Int]())
        session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: key, graphId: graphID, artifactId: "P1"),
            value: [
                CatalogListedCitation(citation: store.citationsByID["cit-1"]!, observationCount: 0),
            ]
        )
    }

    private func rig() async throws -> Rig {
        let store = observationEntryStore(projectDir: projectDir, graphID: graphID)
        store.citationsByID["cit-1"] = CatalogCitation(
            id: "cit-1", ref: "CIT-1", artifactID: "P1", locatorJSON: "{}", transcription: "",
            description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        let defaultsName = "pv-key-routing-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsName)!
        defaults.removePersistentDomain(forName: defaultsName)
        let model = EvidenceGraphModel(
            graphID: graphID, sourceID: sourceID, session: session, store: store, userID: "user-1",
            defaults: defaults
        )
        let navigation = WorkspaceNavigation()
        let view = EvidenceGraphView(model: model)
        .environment(navigation)
        .environment(session)
        let (window, host) = hostInBorderlessWindow(view, windowSize: CGSize(width: 1_000, height: 800))
        let visible = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        window.setFrameOrigin(CGPoint(x: visible.minX + 40, y: visible.maxY - 850))
        host.layoutSubtreeIfNeeded()
        // The view's task has started the graph's queries after one turn; settling them means the
        // card's content has loaded however busy the Mac is, so `eventually` waits on layout only.
        await mainQueueTurn()
        await session.settleWrites()
        let ready = await eventually(host) {
            descendant(GraphCanvasDocumentView.self, in: host)?.items.view(for: personID) != nil
        }
        #expect(ready)
        await mainQueueTurn()
        seedCitations(session, store: store)
        model.citations.selectCitation("cit-1")
        #expect(await eventually(host) { model.citations.selectedCitationID == "cit-1" })
        let document = try #require(descendant(GraphCanvasDocumentView.self, in: host))
        // No hosted test reads the Mac's Keyboard navigation setting.
        document.keyboardNavigation = { false }
        return Rig(
            store: store, model: model, navigation: navigation, window: window, host: host, document: document,
            personID: personID
        )
    }

    /// Whether the accessibility tree under `element` holds an element with this identifier.
    private func hasAccessibilityIdentifier(_ identifier: String, in element: Any) -> Bool {
        guard let object = element as? NSObject else { return false }
        func read(_ name: String) -> Any? {
            object.responds(to: NSSelectorFromString(name)) ? object.value(forKey: name) : nil
        }
        if read("accessibilityIdentifier") as? String == identifier { return true }
        return (read("accessibilityChildren") as? [Any] ?? []).contains { hasAccessibilityIdentifier(identifier, in: $0) }
    }

    /// T-15 (D-3, AC-1.1, AC-1.3): the composer takes the cards' place in the same mount: the canvas is
    /// not drawn while it shows, and the cards come back with the camera they left, after a Subject
    /// request has already been served (a cold mount does not centre on it again).
    @Test func composerTakesTheCardsPlace() async throws {
        let rig = try await rig()
        func camera(of document: GraphCanvasDocumentView) -> GraphCanvasCamera? {
            guard let scroll = document.enclosingScrollView else { return nil }
            return GraphCanvasCamera(magnification: scroll.magnification, contentOffset: scroll.documentVisibleRect.origin)
        }
        func same(_ a: GraphCanvasCamera?, _ b: GraphCanvasCamera?) -> Bool {
            guard let a, let b else { return false }
            return abs(a.magnification - b.magnification) < 0.001
                && abs(a.contentOffset.x - b.contentOffset.x) < 1 && abs(a.contentOffset.y - b.contentOffset.y) < 1
        }
        let cards = WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID)
        rig.navigation.go(to: cards)
        #expect(descendant(GraphCanvasDocumentView.self, in: rig.host) != nil)

        // A Subject request is served: the canvas centres on it and lets the request go.
        rig.model.requestOpen(subjectID: personID)
        #expect(await eventually(rig.host) { rig.model.pendingFocus == nil })
        await rig.settleReveal()
        let kept = camera(of: rig.document)

        rig.navigation.go(to: cards.showingComposer(citationID: "cit-1", artifactID: "P1"))
        let composerShown = await eventually(rig.host) {
            hasAccessibilityIdentifier("workspace.destination.citationComposer", in: rig.host)
        }
        #expect(composerShown)
        #expect(descendant(GraphCanvasDocumentView.self, in: rig.host) == nil)

        rig.navigation.go(to: cards)
        let cardsShown = await eventually(rig.host) { descendant(GraphCanvasDocumentView.self, in: rig.host) != nil }
        #expect(cardsShown)
        #expect(hasAccessibilityIdentifier("workspace.destination.citationComposer", in: rig.host) == false)
        // The remounted canvas's own viewport opens on the camera it left, one turn after it is made.
        #expect(await eventually(rig.host) {
            descendant(GraphCanvasDocumentView.self, in: rig.host).map { same(camera(of: $0), kept) } ?? false
        })
    }

    @Test func theCanvasKeysMoveAndOpenTheSelectedCard() async throws {
        let rig = try await rig()
        #expect(rig.hasCanvasKeys)
        rig.model.selectSubject(id: personID)
        let start = try #require(rig.cell)

        pressKey(.down, in: rig.window)
        #expect(rig.cell == CatalogGridCell(gridX: start.gridX, gridY: start.gridY + 1))

        pressKey(.space, in: rig.window)
        #expect(rig.model.selection.activated == personID)
        pressKey(.escape, in: rig.window)
        #expect(rig.model.selection.activated == nil)
        #expect(rig.model.selection.ids == [personID])

        pressKey(.return, in: rig.window)
        if case .edit = rig.model.sheet {} else { Issue.record("Return did not open the edit sheet.") }
    }

    @Test func anOpenRowsFieldGetsItsKeysAndTheCanvasGetsThemBack() async throws {
        let rig = try await rig()
        rig.model.selectSubject(id: personID)
        let start = try #require(rig.cell)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settleReveal()
        let picker = try #require(rig.controller.liveView?.currentPicker)
        #expect(!rig.hasCanvasKeys)

        // Down moves the list's highlight, not the card; Return takes the highlighted Property.
        typeText("occ", in: rig.window)
        pressKey(.down, in: rig.window)
        #expect(rig.cell == start)
        #expect(picker.listFrameOnScreen != nil)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        #expect(rig.controller.propertyLabel == "Occupation")
        #expect(rig.model.sheet == nil)

        // Space in a value is a space.
        typeText("Hale", in: rig.window)
        pressKey(" ", keyCode: 49, in: rig.window)
        typeText("x", in: rig.window)
        #expect(rig.controller.draft.value?.values.valueFields.valueText == "Hale x")
        #expect(rig.model.selection.activated == nil)
        pressKey(.escape, in: rig.window)
        await rig.settle { rig.controller.step == .property }
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        typeText("Farmer", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { !rig.writes.isEmpty }
        await rig.settle { rig.controller.step == .property && !rig.controller.draft.isSaving }
        #expect(rig.writes == ["addObservationsToCitation citationID=cit-1 observations=1"])
        #expect(rig.model.sheet == nil)
        #expect(!rig.hasCanvasKeys)

        // Escape twice closes the row; the canvas has the keys again and Down moves the card.
        for _ in 0..<3 where rig.controller.liveSubjectID != nil {
            pressKey(.escape, in: rig.window)
            await rig.settle()
        }
        #expect(rig.controller.liveSubjectID == nil)
        #expect(rig.hasCanvasKeys)
        #expect(rig.model.selection.ids == [personID])
        pressKey(.down, in: rig.window)
        #expect(rig.cell == CatalogGridCell(gridX: start.gridX, gridY: start.gridY + 1))

        // Escape with the row closed clears the selection.
        pressKey(.escape, in: rig.window)
        #expect(rig.model.selection.ids.isEmpty)
    }

    /// A press on the open row's own card, outside its control and its actions, leaves the cursor
    /// in the row: Return and Escape stay the row's.
    @Test func aClickOnTheOpenRowsCardKeepsTheRowsKeys() async throws {
        let rig = try await rig()
        rig.model.selectSubject(id: personID)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settleReveal()
        typeText("occ", in: rig.window)

        // The title, left of the header's actions. The canvas owns the press (its hit test returns
        // itself off a live control), so the press goes to it; the card may sit outside the window.
        let target = try #require(rig.document.pointer.hitTargets.first { $0.id == personID })
        // The card's left edge sits past the document's, so the point is the title's inside it.
        let title = GraphCanvasCoordinates.documentPoint(
            CGPoint(x: max(target.frame.minX, 0) + 24, y: target.frame.minY + 22), origin: rig.document.contentOrigin
        )
        click(rig.document, at: title, in: rig.window)
        await rig.settle()
        #expect(rig.controller.liveSubjectID == personID)
        #expect(!rig.hasCanvasKeys)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        #expect(rig.model.sheet == nil)
        #expect(rig.controller.propertyLabel == "Occupation")
        pressKey(.escape, in: rig.window)
        await rig.settle { rig.controller.step == .property }
        #expect(rig.controller.liveSubjectID == personID)
    }

    /// Tab and Shift-Tab follow the window's key view loop off the canvas, so the keyboard can reach
    /// the palette and the rest of the window.
    @Test func tabAndShiftTabLeaveTheCanvas() async throws {
        let rig = try await rig()
        #expect(rig.hasCanvasKeys)
        pressKey(.tab, in: rig.window)
        #expect(!rig.hasCanvasKeys)
        rig.window.makeFirstResponder(rig.document)
        pressKey(.shiftTab, in: rig.window)
        #expect(!rig.hasCanvasKeys)
    }

    /// AC-6.1, AC-6.2: holding Shift (Shift-Tab, a Shift chord) lights nothing: only a Shift-drag on
    /// empty canvas selects, and it decides that at the press.
    @Test func holdingShiftDoesNotEngageSelect() async throws {
        let rig = try await rig()
        let down = try #require(NSEvent.keyEvent(
            with: .flagsChanged, location: .zero, modifierFlags: .shift, timestamp: 0,
            windowNumber: rig.window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "",
            isARepeat: false, keyCode: 56
        ))
        NSApp.sendEvent(down)
        await mainQueueTurn()
        #expect(rig.model.tool == nil)
        #expect(rig.model.inputMode == .idle)
    }

    // MARK: Keyboard navigation (S19-18)

    /// AC-1.1: Tab past the last card leaves the canvas for the window's next view, and no card stays
    /// focused.
    @Test func tabFromTheLastCardLeavesTheCanvas() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        let count = rig.model.cardFocusOrder.count
        for _ in 0..<count {
            pressKey(.tab, in: rig.window)
            #expect(rig.hasCanvasKeys)
        }
        #expect(rig.model.resolvedCardFocus.item == rig.model.cardFocusOrder.last)
        pressKey(.tab, in: rig.window)
        #expect(!rig.hasCanvasKeys)
        #expect(rig.model.resolvedCardFocus.item == nil)
    }

    /// With Keyboard navigation on, Tab focuses a card and the canvas keeps the keys; Return enters it,
    /// Tab reaches Add property, and Return opens its row with the cursor in the row's control;
    /// Escape comes back to Add property with the canvas holding the keys, and Escape again to the card.
    @Test func tabEntersACardAndEscapeWalksBack() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        pressKey(.tab, in: rig.window)
        #expect(rig.hasCanvasKeys)
        #expect(rig.model.canvasHasKeys)
        #expect(rig.model.resolvedCardFocus.item == rig.personID)
        #expect(rig.model.selection.ids.isEmpty)

        pressKey(.return, in: rig.window)
        #expect(rig.model.selection.activated == rig.personID)
        pressKey(.tab, in: rig.window)
        #expect(rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.model.entry.liveSubjectID == rig.personID && !rig.hasCanvasKeys }
        #expect(rig.model.entry.liveSubjectID == rig.personID)
        #expect(!rig.hasCanvasKeys)

        pressKey(.escape, in: rig.window)
        await rig.settle { rig.hasCanvasKeys }
        #expect(rig.hasCanvasKeys)
        #expect(rig.model.entry.liveSubjectID == nil)
        #expect(rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID)

        pressKey(.escape, in: rig.window)
        #expect(rig.model.resolvedCardFocus.item == rig.personID)
        #expect(rig.model.resolvedCardFocus.part == nil)
        #expect(rig.model.selection.activated == nil)
    }

    /// AC-2.7: a row added from the keyboard and saved, then Escape, leaves the canvas with the keys and the
    /// focus on Add property; Escape again goes up to the card.
    @Test func escapeAfterASavedRowReturnsToAddProperty() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        pressKey(.tab, in: rig.window)
        pressKey(.return, in: rig.window)
        pressKey(.tab, in: rig.window)
        #expect(rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        typeText("Farmer", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { !rig.writes.isEmpty }
        await rig.settle { rig.controller.step == .property && !rig.controller.draft.isSaving }
        #expect(rig.writes == ["addObservationsToCitation citationID=cit-1 observations=1"])

        for _ in 0..<3 where rig.controller.liveSubjectID != nil {
            pressKey(.escape, in: rig.window)
            await rig.settle()
        }
        #expect(rig.controller.liveSubjectID == nil)
        #expect(rig.hasCanvasKeys)
        #expect(rig.model.resolvedCardFocus.part == EvidenceSubjectCard.addPropertyActionID)
        pressKey(.escape, in: rig.window)
        #expect(rig.model.resolvedCardFocus.item == rig.personID)
        #expect(rig.model.resolvedCardFocus.part == nil)
    }

    /// The key view loop coming back (Shift-Tab) brings the keys to the canvas and focuses the last card.
    /// The rig's window never brings the keys in going forward (`selectNextKeyView` leaves the
    /// responder where it was), so the first card on a forward arrival is the pure
    /// `GraphCanvasFocus.arrive` check in `EvidenceGraphCardFocusTests`.
    @Test func theKeyViewLoopComingBackArrivesAtTheLastCard() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        rig.window.makeFirstResponder(rig.document)
        pressKey("\t", keyCode: 48, modifiers: .control, in: rig.window)
        rig.model.cardFocus = GraphCanvasFocus()
        rig.window.recalculateKeyViewLoop()
        for _ in 0..<12 where rig.window.firstResponder !== rig.document {
            rig.window.selectPreviousKeyView(nil)
        }
        #expect(rig.hasCanvasKeys)
        #expect(rig.model.resolvedCardFocus.item == rig.model.cardFocusOrder.last)
    }

    /// Control-Tab leaves the canvas for the window's next view whatever Tab does.
    @Test func aControlTabLeavesTheCanvas() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        pressKey("\t", keyCode: 48, modifiers: .control, in: rig.window)
        #expect(!rig.hasCanvasKeys)
        #expect(!rig.model.canvasHasKeys)
    }

    /// AC-2.3: Go to Cards from a float's focus ends with the canvas first responder, not the window the
    /// focus release leaves behind, and the first card focused.
    @Test func goToCardsFromAFloatKeepsTheCanvasKeys() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        rig.model.goTo(.palette)
        await rig.settle()
        // A float holds the keys now: a view of its own, not the canvas, the window or nothing.
        let holder = rig.window.firstResponder
        #expect(holder != nil && holder !== rig.window && holder !== rig.document)
        rig.model.goTo(.cards)
        await rig.settle { rig.hasCanvasKeys }
        for _ in 0..<10 { await mainQueueTurn() }
        #expect(rig.window.firstResponder === rig.document)
        #expect(rig.model.canvasHasKeys)
        #expect(rig.model.resolvedCardFocus.item == rig.model.cardFocusOrder.first)

        // And back to the toolbar: a float holds the keys again.
        rig.model.goTo(.palette)
        await rig.settle()
        let again = rig.window.firstResponder
        #expect(again != nil && again !== rig.window && again !== rig.document)
    }

    /// D-8: Escape on the cards after Go to Cards from a float clears the selection and writes no
    /// SwiftUI focus, which would resign the canvas: it keeps the keys, with a selection or without.
    @Test(arguments: [true, false])
    func escapeAfterGoToCardsFromAFloatKeepsTheCanvasKeys(selected: Bool) async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        rig.model.goTo(.palette)
        await rig.settle()
        rig.model.goTo(.cards)
        await rig.settle { rig.hasCanvasKeys }
        for _ in 0..<10 { await mainQueueTurn() }
        if selected { rig.model.selectSubject(id: personID) }
        pressKey(.escape, in: rig.window)
        await rig.settle()
        for _ in 0..<10 { await mainQueueTurn() }
        #expect(rig.model.selection.ids.isEmpty)
        #expect(rig.window.firstResponder === rig.document)
        #expect(rig.model.canvasHasKeys)
    }

    /// AC-1.3: the key view loop brings the keys in going forward after the Citations list: the first card
    /// is focused. The rig's window never makes that arrival itself (`selectNextKeyView` leaves the
    /// responder where it was), so the arrival is reported as the canvas reports it; the loop's order is
    /// the manual check.
    @Test func aForwardArrivalAfterTheCitationsFocusesTheFirstCard() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        rig.model.goTo(.citations)
        await rig.settle()
        rig.document.onKeysChanged(.gained(arrival: .next))
        #expect(rig.model.resolvedCardFocus.item == rig.model.cardFocusOrder.first)
    }

    // MARK: Render work (D-17)

    /// D-17: one card dragged over 40 moves does not re-run the page or the VoiceOver children per move.
    @Test func aDragDoesNotRerenderThePagePerMove() async throws {
        let rig = try await rig()
        let pointer = rig.document.pointer
        let target = try #require(pointer.hitTargets.first { $0.id == personID })
        let start = CGPoint(x: target.frame.minX + 24, y: target.frame.minY + 22)
        await rig.settle()
        rig.model.renderCounts.reset()
        var elementsBase = rig.document.items.elementsApplied
        // Nothing moves: the page stays still, too.
        for _ in 1...40 { await mainQueueTurn() }
        #expect(rig.model.renderCounts.count(.pageBody) <= 1)
        rig.model.renderCounts.reset()
        elementsBase = rig.document.items.elementsApplied
        pointer.mouseDown(gridPoint: start, windowPoint: .zero)
        for move in 1...40 {
            pointer.mouseDragged(gridPoint: CGPoint(x: start.x + CGFloat(move) * 6, y: start.y + CGFloat(move) * 2), windowPoint: .zero)
            await mainQueueTurn()
        }
        pointer.mouseUp(gridPoint: CGPoint(x: start.x + 240, y: start.y + 80), windowPoint: .zero)
        await rig.settle()
        // A per-render focused scene value looped the page 625 times on the closed branch; the model is one value.
        #expect(rig.model.renderCounts.count(.pageBody) <= 4)
        #expect(rig.model.renderCounts.count(.documentBody) <= 8)
        #expect(rig.model.renderCounts.count(.hitTargetsPublished) <= 4)
        #expect(rig.model.renderCounts.count(.spokenName) <= 32)
        #expect(rig.document.items.elementsApplied - elementsBase <= 6)
    }

    /// D-17: saving a property re-renders the page and builds spoken names a small constant number of times.
    @Test func savingAPropertyRerendersThePageAFewTimes() async throws {
        let rig = try await rig()
        rig.model.selectSubject(id: personID)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settleReveal()
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        typeText("Farmer", in: rig.window)
        rig.model.renderCounts.reset()
        let elementsBase = rig.document.items.elementsApplied
        pressKey(.return, in: rig.window)
        await rig.settle { !rig.writes.isEmpty }
        await rig.settle { rig.controller.step == .property && !rig.controller.draft.isSaving }
        #expect(rig.model.renderCounts.count(.pageBody) <= 4)
        #expect(rig.model.renderCounts.count(.documentBody) <= 10)
        #expect(rig.model.renderCounts.count(.hitTargetsPublished) <= 4)
        #expect(rig.model.renderCounts.count(.spokenName) <= 32)
        #expect(rig.document.items.elementsApplied - elementsBase <= 6)
    }

    /// A request for the keys reports one `.gained`, whether the canvas had them or not.
    @Test func aKeysRequestReportsOneGain() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { true }
        let report = rig.document.onKeysChanged
        var gains = 0
        rig.document.onKeysChanged = { change in
            if case .gained = change { gains += 1 }
            report(change)
        }
        let viewport = try #require((rig.document.enclosingScrollView as? GraphCanvasNSScrollView)?.viewport)
        rig.window.makeFirstResponder(nil)
        viewport.takeKeys(arrival: .next)
        #expect(rig.window.firstResponder === rig.document)
        #expect(gains == 1)

        viewport.takeKeys(arrival: .previous)
        #expect(gains == 2)
    }

    // MARK: VoiceOver children

    /// AC-5.2, AC-5.4, AC-5.6 (D-13, D-14): a card's children are its parts in order, a saved row's
    /// actions are its menu's, and the card's own actions are its buttons.
    @Test func aCardsChildrenCarryTheMenuActions() async throws {
        let rig = try await rig()
        rig.store.deleteImpactByID["obs-name"] = CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        reseedFocusGraph(rig.model, promoted: true)
        let john = FocusGraph.john
        func parts() -> [GraphCanvasAccessibilityElement] { rig.document.items.view(for: john)?.accessibilityParts ?? [] }
        #expect(await eventually(rig.host) { parts().count == 7 })
        let view = try #require(rig.document.items.view(for: john))
        let placed = try #require(rig.model.currentSnapshot()?.primary(id: john))
        let card = rig.model.displayText[subject: placed]
        let rows = placed.observations.map {
            EvidenceCardRowLayout.spoken(for: $0, orders: rig.model.session.nameFormat)
        }
        let edit = L10n.string(L10n.EvidenceGraph.editAccessibility)
        let add = L10n.string(L10n.EvidenceGraph.addProperty)
        let footer = try #require(card.footerActionName)
        let unpromote = L10n.string(L10n.Unpromote.button)
        #expect(parts().map { $0.accessibilityLabel() ?? "" } == [edit] + rows + [add, card.deleteActionName, footer, unpromote])
        #expect(view.accessibilityLabel() == card.accessibilityLabel)
        #expect(view.accessibilityCustomActions()?.map(\.name) == [edit, add, card.deleteActionName, footer, unpromote])

        // A saved row's actions are its right-click menu, and Delete… asks the Delete Impact question.
        let name = try #require(parts().first { $0.partID == FocusGraph.johnName })
        let menu = [L10n.EvidenceGraph.rowMenuEdit, L10n.EvidenceGraph.rowMenuMove, L10n.EvidenceGraph.rowMenuDelete]
        #expect(name.accessibilityCustomActions()?.map(\.name) == menu.map(L10n.string))
        _ = name.accessibilityCustomActions()?.last?.handler?()
        #expect(await eventually(rig.host) { rig.model.pendingImpact?.target.id == "obs-name" })
        rig.model.deleteImpact.cancel()

        // The filed card's Unpromote action asks to take the filing back; an unfiled card has none.
        let action = try #require(view.accessibilityCustomActions()?.first { $0.name == unpromote })
        _ = action.handler?()
        #expect(await eventually(rig.host) { rig.model.unpromote.pending != nil })
        reseedFocusGraph(rig.model)
        #expect(await eventually(rig.host) {
            rig.document.items.view(for: john)?.accessibilityCustomActions()?.map(\.name).contains(unpromote) == false
        })
    }

    /// AC-5.7 (D-15): the canvas reports the part or card its focus ring is on as its focused element.
    @Test func theCanvasReportsItsFocusedPart() async throws {
        let rig = try await rig()
        reseedFocusGraph(rig.model)
        let john = FocusGraph.john
        #expect(await eventually(rig.host) { rig.document.items.view(for: john)?.accessibilityParts.isEmpty == false })
        let view = try #require(rig.document.items.view(for: john))
        #expect(rig.document.accessibilityFocusedUIElement as AnyObject === rig.document)

        view.accessibilityFocus = .part(FocusGraph.johnName)
        let part = try #require(view.accessibilityParts.first { $0.partID == FocusGraph.johnName })
        #expect(rig.document.accessibilityFocusedUIElement as AnyObject === part)

        view.accessibilityFocus = .item
        #expect(rig.document.accessibilityFocusedUIElement as AnyObject === view)

        view.accessibilityFocus = nil
        #expect(rig.document.accessibilityFocusedUIElement as AnyObject === rig.document)
    }

    /// An open Add property row's controls come where the row is drawn, before the parts below it.
    @Test func theOpenRowsControlsStandInTheirPartsPlace() async throws {
        let rig = try await rig()
        let id = rig.personID
        #expect(await eventually(rig.host) { rig.document.items.view(for: id)?.accessibilityParts.isEmpty == false })
        rig.controller.open(.add(subjectID: id))
        /// Where the live controls stand among the children, and where Delete, the part after them, is.
        func places() -> (live: Int?, below: Int?, labels: [String]) {
            guard let view = rig.document.items.view(for: id) else { return (nil, nil, []) }
            let children = view.accessibilityChildren() ?? []
            return (
                children.firstIndex { $0 is NSView },
                view.accessibilityParts.firstIndex { $0.partID == EvidenceSubjectCard.deleteActionID },
                children.compactMap { ($0 as? GraphCanvasAccessibilityElement)?.accessibilityLabel() }
            )
        }
        let placed = await eventually(rig.host) {
            let now = places()
            return now.live != nil && now.live == now.below
        }
        #expect(placed)
        #expect(!places().labels.contains(L10n.string(L10n.EvidenceGraph.addProperty)))
    }

    /// With Keyboard navigation off Tab leaves the canvas as it did and no card is focused.
    @Test func tabWithKeyboardNavigationOffFocusesNoCard() async throws {
        let rig = try await rig()
        rig.document.keyboardNavigation = { false }
        pressKey(.tab, in: rig.window)
        #expect(!rig.hasCanvasKeys)
        #expect(rig.model.resolvedCardFocus.item == nil)
    }

    // MARK: Opening a row and moving the canvas

    private func scrollView(_ rig: Rig) throws -> NSScrollView {
        try #require(rig.document.enclosingScrollView)
    }

    private func cardFrame(_ rig: Rig) throws -> CGRect {
        let view = try #require(rig.document.items.view(for: rig.personID))
        return rig.document.convert(view.bounds, from: view)
    }

    /// The card's frame in document space, and the room the open row's list needs under it.
    private func cardAndListRoom(_ rig: Rig) throws -> CGRect {
        var frame = try cardFrame(rig)
        frame.size.height += GraphCanvasPickerListLayout.maxHeight(font: EvidenceCardFonts.field)
        return frame
    }

    private func scroll(_ rig: Rig, to origin: CGPoint) throws {
        let scrollView = try scrollView(rig)
        let clamped = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: origin, documentSize: rig.document.frame.size,
            visibleSize: scrollView.contentView.bounds.size
        )
        scrollView.contentView.scroll(to: clamped)
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    /// Opening a row zooms to 100% and brings the card, with room for its list, into view.
    @Test func openingARowPutsTheCardAt100PercentAndInView() async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        rig.model.selectSubject(id: personID)
        // Away from the document's top-left corner, so the card can be scrolled out of view.
        rig.model.moveSubjects([.init(
            subjectID: personID, from: CatalogGridCell(gridX: 0, gridY: 0), to: CatalogGridCell(gridX: 60, gridY: 60)
        )])
        await rig.settle { rig.cell == CatalogGridCell(gridX: 60, gridY: 60) }
        scrollView.magnification = GraphCanvasCamera.maxMagnification
        let card = try cardFrame(rig)
        try scroll(rig, to: CGPoint(x: card.maxX + 200, y: card.maxY + 200))
        #expect(!scrollView.documentVisibleRect.intersects(card))

        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settle { !(viewport(scrollView)?.isRevealing ?? true) && scrollView.magnification == 1 }
        #expect(scrollView.magnification == 1)
        #expect(scrollView.documentVisibleRect.contains(try cardAndListRoom(rig)))

        // A card already in view at 100% moves nothing.
        rig.controller.close()
        await rig.settle { rig.controller.liveSubjectID == nil }
        let origin = scrollView.documentVisibleRect.origin
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        #expect(scrollView.magnification == 1)
        #expect(scrollView.documentVisibleRect.origin == origin)
    }

    private func viewport(_ scrollView: NSScrollView) -> GraphCanvasViewportController? {
        (scrollView as? GraphCanvasNSScrollView)?.viewport
    }

    /// A reveal moves over a short time, landing on the camera it would jump to; with Reduce Motion
    /// it lands at once.
    @Test func aRevealAnimatesUnlessMotionIsReduced() async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        let viewport = try #require(viewport(scrollView))
        rig.model.moveSubjects([.init(
            subjectID: personID, from: CatalogGridCell(gridX: 0, gridY: 0), to: CatalogGridCell(gridX: 60, gridY: 60)
        )])
        await rig.settle { rig.cell == CatalogGridCell(gridX: 60, gridY: 60) }
        let card = try cardFrame(rig)
        let grid = card.offsetBy(dx: rig.document.contentOrigin.x, dy: rig.document.contentOrigin.y)
        func away() throws {
            scrollView.magnification = GraphCanvasCamera.maxMagnification
            try scroll(rig, to: CGPoint(x: card.maxX + 200, y: card.maxY + 200))
        }

        viewport.reducesMotion = { false }
        try away()
        let start = scrollView.documentVisibleRect.origin
        viewport.reveal(gridRect: grid, margin: 24, magnification: 1)
        #expect(viewport.revealDuration > 0)
        #expect(viewport.isRevealing)
        #expect(scrollView.magnification == GraphCanvasCamera.maxMagnification)
        #expect(scrollView.documentVisibleRect.origin == start)
        await rig.settle { !viewport.isRevealing }
        let landed = (scrollView.magnification, scrollView.documentVisibleRect.origin)
        #expect(landed.0 == 1)

        viewport.reducesMotion = { true }
        try away()
        viewport.reveal(gridRect: grid, margin: 24, magnification: 1)
        #expect(viewport.revealDuration == 0)
        #expect(!viewport.isRevealing)
        #expect(scrollView.magnification == landed.0)
        #expect(scrollView.documentVisibleRect.origin == landed.1)
    }

    /// A scroll, pan or zoom closes the open list; the row, its step and the query stay, and
    /// typing opens the list again.
    @Test func anyScrollOrZoomClosesTheOpenList() async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        rig.model.selectSubject(id: personID)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settleReveal()
        let picker = try #require(rig.controller.liveView?.currentPicker)
        typeText("occ", in: rig.window)
        #expect(picker.listFrameOnScreen != nil)

        let origin = scrollView.documentVisibleRect.origin
        try scroll(rig, to: CGPoint(x: origin.x + 40, y: origin.y + 40))
        #expect(picker.listFrameOnScreen == nil)
        #expect(rig.controller.liveSubjectID == personID)
        #expect(rig.controller.step == .property)
        #expect(picker.state.query == "occ")

        typeText("u", in: rig.window)
        #expect(picker.listFrameOnScreen != nil)

        scrollView.magnification = GraphCanvasCamera.maxMagnification
        #expect(picker.listFrameOnScreen == nil)
        #expect(picker.state.query == "occu")
        #expect(rig.controller.liveSubjectID == personID)
    }

    // MARK: A reveal's own camera frames

    /// The list hangs from the rect the row gives it: its top within a point of that rect's bottom on screen.
    private func listHangsUnderTheField(_ picker: GraphCanvasPickerView) -> Bool {
        guard let list = picker.listFrameOnScreen, let window = picker.window else { return false }
        let field = window.convertToScreen(picker.convert(picker.listAnchor?() ?? picker.bounds, to: nil))
        return abs(list.maxY - field.minY) <= 1
    }

    /// Keys typed while a row's opening animates are not lost: the reveal's own frames do not close
    /// the list, and it ends under the field.
    @Test func typingDuringARevealKeepsTheListUnderTheField() async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        let viewport = try #require(viewport(scrollView))
        viewport.reducesMotion = { false }
        scrollView.magnification = 0.5
        rig.model.selectSubject(id: personID)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        let picker = try #require(rig.controller.liveView?.currentPicker)
        #expect(viewport.isRevealing)
        typeText("occ", in: rig.window)
        await rig.settle { !viewport.isRevealing }
        #expect(scrollView.magnification == 1)
        #expect(picker.listFrameOnScreen != nil)
        #expect(listHangsUnderTheField(picker))
    }

    /// The researcher's own pan or zoom during a reveal stops it: the camera stays where they left it.
    @Test(arguments: [true, false])
    func aUserMoveStopsARunningReveal(pans: Bool) async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        let viewport = try #require(viewport(scrollView))
        rig.model.moveSubjects([.init(
            subjectID: personID, from: CatalogGridCell(gridX: 0, gridY: 0), to: CatalogGridCell(gridX: 60, gridY: 60)
        )])
        await rig.settle { rig.cell == CatalogGridCell(gridX: 60, gridY: 60) }
        let card = try cardFrame(rig)
        let grid = card.offsetBy(dx: rig.document.contentOrigin.x, dy: rig.document.contentOrigin.y)
        viewport.reducesMotion = { false }
        scrollView.magnification = GraphCanvasCamera.maxMagnification
        try scroll(rig, to: CGPoint(x: card.maxX + 200, y: card.maxY + 200))
        viewport.reveal(gridRect: grid, margin: 24, magnification: 1)
        #expect(viewport.isRevealing)
        if pans {
            viewport.panByViewDelta(CGSize(width: 30, height: 30))
        } else {
            let center = rig.document.convert(CGPoint(x: scrollView.documentVisibleRect.midX, y: scrollView.documentVisibleRect.midY), to: nil)
            (scrollView as? GraphCanvasNSScrollView)?.zoom(to: 2, windowLocation: center)
        }
        #expect(!viewport.isRevealing)
        let left = (scrollView.magnification, scrollView.documentVisibleRect.origin)
        try await Task.sleep(for: .seconds(PVMotion.durationReveal + 0.15))
        #expect(scrollView.magnification == left.0)
        #expect(scrollView.documentVisibleRect.origin == left.1)
    }

    /// Only a new open moves the camera: the fresh row after a save leaves it where it is.
    @Test func aSaveLeavesTheCameraWhereItIs() async throws {
        let rig = try await rig()
        let scrollView = try scrollView(rig)
        rig.model.selectSubject(id: personID)
        rig.controller.open(.add(subjectID: personID))
        await rig.settle { rig.controller.liveView?.currentPicker != nil }
        await rig.settleReveal()
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { rig.controller.step == .value }
        typeText("Farmer", in: rig.window)
        let origin = scrollView.documentVisibleRect.origin
        try scroll(rig, to: CGPoint(x: origin.x + 120, y: origin.y + 120))
        let away = (scrollView.magnification, scrollView.documentVisibleRect.origin)
        pressKey(.return, in: rig.window)
        await rig.settle { !rig.writes.isEmpty }
        await rig.settle { rig.controller.step == .property && !rig.controller.draft.isSaving }
        await rig.settleReveal()
        #expect(scrollView.magnification == away.0)
        #expect(scrollView.documentVisibleRect.origin == away.1)
    }
}
