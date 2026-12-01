import Foundation
import Observation
import os
import Testing
@testable import Provenencia

/// The metadata board over `MetadataDraftHost`: every action changes the draft and writes nothing.
@Suite
@MainActor
struct MetadataDraftHostTests {
    private let provider = catalogMetadataField("provider", label: "Provider")
    private let url = catalogMetadataField("url", label: "URL")
    private let roll = catalogMetadataField("roll", label: "Roll")
    private let film = catalogMetadataField("film", label: "Film number")

    private func makeHost() -> MetadataDraftHost {
        var urlRow = catalogMetadataEntry(url, "https://example.org/a", suggested: true, order: 1)
        urlRow.openHref = "https://example.org/a"
        return MetadataDraftHost(
            entries: [
                catalogMetadataEntry(provider, suggested: true, order: 0),
                urlRow,
                catalogMetadataEntry(roll, "12", order: 2),
            ],
            fields: [provider, url, roll, film]
        )
    }

    private func ids(_ rows: [CatalogMetadataEntry]) -> [String] { rows.map(\.field.id) }

    /// T-9: a view over a draft board redraws after each kind of change.
    @Test func draftHostIsObservable() async throws {
        func fires(_ change: (MetadataDraftHost) async throws -> Void) async throws -> Bool {
            let host = makeHost()
            let fired = OSAllocatedUnfairLock(initialState: false)
            withObservationTracking { _ = host.entries } onChange: { fired.withLock { $0 = true } }
            try await change(host)
            return fired.withLock { $0 }
        }
        #expect(try await fires { _ = try await $0.clear(fieldID: "roll") })
        #expect(try await fires { _ = try await $0.dismissSuggestion(fieldID: "provider") })
        #expect(try await fires { _ = $0.reorder(fieldIDs: ["roll", "url", "provider"]) })
        #expect(try await fires { _ = try await $0.set(fieldID: "provider", valueText: "Ancestry", mark: nil) })
    }

    /// T-13: after the owner's write the board's baseline moves to what it shows.
    @Test func markSavedMovesTheBaseline() async throws {
        let host = MetadataDraftHost(
            entries: [
                CatalogMetadataEntry(field: provider, valueText: "", hasValue: false, suggested: true, sortOrder: 0),
                CatalogMetadataEntry(field: url, valueText: "", hasValue: false, suggested: true, sortOrder: 1),
                CatalogMetadataEntry(field: roll, valueText: "", hasValue: false, suggested: true, sortOrder: 2),
            ],
            fields: [provider, url, roll, film]
        )
        _ = try await host.set(fieldID: "provider", valueText: "Ancestry", mark: nil)
        _ = try await host.dismissSuggestion(fieldID: "url")
        #expect(host.draft != nil)

        host.markSaved(host.entries)
        #expect(!host.isChanged)
        #expect(host.draft == nil)

        _ = try await host.set(fieldID: "roll", valueText: "12", mark: nil)
        let draft = try #require(host.draft)
        #expect(draft.values.map(\.fieldID) == ["provider", "roll"])
        #expect(!draft.layout.contains { $0.dismissed })
    }

