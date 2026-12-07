import CoreGraphics
import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasEdgeGeometryTests {
    private func snapshot(for placed: EvidenceGraphPlacedBridge) -> EvidenceGraphSnapshot {
        var placed = placed
        if placed.endpointAID == nil || placed.endpointBID == nil {
            let ends = EvidenceGraphSnapshot.citedEndpoints(
                rule: placed.rule,
                observations: placed.observations
            )
            placed.endpointAID = placed.endpointAID ?? ends.a
            placed.endpointBID = placed.endpointBID ?? ends.b
        }
        var subjects: [EvidenceGraphPlacedSubject] = []
        for observation in placed.observations where !observation.valueSubjectID.isEmpty {
            if subjects.contains(where: { $0.id == observation.valueSubjectID }) { continue }
            let kind: EvidencePrimaryKind
            switch observation.propertyKey {
            case "event": kind = .event
            case "place": kind = .place
            default: kind = .person
            }
            let label = observation.valueText.isEmpty ? "X" : observation.valueText
            subjects.append(
                EvidenceGraphPlacedSubject(
                    subject: CatalogSubject(
                        id: observation.valueSubjectID,
                        ref: "REF-\(observation.valueSubjectID)",
                        sourceID: "src",
                        subjectTypeID: "t",
                        label: label,
                        description: ""
                    ),
                    kind: kind,
                    typeLabel: kind.rawValue.capitalized,
                    gridX: 0,
                    gridY: 0,
                    isCited: false
                )
            )
        }
        return EvidenceGraphSnapshot(graphId: "src", subjects: subjects, bridges: [placed])
    }
    @Test func attachmentPointHitsHorizontalEdge() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 40)
        let point = GraphCanvasEdgeGeometry.attachmentPoint(
            fromRect: rect,
            toward: CGPoint(x: 200, y: 20)
        )
        #expect(abs(point.x - 100) < 0.01)
        #expect(abs(point.y - 20) < 0.01)
    }

    @Test func attachmentPointHitsVerticalEdge() {
        let rect = CGRect(x: 0, y: 0, width: 80, height: 60)
        let point = GraphCanvasEdgeGeometry.attachmentPoint(
            fromRect: rect,
            toward: CGPoint(x: 40, y: 200)
        )
        #expect(abs(point.x - 40) < 0.01)
        #expect(abs(point.y - 60) < 0.01)
    }

    @Test func segmentEndpointsLieInsideRectsAfterTuck() {
        let a = CGRect(x: 0, y: 0, width: 100, height: 50)
        let b = CGRect(x: 200, y: 100, width: 100, height: 50)
        let seg = GraphCanvasEdgeGeometry.segment(fromRect: a, toRect: b)
        // CGRect.contains is max-exclusive; require a clear inset past the border.
        #expect(seg.start.x > a.minX + 1 && seg.start.x < a.maxX - 1)
        #expect(seg.start.y > a.minY + 1 && seg.start.y < a.maxY - 1)
        #expect(seg.end.x > b.minX + 1 && seg.end.x < b.maxX - 1)
        #expect(seg.end.y > b.minY + 1 && seg.end.y < b.maxY - 1)
        #expect(seg.path.isEmpty == false)
    }

    @Test func bottomEdgeTuckMovesStraightUp() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 60)
        let onBottom = CGPoint(x: 70, y: 60)
        let tucked = GraphCanvasEdgeGeometry.tuckInside(onBottom, rect: rect, distance: 16)
        #expect(abs(tucked.x - 70) < 0.01)
        #expect(abs(tucked.y - 44) < 0.01)
        #expect(rect.contains(tucked))
    }

    @Test func diagonalApproachStillTucksPastBottomEdge() {
        let a = CGRect(x: 0, y: 0, width: 100, height: 60)
        let b = CGRect(x: 80, y: 200, width: 100, height: 60)
        let seg = GraphCanvasEdgeGeometry.segment(fromRect: a, toRect: b)
        // Start was on/near bottom of A — after tuck it must sit above maxY.
        #expect(seg.start.y < a.maxY - 8)
        #expect(a.contains(seg.start))
    }

    @Test func primaryEdgeFrameSharesLayoutTop() {
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "A",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 2,
            gridY: 3,
            isCited: false
        )
        let layout = restingHitMap(placed)
        let frame = EvidenceSubjectCard.edgeFrame(for: placed, layout: layout)
        let offset = EvidenceSubjectCard.topLeadingOffset(gridX: 2, gridY: 3)
        #expect(abs(frame.minX - offset.width) < 0.01)
        #expect(abs(frame.minY - offset.height) < 0.01)
        #expect(frame.height == layout.size.height)
        #expect(frame.width == EvidenceSubjectCard.width)
    }

    @Test func uncitedCardExposesDeleteTargetWithoutPropertyEdit() {
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "A",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 0,
            gridY: 0,
            isCited: false
        )
        let actions = EvidenceSubjectCard.actionTargets(for: placed, canCite: true, layout: restingHitMap(placed))
        #expect(actions.contains(where: { $0.id == EvidenceSubjectCard.deleteActionID }))
        #expect(actions.contains(where: { $0.id == EvidenceSubjectCard.editActionID }))
        #expect(!actions.contains(where: { $0.id.hasPrefix("editProperty.") }))
    }

    @Test func citedCardExposesPropertyEditAndDelete() {
        let observation = CatalogObservation(
            id: "obs-1",
            ref: "OBS-1",
            citationID: "cit-1",
            subjectID: "s1",
            propertyID: "p1",
            polarity: "positive",
            valueText: "Farmer",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "occupation",
            propertyLabel: "Occupation",
            propertyValueType: "text"
        )
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "A",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 0,
            gridY: 0,
            isCited: true,
            observations: [observation]
        )
        let actions = EvidenceSubjectCard.actionTargets(for: placed, canCite: true, layout: restingHitMap(placed))
        #expect(actions.contains(where: { $0.id == EvidenceSubjectCard.deleteActionID }))
        #expect(actions.contains(where: {
            $0.id == EvidenceSubjectCard.editPropertyActionID(observationID: "obs-1")
        }))
        #expect(EvidenceSubjectCard.width == 264)
        #expect(restingHitMap(placed).size.height > restingHitMap(placedSubject(rows: 0)).size.height)
    }

    @Test func headerActionHitsCenterOnTrailingIcons() throws {
        let placed = EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: "s1",
                ref: "CPR-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "A",
                description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: 0,
            gridY: 0,
            isCited: false
        )
        let layout = restingHitMap(placed)
        let frame = EvidenceSubjectCard.edgeFrame(for: placed, layout: layout)
        let actions = EvidenceSubjectCard.actionTargets(for: placed, canCite: true, layout: layout)
        let edit = try #require(actions.first { $0.id == EvidenceSubjectCard.editActionID })
        let delete = try #require(actions.first { $0.id == EvidenceSubjectCard.deleteActionID })

        let trailing = frame.maxX - EvidenceSubjectCardLayout.paddingX
        let iconSize = EvidenceCardHeaderLayout.iconSize
        let spacing = EvidenceCardHeaderLayout.iconSpacing
        let deleteIconMidX = trailing - iconSize / 2
        let editIconMidX = trailing - iconSize - spacing - iconSize / 2

        #expect(abs(delete.frame.midX - deleteIconMidX) < 0.5)
        #expect(abs(edit.frame.midX - editIconMidX) < 0.5)
        #expect(delete.frame.maxX > edit.frame.maxX)
    }

    @Test func citedBridgeCitationEditSitsBelowSubjectEdit() throws {
        let observation = CatalogObservation(
            id: "obs-1",
            ref: "OBS-1",
            citationID: "cit-1",
            subjectID: "b1",
            propertyID: "p1",
            polarity: "positive",
            valueText: "Alice",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "s1",
            valueTermID: "",
            propertyKey: "person",
            propertyLabel: "Person",
            propertyValueType: "subject"
        )
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: 0,
            gridY: 0,
            isCited: true,
            observations: [observation],
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let layout = restingHitMap(placed, in: snapshot(for: placed))
        let frame = EvidenceBridgeCard.contentFrame(for: placed, layout: layout)
        let actions = EvidenceBridgeCard.actionTargets(for: placed, canCite: true, layout: layout)
        let edit = try #require(actions.first { $0.id == EvidenceBridgeCard.editActionID })
        let citation = try #require(actions.first { $0.id == EvidenceBridgeCard.editCitationActionID })
        #expect(actions.contains(where: { $0.id == EvidenceBridgeCard.deleteActionID }))

        let iconTrailing = frame.maxX - EvidenceBridgeCardLayout.paddingX
        let citationMidX = iconTrailing - EvidenceCardHeaderLayout.iconSize / 2
        #expect(abs(citation.frame.midX - citationMidX) < 0.5)
        #expect(citation.frame.midX > edit.frame.midX)
        #expect(citation.frame.midY > edit.frame.midY)
    }

    @Test func wrappedBridgePhraseGrowsTheHitFrame() {
        func placed(text: String) -> EvidenceGraphPlacedBridge {
            EvidenceGraphPlacedBridge(
                subject: CatalogSubject(
                    id: "b1",
                    ref: "CPA-1",
                    sourceID: "src",
                    subjectTypeID: "t",
                    label: "Working",
                    description: ""
                ),
                kind: .participation,
                typeLabel: "Participation",
                gridX: 0,
                gridY: 0,
                isCited: true,
                observations: [
                    CatalogObservation(
                        id: "obs-role",
                        ref: "OBS-R",
                        citationID: "cit-1",
                        subjectID: "b1",
                        propertyID: "p-role",
                        polarity: "positive",
                        valueText: text,
                        valueInteger: nil,
                        valueDateID: "",
                        valueNameID: "",
                        valueSubjectID: "",
                        valueTermID: "",
                        propertyKey: "role",
                        propertyLabel: "Role",
                        propertyValueType: "text"
                    ),
                ],
                rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
            )
        }
        func withPerson(_ label: String) -> EvidenceGraphPlacedBridge {
            EvidenceGraphPlacedBridge(
                subject: CatalogSubject(
                    id: "b1",
                    ref: "CPA-1",
                    sourceID: "src",
                    subjectTypeID: "t",
                    label: "Working",
                    description: ""
                ),
                kind: .participation,
                typeLabel: "Participation",
                gridX: 0,
                gridY: 0,
                isCited: true,
                observations: [
                    CatalogObservation(
                        id: "obs-person",
                        ref: "OBS-P",
                        citationID: "cit-1",
                        subjectID: "b1",
                        propertyID: "p-person",
                        polarity: ObservationPolarity.positive.rawValue,
                        valueText: label,
                        valueInteger: nil,
                        valueDateID: "",
                        valueNameID: "",
                        valueSubjectID: "s-person",
                        valueTermID: "",
                        propertyKey: "person",
                        propertyLabel: "Person",
                        propertyValueType: PropertyValueType.subject.rawValue
                    ),
                    CatalogObservation(
                        id: "obs-event",
                        ref: "OBS-E",
                        citationID: "cit-1",
                        subjectID: "b1",
                        propertyID: "p-event",
                        polarity: ObservationPolarity.positive.rawValue,
                        valueText: "Birth",
                        valueInteger: nil,
                        valueDateID: "",
                        valueNameID: "",
                        valueSubjectID: "s-event",
                        valueTermID: "",
                        propertyKey: "event",
                        propertyLabel: "Event",
                        propertyValueType: PropertyValueType.subject.rawValue
                    ),
                ],
                rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
            )
        }
        let shortPlaced = withPerson("Al")
        let longPlaced = withPerson(String(repeating: "great-grandparent ", count: 24))
        let short = restingHitMap(shortPlaced, in: snapshot(for: shortPlaced)).size.height
        let longLayout = restingHitMap(longPlaced, in: snapshot(for: longPlaced))
        let long = longLayout.size.height
        #expect(long > short)
        #expect(EvidenceBridgeCard.contentFrame(for: longPlaced, layout: longLayout).height == long)
    }

    /// Regression for #183: a frame floor taller than the painted bridge left
    /// bottom-approach terminals visible below the card.
    @Test func bridgeFrameTracksPaintedHeightWithoutFloor() {
        func placed(person: String, event: String) -> EvidenceGraphPlacedBridge {
            func observation(id: String, key: String, value: String) -> CatalogObservation {
                CatalogObservation(
                    id: id,
                    ref: "OBS-\(id)",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-\(key)",
                    polarity: "positive",
                    valueText: value,
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s-\(key)",
                    valueTermID: "",
                    propertyKey: key,
                    propertyLabel: key,
                    propertyValueType: "subject"
                )
            }
            return EvidenceGraphPlacedBridge(
                subject: CatalogSubject(
                    id: "b1",
                    ref: "CPA-1",
                    sourceID: "src",
                    subjectTypeID: "t",
                    label: "Working",
                    description: ""
                ),
                kind: .participation,
                typeLabel: "Participation",
                gridX: 0,
                gridY: 0,
                isCited: true,
                observations: [
                    observation(id: "person", key: "person", value: person),
                    observation(id: "event", key: "event", value: event),
                ],
                rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
            )
        }
        let shortPlaced = placed(person: "Al", event: "X")
        let longPlaced = placed(person: "Bartholomew", event: "the Baptism")
        let oneLine = restingHitMap(shortPlaced, in: snapshot(for: shortPlaced)).size.height
        let wrapped = restingHitMap(longPlaced, in: snapshot(for: longPlaced)).size.height
        let shell = EvidenceBridgeCardLayout.paddingTop
            + EvidenceBridgeCardLayout.headerHeightCited
            + EvidenceBridgeCardLayout.bodyGap
            + EvidenceCardRowLayout.hairline
            + EvidenceCardAddRowLayout.inStackHeight
        // Shell plus a single body line — the old 88 pt floor pinned both cases to 88.
        #expect(oneLine > shell)
        #expect(oneLine < shell + 30)
        #expect(wrapped > oneLine)
    }

    @Test func bottomApproachEndsUnderTheBridgeFill() {
        let bridge = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .location,
            typeLabel: "Location",
            gridX: 4,
            gridY: 2,
            isCited: true,
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.location.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let snap = snapshot(for: bridge)
        let bridgeLayout = restingHitMap(bridge, in: snap)
        let bridgeRect = EvidenceBridgeCard.contentFrame(for: bridge, layout: bridgeLayout)
        // Primary card directly below the bridge, so the edge climbs into its bottom.
        let primaryRect = CGRect(
            x: bridgeRect.midX - EvidenceSubjectCard.width / 2,
            y: bridgeRect.maxY + 160,
            width: EvidenceSubjectCard.width,
            height: restingHitMap(placedSubject(rows: 0)).size.height
        )
        let seg = GraphCanvasEdgeGeometry.segment(fromRect: primaryRect, toRect: bridgeRect)
        let paintedBottom = bridgeRect.minY + bridgeLayout.size.height
        #expect(abs(bridgeRect.maxY - paintedBottom) < 0.01)
        #expect(abs(seg.end.y - (paintedBottom - GraphCanvasEdgeGeometry.endpointTuck)) < 0.01)
        #expect(seg.end.y > bridgeRect.midY)
        #expect(bridgeRect.contains(seg.end))
    }

    @Test func bridgeOmitsCitationEditWhenCannotCite() {
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: 0,
            gridY: 0,
            isCited: true,
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let layout = restingHitMap(placed, in: snapshot(for: placed))
        let actions = EvidenceBridgeCard.actionTargets(for: placed, canCite: false, layout: layout)
        #expect(actions.contains(where: { $0.id == EvidenceBridgeCard.editActionID }))
        #expect(!actions.contains(where: { $0.id == EvidenceBridgeCard.editCitationActionID }))
    }

    @Test func citedBridgeCopyUsesTheFullSentence() {
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: 0,
            gridY: 0,
            isCited: true,
            observations: [
                CatalogObservation(
                    id: "obs-person",
                    ref: "OBS-P",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-person",
                    polarity: "positive",
                    valueText: "Jerry",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s-person",
                    valueTermID: "",
                    propertyKey: "person",
                    propertyLabel: "Person",
                    propertyValueType: "subject"
                ),
                CatalogObservation(
                    id: "obs-event",
                    ref: "OBS-E",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-event",
                    polarity: "positive",
                    valueText: "Birth",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s-event",
                    valueTermID: "",
                    propertyKey: "event",
                    propertyLabel: "Event",
                    propertyValueType: "subject"
                ),
                CatalogObservation(
                    id: "obs-role",
                    ref: "OBS-R",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-role",
                    polarity: "positive",
                    valueText: "subject",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "",
                    valueTermID: "term-subject",
                    propertyKey: "role",
                    propertyLabel: "Role",
                    propertyValueType: "term"
                ),
            ],
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let snap = snapshot(for: placed)
        let sentence = EvidenceBridgeEdgeSummary.sentence(for: placed, in: snap)
        #expect(sentence == L10n.EvidenceGraph.bridgeSummaryParticipation(
            person: "Jerry",
            role: "subject",
            event: "Birth"
        ))
        #expect(EvidenceBridgeCard.accessibilityLabel(for: placed, in: snap).contains("Jerry"))
        #expect(EvidenceBridgeCard.accessibilityLabel(for: placed, in: snap).contains("Birth"))
        #expect(
            restingHitMap(placed, in: snap).size.height
                > EvidenceBridgeCardLayout.paddingTop * 2
                + EvidenceBridgeCardLayout.headerHeightCited
                + EvidenceBridgeCardLayout.bodyGap
        )
    }

    @Test func hitRefreshTokenChangesWhenObservationIDIsReplaced() {
        func card(observationID: String) -> EvidenceGraphPlacedSubject {
            EvidenceGraphPlacedSubject(
                subject: CatalogSubject(
                    id: "s1",
                    ref: "CPR-1",
                    sourceID: "src",
                    subjectTypeID: "t",
                    label: "Alice",
                    description: ""
                ),
                kind: .person,
                typeLabel: "Person",
                gridX: 0,
                gridY: 0,
                isCited: true,
                observations: [
                    CatalogObservation(
                        id: observationID,
                        ref: "OBS-1",
                        citationID: "cit-1",
                        subjectID: "s1",
                        propertyID: "p1",
                        polarity: "positive",
                        valueText: "Farmer",
                        valueInteger: nil,
                        valueDateID: "",
                        valueNameID: "",
                        valueSubjectID: "",
                        valueTermID: "",
                        propertyKey: "occupation",
                        propertyLabel: "Occupation",
                        propertyValueType: "text"
                    ),
                ]
            )
        }
        let before = EvidenceGraphHitRefresh.token(subjects: [card(observationID: "obs-old")], bridges: [])
        let after = EvidenceGraphHitRefresh.token(subjects: [card(observationID: "obs-new")], bridges: [])
        #expect(before != after)
    }

    @Test func citedBridgeExposesAddPropertyWhenCanCite() {
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .relationship,
            typeLabel: "Relationship",
            gridX: 0,
            gridY: 0,
            isCited: true,
            observations: [
                CatalogObservation(
                    id: "obs-person",
                    ref: "OBS-P",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-person",
                    polarity: ObservationPolarity.positive.rawValue,
                    valueText: "Alice",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s1",
                    valueTermID: "",
                    propertyKey: "person",
                    propertyLabel: "Person",
                    propertyValueType: PropertyValueType.subject.rawValue
                ),
                CatalogObservation(
                    id: "obs-related",
                    ref: "OBS-R",
                    citationID: "cit-1",
                    subjectID: "b1",
                    propertyID: "p-related",
                    polarity: ObservationPolarity.positive.rawValue,
                    valueText: "John",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "s2",
                    valueTermID: "",
                    propertyKey: "related_to",
                    propertyLabel: "Related to",
                    propertyValueType: PropertyValueType.subject.rawValue
                ),
                CatalogObservation(
                    id: "obs-note",
                    ref: "OBS-N",
                    citationID: "cit-2",
                    subjectID: "b1",
                    propertyID: "p-note",
                    polarity: ObservationPolarity.positive.rawValue,
                    valueText: "Named in the household",
                    valueInteger: nil,
                    valueDateID: "",
                    valueNameID: "",
                    valueSubjectID: "",
                    valueTermID: "",
                    propertyKey: "remark",
                    propertyLabel: "Note",
                    propertyValueType: PropertyValueType.text.rawValue
                ),
            ],
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.relationship.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let snap = snapshot(for: placed)
        let extras = EvidenceBridgeCard.extraObservations(for: placed)
        #expect(extras.map(\.propertyKey) == ["remark"])
        let layout = restingHitMap(placed, in: snap)
        let actions = EvidenceBridgeCard.actionTargets(for: placed, canCite: true, layout: layout)
        #expect(actions.contains(where: { $0.id == EvidenceSubjectCard.addPropertyActionID }))
        #expect(actions.contains(where: {
            $0.id == EvidenceSubjectCard.editPropertyActionID(observationID: "obs-note")
        }))
        #expect(!actions.contains(where: {
            $0.id == EvidenceSubjectCard.editPropertyActionID(observationID: "obs-person")
        }))
        let baseline = EvidenceGraphPlacedBridge(
            subject: placed.subject,
            kind: placed.kind,
            typeLabel: placed.typeLabel,
            gridX: 0,
            gridY: 0,
            isCited: true,
            observations: placed.observations.filter { $0.propertyKey != "remark" },
            rule: placed.rule
        )
        #expect(layout.size.height > restingHitMap(baseline, in: snapshot(for: baseline)).size.height)
    }

    @Test func citedBridgeOmitsAddPropertyHitWhenCannotCite() {
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: 0,
            gridY: 0,
            isCited: true,
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let actions = EvidenceBridgeCard.actionTargets(
            for: placed,
            canCite: false,
            layout: restingHitMap(placed, in: snapshot(for: placed))
        )
        #expect(!actions.contains(where: { $0.id == EvidenceSubjectCard.addPropertyActionID }))
        #expect(!actions.contains(where: { $0.id.hasPrefix("editProperty.") }))
    }

    @Test func uncitedBridgeAddPropertySitsOnTheCardWhenCanCite() {
        let placed = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: "b1",
                ref: "CPA-1",
                sourceID: "src",
                subjectTypeID: "t",
                label: "Working",
                description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: 0,
            gridY: 0,
            isCited: false,
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let layout = restingHitMap(placed, in: snapshot(for: placed))
        let withCite = EvidenceBridgeCard.actionTargets(for: placed, canCite: true, layout: layout)
        #expect(withCite.contains(where: { $0.id == EvidenceSubjectCard.addPropertyActionID }))
        let noCite = EvidenceBridgeCard.actionTargets(for: placed, canCite: false, layout: layout)
        #expect(!noCite.contains(where: { $0.id == EvidenceSubjectCard.addPropertyActionID }))
    }

    @Test func cardWithoutLayoutHasNoTargetsOrEdges() {
        let subject = placedSubject(rows: 1)
        let bridge = placedBridge()
        #expect(EvidenceGraphEdgeLayer.primaryFrame(subject, offset: .zero, layouts: [:]) == nil)
        #expect(EvidenceGraphEdgeLayer.bridgeFrame(bridge, offset: .zero, layouts: [:]) == nil)
        #expect(EvidenceGraphDocumentBody.hitTargets(subjects: [subject], bridges: [bridge], layouts: [:], canCite: true).isEmpty)

        let layouts = [subject.id: restingHitMap(subject)]
        #expect(EvidenceGraphEdgeLayer.primaryFrame(subject, offset: .zero, layouts: layouts) != nil)
        let targets = EvidenceGraphDocumentBody.hitTargets(subjects: [subject], bridges: [bridge], layouts: layouts, canCite: true)
        #expect(targets.map(\.id) == [subject.id])
    }
}
