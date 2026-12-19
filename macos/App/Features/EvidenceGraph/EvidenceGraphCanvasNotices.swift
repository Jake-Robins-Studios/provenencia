import SwiftUI

/// What the canvas's bottom-right callout slot shows; the first match in `EvidenceGraphModel.canvasNotice` wins.
/// `connectRulesNotLoaded` says why Connect is unavailable: the workspace toasted the failure once,
/// and no other page names the connect rules. It ranks last, so it never hides an armed tool's Cancel
/// or the Source link.
enum EvidenceGraphCanvasNotice: Equatable {
    case readError(String)
    case deleteError(String)
    case fileOpenFailed(String)
    case noArtifact
    case placing(EvidencePrimaryKind)
    case connecting
    case connectRulesNotLoaded
}

extension EvidenceGraphModel {
    /// The callout slot's content, in priority order: a failed delete and a missing file
    /// come from an action the researcher just took, so they show first; the failed graph
    /// read outranks the remaining notices because nothing on the canvas is current without the rows.
    var canvasNotice: EvidenceGraphCanvasNotice? {
        if pendingImpact == nil, let deleteError { return .deleteError(deleteError) }
        if pendingImpact == nil, deleteError == nil, let fileOpenError = citations.fileOpenError {
            return .fileOpenFailed(fileOpenError)
        }
        if let graphReadError { return .readError(graphReadError) }
        if !canCite { return .noArtifact }
        switch inputMode {
        case .placing(let kind): return .placing(kind)
        case .connecting: return .connecting
        case .idle, .selecting:
            return session.unloadedSharedLists(among: [.connectRules]).isEmpty ? nil : .connectRulesNotLoaded
        }
    }
}

/// The canvas's bottom-right callout slot, under the Citations control: the one notice ``EvidenceGraphModel/canvasNotice`` picks,
/// or nothing. `onDisarm` clears the canvas's keyboard focus when the armed banner's Cancel disarms.
struct EvidenceGraphCanvasNotices: View {
    @Bindable var model: EvidenceGraphModel
    let navigation: WorkspaceNavigation
    let sourceTitle: String
    let sourceRef: String?
    let onDisarm: () -> Void

    @ViewBuilder
    var body: some View {
        if let notice = model.canvasNotice {
            switch notice {
            case .readError(let message):
                readErrorCallout(message)
                    .frame(width: 360, alignment: .trailing)
            case .deleteError(let deleteError):
                PVCallout(tone: .danger, message: deleteError)
                    .frame(width: 360, alignment: .trailing)
            case .fileOpenFailed(let fileOpenError):
                PVCallout(
                    tone: .danger,
                    title: L10n.EvidenceGraph.fileOpenFailedTitle,
                    message: fileOpenError
                )
                .frame(width: 360, alignment: .trailing)
                .accessibilityIdentifier("evidenceGraph.fileOpen.callout")
            case .connectRulesNotLoaded:
                PVCallout(
                    tone: .warning,
                    title: L10n.EvidenceGraph.connectRulesNotLoadedTitle,
                    message: L10n.Workspace.sharedListNotLoadedMessage(
                        WorkspaceSharedList.names([.connectRules]), count: 1
                    )
                )
                .frame(width: 360, alignment: .trailing)
                .accessibilityIdentifier("evidenceGraph.connectRulesNotLoaded.callout")
            case .noArtifact:
                noArtifactCallout
                    .frame(width: 360, alignment: .trailing)
            case .placing(let kind):
                armedBanner(Text(kind.descriptor.copy.graphArmedHint))
            case .connecting:
                armedBanner(Text(model.connectArmedHint))
            }
        }
    }

    private func readErrorCallout(_ message: String) -> some View {
        PVRetryCallout(
            title: L10n.EvidenceGraph.readErrorTitle,
            message: message,
            retry: L10n.EvidenceGraph.readAgain,
            isRetrying: model.isRereadingGraph,
            retryIdentifier: "evidenceGraph.readError.readAgain",
            failureRevision: model.graphReadFailureRevision,
            onRetry: { model.readGraphAgain() }
        )
        .accessibilityIdentifier("evidenceGraph.readError.callout")
    }

    private var noArtifactCallout: some View {
        PVCallout(
            tone: .warning,
            title: L10n.EvidenceGraph.noArtifactTitle,
            message: L10n.string(L10n.EvidenceGraph.noArtifactMessage)
        ) {
            PVButton(L10n.EvidenceGraph.noArtifactAction, variant: .secondary, size: .sm) {
                navigation.go(
                    to: .sourcePage(sourceId: model.sourceID, ref: sourceRef, title: sourceTitle)
                )
            }
        }
        .accessibilityIdentifier("evidenceGraph.noArtifact.callout")
    }

    private func armedBanner(_ hint: Text) -> some View {
        HStack(spacing: 12) {
            hint
                .font(PVFont.body(size: PVTypeScale.caption))
                .foregroundStyle(PVColor.textPrimary)
            Button {
                model.disarm()
                onDisarm()
            } label: {
                Text(L10n.EvidenceGraph.createCancel)
                    .font(PVFont.mono(size: 11, weight: PVFontWeight.medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(PVColor.textSecondary)
            .accessibilityIdentifier("evidenceGraph.armed.cancel")
            .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(PVColor.surfaceCard)
        .overlay(
            RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous)
                .strokeBorder(PVColor.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: PVRadius.md, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 6, y: 1)
    }
}
