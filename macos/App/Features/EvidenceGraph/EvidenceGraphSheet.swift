import Foundation

/// The card sheet the Evidence graph shows, if any. Each case carries the state its
/// dialog edits, so closing the sheet drops it. A shared flow that owns its own
/// state and presenter (`DeleteImpactFlow`, `UnpromoteFlow`) is not a case.
enum EvidenceGraphSheet: Equatable {
    /// What kind of card an edit sheet opened on.
    enum CardKind: Equatable {
        case primary(EvidencePrimaryKind)
        case bridge(EvidenceBridgeKind)
    }

    /// The form's fields, in Tab order.
    enum Field: Hashable {
        case label
        case description
    }

    /// Place armed for `kind`: the card the click would make, at its cell.
    case create(EvidencePrimaryKind, at: CatalogGridCell, form: EvidenceGraphCardForm)
    /// Edit label and description of one card.
    case edit(subjectID: String, kind: CardKind, form: EvidenceGraphCardForm)

    /// A term added to the Property the open row chose, over the card's row.
    case newTerm(ObservationNewTermDraft)

    /// The name, date or picture of the open row, edited in a sheet. The case holds only what was fixed when
    /// the sheet opened: the value being edited is the open row's draft, the one owner of it, and
    /// ``RowState`` is what the sheet reads of it.
    case rowValue(EvidenceCardValueSheet)

    /// A saved row, a picture or a connection's sentence being moved to another Citation, over its card.
    case moveRow(EvidenceMoveDraft)

    /// What the open row's draft says of a ``rowValue`` sheet: whether it holds typed work, whether
    /// Save is open and whether its write runs. The model reads them from the controller.
    struct RowState: Equatable {
        var isDirty = false
        var canConfirm = false
        var isRunning = false
    }

    /// The term draft a New term sheet edits; nil on any other sheet. A set of nil changes nothing.
    var newTermDraft: ObservationNewTermDraft? {
        get {
            if case .newTerm(let draft) = self { return draft }
            return nil
        }
        set {
            guard let draft = newValue, case .newTerm = self else { return }
            self = .newTerm(draft)
        }
    }

    /// The move draft a Move to Citation sheet edits; nil on any other sheet. A set of nil changes nothing.
    var moveDraft: EvidenceMoveDraft? {
        get {
            if case .moveRow(let draft) = self { return draft }
            return nil
        }
        set {
            guard let draft = newValue, case .moveRow = self else { return }
            self = .moveRow(draft)
        }
    }

    /// What a value sheet was opened with; nil on any other sheet.
    var rowValue: EvidenceCardValueSheet? {
        if case .rowValue(let sheet) = self { return sheet }
        return nil
    }

    /// The form the dialog edits. Views bind through it; a set of nil changes nothing.
    var form: EvidenceGraphCardForm? {
        get {
            switch self {
            case .create(_, _, let form), .edit(_, _, let form): form
            case .newTerm, .rowValue, .moveRow: nil
            }
        }
        set {
            guard let form = newValue else { return }
            switch self {
            case .create(let kind, let cell, _): self = .create(kind, at: cell, form: form)
            case .edit(let subjectID, let kind, _): self = .edit(subjectID: subjectID, kind: kind, form: form)
            case .newTerm, .rowValue, .moveRow: break
            }
        }
    }

    var editingSubjectID: String? {
        if case .edit(let subjectID, _, _) = self { return subjectID }
        return nil
    }

    /// The kind whose badge the form shows. None for a bridge.
    var badgeKind: EvidencePrimaryKind? {
        switch self {
        case .create(let kind, _, _): kind
        case .edit(_, .primary(let kind), _): kind
        case .edit(_, .bridge, _), .newTerm, .rowValue, .moveRow: nil
        }
    }

    var isBridge: Bool {
        if case .edit(_, .bridge, _) = self { return true }
        return false
    }

    /// The fields of a card that carries its own label, in Tab order.
    static let primaryFields: [Field] = [.label, .description]

    /// A bridge keeps its stored label: its sheet edits the description alone.
    var fields: [Field] {
        isBridge ? [.description] : Self.primaryFields
    }

