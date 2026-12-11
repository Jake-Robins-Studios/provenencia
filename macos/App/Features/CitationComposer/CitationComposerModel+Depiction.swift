import Foundation

/// The Citation composer's side of picture drawing: the dialog state, the
/// Citation's own tools, and the Citation writes. The rules for drawing (the
/// PDF page rule, the caption, the cut and the save input) are
/// ``DepictionDrawing``'s; the composer hosts it as `depiction`. The Citation's
/// own region stays `setRegion(_:)`; a depiction's region is held on the draft
/// and shown on the viewer while a depiction dialog is open.
extension CitationComposerModel {
    /// Locator capabilities from the selected Artifact's media type, so the
    /// Property list does not change while the viewer is still loading.
    var depictionCapabilities: ArtifactLocatorCapabilities {
        ArtifactViewerKind.classify(mediaType: selectedArtifact?.file?.mediaType ?? "").locatorCapabilities
    }

    var isDrawingDepiction: Bool {
        if case .drawingDepiction = presented { return true }
        return false
    }

    /// Values of the open observation dialog when its Property is a depiction.
    private var currentDepictionValues: ObservationRowValues? {
        guard presented != nil else { return nil }
        switch dialogBase() {
        case .authoring:
            if case .property(let draft) = authoring,
               vocabulary.isDepiction(propertyID: draft.values.propertyID)
            {
                return draft.values
            }
        case .edit:
            if let session = editSession,
               case .property(let values, _, _) = session.kind,
               vocabulary.isDepiction(propertyID: values.propertyID)
            {
                return values
            }
        case .none:
            break
        }
        return nil
    }

    var currentDepictionDraft: DepictionValueDraft? {
        currentDepictionValues?.valueFields.depictionDraft
    }

    /// What the viewer shows as the committed region: the open depiction
    /// draft's, else the Citation's.
    var viewerRegion: ArtifactRegionDraft? {
        if let draft = currentDepictionDraft { return draft.locator.region }
        return locator.region
    }

    private var isExistingCitation: Bool {
        context.citationID?.isEmpty == false
    }

    /// The Citation locator a depiction is checked against: the saved one on an
    /// existing Citation (the save checks the saved locator), else the unsaved one.
    private var depictionCitationLocator: CitationLocatorDraft {
        isExistingCitation ? fields.baseline.locator : fields.values.locator
    }

    /// What ``DepictionDrawing`` reads from the composer: the open picture's
    /// draft, the Citation's page and region, and whether drawing is blocked.
    var depictionDrawingInput: DepictionDrawingInput {
        let citation = depictionCitationLocator
        return DepictionDrawingInput(
            draft: currentDepictionDraft,
            savedDraft: savedDepictionDraft,
            citationPage: citation.page,
            citationRegion: citation.region,
            citationIsSaved: isExistingCitation,
            artifactID: selectedArtifact?.id,
            capabilities: depictionCapabilities,
            isBlocked: isTranscribing
        )
    }

    /// The saved draft of the open edit when its Property is a depiction; nil
    /// while authoring.
    private var savedDepictionDraft: DepictionValueDraft? {
        guard dialogBase() == .edit, currentDepictionValues != nil,
              let session = editSession
        else { return nil }
        return session.propertyBaseline.valueFields.depictionDraft
    }

    /// Drawing on a PDF page other than the Citation's.
    var depictionWrongPage: Bool {
        guard isDrawingDepiction,
              case .wrongPage = depiction.input.pageCheck(viewerPage: artifactViewer.page)
        else { return false }
        return true
    }

    /// The region tools the viewer strip offers: the rectangle alone while a
    /// depiction dialog is open, since a depiction is drawn as a rectangle, else
    /// all of them. Keyed on the open draft because ``commitViewerRegion(_:)``
    /// sends any viewer commit to it.
    var viewerRegionTools: [ArtifactRegionTool] {
        currentDepictionDraft != nil ? DepictionDrawing.regionTools : ArtifactRegionTool.allCases
    }

