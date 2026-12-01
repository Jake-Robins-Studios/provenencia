import Foundation
import Testing
@testable import Provenencia

/// The metadata board and its page-level dialogs, driven against a test host so
/// the contract is the `MetadataBoardHost` protocol, not any store.
@Suite
@MainActor
struct MetadataBoardModelTests {
    private let invalid = catalogMetadataRefusal()
    private let boom = CoreInvokeError.failed(status: 2)

    @Test func saveFillsSuggestionThenReportsWrite() async {
        let host = TestMetadataBoardHost(entries: [catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), suggested: true)])
        let saved = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), "Mary Robins", suggested: true)
        host.setResult = [saved]
        let board = MetadataBoardModel(host: host)
        board.drafts["f-author"] = "Mary Robins"

        await board.save(fieldID: "f-author")

        #expect(host.calls == [.clearFailure, .set("f-author", "Mary Robins", nil), .didWrite])
        #expect(host.entries == [saved])
        #expect(host.entriesAtDidWrite == [saved])
        #expect(board.drafts["f-author"] == "Mary Robins")
        #expect(board.suggested.isEmpty)
        #expect(board.saved == [saved])
    }

    /// T-9: rows a re-read brings reset the board's edit and add-row state, as a type change does.
    @Test func rereadRowsResetsDrafts() async throws {
        let a = catalogMetadataField("a", label: "A")
        let b = catalogMetadataField("b", label: "B")
        let host = MetadataDraftHost(entries: [catalogMetadataEntry(a, "1")], fields: [a, b])
        host.annotate = { _ in
            [catalogMetadataEntry(a, "1"), catalogMetadataEntry(b, suggested: true, order: 1)]
        }
        let board = MetadataBoardModel(host: host)
        board.beginEdit(fieldID: "a")
        #expect(board.editingFieldID == "a")
        await board.rereadRows(on: host)
        #expect(board.editingFieldID == nil)

        host.entries = [catalogMetadataEntry(a, "1")]
        board.openAddRow()
        board.pickAddRowField("b")
        await board.rereadRows(on: host)
        #expect(board.addRow?.fieldID == "")
        #expect(board.addRow?.takenFieldLabel == "B")
        #expect(host.rowsState == .idle)
    }

    /// T-6: a saved row draws the list-below mark at rest only, and the legend shows while any row at rest carries it.
    @Test func listBelowShowsAtRest() {
        let a = catalogMetadataField("a", label: "A")
        let b = catalogMetadataField("b", label: "B")
        let c = catalogMetadataField("c", label: "C")
        let marked = [catalogMetadataEntry(a, "1", listBelow: true), catalogMetadataEntry(b, "2", listBelow: true), catalogMetadataEntry(c, "3")]
        let board = MetadataBoardModel(host: TestMetadataBoardHost(entries: marked))
        #expect(board.showsListBelow(marked[0]) && board.showsListBelow(marked[1]) && !board.showsListBelow(marked[2]))
        #expect(board.showsListBelowLegend)

        board.beginEdit(fieldID: "a")
        #expect(!board.showsListBelow(marked[0]))
        #expect(board.showsListBelowLegend)

        let only = [catalogMetadataEntry(a, "1", listBelow: true), catalogMetadataEntry(c, "3")]
        let single = MetadataBoardModel(host: TestMetadataBoardHost(entries: only))
        single.beginEdit(fieldID: "a")
        #expect(!single.showsListBelowLegend)
        single.cancelEdit()
        #expect(single.showsListBelowLegend)

        let onlyB = [catalogMetadataEntry(a, "1"), catalogMetadataEntry(b, "2", listBelow: true)]
        let second = MetadataBoardModel(host: TestMetadataBoardHost(entries: onlyB))
        second.beginEdit(fieldID: "b")
        #expect(!second.showsListBelowLegend)

        let none = MetadataBoardModel(host: TestMetadataBoardHost(entries: [catalogMetadataEntry(c, "3")]))
        #expect(!none.showsListBelowLegend)
    }

    /// T-5: saving an edited row sends the mark the row holds; the add row sends none.
    @Test func saveSendsTheHeldMark() async {
        let provider = catalogMetadataField("provider", label: "Provider")
        let host = TestMetadataBoardHost(entries: [catalogMetadataEntry(provider, "Ancestry", mark: .supplied)])
        let board = MetadataBoardModel(host: host)
        board.drafts["provider"] = "Ancestors"

        await board.save(fieldID: "provider")
        #expect(host.calls.contains(.set("provider", "Ancestors", .supplied)))

        _ = await board.add(fieldID: "film", valueText: "7")
        #expect(host.calls.contains(.set("film", "7", nil)))
    }

    /// A draft host's rows replaced after a write: the board's buffers read the stored text, not the old one.
    @Test func markSavedRefreshesTheBuffers() {
        let provider = catalogMetadataField("provider", label: "Provider")
        let host = MetadataDraftHost(
            entries: [catalogMetadataEntry(provider, "Ancestry", mark: .unknown)], fields: [provider]
        )
        let board = MetadataBoardModel(host: host)
        board.resetDrafts()
        board.drafts["provider"] = "Ancestors"
        board.resetDrafts()
        #expect(board.drafts["provider"] == "Ancestry")

        board.markSaved([catalogMetadataEntry(provider, "FamilySearch")], on: host)

        #expect(board.drafts["provider"] == "FamilySearch")
        #expect(host.entries.first?.mark == nil)
    }

    @Test func reorderFailureRevertsAndShowsFailure() async {
        let a = catalogMetadataEntry(catalogMetadataField("f-a", label: "A"), "1", order: 0)
        let b = catalogMetadataEntry(catalogMetadataField("f-b", label: "B"), "2", order: 1)
        let host = TestMetadataBoardHost(entries: [a, b])
        host.reorderError = boom
        host.failureText = "Boom"
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        await board.settleReorders()

        #expect(host.entries == [a, b])
        #expect(host.calls.filter { $0 == .showFailure("Boom") }.count == 1)
        #expect(!host.calls.contains(.didWrite))
    }

    private func fourRows() -> [CatalogMetadataEntry] {
        ["A", "B", "C", "D"].enumerated().map { index, name in
            catalogMetadataEntry(catalogMetadataField("f-\(name)", label: name), "\(index)", order: Int32(index))
        }
    }

    private func ids(_ rows: [CatalogMetadataEntry]) -> [String] { rows.map(\.field.id) }

    @Test func quickMovesWriteInOrder() async {
        let host = TestMetadataBoardHost(entries: fourRows())
        host.holdsReorders = true
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        board.moveSaved(from: IndexSet(integer: 2), to: 4)
        #expect(ids(host.entries) == ["f-B", "f-C", "f-D", "f-A"])

        for _ in 0..<3 {
            await host.heldReorder()
            #expect(ids(host.entries) == ["f-B", "f-C", "f-D", "f-A"])
            host.releaseReorder()
            await Task.yield()
        }
        await board.settleReorders()

        #expect(host.calls.compactMap { call -> [String]? in
            if case .reorder(let order) = call { order } else { nil }
        } == [["f-B", "f-A", "f-C", "f-D"], ["f-B", "f-C", "f-A", "f-D"], ["f-B", "f-C", "f-D", "f-A"]])
        #expect(ids(host.entries) == ["f-B", "f-C", "f-D", "f-A"])
        #expect(host.calls.filter { $0 == .didWrite }.count == 1)
        #expect(ids(host.entriesAtDidWrite) == ["f-B", "f-C", "f-D", "f-A"])
    }

    @Test func failedMoveRevertsToTheLastReply() async {
        let host = TestMetadataBoardHost(entries: fourRows())
        host.reorderFailsOnCall = 2
        host.failureText = "Boom"
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        board.moveSaved(from: IndexSet(integer: 2), to: 4)
        await board.settleReorders()

        #expect(ids(host.entries) == ["f-B", "f-A", "f-C", "f-D"])
        #expect(host.calls.filter { if case .reorder = $0 { true } else { false } }.count == 2)
        #expect(host.calls.filter { $0 == .didWrite }.count == 1)
        #expect(ids(host.entriesAtDidWrite) == ["f-B", "f-A", "f-C", "f-D"])
        #expect(host.calls.filter { $0 == .showFailure("Boom") }.count == 1)
    }

    @Test func firstFailureRevertsToTheBase() async {
        let host = TestMetadataBoardHost(entries: Array(fourRows().prefix(3)))
        host.reorderFailsOnCall = 1
        let board = MetadataBoardModel(host: host)
        let before = host.entries

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        await board.settleReorders()

        #expect(host.entries == before)
        #expect(host.calls.filter { if case .reorder = $0 { true } else { false } }.count == 1)
        #expect(!host.calls.contains(.didWrite))
    }

    @Test func aMoveAfterAFailureStartsAgain() async {
        let host = TestMetadataBoardHost(entries: fourRows())
        host.reorderFailsOnCall = 2
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        await board.settleReorders()
        #expect(ids(host.entries) == ["f-B", "f-A", "f-C", "f-D"])

        board.moveSaved(from: IndexSet(integer: 3), to: 2)
        await board.settleReorders()
        #expect(host.calls.last { if case .reorder = $0 { true } else { false } } == .reorder(["f-B", "f-A", "f-D", "f-C"]))
        #expect(ids(host.entries) == ["f-B", "f-A", "f-D", "f-C"])
    }

    @Test func queuedMovesStillWriteWhenTheBoardGoes() async {
        let host = TestMetadataBoardHost(entries: fourRows())
        host.holdsReorders = true
        var board: MetadataBoardModel? = MetadataBoardModel(host: host)

        board?.moveSaved(from: IndexSet(integer: 0), to: 2)
        board?.moveSaved(from: IndexSet(integer: 1), to: 3)
        await host.heldReorder()
        board = nil
        host.releaseReorder()
        await host.heldReorder()
        host.releaseReorder()
        await host.didWriteHappened.wait()

        #expect(host.calls.filter { if case .reorder = $0 { true } else { false } }.count == 2)
        #expect(host.calls.filter { $0 == .didWrite }.count == 1)
        #expect(ids(host.entriesAtDidWrite) == ["f-B", "f-C", "f-A", "f-D"])
    }

    @Test func aMoveAfterAFailureBeforeTheDrainRevertsToItsOwnRows() async {
        let host = TestMetadataBoardHost(entries: fourRows())
        host.reorderFailsOnCall = 1
        host.holdsReorders = true
        host.failureText = "Boom"
        let board = MetadataBoardModel(host: host)
        let before = host.entries

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        await host.heldReorder()
        host.releaseReorder()
        // The first write failed and the board shows its rows again; the second write's dropped
        // task has not ended, so the queue is not idle yet.
        await host.failureShown.wait()
        #expect(ids(host.entries) == ids(before))

        host.reorderFailsOnCall = 2
        board.moveSaved(from: IndexSet(integer: 3), to: 2)
        await host.heldReorder()
        host.releaseReorder()
        await board.settleReorders()

        #expect(ids(host.entries) == ids(before))
        #expect(host.calls.filter { $0 == .showFailure("Boom") }.count == 2)
    }

    @Test func goneOwnerWritesNoState() async {
        let author = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), suggested: true)
        let repo = catalogMetadataEntry(catalogMetadataField("f-repo", label: "Repository"), "NRO")
        let host = TestMetadataBoardHost(entries: [author, repo])
        host.failureText = nil
        let board = MetadataBoardModel(host: host)

        host.setError = invalid
        board.drafts["f-author"] = "Mary"
        await board.save(fieldID: "f-author")
        #expect(board.fieldError == nil)
        #expect(host.entries == [author, repo])

        host.clearError = boom
        #expect(await board.clear(fieldID: "f-repo") == false)

        host.reorderError = boom
        board.moveSaved(from: IndexSet(integer: 0), to: 1)
        await board.settleReorders()
        #expect(host.entries == [author, repo])
        #expect(!host.calls.contains { if case .showFailure = $0 { true } else { false } })
        #expect(!host.calls.contains(.didWrite))
    }

    @Test func clearTakesTheHostsRows() async {
        let saved = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), "Mary", suggested: true)
        let host = TestMetadataBoardHost(entries: [saved])
        let emptied = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), suggested: true)
        host.clearResult = [emptied]
        let board = MetadataBoardModel(host: host)

        let cleared = await board.clear(fieldID: "f-author")

        #expect(cleared)
        #expect(host.entries == [emptied])
        #expect(board.drafts["f-author"] == "")
        #expect(host.calls.filter { $0 == .didWrite }.count == 1)
    }

    @Test func clearConfirmTargetsItsBoard() async {
        let saved = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), "Mary")
        let hostA = TestMetadataBoardHost(entries: [saved])
        let hostB = TestMetadataBoardHost(entries: [saved])
        let boardA = MetadataBoardModel(host: hostA)
        _ = MetadataBoardModel(host: hostB)
        let dialogs = MetadataBoardDialogs()

        dialogs.ask(.clear, on: boardA, fieldID: "f-author")
        #expect(dialogs.pending?.label == "Author")
        await dialogs.confirm()

        #expect(hostA.calls.contains(.clear("f-author")))
        #expect(hostB.calls.isEmpty)
        #expect(dialogs.pending == nil)

        hostA.entries = [saved]
        hostA.clearError = boom
        hostA.failureText = "Boom"
        dialogs.ask(.clear, on: boardA, fieldID: "f-author")
        await dialogs.confirm()
        #expect(dialogs.pending != nil)
    }

    /// T-7: the page's confirm marks a value unknown on the board that asked.
    @Test func markUnknownConfirmWritesOnConfirm() async {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let saved = catalogMetadataEntry(place, "Wichita")
        let host = TestMetadataBoardHost(entries: [saved])
        host.setResult = [catalogMetadataEntry(place, "", mark: .unknown)]
        let board = MetadataBoardModel(host: host)
        let dialogs = MetadataBoardDialogs()

        dialogs.ask(.markUnknown, on: board, fieldID: place.id)
        #expect(dialogs.pending?.action == .markUnknown)
        #expect(dialogs.pending?.valueText == "Wichita")
        await dialogs.confirm()
        #expect(host.calls.contains(.set(place.id, "", .unknown)))
        #expect(dialogs.pending == nil)

        host.entries = [saved]
        host.setError = boom
        dialogs.ask(.markUnknown, on: board, fieldID: place.id)
        await dialogs.confirm()
        #expect(dialogs.pending != nil)

        dialogs.pending = nil
        dialogs.ask(.markUnknown, on: board, fieldID: "missing")
        #expect(dialogs.pending == nil)
    }

    /// T-4: Unknown writes an empty value with the mark; over saved text a live host asks first.
    @Test func unknownWritesAnEmptyValue() async {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let unknown = catalogMetadataEntry(place, "", mark: .unknown)

        // An empty row with typed text: the text is dropped and the mark written, with no ask.
        let empty = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, suggested: true)])
        empty.setResult = [unknown]
        let emptyBoard = MetadataBoardModel(host: empty)
        emptyBoard.drafts[place.id] = "Topek"
        emptyBoard.setTyped(true, fieldID: place.id)
        #expect(await emptyBoard.requestValueMark(.unknown, fieldID: place.id) == .wrote)
        #expect(empty.calls == [.clearFailure, .set(place.id, "", .unknown), .didWrite])
        #expect(!emptyBoard.typedFieldIDs.contains(place.id))

        // Saved text on a live host asks; the write waits for the confirm.
        let live = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "Wichita")])
        live.setResult = [unknown]
        let liveBoard = MetadataBoardModel(host: live)
        #expect(await liveBoard.requestValueMark(.unknown, fieldID: place.id) == .confirm)
        #expect(live.calls.isEmpty)
        #expect(await liveBoard.markUnknown(fieldID: place.id))
        #expect(live.calls.contains(.set(place.id, "", .unknown)))

        // A draft host writes at once.
        let draft = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "Wichita")])
        draft.confirmsClear = false
        draft.setResult = [unknown]
        let draftBoard = MetadataBoardModel(host: draft)
        #expect(await draftBoard.requestValueMark(.unknown, fieldID: place.id) == .wrote)
        #expect(draft.calls.contains(.set(place.id, "", .unknown)))

        // A failed write keeps the typed flag.
        let failing = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, suggested: true)])
        failing.setError = boom
        let failingBoard = MetadataBoardModel(host: failing)
        failingBoard.setTyped(true, fieldID: place.id)
        #expect(await failingBoard.requestValueMark(.unknown, fieldID: place.id) == .failed)
        #expect(failingBoard.typedFieldIDs.contains(place.id))
    }

    /// T-5: Supplied waits for the text it marks.
    @Test func suppliedWaitsForText() async {
        let publisher = catalogMetadataField("publisher", label: "Publisher")
        let host = TestMetadataBoardHost(entries: [catalogMetadataEntry(publisher, suggested: true)])
        host.setResult = [catalogMetadataEntry(publisher, "Ashby Press", mark: .supplied)]
        let board = MetadataBoardModel(host: host)

        #expect(await board.requestValueMark(.supplied, fieldID: publisher.id) == .waits)
        #expect(host.calls.isEmpty)
        #expect(board.shownValueMark(fieldID: publisher.id) == .supplied)
        #expect(!board.hasUnconfirmedInput)
        board.drafts[publisher.id] = "Ashby Press"
        await board.save(fieldID: publisher.id)
        #expect(host.calls.contains(.set(publisher.id, "Ashby Press", .supplied)))
        #expect(board.markDrafts.isEmpty)

        // Escape drops the wait.
        let again = TestMetadataBoardHost(entries: [catalogMetadataEntry(publisher, suggested: true)])
        let againBoard = MetadataBoardModel(host: again)
        _ = await againBoard.requestValueMark(.supplied, fieldID: publisher.id)
        againBoard.dropValueMarkDraft(fieldID: publisher.id)
        #expect(againBoard.shownValueMark(fieldID: publisher.id) == nil)

        // An inherited row and an unknown row open their edit and wait.
        let calder = CatalogInheritedMetadataValue(displayText: "Calder County", mark: nil, level: .source)
        let jurisdiction = catalogMetadataField("jurisdiction", label: "Jurisdiction")
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let rows = TestMetadataBoardHost(entries: [
            catalogMetadataEntry(jurisdiction, suggested: true, inherited: calder),
            catalogMetadataEntry(place, "", mark: .unknown),
        ])
        let rowsBoard = MetadataBoardModel(host: rows)
        #expect(await rowsBoard.requestValueMark(.supplied, fieldID: jurisdiction.id) == .waits)
        #expect(rowsBoard.editingFieldID == jurisdiction.id)
        rowsBoard.cancelEdit()
        #expect(rowsBoard.markDrafts[jurisdiction.id] == nil)
        #expect(await rowsBoard.requestValueMark(.supplied, fieldID: place.id) == .waits)
        #expect(rowsBoard.editingFieldID == place.id)
        rowsBoard.cancelEdit()
        #expect(rowsBoard.markDrafts.isEmpty)
        #expect(rows.calls.isEmpty)

        // A wait goes when its field leaves the board.
        _ = await rowsBoard.requestValueMark(.supplied, fieldID: place.id)
        rows.entries = [catalogMetadataEntry(jurisdiction, suggested: true)]
        rowsBoard.resetDrafts()
        #expect(rowsBoard.markDrafts.isEmpty)
    }

    /// T-6: Supplied over text and Remove mark write; a choice equal to the shown mark does nothing.
    @Test func suppliedAndRemoveMarkWrite() async {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let host = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "Topeka")])
        host.setResult = [catalogMetadataEntry(place, "Topeka", mark: .supplied)]
        let board = MetadataBoardModel(host: host)
        #expect(await board.requestValueMark(.supplied, fieldID: place.id) == .wrote)
        #expect(host.calls.contains(.set(place.id, "Topeka", .supplied)))
        #expect(await board.requestValueMark(.supplied, fieldID: place.id) == .unchanged)

        host.setResult = [catalogMetadataEntry(place, "Topeka")]
        #expect(await board.requestValueMark(nil, fieldID: place.id) == .wrote)
        #expect(host.calls.contains(.set(place.id, "Topeka", nil)))

        // Remove mark on an unknown row clears it, with no confirm, and an unknown row is saved.
        let unknown = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "", mark: .unknown)])
        let unknownBoard = MetadataBoardModel(host: unknown)
        #expect(unknownBoard.saved.map(\.field.id) == [place.id])
        #expect(unknownBoard.suggested.isEmpty)
        #expect(await unknownBoard.requestValueMark(nil, fieldID: place.id) == .wrote)
        #expect(unknown.calls.contains(.clear(place.id)))
        #expect(await unknownBoard.requestValueMark(.unknown, fieldID: place.id) == .unchanged)
    }

    /// A mark choice's refusal lands on the row, as the row's own Save does (D-3).
    @Test func aMarkChoiceRefusalLandsOnTheRow() async {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let host = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "Topeka")])
        host.setError = invalid
        host.failureText = "Bad"
        let board = MetadataBoardModel(host: host)

        #expect(await board.requestValueMark(.supplied, fieldID: place.id) == .failed)
        #expect(board.fieldError == "Bad")
        #expect(board.fieldErrorID == place.id)
        #expect(!host.calls.contains(.showFailure("Bad")))
    }

    /// T-4: a choice while another write is in flight changes nothing, for a set and for a clear.
    @Test func aChoiceDuringAWriteIsUnchanged() async {
        let place = catalogMetadataField("publication_place", label: "Place of publication")
        let saved = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "Topeka")])
        saved.holds = true
        saved.setResult = [catalogMetadataEntry(place, "Topeka", mark: .supplied)]
        let savedBoard = MetadataBoardModel(host: saved)
        let first = Task { await savedBoard.requestValueMark(.supplied, fieldID: place.id) }
        while !saved.isHeld { await Task.yield() }
        #expect(await savedBoard.requestValueMark(.unknown, fieldID: place.id) == .unchanged)
        #expect(saved.calls.filter { if case .set = $0 { true } else { false } }.count == 1)
        saved.release()
        #expect(await first.value == .wrote)

        let unknown = TestMetadataBoardHost(entries: [catalogMetadataEntry(place, "", mark: .unknown)])
        unknown.holds = true
        let unknownBoard = MetadataBoardModel(host: unknown)
        let removing = Task { await unknownBoard.requestValueMark(nil, fieldID: place.id) }
        while !unknown.isHeld { await Task.yield() }
        #expect(await unknownBoard.requestValueMark(nil, fieldID: place.id) == .unchanged)
        #expect(unknown.calls.filter { $0 == .clear(place.id) }.count == 1)
        unknown.release()
        #expect(await removing.value == .wrote)
    }

    /// D-3: focus goes to the field whose "⋯" is nearest the row a write took off the board.
    @Test func focusFollowsARowOffTheBoard() async {
        let a = catalogMetadataEntry(catalogMetadataField("a", label: "A"), "1", order: 0)
        let extra = catalogMetadataEntry(catalogMetadataField("extra", label: "Extra"), "", order: 1, mark: .unknown)
        let b = catalogMetadataEntry(catalogMetadataField("b", label: "B"), "2", order: 2)
        let host = TestMetadataBoardHost(entries: [a, extra, b])
        host.clearResult = [a, b]
        let board = MetadataBoardModel(host: host)
        let order = board.rowOrder
        #expect(order == ["a", "extra", "b"])
        #expect(board.focusFieldID(after: "extra", in: order) == "extra")

        #expect(await board.requestValueMark(nil, fieldID: "extra") == .wrote)
        #expect(board.focusFieldID(after: "extra", in: order) == "b")

        // The last row takes the previous one; an emptied board takes none (the Add field control).
        #expect(board.focusFieldID(after: "b", in: ["a", "b"]) == "b")
        host.entries = [a]
        #expect(board.focusFieldID(after: "b", in: ["a", "b"]) == "a")
        host.entries = []
        #expect(board.focusFieldID(after: "a", in: ["a"]) == nil)
    }

    /// D-3: a failed dismiss leaves the row and its focus; the last suggestion's dismiss falls back.
    @Test func dismissFocusFallsBackAndAFailureStays() async {
        let saved = catalogMetadataEntry(catalogMetadataField("saved", label: "Saved"), "1", order: 0)
        let first = catalogMetadataEntry(catalogMetadataField("first", label: "First"), suggested: true, order: 1)
        let last = catalogMetadataEntry(catalogMetadataField("last", label: "Last"), suggested: true, order: 2)
        let host = TestMetadataBoardHost(entries: [saved, first, last])
        host.dismissError = boom
        let board = MetadataBoardModel(host: host)
        var order = board.rowOrder

        #expect(await board.dismissSuggestion(fieldID: "last") == false)
        #expect(board.suggested.map(\.field.id) == ["first", "last"])
        #expect(board.focusFieldID(after: "last", in: order) == "last")

        host.dismissError = nil
        host.dismissResult = [saved, first]
        #expect(await board.dismissSuggestion(fieldID: "last"))
        #expect(board.focusFieldID(after: "last", in: order) == "first")

        order = board.rowOrder
        host.dismissResult = [saved]
        #expect(await board.dismissSuggestion(fieldID: "first"))
        #expect(board.focusFieldID(after: "first", in: order) == "saved")
    }

    /// T-10: Dismiss suggestion is the row menu's last item on a dismissible row only.
    @Test func rowMenuDismissFollowsTheRow() {
        let edition = catalogMetadataField("edition", label: "Edition")
        let used = catalogMetadataEntry(edition, suggested: true)
        var dismissed: [String] = []
        let items = MetadataBoardRowMenu.items(
            accessibilityIdentifierPrefix: "p", entry: used, shown: nil, onChoose: { _ in },
            onDismiss: { dismissed.append(edition.id) }
        )
        #expect(items.last?.accessibilityIdentifier == "p.edition.dismiss")
        #expect(L10n.string(items.last!.title) == L10n.string(L10n.Sources.dismissMetadataSuggestion))
        items.last?.action()
        #expect(dismissed == ["edition"])

        func hasDismiss(_ entry: CatalogMetadataEntry) -> Bool {
            MetadataBoardRowMenu.items(
                accessibilityIdentifierPrefix: "p", entry: entry, shown: nil, onChoose: { _ in }, onDismiss: {}
            ).contains { $0.accessibilityIdentifier?.hasSuffix(".dismiss") == true }
        }
        let publisher = catalogMetadataField("publisher", label: "Publisher")
        var needed = catalogMetadataEntry(publisher, suggested: true)
        needed.requirement = CatalogCitationRequirement(need: .needed, metElsewhere: false, alternatives: [])
        #expect(!hasDismiss(needed))
        let calder = CatalogInheritedMetadataValue(displayText: "Calder County", mark: nil, level: .source)
        var inheritedNeeded = needed
        inheritedNeeded.inherited = calder
        #expect(!hasDismiss(inheritedNeeded))
    }

    @Test func liveBoardAsksBeforeClearing() async {
        let saved = catalogMetadataEntry(catalogMetadataField("f-author", label: "Author"), "Mary")
        let host = TestMetadataBoardHost(entries: [saved])
        let board = MetadataBoardModel(host: host)

        #expect(await board.requestClear(fieldID: "f-author"))
        #expect(!host.calls.contains(.clear("f-author")))

        host.confirmsClear = false
        #expect(await board.requestClear(fieldID: "f-author") == false)
        #expect(host.calls.contains(.clear("f-author")))
    }

    @Test func addRowOnLiveBoard() async {
        let host = TestMetadataBoardHost(entries: [])
        host.fields = [catalogMetadataField("film", label: "Film number")]
        let board = MetadataBoardModel(host: host)
        board.openAddRow()
        board.addRow?.fieldID = "film"
        board.addRow?.value = "F-7"

        host.setError = invalid
        host.failureText = "Bad"
        await board.confirmAddRow()
        #expect(board.addRow?.error == "Bad")
        #expect(board.addRow?.fieldID == "film" && board.addRow?.value == "F-7")
        #expect(!board.isSavingAddRow)

        host.setError = boom
        await board.confirmAddRow()
        #expect(host.calls.contains(.showFailure("Bad")))
        #expect(board.addRow?.error == nil)
        #expect(board.addRow != nil)
    }

    @Test func addRowSurvivesReset() {
        let host = TestMetadataBoardHost(entries: [])
        host.fields = [catalogMetadataField("film", label: "Film number")]
        let board = MetadataBoardModel(host: host)
        board.openAddRow()
        board.addRow?.fieldID = "film"
        board.addRow?.value = "F-7"

        board.resetDrafts()
        #expect(board.addRow == MetadataBoardAddRow(fieldID: "film", value: "F-7"))

        host.entries = [catalogMetadataEntry(catalogMetadataField("film", label: "Film number"), "F-1")]
        board.resetDrafts()
        #expect(board.addRow == MetadataBoardAddRow(fieldID: "", value: "F-7", takenFieldLabel: "Film number"))
    }

    @Test func addRowTakenFieldSaysSo() {
        let host = TestMetadataBoardHost(entries: [])
        let board = MetadataBoardModel(host: host)
        board.openAddRow()
        board.pickAddRowField("film")
        host.entries = [catalogMetadataEntry(catalogMetadataField("film", label: "Film number"), "F-1")]
        board.resetDrafts()
        #expect(board.addRow?.fieldID == "")
        #expect(board.addRow?.takenFieldLabel == "Film number")
    }

    @Test func pickingAFieldClearsTheNotice() {
        let host = TestMetadataBoardHost(entries: [])
        let board = MetadataBoardModel(host: host)
        board.openAddRow()
        board.addRow?.takenFieldLabel = "Film number"
        board.addRow?.error = "Bad"
        board.pickAddRowField("roll")
        #expect(board.addRow?.takenFieldLabel == nil)
        #expect(board.addRow?.error == nil)
        board.addRow?.error = "Bad"
        board.setAddRowValue("x")
        #expect(board.addRow?.error == nil)
    }

    @Test func unconfirmedInputReadsOpenRows() {
        let host = TestMetadataBoardHost(entries: [])
        let board = MetadataBoardModel(host: host)
        #expect(!board.hasUnconfirmedInput)
        board.openAddRow()
        #expect(!board.hasUnconfirmedInput)
        board.setAddRowValue("F-7")
        #expect(board.hasUnconfirmedInput)
        board.closeAddRow()
        #expect(!board.hasUnconfirmedInput)
        board.setTyped(true, fieldID: "provider")
        #expect(board.hasUnconfirmedInput)
        #expect(board.hasUnsavedChanges)
    }

    @Test func oneInnerEditAtATime() {
        let saved = catalogMetadataEntry(catalogMetadataField("f-repo", label: "Repository"), "NRO")
        let host = TestMetadataBoardHost(entries: [saved])
        let board = MetadataBoardModel(host: host)
        board.openAddRow()
        board.beginEdit(fieldID: "f-repo")
        #expect(board.addRow == nil)
        #expect(board.editingFieldID == "f-repo")
        board.openAddRow()
        #expect(board.editingFieldID == nil)
        #expect(board.addRow != nil)
    }

    @Test func dismissingATypedSuggestionClearsItsFlag() async {
        let image = catalogMetadataEntry(catalogMetadataField("image", label: "Image number"), suggested: true)
        let host = TestMetadataBoardHost(entries: [image])
        let board = MetadataBoardModel(host: host)
        board.setTyped(true, fieldID: "image")
        #expect(board.hasUnconfirmedInput)
        await board.dismissSuggestion(fieldID: "image")
        #expect(!board.hasUnconfirmedInput)
    }

    @Test func anEmptyUnsuggestedHeadIsDrawnAndOutOfThePicker() {
        let provider = catalogMetadataField("provider", label: "Provider")
        let film = catalogMetadataField("film", label: "Film number")
        let head = catalogMetadataEntry(provider)
        #expect(!head.suggested && !head.hasValue)
        let host = TestMetadataBoardHost(entries: [head])
        host.fields = [provider, film]
        let board = MetadataBoardModel(host: host)

        #expect(board.suggested == [head])
        #expect(board.fieldComboOptions.map(\.value) == ["film"])
    }

    @Test func reorderKeepsAnEmptyUnsuggestedHead() async {
        let a = catalogMetadataEntry(catalogMetadataField("f-a", label: "A"), "1", order: 0)
        let b = catalogMetadataEntry(catalogMetadataField("f-b", label: "B"), "2", order: 1)
        let head = catalogMetadataEntry(catalogMetadataField("provider", label: "Provider"), order: 2)
        let host = TestMetadataBoardHost(entries: [a, b, head])
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        await board.settleReorders()

        #expect(host.calls.contains(.reorder(["f-b", "f-a", "provider"])))
    }

    @Test func refusalWithTypedTextElsewhereAnswersFalse() {
        let provider = catalogMetadataEntry(catalogMetadataField("provider", label: "Provider"), "A")
        let url = catalogMetadataEntry(catalogMetadataField("url", label: "URL"), "https://x.org")
        let host = TestMetadataBoardHost(entries: [provider, url])
        host.failureText = "Bad"
        let board = MetadataBoardModel(host: host)
        board.setTyped(true, fieldID: "provider")
        let refusal = catalogMetadataRefusal(params: ["url"])
        #expect(board.showRefusal(refusal) == false)
        #expect(board.editingFieldID == nil)
        board.setTyped(false, fieldID: "provider")
        #expect(board.showRefusal(refusal))
        #expect(board.editingFieldID == "url")
    }

    @Test func invalidValueStaysOnTheField() async {
        let repo = catalogMetadataEntry(catalogMetadataField("f-repo", label: "Repository"), "NRO")
        let host = TestMetadataBoardHost(entries: [repo])
        host.setError = invalid
        host.failureText = "Bad"
        let board = MetadataBoardModel(host: host)

        board.beginEdit(fieldID: "f-repo")
        board.drafts["f-repo"] = "file:/tmp"
        await board.save(fieldID: "f-repo")
        #expect(board.fieldError == "Bad")
        #expect(board.fieldErrorID == "f-repo")

        board.openAddRow()
        board.pickAddRowField("f-new")
        board.setAddRowValue("javascript:alert(1)")
        await board.confirmAddRow()
        #expect(board.addRow?.error == "Bad")
        #expect(!host.calls.contains { if case .showFailure = $0 { true } else { false } })
    }
}

