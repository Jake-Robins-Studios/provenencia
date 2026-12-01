import SwiftUI

struct OnboardingView: View {
    @State private var model: OnboardingModel
    @State private var toasts = PVToastList()
    @Environment(WorkspaceLeaveCheck.self) private var leaveCheck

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
        .overlay { PVToastStack(list: toasts, identifier: "onboarding.toasts") }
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
        .environment(SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck()))
        .environment(NavigationCoordinator())
        .environment(OmnibarFocusCoordinator())
        .environment(WorkspaceLeaveCheck())
}

#Preview("Identity, no active") {
    OnboardingView(
        store: FakeStore(identity: PreviewFixture.identity),
        folders: .previewEmpty()
    )
    .environment(SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck()))
    .environment(NavigationCoordinator())
    .environment(OmnibarFocusCoordinator())
    .environment(WorkspaceLeaveCheck())
}

#Preview("Open picker") {
    OnboardingView(
        store: FakeStore(identity: PreviewFixture.identity),
        folders: .previewWithProject()
    )
    .environment(SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck()))
    .environment(NavigationCoordinator())
    .environment(OmnibarFocusCoordinator())
    .environment(WorkspaceLeaveCheck())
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
    .environment(SignOutCoordinator(leaveCheck: WorkspaceLeaveCheck()))
    .environment(NavigationCoordinator())
    .environment(OmnibarFocusCoordinator())
    .environment(WorkspaceLeaveCheck())
}
#endif
