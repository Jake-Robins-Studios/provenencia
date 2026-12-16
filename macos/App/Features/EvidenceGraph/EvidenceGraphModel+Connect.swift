import Foundation

/// Connect on the graph: two picked cards written as a connection onto the selected Citation, asked for the
/// term the rule needs in the Connect sheet, and a saved connection's term changed from its sentence's menu.
/// The shared rules (`ObservationBridgePair`, `ObservationBridgeValues`, `ObservationBridgeTermRow`) decide
/// the pair and build the writes; this file holds the graph's flow around them.
extension EvidenceGraphModel {
    // MARK: Pick

    /// The second pick of Connect. A graph that cannot cite does nothing; a shown Artifact with no Citation
    /// says so; a refused pair says why; each keeps the first pick. A pair whose type has no term is written
    /// at once; one with a term opens the Connect sheet. Does nothing while the rule's Property or an end is not loaded.
    func completeConnectPair(originID: String, targetID: String) async {
        switch citeAvailability {
        case .unavailable:
            return
        case .needsCitation:
            showNeedsCitation()
            return
        case .ready:
            break
        }
        let vocabulary = entry.entry.vocabulary
        switch ObservationBridgePair.resolve(endA: originID, endB: targetID, vocabulary: vocabulary) {
        case .incomplete:
            return
        case .refused(let refusal):
            let words = ConnectRefusalCopy.copy(
                for: refusal, fallbackMessage: L10n.EvidenceGraph.connectRefusedPairBody
            )
            session.toasts.add(tone: .danger, title: words.title, message: words.message)
        case .ready(let rule, let termProperty):
            guard let citationID = citations.selectedCitationID else {
                showNeedsCitation()
                return
            }
            connectHoverPoint = nil
            let values = ObservationBridgeValues(endA: originID, endB: targetID)
            if let termProperty {
                await openConnectSheet(rule: rule, values: values, termProperty: termProperty, citationID: citationID)
            } else {
                await writeConnection(values: values, rule: rule, citationID: citationID)
            }
        }
    }

