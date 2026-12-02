import CoreGraphics
import Foundation

/// One authoring box: a property observation or a bridge, never both.
enum CitationAuthoring: Equatable {
    case rest
    case property(CitationPropertyDraft)
    case bridge(CitationBridgeDraft)

    var holdsLeave: Bool {
        switch self {
        case .rest: false
        case .property(let draft): draft.holdsLeave
        case .bridge(let draft): draft.holdsLeave
        }
    }

    var isSaving: Bool {
        switch self {
        case .rest: false
        case .property(let draft): draft.isSaving
        case .bridge(let draft): draft.isSaving
        }
    }
}

enum CitationAuthoringFocus: Hashable {
    case subject, property, value, endA, endB, term
}

/// The draft after a combo has written its choice. Field order reads this,
/// not a guess about what was on screen before the keystroke.
struct CitationAuthoringDraftAfterCommit: Equatable {
    var bridgeHasTerm = false
    /// False when the value area has no control to land on (a depiction's
    /// Draw button while it is disabled), so Tab goes on to the footer.
    var propertyValueTakesFocus = true
}

/// Field order for the observation dialogs. The combo reports the commit;
/// a forward Tab always moves to `next` when there is one.
enum CitationAuthoringNavigation {
    /// A real choice. The "create a subject" row opens another dialog instead.
    static func shouldAdvance(_ committed: String) -> Bool {
        let trimmed = committed.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && !trimmed.hasPrefix(CitationComposerModel.newSubjectPrefix)
    }

    /// Nil is the last stop: the value is filled in place, or the bridge has no term.
    /// `draftAfterCommit` is the draft once this choice is written.
    static func next(
        after field: CitationAuthoringFocus,
        draftAfterCommit: CitationAuthoringDraftAfterCommit = CitationAuthoringDraftAfterCommit()
    ) -> CitationAuthoringFocus? {
        switch field {
        case .subject: .property
        case .property: draftAfterCommit.propertyValueTakesFocus ? .value : nil
        case .endA: .endB
        case .endB: draftAfterCommit.bridgeHasTerm ? .term : nil
        case .value, .term: nil
        }
    }

    /// Where a forward Tab goes after the choice is written. Click and Return
    /// stay on the field that committed. Nil lets Tab continue to the footer.
    static func tabDestination(
        from field: CitationAuthoringFocus,
        committed: String,
        via: PVComboCommitVia,
        draftAfterCommit: CitationAuthoringDraftAfterCommit
    ) -> CitationAuthoringFocus? {
        guard via == .tab, shouldAdvance(committed) else { return nil }
        return next(after: field, draftAfterCommit: draftAfterCommit)
    }

    /// A run of likenesses is one face per person, so a depiction opens on the person.
    static func initialPropertyFocus(
        subjectID: String,
        propertyID: String = "",
        isDepiction: Bool = false
    ) -> CitationAuthoringFocus {
        if subjectID.isEmpty { return .subject }
        if propertyID.isEmpty { return .property }
        return isDepiction ? .subject : .property
    }

    /// Property focus for a draft's values; the one place the depiction rule lives.
    static func initialPropertyFocus(
        values: ObservationRowValues,
        vocabulary: CitationComposerVocabulary
    ) -> CitationAuthoringFocus {
        initialPropertyFocus(
            subjectID: values.subjectID,
            propertyID: values.propertyID,
            isDepiction: vocabulary.isDepiction(propertyID: values.propertyID)
        )
    }

    static func initialBridgeFocus(endA: String, endB: String, hasTermField: Bool, termID: String) -> CitationAuthoringFocus {
        if hasTermField, termID.isEmpty { return .term }
        if endA.isEmpty { return .endA }
        if endB.isEmpty { return .endB }
        return hasTermField ? .term : .endB
    }
}

enum CitationBridgeOrigin: Equatable {
    case blank, graph, duplicate
}

enum CitationSubjectField: Equatable {
    case propertySubject, bridgeEndA, bridgeEndB
}

