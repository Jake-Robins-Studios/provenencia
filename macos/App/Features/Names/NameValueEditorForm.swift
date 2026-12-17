import AppKit
import SwiftUI

/// Shared NameValue create/edit form body (S7-D5 board). Hosts embed this
/// on a sheet or inline — the body is the same either way.
struct NameValueEditorForm: View {
    @Binding var draft: NameValueDraft
    var accessibilityIdentifierPrefix: String = "nameValue"
    var showStoredAs: Bool = true
    /// Host focus for the form field. The editor does not take focus on its own.
    var formFocus: PVFieldFocus? = nil
    /// Which part's value or type holds the cursor, so the move shortcuts exist only on that part's row.
    /// It holds Form too when the host gives no `formFocus`.
    @FocusState private var partFocus: NamePartFocus?
    @State private var pendingSplit: PendingNameSplit?
    /// Tab opened Split's confirm, so cancelling it puts the cursor back in Form.
    @State private var splitAskedFromTab = false

    private var typeOptions: [PVSelectOption] {
        NamePartType.selectOptions
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            formSection
            PVDivider()
            partsSection
            if showStoredAs {
                storedAsSection
            }
        }
        .environment(\.pvFieldLabel, nil)
        .pvConfirm(
            item: $pendingSplit,
            copy: { _ in
                PVConfirmCopy(
                    title: L10n.string(L10n.NameValue.splitConfirmTitle),
                    message: L10n.string(L10n.NameValue.splitConfirmMessage),
                    confirm: L10n.NameValue.splitConfirmReplace,
                    cancel: L10n.NameValue.splitConfirmKeep
                )
            },
            tone: .irreversible,
            accessibilityIdentifierPrefix: "\(accessibilityIdentifierPrefix).splitConfirm",
            onConfirm: applyPendingSplit,
            detail: splitConfirmDetail
        )
        .onChange(of: pendingSplit == nil) { _, closed in
            guard closed, splitAskedFromTab else { return }
            splitAskedFromTab = false
            FocusClaim.claim(formHandle)
        }
    }

    private var formSection: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space3) {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3) {
                Text(L10n.NameValue.formLabel)
                    .font(PVFont.body(size: PVTypeScale.caption, weight: PVFontWeight.medium))
                    .foregroundStyle(PVColor.textSecondary)
                Text(L10n.NameValue.formRequired)
                    .font(PVFont.body(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textFaint)
            }
            HStack(alignment: .center, spacing: PVSpacing.space4) {
                PVInput(
                    text: formBinding,
                    size: .md,
                    prompt: L10n.NameValue.formPlaceholder,
                    isInvalid: draft.formError != nil,
                    focus: formHandle,
                    onBlur: fillEmptyPartsFromForm
                )
                .environment(\.pvFieldLabel, L10n.NameValue.formLabel)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).form")
                .accessibilityHint(draft.formError.map { Text(verbatim: $0) } ?? Text(L10n.NameValue.formHint))
                PVButton(
                    L10n.NameValue.split,
                    variant: .secondary,
                    size: .md,
                    action: splitFromForm
                )
                .disabled(!draft.canSplitForm)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).split")
            }
            if let error = draft.formError {
                PVErrorText(error, size: .caption)
            }
            Text(L10n.NameValue.formHint)
                .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                .foregroundStyle(PVColor.textMuted)
        }
    }

    private var partsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L10n.NameValue.partsHeading)
                    .pvMicroCaps()
                    .foregroundStyle(PVColor.textMuted)
                Spacer()
                Text(verbatim: L10n.NameValue.partsCount(draft.parts.count))
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textFaint)
            }

            if draft.parts.isEmpty {
                VStack(alignment: .leading, spacing: PVSpacing.space2) {
                    Text(L10n.NameValue.partsEmpty)
                        .font(PVFont.body(size: PVTypeScale.caption))
                        .foregroundStyle(PVColor.textSecondary)
                    Text(L10n.NameValue.partsEmptyHint)
                        .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                        .foregroundStyle(PVColor.textMuted)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(
                    RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous)
                        .strokeBorder(style: PVStroke.dashed)
                        .foregroundStyle(PVColor.borderDefault)
                )
            } else {
                VStack(alignment: .leading, spacing: PVSpacing.space3) {
                    partHeader
                    ForEach(Array(draft.parts.enumerated()), id: \.element.id) { index, _ in
                        partRow(at: index)
                    }
                }
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).parts")
            }

            HStack(alignment: .center, spacing: PVSpacing.space5) {
                PVButton(
                    L10n.NameValue.partsAdd,
                    variant: .ghost,
                    size: .sm,
                    icon: .plus
                ) {
                    let id = draft.addPart()
                    FocusClaim.claim($partFocus, .value(id))
                }
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).parts.add")
                Text(L10n.NameValue.partsHint)
                    .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                    .foregroundStyle(PVColor.textFaint)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var partHeader: some View {
        HStack(spacing: PVSpacing.space4) {
            Color.clear.frame(width: 22)
            Text(L10n.NameValue.partValueLabel)
                .font(PVFont.body(size: PVTypeScale.caption))
                .foregroundStyle(PVColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(L10n.NameValue.partTypeLabel)
                .font(PVFont.body(size: PVTypeScale.caption))
                .foregroundStyle(PVColor.textSecondary)
                .frame(width: NamePartTypeColumn.width, alignment: .leading)
            Color.clear.frame(width: 88)
        }
    }

    private func partRow(at index: Int) -> some View {
        let part = draft.parts[index]
        let count = draft.parts.count
        let typeLabel = L10n.string(NamePartType.label(forRaw: part.type))
        let groupLabel = L10n.NameValue.partAccessibility(
            position: index + 1,
            of: count,
            typeLabel: typeLabel
        )
        return VStack(alignment: .leading, spacing: PVSpacing.space2) {
            HStack(spacing: PVSpacing.space4) {
                Text(verbatim: "\(index + 1)")
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textFaint)
                    .frame(width: 22, alignment: .trailing)
                PVInput(
                    text: partValueBinding(index),
                    size: .sm,
                    isInvalid: draft.partValueError(at: index) != nil,
                    focus: partValueHandle(at: index, id: part.id)
                )
                .environment(\.pvFieldLabel, L10n.NameValue.partValueLabel)
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).part.\(index).value")
                PVSelect(
                    selection: partTypeBinding(index),
                    options: typeOptions,
                    size: .sm,
                    menuWidth: 190,
                    fillsWidth: true,
                    accessibilityLabel: L10n.NameValue.partTypeLabel,
                    accessibilityIdentifier: "\(accessibilityIdentifierPrefix).part.\(index).type",
                    focus: PVFieldFocus($partFocus, equals: .type(part.id))
                )
                .frame(width: NamePartTypeColumn.width)
                HStack(spacing: 2) {
                    PVIconButton(
                        .sortAscending,
                        label: L10n.NameValue.partMoveUpLabel,
                        accessibilityLabel: L10n.NameValue.partMoveUp(position: index + 1),
                        size: .sm,
                        action: { moveAndAnnounce(at: index, by: -1) }
                    )
                    .keyboardShortcut(moveShortcut(.upArrow, partID: part.id))
                    .disabled(index == 0)
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).part.\(index).moveUp")
                    PVIconButton(
                        .sortDescending,
                        label: L10n.NameValue.partMoveDownLabel,
                        accessibilityLabel: L10n.NameValue.partMoveDown(position: index + 1),
                        size: .sm,
                        action: { moveAndAnnounce(at: index, by: 1) }
                    )
                    .keyboardShortcut(moveShortcut(.downArrow, partID: part.id))
                    .disabled(index == count - 1)
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).part.\(index).moveDown")
                    PVIconButton(
                        .dismiss,
                        label: L10n.NameValue.partRemoveLabel,
                        accessibilityLabel: L10n.NameValue.partRemove(position: index + 1),
                        size: .sm,
                        action: { draft.removePart(id: part.id) }
                    )
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).part.\(index).remove")
                }
                .frame(width: 88)
            }
            if let error = draft.partValueError(at: index) {
                PVErrorText(error, size: .caption)
                    .padding(.leading, 30)
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).part.\(index).error")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: groupLabel))
    }

    /// ⌥↑ and ⌥↓ move the part whose row has the cursor: a key equivalent runs before the field
    /// editor, so only that row's buttons carry one. With the cursor in the Form field or no part
    /// there is none, and the key is the system's own.
    private func moveShortcut(_ key: KeyEquivalent, partID: UUID) -> KeyboardShortcut? {
        partFocus?.partID == partID ? KeyboardShortcut(key, modifiers: .option) : nil
    }

    private var storedAsSection: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(L10n.NameValue.storedAs)
                .pvMicroCaps()
                .foregroundStyle(PVColor.textMuted)
            VStack(alignment: .leading, spacing: PVSpacing.space3) {
                storedLine(label: "form", value: draft.storedFormLine, emphasis: true)
                storedLine(label: "parts", value: draft.storedPartsLine, emphasis: false)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(PVColor.surfaceSunken)
        .clipShape(RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous)
                .stroke(PVColor.borderSubtle, lineWidth: 1)
        )
        .accessibilityIdentifier("\(accessibilityIdentifierPrefix).storedAs")
    }

    private func storedLine(label: String, value: String, emphasis: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3) {
            Text(verbatim: label)
                .font(PVFont.mono(size: PVTypeScale.caption))
                .foregroundStyle(emphasis ? PVColor.textPrimary : PVColor.textMuted)
            Text(verbatim: value)
                .font(PVFont.mono(size: PVTypeScale.caption))
                .foregroundStyle(emphasis ? PVColor.textPrimary : PVColor.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var formBinding: Binding<String> {
        Binding(
            get: { draft.form },
            set: { next in
                draft.form = next
                draft.formTouched = true
            }
        )
    }

    private func partValueBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: { draft.parts.indices.contains(index) ? draft.parts[index].value : "" },
            set: { next in
                guard draft.parts.indices.contains(index) else { return }
                let id = draft.parts[index].id
                var nextDraft = draft
                nextDraft.setPartValue(id: id, value: next)
                draft = nextDraft
            }
        )
    }

    private func partTypeBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: { draft.parts.indices.contains(index) ? draft.parts[index].type : "" },
            set: { next in
                guard draft.parts.indices.contains(index) else { return }
                let id = draft.parts[index].id
                var nextDraft = draft
                nextDraft.setPartType(id: id, type: next)
                draft = nextDraft
            }
        )
    }

    // MARK: Tab step

    /// Form's handle: the host's, else the form's own, with the form's Tab step (`tabFromForm`).
    private var formHandle: PVFieldFocus {
        let own = formFocus ?? PVFieldFocus($partFocus, equals: .form)
        return own.replacingNeighbours(next: claim(Self.tabFromForm(draft)), previous: own.previous)
    }

    /// A part value's handle; the first part's Shift-Tab returns to Form.
    private func partValueHandle(at index: Int, id: UUID) -> PVFieldFocus {
        PVFieldFocus($partFocus, equals: .value(id))
            .replacingNeighbours(next: nil, previous: claim(Self.backTabFromPartValue(at: index)))
    }

    private func claim(_ step: TabStep?) -> (@MainActor () -> Void)? {
        step.map { step in { take(step) } }
    }

    /// Resolved when the key is pressed, so Split reads the draft as it is then.
    private func take(_ step: TabStep) {
        switch step {
        case .split:
            splitFromForm()
            splitAskedFromTab = pendingSplit != nil
        case .firstPart:
            claimFirstPart()
        case .form:
            FocusClaim.claim(formHandle)
        }
    }

    private func fillEmptyPartsFromForm() {
        var next = draft
        next.fillEmptyPartsFromForm()
        draft = next
    }

    private func splitFromForm() {
        var next = draft
        switch next.splitFromForm() {
        case .none:
            break
        case .applied:
            draft = next
            claimFirstPart()
        case .needsConfirm(let parts):
            pendingSplit = PendingNameSplit(parts: parts)
        }
    }

    private func applyPendingSplit() {
        guard let pending = pendingSplit else { return }
        var next = draft
        next.applySplit(pending.parts)
        draft = next
        splitAskedFromTab = false
        pendingSplit = nil
        claimFirstPart()
    }

    /// Split puts the cursor in the first part it made.
    private func claimFirstPart() {
        if let first = draft.parts.first { FocusClaim.claim($partFocus, .value(first.id)) }
    }

    private func splitConfirmDetail(_ pending: PendingNameSplit) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space3) {
            Text(L10n.NameValue.splitConfirmPending)
                .pvMicroCaps()
                .foregroundStyle(PVColor.textMuted)
            VStack(alignment: .leading, spacing: PVSpacing.space2) {
                ForEach(Array(pending.parts.enumerated()), id: \.element.id) { index, part in
                    HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space5) {
                        Text(verbatim: "\(index + 1)")
                            .font(PVFont.mono(size: PVTypeScale.micro))
                            .foregroundStyle(PVColor.textFaint)
                            .frame(width: 22, alignment: .trailing)
                        Text(NamePartType.label(forRaw: part.type))
                            .font(PVFont.body(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textMuted)
                        Text(verbatim: part.value)
                            .font(PVFont.body(size: PVTypeScale.bodySmall))
                            .foregroundStyle(PVColor.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PVColor.surfaceSunken)
            .clipShape(RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous)
                    .stroke(PVColor.borderSubtle, lineWidth: 1)
            )
        }
    }

    private func moveAndAnnounce(at index: Int, by delta: Int) {
        draft.movePart(at: index, by: delta)
        let dest = index + delta
        guard draft.parts.indices.contains(dest) else { return }
        let message = L10n.NameValue.partMoved(position: dest + 1, of: draft.parts.count)
        AccessibilityAnnouncement.post(message)
    }
}

