import Foundation

/// The graph's armed tool: arming, the hover cell, Connect picks, and the spoken labels.
extension EvidenceGraphModel {
    func toggleArm(_ kind: EvidencePrimaryKind) {
        guard canCite else { return }
        tool = .toggling(tool, to: .place(kind))
        clearHover()
        if tool != nil { artifact.fileOpenError = nil }
    }

    func toggleConnect() {
        guard canCite else { return }
        if let connectRulesError {
            session.toasts.add(
                tone: .danger,
                title: L10n.string(L10n.EvidenceGraph.connectRulesUnavailableTitle),
                message: connectRulesError
            )
            return
        }
        tool = .toggling(tool, to: .connect(origin: nil))
        clearHover()
        if tool != nil { artifact.fileOpenError = nil }
    }

    /// Arms or disarms Select. Available when the Source cannot be cited:
    /// selecting cards writes nothing to the catalog. Arming it disarms Place and Connect.
    func toggleSelect() {
        tool = .toggling(tool, to: .select)
        if tool != nil {
            clearHover()
            artifact.fileOpenError = nil
        }
    }

    /// Disarms every tool.
    func disarm() {
        tool = nil
        clearHover()
    }

    /// Disarms Place and Connect and leaves Select as it is.
    func disarmCiteTools() {
        if tool?.isCiteTool == true { tool = nil }
        clearHover()
    }

    /// Connect pick resolved from the current snapshot (primaries only).
    func handleConnectPick(subjectID: String) async {
        guard let placed = currentSnapshot()?.subjects.first(where: { $0.id == subjectID }) else { return }
        await handleConnectPick(subjectID: placed.id, kind: placed.kind, label: placed.subject.label)
    }

    /// Pointer / keyboard pick while Connect is armed.
    func handleConnectPick(subjectID: String, kind: EvidencePrimaryKind, label: String) async {
        guard canCite, case .connect(let origin) = tool, sheet == nil, !isSaving
        else { return }
        guard let originID = origin else {
            tool = .connect(origin: subjectID)
            selectSubject(id: subjectID)
            return
        }
        guard originID != subjectID else { return }
        await completeConnectPair(
            originID: originID,
            targetID: subjectID,
            targetKind: kind,
            targetLabel: label
        )
    }

    func updateHover(gridPoint: CGPoint) {
        guard tool?.placingKind != nil, sheet == nil else { return }
        let cell = EvidenceGraphPlacement.cell(at: gridPoint)
        hoverGridX = cell.gridX
        hoverGridY = cell.gridY
    }

    func updateConnectHover(gridPoint: CGPoint) {
        guard tool?.connectOrigin != nil, sheet == nil else {
            connectHoverPoint = nil
            return
        }
        connectHoverPoint = gridPoint
    }

    func clearHover() {
        hoverGridX = nil
        hoverGridY = nil
        connectHoverPoint = nil
    }

    func completeConnectPair(
        originID: String,
        targetID: String,
        targetKind: EvidencePrimaryKind,
        targetLabel: String
    ) async {
        guard canCite else { return }
        guard let origin = primary(in: currentSnapshot(), id: originID) else { return }
        let rule = CatalogConnectRule.match(
            from: origin.kind.rawValue,
            to: targetKind.rawValue,
            in: connectRules
        )
        if rule.refuse || rule.bridgeTypeKey.isEmpty {
            let refusal = ConnectRefusalCopy.copy(
                fromTypeKey: origin.kind.rawValue, fromLabel: origin.subject.label,
                toTypeKey: targetKind.rawValue, toLabel: targetLabel,
                fallbackMessage: L10n.EvidenceGraph.connectRefusedPairBody
            )
            session.toasts.add(tone: .danger, title: refusal.title, message: refusal.message)
            return
        }

        connectHoverPoint = nil
        pendingComposerHandoff = locations.connectComposerLocation(
            fromID: originID,
            toID: targetID,
            fromKind: origin.kind,
            toKind: targetKind,
            fromLabel: origin.subject.label,
            toLabel: targetLabel,
            rule: rule
        )
    }

    /// Consumes a Connect handoff into the citation composer (subjectId is nil).
    func consumeComposerHandoff() -> WorkspaceLocation? {
        guard canCite, let handoff = pendingComposerHandoff else { return nil }
        pendingComposerHandoff = nil
        return handoff
    }

    func ghostPlacedSubject() -> EvidenceGraphPlacedSubject? {
        guard let kind = tool?.placingKind,
              let x = hoverGridX,
              let y = hoverGridY,
              sheet == nil
        else { return nil }
        let label = typeLabelByKind[kind.rawValue] ?? kind.rawValue
        return EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "ghost",
                ref: "",
                sourceID: sourceID,
                subjectTypeID: typeIDByKind[kind.rawValue] ?? "",
                label: L10n.string(kind.descriptor.copy.graphDefaultLabel),
                description: ""
            ),
            kind: kind,
            typeLabel: label,
            gridX: x,
            gridY: y,
            isCited: false
        )
    }

    /// Spoken label of a palette tool: `name, tool, on|off`.
    func toolAccessibilityLabel(name: LocalizedStringResource, armed: Bool) -> String {
        let state = armed
            ? L10n.string(L10n.EvidenceGraph.toolOn)
            : L10n.string(L10n.EvidenceGraph.toolOff)
        return "\(L10n.string(name)), \(L10n.string(L10n.EvidenceGraph.toolRole)), \(state)"
    }

    /// What VoiceOver says for the canvas: the armed tool's hint, else the
    /// graph's name ("Evidence graph, Jones household"), else just "Evidence graph".
    var canvasAccessibilityLabel: String {
        if case .connect = tool { return L10n.string(connectArmedHint) }
        if let kind = tool?.placingKind { return L10n.string(kind.descriptor.copy.graphArmedHint) }
        if let name = WorkspaceLocationLabels.graphName(graphID: graphID, names: LocationNames(session: session)) {
            return L10n.EvidenceGraph.canvasAccessibility(graph: name)
        }
        return L10n.string(L10n.Workspace.evidenceGraphTitle)
    }

    var connectArmedHint: LocalizedStringResource {
        if tool?.connectOrigin != nil {
            return L10n.EvidenceGraph.armedHintConnectPickB
        }
        return L10n.EvidenceGraph.armedHintConnect
    }
}