struct CitationPropertyDraft: Equatable {
    var values = ObservationRowValues()
    var baseline = ObservationRowValues()
    var isSaving = false
    var error: String?
    var note: String?
    var isDuplicate = false

    var holdsLeave: Bool { isDuplicate || values != baseline }
}

struct CitationBridgeDraft: Equatable {
    var endA = ""
    var endB = ""
    var termID = ""
    var baselineEndA = ""
    var baselineEndB = ""
    var baselineTermID = ""
    var isSaving = false
    var error: String?
    var note: String?
    var origin: CitationBridgeOrigin = .blank

    var holdsLeave: Bool {
        origin != .blank
            || endA != baselineEndA
            || endB != baselineEndB
            || termID != baselineTermID
    }
}

struct CitationEditSession: Equatable {
    enum Kind: Equatable {
        case property(values: ObservationRowValues, persistedID: String, persistedRef: String)
        case bridge(
            endA: String,
            endB: String,
            termID: String,
            bridgeID: String,
            bridgeRef: String,
            baselineTermID: String
        )
    }

    var kind: Kind
    var isSaving = false
    var error: String?

    var propertyBaseline = ObservationRowValues()
    /// Subject whose line opened the sheet, so the subtitle can name that end.
    var openedFromSubjectID = ""

    var isDirty: Bool {
        switch kind {
        case .property(let values, _, _):
            return values != propertyBaseline
        case .bridge(_, _, let termID, _, _, let baselineTermID):
            return termID != baselineTermID
        }
    }
}

enum CitationPair: Equatable {
    case incomplete(String)
    case refused(title: String, message: String)
    case ready(CitationReadyBridge)
}

struct CitationReadyBridge: Equatable {
    var rule: CatalogConnectRule
    var termProperty: CatalogProperty?
    var endATitle: String
    var endBTitle: String
    var canSwap: Bool
    var reading: String?
    var kindLabel: String
    var pairHint: String
    var markKey: PVMarkKey
}

enum CitationPreview: Equatable {
    case text(String)
    case empty
}

struct CitationSavedLine: Identifiable, Equatable {
    var id: String
    var sortKey: String
    var subjectID: String
    var observationID: String?
    var bridgeID: String?
    /// Property name, or the short phrase read from this subject ("Parent of", "Son in", "At").
    var label: String
    /// The value, or the other subject's name.
    var valueText: String
    /// Whole numbers and dates use the mono face.
    var mono: Bool
    var body: String
    var negative: Bool
    var markKey: PVMarkKey?
    /// `objects/…` path of a saved depiction's image; nil for every other line.
    var imageRelPath: String? = nil

