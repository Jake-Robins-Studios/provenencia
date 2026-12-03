import Foundation
import Testing
@testable import Provenencia

@Suite
struct PVDeleteImpactCopyTests {
    @Test func allowedConfirmNamesKindAndRef() {
        let copy = PVDeleteImpactCopy.confirmCopy(for: PVDeleteImpactPreviewData.citation)
        #expect(copy.title == "Delete citation CIT-7KD45?")
        #expect(copy.confirm == "Delete citation")
        #expect(copy.cancel == "Keep citation")
        #expect(copy.message.contains("erased"))
        #expect(PVDeleteImpactControls.showsDestructiveAction(PVDeleteImpactPreviewData.allowed))
    }

    @Test func promotedSubjectConfirmNamesTheHandleItLeaves() {
        let plain = PVDeleteImpactCopy.confirmCopy(
            for: PVDeleteImpactPreviewData.subjectG2,
            report: PVDeleteImpactPreviewData.allowed
        )
        #expect(!plain.message.contains("PER-"))
        let promoted = PVDeleteImpactCopy.confirmCopy(
            for: PVDeleteImpactPreviewData.subjectG2,
            report: PVDeleteImpactPreviewData.promotedSubject
        )
        #expect(promoted.message.contains("erased"))
        #expect(promoted.message.contains(L10n.DeleteImpact.leavesHandle(handles: "PER-7KD45")))
        #expect(PVDeleteImpactControls.showsDestructiveAction(PVDeleteImpactPreviewData.promotedSubject))
    }

