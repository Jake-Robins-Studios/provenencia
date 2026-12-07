import SwiftUI

/// The copy and row options of a Vitals block on a Person page (S17-21): what its header
/// says and whether its rows show the organization's type. Swift draws what the engine
/// sends; no view reads an organization type.
struct PersonAffiliationBlockDescriptor {
    var title: LocalizedStringResource
    var showsType: Bool
}

extension CatalogAffiliationBlock {
    var descriptor: PersonAffiliationBlockDescriptor {
        switch self {
        case .households:
            PersonAffiliationBlockDescriptor(title: L10n.Conclusions.householdsSection, showsType: false)
        case .affiliations:
            PersonAffiliationBlockDescriptor(title: L10n.Conclusions.affiliationsSection, showsType: true)
        }
    }
}

/// One block's rows: a Households or Affiliations block's content (S17-21).
struct PersonAffiliationBlockModel: Equatable, Identifiable {
    var block: CatalogAffiliationBlock
    var rows: [PersonAffiliationRowModel]

    var id: CatalogAffiliationBlock { block }
}

/// A Households or Affiliations block under a Person's Vitals rows (S17-21, board S17-D11): one
/// row per organization, in the engine's order. Nothing draws when the block has no rows.
struct PersonAffiliationsSection: View {
    let block: PersonAffiliationBlockModel

    @FocusState private var focused: String?

    var body: some View {
        if !block.rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                PVSectionHeader(
                    title: block.block.descriptor.title,
                    meta: L10n.Conclusions.organizationRowsCount(block.rows.count)
                )
                ForEach(block.rows) { row in
                    PersonAffiliationRow(model: row, focus: $focused)
                }
            }
            .conclusionAnchorRestore([.related], isReady: true, focus: $focused) { anchor in
                block.rows.contains { $0.id == anchor.id } ? anchor.id : nil
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(block.block.descriptor.title)
        }
    }
}

/// One organization: its mark, its title, a type line (when the block shows it), a line per
/// membership (role, dating) and a chevron; the whole row opens the Organization page. Built as `PlaceRelationshipRow`.
struct PersonAffiliationRow: View {
    let model: PersonAffiliationRowModel
    /// The section's focus: `model.id` when this row has the keyboard.
    let focus: FocusState<String?>.Binding
    @Environment(WorkspaceNavigation.self) private var navigation

    var body: some View {
        Button(action: open) {
            HStack(alignment: .center, spacing: PVSpacing.space4) {
                PVThumbnail(ConclusionListRow.thumbnail(mark: OrganizationsList.mark), size: 32)
                VStack(alignment: .leading, spacing: PVSpacing.space1) {
                    PVTitleText(model.title)
                        .foregroundStyle(PVColor.textPrimary)
                    ForEach(Array(model.textLines.enumerated()), id: \.offset) { _, line in
                        ConclusionListTextLine(text: line, italic: false)
                            .font(PVFont.body(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                PVIcon(.chevronForward, size: 12)
                    .foregroundStyle(PVColor.textMuted)
            }
            .padding(.vertical, PVSpacing.space4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PVFocusRingButtonStyle())
        .id(model.id)
        .focused(focus, equals: model.id)
        .pvActivatesOnReturn(when: focus.wrappedValue == model.id, open)
        .help(model.accessibilityLabel)
        .accessibilityLabel(Text(verbatim: model.accessibilityLabel))
        .accessibilityIdentifier("persons.detail.affiliation.\(model.id)")
    }

    private func open() {
        navigation.go(to: model.location, from: ConclusionSectionAnchor(part: .related, id: model.id))
    }
}

/// One organization as a Households or Affiliations block draws it (S17-21): its title, a type
/// line when the block shows one, a line per membership of the person's role and dating, and
/// where a click goes. Worded from the engine's summary; the engine sends no copy.
struct PersonAffiliationRowModel: Equatable, Identifiable {
    /// The organization's id: the row's stop for Back.
    var id: String
    var title: PVTitleSource
    /// "Military"; empty when the block hides the type or the organization has none.
    var typeLine: String
    /// "Private · 1917–1918": one per membership with a role or a dating, in the engine's order.
    var lines: [String]
    var accessibilityLabel: String
    var location: WorkspaceLocation

    /// The type line, then the membership lines: what the row draws under its title.
    var textLines: [String] { (typeLine.isEmpty ? [] : [typeLine]) + lines }

    init(_ affiliation: CatalogAffiliation, descriptor: PersonAffiliationBlockDescriptor, locale: Locale = .autoupdatingCurrent) {
        let organization = affiliation.organization
        let type = descriptor.showsType ? OrganizationTypeDisplay.line(organization) : ""
        let parts: [(role: String, dating: String)] = affiliation.memberships.map {
            (
                $0.role.flatMap { PropertyTermDisplay.name($0, propertyKey: SeededPropertyKey.membershipRole) } ?? "",
                DateRowDisplay.line(dating: $0.dating, locale: locale)
            )
        }
        id = organization.entity.id
        title = OrganizationsList.titleSource(organization)
        typeLine = type
        lines = parts.map { L10n.DesignSystem.factsJoin([$0.role, $0.dating]) }.filter { !$0.isEmpty }
        let spokenLines = parts.compactMap { L10n.DesignSystem.spokenJoin([$0.role, $0.dating]) }
        accessibilityLabel = L10n.DesignSystem.spokenJoin([title.spokenText, type] + spokenLines) ?? title.spokenText
        location = OrganizationsList.location(organization)
    }
}
