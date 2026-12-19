import SwiftUI

/// The post-onboarding application shell: one leading sidebar plus one
/// content host (W-1). Replaces `OnboardingHomeView` as the permanent
/// chrome once a project is open (`OnboardingModel.phase == .home`).
/// Workspace chrome: `docs/deployment-plan/archive/spike-2/README.md`.
///
/// `projectDir` and `userID` are non-optional: `OnboardingView` only
/// mounts this from `.home(projectDir:userID:)`, which is set solely via
/// `OnboardingModel.enterHome`.
///
/// Catalog access is a held Go session (`catalogsession`): destination
/// content mounts immediately and may overlap `refreshAll` / feature loads.
/// Leaving closes the session (`WorkspaceSession.close()`); Close project and Sign out await it
/// before they read or reset.
struct WorkspaceView: View {
    var model: OnboardingModel
    let projectDir: String
    let userID: String
    private let leaveCheck: WorkspaceLeaveCheck
    @State private var workspace: WorkspaceModel
    @State private var navigation: WorkspaceNavigation
    @State private var session: WorkspaceSession
    @State private var catalogCounts: CatalogCounts
    @State private var historyIssueToastID: PVToastEntry.ID?
    @Environment(NavigationCoordinator.self) private var navigationCoordinator

    init(model: OnboardingModel, projectDir: String, userID: String, leaveCheck: WorkspaceLeaveCheck) {
        self.model = model
        self.projectDir = projectDir
        self.userID = userID
        self.leaveCheck = leaveCheck
        _workspace = State(initialValue: WorkspaceModel())
        let session = WorkspaceSession(
            projectKey: ProjectKey(projectDir: projectDir),
            store: model.store
        )
        let navigation = WorkspaceNavigation(leaveCheck: leaveCheck)
        // Attach before the commit hook is wired and before the first body
        // evaluation, so the Sources list reads `navigation.projectUuid` and
        // the restored location on its first build, and this attach loads
        // nothing into the session.
        if let uuid = model.project?.uuid, !uuid.isEmpty {
            navigation.attachProject(uuid: uuid)
        }
        navigation.connect(to: session)
        let counts = CatalogCounts(projectDir: projectDir, store: model.store, toasts: session.toasts)
        session.onNavCountsMoved = { await counts.refreshAll() }
        _session = State(initialValue: session)
        _navigation = State(initialValue: navigation)
        _catalogCounts = State(initialValue: counts)
    }

    var body: some View {
        HStack(spacing: 0) {
            WorkspaceSidebar(session: model.session, workspace: workspace, catalogCounts: catalogCounts)
            WorkspaceContent(
                projectDir: projectDir,
                userID: userID,
                sessionDisplayName: model.session?.displayName ?? "",
                store: model.store
            )
        }
        // Leading, not the default center: if a destination ever does insist
        // on more width than the window has, the overflow has to spill off
        // the trailing edge. Centering it slides the fixed-width sidebar
        // under the traffic lights.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(navigation)
        .environment(session)
        .workspaceRegionNavigator()
        .task {
            await session.loadOpeningReads()
        }
        .onAppear {
            session.apply(location: navigation.currentLocation)
            presentHistoryIssueIfNeeded()
            bindNavigationCommands()
            let attached = session
            model.closeWorkspace = { [weak attached] in await attached?.close() }
        }
        .onChange(of: navigation.canGoBack) { _, _ in bindNavigationCommands() }
        .onChange(of: navigation.canGoForward) { _, _ in bindNavigationCommands() }
        .onChange(of: navigation.currentLocation) { _, _ in bindNavigationCommands() }
        .onChange(of: navigation.lastHistoryIssue) { _, _ in presentHistoryIssueIfNeeded() }
        .onChange(of: model.project?.uuid) { _, uuid in
            if let uuid, !uuid.isEmpty {
                navigation.attachProject(uuid: uuid)
                presentHistoryIssueIfNeeded()
                bindNavigationCommands()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            navigation.flush()
        }
        .onDisappear {
            leaveCheck.reset()
            navigation.flush()
            navigationCoordinator.canGoBack = false
            navigationCoordinator.canGoForward = false
            navigationCoordinator.goBack = {}
            navigationCoordinator.goForward = {}
            let session = session
            Task { await session.close() }
        }
        .accessibilityIdentifier("workspace")
    }

    private func bindNavigationCommands() {
        navigationCoordinator.canGoBack = navigation.canGoBack
        navigationCoordinator.canGoForward = navigation.canGoForward
        navigationCoordinator.goBack = { navigation.goBack() }
        navigationCoordinator.goForward = { navigation.goForward() }
    }

    private func presentHistoryIssueIfNeeded() {
        guard let issue = navigation.lastHistoryIssue else { return }
        switch issue {
        case .loadFailed:
            historyIssueToastID = session.toasts.add(
                tone: .danger,
                title: L10n.string(L10n.Workspace.navigationHistoryLoadFailedTitle),
                message: L10n.string(L10n.Workspace.navigationHistoryLoadFailedBody),
                replacing: historyIssueToastID
            )
        case .persistFailed:
            historyIssueToastID = session.toasts.add(
                tone: .danger,
                title: L10n.string(L10n.Workspace.navigationHistoryPersistFailedTitle),
                message: L10n.string(L10n.Workspace.navigationHistoryPersistFailedBody),
                replacing: historyIssueToastID
            )
        }
        navigation.acknowledgeHistoryIssue()
    }
}

#if DEBUG
#Preview("Expanded, Sources") {
    let model = WorkspaceView.previewModel()
    let projectDir = model.activeProjectDir ?? ""
    let coordinators = WindowCoordinators()
    WorkspaceView(
        model: model,
        projectDir: projectDir,
        userID: PreviewFixture.identity.userID,
        leaveCheck: coordinators.leaveCheck
    )
    .environment(coordinators)
    .frame(width: PVSpacing.widthWorkspaceDefault, height: PVSpacing.heightWorkspaceDefault)
}