    /// Save is open unless a primary card's label is blank; a New term sheet follows its own draft
    /// and a value sheet the open row's state.
    func canConfirm(row: RowState) -> Bool {
        if case .newTerm(let draft) = self { return draft.canConfirm }
        if case .rowValue = self { return row.canConfirm }
        if case .moveRow(let draft) = self { return draft.canConfirm }
        guard fields.contains(.label) else { return true }
        return form?.draft.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    /// What the dialog reads while no sheet is open.
    static let noSheetTitle = EvidencePrimaryKind.person.descriptor.copy.graphAddTitle
    static let noSheetConfirmLabel = L10n.EvidenceGraph.createConfirm
    static let noSheetIdentifierPrefix = createIdentifierPrefix
    private static let createIdentifierPrefix = "evidenceGraph.create"
    static let noSheetCopy = PVFormDialogCopy(
        title: noSheetTitle, confirm: noSheetConfirmLabel, cancel: L10n.EvidenceGraph.createCancel
    )

    /// The dialog's width: the picture sheet is 720 pt, 1120 at Wide, for the page it shows; a name or
    /// date sheet 520 pt, as the date dialog is; the Move sheet 480 pt at either width; the others the kit's default.
    func width(widthClass: PVWidthClass) -> CGFloat {
        if case .moveRow = self { return 480 }
        guard case .rowValue(let sheet) = self else { return PVFormDialog.defaultWidth }
        guard sheet.kind == .depiction else { return 520 }
        switch widthClass {
        case .regular: return 720
        case .wide: return 1120
        }
    }

    /// The dialog's words. A New term sheet names its Property and a value sheet its Property and
    /// its Subject, which `labels` gives from their ids (empty for one that has gone, or a nil Subject).
    func copy(labels: (_ propertyID: String, _ subjectID: String?) -> (property: String, subject: String))
        -> PVFormDialogCopy
    {
        switch self {
        case .create(let kind, _, _):
            PVFormDialogCopy(
                title: kind.descriptor.copy.graphAddTitle, confirm: L10n.EvidenceGraph.createConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        case .edit(_, .primary(let kind), _):
            PVFormDialogCopy(
                title: kind.descriptor.copy.graphEditTitle, confirm: L10n.EvidenceGraph.editConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        case .edit(_, .bridge(let kind), _):
            PVFormDialogCopy(
                title: kind.descriptor.copy.editTitle, confirm: L10n.EvidenceGraph.editConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        case .newTerm(let draft):
            PVFormDialogCopy(
                verbatimTitle: L10n.EvidenceGraph.newTermTitle(property: labels(draft.propertyID, nil).property),
                verbatimSubtitle: nil,
                confirm: L10n.EvidenceGraph.newTermConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        case .rowValue(let sheet):
            Self.rowValueCopy(sheet, labels: labels)
        case .moveRow(let draft):
            PVFormDialogCopy(
                title: L10n.EvidenceGraph.moveTitle,
                verbatimSubtitle: draft.subtitle,
                confirm: L10n.EvidenceGraph.moveConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        }
    }

    /// A value sheet's title is its Property and its subtitle its Subject.
    private static func rowValueCopy(
        _ sheet: EvidenceCardValueSheet,
        labels: (_ propertyID: String, _ subjectID: String?) -> (property: String, subject: String)
    ) -> PVFormDialogCopy {
        let named = labels(sheet.propertyID, sheet.target.subjectID)
        return PVFormDialogCopy(
            verbatimTitle: named.property,
            verbatimSubtitle: named.subject,
            confirm: L10n.EvidenceGraph.editConfirm,
            cancel: L10n.EvidenceGraph.createCancel
        )
    }

    /// Whether the sheet's write is running: a card sheet follows the graph model's save, a New term
    /// sheet its own draft's, a value sheet the open row's.
    func isRunning(modelSaving: Bool, row: RowState) -> Bool {
        switch self {
        case .newTerm(let draft): draft.isSaving
        case .rowValue: row.isRunning
        case .moveRow(let draft): draft.isSaving
        case .create, .edit: modelSaving
        }
    }

    /// Whether the sheet holds typed work: a card form off its baseline, a term draft off blank, a
    /// value sheet's row off what is saved (`row`).
    func isDirty(row: RowState) -> Bool {
        switch self {
        case .create(_, _, let form), .edit(_, _, let form): form.isDirty
        case .newTerm(let draft): draft.isDirty
        case .rowValue: row.isDirty
        case .moveRow: false
        }
    }

    var identifierPrefix: String {
        if case .newTerm = self { return "evidenceGraph.newTerm" }
        if case .rowValue = self { return "evidenceGraph.rowValue" }
        if case .moveRow = self { return "evidenceGraph.moveRow" }
        return editingSubjectID != nil ? "evidenceGraph.edit" : Self.createIdentifierPrefix
    }
}

/// One card sheet's draft, with the baseline it opened on and its errors.
struct EvidenceGraphCardForm: Equatable {
    var draft: EvidenceGraphModel.CreateDraft
    /// What the sheet opened with: the default label, or the card as it was.
    let baseline: EvidenceGraphModel.CreateDraft
    var labelError: String?
    /// The write's error.
    var saveError: String?

    /// A sheet opened on `draft`, which is its baseline.
    init(draft: EvidenceGraphModel.CreateDraft) {
        self.draft = draft
        baseline = draft
    }

    /// Differs from the baseline. An untouched sheet is clean.
    var isDirty: Bool { draft != baseline }
}