    @Test func unknownCascadeStillNamesKindAndRefs() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "future_table.parent_id",
                    kind: "canonical_entity",
                    total: 1,
                    listed: [PVDeleteImpactPreviewData.listed(ref: "PLC-3TX9Q", title: "PLC-3TX9Q")]
                ),
            ]
        )
        let lines = PVDeleteImpactCopy.cascadeLines(report)
        #expect(lines == [L10n.DeleteImpact.alsoAffects(
            noun: PVDeleteImpactCopy.noun("canonical_entity", count: 1),
            refs: "PLC-3TX9Q"
        )])
    }

    @Test func graphDeleteConfirmNamesTheCitationsItTakes() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "citations.graph_id",
                    kind: "citation",
                    total: 2,
                    listed: [
                        PVDeleteImpactPreviewData.listed(ref: "CIT-A", title: "CIT-A"),
                        PVDeleteImpactPreviewData.listed(ref: "CIT-B", title: "CIT-B"),
                    ]
                ),
            ]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(report) == ["The graph’s 2 citations are deleted with it: CIT-A and CIT-B."])
    }

    @Test func graphDeleteConfirmCountsCitationsBeyondTheListedCap() {
        let listed = (1...20).map { PVDeleteImpactPreviewData.listed(ref: "CIT-\($0)", title: "CIT-\($0)") }
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(via: "citations.graph_id", kind: "citation", total: 25, listed: listed),
            ]
        )
        let lines = PVDeleteImpactCopy.cascadeLines(report)
        #expect(lines.count == 1)
        #expect(lines[0].hasPrefix("The graph’s 25 citations are deleted with it: CIT-1, "))
        #expect(lines[0].hasSuffix(", and 5 more."))
    }

    @Test func graphDeleteConfirmReadsSingularForOneCitation() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "citations.graph_id",
                    kind: "citation",
                    total: 1,
                    listed: [PVDeleteImpactPreviewData.listed(ref: "CIT-A", title: "CIT-A")]
                ),
            ]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(report) == ["The graph’s 1 citation is deleted with it: CIT-A."])
    }

    @Test func graphDeleteConfirmNamesTheArtifactItLeavesInNoGraph() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "evidence_graph_artifacts.last_graph",
                    kind: "artifact",
                    total: 1,
                    listed: [PVDeleteImpactPreviewData.listed(ref: "ART-A", title: "ART-A")]
                ),
            ]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(report) == ["ART-A won\u{2019}t be in an evidence graph. Citations can\u{2019}t use it until it is linked."])
    }

    @Test func graphDeleteConfirmNamesArtifactsInThePlural() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "evidence_graph_artifacts.last_graph",
                    kind: "artifact",
                    total: 2,
                    listed: [
                        PVDeleteImpactPreviewData.listed(ref: "ART-A", title: "ART-A"),
                        PVDeleteImpactPreviewData.listed(ref: "ART-C", title: "ART-C"),
                    ]
                ),
            ]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(report) == ["ART-A and ART-C won\u{2019}t be in an evidence graph. Citations can\u{2019}t use them until they are linked."])
    }

    @Test func graphDeleteConfirmCountsArtifactsBeyondTheListedCap() {
        let listed = (1...20).map { PVDeleteImpactPreviewData.listed(ref: "ART-\($0)", title: "ART-\($0)") }
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(via: "evidence_graph_artifacts.last_graph", kind: "artifact", total: 25, listed: listed),
            ]
        )
        let lines = PVDeleteImpactCopy.cascadeLines(report)
        #expect(lines.count == 1)
        #expect(lines[0].hasPrefix("ART-1, "))
        #expect(lines[0].contains(", and 5 more"))
        #expect(lines[0].hasSuffix("Citations can\u{2019}t use them until they are linked."))
    }

    @Test func graphDeleteConfirmNamesCitationsThenArtifacts() {
        let report = CatalogDeleteImpact(
            allowed: true,
            gate: .ok,
            groups: [],
            cascades: [
                CatalogDeleteImpactGroup(
                    via: "citations.graph_id",
                    kind: "citation",
                    total: 2,
                    listed: [
                        PVDeleteImpactPreviewData.listed(ref: "CIT-A", title: "CIT-A"),
                        PVDeleteImpactPreviewData.listed(ref: "CIT-B", title: "CIT-B"),
                    ]
                ),
                CatalogDeleteImpactGroup(
                    via: "evidence_graph_artifacts.last_graph",
                    kind: "artifact",
                    total: 1,
                    listed: [PVDeleteImpactPreviewData.listed(ref: "ART-A", title: "ART-A")]
                ),
            ]
        )
        let lines = PVDeleteImpactCopy.cascadeLines(report)
        #expect(lines.count == 2)
        #expect(lines[0].contains("CIT-A") && lines[0].contains("CIT-B"))
        #expect(lines[1] == "ART-A won\u{2019}t be in an evidence graph. Citations can\u{2019}t use it until it is linked.")
    }

    @Test func blockedCitationListsThreeObservations() {
        let report = PVDeleteImpactPreviewData.blockedCitation
        #expect(!PVDeleteImpactControls.showsDestructiveAction(report))
        #expect(report.groups.count == 1)
        #expect(report.groups[0].listed.map(\.ref) == ["OBS-4Q2PA", "OBS-4Q2PB", "OBS-9M1TR"])
        #expect(PVDeleteImpactCopy.heading(report.groups[0]) == "3 observations still belong to this")
    }

    @Test func overflowShowsRemainder() {
        let group = PVDeleteImpactPreviewData.overflow.groups[0]
        let rest = PVDeleteImpactControls.remainder(total: group.total, listedCount: group.listed.count)
        #expect(group.total == 27)
        #expect(group.listed.count == 20)
        #expect(rest == 7)
        #expect(PVDeleteImpactCopy.overflow(remainder: rest, kind: group.kind) == "And 7 more observations")
    }

    @Test func unknownViaStillListsRefs() {
        let group = PVDeleteImpactPreviewData.unknownVia.groups[0]
        #expect(!PVDeleteImpactCopy.isKnownVia(group.via))
        #expect(PVDeleteImpactCopy.heading(group) == "2 items reference this")
        #expect(group.listed.map(\.ref) == ["NAR-3JQ8", "NAR-3JQ9"])
    }

    @Test func nounReadsPluralKey() {
        #expect(L10n.DeleteImpact.noun("citation", count: 1) == "citation")
        #expect(L10n.DeleteImpact.noun("citation", count: 2) == "citations")
        #expect(L10n.DeleteImpact.noun("identity_claim") == "identity claim")
        #expect(L10n.DeleteImpact.noun("unknown_kind") == "item")
    }

    @Test func unknownViaHeadingPlural() {
        #expect(L10n.DeleteImpact.viaFallback(kind: "file", total: 1) == "1 file references this")
        #expect(L10n.DeleteImpact.viaFallback(kind: "file", total: 3) == "3 files reference this")
    }

    @Test func extraGatesHaveNoDestructiveButtonAndNoInventedList() {
        let extraGates = CatalogDeleteImpactGate.allCases.filter {
            PVDeleteImpactCopy.extraGate(for: $0, ref: "CIT-7KD45") != nil
        }
        #expect(Set(extraGates) == [.notFound, .edgeLocked, .originLocked, .infra, .lastGraph])
        for gate in extraGates {
            let report = CatalogDeleteImpact(allowed: false, gate: gate, groups: [])
            #expect(!PVDeleteImpactControls.showsDestructiveAction(report))
            #expect(report.groups.isEmpty)
        }
        #expect(PVDeleteImpactCopy.extraGate(for: .ok, ref: "CIT-7KD45") == nil)
        #expect(PVDeleteImpactCopy.extraGate(for: .inbound, ref: "CIT-7KD45") == nil)
    }

    @Test func lastGraphGateCopy() throws {
        let report = CatalogDeleteImpact(allowed: false, gate: .lastGraph, groups: [])
        #expect(!PVDeleteImpactControls.showsDestructiveAction(report))
        let gate = try #require(PVDeleteImpactCopy.extraGate(for: .lastGraph, ref: "GPH-7KD45"))
        #expect(L10n.string(gate.title) == "This is the source’s only evidence graph")
        #expect(gate.body == "A source keeps at least one evidence graph. Use Add evidence graph to make another, then delete this one. A new evidence graph needs an artifact.")
    }

    @Test func voiceOverNamesEraseVersusBlocked() {
        let allowed = PVDeleteImpactCopy.summary(
            PVDeleteImpactPreviewData.citation,
            PVDeleteImpactPreviewData.allowed
        )
        #expect(allowed.contains("Delete citation CIT-7KD45"))
        #expect(allowed.contains("erases"))

        let blocked = PVDeleteImpactCopy.summary(
            PVDeleteImpactPreviewData.subjectG2,
            PVDeleteImpactPreviewData.blockedG2
        )
        #expect(blocked.hasPrefix("Blocked."))
        #expect(blocked.contains("CPR-2HX8V"))
        #expect(blocked.contains("OBS-7C3LD"))
        #expect(blocked.contains("OBS-7C3LF"))
        #expect(!blocked.localizedCaseInsensitiveContains("uncited"))
    }

    @Test func g2CopyNeverSaysUncited() {
        let heading = PVDeleteImpactCopy.heading(PVDeleteImpactPreviewData.blockedG2.groups[0])
        #expect(heading == "2 observations use this as an endpoint")
        #expect(!heading.localizedCaseInsensitiveContains("uncited"))
        #expect(PVDeleteImpactPreviewData.blockedG2.groups.count == 1)
        #expect(PVDeleteImpactPreviewData.blockedG2.groups[0].via == "observations.value_subject_id")
    }

    @Test func knownViaHeadingsMatchEngineEdges() {
        let cases: [(String, String, Int, String)] = [
            ("observations.citation_id", "observation", 1, "1 observation still belongs to this"),
            ("observations.subject_id", "observation", 1, "This subject has 1 observation"),
            ("observations.value_subject_id", "observation", 2, "2 observations use this as an endpoint"),
            ("artifacts.source_id", "artifact", 1, "1 artifact belongs to this source"),
            ("subjects.source_id", "subject", 2, "2 subjects belong to this source"),
            ("citations.artifact_id", "citation", 3, "3 citations are drawn from this artifact"),
            ("sources.source_type_id", "source", 1, "1 source has this type"),
            ("source_metadata.field_id", "source", 2, "2 sources record a value for this field"),
            ("source_credibility_assessments.credibility_grade_id", "source", 1, "1 source uses this grade"),
            ("subjects.subject_type_id", "subject", 4, "4 subjects have this type"),
            ("observations.property_id", "observation", 2, "2 observations use this property"),
            ("property_terms.property_id", "property_term", 2, "2 terms belong to this property"),
            ("observations.value_term_id", "observation", 1, "1 observation uses this term"),
            ("artifacts.file_id", "artifact", 1, "1 artifact uses this file"),
            ("subjects.graph_id", "subject", 1, "This graph has 1 subject"),
            ("subjects.graph_id", "subject", 3, "This graph has 3 subjects"),
            ("artifact_metadata.field_id", "artifact", 2, "2 artifacts record a value for this field"),
            ("evidence_graph_metadata.field_id", "evidence_graph", 1, "1 Evidence graph records a value for this field"),
            ("citation_metadata.field_id", "citation", 2, "2 citations record a value for this field"),
            ("citation_metadata.field_id", "citation", 1, "1 citation records a value for this field"),
            ("source_types.citation_formats", "source_type", 2, "2 source types name this field in their citation formats"),
            ("source_types.citation_formats", "source_type", 1, "1 source type names this field in its citation formats"),
            ("canonical_entities.subject_type_id", "canonical_entity", 3, "3 people, events, places or organizations have this type"),
            ("canonical_entities.merged_into_id", "canonical_entity", 1, "1 person, event, place or organization was merged into this one"),
        ]
        for item in cases {
            #expect(PVDeleteImpactCopy.isKnownVia(item.0))
            #expect(PVDeleteImpactCopy.heading(via: item.0, kind: item.1, total: item.2) == item.3)
        }
    }

    @Test @MainActor func activateClosesThenNavigates() {
        var navigated: WorkspaceLocation?
        var closed = false
        let row = PVDeleteImpactPreviewData.listed(ref: "OBS-4Q2PA", title: "Name: Ellen Hartley")
        PVDeleteImpactControls.activate(
            row,
            onNavigate: { navigated = $0 },
            close: PVSheetClose { next in
                closed = true
                #expect(navigated == nil)
                next()
            }
        )
        #expect(closed)
        #expect(navigated == row.location)
    }
}