/// A shared list that fails to load as the project opens, for the canvas: the toast at open and
/// each page's Empty state (S20-39). Open the preview Source's Evidence graph, Promote, Properties,
/// Source types and Metadata fields from the workspace.
#Preview("Properties list fails") {
    WorkspaceView.failingListsPreview { store, _ in
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: PersonSourcesPreviewData.previewFailure)
    }
}

#Preview("Connect rules fail") {
    WorkspaceView.failingListsPreview { store, _ in
        store.listConnectRulesError = PersonSourcesPreviewData.previewFailure
    }
}

#Preview("Source types and metadata fields fail") {
    WorkspaceView.failingListsPreview { store, _ in
        store.script.fail(CoreMethod.listSourceTypes, with: PersonSourcesPreviewData.previewFailure)
        store.script.fail(CoreMethod.listMetadataFields, with: PersonSourcesPreviewData.previewFailure)
    }
}

extension WorkspaceView {
    /// The workspace over a store that fails the lists `failing` scripts, with one Source whose
    /// Evidence graph holds one Person card, so the graph and Promote open in the canvas.
    @ViewBuilder
    static func failingListsPreview(_ failing: (FakeStore, String) -> Void) -> some View {
        let model = previewModel { store, projectDir in
            store.subjectTypesByProject[projectDir] = [CatalogSubjectType(
                id: "type-person", key: "person", origin: CatalogOrigin.provenencia, label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            )]
            store.evidenceGraphsByProject[projectDir] = [CatalogEvidenceGraph(
                id: "graph-1", ref: "GPH-FAKE1", sourceID: "1", name: "Default", description: "", artifactIDs: ["artifact-1"]
            )]
            store.subjectsByGraph["graph-1"] = [CatalogSubject(
                id: "subject-1", ref: "CPR-FAKE1", sourceID: "1", subjectTypeID: "type-person",
                label: "Anna Weber", description: ""
            )]
            store.subjectPositionsBySubject["subject-1"] = CatalogSubjectPosition(subjectID: "subject-1", gridX: 0, gridY: 0)
            failing(store, projectDir)
        }
        let coordinators = WindowCoordinators()
        WorkspaceView(
            model: model,
            projectDir: model.activeProjectDir ?? "",
            userID: PreviewFixture.identity.userID,
            leaveCheck: coordinators.leaveCheck
        )
        .environment(coordinators)
        .frame(width: PVSpacing.widthWorkspaceDefault, height: PVSpacing.heightWorkspaceDefault)
    }

    static func previewModel(seeding seed: (FakeStore, String) -> Void = { _, _ in }) -> OnboardingModel {
        let store = FakeStore(identity: PreviewFixture.identity)
        let projectDir = store.lastResult.projectDir
        store.sourcesByProject[projectDir] = (1 ... 12).map {
            CatalogSource(id: "\($0)", ref: "SRC-FAKE\($0)", sourceTypeID: "", title: "Source \($0)", description: "")
        }
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "1", key: "photograph", origin: CatalogOrigin.provenencia, label: "Photograph", description: ""),
            CatalogSourceType(id: "2", key: "book", origin: CatalogOrigin.provenencia, label: "Book", description: ""),
        ]
        store.fieldsByProject[projectDir] = [
            CatalogMetadataField(id: "1", key: "date_taken", origin: CatalogOrigin.provenencia, label: "Date taken", dataType: "date", description: ""),
        ]
        let model = OnboardingModel(store: store, folders: .previewEmpty())
        seed(store, projectDir)
        model.session = PreviewFixture.identity
        model.project = PreviewFixture.project
        model.activeProjectDir = projectDir
        model.phase = .home(projectDir: projectDir, userID: PreviewFixture.identity.userID)
        return model
    }
}
#endif
