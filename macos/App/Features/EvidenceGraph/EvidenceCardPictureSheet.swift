import Foundation
import Observation

/// What the card's picture sheet holds while it shows: the viewer and the drawing rules
/// (``DepictionDrawing``, the one the Citation composer hosts too) and the region tool's state.
/// The drawn rectangle is not here: it lives in the open row's draft, which the sheet writes
/// through ``EvidenceCardEntryController/setPicture(_:)``, so the row's one draft is the one
/// owner of what is saved.
///
/// The graph model builds one when a picture Property's sheet opens and drops it when the sheet
/// leaves the picture (`pictureSheet`).
@MainActor
@Observable
final class EvidenceCardPictureSheet {
    let drawing: DepictionDrawing
    /// The region tool, armed or off. A commit turns it off, as the composer's does.
    var armedTool: ArtifactRegionTool?
    /// The Citation whose page the picture is drawn on, once it is read.
    private(set) var citation: CatalogCitation?
    /// The Citation's Artifact, once it is read.
    private(set) var artifact: CatalogArtifact?
    /// True from the sheet's start until its file has loaded or its read found nothing; no notice
    /// shows before then, so the sheet does not announce "cannot cut" for a file it has not begun to load.
    private(set) var isLoading = true
    /// The Citation's locator, decoded once when it is read.
    private var locator = CitationLocatorDraft.decode("")
    /// The edit's saved picture, read once with the Citation.
    private var savedPicture: DepictionValueDraft?
    /// The read of an edit's Citation and the load of the file; tests await it.
    @ObservationIgnored var loadTask: Task<Void, Never>?
    @ObservationIgnored private weak var entry: EvidenceCardEntryController?

    init(entry: EvidenceCardEntryController, store: any GenealogyStore) {
        self.entry = entry
        drawing = DepictionDrawing(viewer: ArtifactViewerModel(store: store))
        drawing.attach { [weak self] in self?.input ?? DepictionDrawing.unattachedInput }
    }

    /// What ``DepictionDrawing`` reads: the open row's draft and saved picture over the Citation's
    /// locator. Before the Citation is read nothing is open and nothing is allowed.
    private var input: DepictionDrawingInput {
        guard citation != nil, let artifact, let entry else { return DepictionDrawing.unattachedInput }
        return DepictionDrawingInput(
            locator: locator,
            citationIsSaved: true,
            artifact: artifact,
            draft: entry.draft.value?.values.valueFields.depictionDraft,
            savedDraft: savedPicture,
            isBlocked: entry.draft.isSaving
        )
    }

    /// Loads the Artifact's file into the viewer and holds the Citation's page.
    func load(citation: CatalogCitation, artifact: CatalogArtifact, projectDir: String) async {
        defer { isLoading = false }
        let locator = CitationLocatorDraft.decode(citation.locatorJSON)
        self.locator = locator
        if case .edit(let observationID, let subjectID)? = entry?.draft.opened?.target,
           let observation = entry?.snapshot()?.savedRow(observationID, onCard: subjectID)
        {
            savedPicture = DepictionValueDraft(from: observation)
        }
        self.citation = citation
        self.artifact = artifact
        await drawing.viewer.load(artifact.viewerSource(projectDir: projectDir))
        if let page = locator.page {
            drawing.viewer.hold(page: page)
        }
    }

    /// The edit's read found no Citation or file: the sheet stops waiting and shows its notice.
    func stopWaiting() {
        isLoading = false
    }

    /// The viewer's region commit: through the page rule to the row's draft. False when the rule
    /// refuses it. A commit turns the tool off.
    @discardableResult
    func commit(_ region: ArtifactRegionDraft) -> Bool {
        guard let picture = drawing.commit(region).draft else { return false }
        entry?.setPicture(picture)
        armedTool = nil
        return true
    }

    /// "Use the whole page" or "the whole photo".
    @discardableResult
    func useWholeFile() -> Bool {
        drawing.canStartDrawing && commit(ArtifactRegionDraft.whole)
    }

    /// "Use the citation's region": the rectangle around it, when it has one.
    @discardableResult
    func useCitationRegion() -> Bool {
        guard drawing.canStartDrawing, let region = drawing.input.citationBoundingRegion else { return false }
        return commit(region)
    }

    /// The sheet's Callout for the caption's state, in the sheet's own words and tones; nil shows none.
    var notice: (tone: PVCalloutTone, message: LocalizedStringResource)? {
        isLoading ? nil : Self.notice(for: drawing.captionState)
    }

    static func notice(for state: DepictionCaptionState) -> (tone: PVCalloutTone, message: LocalizedStringResource)? {
        switch state {
        case .cannotCut: (.danger, L10n.CitationComposer.depictionCaptionCannotCut)
        case .cutFailed: (.danger, L10n.CitationComposer.depictionCaptionCutFailed)
        case .needsPage: (.warning, L10n.Depiction.needsPage)
        case .hidden: (.warning, L10n.Depiction.regionHidden)
        case .empty: (.info, L10n.Depiction.hint)
        case .redrawn, .box: nil
        }
    }
}