@Suite
struct PVDeleteImpactRequestTests {
    @Test func identityCombinesKindAndId() {
        let request = PVDeleteImpactRequest(
            target: PVDeleteImpactPreviewData.citation,
            report: PVDeleteImpactPreviewData.allowed
        )
        #expect(request.id == "citation:cit-preview")
        #expect(request.target.id == "cit-preview")
    }
}

@Suite
@MainActor
struct DeleteImpactFlowTests {
    @Test func askStoresCatalogIdOnTheRequest() async {
        let flow = DeleteImpactFlow()
        await flow.ask(kind: "citation", id: "cit-1", ref: "CIT-1", title: "Census") {
            CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        #expect(flow.request?.target.id == "cit-1")
        #expect(flow.request?.id == "citation:cit-1")
        #expect(flow.error == nil)
    }

    @Test func confirmPerformsAgainstTheAskedId() async {
        let flow = DeleteImpactFlow()
        await flow.ask(kind: "observation", id: "obs-1", ref: "OBS-1", title: "Name") {
            CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        var seen: String?
        let ok = await flow.confirm { target in
            seen = target.id
        }
        #expect(ok)
        #expect(seen == "obs-1")
        #expect(flow.request == nil)
    }

    @Test func inUseRefetchTurnsConfirmIntoNotice() async {
        let flow = DeleteImpactFlow()
        var fetches = 0
        await flow.ask(kind: "citation", id: "cit-1", ref: "CIT-1", title: "Census") {
            fetches += 1
            if fetches == 1 {
                return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
            }
            return CatalogDeleteImpact(
                allowed: false,
                gate: .inbound,
                groups: [
                    CatalogDeleteImpactGroup(
                        via: "observations.citation_id",
                        kind: "observation",
                        total: 1,
                        listed: []
                    ),
                ]
            )
        }
        let ok = await flow.confirm { _ in
            throw CoreInvokeError.coded(
                status: 1,
                code: "citations.in_use",
                kind: .conflict,
                params: []
            )
        }
        #expect(!ok)
        #expect(fetches == 2)
        #expect(flow.request?.report.allowed == false)
        #expect(flow.request?.report.gate == .inbound)
        #expect(flow.error == nil)
    }

    @Test func otherConfirmErrorStaysOnTheSheet() async {
        let flow = DeleteImpactFlow()
        await flow.ask(kind: "citation", id: "cit-1", ref: "CIT-1", title: "Census") {
            CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        let ok = await flow.confirm { _ in
            throw CoreInvokeError.coded(
                status: 1,
                code: "internal",
                kind: .internal,
                params: []
            )
        }
        #expect(!ok)
        #expect(flow.request?.report.allowed == true)
        #expect(flow.error != nil)
    }
}

@Suite
struct PVDeleteImpactCascadeCopyTests {
    @Test func cascadeLinesNameDeletedHandles() {
        let one = CatalogDeleteImpactGroup(
            via: DeleteImpactCascadeVia.deletesHandles.wire,
            kind: "canonical_entity",
            total: 1,
            listed: [PVDeleteImpactPreviewData.listed(ref: "PER-7KD45", title: "PER-7KD45")]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(CatalogDeleteImpact(allowed: true, gate: .ok, groups: [], cascades: [one])) ==
            ["PER-7KD45 has no other records, so it is deleted."])

        let two = CatalogDeleteImpactGroup(
            via: DeleteImpactCascadeVia.deletesHandles.wire,
            kind: "canonical_entity",
            total: 2,
            listed: [
                PVDeleteImpactPreviewData.listed(ref: "PER-A", title: "PER-A"),
                PVDeleteImpactPreviewData.listed(ref: "REL-1", title: "REL-1"),
            ]
        )
        #expect(PVDeleteImpactCopy.cascadeLines(CatalogDeleteImpact(allowed: true, gate: .ok, groups: [], cascades: [two])) ==
            ["PER-A and REL-1 have no other records, so they are deleted."])

        #expect(L10n.Unpromote.confirmMessageDeletes(kind: .person, handle: "PER-7KD45") ==
            "PER-7KD45 has no other records, so this person is deleted. The cards stay on the graph.")
        #expect(L10n.Unpromote.confirmMessageDeletes(kind: .event, handle: "EVT-1") ==
            "EVT-1 has no other records, so this event is deleted. The cards stay on the graph.")
        #expect(L10n.Unpromote.confirmMessageDeletes(kind: .place, handle: "PLC-1") ==
            "PLC-1 has no other records, so this place is deleted. The cards stay on the graph.")
    }
}