    /// Label and value as one phrase, the way a duplicate note names the copied line.
    var phrase: String {
        [label, valueText]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

struct CitationSubjectGroup: Identifiable, Equatable {
    var subjectID: String
    var name: String
    var ref: String
    var typeKey: String
    var lines: [CitationSavedLine]
    var id: String { subjectID }
}

/// The composer's words for one product term: the two end titles, the term
/// combo's word, and the far end's saved-line label.
struct CitationBridgeTermWording: Sendable {
    var fromEnd: LocalizedStringResource
    var toEnd: LocalizedStringResource
    var comboWord: LocalizedStringResource
    var farEnd: LocalizedStringResource

    static let placePartOf = CitationBridgeTermWording(
        fromEnd: L10n.CitationComposer.partEnd,
        toEnd: L10n.CitationComposer.wholeEnd,
        comboWord: L10n.CitationComposer.placeTermPartOf,
        farEnd: L10n.CitationComposer.containsWord
    )

    static let placeSucceededBy = CitationBridgeTermWording(
        fromEnd: L10n.CitationComposer.earlierPlace,
        toEnd: L10n.CitationComposer.laterPlace,
        comboWord: L10n.CitationComposer.placeTermSucceededBy,
        farEnd: L10n.CitationComposer.succeededWord
    )
}

enum CitationComposerAuthoring {
    static func preview(transcription: String, description: String) -> CitationPreview {
        let transcription = collapsed(transcription)
        if !transcription.isEmpty { return .text(transcription) }
        let description = collapsed(description)
        if !description.isEmpty { return .text(description) }
        return .empty
    }

    static func stepperOrder(_ listed: [CatalogListedCitation]) -> [CatalogListedCitation] {
        // Decode each locator once, not once per comparison.
        listed
            .map { (position: position(of: $0.citation), listed: $0) }
            .sorted { lhs, rhs in
                let a = lhs.position
                let b = rhs.position
                if a.page != b.page { return a.page < b.page }
                if a.top != b.top { return a.top < b.top }
                return a.ref.localizedStandardCompare(b.ref) == .orderedAscending
            }
            .map(\.listed)
    }

    static func resolvePair(
        endA: String,
        endB: String,
        termID: String,
        vocabulary: CitationComposerVocabulary
    ) -> CitationPair {
        if endA.isEmpty || endB.isEmpty {
            let hint = endA.isEmpty && endB.isEmpty
                ? L10n.string(L10n.CitationComposer.pairPickBoth)
                : L10n.string(L10n.CitationComposer.pairPickSecond)
            return .incomplete(hint)
        }
        if endA == endB {
            return .refused(
                title: L10n.string(L10n.CitationComposer.sameSubjectTitle),
                message: L10n.string(L10n.CitationComposer.sameSubjectBody)
            )
        }
        guard let subjectA = vocabulary.subjectsByID[endA],
              let subjectB = vocabulary.subjectsByID[endB]
        else {
            return .incomplete(L10n.string(L10n.CitationComposer.pairPickBoth))
        }
        guard let rule = vocabulary.connectRules.first(where: {
            $0.fromTypeKey == subjectA.typeKey && $0.toTypeKey == subjectB.typeKey
        }) else {
            return .refused(
                title: L10n.string(L10n.CitationComposer.refusedPairTitle),
                message: L10n.string(L10n.CitationComposer.refusedPairBody)
            )
        }
        if rule.refuse {
            return refusedCopy(rule: rule, subjectA: subjectA, subjectB: subjectB)
        }
        let termProperty = termProperty(for: rule, vocabulary: vocabulary)
        return .ready(
            readyBridge(
                subjectA: subjectA,
                subjectB: subjectB,
                rule: rule,
                termID: termID,
                termProperty: termProperty,
                vocabulary: vocabulary
            )
        )
    }

    static func groups(
        observations: [ObservationRow],
        connections: [ConnectionRow],
        vocabulary: CitationComposerVocabulary,
        nameOrders: NameFormatOrders = NameFormatOrders()
    ) -> [CitationSubjectGroup] {
        var lines: [CitationSavedLine] = []
        for row in observations {
            guard let saved = row.saved, !saved.subjectID.isEmpty else { continue }
            let persistedID = saved.id
            let property = vocabulary.property(id: saved.propertyID)
            let valueText = ObservationValueDisplay.string(for: saved, orders: nameOrders)
            let label = property?.label ?? ""
            let mono = property?.valueType == PropertyValueType.integer.rawValue
                || property?.valueType == PropertyValueType.date.rawValue
            lines.append(
                CitationSavedLine(
                    id: "obs:\(persistedID)",
                    sortKey: persistedID,
                    subjectID: saved.subjectID,
                    observationID: persistedID,
                    bridgeID: nil,
                    label: label,
                    valueText: valueText,
                    mono: mono,
                    body: [label, valueText].filter { !$0.isEmpty }.joined(separator: " "),
                    negative: saved.polarity == ObservationPolarity.negative.rawValue,
                    markKey: nil,
                    imageRelPath: saved.depiction?.imageRelPath.isEmpty == false
                        ? saved.depiction?.imageRelPath
                        : nil
                )
            )
        }
        for connection in connections where !connection.isPending {
            guard let bridgeID = connection.bridgeID, !bridgeID.isEmpty else { continue }
            let rule = CatalogConnectRule.bridge(connection.bridgeTypeKey, in: vocabulary.connectRules)
            let termProperty = connection.termProperty
            for subjectID in [connection.fromSubjectID, connection.toSubjectID] where !subjectID.isEmpty {
                guard let viewer = vocabulary.subjectsByID[subjectID] else { continue }
                let otherID = subjectID == connection.fromSubjectID
                    ? connection.toSubjectID
                    : connection.fromSubjectID
                guard let other = vocabulary.subjectsByID[otherID] else { continue }
                let from = vocabulary.subjectsByID[connection.fromSubjectID]
                let to = vocabulary.subjectsByID[connection.toSubjectID]
                let phrase: (label: String, value: String)
                if let rule, let from, let to {
                    let ends = BridgeEnds(from: from, to: to, rule: rule)
                    let context = BridgeTermContext(
                        term: storedTerm(termID: connection.roleTermID, property: termProperty, vocabulary: vocabulary),
                        property: termProperty,
                        vocabulary: vocabulary
                    )
                    phrase = BridgeKindDescriptor.of(bridgeTypeKey: connection.bridgeTypeKey)
                        .composer.listedLine(ends, context, viewer.id == ends.a.id)
                } else {
                    phrase = (L10n.string(L10n.CitationComposer.bridgeKindRelationship), other.label)
                }
                lines.append(
                    CitationSavedLine(
                        id: "bridge:\(bridgeID):\(subjectID)",
                        sortKey: bridgeID,
                        subjectID: subjectID,
                        observationID: nil,
                        bridgeID: bridgeID,
                        label: phrase.label,
                        valueText: phrase.value,
                        mono: false,
                        body: [phrase.label, phrase.value].filter { !$0.isEmpty }.joined(separator: " "),
                        negative: false,
                        markKey: PVMarkKey(subjectTypeKey: connection.bridgeTypeKey) ?? .fallback
                    )
                )
            }
        }
        let subjectIDs = Set(lines.map(\.subjectID))
        var groups: [CitationSubjectGroup] = []
        for subjectID in subjectIDs {
            guard let subject = vocabulary.subjectsByID[subjectID] else { continue }
            let subjectLines = lines
                .filter { $0.subjectID == subjectID }
                .sorted { lhs, rhs in
                    if lhs.sortKey != rhs.sortKey { return lhs.sortKey < rhs.sortKey }
                    return lhs.id < rhs.id
                }
            groups.append(
                CitationSubjectGroup(
                    subjectID: subjectID,
                    name: subject.label,
                    ref: subject.ref,
                    typeKey: subject.typeKey,
                    lines: subjectLines
                )
            )
        }
        return groups.sorted { lhs, rhs in
            let rankA = typeRank(lhs.typeKey)
            let rankB = typeRank(rhs.typeKey)
            if rankA != rankB { return rankA < rankB }
            let firstA = lhs.lines.map(\.sortKey).min() ?? ""
            let firstB = rhs.lines.map(\.sortKey).min() ?? ""
            if firstA != firstB { return firstA < firstB }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    private static func typeRank(_ key: String) -> Int {
        EvidencePrimaryKind(rawValue: key)
            .flatMap { EvidencePrimaryKind.allCases.firstIndex(of: $0) }
            ?? EvidencePrimaryKind.allCases.count
    }

    private static func position(of citation: CatalogCitation) -> (page: Int, top: Double, ref: String) {
        let locator = CitationLocatorDraft.decode(citation.locatorJSON)
        let page = locator.page ?? 0
        let top = locator.region?.points.map(\.y).min().map(Double.init) ?? -1
        return (page, top, citation.ref)
    }

    private static func collapsed(_ text: String) -> String {
        text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " — ")
    }

    private static func termProperty(
        for rule: CatalogConnectRule,
        vocabulary: CitationComposerVocabulary
    ) -> CatalogProperty? {
        guard let key = rule.termPropertyKey else { return nil }
        return vocabulary.property(key: key)
    }

    private static func readyBridge(
        subjectA: CitationComposerModel.GraphSubjectOption,
        subjectB: CitationComposerModel.GraphSubjectOption,
        rule: CatalogConnectRule,
        termID: String,
        termProperty: CatalogProperty?,
        vocabulary: CitationComposerVocabulary
    ) -> CitationReadyBridge {
        let descriptor = BridgeKindDescriptor.of(bridgeTypeKey: rule.bridgeTypeKey)
        let ends = BridgeEnds(from: subjectA, to: subjectB, rule: rule)
        let context = BridgeTermContext(
            term: storedTerm(termID: termID, property: termProperty, vocabulary: vocabulary),
            property: termProperty,
            vocabulary: vocabulary
        )
        var titles = descriptor.composer.endTitles(ends, context)
        // The titles are for the saved order; the first pick reads the title of its own end.
        if ends.a.id != subjectA.id { titles = (titles.b, titles.a, titles.canSwap) }
        return CitationReadyBridge(
            rule: rule,
            termProperty: termProperty,
            endATitle: titles.a,
            endBTitle: titles.b,
            canSwap: titles.canSwap,
            reading: descriptor.composer.readingSentence(ends, context),
            kindLabel: L10n.string(descriptor.copy.composerKind),
            pairHint: descriptor.copy.composerPairHint.map { L10n.string($0) } ?? "",
            markKey: PVMarkKey(subjectTypeKey: rule.bridgeTypeKey) ?? .fallback
        )
    }

    private static func refusedCopy(
        rule: CatalogConnectRule,
        subjectA: CitationComposerModel.GraphSubjectOption,
        subjectB: CitationComposerModel.GraphSubjectOption
    ) -> CitationPair {
        if (subjectA.typeKey == "person" && subjectB.typeKey == "place")
            || (subjectA.typeKey == "place" && subjectB.typeKey == "person")
        {
            let person = subjectA.typeKey == "person" ? subjectA.label : subjectB.label
            let place = subjectA.typeKey == "place" ? subjectA.label : subjectB.label
            return .refused(
                title: L10n.string(L10n.CitationComposer.personPlaceTitle),
                message: L10n.CitationComposer.personPlaceBody(person: person, place: place)
            )
        }
        if subjectA.typeKey == "event", subjectB.typeKey == "event" {
            return .refused(
                title: L10n.string(L10n.CitationComposer.twoEventsTitle),
                message: L10n.string(L10n.CitationComposer.twoEventsBody)
            )
        }
        _ = rule
        return .refused(
            title: L10n.string(L10n.CitationComposer.refusedPairTitle),
            message: L10n.string(L10n.CitationComposer.refusedPairBody)
        )
    }

    private static func storedTerm(
        termID: String,
        property: CatalogProperty?,
        vocabulary: CitationComposerVocabulary
    ) -> CatalogPropertyTerm? {
        guard let property, !termID.isEmpty else { return nil }
        return vocabulary.termsByPropertyID[property.id]?.first { $0.id == termID }
    }

    /// The composer's chrome for a product term, keyed by property and term
    /// key like `L10n.PropertyTerm.resource`. nil: a researcher's term, or a
    /// product term this table does not word.
    static func termWording(propertyKey: String, termKey: String) -> CitationBridgeTermWording? {
        switch (propertyKey, termKey) {
        case (SeededPropertyKey.placeRelationshipType, SeededPlaceRelationshipTypeTerm.partOf): return .placePartOf
        case (SeededPropertyKey.placeRelationshipType, SeededPlaceRelationshipTypeTerm.succeededBy): return .placeSucceededBy
        default: return nil
        }
    }

    static func termWording(_ term: CatalogPropertyTerm?, property: CatalogProperty?) -> CitationBridgeTermWording? {
        guard let termKey = term?.productKey, let propertyKey = property?.key else { return nil }
        return termWording(propertyKey: propertyKey, termKey: termKey)
    }
}
