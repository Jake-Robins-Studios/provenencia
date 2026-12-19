import Foundation

/// The graph's armed tool: arming, the hover cell, Connect picks, and the spoken labels.
extension EvidenceGraphModel {
    /// Whether `tool` can be armed: the tools that cite wait for an Artifact to cite, and Select
    /// does not. The toolbar dims by it and ``toggle(_:)`` refuses by it.
    func isEnabled(_ tool: EvidenceGraphTool) -> Bool {
        !tool.isCiteTool || canCite
    }

    /// A press, click or key on a toolbar item: arms the tool, or disarms it when it is the one armed
    /// (Connect with any first card counts as armed), and puts the toolbar's cursor on it. Place and
    /// Connect need an Artifact to cite; Select does not, since choosing cards writes nothing to the
    /// catalog. Arming one tool disarms the others.
    func toggle(_ next: EvidenceGraphTool) {
        paletteCursor = next.paletteItem
        guard isEnabled(next) else { return }
        if case .connect = next, let connectRulesError {
            session.toasts.add(
                tone: .danger,
                title: L10n.string(L10n.EvidenceGraph.connectRulesUnavailableTitle),
                message: connectRulesError
            )
            return
        }
        tool = .toggling(tool, to: next)
        if tool != nil || next.isCiteTool {
            clearHover()
        }
        if tool != nil { citations.clearFileOpenError() }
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

    /// Pointer / keyboard pick while Connect is armed: a card on the graph, primaries only. The first pick
    /// is kept; the second goes to ``completeConnectPair(originID:targetID:)``.
    func handleConnectPick(subjectID: String) async {
        guard canCite, case .connect(let origin) = tool, sheet == nil, !isSaving,
              currentSnapshot()?.primary(id: subjectID) != nil
        else { return }
        guard let originID = origin else {
            tool = .connect(origin: subjectID)
            selectSubject(id: subjectID)
            return
        }
        guard originID != subjectID else { return }
        await completeConnectPair(originID: originID, targetID: subjectID)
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

    /// Whether `tool`'s toolbar item is the armed one (Select: while choosing cards).
    func isArmed(_ tool: EvidenceGraphTool) -> Bool {
        switch tool {
        case .place(let kind): self.tool == .place(kind)
        case .connect: if case .connect = self.tool { true } else { false }
        case .select: inputMode == .selecting
        }
    }

    /// The toolbar's tools, in order; the one list its cursor walks.
    var paletteItems: [EvidenceGraphTool] {
        EvidenceGraphTool.paletteOrder(kinds: paletteKinds)
    }

    /// Whether the cursor skips `tool`.
    func isPaletteDisabled(_ tool: EvidenceGraphTool) -> Bool { !isEnabled(tool) }

    /// The tool the toolbar's ring starts on: its cursor, else the first enabled tool.
    var paletteEntry: EvidenceGraphTool? {
        PVKeyboardCursor.entry(ids: paletteItems, preferences: [paletteCursor], isDisabled: isPaletteDisabled)
    }

    /// What VoiceOver says for a toolbar tool: its button's label.
    func spokenTool(_ tool: EvidenceGraphTool) -> String {
        toolAccessibilityLabel(name: tool.title, armed: isArmed(tool))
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