/// A host that records every call in order and answers with scripted rows or errors.
@MainActor
private final class TestMetadataBoardHost: MetadataBoardHost {
    enum Call: Equatable {
        case clearFailure
        case set(String, String, CatalogValueMark?)
        case clear(String)
        case dismiss(String)
        case reorder([String])
        case didWrite
        case showFailure(String)
    }

    var entries: [CatalogMetadataEntry]
    var fields: [CatalogMetadataField] = []
    var confirmsClear = true
    var isChanged = false
    private(set) var calls: [Call] = []
    /// What `entries` held when `didWrite` ran.
    private(set) var entriesAtDidWrite: [CatalogMetadataEntry] = []
    var setResult: [CatalogMetadataEntry] = []
    var clearResult: [CatalogMetadataEntry] = []
    var dismissResult: [CatalogMetadataEntry] = []
    var setError: Error?
    var clearError: Error?
    var reorderError: Error?
    var dismissError: Error?
    var failureText: String? = "Boom"
    /// While on, the next `set` or `clear` suspends after recording its call, until `release()`.
    var holds = false
    private var held: CheckedContinuation<Void, Never>?
    var isHeld: Bool { held != nil }

    func release() {
        held?.resume()
        held = nil
    }

    private func holdIfAsked() async {
        guard holds else { return }
        holds = false
        await withCheckedContinuation { held = $0 }
    }

