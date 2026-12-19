import AppKit
import Testing
@testable import Provenencia

/// The open row on a real card in a hosted canvas: the keys a researcher presses, the cursor after
/// each step, and what the card says after a save.
@Suite(.hostedWindows, .serialized)
@MainActor
struct EvidenceCardLiveRowHostedTests {
    private let projectDir = "/tmp/evidence-card-live-row.provenencia"
    private let graphID = "g-1"
    private let personID = "sub-person-1"

    @MainActor
    private struct Rig {
        let harness: EvidenceCardEntryHarness
        let window: NSWindow
        let document: GraphCanvasDocumentView
        let personID: String
        let graphID: String

        var controller: EvidenceCardEntryController { harness.controller }
        var live: EvidenceCardLiveRowView? { controller.liveView }

        /// What the graph's document does on a change: the card with its open row, then the live row.
        func push(hovered: String? = nil) {
            var placed = harness.snapshot.primary(id: personID)!
            placed.observations = harness.store.observationsByGraph[graphID] ?? []
            placed.isCited = !placed.observations.isEmpty
            let card = EvidenceCanvasCard(
                placed: .subject(placed), text: EvidenceCardText(subject: placed),
                state: EvidenceCanvasCard.State(
                    isSelected: true, isActivated: false, isConnectingFrom: false, isDragging: false,
                    availability: .ready, openRow: controller.openRows(for: [personID])[personID],
                    hoveredActionID: hovered, pressedActionID: nil
                )
            )
            document.items.update([
                GraphCanvasItem(
                    id: personID, origin: CGPoint(x: 100, y: 100), model: card,
                    makeView: { EvidenceCardView(card: card) }
                ),
            ])
            // The document's own publish: the card's rows and buttons become its VoiceOver children.
            if let view = document.items.view(for: personID) as? EvidenceCardView {
                document.pointer.hitTargets = EvidenceGraphDocumentBody.hitTargets(
                    subjects: [placed], bridges: [], layouts: [personID: view.layout], availability: .ready,
                    text: EvidenceGraphText(snapshot: EvidenceGraphSnapshot(graphId: graphID, subjects: [placed]))
                )
            }
            document.items.live = controller.liveSubjectID.flatMap { id in
                controller.liveView.map { GraphCanvasLive(id: id, content: $0) }
            }
        }

        /// Lets the async step a key started finish, then pushes as the document would.
        func settle(until condition: () -> Bool = { true }) async {
            _ = await waitUntil(timeout: .seconds(5)) { condition() }
            await mainQueueTurn()
            push()
        }

        /// Whether the cursor is in `keyView`: the field itself, or its field editor while it is edited.
        func hasCursor(_ keyView: NSView?) -> Bool {
            guard let keyView else { return false }
            return window.firstResponder === keyView || (window.firstResponder as? NSTextView)?.delegate === keyView
        }

        /// What VoiceOver reads for the card's children, in order: its rows and buttons.
        var childLabels: [String] {
            (document.items.view(for: personID)?.accessibilityParts ?? []).map { $0.accessibilityLabel() ?? "" }
        }

        var controlKeyView: NSView? { live?.control.flatMap { ($0 as? GraphCanvasPickerView)?.keyView ?? ($0 as? GraphCanvasInputView)?.keyView } }
    }

    /// The card with its row open: a new one, or an edit of the saved row `editing` among `observations`.
    private func rig(
        warmsTerms: Bool = true, observations: [CatalogObservation] = [], editing: String? = nil
    ) async -> Rig {
        let harness = await EvidenceCardEntryHarness(
            projectDir: projectDir, graphID: graphID, personID: personID, warmsTerms: warmsTerms,
            observations: observations
        )
        let scroll = GraphCanvasNSScrollView(frame: CGRect(x: 0, y: 0, width: 800, height: 600))
        let document = GraphCanvasDocumentView(
            pointer: GraphCanvasPointerController(), frame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )
        scroll.documentView = document
        let window = hostInBorderlessWindow(nsView: scroll, size: scroll.frame.size)
        let visible = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        window.setFrameOrigin(CGPoint(x: visible.minX + 40, y: visible.maxY - 700))
        let rig = Rig(harness: harness, window: window, document: document, personID: personID, graphID: graphID)
        if let editing {
            harness.controller.open(.edit(observationID: editing, subjectID: personID))
        } else {
            harness.controller.open(.add(subjectID: personID))
        }
        rig.push()
        return rig
    }

