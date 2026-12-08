import Foundation

/// Why an Observation entry cannot be saved, as the rule that refused it
/// knows it. Each host words it: `message` is the composer dialogs' wording.
enum ObservationEntryRefusal: Error, Equatable {
    case missingProperty
    case subjectRequired
    case value(ObservationValueInput.Failure)
    case refusedPair
    case termNotChosen

    var message: String {
        switch self {
        case .missingProperty:
            return L10n.string(L10n.CitationComposer.missingPropertyError)
        case .subjectRequired:
            return L10n.string(L10n.CitationComposer.subjectRequiredError)
        case .value(let failure):
            return ObservationValueInput.message(for: failure)
        case .refusedPair:
            return L10n.string(L10n.CitationComposer.refusedPairBody)
        case .termNotChosen:
            return L10n.string(L10n.CitationComposer.connectionTermNotChosen)
        }
    }
}