/// A field of the form that holds the cursor: Form (when the host gives no handle), or a part's
/// value or type.
private enum NamePartFocus: Hashable {
    case form
    case value(UUID)
    case type(UUID)

    var partID: UUID? {
        switch self {
        case .form: nil
        case .value(let id), .type(let id): id
        }
    }
}

/// Snapshot of the parts Split would write, so the confirm stays filled while it dismisses.
private struct PendingNameSplit: Identifiable {
    let id = UUID()
    let parts: [NameValueDraft.Part]
}

/// Closed part-type select, wide enough for the longest label and stable across selections.
private enum NamePartTypeColumn {
    @MainActor
    static var width: CGFloat {
        let font = PVFont.nsBody(size: PVTypeScale.caption)
        let longest = NamePartType.selectOptions
            .map { ($0.label as NSString).size(withAttributes: [.font: font]).width }
            .max() ?? 0
        let trailing = PVInputChrome.horizontalInset
            + PVSelectFieldChrome.chevronSize
            + PVInputChrome.iconTextGap
        return ceil(longest + PVInputChrome.horizontalInset + trailing + 2)
    }
}

extension NamePartType {
    /// The part-type picker's options: untyped first, then each registry type.
    static var selectOptions: [PVSelectOption] {
        [PVSelectOption(value: "", label: L10n.string(L10n.NameValue.partTypeNone))]
            + NamePartType.allCases.map {
                PVSelectOption(value: $0.rawValue, label: L10n.string($0.label))
            }
    }
}

extension NameValueEditorForm {
    /// Where the form's own Tab step goes. The parts are not on the page until Split makes them,
    /// so the key loop cannot reach them from Form; the form takes Tab there itself.
    enum TabStep: Equatable {
        /// Run Split's own action: it makes the parts and moves to the first, or asks first.
        case split
        case firstPart
        case form
    }

    /// Tab from Form: Split when it has parts to make, else the first part; nil leaves the key to the key loop.
    static func tabFromForm(_ draft: NameValueDraft) -> TabStep? {
        if draft.canSplitForm { return .split }
        return draft.parts.isEmpty ? nil : .firstPart
    }

    /// Shift-Tab from a part's value: the first part's returns to Form; the others are the key loop's.
    static func backTabFromPartValue(at index: Int) -> TabStep? {
        index == 0 ? .form : nil
    }
}
