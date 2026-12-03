import Foundation
import Testing
@testable import Provenencia

/// The research label dialog's state and its one write (S17-14).
struct ResearchLabelFormModelTests {
    @MainActor
    private func fixture(saved: String) async -> (ResearchLabelFormModel, FakeStore) {
        let store = FakeStore()
        store.seededConclusionDetails["per-1"] = CatalogConclusionDetail(
            entity: CatalogCanonicalEntity(id: "per-1", ref: "PER-1", subjectTypeID: "t", label: saved),
            fields: []
        )
        store.nextWriteEffects = CatalogWriteEffects(handles: ["per-1"])
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/p.provenencia"), store: store)
        let key = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: "per-1")
        let page: QueryHandle<CatalogConclusionDetail> = session.query(key)
        await waitForQuery(page)
        let model = ResearchLabelFormModel(
            session: session, userID: "user-1", entityId: "per-1", saved: saved, section: .persons
        )
        return (model, store)
    }

    @MainActor
    @Test func saveAddsALabelAsTyped() async {
        let (model, store) = await fixture(saved: "")
        #expect(!model.isEditing)
        model.text = " Mother "
        #expect(model.isDirty)
        #expect(await model.save())
        #expect(store.recordedCalls.last == "setResearchLabel entity=per-1 label= Mother ")
        #expect(model.saveError == nil)
        #expect(!model.isSaving)
    }

    @MainActor
    @Test func spacesAroundTheSavedLabelAreNoChange() async {
        let (model, store) = await fixture(saved: "Mother")
        #expect(model.isEditing)
        for text in ["Mother  ", "Mother\u{00A0}"] {
            model.text = text
            #expect(!model.isDirty)
            #expect(await model.save())
        }
        #expect(!store.recordedCalls.contains { $0.hasPrefix("setResearchLabel") })
    }

    @MainActor
    @Test func clearingTheFieldSendsABlankLabel() async {
        let (model, store) = await fixture(saved: "Mother")
        model.text = ""
        #expect(model.isDirty)
        #expect(await model.save())
        #expect(store.recordedCalls.last == "setResearchLabel entity=per-1 label=")
    }

    @MainActor
    @Test func aFailedSaveKeepsTheTextAndSaysSo() async {
        let (model, store) = await fixture(saved: "")
        store.setResearchLabelError = CoreInvokeError.coded(
            status: 1, code: "canonicalentities.invalid", kind: .user, params: []
        )
        model.text = "Mother"
        #expect(!(await model.save()))
        #expect(model.saveError == L10n.string(L10n.Conclusions.researchLabelSaveError))
        #expect(model.text == "Mother")
        #expect(!model.isSaving)

        store.setResearchLabelError = nil
        #expect(await model.save())
        #expect(model.saveError == nil)
    }

    @Test func theSubtitleNamesTheKindOfPage() {
        #expect(L10n.Conclusions.researchLabelSubtitle(section: .events).key == "conclusions.researchLabel.subtitle.events")
        #expect(L10n.Conclusions.researchLabelSubtitle(section: .places).key == "conclusions.researchLabel.subtitle.places")
        #expect(L10n.Conclusions.researchLabelSubtitle(section: .persons).key == "conclusions.researchLabel.subtitle.persons")
    }
}