    @Test func keyFlow() async throws {
        let rig = await rig()
        let controller = rig.controller

        // AC-1.1: the property picker has the cursor, and no list shows.
        let picker = try #require(rig.live?.currentPicker)
        #expect(rig.hasCursor(picker.keyView))
        #expect(picker.listFrameOnScreen == nil)

        // AC-1.2, AC-1.3: "occ" lists Occupation; Return takes it to the value, cursor in it.
        typeText("occ", in: rig.window)
        #expect(picker.listFrameOnScreen != nil)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        #expect(controller.propertyLabel == "Occupation")
        let input = try #require(rig.live?.currentInput)
        #expect(rig.hasCursor(input.keyView))

        // Tab goes to the Negative checkbox and the next Tab comes back to the field.
        pressKey(.tab, in: rig.window)
        #expect(rig.window.firstResponder === rig.live?.currentCheckbox)
        pressKey(.tab, in: rig.window)
        #expect(rig.hasCursor(rig.controlKeyView))

        // AC-2.1: Escape returns to the property step with the Property kept; Return goes back.
        typeText("Hale", in: rig.window)
        #expect(controller.draft.value?.values.valueFields.valueText == "Hale")
        pressKey(.escape, in: rig.window)
        await rig.settle { controller.step == .property }
        let kept = try #require(rig.live?.currentPicker)
        #expect(kept.text == "Occupation")
        #expect(kept.listFrameOnScreen == nil)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        #expect(rig.live?.currentInput?.text == "")
        typeText("Farm", in: rig.window)

        // AC-1.4: Return on a typed value writes one Observation; a fresh property step has the cursor.
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        await rig.settle { controller.step == .property }
        #expect(writes(rig.harness.store) == ["addObservationsToCitation citationID=cit-1 observations=1"])
        let fresh = try #require(rig.live?.currentPicker)
        #expect(rig.hasCursor(fresh.keyView))
        // The card now names the saved row.
        #expect(rig.childLabels.contains { $0.contains("Occupation") })

        // AC-2.3: Escape clears the query, a second one closes the row.
        typeText("occ", in: rig.window)
        pressKey(.escape, in: rig.window)
        #expect(fresh.text.isEmpty)
        #expect(controller.liveSubjectID == personID)
        pressKey(.escape, in: rig.window)
        await rig.settle { controller.liveSubjectID == nil }
        #expect(rig.document.items.view(for: personID)?.isLive == false)
    }

