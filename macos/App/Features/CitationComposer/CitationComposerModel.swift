import AppKit
import Foundation
import Observation

/// Citation composer coordinator: identity, its unsaved-work entry, and child models.
@MainActor
@Observable
final class CitationComposerModel {
    enum Phase: Equatable {
        case loading
        case compose
        case loadFailed
    }

    struct PendingTranscriptionConfirm: Identifiable, Equatable {
        var id = UUID()
        var existingText: String
        var includeWholePage: Bool
        var pastePage: Int? = nil
        var pasteLineCount: Int? = nil

        var isPaste: Bool { pastePage != nil }
    }

    /// The one dialog on screen; a prompt closes to nothing.
    enum ComposerPresented: Equatable {
        case transcription(PendingTranscriptionConfirm)
        case deleteImpact
    }

    enum CatalogWarmError: Error {
        case handleMissing
    }

    let sourceID: String
    let graphID: String
    /// The location the composer opened on: its Citation, else its Artifact, else neither. `prepare()`
    /// reads it once; after that the current location is read only by ``follow(location:)``.
    let opening: WorkspaceLocation
    let userID: String
    let store: any GenealogyStore
    let session: WorkspaceSession
    let context: CitationComposerContext
    @ObservationIgnored
    weak var navigation: WorkspaceNavigation?

    let deleteImpact = DeleteImpactFlow()
    var pendingImpact: PVDeleteImpactRequest? {
        get { deleteImpact.request }
        set { applyDeleteImpactRequest(newValue) }
    }
    private var loadedCitationRef = ""

    let fields = CitationFieldsDraft()
    private(set) var presented: ComposerPresented?
    /// The board a new Citation starts with (what it inherits from its graph and Artifact), read when
    /// the composer opens a blank Citation. Nil until the read answers, and while a Citation is open.
    var draftMetadataRows: [CatalogMetadataEntry]?
    /// Why the new Citation's board could not be read, as the Metadata panel shows it; nil when it was read.
    var draftMetadataFailure: String?
    /// Which draft board read is the current one; an answer for an older one is dropped.
    @ObservationIgnored var draftMetadataReadID = 0
    /// The board the Metadata panel shows: live for a saved Citation, a draft for a new one, nil while
    /// there is none (`syncMetadataBoard()`).
    var metadataPanelBoard: MetadataPanelBoard?
    var metadataBoard: MetadataBoardModel? { metadataPanelBoard?.board }
    /// The panel's one clear confirm.
    let metadataDialogs = MetadataBoardDialogs()
    /// Bumped to bring the Metadata panel's board into view (Keep editing).
    var metadataShowRequest = 0
    /// The message of a board write that no row could show.
    var metadataWriteFailure: String?
    /// Whether Regular width shows Metadata in place of the Citation panel; kept after quit.
    let regularShowsMetadata: RememberedFlag
    /// Why the last Citation load failed, shown under the Citation picker naming
    /// the Citation. Cleared by the next load that succeeds and by a new Citation.
    private(set) var citationLoadError: String?
    var isSwitchingCitation = false
    let transcriptions: CitationTranscriptionModel

    private(set) var phase: Phase = .loading
    var sourceTitle: String { workspace?.source.title ?? "" }
    /// The Artifacts linked to this Evidence graph, in the Source page's order.
    var artifacts: [CatalogArtifact] {
        session.linkedArtifacts(graphID: graphID, artifacts: workspace?.artifacts ?? []) ?? []
    }
    /// The selected Artifact's Citation list handle, once the session holds it.
    var listedCitationsHandle: QueryHandle<[CatalogListedCitation]>? {
        guard let artifactID = selectedArtifactID else { return nil }
        return session.queryHandle(context.citationsKey(artifactID: artifactID))
    }
    /// The cached Citation list of the selected Artifact; nil until it first loads.
    var listedCitationsValue: [CatalogListedCitation]? { listedCitationsHandle?.value }
    var listedCitations: [CatalogListedCitation] { listedCitationsValue ?? [] }

