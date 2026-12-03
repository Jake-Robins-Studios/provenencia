import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct OnboardingModelTests {
    private let jane = InstallIdentity(
        userID: "00000000-0000-7000-8000-000000000001",
        displayName: "Jane Smith",
        ref: "USR-A1B2C"
    )
    private let jake = InstallIdentity(
        userID: "00000000-0000-7000-8000-000000000002",
        displayName: "Jake Robins",
        ref: "USR-D3E4F"
    )

    @Test func loadWithNoIdentityShowsChooseFileUnlocked() async throws {
        let (model, _, _) = try harness()
        await model.load()
        #expect(model.phase == .chooseFile)
        #expect(!model.researcherLocked)
        #expect(model.session == nil)
        #expect(model.error == nil)
    }

    @Test func loadWithIdentityAndNoActiveShowsChooseFileLocked() async throws {
        let (model, _, _) = try harness(identity: jane)
        await model.load()
        #expect(model.phase == .chooseFile)
        #expect(model.researcherLocked)
        #expect(model.session == jane)
        #expect(model.error == nil)
    }

    @Test func loadWithIdentityAndExistingActiveDirShowsHome() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Robins Family.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try touchCatalog(project)
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        store.projectInfos[project.path] = ProjectInfo(
            label: "Robins Family",
            folderName: "Robins Family.provenencia",
            createdAt: "2026-01-02T03:04:05Z",
            updatedAt: "2026-01-03T03:04:05Z",
            updatedByUserID: jane.userID,
            updatedByDisplayName: jane.displayName,
            updatedByRef: jane.ref
        )
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase == .home(projectDir: project.path, userID: jane.userID))
        #expect(model.project?.folderName == "Robins Family.provenencia")
        #expect(model.project?.label == "Robins Family")
        #expect(model.session?.ref == jane.ref)
        #expect(model.project?.updatedByRef == jane.ref)
        #expect(model.researcherLocked)
    }

    @Test func folderNamePreviewIsKebabSlug() async throws {
        let (model, _, _) = try harness()
        model.familyName = "Robins Family"
        #expect(model.folderNamePreview == "robins-family.provenencia")
    }

    @Test func createProjectStoresLabelAndSlugFolder() async throws {
        let (model, store, _) = try harness()
        await model.load()
        model.mode = .create
        model.phase = .identify
        model.displayName = "Jake"
        model.familyName = "Robins Family"
        await model.submit()
        #expect(model.phase.isHome)
        #expect(model.project?.label == "Robins Family")
        #expect(model.project?.folderName == "robins-family.provenencia")
        #expect(store.activeProjectDir?.hasSuffix("robins-family.provenencia") == true)
        #expect(model.session?.ref.isEmpty == false)
    }

    @Test func loadWithIdentityAndDirMissingCatalogClearsPointerAndShowsError() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Robins Family.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase == .chooseFile)
        #expect(store.activeProjectDir == nil)
        #expect(model.error?.localizedDescription == L10n.string(L10n.Onboarding.missingProject))
        #expect(model.researcherLocked)
    }

    @Test func loadWithMissingActivePathClearsPointerAndShowsError() async throws {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("missing-\(UUID().uuidString).provenencia", isDirectory: true)
        let (model, store, _) = try harness(identity: jane, active: missing.path)
        await model.load()
        #expect(model.phase == .chooseFile)
        #expect(store.activeProjectDir == nil)
        #expect(model.error?.localizedDescription == L10n.string(L10n.Onboarding.missingProject))
        #expect(model.researcherLocked)
    }

    @Test func loadWhenStoreThrowsShowsErrorAndChooseFile() async {
        let folders = (try? makeFolders()) ?? OnboardingFolders.previewEmpty()
        let store = FakeStore()
        store.script.fail(
            CoreMethod.getInstallIdentity,
            with: CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: [])
        )
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase == .chooseFile)
        #expect(model.error?.localizedDescription == L10n.string(L10n.Errors.unknown))
    }

    @Test func canContinueCreateOpenAndIdentify() async throws {
        let (model, _, _) = try harness()
        await model.load()

        model.mode = .create
        #expect(model.canContinue)

        model.mode = .open
        #expect(!model.canContinue)
        model.selectedProject = URL(fileURLWithPath: "/tmp/x.provenencia")
        #expect(!model.canContinue)
        model.project = ProjectInfo(
            label: "X",
            folderName: "x.provenencia",
            createdAt: "2026-01-02T03:04:05Z",
            updatedAt: "2026-01-03T03:04:05Z",
            updatedByUserID: jane.userID,
            updatedByDisplayName: jane.displayName,
            updatedByRef: jane.ref
        )
        #expect(model.canContinue)

        model.phase = .identify
        model.mode = .create
        model.displayName = ""
        model.familyName = ""
        #expect(!model.canContinue)
        model.displayName = "Jane"
        model.familyName = "Smith"
        #expect(model.canContinue)

        model.session = jane
        model.displayName = ""
        model.familyName = "Smith"
        #expect(model.canContinue)

        model.mode = .open
        model.session = nil
        model.selectedContributorID = OnboardingModel.newContributorID
        model.displayName = ""
        #expect(!model.canContinue)
        model.displayName = "New person"
        #expect(model.canContinue)

        model.catalogUsers = [jane]
        model.selectedContributorID = jane.userID
        model.displayName = ""
        #expect(model.canContinue)
    }

    @Test func chooseAppendsURLAndSetsOpen() async throws {
        let (model, _, _) = try harness()
        let url = URL(fileURLWithPath: "/tmp/Picked.provenencia")
        await model.choose(url)
        #expect(model.mode == .open)
        #expect(model.selectedProject == url)
        #expect(model.availableProjects.map(\.path) == [url.path])
        await model.choose(url)
        #expect(model.availableProjects.count == 1)
    }

    @Test func goBackReturnsToChooseFile() async throws {
        let (model, _, _) = try harness()
        model.phase = .identify
        model.error = CoreInvokeError.failed(status: 1)
        model.catalogUsers = [jane]
        model.goBack()
        #expect(model.phase == .chooseFile)
        #expect(model.error == nil)
        #expect(model.catalogUsers.isEmpty)
    }

    @Test func submitCreateLandsHomeAndUpdatesStore() async throws {
        let (model, store, folders) = try harness()
        await model.load()
        model.mode = .create
        model.displayName = "Jane Smith"
        model.familyName = "Robins"
        await model.submit()
        #expect(model.phase == .identify)
        await model.submit()
        #expect(model.phase.isHome)
        #expect(model.project?.folderName == "robins.provenencia")
        #expect(model.project?.label == "Robins")
        #expect(store.identity?.displayName == "Jane Smith")
        #expect(model.session?.ref.isEmpty == false)
        #expect(store.activeProjectDir == folders.documentsDirectory.appendingPathComponent("robins.provenencia").path)
    }

    @Test func submitOpenWithAdoptCallsStoreAndLandsHome() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Shared.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let store = FakeStore(identity: nil, catalogUsers: [jane, jake])
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.choose(project)
        await model.submit()
        #expect(model.phase == .identify)
        #expect(model.selectedContributorID == jane.userID)
        model.selectedContributorID = jane.userID
        await model.submit()
        #expect(model.phase.isHome)
        #expect(store.identity == jane)
        #expect(store.activeProjectDir == project.path)
        #expect(model.session?.displayName == jane.displayName)
    }

    @Test func goToIdentifyPreselectsMatchingIdentityUser() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Shared.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let store = FakeStore(identity: jane, catalogUsers: [jane, jake])
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.choose(project)
        await model.submit()
        #expect(model.phase == .identify)
        #expect(model.selectedContributorID == jane.userID)
    }

    @Test func goToIdentifySelectsOldestUserWhenIdentityNotInCatalog() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Shared.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let store = FakeStore(identity: jane, catalogUsers: [jake])
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.choose(project)
        await model.submit()
        #expect(model.selectedContributorID == jake.userID)
    }

    @Test func goToIdentifySelectsSmallestIDWhenNameOrderDiffers() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Shared.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let ann = InstallIdentity(
            userID: "00000000-0000-7000-8000-000000000002",
            displayName: "Ann",
            ref: "USR-ANN01"
        )
        let zoe = InstallIdentity(
            userID: "00000000-0000-7000-8000-000000000001",
            displayName: "Zoe",
            ref: "USR-ZOE01"
        )
        let outsider = InstallIdentity(
            userID: "00000000-0000-7000-8000-000000000099",
            displayName: "Pat",
            ref: "USR-PAT01"
        )
        let store = FakeStore(identity: outsider, catalogUsers: [ann, zoe])
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.choose(project)
        await model.submit()
        #expect(model.catalogUsers.map(\.displayName) == ["Ann", "Zoe"])
        #expect(model.selectedContributorID == zoe.userID)
    }

    @Test func goToIdentifyStaysOnNewUserWhenCatalogHasNoUsers() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Shared.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let store = FakeStore(identity: jane, catalogUsers: [])
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.choose(project)
        await model.submit()
        #expect(model.selectedContributorID == OnboardingModel.newContributorID)
    }

    @Test func signOutClearsIdentityActiveAndReturnsUnlockedChooseFile() async throws {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Robins Family.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try touchCatalog(project)
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase.isHome)
        model.askSignOut()
        await model.confirmSignOut()
        #expect(model.phase == .chooseFile)
        #expect(!model.researcherLocked)
        #expect(model.session == nil)
        #expect(store.identity == nil)
        #expect(store.activeProjectDir == nil)
    }

    /// T-2 (D-4, D-8, AC-1.1).
    @Test func closeProjectKeepsTheIdentityAndSelectsTheProject() async throws {
        let (model, store, project) = try await homeOnRobins()
        store.heldCatalogProjectDir = project.path
        await model.closeProject()
        #expect(model.phase == .chooseFile)
        #expect(model.researcherLocked)
        #expect(store.identity != nil)
        #expect(store.activeProjectDir == nil)
        #expect(store.heldCatalogProjectDir == nil)
        #expect(store.script.calls(CoreMethod.removeActiveProject).count == 1)
        #expect(model.mode == .open)
        #expect(model.selectedProject?.path == project.path)
        #expect(model.project?.folderName == "Robins Family.provenencia")
        #expect(model.canContinue)
    }

    /// T-3 (AC-1.4).
    @Test func closeProjectThatFailsStaysInTheProject() async throws {
        let (model, store, project) = try await homeOnRobins()
        store.script.fail(CoreMethod.removeActiveProject, with: Self.newerVersion)
        await model.closeProject()
        #expect(model.phase.isHome)
        #expect(model.error != nil)
        #expect(model.activeProjectDir == project.path)
        #expect(store.activeProjectDir == project.path)
    }

    /// T-4 (D-6, AC-2.2, AC-2.5, AC-2.6).
    @Test func askSignOutNamesTheResearcherOnce() async throws {
        let (model, _, _) = try await homeOnRobins()
        model.askSignOut()
        let ask = try #require(model.signOutAsk)
        #expect(ask.displayName == "Jane Smith")
        model.askSignOut()
        #expect(model.signOutAsk?.id == ask.id)
        await model.confirmSignOut()
        #expect(model.signOutAsk == nil)
        #expect(model.session == nil)
        model.askSignOut()
        #expect(model.signOutAsk == nil)
    }

    /// T-5 (D-6, AC-1.5).
    @Test func closeProjectOnlyFromHome() async throws {
        let folders = try makeFolders()
        let store = FakeStore(identity: jane)
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase == .chooseFile)
        await model.closeProject()
        #expect(store.script.calls(CoreMethod.removeActiveProject).isEmpty)
        #expect(model.phase == .chooseFile)
    }

    /// Home on *Robins Family.provenencia* as Jane, read as `load()` reads it.
    private func homeOnRobins() async throws -> (OnboardingModel, FakeStore, URL) {
        let folders = try makeFolders()
        let project = folders.documentsDirectory.appendingPathComponent("Robins Family.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try touchCatalog(project)
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        store.projectInfos[project.path] = ProjectInfo(
            label: "Robins Family",
            folderName: "Robins Family.provenencia",
            createdAt: "2026-01-02T03:04:05Z",
            updatedAt: "2026-01-03T03:04:05Z",
            updatedByUserID: jane.userID,
            updatedByDisplayName: jane.displayName,
            updatedByRef: jane.ref
        )
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        #expect(model.phase.isHome)
        return (model, store, project)
    }

    @Test func selectModeOpenFillsAvailableProjectsFromProvenenciaFolders() async throws {
        let folders = try makeFolders()
        let keep = folders.documentsDirectory.appendingPathComponent("Keep.provenencia", isDirectory: true)
        try FileManager.default.createDirectory(at: keep, withIntermediateDirectories: true)
        try touchCatalog(keep)
        try FileManager.default.createDirectory(
            at: folders.documentsDirectory.appendingPathComponent("Husk.provenencia", isDirectory: true),
            withIntermediateDirectories: true
        )
        try FileManager.default.createDirectory(
            at: folders.documentsDirectory.appendingPathComponent("plain", isDirectory: true),
            withIntermediateDirectories: true
        )
        try Data("x".utf8).write(to: folders.documentsDirectory.appendingPathComponent("file.provenencia"))
        let model = OnboardingModel(store: FakeStore(), folders: folders)
        await model.selectMode(.open)
        #expect(model.mode == .open)
        #expect(model.availableProjects.map(\.lastPathComponent).sorted() == ["Keep.provenencia"])
    }

    // MARK: Open failure

    private static let newerVersion = CoreInvokeError.coded(
        status: 1, code: "catalog.unsupported_version", kind: .conflict, params: ["99"]
    )
    private static let openElsewhere = CoreInvokeError.coded(
        status: 1, code: "catalog.already_open", kind: .conflict, params: []
    )

    private func makeProject(_ folders: OnboardingFolders, _ name: String) throws -> URL {
        let project = folders.documentsDirectory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try touchCatalog(project)
        return project
    }

    /// Relaunch with Jane's active project failing to open with a newer-format error.
    private func relaunchWithFailingProject() async throws -> (OnboardingModel, FakeStore, URL) {
        let folders = try makeFolders()
        let project = try makeProject(folders, "Smith Family.provenencia")
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        store.script.fail(CoreMethod.getProjectInfo, with: Self.newerVersion)
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        return (model, store, project)
    }

    @Test func loadWhenActiveProjectFailsToOpenStaysOnChooseFile() async throws {
        let (model, store, project) = try await relaunchWithFailingProject()
        #expect(model.phase == .chooseFile)
        #expect(model.mode == .open)
        #expect(model.selectedProject?.path == project.path)
        #expect(model.availableProjects.contains { $0.path == project.path })
        #expect(store.activeProjectDir == nil)
        #expect(model.error == nil)
        #expect(model.openFailure == OnboardingModel.OpenFailure(
            folderName: "Smith Family.provenencia",
            reason: L10n.Errors.catalogUnsupportedVersion(version: "99")
        ))
        #expect(!model.canContinue)
        #expect(store.script.calls(CoreMethod.getProjectInfo).count == 1)
    }

    @Test func chooseWhileReadPendingCannotContinue() async throws {
        let (model, store, folders) = try harness(identity: jane)
        let project = try makeProject(folders, "Robins Family.provenencia")
        await model.load()
        let hold = store.script.hold(CoreMethod.getProjectInfo)
        hold.isOn = true
        let pick = Task { await model.choose(project) }
        await hold.untilSuspended(1)
        #expect(!model.canContinue)
        hold.isOn = false
        hold.release()
        await pick.value
        #expect(model.canContinue)
    }

    @Test func relaunchFailureOutsideDocumentsSurvivesModeSwitch() async throws {
        let folders = try makeFolders()
        let outside = try makeFolders()
        let project = try makeProject(outside, "Smith Family.provenencia")
        let store = FakeStore(identity: jane, activeProjectDir: project.path)
        store.script.fail(CoreMethod.getProjectInfo, with: Self.newerVersion)
        let model = OnboardingModel(store: store, folders: folders)
        await model.load()
        await model.selectMode(.create)
        await model.selectMode(.open)
        #expect(model.availableProjects.contains { $0.path == project.path })
        #expect(model.openFailure?.folderName == "Smith Family.provenencia")
    }

    @Test func retryOpenAfterTheFixShowsTheProject() async throws {
        let (model, store, _) = try await relaunchWithFailingProject()
        let revision = model.openFailureRevision
        store.script.fail(CoreMethod.getProjectInfo, with: nil)
        await model.retryOpen()
        #expect(model.openFailure == nil)
        #expect(model.project?.folderName == "Smith Family.provenencia")
        #expect(model.canContinue)
        #expect(model.openFailureRevision == revision)
        #expect(model.openRecoveryRevision == 1)
    }

    @Test func retryOpenFailingAgainRaisesTheRevision() async throws {
        let (model, store, project) = try await relaunchWithFailingProject()
        let failure = model.openFailure
        let revision = model.openFailureRevision
        await model.retryOpen()
        #expect(model.openFailure == failure)
        #expect(model.openFailureRevision == revision + 1)
        #expect(!model.isRetryingOpen)
        #expect(model.openRecoveryRevision == 0)

        let other = project.deletingLastPathComponent().appendingPathComponent("Other.provenencia")
        store.script.resetCalls()
        await model.select(other)
        #expect(model.openFailure?.folderName == "Other.provenencia")
        #expect(model.openFailureRevision == revision + 2)
        #expect(store.script.calls(CoreMethod.getProjectInfo).count == 1)
    }

    @Test func chooseAFolderThatFailsShowsTheFailureNotAToast() async throws {
        let (model, store, folders) = try harness(identity: jane)
        let broken = try makeProject(folders, "Robins Family.provenencia")
        let fine = try makeProject(folders, "Fine.provenencia")
        store.script.fail(CoreMethod.getProjectInfo, with: Self.openElsewhere)
        await model.load()
        await model.choose(broken)
        #expect(model.openFailure?.folderName == "Robins Family.provenencia")
        #expect(model.error == nil)
        #expect(model.project == nil)
        #expect(!model.canContinue)

        store.script.fail(CoreMethod.getProjectInfo, with: nil)
        await model.choose(fine)
        #expect(model.openFailure == nil)
        #expect(model.project?.folderName == "Fine.provenencia")
    }

    @Test func createModeAndSignOutClearTheOpenFailure() async throws {
        let (model, _, _) = try await relaunchWithFailingProject()
        #expect(model.openFailure != nil)
        await model.selectMode(.create)
        #expect(model.openFailure == nil)
        #expect(model.canContinue)

        let (again, _, _) = try await relaunchWithFailingProject()
        #expect(again.openFailure != nil)
        again.askSignOut()
        await again.confirmSignOut()
        #expect(again.projectRead == .unread)
    }

    @Test func aNewPickHidesTheOldFailure() async throws {
        let (model, store, project) = try await relaunchWithFailingProject()
        #expect(model.openFailure != nil)
        let other = try makeProject(
            OnboardingFolders(
                identityDirectory: project.deletingLastPathComponent(),
                documentsDirectory: project.deletingLastPathComponent()
            ),
            "Other.provenencia"
        )
        store.script.fail(CoreMethod.getProjectInfo, with: nil)
        let hold = store.script.hold(CoreMethod.getProjectInfo)
        hold.isOn = true
        let pick = Task { await model.choose(other) }
        await hold.untilSuspended(1)
        #expect(model.openFailure == nil)
        hold.isOn = false
        hold.release()
        await pick.value
        #expect(model.project?.folderName == "Other.provenencia")
    }

    @Test func aLateFailureForAnUnselectedFolderIsDropped() async throws {
        let (model, store, folders) = try harness(identity: jane)
        let project = try makeProject(folders, "Robins Family.provenencia")
        await model.load()
        store.script.fail(CoreMethod.getProjectInfo, with: Self.openElsewhere)
        let hold = store.script.hold(CoreMethod.getProjectInfo)
        hold.isOn = true
        let pick = Task { await model.choose(project) }
        await hold.untilSuspended(1)
        await model.select(nil)
        hold.isOn = false
        hold.release()
        await pick.value
        #expect(model.openFailure == nil)
        #expect(model.openFailureRevision == 0)
    }

    private func harness(
        identity: InstallIdentity? = nil,
        active: String? = nil
    ) throws -> (OnboardingModel, FakeStore, OnboardingFolders) {
        let folders = try makeFolders()
        let store = FakeStore(identity: identity, activeProjectDir: active)
        return (OnboardingModel(store: store, folders: folders), store, folders)
    }

    private func makeFolders() throws -> OnboardingFolders {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("onboarding-\(UUID().uuidString)", isDirectory: true)
        let identity = root.appendingPathComponent("identity", isDirectory: true)
        let documents = root.appendingPathComponent("Documents", isDirectory: true)
        try FileManager.default.createDirectory(at: identity, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        return OnboardingFolders(identityDirectory: identity, documentsDirectory: documents)
    }
}

private func touchCatalog(_ project: URL) throws {
    try Data().write(to: project.appendingPathComponent(InstallPaths.catalogFile))
}
