import Foundation
@testable import Provenencia

/// A store that holds one Source with its types and its Source board rows, and answers each write with
/// the effects that refresh the Source's graph list. The page suites add what else they read.
@MainActor
func makeSourcePageStore(
    projectDir: String,
    sourceID: String,
    source: CatalogSource,
    types: [CatalogSourceType],
    metadata: [CatalogMetadataEntry] = []
) -> FakeStore {
    let store = FakeStore()
    store.sourcesByProject[projectDir] = [source]
    store.sourceTypesByProject[projectDir] = types
    store.metadataByOwner[MetadataOwner(level: .source, id: sourceID)] = metadata
    store.nextWriteEffects = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .evidenceGraphs, ids: [sourceID])])
    return store
}

/// The Source page's model over `store`, in `session` or a new one for the project.
@MainActor
func makeSourcePageModel(
    store: FakeStore,
    projectDir: String,
    sourceID: String,
    session: WorkspaceSession? = nil,
    writeClipboard: @escaping (PVClipboardPayload) -> Void = { _ in }
) -> SourcePageModel {
    let session = session ?? WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
    return SourcePageModel(
        sourceID: sourceID,
        session: session,
        userID: "00000000-0000-7000-8000-000000000001",
        sessionDisplayName: "Jake Robins",
        store: store,
        writeClipboard: writeClipboard
    )
}
