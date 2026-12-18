import SwiftUI

/// The Source page's pinned header: thumbnail, title edit, and the meta row (ref, type, date,
/// Private). The page's `PVPageColumns` draws the band's width and the rule under it; this
/// view renders nothing until the workspace is there.
struct SourcePageIdentityHeader: View {
    @Bindable var model: SourcePageModel
    private enum MetaField: Hashable { case title, combo, edit, dateEdit, dateAdd }
    @FocusState private var metaFocused: MetaField?

    var body: some View {
        if model.workspace != nil {
            HStack(alignment: .top, spacing: PVSpacing.space7) {
                coverThumbnail
                titleCluster
                    .frame(maxWidth: .infinity, alignment: .leading)
                sourceMenu
            }
            .padding(.top, PVSpacing.space5)
            .padding(.bottom, PVSpacing.space6)
        }
    }

    private var coverThumbnail: some View {
        CachedThumbnail(
            projectDir: model.pageProjectDir,
            relPath: identityCover.relPath,
            mediaType: identityCover.mediaType,
            originalFilename: identityCover.originalFilename,
            typeIconKey: identityCover.typeIconKey,
            size: 72,
            imageLabel: L10n.string(L10n.Sources.thumbnailImageLabel)
        )
        // No VoiceOver hint: the actions rotor lists the menu's items, and the
        // type-icon cover has none to promise.
        .accessibilityIdentifier("sources.page.cover")
        .pvRightClickMenu(
            title: L10n.Sources.thumbnailMenuTitle,
            accessibilityIdentifier: "sources.page.cover.menu",
            items: coverMenuItems
        )
        .help(L10n.string(L10n.Sources.thumbnailMenuHint))
    }

    private var coverMenuItems: [PVActionMenuItem] {
        if model.source?.coverMode == "type_icon" {
            return [PVActionMenuItem(title: L10n.Sources.thumbnailDefaultInUse, isEnabled: false)]
        }
        return [
            PVActionMenuItem(
                title: L10n.Sources.thumbnailRevertToDefault,
                accessibilityIdentifier: "sources.page.cover.revert"
            ) {
                Task { await model.artifacts.revertCoverToTypeIcon() }
            },
        ]
    }

    private var identityCover: (
        relPath: String,
        mediaType: String,
        originalFilename: String,
        typeIconKey: String?
    ) {
        let typeIcon = model.identity.types.iconKey(forTypeID: model.identity.sourceTypeID)
        // Source cover is type icon or an explicit raster pin — never MIME.
        if let source = model.source,
           source.coverMode == "artifact",
           !source.thumbnailRelPath.isEmpty
        {
            return (source.thumbnailRelPath, "", "", typeIcon)
        }
        return ("", "", "", typeIcon)
    }

