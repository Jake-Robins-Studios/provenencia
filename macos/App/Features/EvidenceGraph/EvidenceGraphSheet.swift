import Foundation

/// The card sheet the Evidence graph shows, if any. Each case carries the state its
/// dialog edits, so closing the sheet drops it. A shared flow that owns its own
/// state and presenter (`DeleteImpactFlow`, `UnpromoteFlow`) is not a case.
enum EvidenceGraphSheet: Equatable {
    /// The form's fields, in Tab order.
    enum Field: Hashable {
        case label
        case description
    }

    /// Place armed for `kind`: the card the click would make, at its cell.
    case create(EvidencePrimaryKind, at: CatalogGridCell, form: EvidenceGraphCardForm)
    /// Edit label and description of one primary card.
    case edit(subjectID: String, kind: EvidencePrimaryKind, form: EvidenceGraphCardForm)

    /// A term added to the Property the open row chose, over the card's row.
    case newTerm(ObservationNewTermDraft)

    /// The name, date or picture of the open row, edited in a sheet. The case holds only what was fixed when
    /// the sheet opened: the value being edited is the open row's draft, the one owner of it, and
    /// ``RowState`` is what the sheet reads of it.
    case rowValue(EvidenceCardValueSheet)

    /// A saved row, a picture or a connection's sentence being moved to another Citation, over its card.
    case moveRow(EvidenceMoveDraft)

    /// Two picked cards connected on the selected Citation, asked for the term the rule needs, or a saved
    /// connection's term changed.
    case connect(EvidenceConnectDraft)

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

    /// The connect draft a Connect sheet edits; nil on any other sheet. A set of nil changes nothing.
    var connectDraft: EvidenceConnectDraft? {
        get {
            if case .connect(let draft) = self { return draft }
            return nil
        }
        set {
            guard let draft = newValue, case .connect = self else { return }
            self = .connect(draft)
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
            case .newTerm, .rowValue, .moveRow, .connect: nil
            }
        }
        set {
            guard let form = newValue else { return }
            switch self {
            case .create(let kind, let cell, _): self = .create(kind, at: cell, form: form)
            case .edit(let subjectID, let kind, _): self = .edit(subjectID: subjectID, kind: kind, form: form)
            case .newTerm, .rowValue, .moveRow, .connect: break
            }
        }
    }

    var editingSubjectID: String? {
        if case .edit(let subjectID, _, _) = self { return subjectID }
        return nil
    }

    /// The kind whose badge the form shows; none on a sheet that is not a card form.
    var badgeKind: EvidencePrimaryKind? {
        switch self {
        case .create(let kind, _, _), .edit(_, let kind, _): kind
        case .newTerm, .rowValue, .moveRow, .connect: nil
        }
    }

    /// The fields of a card form, in Tab order.
    static let primaryFields: [Field] = [.label, .description]

    /// Save is open unless a card form's label is blank; a New term sheet follows its own draft, a value
    /// sheet the open row's state, a Move or Connect sheet their own.
    func canConfirm(row: RowState) -> Bool {
        switch self {
        case .create(_, _, let form), .edit(_, _, let form):
            form.draft.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        case .newTerm(let draft): draft.canConfirm
        case .rowValue: row.canConfirm
        case .moveRow(let draft): draft.canConfirm
        case .connect(let draft): draft.canConfirm
        }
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
    /// date sheet 520 pt, as the date dialog is; the Move sheet 480 pt and the Connect sheet 440 pt at
    /// either width; the others the kit's default.
    func width(widthClass: PVWidthClass) -> CGFloat {
        switch self {
        case .connect: return 440
        case .moveRow: return 480
        case .rowValue(let sheet):
            guard sheet.kind == .depiction else { return 520 }
            switch widthClass {
            case .regular: return 720
            case .wide: return 1120
            }
        case .create, .edit, .newTerm: return PVFormDialog.defaultWidth
        }
    }

    /// The dialog's words. A New term sheet names its Property and a value sheet its Property and
    /// its Subject, which `labels` gives from their ids (empty for one that has gone, or a nil Subject).
    /// A Connect sheet's subtitle is the sentence its connection would read, which `sentence` gives from
    /// its draft (empty for a kind with none).
    func copy(
        labels: (_ propertyID: String, _ subjectID: String?) -> (property: String, subject: String),
        sentence: (EvidenceConnectDraft) -> String = { _ in "" }
    ) -> PVFormDialogCopy {
        switch self {
        case .create(let kind, _, _):
            PVFormDialogCopy(
                title: kind.descriptor.copy.graphAddTitle, confirm: L10n.EvidenceGraph.createConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        case .edit(_, let kind, _):
            PVFormDialogCopy(
                title: kind.descriptor.copy.graphEditTitle, confirm: L10n.EvidenceGraph.editConfirm,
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
        case .connect(let draft):
            Self.connectCopy(draft, sentence: sentence(draft))
        }
    }

    /// A Connect sheet's words: "New connection" or "Edit connection" over the sentence it would read.
    private static func connectCopy(_ draft: EvidenceConnectDraft, sentence: String) -> PVFormDialogCopy {
        let isNew = draft.mode == .new
        return PVFormDialogCopy(
            title: isNew ? L10n.EvidenceGraph.connectNewTitle : L10n.EvidenceGraph.connectEditTitle,
            verbatimSubtitle: sentence.isEmpty ? nil : sentence,
            confirm: isNew ? L10n.EvidenceGraph.connectConfirm : L10n.EvidenceGraph.editConfirm,
            cancel: L10n.EvidenceGraph.createCancel
        )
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
        case .connect(let draft): draft.isSaving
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
        case .connect(let draft): draft.isDirty
        }
    }

    var identifierPrefix: String {
        switch self {
        case .newTerm: "evidenceGraph.newTerm"
        case .rowValue: "evidenceGraph.rowValue"
        case .moveRow: "evidenceGraph.moveRow"
        case .connect: "evidenceGraph.connect"
        case .edit: "evidenceGraph.edit"
        case .create: Self.createIdentifierPrefix
        }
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