    /// Writes a connection whose type has no term, at once. Success disarms Connect and selects the new
    /// card; a failure shows the engine's message and keeps the first pick.
    private func writeConnection(values: ObservationBridgeValues, rule: CatalogConnectRule, citationID: String) async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let vocabulary = entry.entry.vocabulary
        let write: ObservationBridgeWrite
        switch values.write(vocabulary: vocabulary) {
        case .failure(let refusal):
            showConnectFailed(refusal.message)
            return
        case .success(let ok):
            write = ok
        }
        do {
            let created = try await entry.entry.addBridge(write, citationID: citationID)
            let ends = readingEnds(rule: rule, values: values, vocabulary: vocabulary)
            let sentence = connectionWords(
                kind: EvidenceBridgeKind(rawValue: rule.bridgeTypeKey),
                endpointAID: ends.a, endpointBID: ends.b, term: nil, termKey: nil
            )
            finishConnect(bridge: created.bridge, sentence: sentence)
        } catch {
            showConnectFailed(L10n.Errors.message(for: error))
        }
    }

    /// The toast for a Connect with no selected Citation to cite: the pick stays armed.
    private func showNeedsCitation() {
        session.toasts.add(
            tone: .danger,
            title: L10n.string(L10n.EvidenceGraph.connectNeedsCitationTitle),
            message: L10n.string(L10n.EvidenceGraph.connectNeedsCitationBody)
        )
    }

    /// The toast for a connection that was not written, with the engine's or the rule's `message`.
    private func showConnectFailed(_ message: String) {
        session.toasts.add(
            tone: .danger,
            title: L10n.string(L10n.EvidenceGraph.connectFailedTitle),
            message: message
        )
    }

    /// After a connection is written: Connect disarms, the new card is selected, and a toast names it.
    private func finishConnect(bridge: CatalogSubject, sentence: String) {
        disarm()
        selectSubject(id: bridge.id)
        session.toasts.add(
            tone: .success,
            title: L10n.string(L10n.EvidenceGraph.toastConnectionSavedTitle),
            message: sentence.isEmpty
                ? bridge.ref
                : L10n.EvidenceGraph.toastConnectionSavedBody(sentence: sentence, ref: bridge.ref)
        )
    }

    // MARK: The sheet

    private func openConnectSheet(
        rule: CatalogConnectRule,
        values: ObservationBridgeValues,
        termProperty: CatalogProperty,
        citationID: String
    ) async {
        guard !isSaving, sheet == nil else { return }
        entry.close()
        await entry.entry.warmTerms(for: termProperty.id)
        let line = await citationLine(id: citationID)
        // Connect still armed on this pick, no other sheet, no write running: Escape or a second sheet may have come while the terms loaded.
        guard sheet == nil, !isSaving, tool?.connectOrigin == values.endA else { return }
        guard let line else {
            showConnectFailed(L10n.string(L10n.Errors.citationsNotFound))
            return
        }
        let vocabulary = entry.entry.vocabulary
        let ends = readingEnds(rule: rule, values: values, vocabulary: vocabulary)
        sheet = .connect(EvidenceConnectDraft(
            mode: .new,
            values: values,
            endpointAID: ends.a,
            endpointBID: ends.b,
            bridgeKind: EvidenceBridgeKind(rawValue: rule.bridgeTypeKey),
            termProperty: termProperty,
            citationID: citationID,
            citationLine: line,
            baselineTermID: ""
        ))
    }

    /// Opens the Connect sheet on a saved connection's term: the row its sentence reads, else a new one
    /// on the Citation of the sentence's first row. Does nothing for a bridge with no term in its rule
    /// or no sentence rows.
    func beginEditConnection(subjectID: String) async {
        guard !isSaving, sheet == nil, let bridge = currentSnapshot()?.bridge(id: subjectID),
              let termKey = bridge.rule?.termPropertyKey,
              let termProperty = entry.entry.vocabulary.property(key: termKey),
              let first = EvidenceCitedPropertyMarks.sentenceObservations(of: bridge).first
        else { return }
        let ends = (a: bridge.endpointAID ?? "", b: bridge.endpointBID ?? "")
        let termRow = EvidenceBridgeEdgeSummary.termObservation(for: bridge)
        let citationID = termRow?.citationID ?? first.citationID
        entry.close()
        await entry.entry.warmTerms(for: termProperty.id)
        let line = await citationLine(id: citationID)
        guard sheet == nil, !isSaving else { return }
        guard let line else {
            showConnectFailed(L10n.string(L10n.Errors.citationsNotFound))
            return
        }
        let termID = termRow?.valueTermID ?? ""
        sheet = .connect(EvidenceConnectDraft(
            mode: .edit(bridgeID: bridge.id, termRow: termRow),
            values: ObservationBridgeValues(endA: ends.a, endB: ends.b, termID: termID),
            endpointAID: ends.a,
            endpointBID: ends.b,
            bridgeKind: bridge.kind,
            termProperty: termProperty,
            citationID: citationID,
            citationLine: line,
            baselineTermID: termID
        ))
    }

    /// The Citation `id` as the Citation menus close it (`CitationLineDisplay.closedLabel`). Nil when the
    /// Citation cannot be found.
    private func citationLine(id: String) async -> String? {
        await rowCitation(id: id).map(CitationLineDisplay.closedLabel)
    }

    /// The Connect sheet's term choice: a listed term, which also takes the New term field away.
    func chooseConnectTerm(_ termID: String) {
        guard var draft = sheet?.connectDraft, !draft.isSaving else { return }
        draft.values.termID = termID
        draft.newTerm = nil
        draft.error = nil
        sheet = .connect(draft)
    }

    /// New term… in the Connect sheet: the field shows in the sheet, seeded with the text typed in the list.
    func beginConnectNewTerm(typed: String) {
        guard var draft = sheet?.connectDraft, !draft.isSaving else { return }
        draft.newTerm = ObservationNewTermDraft(propertyID: draft.termProperty.id, label: typed)
        draft.error = nil
        sheet = .connect(draft)
    }

    /// Cancel or Escape on the Connect sheet: closes unless a write runs. A new connection leaves Connect
    /// armed with its first pick (the tool is not touched).
    func cancelConnect() {
        guard let draft = sheet?.connectDraft, !draft.isSaving else { return }
        sheet = nil
    }

    /// The sentence the sheet's connection reads now: the chosen term's, or the typed word while New term
    /// shows, or none.
    func connectSubtitle(_ draft: EvidenceConnectDraft) -> String {
        var term: String?
        var termKey: String?
        if let newTerm = draft.newTerm {
            let typed = newTerm.label.trimmingCharacters(in: .whitespacesAndNewlines)
            term = typed.isEmpty ? nil : typed
        } else if let chosen = entry.entry.vocabulary.term(id: draft.values.termID, property: draft.termProperty) {
            term = PropertyTermDisplay.name(term: chosen, propertyKey: draft.termProperty.key)
            termKey = chosen.productKey
        }
        return connectionWords(
            kind: draft.bridgeKind, endpointAID: draft.endpointAID, endpointBID: draft.endpointBID,
            term: term, termKey: termKey
        )
    }

    /// Writes the sheet's connection. With a New term the term is added first, then written with it. False
    /// keeps the sheet open with the engine's message (a term that saved stays chosen, its field gone); true
    /// closes it: a new connection disarms Connect, selects its card and says so, an edited term says nothing.
    @discardableResult
    func confirmConnect() async -> Bool {
        guard var draft = sheet?.connectDraft, draft.canConfirm else { return false }
        if draft.mode == .new,
           ObservationBridgePair.resolve(
               endA: draft.values.endA, endB: draft.values.endB, vocabulary: entry.entry.vocabulary
           ) == .incomplete
        {
            draft.error = L10n.string(L10n.EvidenceGraph.connectEndGone)
            sheet = .connect(draft)
            return false
        }
        draft.isSaving = true
        draft.error = nil
        let typedTerm = draft.newTerm?.beginConfirm()
        sheet = .connect(draft)
        if let typedTerm {
            do {
                let term = try await entry.entry.addTerm(propertyID: draft.termProperty.id, label: typedTerm)
                draft.values.termID = term.id
                draft.newTerm = nil
                writeBack(draft)
            } catch {
                draft.newTerm?.fail(L10n.Errors.message(for: error))
                draft.isSaving = false
                writeBack(draft)
                return false
            }
        }
        /// A write that did not happen: the sheet stays with the term kept and `message` in its callout.
        func fail(_ message: String) -> Bool {
            draft.isSaving = false
            draft.error = message
            writeBack(draft)
            return false
        }
        let vocabulary = entry.entry.vocabulary
        switch draft.mode {
        case .new:
            switch draft.values.write(vocabulary: vocabulary) {
            case .failure(let refusal):
                return fail(refusal.message)
            case .success(let write):
                do {
                    let created = try await entry.entry.addBridge(write, citationID: draft.citationID).bridge
                    guard case .connect = sheet else { return true }
                    let sentence = connectSubtitle(draft)
                    sheet = nil
                    finishConnect(bridge: created, sentence: sentence)
                    return true
                } catch {
                    return fail(L10n.Errors.message(for: error))
                }
            }
        case .edit(let bridgeID, let termRow):
            let row = ObservationBridgeTermRow.make(
                bridgeID: bridgeID,
                termProperty: draft.termProperty,
                termID: draft.values.termID,
                citationID: draft.citationID,
                saved: termRow.map { (id: $0.id, ref: $0.ref) },
                vocabulary: vocabulary
            )
            do {
                switch row {
                case .failure(let refusal):
                    return fail(refusal.message)
                case .success(.update(let observation)):
                    _ = try await entry.entry.updateObservation(observation)
                case .success(.add(let observation)):
                    _ = try await entry.entry.addObservations([observation], citationID: draft.citationID)
                }
                if case .connect = sheet { sheet = nil }
                return true
            } catch {
                return fail(L10n.Errors.message(for: error))
            }
        }
    }

    /// Puts `draft` back on the sheet after an await, only if the sheet is still the Connect sheet.
    private func writeBack(_ draft: EvidenceConnectDraft) {
        if case .connect = sheet { sheet = .connect(draft) }
    }

    // MARK: Words

    /// The two ends in the order the sentence reads them (`ConnectEndpointBinding.readingOrder`); pick order
    /// when the rule cannot orient them.
    private func readingEnds(
        rule: CatalogConnectRule, values: ObservationBridgeValues, vocabulary: ObservationVocabulary
    ) -> (a: String, b: String) {
        guard let from = vocabulary.subjectsByID[values.endA], let to = vocabulary.subjectsByID[values.endB],
              let ends = ConnectEndpointBinding.readingOrder(
                  rule: CatalogConnectRule.bridge(rule.bridgeTypeKey, in: vocabulary.connectRules) ?? rule,
                  fromID: values.endA, fromTypeKey: from.typeKey, fromLabel: from.label,
                  toID: values.endB, toTypeKey: to.typeKey, toLabel: to.label
              )
        else { return (values.endA, values.endB) }
        return (ends.first.id, ends.second.id)
    }

    /// The sentence a connection of `kind` reads, or empty for a type with no kind.
    private func connectionWords(
        kind: EvidenceBridgeKind?, endpointAID: String, endpointBID: String, term: String?, termKey: String?
    ) -> String {
        guard let kind, let snapshot = currentSnapshot() else { return "" }
        return EvidenceBridgeEdgeSummary.sentence(
            kind: kind, endpointAID: endpointAID, endpointBID: endpointBID, term: term, termKey: termKey,
            in: snapshot, orders: session.nameFormat
        )
    }
}