    private var titleCluster: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space4) {
            PVInlineEdit(
                isEditing: model.identity.titleDraft.isOpen,
                isSaving: model.identity.titleDraft.isSaving,
                error: model.identity.titleDraft.error,
                saveLabel: L10n.Sources.saveAction,
                cancelLabel: L10n.Sources.cancelEdit,
                editLabel: L10n.Sources.editTitle,
                saveDisabled: (model.identity.titleDraft.current ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                expandsContent: false,
                axis: .horizontal,
                restingAlignment: .firstLineCenter,
                accessibilityIdentifierPrefix: "sources.page.title",
                onEdit: { model.identity.beginEditTitle() },
                onSave: { Task { await model.identity.saveTitle() } },
                onCancel: { model.identity.cancelEditTitle() }
            ) {
                // Transparent chrome matching `PVTextArea` display so edit
                // mode does not shift the glyphs.
                Text(model.identity.title)
                    .font(PVFont.display(size: PVTypeScale.h1, weight: PVFontWeight.semibold))
                    .foregroundStyle(PVColor.textDisplay)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, PVInputChrome.horizontalInset)
                    .padding(.vertical, PVTextArea.Typography.display.verticalPadding)
                    .overlay(
                        RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous)
                            .stroke(Color.clear, lineWidth: 1)
                    )
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("sources.page.title")
            } editor: {
                PVTextArea(
                    text: model.identity.titleDraft.binding(else: ""),
                    lineLimit: 1...4,
                    prompt: L10n.Sources.formTitle,
                    typography: .display,
                    isInvalid: model.identity.titleDraft.error != nil,
                    activateOnAppear: true,
                    focus: PVFieldFocus($metaFocused, equals: .title)
                )
                .accessibilityIdentifier("sources.page.title")
                .pvShowsOnRequest(
                    model.identity.titleDraft.showRequest,
                    focus: PVFieldFocus($metaFocused, equals: .title)
                )
                .onSubmit { Task { await model.identity.saveTitle() } }
                .disabled(model.identity.titleDraft.isSaving)
                .frame(minWidth: 240, maxWidth: 720, alignment: .leading)
            }
            .pvRegionEntry(rank: 0)

            metaRow
        }
    }

    /// The Source's actions: Copy source-list entry (only where the type has a list format), Copy Source…
    /// and Delete Source….
    private var sourceMenu: some View {
        PVMenuButton(
            L10n.Sources.sourceMenuLabel(ref: model.source?.ref ?? "", title: model.source?.title ?? ""),
            variant: .ghost, size: .md, icon: .ellipsis, iconOnly: true, menuEdge: .trailing, width: 220,
            accessibilityIdentifier: "sources.page.sourceMenu",
            items: SourcePageMenu.items(
                offersListEntry: model.offersSourceListEntry,
                isBuilding: model.isBuildingSourceListEntry,
                actions: SourcePageMenu.Actions(
                    copyListEntry: { Task { await model.copySourceListEntry() } },
                    copySource: { model.openCopy() },
                    deleteSource: { Task { await model.askDeleteSource() } }
                )
            )
        )
        .disabled(model.source == nil)
    }

    /// Two groups in a wrapping row, so a narrow header breaks after the type and the ref stays
    /// first: ref · type, then · date · Private.
    private var metaRow: some View {
        PVFlowLayout(spacing: PVSpacing.space5, lineSpacing: PVSpacing.space3) {
            refAndType
            dateAndPrivate
        }
        // The pencils are inserted by the commit that closes an editor or dialog, so the
        // hand-back goes through the app's focus claim.
        .onChange(of: model.identity.typeDraft.isOpen) { was, now in
            if was, !now { FocusClaim.claim($metaFocused, .edit) }
        }
        .onChange(of: model.identity.dateForm != nil) { was, now in
            if was, !now {
                FocusClaim.claim($metaFocused, model.source.map { SourceDateText.answered($0) } == true ? .dateEdit : .dateAdd)
            }
        }
    }

    private var dateAndPrivate: some View {
        HStack(alignment: .center, spacing: PVSpacing.space5) {
            Text(verbatim: "·")
                .foregroundStyle(PVColor.borderDefault)
            sourceDate
            Text(verbatim: "·")
                .foregroundStyle(PVColor.borderDefault)
            privateSwitch
        }
    }

    @ViewBuilder
    private var sourceDate: some View {
        if let source = model.source, let line = SourceDateText.shown(source) {
            HStack(spacing: PVSpacing.space3) {
                PVIcon(.calendar, size: 14)
                    .foregroundStyle(PVColor.textMuted)
                Text(verbatim: line)
                    .font(PVFont.body(size: PVTypeScale.bodySmall))
                    .italic(source.dateMark == .unknown)
                    .foregroundStyle(PVColor.textSecondary)
                    // A long phrase date ("between ... and ...") truncates instead of pushing
                    // the Private switch past the header; the full text is the tooltip.
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .layoutPriority(-1)
                    .frame(maxWidth: PVSpacing.widthInspector, alignment: .leading)
                    .help(line)
                    .accessibilityLabel(SourceDateText.spokenHeader(source) ?? L10n.Sources.sourceDateAccessibility(date: line))
                    .accessibilityIdentifier("sources.page.sourceDate")
                PVIconButton(.penLine, label: L10n.Sources.sourceDateEdit, size: .sm) {
                    model.identity.openDate()
                }
                .focused($metaFocused, equals: .dateEdit)
                .accessibilityIdentifier("sources.page.sourceDate.edit")
            }
        } else {
            let flag = model.identity.dateFlag
            HStack(spacing: PVSpacing.space2) {
                if let flag {
                    PVStatusDot(style: flag.dotStyle)
                        .frame(width: 14, height: 20)
                        .padding(.trailing, -2)
                        .help(L10n.Sources.sourceDateNeededHelp)
                        .accessibilityHidden(true)
                        .accessibilityIdentifier("sources.page.sourceDate.flag")
                }
                PVButton(L10n.Sources.sourceDateAdd, variant: .ghost, size: .sm, icon: .calendar) {
                    model.identity.openDate()
                }
                .focused($metaFocused, equals: .dateAdd)
                .accessibilityLabel(L10n.Sources.metadataRequirementName(
                    field: L10n.string(L10n.Sources.sourceDateAdd), kind: flag
                ))
                .accessibilityIdentifier("sources.page.sourceDate.add")
            }
        }
    }

    private var privateSwitch: some View {
        PVSwitch(
            L10n.Sources.privateSwitch,
            isOn: Binding(
                get: { model.identity.pendingPrivate ?? !(model.source?.isPublic ?? true) },
                set: { isPrivate in Task { await model.identity.setPrivate(isPrivate) } }
            ),
            isDisabled: model.identity.pendingPrivate != nil
        )
        .fixedSize()
        .help(L10n.string(L10n.Sources.privateSwitchHelp))
        .accessibilityIdentifier("sources.page.private")
    }

    private var refAndType: some View {
        HStack(alignment: .center, spacing: PVSpacing.space5) {
            if let ref = model.source?.ref {
                Text(ref)
                    .font(PVFont.mono(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textMuted)
                    .fixedSize()
                    .accessibilityIdentifier("sources.page.ref")
            }

            Text(verbatim: "·")
                .foregroundStyle(PVColor.borderDefault)

            if model.identity.typeDraft.isOpen {
                VStack(alignment: .leading, spacing: PVSpacing.space2) {
                    HStack(spacing: PVSpacing.space3) {
                        PVComboBox(
                            selection: model.identity.typeDraft.binding(else: ""),
                            options: model.identity.typeComboOptions,
                            placeholder: L10n.Sources.typePlaceholder,
                            emptyLabel: L10n.Sources.typeNoMatch,
                            label: L10n.Sources.pageFormType,
                            accessibilityIdentifierPrefix: "sources.page.type",
                            focus: PVFieldFocus($metaFocused, equals: .combo)
                        ) { option, query in
                            SourceTypeComboRow(
                                type: model.identity.types.first { $0.id == option.value },
                                option: option,
                                query: query
                            )
                        }
                        .frame(width: 210)
                        .disabled(model.identity.typeDraft.isSaving)
                        .onAppear { FocusClaim.claim($metaFocused, .combo) }
                        .pvShowsOnRequest(
                            model.identity.typeDraft.showRequest,
                            focus: PVFieldFocus($metaFocused, equals: .combo)
                        )
                        .onChange(of: model.identity.typeDraft.value) { _, newValue in
                            guard let newValue, !newValue.isEmpty, newValue != model.identity.sourceTypeID else { return }
                            Task { await model.identity.saveType() }
                        }

                        PVIconButton(.dismiss, label: L10n.Sources.cancelEdit, size: .sm) {
                            model.identity.cancelEditType()
                        }
                        .disabled(model.identity.typeDraft.isSaving)
                        .accessibilityIdentifier("sources.page.type.cancel")
                    }

                    if let typeError = model.identity.typeDraft.error {
                        PVErrorText(typeError, size: .caption)
                    }
                }
            } else {
                HStack(spacing: PVSpacing.space3) {
                    CatalogSourceTypePill(label: model.identity.typeLabel)
                        .fixedSize()
                        .accessibilityIdentifier("sources.page.type")

                    PVIconButton(.penLine, label: L10n.Sources.editType, size: .sm) {
                        model.identity.beginEditType()
                    }
                    .focused($metaFocused, equals: .edit)
                    .accessibilityIdentifier("sources.page.type.edit")
                }
            }
        }
    }
}

