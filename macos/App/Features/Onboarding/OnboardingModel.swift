import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class OnboardingModel {
    enum Phase: Equatable {
        case loading
        case chooseFile
        case identify
        /// Open workspace — both values are required; use `enterHome` to set.
        case home(projectDir: String, userID: String)

        var isHome: Bool {
            if case .home = self { return true }
            return false
        }
    }

    enum Mode: String {
        case create
        case open
    }

    /// A project folder that could not be opened: its name and why, in the researcher's words.
    struct OpenFailure: Equatable {
        let folderName: String
        let reason: String
    }

    /// What the open picker knows of its selected folder: nothing yet, the project's info, or
    /// why it could not be read. One field, so a card and a failure are never both set.
    enum ProjectRead: Equatable {
        case unread
        case read(ProjectInfo)
        case failed(OpenFailure)
    }

    /// The question Sign out asks before it forgets who this Mac is: a snapshot of the name it
    /// puts in the title, so the confirm shows what was asked even as the session changes.
    struct SignOutAsk: Identifiable, Equatable {
        let id = UUID()
        let displayName: String
    }

    /// Empty string means “add a new contributor.”
    static let newContributorID = ""

    var displayName = ""
    var familyName = ""
    var isBusy = false
    /// Closes the open workspace's cache and its engine session (`WorkspaceSession.close()`). The
    /// workspace sets it when it appears; Close project and Sign out take it and await it, so the
    /// read after Close project opens the session that stays held. Nil with no workspace.
    @ObservationIgnored var closeWorkspace: (@MainActor () async -> Void)?
    var error: Error?
    var phase: Phase = .loading
    /// The Sign out question while it is up; `confirmSignOut()` answers yes, clearing it answers no.
    var signOutAsk: SignOutAsk?
    /// Install identity for this Mac once known (locks the researcher name field).
    var session: InstallIdentity?
    /// The picker's read of the selected (or, on relaunch, the active) project folder.
    var projectRead: ProjectRead = .unread
    /// Catalog project metadata for the active or selected project; nil unless it was read.
    var project: ProjectInfo? {
        get {
            if case .read(let info) = projectRead { return info }
            return nil
        }
        set { projectRead = newValue.map { .read($0) } ?? .unread }
    }
    /// Why the selected project could not be opened, while that is what the read found.
    var openFailure: OpenFailure? {
        if case .failed(let failure) = projectRead { return failure }
        return nil
    }
    /// Rises on every failed read, so the callout speaks again for each one.
    var openFailureRevision = 0
    /// Rises when Try again opens the project, and when Close project has read its folder, so the
    /// view can move the keyboard to Continue: off the button that just went away, or onto the
    /// page that just replaced the workspace.
    var openRecoveryRevision = 0
    var isRetryingOpen = false
    /// Directory of the truly *active* (opened) project — `nil` until
    /// `.home`. Distinct from `project`/`selectedProject`, which also
    /// track the open-picker's in-progress preview before a project is
    /// actually adopted. Content mounted in the workspace (starting with
    /// `WorkspaceModel`'s entity counts) needs this to make its own
    /// `GenealogyStore` calls scoped to the right project.
    var activeProjectDir: String?
    var mode: Mode = .create
    var availableProjects: [URL] = []
    var selectedProject: URL?
    var catalogUsers: [InstallIdentity] = []
    var selectedContributorID: String = newContributorID

    /// Not `private`: workspace-mounted content (`WorkspaceView`) needs
    /// its own `GenealogyStore` calls once past onboarding — `activeProjectDir`
    /// pairs with this to scope them to the right project.
    let store: any GenealogyStore
    private let folders: OnboardingFolders?
    @ObservationIgnored private let readCall = LatestCall()

    init(store: any GenealogyStore, folders: OnboardingFolders? = nil) {
        self.store = store
        self.folders = folders
    }

    var researcherLocked: Bool { session != nil }

    var folderNamePreview: String {
        let trimmedLabel = trimmed(familyName)
        guard !trimmedLabel.isEmpty else {
            return ""
        }
        return ProjectSlug.folderName(from: trimmedLabel)
    }

    var canContinue: Bool {
        guard !isBusy else {
            return false
        }
        switch phase {
        case .chooseFile:
            return mode == .create || (selectedProject != nil && project != nil)
        case .identify:
            if mode == .create {
                let nameOK = researcherLocked || !trimmed(displayName).isEmpty
                return nameOK && !trimmed(familyName).isEmpty
            }
            if selectedContributorID == Self.newContributorID {
                return researcherLocked || !trimmed(displayName).isEmpty
            }
            return catalogUsers.contains { $0.userID == selectedContributorID }
        default:
            return false
        }
    }

    func load() async {
        error = nil
        session = nil
        resetProjectChoice()
        do {
            let identityDir = try identityDir()
            if let id = try await store.installIdentity(identityDir: identityDir.path) {
                session = id
                displayName = id.displayName
                if let active = try await store.activeProject(identityDir: identityDir.path) {
                    if InstallPaths.isProjectDirectory(active) {
                        let url = URL(fileURLWithPath: active)
                        preselect(url)
                        if await loadProjectInfo(path: active) {
                            enterHome(projectDir: active, userID: id.userID)
                            return
                        }
                        // The project did not open: forget it as the last project and show why.
                        await refreshDocumentsProjects()
                        preselect(url)
                        try await store.removeActiveProject(identityDir: identityDir.path)
                        phase = .chooseFile
                        return
                    }
                    try await store.removeActiveProject(identityDir: identityDir.path)
                    present(L10n.Onboarding.missingProject)
                }
                phase = .chooseFile
                return
            }
            phase = .chooseFile
        } catch {
            present(error)
            phase = .chooseFile
        }
    }

    func submit() async {
        guard canContinue else {
            return
        }
        switch phase {
        case .chooseFile:
            await goToIdentify()
        case .identify:
            if mode == .create {
                await createProject()
            } else if let selectedProject {
                await open(selectedProject)
            }
        default:
            break
        }
    }

    func goBack() {
        error = nil
        catalogUsers = []
        phase = .chooseFile
    }

    func selectMode(_ mode: Mode) async {
        self.mode = mode
        if mode == .open {
            await refreshDocumentsProjects()
            if let selectedProject {
                preselect(selectedProject)
            }
            await refreshSelectedProjectInfo()
        } else {
            clearRead()
        }
    }

    /// The picker's one entry for a selection: a folder is chosen and read, none clears the read.
    func select(_ url: URL?) async {
        if let url {
            await choose(url)
        } else {
            selectedProject = nil
            await refreshSelectedProjectInfo()
        }
    }

    func choose(_ url: URL) async {
        preselect(url)
        await refreshSelectedProjectInfo()
    }

    private func preselect(_ url: URL) {
        selectedProject = url
        if !availableProjects.contains(where: { $0.path == url.path }) {
            availableProjects.append(url)
        }
        mode = .open
    }

    /// Presents the AppKit folder picker and adopts the chosen project directory.
    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.treatsFilePackagesAsDirectories = true
        panel.prompt = L10n.string(L10n.Onboarding.openPanelPrompt)
        panel.message = L10n.string(L10n.Onboarding.openPanelMessage)
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        Task { await choose(url) }
    }

    /// Loads catalog project metadata for the current picker selection (open flow).
    func refreshSelectedProjectInfo() async {
        guard let selectedProject else {
            clearRead()
            return
        }
        await loadProjectInfo(path: selectedProject.path)
    }

    /// Reads the selected folder again after a failure; the callout stays up, reading.
    func retryOpen() async {
        guard !isRetryingOpen, let selectedProject else { return }
        isRetryingOpen = true
        defer { isRetryingOpen = false }
        if await loadProjectInfo(path: selectedProject.path, keepingFailure: true) {
            openRecoveryRevision += 1
        }
    }

    /// Drops the in-flight read and the result of the last one.
    private func clearRead() {
        readCall.cancel()
        projectRead = .unread
    }

    /// Forgets the picked project and everything read from it. Callers keep their own other resets.
    private func resetProjectChoice() {
        clearRead()
        activeProjectDir = nil
        selectedProject = nil
        catalogUsers = []
    }

    /// Asks whether to sign out, once, in any phase past loading with an identity. It does
    /// nothing while busy, while the question is already up, or with nobody signed in.
    func askSignOut() {
        guard canAskSignOut, signOutAsk == nil, let session else { return }
        signOutAsk = SignOutAsk(displayName: session.displayName)
    }

    /// Whether Sign out can be asked now: somebody is signed in, nothing is running, and the first
    /// read is done. The menu reads the same rule, and stays on while the confirm is up.
    var canAskSignOut: Bool {
        session != nil && !isBusy && phase != .loading
    }

    /// Whether Close project can run now: the workspace is open and nothing is running. The menu
    /// reads the same rule.
    var canCloseProject: Bool {
        phase.isHome && !isBusy && activeProjectDir != nil
    }

    /// The yes to `askSignOut()`: the only public way to sign out. Does nothing with no
    /// question up.
    func confirmSignOut() async {
        guard signOutAsk != nil else { return }
        signOutAsk = nil
        await signOut()
    }

    /// Leaves the open project for choose-file: forgets it as the last project (the engine
    /// closes its session) and keeps who is signed in, then lands as a click on "I have a file"
    /// with the closed folder selected and read. The attached workspace is closed through
    /// `closeWorkspace` after the RPC succeeds and before the folder is read. Reading the folder
    /// opens the engine's session again, as that click does. Only from the open workspace.
    func closeProject() async {
        guard canCloseProject, let dir = activeProjectDir else { return }
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            try await store.removeActiveProject(identityDir: identityDir().path)
        } catch {
            present(error)
            return
        }
        await takeCloseWorkspace()
        resetProjectChoice()
        selectedProject = URL(fileURLWithPath: dir)
        phase = .chooseFile
        await selectMode(.open)
        openRecoveryRevision += 1
    }

    /// Runs the attached workspace's close, once, and detaches it.
    private func takeCloseWorkspace() async {
        let close = closeWorkspace
        closeWorkspace = nil
        await close?()
    }

    private func signOut() async {
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            let identityDir = try identityDir()
            try await store.signOut(identityDir: identityDir.path)
            await takeCloseWorkspace()
            displayName = ""
            familyName = ""
            session = nil
            resetProjectChoice()
            selectedContributorID = Self.newContributorID
            availableProjects = []
            mode = .create
            phase = .chooseFile
        } catch {
            present(error)
        }
    }

    private func refreshDocumentsProjects() async {
        do {
            let loc = try resolvedFolders()
            availableProjects = try InstallPaths.provenenciaProjects(in: loc.documentsDirectory)
        } catch {
            present(error)
        }
    }

    private func goToIdentify() async {
        if mode == .create {
            selectedContributorID = Self.newContributorID
            phase = .identify
            return
        }
        guard let selectedProject else {
            return
        }
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            catalogUsers = try await store.listProjectUsers(projectDir: selectedProject.path)
            if let userID = session?.userID, catalogUsers.contains(where: { $0.userID == userID }) {
                selectedContributorID = userID
            } else if let oldest = catalogUsers.min(by: {
                $0.userID.lowercased() < $1.userID.lowercased()
            }) {
                // users.id is a UUIDv7, so the smallest canonical string is the earliest.
                // The list stays alphabetical for display.
                selectedContributorID = oldest.userID
            } else {
                selectedContributorID = Self.newContributorID
            }
            phase = .identify
        } catch {
            present(error)
        }
    }

    private func createProject() async {
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            let loc = try resolvedFolders()
            let result = try await store.completeOnboarding(
                identityDir: loc.identityDirectory.path,
                parentDir: loc.documentsDirectory.path,
                displayName: trimmed(displayName),
                familyName: trimmed(familyName)
            )
            applyOpened(result)
        } catch {
            present(error)
        }
    }

    private func open(_ url: URL) async {
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            let loc = try resolvedFolders()
            let adopt = selectedContributorID == Self.newContributorID ? "" : selectedContributorID
            let result = try await store.openProject(
                identityDir: loc.identityDirectory.path,
                projectDir: url.path,
                displayName: trimmed(displayName),
                adoptUserID: adopt
            )
            applyOpened(result)
        } catch {
            present(error)
        }
    }

    private func applyOpened(_ result: OnboardingResult) {
        session = InstallIdentity(userID: result.userID, displayName: result.displayName, ref: result.ref)
        project = normalizedProject(result.project, path: result.projectDir)
        displayName = result.displayName
        enterHome(projectDir: result.projectDir, userID: result.userID)
    }

    /// Sole path into `.home`. Rejects empty project/user ids, surfaces an
    /// error toast, and returns to choose-file instead of mounting the
    /// workspace with fake `""` sentinels.
    private func enterHome(projectDir: String, userID: String) {
        let projectDir = projectDir.trimmingCharacters(in: .whitespacesAndNewlines)
        let userID = userID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !projectDir.isEmpty, !userID.isEmpty else {
            activeProjectDir = nil
            present(L10n.Onboarding.workspaceMissingContext)
            phase = .chooseFile
            return
        }
        activeProjectDir = projectDir
        phase = .home(projectDir: projectDir, userID: userID)
    }

    /// Reads `path` as the newest picker read; true when this read ended with the project's info
    /// (a read superseded before it applied returns false).
    /// A failed read is the `.failed` state, not a toast. `keepingFailure` leaves the old
    /// failure on screen while a retry reads.
    @discardableResult
    private func loadProjectInfo(path: String, keepingFailure: Bool = false) async -> Bool {
        if !keepingFailure {
            projectRead = .unread
        }
        let store = store
        var succeeded = false
        await readCall.run({ try await store.projectInfo(projectDir: path) }, apply: { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let info):
                projectRead = .read(normalizedProject(info, path: path))
                succeeded = true
            case .failure(let error):
                projectRead = .failed(OpenFailure(
                    folderName: URL(fileURLWithPath: path).lastPathComponent,
                    reason: L10n.Errors.message(for: error)
                ))
                openFailureRevision += 1
            }
        })
        return succeeded
    }

    private func normalizedProject(_ info: ProjectInfo, path: String) -> ProjectInfo {
        var info = info
        if info.folderName.isEmpty {
            info.folderName = URL(fileURLWithPath: path).lastPathComponent
        }
        return info
    }

    private func identityDir() throws -> URL {
        if let folders {
            return folders.identityDirectory
        }
        return try OnboardingFolders.liveIdentity()
    }

    private func resolvedFolders() throws -> OnboardingFolders {
        if let folders {
            return folders
        }
        return try OnboardingFolders.live()
    }

    private func trimmed(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func present(_ error: Error) {
        self.error = error
    }

    private func present(_ resource: LocalizedStringResource) {
        self.error = LocalizedMessageError(resource)
    }
}

/// Client-only localized message (e.g. missing active project) for toast display.
private struct LocalizedMessageError: LocalizedError {
    let resource: LocalizedStringResource

    init(_ resource: LocalizedStringResource) {
        self.resource = resource
    }

    var errorDescription: String? {
        L10n.string(resource)
    }
}