    /// The one armed tool the strip, the overlay and the locator lock see. Nil
    /// while a depiction dialog is open and not drawing (a tool armed for the
    /// Citation never reaches the depiction), and while drawing could not commit
    /// (wrong page, no page). Setting a tool with a depiction dialog open starts
    /// drawing, as Draw does; any other tool closes Find; nil disarms.
    var viewerArmedRegionTool: ArtifactRegionTool? {
        get {
            if currentDepictionDraft != nil, !isDrawingDepiction { return nil }
            return isDrawingDepiction && (depictionWrongPage || depiction.input.needsPage) ? nil : armedRegionTool
        }
        set {
            guard let tool = newValue else {
                disarmRegionTool()
                return
            }
            if currentDepictionDraft != nil, !isDrawingDepiction {
                startDepictionDrawing()
                return
            }
            artifactViewer.closeFind()
            armedRegionTool = tool
        }
    }

    /// A region is being drawn, for a depiction or for the Citation. Drawing
    /// locks the Citation's locator controls.
    var isDrawingRegion: Bool {
        isDrawingDepiction || viewerArmedRegionTool != nil
    }


    // MARK: - Citation page

    /// The needs-page Callout may save the viewer's page to the Citation now.
    /// `!isDrawingRegion` also covers a tool armed for the Citation, which is
    /// not ``isDrawingDepiction`` but still locks the Citation's locator.
    var canSaveDepictionCitationPage: Bool {
        depiction.input.needsPage && !citationSaveBlocked && !isDrawingRegion && depiction.canCut
    }

    /// Sets the viewer's page on the Citation and saves the Citation, so Draw
    /// can start. On a failed save the unsaved page stays on the Citation
    /// draft, so Save or this button retries it.
    func saveDepictionCitationPage() async -> Bool {
        guard canSaveDepictionCitationPage, setPageFromViewer() else { return false }
        await fields.saveCitation()
        return fields.error == nil && !depiction.input.needsPage
    }

    // MARK: - Drawing

    /// What Draw and the region buttons share: nil unless a region may be set
    /// now; otherwise the viewer is on the Citation's page (on a PDF with one)
    /// and the dialog base is returned.
    private func prepareDepictionRegion() -> ComposerBase? {
        guard depiction.canStartDrawing else { return nil }
        let base = dialogBase()
        guard base == .authoring || base == .edit else { return nil }
        if depictionCapabilities.supportsPageLocator, let page = depiction.input.citationPage {
            artifactViewer.setPage(page)
        }
        return base
    }

    /// Sets the open depiction draft's region without drawing it, through the
    /// same page rule as a drawn region. False when Draw could not start.
    @discardableResult
    func useDepictionRegion(_ region: ArtifactRegionDraft) -> Bool {
        prepareDepictionRegion() != nil && commitViewerRegion(region)
    }

    func startDepictionDrawing() {
        guard let base = prepareDepictionRegion() else { return }
        artifactViewer.closeFind()
        armedRegionTool = .rectangle
        show(.drawingDepiction(over: base))
    }

    func cancelDepictionDrawing() {
        guard case .drawingDepiction(let over) = presented else { return }
        armedRegionTool = nil
        restore(over)
    }

    /// The viewer's region commit. With a depiction dialog open the region goes
    /// to its draft and the dialog returns; otherwise it is the Citation's.
    @discardableResult
    func commitViewerRegion(_ region: ArtifactRegionDraft) -> Bool {
        guard currentDepictionDraft != nil else { return setRegion(region) }
        let commit = depiction.commit(region)
        if let page = commit.stampCitationPage { _ = setPage(page) }
        guard let draft = commit.draft else { return false }
        writeDepictionDraft(draft)
        armedRegionTool = nil
        if case .drawingDepiction(let over) = presented {
            restore(over)
        }
        return true
    }

    private func writeDepictionDraft(_ draft: DepictionValueDraft) {
        switch dialogBase() {
        case .authoring:
            mutateProperty { $0.values.valueFields.depictionDraft = draft }
        case .edit:
            mutateEdit { session in
                guard case .property(var values, let id, let ref) = session.kind else { return }
                values.valueFields.depictionDraft = draft
                session.kind = .property(values: values, persistedID: id, persistedRef: ref)
            }
        case .none:
            break
        }
    }
}