/// The rows of the Source page's ⋮ menu, built per render like `SourcesRowMenu`'s.
enum SourcePageMenu {
    /// What a row does; each runs after the menu closes.
    struct Actions {
        var copyListEntry: () -> Void
        var copySource: () -> Void
        var deleteSource: () -> Void
    }

    /// Copy source-list entry (when `offersListEntry`; disabled and reading "Building…" while
    /// `isBuilding`), Copy Source…, Delete Source…. Delete is a plain row: its confirm carries the danger.
    static func items(offersListEntry: Bool, isBuilding: Bool, actions: Actions) -> [PVActionMenuItem] {
        var items: [PVActionMenuItem] = []
        if offersListEntry {
            items.append(PVActionMenuItem(
                title: isBuilding ? L10n.Sources.buildingSourceListEntry : L10n.Sources.copySourceListEntry,
                isEnabled: !isBuilding,
                accessibilityIdentifier: "sources.page.sourceMenu.copySourceListEntry",
                action: actions.copyListEntry
            ))
        }
        items.append(PVActionMenuItem(
            title: L10n.Sources.sourceMenuCopy,
            accessibilityIdentifier: "sources.page.sourceMenu.copySource",
            action: actions.copySource
        ))
        items.append(PVActionMenuItem(
            title: L10n.Sources.sourceMenuDelete,
            accessibilityIdentifier: "sources.page.sourceMenu.deleteSource",
            action: actions.deleteSource
        ))
        return items
    }
}