    /// An edit opens on the saved value, selected; Return saves it onto the row, which reads the new
    /// value at rest; Escape puts the row back as it was.
    @Test func editKeyFlow() async throws {
        let age = entryObservation(
            id: "obs-age", citationID: "cit-1", subjectID: personID, property: entryAge, valueInteger: 42
        )
        let rig = await rig(observations: [age], editing: "obs-age")
        let controller = rig.controller

        let input = try #require(rig.live?.currentInput)
        #expect(input.text == "42")
        #expect(rig.hasCursor(input.keyView))
        let editor = try #require(rig.window.firstResponder as? NSTextView)
        #expect(editor.selectedRange() == NSRange(location: 0, length: 2))

        typeText("43", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { !controller.draft.isOpen }
        #expect(rig.harness.store.script.calls(CoreMethod.updateObservation).count == 1)
        #expect(controller.liveSubjectID == nil)
        #expect(rig.childLabels.contains { $0.contains("Age, 43") })

        // Escape closes an edit with nothing written.
        controller.open(.edit(observationID: "obs-age", subjectID: personID))
        rig.push()
        typeText("44", in: rig.window)
        pressKey(.escape, in: rig.window)
        await rig.settle { !controller.draft.isOpen }
        #expect(rig.harness.store.script.calls(CoreMethod.updateObservation).count == 1)
        #expect(rig.childLabels.contains { $0.contains("Age, 43") })
    }

    /// An edit of a term row opens before the Property's terms are read: its saved term shows when they land.
    @Test func aTermEditShowsItsTermWhenTheTermsLoadLate() async throws {
        let role = entryObservation(
            id: "obs-role", citationID: "cit-1", subjectID: personID, property: entryRole,
            valueTermID: entryWitnessTerm.id
        )
        let rig = await rig(warmsTerms: false, observations: [role], editing: "obs-role")
        let picker = try #require(rig.live?.currentPicker)
        await rig.settle { !picker.options.isEmpty }
        #expect(picker.text == "Witness")
    }

    /// The Negative checkbox's keys and clicks, its save, and where the cursor goes.
    @Test func negativeKeyFlow() async throws {
        let rig = await rig()
        let controller = rig.controller

        // Occupation, "Miner", Tab: the checkbox has the cursor; Space checks it; Return saves it negative.
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        let box = try #require(rig.live?.currentCheckbox)
        #expect(!box.isOn)
        #expect(rig.live?.stops.count == 2)
        typeText("Miner", in: rig.window)
        pressKey(.tab, in: rig.window)
        #expect(rig.window.firstResponder === box)
        pressKey(.space, in: rig.window)
        #expect(box.isOn)
        #expect(controller.isNegative)
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        await rig.settle { controller.step == .property }
        #expect(writes(rig.harness.store).count == 1)
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueText == "Miner")
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.polarity == ObservationPolarity.negative.rawValue)
        let fresh = try #require(rig.live?.currentPicker)
        #expect(rig.hasCursor(fresh.keyView))
        #expect(rig.live?.currentCheckbox == nil)

        // Again: Tab, Tab returns to the field with "Miner" kept; Tab, Escape goes to the property step.
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        #expect(rig.live?.currentCheckbox?.isOn == false)
        typeText("Miner", in: rig.window)
        pressKey(.tab, in: rig.window)
        pressKey(.tab, in: rig.window)
        #expect(rig.hasCursor(rig.controlKeyView))
        #expect(rig.live?.currentInput?.text == "Miner")
        pressKey(.tab, in: rig.window)
        pressKey(.escape, in: rig.window)
        await rig.settle { controller.step == .property }
        #expect(controller.propertyLabel == "Occupation")

        // A term: a click checks Negative and the field keeps the cursor; Return on the pick saves it negative.
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        let termBox = try #require(rig.live?.currentCheckbox)
        click(termBox, in: rig.window)
        #expect(termBox.isOn)
        #expect(rig.hasCursor(rig.controlKeyView))
        typeText("wit", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { writes(rig.harness.store).count == 2 }
        let saved = rig.harness.store.observationsByGraph[graphID]?.last
        #expect(saved?.valueTermID == entryWitnessTerm.id)
        #expect(saved?.polarity == ObservationPolarity.negative.rawValue)
        await rig.settle { controller.step == .property }

        // A yes or no has no checkbox, and Tab stays in the picker.
        controller.choose(propertyID: entryCanRead.id)
        await rig.settle { controller.step == .value }
        #expect(rig.live?.currentCheckbox == nil)
        #expect(rig.live?.stops.count == 1)
        pressKey(.tab, in: rig.window)
        #expect(rig.hasCursor(rig.controlKeyView))
        pressKey(.escape, in: rig.window)
        await rig.settle { controller.step == .property }

        // A save started from the checkbox hides it, and the field has the cursor.
        let hold = rig.harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        controller.choose(propertyID: entryOccupation.id)
        await rig.settle { controller.step == .value }
        typeText("Miner", in: rig.window)
        pressKey(.tab, in: rig.window)
        let holder = try #require(rig.live?.currentCheckbox)
        #expect(rig.window.firstResponder === holder)
        pressKey(.return, in: rig.window)
        await hold.untilSuspended(1)
        rig.push()
        #expect(controller.draft.isSaving)
        #expect(holder.isHidden)
        #expect(rig.hasCursor(rig.controlKeyView))
        #expect(rig.live?.stops.count == 1)
        hold.release()
        await rig.settle { writes(rig.harness.store).count == 3 }
        await rig.settle { controller.step == .property && !controller.draft.isSaving }
    }

