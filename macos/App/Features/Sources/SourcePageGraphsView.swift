import SwiftUI

/// The Source's Evidence graphs: one card per graph with Open, Edit, Move and Delete.
struct SourcePageGraphsView: View {
    @Bindable var model: SourcePageModel

    var body: some View {
        let rows = model.graphs.rows
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVSectionHeader(
                title: L10n.Sources.graphsHeading,
                meta: model.graphs.countLabel,
                actions: {
                    PVButton(L10n.Sources.addEvidenceGraph, variant: .primary, size: .sm, icon: .plus) {
                        Task { await model.graphs.openAdd() }
                    }
                    .disabled(!model.graphs.canAdd)
                    .help(model.graphs.addBlockedReason ?? L10n.string(L10n.Sources.addEvidenceGraph))
                    .accessibilityHint(Text(model.graphs.addBlockedReason ?? ""))
                    .accessibilityIdentifier("sources.page.addEvidenceGraph")
                }
            )

            if let rows {
                VStack(alignment: .leading, spacing: PVSpacing.space4) {
                    ForEach(rows, id: \.id) { graph in
                        SourcePageGraphRow(model: model, graph: graph)
                    }
                }
            } else if let error = model.graphs.loadError {
                PVCallout(tone: .danger, message: L10n.Errors.message(for: error))
                    .accessibilityIdentifier("sources.page.graphs.error")
            } else {
                loadingRow
            }
        }
        .sourcePageSectionTopPadding()
        .accessibilityIdentifier("sources.page.graphs")
    }

    /// One card laid out like a row: name, ref and description bars; Open and Delete bars.
    private var loadingRow: some View {
        PVCard(elevated: false) {
            HStack(alignment: .top, spacing: PVSpacing.space6) {
                VStack(alignment: .leading, spacing: PVSpacing.space4) {
                    PVSkeletonBar(width: 320, height: 12)
                    PVSkeletonBar(width: 140, height: 10)
                    PVSkeletonBar(width: 520, height: 10)
                }
                Spacer(minLength: PVSpacing.space6)
                HStack(spacing: PVSpacing.space4) {
                    PVSkeletonBar(width: 72, height: 28)
                    PVSkeletonBar(width: 28, height: 28)
                }
            }
            .padding(PVSpacing.space6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.DesignSystem.listLoading))
        .accessibilityIdentifier("sources.page.graphs.loading")
    }
}

private struct SourcePageGraphRow: View {
    @Environment(WorkspaceNavigation.self) private var navigation
    @Bindable var model: SourcePageModel
    let graph: CatalogEvidenceGraph


    var body: some View {
        let location = model.graphs.location(for: graph)
        let reason = model.graphs.blockedReason(for: graph)
        let description = graph.description.trimmingCharacters(in: .whitespacesAndNewlines)
        PVCard(elevated: false) {
            HStack(alignment: .top, spacing: PVSpacing.space6) {
                VStack(alignment: .leading, spacing: PVSpacing.space2) {
                    VStack(alignment: .leading, spacing: PVSpacing.space2) {
                        Text(verbatim: graph.name)
                            .font(PVFont.body(size: PVTypeScale.body, weight: PVFontWeight.semibold))
                            .foregroundStyle(PVColor.textPrimary)
                            .lineLimit(2)
                            .help(graph.name)
                        Text(verbatim: graph.ref)
                            .font(PVFont.mono(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textMuted)
                        SourcesGraphCountLine(
                            counts: model.graphs.counts(for: graph),
                            style: .card
                        )
                        if !description.isEmpty {
                            Text(verbatim: description)
                                .font(PVFont.body(size: PVTypeScale.bodySmall))
                                .foregroundStyle(PVColor.textMuted)
                                .lineLimit(3)
                                .help(description)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    SourcePageMissingMark(
                        rows: model.metadataRows(for: MetadataOwner(level: .graph, id: graph.id)),
                        owner: MetadataOwner(level: .graph, id: graph.id),
                        ref: graph.ref,
                        hint: L10n.Sources.metadataMissingForCitationGraphHint,
                        onOpen: { model.graphs.openEdit(id: graph.id, at: .metadata) }
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                MetadataDetailsColumn(
                    rows: model.metadataRows(for: MetadataOwner(level: .graph, id: graph.id)),
                    owner: MetadataOwner(level: .graph, id: graph.id),
                    ref: graph.ref,
                    onMore: { model.graphs.openEdit(id: graph.id, at: .metadata) }
                )
                HStack(spacing: PVSpacing.space4) {
                    PVButton(L10n.Sources.openEvidenceGraph, variant: .secondary, size: .sm, icon: .gitBranch) {
                        if let location {
                            navigation.go(to: location)
                        }
                    }
                    .disabled(location == nil)
                    .help(reason ?? L10n.string(L10n.Sources.openEvidenceGraph))
                    .accessibilityLabel(Text(L10n.Sources.openEvidenceGraphLabel(name: graph.name)))
                    .accessibilityHint(Text(reason ?? ""))
                    .accessibilityIdentifier("sources.page.graph.open.\(graph.ref)")

                    PVIconButton(
                        .penLine,
                        label: L10n.Sources.editEvidenceGraphLabel(name: graph.name),
                        size: .sm
                    ) {
                        model.graphs.openEdit(id: graph.id)
                    }
                    .disabled(model.source == nil)
                    .accessibilityIdentifier("sources.page.graph.edit.\(graph.ref)")

                    PVIconButton(
                        .folderInput,
                        label: L10n.Sources.moveGraphLabel(name: graph.name),
                        size: .sm
                    ) {
                        model.openMove(graphID: graph.id)
                    }
                    .disabled(model.source == nil)
                    .accessibilityIdentifier("sources.page.graph.move.\(graph.ref)")

                    PVIconButton(
                        .trash,
                        label: L10n.Sources.deleteEvidenceGraphLabel(name: graph.name),
                        size: .sm,
                        tone: .danger
                    ) {
                        Task { await model.askDeleteGraph(id: graph.id) }
                    }
                    .disabled(model.source == nil)
                    .accessibilityIdentifier("sources.page.graph.delete.\(graph.ref)")
                }
                .fixedSize()
            }
            .padding(PVSpacing.space6)
        }
    }
}
