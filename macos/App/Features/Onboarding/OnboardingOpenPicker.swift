import SwiftUI

struct OnboardingOpenPicker: View {
    @Bindable var model: OnboardingModel

    private var selectedProjectPath: Binding<String> {
        Binding(
            get: { model.selectedProject?.path ?? "" },
            set: { path in
                Task { await model.select(path.isEmpty ? nil : URL(fileURLWithPath: path)) }
            }
        )
    }

    private var projectOptions: [PVSelectOption] {
        [PVSelectOption(value: "", label: L10n.string(L10n.Onboarding.selectProject))]
            + model.availableProjects.map { PVSelectOption(value: $0.path, label: $0.lastPathComponent) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            Text(L10n.Onboarding.projectFolder)
                .pvMicroCaps()
                .foregroundStyle(PVColor.textMuted)
            if model.availableProjects.isEmpty {
                PVCard(tone: .sunken, border: .dashed, padding: PVSpacing.space5) {
                    HStack(alignment: .center, spacing: PVSpacing.space5) {
                        Text(L10n.Onboarding.noProjectsInDocuments)
                            .font(PVFont.body(size: PVTypeScale.bodySmall))
                            .foregroundStyle(PVColor.textMuted)
                        Spacer(minLength: 0)
                        PVButton(L10n.Onboarding.chooseFolder, variant: .secondary, size: .sm) {
                            model.chooseFolder()
                        }
                        .accessibilityIdentifier("onboarding.chooseFolder")
                    }
                }
            } else {
                HStack(alignment: .center, spacing: PVSpacing.space5) {
                    PVSelect(selection: selectedProjectPath, options: projectOptions)
                        .accessibilityIdentifier("onboarding.existingProject")
                    PVButton(L10n.Onboarding.chooseFolder, variant: .secondary, size: .sm) {
                        model.chooseFolder()
                    }
                    .accessibilityIdentifier("onboarding.chooseFolder")
                }
            }
            if let failure = model.openFailure {
                PVRetryCallout(
                    title: L10n.Onboarding.openFailureTitle(folderName: failure.folderName),
                    message: L10n.Onboarding.openFailureMessage(reason: failure.reason),
                    retry: L10n.Onboarding.openFailureTryAgain,
                    isRetrying: model.isRetryingOpen,
                    retryIdentifier: "onboarding.open.tryAgain",
                    failureRevision: model.openFailureRevision,
                    onRetry: { Task { await model.retryOpen() } }
                )
                .padding(.top, PVSpacing.space2)
            } else if model.selectedProject != nil, let project = model.project {
                OnboardingProjectMetaLines(
                    project,
                    showFolder: false,
                    accessibilityPrefix: "onboarding.open"
                )
                .padding(.top, PVSpacing.space2)
            }
        }
    }
}