    @Test func aYesOrNoSavesOnReturnAndReturnWithNothingHighlightedWritesNothing() async throws {
        let rig = await rig()
        let controller = rig.controller
        typeText("can", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        let choice = try #require(rig.live?.currentPicker)
        #expect(rig.hasCursor(choice.keyView))
        #expect(choice.listFrameOnScreen == nil)

        // Nothing highlighted: Return writes nothing.
        pressKey(.return, in: rig.window)
        await rig.settle()
        #expect(writes(rig.harness.store).isEmpty)

        typeText("y", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueBoolean == true)
    }

    /// A hover, a cleared error or a save's start re-pushes the card: the cursor and the typed text stay.
    @Test func aRepaintWhileTypingKeepsTheCursorTheTextAndTheList() async throws {
        let rig = await rig()
        let controller = rig.controller
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        typeText("Hal", in: rig.window)
        rig.push(hovered: EvidenceSubjectCard.addPropertyActionID)
        typeText("e", in: rig.window)
        #expect(controller.draft.value?.values.valueFields.valueText == "Hale")
        #expect(rig.hasCursor(rig.controlKeyView))

        // A term picker keeps its list open across the same push.
        pressKey(.escape, in: rig.window)
        await rig.settle { controller.step == .property }
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        typeText("Wi", in: rig.window)
        let picker = try #require(rig.live?.currentPicker)
        #expect(picker.listFrameOnScreen != nil)
        rig.push(hovered: EvidenceSubjectCard.addPropertyActionID)
        #expect(picker.listFrameOnScreen != nil)
        #expect(rig.hasCursor(picker.keyView))
    }

    /// The field keeps the cursor through a save, and its keys do nothing meanwhile.
    @Test func theFieldKeepsTheCursorDuringASave() async throws {
        let rig = await rig()
        let controller = rig.controller
        let hold = rig.harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        typeText("Farm", in: rig.window)
        pressKey(.return, in: rig.window)
        await hold.untilSuspended(1)
        rig.push()
        #expect(controller.draft.isSaving)
        #expect(rig.hasCursor(rig.controlKeyView))
        typeText("x", in: rig.window)
        #expect(controller.draft.value?.values.valueFields.valueText == "Farm")
        #expect(rig.live?.currentInput?.text == "Farm")
        hold.release()
        await rig.settle { !writes(rig.harness.store).isEmpty }
        await rig.settle { controller.step == .property && !controller.draft.isSaving }
        #expect(writes(rig.harness.store).count == 1)
        #expect(rig.hasCursor(rig.controlKeyView))
    }

    /// New term… keeps what was typed as the new term's label and in the picker, and the made term
    /// becomes the value that Return saves.
    @Test func newTermCarriesTheTypedQuery() async throws {
        let rig = await rig()
        let controller = rig.controller
        var asked: ObservationNewTermDraft?
        controller.onNewTerm = { asked = $0 }
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        typeText("Cooper", in: rig.window)
        let picker = try #require(rig.live?.currentPicker)
        pressKey(.return, in: rig.window)
        #expect(asked == ObservationNewTermDraft(propertyID: entryRole.id, label: "Cooper"))
        #expect(picker.text == "Cooper")
        // The sheet's Cancel gives the cursor back; the picker still reads what was typed.
        controller.refocus()
        #expect(picker.text == "Cooper")

        let term = try await rig.harness.model.addTerm(propertyID: entryRole.id, label: "Cooper")
        // The fake store's write returns no effects, so the term list is read again by hand.
        rig.harness.session.setQueryValue(
            .propertyTerms(project: rig.harness.session.projectKey, propertyId: entryRole.id),
            value: [entryWitnessTerm, term]
        )
        await rig.settle()
        controller.finishNewTerm(term)
        await rig.settle()
        #expect(picker.text == "Cooper")
        // A retype lists the new term, and Return takes it and saves.
        pressKey(.escape, in: rig.window)
        typeText("Coo", in: rig.window)
        #expect(picker.listFrameOnScreen != nil)
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueTermID == term.id)
    }