@Suite
struct PVConfirmCopyLabelTests {
    @Test func stringLabelsStoreVerbatim() {
        let copy = PVConfirmCopy(
            title: "Delete citation CIT-7KD45?",
            message: "It’s erased from the catalog.",
            confirmLabel: "Delete citation",
            cancelLabel: "Keep citation"
        )
        #expect(copy.confirm == "Delete citation")
        #expect(copy.cancel == "Keep citation")
    }

    private func listed(
        _ ref: String, _ summary: CatalogConclusionSummary?
    ) -> CatalogDeleteImpactListed {
        var row = PVDeleteImpactPreviewData.listed(ref: ref, title: ref)
        row.summary = summary
        return row
    }

    private func personSummary(
        ref: String, name: String?, label: String = "", source: CatalogTitleSource
    ) -> CatalogConclusionSummary {
        .person(CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: "e", ref: ref, subjectTypeID: "t", label: label),
            name: name.map { CatalogNameValue(form: $0) },
            nameValueCount: name == nil ? 0 : 1,
            titleSource: source
        ))
    }

    @Test func cascadeLinesTitleHandles() {
        func lines(_ via: DeleteImpactCascadeVia, _ rows: [CatalogDeleteImpactListed]) -> [String] {
            let group = CatalogDeleteImpactGroup(
                via: via.wire, kind: "canonical_entity", total: rows.count, listed: rows
            )
            return PVDeleteImpactCopy.cascadeLines(CatalogDeleteImpact(allowed: true, gate: .ok, groups: [], cascades: [group]))
        }
        let named = listed("PER-7KD45", personSummary(ref: "PER-7KD45", name: "John Smith", source: .name))
        #expect(lines(.deletesHandles, [named]) == ["John Smith (PER-7KD45) has no other records, so it is deleted."])
        #expect(lines(.leavesHandle, [named]) == [L10n.DeleteImpact.leavesHandle(handles: "John Smith (PER-7KD45)")])
        let labelled = listed("PER-8", personSummary(ref: "PER-8", name: nil, label: "Mother of James", source: .label))
        #expect(lines(.deletesHandles, [labelled]) == ["Mother of James (PER-8) has no other records, so it is deleted."])
        let refOnly = listed("PER-9", personSummary(ref: "PER-9", name: nil, source: .ref))
        #expect(lines(.deletesHandles, [refOnly]) == ["PER-9 has no other records, so it is deleted."])
        #expect(lines(.deletesHandles, [listed("PER-10", nil)]) == ["PER-10 has no other records, so it is deleted."])
    }
}
