import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct SourceListEntryTests {
    private let projectDir = "/tmp/source-list-entry.provenencia"
    private let sourceID = "src-1"

    private let bookLine = CatalogCitationRender(
        runs: [
            CatalogCitationRun(text: "Andreas, Alfred Theodore. ", italic: false),
            CatalogCitationRun(text: "History of the State of Kansas", italic: true),
            CatalogCitationRun(text: ". Chicago: A. T. Andreas, 1883.", italic: false),
        ],
        plain: "Andreas, Alfred Theodore. History of the State of Kansas. Chicago: A. T. Andreas, 1883."
    )

    private final class Writes {
        var payloads: [PVClipboardPayload] = []
    }

    private func makePage(
        hasListFormat: Bool = true
    ) async -> (model: SourcePageModel, store: FakeStore, session: WorkspaceSession, writes: Writes) {
        let store = makeSourcePageStore(
            projectDir: projectDir,
            sourceID: sourceID,
            source: CatalogSource(
                id: sourceID, ref: "SRC-2KB83", sourceTypeID: "t-book",
                title: "History of the State of Kansas", description: ""
            ),
            types: [
                CatalogSourceType(
                    id: "t-book", key: "book", origin: "provenencia", label: "Book", description: "",
                    hasListFormat: hasListFormat
                ),
            ]
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let writes = Writes()
        let model = makeSourcePageModel(
            store: store, projectDir: projectDir, sourceID: sourceID, session: session,
            writeClipboard: { writes.payloads.append($0) }
        )
        await model.warmFromSession()
        return (model, store, session, writes)
    }

    private func citationsInvalid() -> Error {
        CoreInvokeError.coded(status: 1, code: "citations.invalid", kind: .user, params: [])
    }

    @Test func copiesTheRenderedEntry() async throws {
        let (model, store, session, writes) = await makePage()
        store.previewReplies[.list] = CatalogCitationPreview(render: bookLine)
        #expect(store.previewCalls.isEmpty)

        await model.copySourceListEntry()

        #expect(store.previewCalls == [
            RenderCitationPreviewCall(form: .list, format: nil, fieldChoices: [:], sourceID: sourceID),
        ])
        let written = try #require(writes.payloads.first)
        #expect(writes.payloads.count == 1)
        #expect(written.plain == bookLine.plain)
        let emphasized = try #require(written.rich).runs.filter {
            $0[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] == .emphasized
        }
        #expect(emphasized.count == 1)
        #expect(session.toasts.cards == [ToastCard(.success, "Source-list entry copied", bookLine.plain)])
    }

    @Test func failureAndEmptyToasts() async {
        let (model, store, session, writes) = await makePage()
        store.previewError = citationsInvalid()
        await model.copySourceListEntry()
        #expect(writes.payloads.isEmpty)
        #expect(session.toasts.cards == [ToastCard(
            .danger, "Couldn't build the source-list entry", L10n.Errors.message(for: citationsInvalid())
        )])

        let (other, otherStore, otherSession, otherWrites) = await makePage()
        otherStore.previewReplies[.list] = CatalogCitationPreview()
        await other.copySourceListEntry()
        #expect(otherWrites.payloads.isEmpty)
        #expect(otherSession.toasts.cards == [ToastCard(
            .info, "Nothing to copy: the source-list entry is empty."
        )])
    }

    @Test func notFoundLeavesWithoutAToast() async {
        let (model, store, session, writes) = await makePage()
        store.previewError = FakeStore.sourceNotFound
        await model.copySourceListEntry()
        #expect(writes.payloads.isEmpty)
        #expect(session.toasts.cards.isEmpty)
        #expect(model.gone != nil)
    }

    @Test func buildingWhileTheRenderRuns() async {
        let (model, store, _, _) = await makePage()
        store.previewReplies[.list] = CatalogCitationPreview(render: bookLine)
        store.previewHold.isOn = true
        let task = Task { await model.copySourceListEntry() }
        await store.previewHold.untilSuspended(1)
        #expect(model.isBuildingSourceListEntry)
        store.previewHold.isOn = false
        store.previewHold.release()
        await task.value
        #expect(!model.isBuildingSourceListEntry)

        store.previewReplies[.list] = CatalogCitationPreview()
        await model.copySourceListEntry()
        #expect(!model.isBuildingSourceListEntry)

        store.previewError = citationsInvalid()
        await model.copySourceListEntry()
        #expect(!model.isBuildingSourceListEntry)
    }

    @Test func menuRowsFollowTheType() async {
        let actions = SourcePageMenu.Actions(copyListEntry: {}, copySource: {}, deleteSource: {})
        let all = SourcePageMenu.items(offersListEntry: true, isBuilding: false, actions: actions)
        #expect(all.map(\.accessibilityIdentifier) == [
            "sources.page.sourceMenu.copySourceListEntry",
            "sources.page.sourceMenu.copySource",
            "sources.page.sourceMenu.deleteSource",
        ])
        let none = SourcePageMenu.items(offersListEntry: false, isBuilding: false, actions: actions)
        #expect(none.map(\.accessibilityIdentifier) == [
            "sources.page.sourceMenu.copySource",
            "sources.page.sourceMenu.deleteSource",
        ])
        let building = SourcePageMenu.items(offersListEntry: true, isBuilding: true, actions: actions)
        #expect(L10n.string(building[0].title) == "Building source-list entry…")
        #expect(!building[0].isEnabled)

        let (model, _, _, _) = await makePage()
        #expect(model.offersSourceListEntry)
        let (blank, _, _, _) = await makePage(hasListFormat: false)
        #expect(!blank.offersSourceListEntry)

        let store = makeSourcePageStore(
            projectDir: projectDir, sourceID: sourceID,
            source: CatalogSource(id: sourceID, ref: "SRC-2KB83", sourceTypeID: "t-book", title: "T", description: ""),
            types: [CatalogSourceType(
                id: "t-book", key: "book", origin: "provenencia", label: "Book", description: "", hasListFormat: true
            )]
        )
        let cold = makeSourcePageModel(store: store, projectDir: projectDir, sourceID: sourceID)
        #expect(!cold.offersSourceListEntry)
    }
}