    init(entries: [CatalogMetadataEntry]) {
        self.entries = entries
    }

    func set(fieldID: String, valueText: String, mark: CatalogValueMark?) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        calls.append(.set(fieldID, valueText, mark))
        await holdIfAsked()
        if let setError { throw setError }
        return (setResult, CatalogWriteEffects())
    }

    func clear(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        calls.append(.clear(fieldID))
        await holdIfAsked()
        if let clearError { throw clearError }
        return (clearResult, CatalogWriteEffects())
    }

    func dismissSuggestion(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        calls.append(.dismiss(fieldID))
        if let dismissError { throw dismissError }
        return (dismissResult, CatalogWriteEffects())
    }

    func reorder(fieldIDs: [String]) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        calls.append(.reorder(fieldIDs))
        let rows = entries.reordered(by: fieldIDs)
        reorderCalls += 1
        if holdsReorders {
            let release = Gate()
            releaseParkedReorder = release
            reorderParked.open()
            await release.wait()
        }
        if let reorderError { throw reorderError }
        if reorderFailsOnCall == reorderCalls { throw CoreInvokeError.failed(status: 2) }
        return (rows, CatalogWriteEffects())
    }

    /// While on, each `reorder` suspends after recording its call, until `releaseReorder()`.
    var holdsReorders = false
    /// The nth `reorder` call throws.
    var reorderFailsOnCall: Int?
    private var reorderCalls = 0
    private var reorderParked = Gate()
    private var releaseParkedReorder: Gate?
    /// Opens the first time `didWrite` runs.
    let didWriteHappened = Gate()
    /// Opens the first time `showFailure` runs.
    let failureShown = Gate()

    /// Returns once a `reorder` is parked, at once if one is.
    func heldReorder() async {
        await reorderParked.wait()
    }

    func releaseReorder() {
        reorderParked = Gate()
        releaseParkedReorder?.open()
        releaseParkedReorder = nil
    }

    func didWrite(_: CatalogWriteEffects) {
        calls.append(.didWrite)
        entriesAtDidWrite = entries
        didWriteHappened.open()
    }

    func clearFailure() { calls.append(.clearFailure) }
    func failureMessage(for _: Error) -> String? { failureText }
    func showFailure(_ message: String) {
        calls.append(.showFailure(message))
        failureShown.open()
    }
}
