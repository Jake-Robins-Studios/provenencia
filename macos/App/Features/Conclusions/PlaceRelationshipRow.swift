import SwiftUI

/// One related Place on a Place detail: title, optional role, span, opens
/// the related page (S9-D7 / S9-40).
struct PlaceRelationshipRow: View {
    let relationship: CatalogPlaceRelationship
    /// Optional role line under the title (Succeeded / Succeeded by).
    var role: String? = nil
    /// The section's `ConclusionDetailRelationship.id` for this row: the stop and scroll id Back
    /// restores, and what an open writes onto the page's history entry.
    let anchorID: String
    /// The section's focus: `anchorID` when this row has the keyboard.
    let focus: FocusState<String?>.Binding
    @Environment(WorkspaceNavigation.self) private var navigation

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space4) {
                VStack(alignment: .leading, spacing: PVSpacing.space1) {
                    Text(verbatim: displayTitle)
                        .font(PVFont.body(size: PVTypeScale.bodySmall, weight: PVFontWeight.medium))
                        .foregroundStyle(PVColor.textPrimary)
                        .multilineTextAlignment(.leading)
                    if let role, !role.isEmpty {
                        Text(verbatim: role)
                            .font(PVFont.body(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textSecondary)
                    }
                    if !spanText.isEmpty {
                        Text(verbatim: spanText)
                            .font(PVFont.mono(size: PVTypeScale.caption))
                            .foregroundStyle(PVColor.textMuted)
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
        .id(anchorID)
        .focused(focus, equals: anchorID)
        .pvActivatesOnReturn(when: focus.wrappedValue == anchorID, open)
        .accessibilityLabel(Text(verbatim: accessibilityLabel))
        .accessibilityIdentifier("places.detail.relationship.\(relationship.id)")
    }

    private func open() {
        let location = WorkspaceLocation.conclusionDetail(
            .place, entityId: relationship.entity.id,
            ref: relationship.entity.ref,
            title: relationship.title.isEmpty ? nil : relationship.title
        )
        navigation.go(to: location, from: ConclusionSectionAnchor(part: .related, id: anchorID))
    }

    private var displayTitle: String { PlaceRelationshipDisplay.title(of: relationship) }

    private var spanText: String {
        PlaceRelationshipDisplay.line(for: relationship)
    }

    private var accessibilityLabel: String {
        PlaceRelationshipDisplay.spoken(relationship, role: role)
    }
}

/// A related place's words on a Place page: its date line (its dating, as the Event page's Date row words
/// one) and what VoiceOver says for the row.
enum PlaceRelationshipDisplay {
    /// The date line: the dating in words. Empty when the link and the place have none.
    static func line(for relationship: CatalogPlaceRelationship, locale: Locale = .autoupdatingCurrent) -> String {
        DateRowDisplay.line(dating: relationship.dating, locale: locale)
    }

    /// What VoiceOver says for the row: the title, the role and the date line.
    static func spoken(_ relationship: CatalogPlaceRelationship, role: String?, locale: Locale = .autoupdatingCurrent) -> String {
        var parts = [title(of: relationship)]
        if let role, !role.isEmpty { parts.append(role) }
        let dateLine = line(for: relationship, locale: locale)
        if !dateLine.isEmpty { parts.append(dateLine) }
        return parts.joined(separator: ", ")
    }

    static func title(of relationship: CatalogPlaceRelationship) -> String {
        let t = relationship.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? relationship.entity.ref : t
    }
}

/// One related-place row inside a Place detail section (S9-40).
struct ConclusionDetailRelationship: Equatable, Identifiable {
    var relationship: CatalogPlaceRelationship
    var role: String? = nil

    var id: String {
        if let role, !role.isEmpty {
            return "\(relationship.id)-\(role)"
        }
        return relationship.id
    }
}

/// One Place hierarchy section (Part of / Contains / Succession). Carries relationship
/// rows when Go filled them; otherwise the empty sentence.
struct ConclusionDetailSection: Equatable, Identifiable {
    var id: String
    var title: LocalizedStringResource
    var aside: String
    var emptyText: String
    var relationships: [ConclusionDetailRelationship] = []
    /// Contains remainder when the list is truncated (PLD-5).
    var omittedCount: Int = 0
}

/// A relationship section: header, rows when present, otherwise the empty sentence.
struct ConclusionDetailRelationshipSection: View {
    let section: ConclusionDetailSection

    @FocusState private var focused: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PVSectionHeader(title: section.title, aside: {
                Text(verbatim: section.aside)
                    .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(2)
            })
            if section.relationships.isEmpty {
                Text(verbatim: section.emptyText)
                    .font(PVFont.body(size: PVTypeScale.bodySmall, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, PVSpacing.space5)
            } else {
                ForEach(section.relationships) { row in
                    PlaceRelationshipRow(relationship: row.relationship, role: row.role, anchorID: row.id, focus: $focused)
                }
                if section.omittedCount > 0 {
                    Text(verbatim: L10n.Conclusions.placeContainsMore(section.omittedCount))
                        .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                        .foregroundStyle(PVColor.textMuted)
                        .padding(.vertical, PVSpacing.space3)
                }
            }
        }
        .conclusionAnchorRestore([.related], isReady: true, focus: $focused) { anchor in
            section.relationships.contains { $0.id == anchor.id }
                ? anchor.id : nil
        }
        .accessibilityElement(children: section.relationships.isEmpty ? .combine : .contain)
        .accessibilityLabel(
            section.relationships.isEmpty
                ? L10n.DesignSystem.spokenJoin(L10n.string(section.title), section.emptyText)
                : L10n.string(section.title)
        )
    }
}