    /// T-7: each row's mark rides on the draft, a changed mark is a change, and a Save takes the engine's rows.
    @Test func draftCarriesEachRowsMark() async throws {
        func marked() -> MetadataDraftHost {
            MetadataDraftHost(
                entries: [
                    catalogMetadataEntry(provider, order: 0, mark: .unknown),
                    catalogMetadataEntry(url, "https://example.org/a", suggested: true, order: 1, mark: .supplied),
                ],
                fields: [provider, url, roll, film]
            )
        }

        var host = marked()
        _ = host.reorder(fieldIDs: ["url", "provider"])
        let draft = try #require(host.draft)
        #expect(draft.values == [
            CatalogMetadataDraft.Value(fieldID: "url", valueText: "https://example.org/a", mark: .supplied),
            CatalogMetadataDraft.Value(fieldID: "provider", valueText: "", mark: .unknown),
        ])

        host = marked()
        _ = try await host.set(fieldID: "provider", valueText: "FamilySearch", mark: .unknown)
        let set = try #require(host.draft?.values.first { $0.fieldID == "provider" })
        #expect(set.valueText == "FamilySearch")
        #expect(set.mark == .unknown)

        host = marked()
        _ = try await host.clear(fieldID: "url")
        let cleared = try #require(host.entries.first { $0.field.id == "url" })
        #expect(!cleared.hasValue)
        #expect(cleared.mark == nil)

        host = marked()
        host.entries[1].mark = nil
        #expect(host.isChanged)
        let unmarked = try #require(host.draft?.values.first { $0.fieldID == "url" })
        #expect(unmarked.mark == nil)

        host = marked()
        let stored = [catalogMetadataEntry(provider, "FamilySearch", order: 0)]
        host.markSaved(stored)
        #expect(host.entries == stored)
        #expect(!host.isChanged)
    }

    @Test func boardActionsBuildTheDraft() async throws {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        let store = FakeStore()
        store.artifactsBySource["s1"] = [catalogArtifact("a1", label: "Page 1")]

        board.drafts["provider"] = "Ancestry"
        await board.save(fieldID: "provider")
        #expect(host.entries.first { $0.field.id == "provider" }?.valueText == "Ancestry")
        #expect(host.entries.first { $0.field.id == "provider" }?.hasValue == true)
        _ = await board.add(fieldID: "film", valueText: "F-7")
        let filmRow = try #require(host.entries.last)
        #expect(filmRow.field.id == "film" && filmRow.hasValue && !filmRow.suggested)
        #expect(store.updateArtifactCalls == 0)

        let sent = host.draft
        _ = try await store.updateArtifact(
            projectDir: "/tmp/p", userID: "u1", artifactID: "a1", label: "Page 1", description: "",
            graphIDs: nil, metadata: sent
        )
        #expect(store.updateArtifactMetadata == [sent])
        let draft = try #require(sent)
        #expect(draft.values == [
            .init(fieldID: "provider", valueText: "Ancestry"),
            .init(fieldID: "url", valueText: "https://example.org/a"),
            .init(fieldID: "roll", valueText: "12"),
            .init(fieldID: "film", valueText: "F-7"),
        ])
        #expect(draft.layout == [
            .init(fieldID: "provider", sortOrder: 0, dismissed: false),
            .init(fieldID: "url", sortOrder: 1, dismissed: false),
            .init(fieldID: "roll", sortOrder: 2, dismissed: false),
            .init(fieldID: "film", sortOrder: 3, dismissed: false),
        ])
    }

    @Test func clearKeepsSuggestionsAndDropsExtras() async {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        _ = await board.clear(fieldID: "url")
        _ = await board.clear(fieldID: "roll")
        _ = await board.clear(fieldID: "film")
        let urlRow = host.entries.first { $0.field.id == "url" }
        #expect(urlRow?.suggested == true && urlRow?.hasValue == false && urlRow?.openHref == "")
        #expect(!ids(host.entries).contains("roll"))
        #expect(!(host.draft?.values.contains { $0.fieldID == "url" || $0.fieldID == "roll" } ?? false))
    }

    /// A suggested row whose owner inherits a value opens, cancels and saves an override through the
    /// board as a saved row does, and the saved row keeps what it overrides; a suggestion that
    /// inherits nothing has no editor to open.
    @Test func inheritedEntryOpensCancelsAndSavesAnOverride() async throws {
        let inherited = CatalogInheritedMetadataValue(displayText: "Ancestry", mark: nil, level: .source)
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(provider, suggested: true, order: 0, inherited: inherited, staysWithoutValue: true),
                catalogMetadataEntry(roll, suggested: true, order: 1),
            ],
            fields: [provider, roll]
        )
        let board = MetadataBoardModel(host: host)
        let before = host.entries

        board.beginEdit(fieldID: "provider")
        #expect(board.editingFieldID == "provider")
        #expect(board.drafts["provider"] == "")

        board.cancelEdit()
        #expect(board.editingFieldID == nil)
        #expect(host.entries == before)

        board.beginEdit(fieldID: "provider")
        board.drafts["provider"] = "FamilySearch"
        await board.save(fieldID: "provider")
        let row = try #require(host.entries.first { $0.field.id == "provider" })
        #expect(row.hasValue && row.valueText == "FamilySearch")
        #expect(row.inherited == inherited)
        #expect(board.editingFieldID == nil)

        board.beginEdit(fieldID: "roll")
        #expect(board.editingFieldID == nil)
    }

    @Test func dismissOnlyEmptySuggestions() async throws {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        let before = host.entries
        await board.dismissSuggestion(fieldID: "url")
        await board.dismissSuggestion(fieldID: "roll")
        #expect(host.entries == before)
        #expect(!host.isChanged)

        await board.dismissSuggestion(fieldID: "provider")
        #expect(!ids(host.entries).contains("provider"))
        let last = try #require(host.draft?.layout.last)
        #expect(last == .init(fieldID: "provider", sortOrder: 2, dismissed: true))
    }

    @Test func anEmptyHeadTheReadReturnedClearsToEmptyAndDismisses() async throws {
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(provider, order: 0, staysWithoutValue: true),
                catalogMetadataEntry(url, order: 1, staysWithoutValue: true),
            ],
            fields: [provider, url]
        )
        let board = MetadataBoardModel(host: host)
        #expect(board.suggested.map(\.field.id) == ["provider", "url"])
        #expect(!host.isChanged)

        let added = await board.add(fieldID: "provider", valueText: "Ancestry")
        guard case .saved = added else { Issue.record("add did not save"); return }
        _ = await board.clear(fieldID: "provider")
        let emptied = host.entries.first { $0.field.id == "provider" }
        #expect(emptied?.hasValue == false)
        #expect(!host.isChanged)

        await board.dismissSuggestion(fieldID: "url")
        #expect(!ids(host.entries).contains("url"))
        #expect(host.draft?.layout.last == .init(fieldID: "url", sortOrder: 1, dismissed: true))
    }

    /// T-8: an override and its fall back keep what the row inherits.
    @Test func setAndClearKeepTheInheritedValue() async throws {
        let ancestry = CatalogInheritedMetadataValue(displayText: "Ancestry", mark: nil, level: .source)
        let host = MetadataDraftHost(
            entries: [catalogMetadataEntry(provider, suggested: true, inherited: ancestry, staysWithoutValue: true)],
            fields: [provider]
        )
        let board = MetadataBoardModel(host: host)

        _ = await board.add(fieldID: "provider", valueText: "FamilySearch")
        var row = try #require(host.entries.first)
        #expect(row.hasValue && row.valueText == "FamilySearch")
        #expect(row.inherited == ancestry)
        #expect(host.isChanged)

        _ = await board.clear(fieldID: "provider")
        row = try #require(host.entries.first)
        #expect(!row.hasValue)
        #expect(row.inherited == ancestry)
        #expect(!host.isChanged)
    }

    /// T-9: clearing keeps the rows the engine keeps and nothing else.
    @Test func clearKeepsOnlyRowsTheEngineKeeps() async throws {
        let ancestry = CatalogInheritedMetadataValue(displayText: "Ancestry", mark: nil, level: .source)
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(roll, "12", order: 0, inherited: ancestry, staysWithoutValue: true),
                catalogMetadataEntry(url, "https://example.org/a", order: 1, inherited: ancestry),
            ],
            fields: [roll, url, film]
        )
        let board = MetadataBoardModel(host: host)

        _ = await board.clear(fieldID: "roll")
        let kept = try #require(host.entries.first { $0.field.id == "roll" })
        #expect(!kept.hasValue && kept.inherited == ancestry)

        _ = await board.clear(fieldID: "url")
        #expect(!ids(host.entries).contains("url"))

        _ = await board.add(fieldID: "film", valueText: "7")
        let added = try #require(host.entries.first { $0.field.id == "film" })
        #expect(added.inherited == nil && !added.staysWithoutValue)
        _ = await board.clear(fieldID: "film")
        #expect(!ids(host.entries).contains("film"))
    }

    @Test func readdingADismissedFieldListsItOnce() async throws {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        await board.dismissSuggestion(fieldID: "provider")
        _ = await board.add(fieldID: "provider", valueText: "Ancestry")
        let row = try #require(host.entries.first { $0.field.id == "provider" })
        #expect(row.hasValue && !row.suggested)
        let listed = try #require(host.draft).layout.filter { $0.fieldID == "provider" }
        #expect(listed == [.init(fieldID: "provider", sortOrder: Int32(host.entries.count - 1), dismissed: false)])
    }

    @Test func draftClearsWithoutConfirm() async {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        #expect(await board.requestClear(fieldID: "roll") == false)
        #expect(!ids(host.entries).contains("roll"))
    }

    @Test func draftMovesNeverShowAnOlderOrder() async {
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(provider, "1", order: 0),
                catalogMetadataEntry(url, "2", order: 1),
                catalogMetadataEntry(roll, "3", order: 2),
            ],
            fields: [provider, url, roll]
        )
        let board = MetadataBoardModel(host: host)

        board.moveSaved(from: IndexSet(integer: 0), to: 2)
        board.moveSaved(from: IndexSet(integer: 1), to: 3)
        #expect(ids(host.entries) == ["url", "roll", "provider"])
        await board.settleReorders()

        #expect(ids(host.entries) == ["url", "roll", "provider"])
        #expect(host.isChanged)
    }

    @Test func revertedDraftIsUnchanged() async throws {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)

        board.drafts["provider"] = "Ancestry"
        await board.save(fieldID: "provider")
        _ = await board.clear(fieldID: "provider")
        #expect(!host.isChanged)
        #expect(host.draft == nil)

        board.beginEdit(fieldID: "url")
        board.drafts["url"] = "https://example.org/b"
        await board.save(fieldID: "url")
        #expect(host.isChanged)
        board.beginEdit(fieldID: "url")
        board.drafts["url"] = "https://example.org/a"
        await board.save(fieldID: "url")
        #expect(!host.isChanged)
        #expect(host.entries.first { $0.field.id == "url" }?.openHref == "https://example.org/a")

        board.moveSaved(from: IndexSet(integer: 1), to: 0)
        await board.settleReorders()
        #expect(ids(host.entries) == ["roll", "url", "provider"])
        #expect(try #require(host.draft).layout.map(\.sortOrder) == [0, 1, 2])
        board.moveSaved(from: IndexSet(integer: 1), to: 0)
        await board.settleReorders()
        #expect(ids(host.entries) == ["url", "roll", "provider"])
        #expect(!host.isChanged)
        #expect(host.draft == nil)

        let a = catalogMetadataEntry(provider, "1", order: 5)
        let b = catalogMetadataEntry(roll, "2", order: 6)
        let reordered = [a, b].reordered(by: ["roll", "x", "roll"])
        #expect(ids(reordered) == ["roll", "provider"])
        #expect(reordered.map(\.sortOrder) == [0, 1])
    }

    @Test func addRowConfirmsOnlyWhenFilled() async {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        #expect(!board.canConfirmAddRow)
        board.openAddRow()
        #expect(!board.canConfirmAddRow)
        let before = host.entries.count
        board.addRow?.value = "F-7"
        #expect(!board.canConfirmAddRow)
        await board.confirmAddRow()
        #expect(board.addRow != nil)
        #expect(host.entries.count == before)
        board.addRow?.value = ""
        board.addRow?.fieldID = "film"
        board.addRow?.value = "  "
        #expect(!board.canConfirmAddRow)
        await board.confirmAddRow()
        #expect(board.addRow != nil)
        #expect(!ids(host.entries).contains("film"))
        board.addRow?.value = " F-7 "
        #expect(board.canConfirmAddRow)
        await board.confirmAddRow()
        #expect(host.entries.last?.field.id == "film")
        #expect(host.entries.last?.valueText == "F-7")
        #expect(board.addRow == nil)
    }

    @Test func refusalLandsOnItsRow() {
        let host = makeHost()
        let board = MetadataBoardModel(host: host)
        func invalid(_ params: [String]) -> CoreInvokeError { catalogMetadataRefusal(params: params) }
        let notMetadata = CoreInvokeError.coded(status: 1, code: "artifacts.invalid", kind: .user, params: ["url"])

        board.beginEdit(fieldID: "roll")
        let error = invalid(["url"])
        #expect(board.showRefusal(error))
        #expect(board.editingFieldID == "url")
        #expect(board.drafts["roll"] == "12")
        #expect(board.drafts["url"] == "https://example.org/a")
        #expect(board.fieldErrorID == "url")
        #expect(board.fieldError == L10n.Errors.message(for: error))

        let typedHere = MetadataBoardModel(host: makeHost())
        typedHere.beginEdit(fieldID: "roll")
        typedHere.drafts["roll"] = "13"
        typedHere.setTyped(true, fieldID: "roll")
        #expect(typedHere.showRefusal(invalid(["roll"])))
        #expect(typedHere.drafts["roll"] == "13")
        #expect(typedHere.editingFieldID == "roll")
        #expect(typedHere.fieldErrorID == "roll")

        let typedElsewhere = MetadataBoardModel(host: makeHost())
        typedElsewhere.beginEdit(fieldID: "url")
        typedElsewhere.drafts["url"] = "https://example.org/typed"
        typedElsewhere.setTyped(true, fieldID: "url")
        #expect(!typedElsewhere.showRefusal(invalid(["roll"])))
        #expect(typedElsewhere.drafts["url"] == "https://example.org/typed")
        #expect(typedElsewhere.editingFieldID == "url")
        #expect(typedElsewhere.fieldError == nil && typedElsewhere.fieldErrorID == nil)

        let fresh = MetadataBoardModel(host: makeHost())
        for refused in [invalid([]), invalid([""]), invalid(["gone"]), notMetadata] {
            #expect(!fresh.showRefusal(refused))
        }
        #expect(fresh.editingFieldID == nil && fresh.fieldError == nil && fresh.fieldErrorID == nil)
    }

    // MARK: Needed fields and the requirements re-read

    private func requirement(
        _ need: CitationNeed, met: Bool = false, alternatives: [CatalogCitationOption] = []
    ) -> CatalogCitationRequirement {
        CatalogCitationRequirement(need: need, metElsewhere: met, alternatives: alternatives)
    }

    /// T-3: a needed field cannot be dismissed, as the engine refuses; a used one can.
    @Test func dismissingANeededFieldChangesNothing() async throws {
        let ancestry = CatalogInheritedMetadataValue(displayText: "Ancestry", mark: nil, level: .source)
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(provider, suggested: true, order: 0, requirement: requirement(.needed)),
                catalogMetadataEntry(
                    url, suggested: true, order: 1, inherited: ancestry, staysWithoutValue: true,
                    requirement: requirement(.needed, met: true)
                ),
                catalogMetadataEntry(roll, suggested: true, order: 2, requirement: requirement(.used)),
            ],
            fields: [provider, url, roll]
        )
        let board = MetadataBoardModel(host: host)
        let before = host.entries

        await board.dismissSuggestion(fieldID: "provider")
        await board.dismissSuggestion(fieldID: "url")
        #expect(host.entries == before)
        #expect(host.draft == nil)
        #expect(!host.isChanged)

        await board.dismissSuggestion(fieldID: "roll")
        #expect(!ids(host.entries).contains("roll"))
        let last = try #require(host.draft?.layout.last)
        #expect(last == .init(fieldID: "roll", sortOrder: 2, dismissed: true))
    }

    /// Stands in for `getDraftMetadataBoard` behind a host: answers `reply` with the call's number
    /// (from 1) and the draft, and can hold a call open.
    @MainActor
    private final class AnnotateProbe {
        private(set) var drafts: [CatalogMetadataDraft?] = []
        let hold = FakeHold()
        var reply: (Int, CatalogMetadataDraft?) throws -> [CatalogMetadataEntry]

        init(reply: @escaping (Int, CatalogMetadataDraft?) throws -> [CatalogMetadataEntry]) {
            self.reply = reply
        }

        func annotate(_ draft: CatalogMetadataDraft?) async throws -> [CatalogMetadataEntry] {
            drafts.append(draft)
            let call = drafts.count
            let answer = Result { try reply(call, draft) }
            await hold.wait()
            return try answer.get()
        }
    }

    private let pagesOption = CatalogCitationOption(level: nil, field: catalogMetadataField("pages", label: "Pages"), builtin: nil)

    /// A host over Page (needed, Pages would answer it) and Pages (used), with a probe that answers
    /// Page met once the draft holds Pages.
    private func pageHost(
        reply: ((Int, CatalogMetadataDraft?) throws -> [CatalogMetadataEntry])? = nil
    ) -> (MetadataDraftHost, AnnotateProbe) {
        let page = catalogMetadataField("page", label: "Page")
        let pages = catalogMetadataField("pages", label: "Pages")
        let film = film
        let option = pagesOption
        let probe = AnnotateProbe(reply: reply ?? { _, draft in
            let met = draft?.values.contains { $0.fieldID == "pages" } ?? false
            return [catalogMetadataEntry(
                page, suggested: true, requirement: CatalogCitationRequirement(
                    need: .needed, metElsewhere: met, alternatives: [option]
                )
            )]
        })
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(
                    page, suggested: true, order: 0,
                    inherited: CatalogInheritedMetadataValue(displayText: "7", mark: nil, level: .source),
                    requirement: requirement(.needed, alternatives: [option])
                ),
                catalogMetadataEntry(pages, suggested: true, order: 1, requirement: requirement(.used)),
            ],
            fields: [page, pages, film]
        )
        host.annotate = { try await probe.annotate($0) }
        return (host, probe)
    }

    /// T-6: a write re-reads the requirements against the draft and copies them onto the rows.
    @Test func writesReReadTheRequirements() async throws {
        let (host, probe) = pageHost()
        let board = MetadataBoardModel(host: host)
        let before = host.entries

        board.drafts["pages"] = "112"
        await board.save(fieldID: "pages")
        #expect(probe.drafts.count == 1)
        #expect(probe.drafts[0]?.values.map(\.fieldID) == ["pages"])
        let page = try #require(host.entries.first { $0.field.id == "page" })
        #expect(page.requirement?.metElsewhere == true)
        #expect(page.inherited == before[0].inherited)
        #expect(ids(host.entries) == ["page", "pages"])
        // Pages is absent from the reply: it keeps its own.
        #expect(host.entries.first { $0.field.id == "pages" }?.requirement == requirement(.used))

        _ = await board.clear(fieldID: "pages")
        #expect(probe.drafts.count == 2)
        #expect(probe.drafts[1] == nil)
        #expect(host.entries.first { $0.field.id == "page" }?.requirement?.metElsewhere == false)

        // A reply entry with no requirement clears it.
        probe.reply = { _, _ in [catalogMetadataEntry(catalogMetadataField("page", label: "Page"), suggested: true)] }
        board.drafts["pages"] = "112"
        await board.save(fieldID: "pages")
        #expect(host.entries.first { $0.field.id == "page" }?.requirement == nil)

        // Reorder re-reads nothing.
        let calls = probe.drafts.count
        _ = host.reorder(fieldIDs: ["pages", "page"])
        #expect(probe.drafts.count == calls)
    }

    /// T-5: a re-read copies the engine's list-below flag onto every row, cleared rows included.
    @Test func aReReadCopiesTheListFlag() async throws {
        let probe = AnnotateProbe(reply: { _, _ in [] })
        let host = MetadataDraftHost(entries: [catalogMetadataEntry(provider, suggested: true, order: 0)], fields: [provider])
        host.annotate = { try await probe.annotate($0) }

        probe.reply = { _, _ in [catalogMetadataEntry(self.provider, "Kansas", suggested: true, listBelow: true)] }
        _ = try await host.set(fieldID: "provider", valueText: "Kansas", mark: nil)
        #expect(host.entries.first { $0.field.id == "provider" }?.listBelow == true)

        probe.reply = { _, _ in [catalogMetadataEntry(self.provider, suggested: true, listBelow: false)] }
        _ = try await host.clear(fieldID: "provider")
        #expect(host.entries.first { $0.field.id == "provider" }?.listBelow == false)
    }

    /// T-3: a re-read brings the engine's settled mark, printed form and link onto the draft's row.
    @Test func aReReadCopiesWhatTheEngineSettles() async throws {
        let ownRow = { (value: String, mark: CatalogValueMark?, display: String, href: String) -> CatalogMetadataEntry in
            var row = catalogMetadataEntry(self.provider, value, suggested: true, mark: mark, displayText: display)
            row.openHref = href
            return row
        }
        let probe = AnnotateProbe(reply: { _, _ in [] })
        let host = MetadataDraftHost(
            entries: [catalogMetadataEntry(provider, suggested: true, order: 0), catalogMetadataEntry(roll, suggested: true, order: 1)],
            fields: [provider, roll]
        )
        host.annotate = { try await probe.annotate($0) }

        // An unknown row edited to text: the engine settles it unmarked, and the draft sends no mark.
        _ = try await host.set(fieldID: "provider", valueText: "", mark: .unknown)
        probe.reply = { _, _ in [ownRow("FamilySearch", nil, "", "https://familysearch.org")] }
        _ = try await host.set(fieldID: "provider", valueText: "FamilySearch", mark: .unknown)
        let settled = try #require(host.entries.first { $0.field.id == "provider" })
        #expect(settled.mark == nil)
        #expect(settled.openHref == "https://familysearch.org")
        #expect(host.draft?.values.first { $0.fieldID == "provider" }?.mark == nil)

        // A supplied reply's printed form is copied.
        probe.reply = { _, _ in [ownRow("Topeka", .supplied, "[Topeka]", "")] }
        _ = try await host.set(fieldID: "provider", valueText: "Topeka", mark: .supplied)
        #expect(host.entries.first { $0.field.id == "provider" }?.displayText == "[Topeka]")

        // A local set blanks the printed form until a reply brings one; a reply without the row changes nothing.
        probe.reply = { _, _ in [] }
        _ = try await host.set(fieldID: "provider", valueText: "Wichita", mark: .supplied)
        let blanked = try #require(host.entries.first { $0.field.id == "provider" })
        #expect(blanked.displayText == "")
        #expect(blanked.mark == .supplied)

        // A reply that returns after the owner's write is dropped.
        let (staleHost, staleProbe) = pageHost(reply: { _, _ in
            [catalogMetadataEntry(catalogMetadataField("page", label: "Page"), "9", suggested: true, mark: .supplied, displayText: "[9]")]
        })
        staleHost.entries[0].valueText = "9"
        staleHost.entries[0].hasValue = true
        staleHost.entries[0].mark = .supplied
        staleProbe.hold.isOn = true
        let write = Task { try await staleHost.set(fieldID: "page", valueText: "9", mark: .supplied) }
        await staleProbe.hold.untilSuspended(1)
        staleHost.markSaved(staleHost.entries)
        staleProbe.hold.release()
        _ = try await write.value
        #expect(staleHost.entries.first { $0.field.id == "page" }?.displayText == "")
    }

    @Test func theLaterOfTwoOverlappingWritesWins() async throws {
        let (host, probe) = pageHost(reply: { _, draft in
            let met = draft?.values.contains { $0.fieldID == "pages" } ?? false
            return [catalogMetadataEntry(
                catalogMetadataField("page", label: "Page"), suggested: true,
                requirement: CatalogCitationRequirement(need: .needed, metElsewhere: met, alternatives: [])
            )]
        })
        let board = MetadataBoardModel(host: host)

        probe.hold.isOn = true
        board.drafts["pages"] = "112"
        let first = Task { await board.save(fieldID: "pages") }
        await probe.hold.untilSuspended(1)
        probe.hold.isOn = false
        _ = await board.add(fieldID: "film", valueText: "7")
        #expect(host.entries.first { $0.field.id == "page" }?.requirement?.metElsewhere == false)

        // The earlier read's reply is dropped, and the last read covers both values.
        probe.hold.release()
        await first.value
        #expect(host.entries.first { $0.field.id == "page" }?.requirement?.metElsewhere == true)
    }

    @Test func anOverlappingWriteReadsTheEarlierValue() async throws {
        let (host, probe) = pageHost()
        let board = MetadataBoardModel(host: host)
        probe.hold.isOn = true
        board.drafts["pages"] = "112"
        let first = Task { await board.save(fieldID: "pages") }
        await probe.hold.untilSuspended(1)
        probe.hold.isOn = false
        _ = await board.add(fieldID: "film", valueText: "7")
        probe.hold.release()
        await first.value
        #expect(host.entries.first { $0.field.id == "pages" }?.valueText == "112")
        #expect(host.entries.first { $0.field.id == "page" }?.requirement?.metElsewhere == true)

        // A refused value never enters, whatever wrote while it was read.
        let (refusing, refusingProbe) = pageHost(reply: { _, draft in
            if draft?.values.contains(where: { $0.fieldID == "url" }) == true {
                throw catalogMetadataRefusal(params: ["url"])
            }
            return []
        })
        refusing.entries.append(catalogMetadataEntry(url, suggested: true, order: 2))
        refusing.markSaved(refusing.entries)
        let refusedBoard = MetadataBoardModel(host: refusing)
        refusingProbe.hold.isOn = true
        refusedBoard.drafts["url"] = "not a link"
        let refused = Task { await refusedBoard.save(fieldID: "url") }
        await refusingProbe.hold.untilSuspended(1)
        refusingProbe.hold.isOn = false
        _ = await refusedBoard.add(fieldID: "film", valueText: "7")
        refusingProbe.hold.release()
        await refused.value
        #expect(refusing.draft?.values.contains { $0.fieldID == "url" } == false)
        #expect(refusedBoard.suggested.contains { $0.field.id == "url" })
    }

    @Test func aSuggestionStaysOnTheBoardWhileItsValueIsReRead() async throws {
        let (host, probe) = pageHost()
        let board = MetadataBoardModel(host: host)
        probe.hold.isOn = true
        board.drafts["pages"] = "112"
        let save = Task { await board.save(fieldID: "pages") }
        await probe.hold.untilSuspended(1)
        #expect(board.suggested.contains { $0.field.id == "pages" })
        #expect(host.draft == nil)

        probe.hold.release()
        await save.value
        #expect(host.entries.first { $0.field.id == "pages" }?.hasValue == true)
        #expect(!board.suggested.contains { $0.field.id == "pages" })

        // A refused value on an empty suggestion row never leaves it.
        let (refusing, refusingProbe) = pageHost(reply: { _, draft in
            if draft?.values.contains(where: { $0.fieldID == "url" }) == true {
                throw catalogMetadataRefusal(params: ["url"])
            }
            return []
        })
        refusing.entries.append(catalogMetadataEntry(url, suggested: true, order: 2))
        refusing.markSaved(refusing.entries)
        let refusedBoard = MetadataBoardModel(host: refusing)
        refusingProbe.hold.isOn = true
        refusedBoard.drafts["url"] = "not a link"
        let refused = Task { await refusedBoard.save(fieldID: "url") }
        await refusingProbe.hold.untilSuspended(1)
        #expect(refusedBoard.suggested.contains { $0.field.id == "url" })
        refusingProbe.hold.release()
        await refused.value
        #expect(refusedBoard.suggested.contains { $0.field.id == "url" })
        #expect(refusedBoard.fieldErrorID == "url")
        #expect(refusing.draft == nil)
    }

    @Test func aReplyAfterMarkSavedIsDropped() async throws {
        let (host, probe) = pageHost()
        let board = MetadataBoardModel(host: host)
        probe.hold.isOn = true
        board.drafts["pages"] = "112"
        let save = Task { await board.save(fieldID: "pages") }
        await probe.hold.untilSuspended(1)

        let stored = [catalogMetadataEntry(
            catalogMetadataField("page", label: "Page"), suggested: true, requirement: requirement(.used)
        )]
        host.markSaved(stored)
        probe.hold.release()
        await save.value
        #expect(host.entries == stored)
    }

    @Test func aFailedReReadKeepsTheChangeAndTheRequirements() async throws {
        struct Unreachable: Error {}
        let (host, probe) = pageHost(reply: { _, _ in throw Unreachable() })
        let board = MetadataBoardModel(host: host)
        let before = host.entries.first { $0.field.id == "page" }?.requirement

        board.drafts["pages"] = "112"
        await board.save(fieldID: "pages")
        #expect(probe.drafts.count == 1)
        #expect(host.draft?.values.map(\.fieldID) == ["pages"])
        #expect(host.entries.first { $0.field.id == "page" }?.requirement == before)
        #expect(board.fieldError == nil)

        // A refusal that names another field (a gone owner) is no refusal of this value.
        probe.reply = { _, _ in throw catalogMetadataRefusal(params: ["owner"]) }
        _ = await board.add(fieldID: "film", valueText: "7")
        #expect(host.entries.contains { $0.field.id == "film" && $0.hasValue })
    }

    @Test func aRefusedValueStaysOnItsRowAndOutOfTheDraft() async throws {
        let (host, probe) = pageHost()
        let urlRow = catalogMetadataEntry(url, "https://example.org/a", order: 2)
        host.entries.append(urlRow)
        host.markSaved(host.entries)
        let board = MetadataBoardModel(host: host)
        probe.reply = { _, draft in
            if draft?.values.contains(where: { $0.fieldID == "url" && $0.valueText == "not a link" }) == true {
                throw catalogMetadataRefusal(params: ["url"])
            }
            return []
        }

        board.beginEdit(fieldID: "url")
        board.drafts["url"] = "not a link"
        await board.save(fieldID: "url")
        #expect(board.fieldErrorID == "url")
        #expect(board.fieldError != nil)
        #expect(board.editingFieldID == "url")
        #expect(host.entries.first { $0.field.id == "url" }?.valueText == "https://example.org/a")
        #expect(host.draft == nil)

        board.beginEdit(fieldID: "url")
        board.drafts["url"] = "https://example.org/x"
        await board.save(fieldID: "url")
        #expect(board.fieldError == nil)
        #expect(host.entries.first { $0.field.id == "url" }?.valueText == "https://example.org/x")

        // The Add row.
        probe.reply = { _, _ in throw catalogMetadataRefusal(params: ["film"]) }
        board.openAddRow()
        board.pickAddRowField("film")
        board.setAddRowValue("not a number")
        await board.confirmAddRow()
        #expect(board.addRow?.error != nil)
        #expect(board.addRow != nil)
        #expect(!ids(host.entries).contains("film"))
    }

    // MARK: Re-reading the rows

    private func rowsHost(
        _ reply: @escaping (Int, CatalogMetadataDraft?) throws -> [CatalogMetadataEntry]
    ) -> (MetadataDraftHost, AnnotateProbe) {
        let a = catalogMetadataField("a", label: "A")
        let b = catalogMetadataField("b", label: "B")
        let c = catalogMetadataField("c", label: "C")
        let d = catalogMetadataField("d", label: "D")
        let probe = AnnotateProbe(reply: reply)
        let host = MetadataDraftHost(
            entries: [
                catalogMetadataEntry(a, "1", order: 0),
                catalogMetadataEntry(b, "2", order: 1),
                catalogMetadataEntry(c, suggested: true, order: 2),
            ],
            fields: [a, b, c, d]
        )
        host.annotate = { try await probe.annotate($0) }
        return (host, probe)
    }

    private func rowsAB(extra: [CatalogMetadataEntry] = []) -> [CatalogMetadataEntry] {
        [
            catalogMetadataEntry(catalogMetadataField("a", label: "A"), "1", order: 0),
            catalogMetadataEntry(catalogMetadataField("b", label: "B"), "2", order: 1),
        ] + extra
    }

    private func suggestion(_ id: String, order: Int32 = 2) -> CatalogMetadataEntry {
        catalogMetadataEntry(catalogMetadataField(id, label: id.uppercased()), suggested: true, order: order)
    }

    /// T-4: the annotator sends a new Source's board in place of the owner and parents.
    @Test func annotatorSendsNewSource() async throws {
        let store = FakeStore()
        let newSource = CatalogNewSource(sourceTypeID: "t1", seedSourceID: "s1", date: nil, dateMark: nil)
        let annotate = store.draftBoardAnnotator(
            projectDir: "/tmp/p", level: .source, owner: { nil }, parents: [], newSource: { newSource }
        )
        _ = try await annotate(nil)
        var call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.newSource == newSource)
        #expect(call.parents.isEmpty)
        #expect(call.owner == nil)

        let plain = store.draftBoardAnnotator(
            projectDir: "/tmp/p", level: .artifact, owner: { nil }, parents: [MetadataOwner(level: .source, id: "s1")]
        )
        _ = try await plain(nil)
        call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.newSource == nil)
        #expect(call.parents == [MetadataOwner(level: .source, id: "s1")])
    }

    /// T-6: rows a re-read brings replace the host's; the baseline and the dismissals stay.
    @Test func rereadRowsKeepsBaselineAndDismissals() async throws {
        let (host, probe) = rowsHost { _, _ in [] }
        _ = try await host.dismissSuggestion(fieldID: "c")
        probe.reply = { _, _ in rowsAB(extra: [suggestion("d")]) }
        await host.rereadRows()
        #expect(ids(host.entries) == ["a", "b", "d"])
        #expect(host.rowsState == .idle)
        let draft = try #require(host.draft)
        #expect(draft.layout.filter(\.dismissed).map(\.fieldID) == ["c"])

        // A later edit's re-read copies requirements only: the rows stay.
        probe.reply = { _, _ in [suggestion("e")] }
        _ = try await host.set(fieldID: "d", valueText: "x", mark: nil)
        #expect(ids(host.entries) == ["a", "b", "d"])

        // Rows back to what the board opened with, no value changed: only the dismissal is a change.
        let (back, backProbe) = rowsHost { _, _ in [] }
        _ = try await back.dismissSuggestion(fieldID: "c")
        backProbe.reply = { _, _ in rowsAB() }
        await back.rereadRows()
        let backDraft = try #require(back.draft)
        #expect(backDraft.values.map(\.fieldID) == ["a", "b"])
        #expect(backDraft.layout.filter(\.dismissed).map(\.fieldID) == ["c"])
        #expect(backDraft.layout.filter { !$0.dismissed }.map(\.fieldID) == ["a", "b"])

        // With nothing dismissed and the opening rows back, there is no draft.
        let (same, sameProbe) = rowsHost { _, _ in [] }
        sameProbe.reply = { _, _ in
            rowsAB(extra: [suggestion("c")])
        }
        await same.rereadRows()
        #expect(same.draft == nil)
    }

    /// T-7: a write during a re-read of rows brings the rows with its own reply.
    @Test func writeDuringRereadRowsBringsTheRows() async throws {
        let replaced = OSAllocatedUnfairLock(initialState: 0)
        let (host, probe) = rowsHost { call, draft in
            let d = draft?.values.first { $0.fieldID == "d" }?.valueText
            return call == 1
                ? self.rowsAB(extra: [self.suggestion("x")])
                : self.rowsAB(extra: [catalogMetadataEntry(catalogMetadataField("d", label: "D"), d ?? "", order: 2)])
        }
        host.onRowsReplaced = { replaced.withLock { $0 += 1 } }
        probe.hold.isOn = true
        let reread = Task { await host.rereadRows() }
        await probe.hold.untilSuspended(1)
        probe.hold.isOn = false
        _ = try await host.set(fieldID: "d", valueText: "9", mark: nil)
        #expect(host.rowsState == .idle)
        #expect(host.entries.first { $0.field.id == "d" }?.valueText == "9")
        probe.hold.release()
        await reread.value
        #expect(ids(host.entries) == ["a", "b", "d"])
        #expect(replaced.withLock { $0 } == 1)

        // A value the engine refuses: it throws, and the rows still come.
        let refusedReplaced = OSAllocatedUnfairLock(initialState: 0)
        let (refusing, refusingProbe) = rowsHost { call, draft in
            if draft?.values.contains(where: { $0.fieldID == "d" }) == true {
                throw catalogMetadataRefusal(params: ["d"])
            }
            return call == 1 ? self.rowsAB() : self.rowsAB(extra: [self.suggestion("x")])
        }
        refusing.onRowsReplaced = { refusedReplaced.withLock { $0 += 1 } }
        refusingProbe.hold.isOn = true
        let held = Task { await refusing.rereadRows() }
        await refusingProbe.hold.untilSuspended(1)
        refusingProbe.hold.isOn = false
        do {
            _ = try await refusing.set(fieldID: "d", valueText: "no", mark: nil)
            Issue.record("the refused value did not throw")
        } catch {}
        #expect(ids(refusing.entries) == ["a", "b", "x"])
        #expect(refusing.rowsState == .idle)
        #expect(refusedReplaced.withLock { $0 } == 1)
        refusingProbe.hold.release()
        await held.value

        // A write whose own read fails leaves the rows failed.
        struct Unreachable: Error {}
        let (failing, failingProbe) = rowsHost { call, _ in
            if call == 2 { throw Unreachable() }
            return self.rowsAB()
        }
        failingProbe.hold.isOn = true
        let pending = Task { await failing.rereadRows() }
        await failingProbe.hold.untilSuspended(1)
        failingProbe.hold.isOn = false
        _ = try await failing.set(fieldID: "d", valueText: "9", mark: nil)
        if case .failed = failing.rowsState {} else { Issue.record("rows state \(failing.rowsState), want failed") }
        failingProbe.hold.release()
        await pending.value
    }

    /// T-8: a second re-read of rows makes the first stale; a save while one is due ends it.
    @Test func secondRereadRowsWins() async throws {
        let replaced = OSAllocatedUnfairLock(initialState: 0)
        let (host, probe) = rowsHost { call, _ in
            call == 1 ? self.rowsAB(extra: [self.suggestion("x")]) : self.rowsAB(extra: [self.suggestion("d")])
        }
        host.onRowsReplaced = { replaced.withLock { $0 += 1 } }
        probe.hold.isOn = true
        let first = Task { await host.rereadRows() }
        await probe.hold.untilSuspended(1)
        let second = Task { await host.rereadRows() }
        await probe.hold.untilSuspended(2)
        probe.hold.releaseNewest()
        await second.value
        #expect(ids(host.entries) == ["a", "b", "d"])
        probe.hold.release()
        await first.value
        #expect(ids(host.entries) == ["a", "b", "d"])
        #expect(replaced.withLock { $0 } == 1)

        let (saved, savedProbe) = rowsHost { _, _ in self.rowsAB(extra: [self.suggestion("x")]) }
        savedProbe.hold.isOn = true
        let pending = Task { await saved.rereadRows() }
        await savedProbe.hold.untilSuspended(1)
        #expect(saved.rowsState == .due)
        let before = saved.entries
        saved.markSaved(saved.entries)
        #expect(saved.rowsState == .idle)
        savedProbe.hold.release()
        await pending.value
        #expect(saved.entries == before)
    }
}