    /// A term made in the New term sheet is held in the field, and a plain Return saves it.
    @Test func aMadeTermSavesOnReturn() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.onNewTerm = { _ in }
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        typeText("Cooper", in: rig.window)
        let picker = try #require(rig.live?.currentPicker)
        pressKey(.return, in: rig.window)

        let term = try await rig.harness.model.addTerm(propertyID: entryRole.id, label: "Cooper")
        controller.finishNewTerm(term)
        await rig.settle()
        #expect(picker.text == "Cooper")
        #expect(writes(rig.harness.store).isEmpty)
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        #expect(writes(rig.harness.store).count == 1)
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueTermID == term.id)
    }

    /// A yes or no with no match has no list to show, and says what it takes.
    @Test func aYesOrNoWithNoMatchKeepsItsListClosed() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryCanRead.id)
        await rig.settle { controller.step == .value }
        let choice = try #require(rig.live?.currentPicker)
        typeText("zzz", in: rig.window)
        #expect(choice.listFrameOnScreen == nil)
        #expect(writes(rig.harness.store).isEmpty)
    }

    /// A term list that loads after the row chose its Property fills the open picker, keeping what was typed.
    @Test func theTermListFillsWhenItsTermsLoad() async throws {
        let rig = await rig(warmsTerms: false)
        let controller = rig.controller
        let spouse = CatalogPropertyTerm(
            id: "term-spouse", propertyID: entryRole.id, key: "spouse", origin: "provenencia",
            label: "Spouse", description: ""
        )
        rig.harness.store.propertyTermsByProperty[entryRole.id] = [entryWitnessTerm, spouse]
        let hold = rig.harness.store.script.hold(CoreMethod.listPropertyTerms)
        hold.isOn = true
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        #expect(await waitUntil(timeout: .seconds(5)) { hold.count >= 1 })
        let picker = try #require(rig.live?.currentPicker)
        #expect(picker.options.isEmpty)

        typeText("spo", in: rig.window)
        hold.isOn = false
        while hold.count > 0 { hold.release() }
        await rig.settle { !picker.options.isEmpty }
        #expect(picker.options.map(\.label) == ["Witness", "Spouse"])
        #expect(picker.state.query == "spo")
        #expect(picker.listFrameOnScreen != nil)

        // Spouse is listed above New term…: Return takes it.
        pressKey(.return, in: rig.window)
        await rig.settle { !writes(rig.harness.store).isEmpty }
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueTermID == spouse.id)
    }

    // MARK: The row is a form

    /// Tab on a highlighted term fills the field without saving and moves to Negative; Space, Return saves.
    @Test func tabTakesTheHighlightedTermAndMovesToNegative() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        let picker = try #require(rig.live?.currentPicker)
        typeText("wit", in: rig.window)
        pressKey(.tab, in: rig.window)
        #expect(picker.text == "Witness")
        #expect(picker.listFrameOnScreen == nil)
        #expect(rig.window.firstResponder === rig.live?.currentCheckbox)
        #expect(controller.draft.value?.values.valueFields.valueTermID == entryWitnessTerm.id)
        await rig.settle()
        #expect(writes(rig.harness.store).isEmpty)
        pressKey(.space, in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { writes(rig.harness.store).count == 1 }
        let saved = rig.harness.store.observationsByGraph[graphID]?.last
        #expect(saved?.valueTermID == entryWitnessTerm.id)
        #expect(saved?.polarity == ObservationPolarity.negative.rawValue)
    }

    /// A click on a list row fills the field and keeps the cursor there; Return saves.
    @Test func clickOnATermFillsOnly() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        let picker = try #require(rig.live?.currentPicker)
        typeText("wit", in: rig.window)
        let list = picker.listView
        let layout = GraphCanvasPickerListLayout(width: list.bounds.width, font: EvidenceCardFonts.field, rowCount: 1)
        let popup = try #require(list.window)
        click(list, at: CGPoint(x: 20, y: layout.rowRect(slot: 0).midY), in: popup)
        #expect(picker.text == "Witness")
        #expect(picker.listFrameOnScreen == nil)
        #expect(rig.hasCursor(picker.keyView))
        await rig.settle()
        #expect(writes(rig.harness.store).isEmpty)
        pressKey(.return, in: rig.window)
        await rig.settle { writes(rig.harness.store).count == 1 }
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.valueTermID == entryWitnessTerm.id)
    }

    /// Escape after a Tab took a term lets the pick go: the field is empty and a Return writes nothing.
    @Test func escapeAfterAPickLetsItGo() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryRole.id)
        await rig.settle { controller.step == .value }
        let picker = try #require(rig.live?.currentPicker)
        typeText("wit", in: rig.window)
        pressKey(.tab, in: rig.window)
        pressKey(.shiftTab, in: rig.window)
        #expect(picker.text == "Witness")
        pressKey(.escape, in: rig.window)
        #expect(picker.text.isEmpty)
        #expect(controller.draft.value?.values.valueFields.valueTermID == "")
        pressKey(.return, in: rig.window)
        await rig.settle()
        #expect(writes(rig.harness.store).isEmpty)
    }

    /// The same for a yes or no.
    @Test func escapeAfterAYesOrNoLetsItGo() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryCanRead.id)
        await rig.settle { controller.step == .value }
        let picker = try #require(rig.live?.currentPicker)
        typeText("y", in: rig.window)
        pressKey(.tab, in: rig.window)
        #expect(picker.text == PropertyValueType.booleanText(true))
        pressKey(.escape, in: rig.window)
        #expect(picker.text.isEmpty)
        #expect(controller.draft.value?.values.valueFields.valueBoolean == nil)
        pressKey(.return, in: rig.window)
        await rig.settle()
        #expect(writes(rig.harness.store).isEmpty)
    }

    /// Tab on a highlighted Property takes it to the value step, cursor in the value control, nothing written.
    @Test func tabOnAHighlightedPropertyGoesToTheValue() async throws {
        let rig = await rig()
        let controller = rig.controller
        typeText("occ", in: rig.window)
        pressKey(.tab, in: rig.window)
        await rig.settle { controller.step == .value }
        #expect(controller.propertyLabel == "Occupation")
        #expect(rig.hasCursor(rig.live?.currentInput?.keyView))
        #expect(writes(rig.harness.store).isEmpty)
    }

    /// A yes or no held with Tab still reads in the field after a failed save rebuilds the row.
    @Test func aHeldYesOrNoShowsAfterAFailedSave() async throws {
        let rig = await rig()
        let controller = rig.controller
        controller.choose(propertyID: entryCanRead.id)
        await rig.settle { controller.step == .value }
        typeText("y", in: rig.window)
        pressKey(.tab, in: rig.window)
        rig.harness.store.addObservationsToCitationError = WriteFailed()
        pressKey(.return, in: rig.window)
        await rig.settle { controller.draft.error != nil }
        #expect(rig.live?.currentPicker?.text == PropertyValueType.booleanText(true))
    }

    /// Return submits from Negative too.
    @Test func returnOnNegativeSubmits() async throws {
        let rig = await rig()
        let controller = rig.controller
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { controller.step == .value }
        typeText("Miner", in: rig.window)
        pressKey(.tab, in: rig.window)
        pressKey(.return, in: rig.window)
        await rig.settle { writes(rig.harness.store).count == 1 }
        #expect(rig.harness.store.observationsByGraph[graphID]?.last?.polarity == ObservationPolarity.positive.rawValue)
    }
}