    private(set) var identityAnnouncement: String = ""
    var pendingTranscriptionConfirm: PendingTranscriptionConfirm? {
        get {
            if case .transcription(let value) = presented { return value }
            return nil
        }
        set {
            if let newValue {
                show(.transcription(newValue))
            } else if case .transcription = presented {
                show(nil)
            }
        }
    }
    private(set) var loadError: String?
    private(set) var loadFailureIsMissingCitation = false
    var selectedArtifactID: String? {
        get { context.artifactID }
        set { context.artifactID = newValue }
    }

    private let identitySwitch = LatestCall()

    let artifactViewer: ArtifactViewerModel
    private(set) var armedRegionTool: ArtifactRegionTool?
    var viewerPage: Int { artifactViewer.page }
    var viewerPageCount: Int { artifactViewer.pageCount }
    var locatorCapabilities: ArtifactLocatorCapabilities {
        artifactViewer.locatorCapabilities
    }
    var isTranscribing: Bool { transcriptions.isTranscribing }
    var transcriptionOCRMessage: String? { transcriptions.ocrMessage }

    init(
        sourceID: String,
        graphID: String,
        opening: WorkspaceLocation,
        session: WorkspaceSession,
        store: any GenealogyStore,
        userID: String,
        ocrEngine: any OCREngine = VisionOCREngine(),
        sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) },
        defaults: UserDefaults = .standard
    ) {
        self.regularShowsMetadata = RememberedFlag(
            key: "pv.citationComposer.regularShowsMetadata", default: false, defaults: defaults
        )
        self.sourceID = sourceID
        self.graphID = graphID
        self.opening = opening
        self.session = session
        self.store = store
        self.artifactViewer = ArtifactViewerModel(store: store)
        self.userID = userID
        self.context = CitationComposerContext(
            store: store,
            session: session,
            userID: userID,
            sourceID: sourceID,
            graphID: graphID
        )
        context.artifactID = opening.artifactId
        fields.attach(context)
        self.transcriptions = CitationTranscriptionModel(
            fields: fields,
            artifactViewer: artifactViewer,
            ocrEngine: ocrEngine,
            sleep: sleep
        )
    }

    var locator: CitationLocatorDraft {
        get { fields.locator }
        set { fields.locator = newValue }
    }
    var transcription: String {
        get { fields.transcription }
        set {
            transcriptions.noteUserEditedTranscription()
            fields.transcription = newValue
        }
    }
    var transcriptionUncertain: Bool {
        get { fields.transcriptionUncertain }
        set { fields.transcriptionUncertain = newValue }
    }
    var transcriptionNote: String {
        get { fields.transcriptionNote }
        set { fields.transcriptionNote = newValue }
    }
    var citationDescription: String {
        get { fields.description }
        set { fields.description = newValue }
    }
    var activeCitationID: String? {
        get { context.citationID }
        set { context.citationID = newValue }
    }
    var hasNoArtifacts: Bool { phase == .compose && artifacts.isEmpty }
    var selectedArtifact: CatalogArtifact? {
        artifacts.first { $0.id == selectedArtifactID }
    }
    var isPDFArtifact: Bool { artifactViewer.kind == .pdf }
    var isImageArtifact: Bool { artifactViewer.kind == .image }
    var isLocatorArtifactOnly: Bool { locator.isArtifactOnly }
    var locatorPage: Int? { locator.page }
    var activeCitationRef: String {
        activeCitationID.flatMap(citationRef(for:)) ?? loadedCitationRef
    }

    /// The ref of Citation `id`: its listing row's, else the loaded Citation's
    /// when `id` is the open one. Nil when neither knows it.
    func citationRef(for id: String) -> String? {
        if let listed = listedCitation(id) { return listed.citation.ref }
        guard id == activeCitationID, !loadedCitationRef.isEmpty else { return nil }
        return loadedCitationRef
    }

    func listedCitation(_ id: String) -> CatalogListedCitation? {
        listedCitations.first(where: { $0.id == id })
    }

    /// The Artifacts this graph links as the Citations control draws them: with the cover flagged.
    /// Empty until the Source page's workspace loads. The picker and the default Artifact read it.
    var artifactRows: [EvidenceGraphArtifacts.Row] {
        guard let workspace else { return [] }
        return EvidenceGraphArtifacts.linked(artifacts, coverArtifactID: workspace.source.coverArtifactID)
    }

    /// The Citation column header's count; nil when no Citation is listed.
    var citationsMeta: String? {
        listedCitations.isEmpty ? nil : L10n.CitationComposer.citationsCount(listedCitations.count)
    }

    func citationStepLabel(for id: String?) -> String {
        guard let id, !id.isEmpty,
              let listed = listedCitations.first(where: { $0.citation.id == id })
        else {
            return L10n.CitationMenuRow.citationClosed(
                L10n.string(L10n.CitationComposer.newCitation),
                L10n.string(L10n.CitationComposer.notSavedYet)
            )
        }
        return CitationLineDisplay.closedLabel(listed)
    }

    var citationCountsByArtifact: [String: Int] {
        let handle: QueryHandle<[String: Int]>? = session.queryHandle(citationCountsKey)
        return handle?.value ?? [:]
    }

    func listedCount(for artifactID: String) -> Int {
        citationCountsByArtifact[artifactID, default: 0]
    }

    var imageRaster: NSImage? { transcriptions.imageRaster }

    var canAutoTranscribe: Bool { transcriptions.canAutoTranscribe }

    var canPasteTranscription: Bool { transcriptions.canPasteTranscription }

    var transcriptionActionHint: String { transcriptions.actionHint }

    var autoTranscribeHint: String { transcriptions.autoTranscribeHint }

    var needsWholePageWarning: Bool { transcriptions.needsWholePageWarning }

    var workspaceKey: CatalogQueryKey { .sourceWorkspace(project: session.projectKey, sourceId: sourceID) }
    var citationCountsKey: CatalogQueryKey { .citationCounts(project: session.projectKey, graphId: graphID) }
    var evidenceGraphsKey: CatalogQueryKey { session.evidenceGraphsKey }
    var metadataFieldsKey: CatalogQueryKey { .metadataFieldsList(project: session.projectKey) }

    private var workspace: CatalogSourceWorkspace? {
        let handle: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(workspaceKey)
        return handle?.value
    }

    func prepare() async {
        let startedOn = navigation?.currentLocation
        phase = .loading
        loadError = nil
        loadFailureIsMissingCitation = false
        do {
            try await warmCatalogHandles()
            if let citationID = opening.citationId {
                do {
                    try await loadCitation(citationID)
                } catch {
                    showMissingCitation()
                    return
                }
            } else {
                resetComposerIdentity(keepLocator: false)
            }
            let artifacts = self.artifacts
            if let selected = selectedArtifactID, !artifacts.contains(where: { $0.id == selected }) {
                resetComposerIdentity(keepLocator: false)
            }
            if artifacts.isEmpty {
                selectedArtifactID = nil
                resetComposerIdentity(keepLocator: false)
            } else if activeCitationID != nil {
                // Loaded citation already has artifact + locator; do not reset to artifact-only.
                await reloadArtifactViewer(preferredPage: fields.locator.page)
            } else if artifacts.count == 1 {
                await applySelectedArtifact(artifacts[0].id)
            } else if workspace != nil {
                selectedArtifactID = EvidenceGraphArtifacts.defaultID(
                    in: artifactRows,
                    citationCounts: citationCountsByArtifact,
                    selectedID: selectedArtifactID
                )
                if let id = selectedArtifactID {
                    await applySelectedArtifact(id)
                }
            }
            await reloadListedCitations()
            if activeCitationID == nil { refreshDraftMetadata() } else { syncMetadataBoard() }
            phase = .compose
            // A location that moved while this first load ran is followed, not overwritten.
            if let navigation, let startedOn, navigation.currentLocation != startedOn {
                follow(location: navigation.currentLocation)
            } else {
                writeLocation()
            }
        } catch is CatalogWarmError {
            loadFailureIsMissingCitation = false
            loadError = L10n.string(L10n.CitationComposer.catalogUnavailable)
            phase = .loadFailed
        } catch {
            loadFailureIsMissingCitation = false
            loadError = L10n.Errors.message(for: error)
            phase = .loadFailed
        }
    }

    func requestSelectArtifact(_ id: String) {
        requestStep { await self.selectArtifactAndLoad(id) }
    }

    func selectCitation(_ id: String?) {
        if id == nil || id?.isEmpty == true {
            beginNewCitation()
            return
        }
        requestStep { await self.selectCitationAndLoad(id) }
    }

    func beginNewCitation() {
        requestStep { await self.selectCitationAndLoad(nil) }
    }

    /// A switch of Citation or Artifact rewrites the entry in place, so it asks the window's leave
    /// check first (``WorkspaceNavigation/moveInPlace(_:)``): dirty fields raise the shared question,
    /// and a save or transcription in flight holds it. Off screen (no navigation) it runs at once.
    func requestStep(_ work: @escaping @MainActor () async -> Void) {
        guard let navigation else {
            startIdentitySwitch(work)
            return
        }
        navigation.moveInPlace { [weak self] in self?.startIdentitySwitch(work) }
    }

    /// Saves the open Citation, and a save that went through returns to the graph's cards, where the
    /// Citation is selected (the entry names it): the move is the save's own, so it goes only while the
    /// researcher is still on the page the save was made from
    /// (``WorkspaceNavigation/goAfterSave(from:to:onKeepEditing:)``). A save that failed shows its
    /// error and stays; so does one with text typed during the save, which stays on the page. A move says
    /// so first, with a toast naming the Citation.
    func saveCitation() async {
        let page = navigation?.currentLocation
        // A new Citation's board is written with it: typing the board has not confirmed stops the save.
        var draft: CatalogMetadataDraft?
        if activeCitationID == nil, case .draft(let host, let board, _)? = metadataPanelBoard {
            if let message = board.unconfirmedInputMessage {
                fields.error = message
                showMetadataPanel()
                return
            }
            draft = host.draft
        }
        guard await fields.saveCitation(metadata: draft) else { return }
        // The saved Citation's board is live from here, so the leave asks nothing about the draft.
        syncMetadataBoard()
        // A create names its Citation in the entry.
        writeLocation()
        guard let navigation, let page, let citationID = context.citationID, !fields.isDirty else { return }
        session.toasts.add(
            tone: .success,
            title: L10n.CitationComposer.savedToast(ref: activeCitationRef.isEmpty ? citationID : activeCitationRef),
            message: nil
        )
        let saved = page.showingComposer(citationID: citationID, artifactID: selectedArtifactID)
        navigation.goAfterSave(from: saved, to: saved.showingCards())
    }

    /// Return to graph, and the load-failed gate's Back: the graph's cards, the Artifact kept and the Citation
    /// selected there. Goes only while the researcher is on this page and no leave is held: with
    /// unsaved changes the window asks first (``WorkspaceNavigation/goAfterSave(from:to:onKeepEditing:)``).
    func goToCards() {
        guard let navigation else { return }
        let current = navigation.currentLocation
        navigation.goAfterSave(from: current, to: current.showingCards())
    }

    func askDeleteCitation() async {
        guard let id = activeCitationID else { return }
        let snippet = fields.transcription.trimmingCharacters(in: .whitespacesAndNewlines)
        await presentImpact(
            kind: .citation,
            id: id,
            ref: activeCitationRef.isEmpty ? id : activeCitationRef,
            title: snippet.isEmpty ? L10n.string(L10n.CitationComposer.untitledCitation) : snippet
        )
    }

    func confirmPendingImpact() async {
        _ = await deleteImpact.confirm { target in
            guard DeleteImpactKind(rawValue: target.kind) == .citation else { return }
            let effects = try await session.saving {
                try await store.deleteCitation(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    citationID: target.id
                )
            }
            context.applyWrite(effects)
            resetComposerIdentity(keepLocator: true)
            await reloadListedCitations()
            await presentAfterIdentityChange()
        }
        if let message = deleteImpact.error {
            fields.error = message
        }
        if deleteImpact.request == nil, case .deleteImpact = presented {
            show(nil)
        }
    }

    func awaitIdentitySwitch() async {
        await identitySwitch.settle()
    }

    /// One rule for when the Citation can be saved; the evidence column's Save reads it.
    var citationSaveBlocked: Bool { isWorkInFlight }

    /// A Citation save or an Auto Transcribe is running: the Save button is off and a leave waits.
    var isWorkInFlight: Bool {
        fields.isSaving || isTranscribing
    }

    var canSaveCitation: Bool {
        !citationSaveBlocked && (fields.isDirty || activeCitationID == nil)
    }

    @discardableResult
    func setPageFromViewer() -> Bool {
        guard !isDrawingRegion else { return false }
        return setPage(artifactViewer.page)
    }

    @discardableResult
    func setPage(_ page: Int) -> Bool {
        guard !isTranscribing else { return false }
        return locator.setPage(page, capabilities: locatorCapabilities)
    }

    @discardableResult
    func setRegion(_ draft: ArtifactRegionDraft) -> Bool {
        guard !isTranscribing else { return false }
        let ok = locator.setRegion(draft, capabilities: locatorCapabilities, viewerPage: artifactViewer.page)
        if ok { armedRegionTool = nil }
        return ok
    }

    func clearRegion() {
        guard !isTranscribing, !isDrawingRegion else { return }
        locator.clearRegion()
    }
    func resetToEntireArtifact() {
        guard !isTranscribing, !isDrawingRegion else { return }
        locator.resetToEntireArtifact()
        armedRegionTool = nil
    }
    func removePage() {
        guard !isTranscribing, !isDrawingRegion else { return }
        locator.removePage()
    }
    func removeRegion() {
        guard !isTranscribing, !isDrawingRegion else { return }
        locator.clearRegion()
    }
    func disarmRegionTool() {
        armedRegionTool = nil
    }

    /// The one armed tool the strip, the overlay and the locator lock see. A tool closes Find and
    /// arms; nil disarms.
    var viewerArmedRegionTool: ArtifactRegionTool? {
        get { armedRegionTool }
        set {
            guard let tool = newValue else {
                disarmRegionTool()
                return
            }
            artifactViewer.closeFind()
            armedRegionTool = tool
        }
    }

    /// A region is being drawn for the Citation. Drawing locks the Citation's locator controls.
    var isDrawingRegion: Bool { armedRegionTool != nil }

    func requestAutoTranscribe() {
        guard canAutoTranscribe else { return }
        if let pending = transcriptions.autoTranscribeConfirmIfNeeded() {
            pendingTranscriptionConfirm = pending
            return
        }
        transcriptions.startAutoTranscribe()
    }

    func confirmAutoTranscribe() {
        pendingTranscriptionConfirm = nil
        transcriptions.startAutoTranscribe()
    }

    func cancelAutoTranscribeConfirm() {
        if case .transcription = presented { pendingTranscriptionConfirm = nil }
    }

    func requestPasteTranscription() {
        guard canPasteTranscription else { return }
        if let pending = transcriptions.pasteConfirmIfNeeded() {
            pendingTranscriptionConfirm = pending
            return
        }
        transcriptions.applyPasteTranscription()
    }

    func confirmPasteTranscription() {
        pendingTranscriptionConfirm = nil
        transcriptions.applyPasteTranscription()
    }

    func dismissTranscriptionOCRMessage() {
        transcriptions.dismissOCRMessage()
    }

    /// Cancel on the running reading: a held leave ends as Keep editing, then the reading stops.
    func stopAutoTranscribe() {
        guard isTranscribing else { return }
        navigation?.stayAfterStoppedWork()
        transcriptions.stopAutoTranscribe()
    }

    func awaitAutoTranscribe() async {
        await transcriptions.awaitAutoTranscribe()
    }

    func sourcePageLocation() -> WorkspaceLocation {
        .sourcePage(sourceId: sourceID)
    }

    private func resetComposerIdentity(keepLocator: Bool) {
        activeCitationID = nil
        loadedCitationRef = ""
        fields.resetBlank(keepLocator: keepLocator)
        show(nil)
        refreshDraftMetadata()
    }

    func show(_ next: ComposerPresented?) {
        let leavingDelete: Bool
        if case .deleteImpact = presented { leavingDelete = true } else { leavingDelete = false }
        let enteringDelete: Bool
        if case .deleteImpact = next { enteringDelete = true } else { enteringDelete = false }
        if leavingDelete && !enteringDelete {
            deleteImpact.cancel()
        }
        if next != nil && !enteringDelete {
            deleteImpact.cancel()
        }
        presented = next
    }

    func applyDeleteImpactRequest(_ value: PVDeleteImpactRequest?) {
        deleteImpact.applyRequest(value)
        if value == nil {
            if case .deleteImpact = presented { show(nil) }
        } else {
            show(.deleteImpact)
        }
    }

    func presentImpact(kind: DeleteImpactKind, id: String, ref: String, title: String) async {
        fields.error = nil
        fields.clearSaveFailure()
        await deleteImpact.ask(kind: kind, id: id, ref: ref, title: title) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: kind,
                id: id
            )
        }
        if deleteImpact.request != nil {
            show(.deleteImpact)
        } else if let message = deleteImpact.error {
            fields.error = message
        }
    }

    /// The page has gone away: drops the identity switch still running, so nothing is written into
    /// the entry that is current then, and ends a running reading without speaking.
    func stopPageWork() {
        identitySwitch.cancel()
        isSwitchingCitation = false
        if isTranscribing { transcriptions.endRun(message: nil) }
    }

    /// The load-failed gate for a Citation that is gone.
    private func showMissingCitation() {
        resetComposerIdentity(keepLocator: false)
        loadFailureIsMissingCitation = true
        loadError = L10n.string(L10n.CitationComposer.citationMissing)
        phase = .loadFailed
    }

    private func startIdentitySwitch(_ work: @escaping @MainActor () async -> Void) {
        citationLoadError = nil
        isSwitchingCitation = true
        identitySwitch.start({ await work() }, apply: { [weak self] _ in self?.isSwitchingCitation = false })
    }

    private func selectArtifactAndLoad(_ id: String) async {
        guard artifacts.contains(where: { $0.id == id }), id != selectedArtifactID else { return }
        if Task.isCancelled { return }
        show(nil)
        activeCitationID = nil
        fields.resetBlank()
        if Task.isCancelled { return }
        await applySelectedArtifact(id)
        if Task.isCancelled { return }
        await reloadListedCitations()
        // The Citation last selected on the Artifact, else the first listed (oldest first).
        if let target = EvidenceGraphCitations.resolvedID(
            remembered: session.graphCitations(for: graphID).citationByArtifact[id],
            listed: listedCitations
        ) {
            if await showingLoadFailure(citationID: target, { try await loadCitation(target) }) == nil {
                refreshDraftMetadata()
            }
        } else {
            refreshDraftMetadata()
        }
        if Task.isCancelled { return }
        await presentAfterIdentityChange()
    }

    /// Drops the open citation. The new one is the whole artifact; it does not
    /// inherit the previous page or region.
    private func openBlankCitation() {
        citationLoadError = nil
        activeCitationID = nil
        loadedCitationRef = ""
        fields.resetBlank()
        refreshDraftMetadata()
    }

    private func selectCitationAndLoad(_ id: String?) async {
        if id == nil || id?.isEmpty == true {
            openBlankCitation()
            if Task.isCancelled { return }
            await presentAfterIdentityChange(keepReadingPage: true)
            return
        }
        guard let id else { return }
        guard await showingLoadFailure(citationID: id, { try await loadCitation(id) }) != nil else { return }
        if Task.isCancelled { return }
        await presentAfterIdentityChange()
    }

    /// Runs the load of Citation `citationID`. A failure sets `citationLoadError`
    /// naming the Citation (unless this task was cancelled) and returns `nil`, so
    /// the caller keeps what it had; a success clears it. The form's own error
    /// (a save or validation error) is never touched.
    private func showingLoadFailure<T>(citationID: String, _ work: () async throws -> T) async -> T? {
        do {
            let result = try await work()
            citationLoadError = nil
            return result
        } catch {
            if !Task.isCancelled {
                let reason = L10n.Errors.message(for: error)
                citationLoadError = citationRef(for: citationID).map {
                    L10n.CitationComposer.citationLoadFailed(ref: $0, reason: reason)
                } ?? L10n.CitationComposer.citationLoadFailedUnnamed(reason: reason)
            }
            return nil
        }
    }

    /// The open Citation: the cached one, else a direct read. Nil when this task was cancelled
    /// before the citation was read.
    private func fetchOpenCitation(_ citationID: String) async throws -> CatalogCitation? {
        if Task.isCancelled { return nil }
        if let cached = await cachedCitation(id: citationID) {
            return cached
        }
        // Not on a file this source still has. One direct read; prepare
        // then drops a citation whose artifact is gone.
        let (fetched, _, _) = try await store.getCitation(
            projectDir: session.projectKey.projectDir,
            graphID: graphID,
            citationID: citationID
        )
        if Task.isCancelled { return nil }
        return fetched
    }

    private func loadCitation(_ citationID: String) async throws {
        guard let loaded = try await fetchOpenCitation(citationID) else { return }
        activeCitationID = loaded.id
        clearDraftMetadata()
        loadedCitationRef = loaded.ref
        selectedArtifactID = loaded.artifactID
        fields.replace(from: loaded)
    }

    /// Citation text lives on the artifact list. The selected Artifact's list is read first.
    private func cachedCitation(id: String) async -> CatalogCitation? {
        await session.cachedCitation(
            graphID: graphID, citationID: id, preferring: selectedArtifactID, among: artifacts.map(\.id), warming: true
        )
    }

    private func applySelectedArtifact(_ id: String) async {
        selectedArtifactID = id
        fields.locator = .artifactOnly()
        await reloadArtifactViewer(preferredPage: nil)
    }

    private func presentAfterIdentityChange(keepReadingPage: Bool = false) async {
        if artifacts.isEmpty {
            selectedArtifactID = nil
            artifactViewer.unload()
        } else {
            let page = fields.locator.page ?? (keepReadingPage ? currentReadingPage : nil)
            await reloadArtifactViewer(preferredPage: page)
            await reloadListedCitations()
        }
        syncMetadataBoard()
        announceIdentityChange()
        writeLocation()
    }

    /// Names the Citation and Artifact the composer has open in the current entry, in place, once
    /// an identity change has resolved (a switch, a load, a delete, a create): the one write of the
    /// change, so Back, Return to graph and the graph's selection read the entry. It does nothing when the task
    /// is cancelled, when the researcher has moved on, or when the entry already names them.
    private func writeLocation() {
        guard !Task.isCancelled else { return }
        navigation?.followComposer(citationID: activeCitationID, artifactID: selectedArtifactID, graphID: graphID)
    }

    /// Opens what a location the composer did not write names (Back, Forward, a Delete impact row): a
    /// Citation loads; an Artifact alone, or neither, is a new Citation on that Artifact or on the one
    /// shown. What is open already does nothing. Called with the current location whenever it changes,
    /// through the identity switch, so a newer call replaces an older one still loading.
    func follow(location: WorkspaceLocation) {
        guard phase != .loading, location.sourceSurface == .citationComposer, location.graphId == graphID else { return }
        if let citationID = location.citationId {
            guard citationID != activeCitationID || phase == .loadFailed else { return }
            startIdentitySwitch { await self.openFollowed(citationID: citationID) }
        } else {
            let artifactID = location.artifactId ?? selectedArtifactID
            guard activeCitationID != nil || artifactID != selectedArtifactID || phase == .loadFailed else { return }
            startIdentitySwitch { await self.openBlankCitation(on: artifactID) }
        }
    }

    /// Loads Citation `citationID`; a failure is the load-failed gate, as at the first open.
    private func openFollowed(citationID: String) async {
        show(nil)
        citationLoadError = nil
        do {
            try await loadCitation(citationID)
        } catch {
            guard !Task.isCancelled else { return }
            showMissingCitation()
            return
        }
        if Task.isCancelled { return }
        loadError = nil
        phase = .compose
        await presentAfterIdentityChange()
    }

    /// A new Citation on `artifactID` (the shown one when nil).
    private func openBlankCitation(on artifactID: String?) async {
        show(nil)
        loadError = nil
        phase = .compose
        openBlankCitation()
        if let artifactID, artifactID != selectedArtifactID, artifacts.contains(where: { $0.id == artifactID }) {
            await applySelectedArtifact(artifactID)
            if Task.isCancelled { return }
            await reloadListedCitations()
        }
        if Task.isCancelled { return }
        await presentAfterIdentityChange(keepReadingPage: true)
    }

    /// Page to leave the viewer on when a new citation has no page of its own.
    private var currentReadingPage: Int? {
        guard artifactViewer.supportsPages else { return nil }
        let page = artifactViewer.page
        return page >= 1 ? page : nil
    }

    private func reloadArtifactViewer(preferredPage: Int?) async {
        guard let artifact = selectedArtifact else {
            artifactViewer.unload()
            return
        }
        await artifactViewer.load(artifact.viewerSource(projectDir: session.projectKey.projectDir))
        if let preferredPage, artifactViewer.supportsPages {
            artifactViewer.setPage(preferredPage)
        }
        locator.peelIllegalLayers(capabilities: locatorCapabilities)
        if !locatorCapabilities.supportsRegionLocator {
            armedRegionTool = nil
        }
    }

    private func reloadListedCitations() async {
        await context.reloadListedCitations()
    }

    private func warmCatalogHandles() async throws {
        let _: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        let _: QueryHandle<[CatalogSourceType]> = session.query(session.sourceTypesKey)
        let _: QueryHandle<[String: Int]> = session.query(citationCountsKey)
        let _: QueryHandle<[CatalogEvidenceGraph]> = session.query(evidenceGraphsKey)
        let _: QueryHandle<[CatalogMetadataField]> = session.query(metadataFieldsKey)
        let workspaceReady: CatalogSourceWorkspace? = await session.readyValue(workspaceKey)
        _ = await session.readyValue(session.sourceTypesKey) as [CatalogSourceType]?
        _ = await session.readyValue(citationCountsKey) as [String: Int]?
        _ = await session.readyValue(metadataFieldsKey) as [CatalogMetadataField]?
        let graphsReady: [CatalogEvidenceGraph]? = await session.readyValue(evidenceGraphsKey)
        guard workspaceReady != nil, graphsReady != nil else {
            throw CatalogWarmError.handleMissing
        }
    }

    private func announceIdentityChange() {
        if let active = activeCitationID, let listed = listedCitation(active) {
            identityAnnouncement = L10n.CitationComposer.identityChangedCitation(
                ref: listed.citation.ref,
                count: listed.observationCount
            )
        } else if let artifact = selectedArtifact {
            identityAnnouncement = L10n.CitationComposer.identityChangedArtifact(title: artifact.label)
        } else {
            identityAnnouncement = L10n.string(L10n.CitationComposer.identityChangedNew)
        }
    }
}

extension CitationComposerModel {
    /// The composer's entry on the window's list of unsaved work: its fields while they differ from
    /// the saved Citation; a save or an Auto Transcribe in flight holds a leave until it ends. The
    /// Metadata panel's board asks apart (`metadataUnsavedEntry`).
    var unsavedEntry: PVUnsavedAsked {
        PVUnsavedAsked(
            state: { [weak self] in
                guard let self else { return nil }
                return .of(saving: isWorkInFlight, dirty: fields.isDirty)
            },
            label: { L10n.string(L10n.CitationComposer.unsavedChanges) },
            discard: { [weak self] in self?.fields.revert() },
            show: { [weak self] in self?.openPanel(.citation) },
            saveFailed: { [weak self] in self?.fields.saveFailed ?? false }
        )
    }
}
