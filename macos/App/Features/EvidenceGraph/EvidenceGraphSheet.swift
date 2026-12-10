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

    /// The form the dialog edits. Views bind through it; a set of nil changes nothing.
    var form: EvidenceGraphCardForm? {
        get {
            switch self {
            case .create(_, _, let form), .edit(_, _, let form): form
            case .newTerm: nil
            }
        }
        set {
            guard let form = newValue else { return }
            switch self {
            case .create(let kind, let cell, _): self = .create(kind, at: cell, form: form)
            case .edit(let subjectID, let kind, _): self = .edit(subjectID: subjectID, kind: kind, form: form)
            case .newTerm: break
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
        case .edit(_, .bridge, _), .newTerm: nil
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

    /// Save is open unless a primary card's label is blank.
    var canConfirm: Bool {
        if case .newTerm(let draft) = self { return draft.canConfirm }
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

    /// The dialog's words. A New term sheet names its Property, which `propertyLabel` gives for its draft.
    func copy(propertyLabel: (ObservationNewTermDraft) -> String) -> PVFormDialogCopy {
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
                verbatimTitle: L10n.EvidenceGraph.newTermTitle(property: propertyLabel(draft)),
                verbatimSubtitle: nil,
                confirm: L10n.EvidenceGraph.newTermConfirm,
                cancel: L10n.EvidenceGraph.createCancel
            )
        }
    }

    /// Whether the sheet's write is running: a card sheet follows the graph model's save, a New term
    /// sheet its own draft's.
    func isRunning(modelSaving: Bool) -> Bool {
        if case .newTerm(let draft) = self { return draft.isSaving }
        return modelSaving
    }

    /// Whether the sheet holds typed work: a card form off its baseline, a term draft off blank.
    var isDirty: Bool {
        switch self {
        case .create(_, _, let form), .edit(_, _, let form): form.isDirty
        case .newTerm(let draft): draft.isDirty
        }
    }

    var identifierPrefix: String {
        if case .newTerm = self { return "evidenceGraph.newTerm" }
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
