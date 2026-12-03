import SwiftUI

struct OnboardingView: View {
    @State private var model: OnboardingModel
    @State private var toasts = PVToastList()
    @Environment(WorkspaceLeaveCheck.self) private var leaveCheck
    @Environment(LeaveCommands.self) private var leaveCommands

    init(store: any GenealogyStore = GoStore(), folders: OnboardingFolders? = nil) {
        _model = State(initialValue: OnboardingModel(store: store, folders: folders))
    }

    var body: some View {
        Group {
            switch model.phase {
            case .loading:
                VStack(spacing: PVSpacing.space6) {
                    PVLogoMark(size: 56)
                    Text(verbatim: "Provenencia")
                        .font(PVFont.display(size: PVTypeScale.h1))
                        .foregroundStyle(PVColor.textDisplay)
                    ProgressView()
                        .tint(PVColor.accent)
                    Text(L10n.Onboarding.loadingFooterNote)
                        .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                        .foregroundStyle(PVColor.textMuted)
                }
                .accessibilityIdentifier("onboarding.loading")
            case .chooseFile:
                OnboardingChooseFileView(model: model)
            case .identify:
                OnboardingIdentifyView(model: model)
            case .home(let projectDir, let userID):
                WorkspaceView(model: model, projectDir: projectDir, userID: userID, leaveCheck: leaveCheck)
            }
        }
        // Hard resize floor only. Preferred opening size is
        // `WindowSizing.fittedDefaultSize` on the `Window` scene —
        // not an ideal frame here, which `.contentMinSize` would ignore
        // as a lock and `.contentSize` would collapse to during `.loading`.
        .frame(minWidth: PVSpacing.widthWindowMin, minHeight: PVSpacing.heightWindowMin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PVColor.surfacePage)
        // Sign out asks after the window's "Discard changes?": this confirm is on the window's
        // list, like every sheet; the check's own question below sits outside it.
        .pvConfirm(
            item: $model.signOutAsk,
            copy: { ask in
                PVConfirmCopy(
                    title: L10n.Onboarding.signOutConfirmTitle(displayName: ask.displayName),
                    message: L10n.string(L10n.Onboarding.signOutConfirmMessage),
                    confirm: L10n.Onboarding.signOut,
                    cancel: L10n.Onboarding.signOutConfirmKeep
                )
            },
            tone: .irreversible,
            accessibilityIdentifierPrefix: "onboarding.signOutConfirm",
            onConfirm: { Task { await model.confirmSignOut() } },
            detail: { _ in EmptyView() }
        )
        .environment(\.pvUnsavedWork, leaveCheck.work)
        // The one "Discard changes?" for every leave: it names what the window's list holds.
        .workspaceLeaveConfirm(
            pending: { leaveCheck.question },
            copy: { .discardChanges(naming: $0.labels) },
            accessibilityIdentifierPrefix: "workspace.leave",
            onShownChange: { leaveCheck.questionShownChanged($0) },
            onDiscard: { leaveCheck.confirmDiscard() },
            onKeepEditing: { leaveCheck.questionDismissed() }
        )
        .overlay { PVToastStack(list: toasts, identifier: "onboarding.toasts") }
        .onAppear {
            leaveCommands.signOut.step = { [model] in model.askSignOut() }
            leaveCommands.closeProject.step = { [model] in Task { await model.closeProject() } }
        }
        .onChange(of: model.canAskSignOut, initial: true) {
            leaveCommands.signOut.isAvailable = model.canAskSignOut
        }
        .onChange(of: model.canCloseProject, initial: true) {
            leaveCommands.closeProject.isAvailable = model.canCloseProject
        }
        .onChange(of: model.error?.localizedDescription, initial: true) {
            guard let error = model.error else { return }
            toasts.add(tone: toastTone(for: error), title: nil, message: error.localizedDescription)
            model.error = nil
        }
        .task {
            await model.load()
        }
    }

    private func toastTone(for error: Error) -> PVToastTone {
        guard case .coded(_, _, let kind, _) = error as? CoreInvokeError else {
            return .danger
        }
        switch kind {
        case .user, .conflict, .notFound:
            return .warning
        case .internal, .unspecified:
            return .danger
        }
    }
}

#if DEBUG
#Preview("Choose file") {
    OnboardingView(store: FakeStore(), folders: .previewEmpty())
        .environment(WindowCoordinators())
}

#Preview("Identity, no active") {
    OnboardingView(
        store: FakeStore(identity: PreviewFixture.identity),
        folders: .previewEmpty()
    )
    .environment(WindowCoordinators())
}

#Preview("Open picker") {
    OnboardingView(
        store: FakeStore(identity: PreviewFixture.identity),
        folders: .previewWithProject()
    )
    .environment(WindowCoordinators())
}

#Preview("Returning") {
    let folders = OnboardingFolders.previewWithProject()
    let project = folders.documentsDirectory.appendingPathComponent("Smith Family.provenencia")
    return OnboardingView(
        store: FakeStore(
            identity: PreviewFixture.identity,
            activeProjectDir: project.path
        ),
        folders: folders
    )
    .environment(WindowCoordinators())
}

#Preview("Returning, project failed") {
    let folders = OnboardingFolders.previewWithProject()
    let project = folders.documentsDirectory.appendingPathComponent("Smith Family.provenencia")
    let store = FakeStore(
        identity: PreviewFixture.identity,
        activeProjectDir: project.path
    )
    store.script.fail(
        CoreMethod.getProjectInfo,
        with: CoreInvokeError.coded(status: 1, code: "catalog.already_open", kind: .conflict, params: [])
    )
    return OnboardingView(store: store, folders: folders)
        .environment(WindowCoordinators())
}
#endif
