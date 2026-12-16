import Foundation
import SwiftUI
import Testing
@testable import Provenencia

@MainActor
struct PersonsListTests {
    private func summary(_ ref: String, name: String? = nil, label: String = "") -> CatalogPersonSummary {
        CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: "id-\(ref)", ref: ref, subjectTypeID: "t", label: label),
            name: name.map { CatalogNameValue(form: $0) },
            nameValueCount: name == nil ? 0 : 1,
            titleSource: name == nil ? (label.isEmpty ? .ref : .label) : .name
        )
    }

    @Test func loadingAreaFitsTheListArea() {
        let host = NSHostingController(rootView: PVListPageArea.loadingArea(gutter: 32, detailWidth: PVLastUpdated.columnWidth))
        let size = host.sizeThatFits(in: CGSize(width: 1000, height: 700))
        #expect(size.height == 700)
    }

    @Test func listThumbIsTheLikenessPath() {
        var withLikeness = summary("PER-1", name: "A")
        withLikeness.pictureImageRelPath = "objects/ab/cd.png"
        #expect(PersonsList.thumbnailRelPath(withLikeness) == "objects/ab/cd.png")
        #expect(PersonsList.thumbnailRelPath(summary("PER-2")) == "")
        let event = CatalogEventSummary(entity: CatalogCanonicalEntity(id: "e", ref: "EVT-1", subjectTypeID: "t", label: ""), title: CatalogEventTitle(rule: .ref, ref: "EVT-1"))
        #expect(EventsList.thumbnailRelPath(event) == "")
        var pictured = event
        pictured.pictureImageRelPath = "objects/12/34.png"
        #expect(EventsList.thumbnailRelPath(pictured) == "objects/12/34.png")
        let place = CatalogPlaceSummary(entity: CatalogCanonicalEntity(id: "p", ref: "PLC-1", subjectTypeID: "t", label: ""))
        #expect(PlacesList.thumbnailRelPath(place) == "")
        var picturedPlace = place
        picturedPlace.pictureImageRelPath = "objects/56/78.png"
        #expect(PlacesList.thumbnailRelPath(picturedPlace) == "objects/56/78.png")
    }

    private func listThumb<K: ConclusionListKind>(_: K.Type, _ row: K.Row) -> String {
        K.thumbnailRelPath(row)
    }

    @Test func listThumbDispatchesThroughTheKind() {
        var withLikeness = summary("PER-1", name: "A")
        withLikeness.pictureImageRelPath = "objects/ab/cd.png"
        #expect(listThumb(PersonsList.self, withLikeness) == "objects/ab/cd.png")
        let event = CatalogEventSummary(entity: CatalogCanonicalEntity(id: "e", ref: "EVT-1", subjectTypeID: "t", label: ""), title: CatalogEventTitle(rule: .ref, ref: "EVT-1"))
        #expect(listThumb(EventsList.self, event) == "")
    }

    @Test func titleSourceFallsBackNameThenLabelThenRef() {
        #expect(PersonTitleDisplay.titleSource(summary("PER-1", name: "James Robins", label: "Grandpa")) == .name("James Robins"))
        #expect(PersonTitleDisplay.titleSource(summary("PER-2", label: "Unknown father")) == .label("Unknown father"))
        #expect(PersonTitleDisplay.titleSource(summary("PER-3")) == .ref("PER-3"))
        #expect(PersonTitleDisplay.title(summary("PER-3")) == "PER-3")
    }

    @Test func rowAccessibilityLabelReadsTitleThenRef() {
        let label = ConclusionListRow.accessibilityLabel(.name("James Robins"), ref: "PER-7KD45")
        #expect(label == "James Robins, PER-7KD45")
    }

    @Test func presentationFollowsTheHandleState() {
        let rows = [summary("PER-1", name: "A"), summary("PER-2", name: "B")]
        let none: QueryRead<[CatalogPersonSummary]> = .loading
        let empty: QueryRead<[CatalogPersonSummary]> = .loaded([])
        #expect(ConclusionListPresentation(none, isFetching: false) == .loading)
        #expect(ConclusionListPresentation(empty, isFetching: false) == .empty)
        #expect(ConclusionListPresentation(.loaded(rows), isFetching: false) == .rows(rows, refreshing: false))
        #expect(ConclusionListPresentation(.loaded(rows), isFetching: true) == .rows(rows, refreshing: true))
    }

    @Test func emptyListShowsEmptyStateWhileAMergeRuns() {
        let empty: QueryRead<[CatalogPersonSummary]> = .loaded([])
        #expect(ConclusionListPresentation(empty, isFetching: true) == .empty)
    }

    @Test func headerMetaCountsAndShowsRefreshing() {
        let one = [summary("PER-1", name: "A")]
        let two = one + [summary("PER-2")]
        #expect(ConclusionListPresentation.rows(one, refreshing: false).meta(
            count: L10n.Workspace.personCount, refreshing: PersonsList.refreshingMeta
        ) == "1 person")
        #expect(ConclusionListPresentation.rows(two, refreshing: false).meta(
            count: L10n.Workspace.personCount, refreshing: PersonsList.refreshingMeta
        ) == "2 persons")
        #expect(ConclusionListPresentation.rows(two, refreshing: true).meta(
            count: L10n.Workspace.personCount, refreshing: PersonsList.refreshingMeta
        ) == "2 persons · refreshing")
        #expect(ConclusionListPresentation<[CatalogPersonSummary]>.empty.meta(
            count: L10n.Workspace.personCount, refreshing: PersonsList.refreshingMeta
        ) == nil)
        #expect(ConclusionListPresentation<[CatalogPersonSummary]>.loading.meta(
            count: L10n.Workspace.personCount, refreshing: PersonsList.refreshingMeta
        ) == nil)
    }

    @Test func eventsHeaderMetaNamesTheDateSort() {
        let one = [CatalogEventSummary(entity: CatalogCanonicalEntity(id: "e1", ref: "EVT-1", subjectTypeID: "t", label: ""), title: CatalogEventTitle(rule: .ref, ref: "EVT-1"))]
        let two = one + [CatalogEventSummary(entity: CatalogCanonicalEntity(id: "e2", ref: "EVT-2", subjectTypeID: "t", label: ""), title: CatalogEventTitle(rule: .ref, ref: "EVT-2"))]
        #expect(ConclusionListPresentation.rows(one, refreshing: false).meta(
            count: L10n.Workspace.eventCount, refreshing: EventsList.refreshingMeta
        ) == "1 event · by date")
        #expect(ConclusionListPresentation.rows(two, refreshing: false).meta(
            count: L10n.Workspace.eventCount, refreshing: EventsList.refreshingMeta
        ) == "2 events · by date")
        #expect(ConclusionListPresentation.rows(two, refreshing: true).meta(
            count: L10n.Workspace.eventCount, refreshing: EventsList.refreshingMeta
        ) == "2 events · by date · refreshing")
    }

    @Test func rowOpensThePersonDetailPlace() {
        let location = WorkspaceLocation.conclusionDetail(.person, entityId: "id-PER-1", ref: "PER-1", title: "James Robins")
        #expect(location.section == .persons)
        #expect(location.entityId == "id-PER-1")
        let place = PlaceRegistry.standard.resolve(location, project: ProjectKey(projectDir: "/tmp/p.provenencia"))
        #expect(place?.presentation == .conclusionDetail(.person))
        #expect(place?.queryKeys == [
            .conclusionDetail(project: ProjectKey(projectDir: "/tmp/p.provenencia"), entityId: "id-PER-1"),
        ])
        let list = PlaceRegistry.standard.resolve(.sectionRoot(.persons), project: ProjectKey(projectDir: "/tmp/p.provenencia"))
        #expect(list?.presentation == .conclusionList(.person))
        #expect(list?.queryKeys == [.conclusionList(project: ProjectKey(projectDir: "/tmp/p.provenencia"), kind: .person)])
    }

    @Test func personDetailRoundTripsThroughHistoryAndOldHistoryStillDecodes() throws {
        let location = WorkspaceLocation.conclusionDetail(.person, entityId: "id-PER-1", ref: "PER-1", title: "James Robins")
        let data = try JSONEncoder().encode(location)
        let decoded = try JSONDecoder().decode(WorkspaceLocation.self, from: data)
        #expect(decoded == location)
        #expect(decoded.entityId == "id-PER-1")
        let old = try JSONDecoder().decode(WorkspaceLocation.self, from: Data(#"{"section":"persons"}"#.utf8))
        #expect(old.entityId == nil)
        #expect(old != location)
    }
}

/// Each kind's list contract: identifier roots and query keys stay per kind.
struct ConclusionListKindTests {
    private let project = ProjectKey(projectDir: "/tmp/p.provenencia")

    @Test func eachKindKeepsItsOwnPlaceAndIdentifiers() {
        #expect(PersonsList.key(project: project) == .conclusionList(project: project, kind: .person))
        #expect(EventsList.key(project: project) == .conclusionList(project: project, kind: .event))
        #expect(PlacesList.key(project: project) == .conclusionList(project: project, kind: .place))
        #expect([PersonsList.identifierRoot, EventsList.identifierRoot, PlacesList.identifierRoot] == ["persons", "events", "places"])
    }

    @Test func eventsRowSecondLine() {
        func place(_ id: String, _ name: String) -> CatalogChainedPlace {
            CatalogChainedPlace(
                entity: CatalogCanonicalEntity(id: id, ref: "PLC-\(id)", subjectTypeID: "t", label: ""), names: [name]
            )
        }
        var event = CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: "ev1", ref: "EVT-1", subjectTypeID: "t", label: ""),
            dating: CatalogEventDating(
                kind: .occurrence, low: CatalogDateValueInput(kind: "point", startYear: 1844, startMonth: 6, startDay: 4)
            ),
            places: [place("1", "Bremen"), place("2", "Hamburg"), place("3", "Lübeck")],
            title: CatalogEventTitle(rule: .typeAtPlace, ref: "EVT-1", typeLabel: "Marriage", place: "Bremen")
        )
        let en = Locale(identifier: "en_US")
        let full = EventSecondaryDisplay.content(event, locale: en)
        #expect(full == EventSecondaryDisplay.Content(date: "4 Jun 1844", place: "Bremen"))
        event.places = []
        #expect(EventSecondaryDisplay.content(event, locale: en)
            == EventSecondaryDisplay.Content(date: "4 Jun 1844", place: ""))
        event.dating = CatalogEventDating()
        #expect(EventSecondaryDisplay.content(event, locale: en)
            == EventSecondaryDisplay.Content(date: "", place: ""))
        #expect(EventSecondaryDisplay.line(event, locale: en) == "")
    }

    @Test func rowLabelsSpeakOnlyTheShownPlace() {
        let york = CatalogCanonicalEntity(id: "pl1", ref: "PLC-1", subjectTypeID: "t", label: "")
        let kingston = CatalogCanonicalEntity(id: "pl2", ref: "PLC-2", subjectTypeID: "t", label: "")
        let places = [
            CatalogChainedPlace(entity: york, names: ["York"]),
            CatalogChainedPlace(entity: kingston, names: ["Kingston"]),
        ]
        var person = CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PER-1", subjectTypeID: "t", label: ""),
            name: CatalogNameValue(form: "James Robins"), nameValueCount: 1
        )
        person.birth.places = places
        #expect(!PersonsList.accessibilityLabel(person).contains("more place"))
        person.birth.places = [places[0]]
        #expect(!PersonsList.accessibilityLabel(person).contains("more place"))
        // Birth then death, each with its own place.
        person.birth.date = CatalogDateValueInput(kind: "point", startYear: 1817)
        person.death = CatalogLifeFacts(
            date: CatalogDateValueInput(kind: "point", startYear: 1880), dateCount: 1, places: [places[1]]
        )
        let spoken = PersonsList.accessibilityLabel(person)
        let found = ["1817", "York", "1880", "Kingston"].compactMap { spoken.range(of: $0)?.lowerBound }
        #expect(found.count == 4 && found == found.sorted())

        let event = CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: "ev1", ref: "EVT-1", subjectTypeID: "t", label: ""),
            places: places,
            title: CatalogEventTitle(rule: .typeAtPlace, ref: "EVT-1", typeLabel: "Fire", place: "York")
        )
        let en = Locale(identifier: "en_US")
        #expect(EventsList.accessibilityLabel(event).hasSuffix("York"))
        #expect(EventsList.spokenLine(event, orders: NameFormatOrders(), locale: en).hasSuffix("York"))
        let placeless = CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: "ev2", ref: "EVT-2", subjectTypeID: "t", label: ""),
            title: CatalogEventTitle(rule: .typeAtPlace, ref: "EVT-2", typeLabel: "Fire", place: "")
        )
        let head = L10n.Workspace.eventRowAccessibility(
            title: EventTitleDisplay.titleSource(placeless, locale: en, orders: NameFormatOrders()).text,
            date: EventSecondaryDisplay.content(placeless, locale: en).date,
            ref: "EVT-2"
        )
        #expect(EventsList.accessibilityLabel(placeless, orders: NameFormatOrders(), locale: en) == head)
    }
}
