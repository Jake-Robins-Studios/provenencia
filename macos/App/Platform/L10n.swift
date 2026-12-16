import Foundation

// MARK: - Resolution

extension L10n {
    /// Resolves `resource` to a `String` through the bundle's cached string table.
    ///
    /// Use this, not `String(localized:)`, whenever copy is needed as a `String`.
    /// `String(localized: LocalizedStringResource)` asks the bundle for explicit
    /// localizations, a path that re-reads and re-parses the whole
    /// `Localizable.strings` table on every call (~1.5 ms against ~1 µs here).
    /// Called from view bodies, that cost lands on every frame. `Text(resource)`
    /// resolves through SwiftUI and does not need this.
    ///
    /// Only static resources resolve here: a resource with interpolated
    /// arguments carries values this lookup cannot read, so give it a `%@`
    /// catalog format and a ``format(_:_:)`` helper instead. Every key must be
    /// in the catalog (checked by `scripts/check-localizable-xcstrings.py`);
    /// a missing key resolves to the key itself, as it does in Foundation.
    static func string(_ resource: LocalizedStringResource) -> String {
        string(resource, in: .main)
    }

    /// ``string(_:)`` against a specific bundle — the seam tests use to resolve
    /// through a bundle with other localizations.
    static func string(_ resource: LocalizedStringResource, in bundle: Bundle) -> String {
        let resolved = bundle.localizedString(forKey: resource.key, value: nil, table: resource.table)
        // Only semantic keys (`evidenceGraph.subject.addProperty`) belong in the
        // catalog; English-as-key resources in previews and test fixtures
        // ("Delete field") resolve to their key by design.
        assert(
            resolved != resource.key || !isSemanticKey(resource.key),
            "L10n key missing from the String Catalog: \(resource.key)"
        )
        return resolved
    }

    /// A dotted catalog key such as `evidenceGraph.subject.addProperty`, as
    /// `scripts/check-localizable-xcstrings.py` defines it.
    private static func isSemanticKey(_ key: String) -> Bool {
        key.first?.isLowercase == true && key.contains(".") && !key.contains(" ")
    }

    /// Resolves the catalog format behind `resource` and fills in `arguments`,
    /// in a locale whose language matches the localization that was resolved.
    ///
    /// Plural and other catalog variations pick their form from the locale's
    /// language, so formatting with a locale in another language silently applies
    /// the wrong rules. Always format L10n copy here rather than calling
    /// `String(format:)` yourself.
    static func format(_ resource: LocalizedStringResource, _ arguments: any CVarArg...) -> String {
        format(resource, in: .main, locale: formattingLocale, arguments: arguments)
    }

    /// ``format(_:_:)`` with a caller-chosen formatting locale, for helpers whose
    /// callers format values (such as dates) for a specific locale. The copy itself
    /// still resolves from the bundle's localization.
    static func format(_ resource: LocalizedStringResource, locale: Locale, _ arguments: any CVarArg...) -> String {
        format(resource, in: .main, locale: locale, arguments: arguments)
    }

    /// The one place L10n copy is formatted. `locale` must share the language of
    /// the localization `bundle` resolves, or plural variations pick the wrong form.
    static func format(
        _ resource: LocalizedStringResource,
        in bundle: Bundle,
        locale: Locale,
        arguments: [any CVarArg]
    ) -> String {
        String(format: string(resource, in: bundle), locale: locale, arguments: arguments)
    }

    /// `parts` joined as the locale's list reads ("A, B and C"); `parts.joined(separator: ", ")`
    /// when the formatter has none. Names a sentence lists go through here, so no feature
    /// hand-rolls the join.
    static func list(_ parts: [String], locale: Locale = .autoupdatingCurrent) -> String {
        let formatter = ListFormatter()
        formatter.locale = locale
        return formatter.string(from: parts) ?? parts.joined(separator: ", ")
    }

    /// `Locale.current`, with its language replaced by the bundle's resolved
    /// localization when the two differ (for example, a per-app language set in
    /// System Settings). Region formatting preferences are kept.
    static var formattingLocale: Locale {
        formattingLocale(current: .current, resolvedLocalization: Bundle.main.preferredLocalizations.first)
    }

    static func formattingLocale(current: Locale, resolvedLocalization: String?) -> Locale {
        guard let resolvedLocalization else { return current }
        let resolved = Locale.Language(identifier: resolvedLocalization)
        guard current.language.languageCode != resolved.languageCode else { return current }
        var components = Locale.Components(locale: current)
        // Language and script only: languageComponents also carries the region.
        components.languageComponents.languageCode = resolved.languageCode
        components.languageComponents.script = resolved.script
        return Locale(components: components)
    }
}

enum L10n {
    /// One primary kind's copy, every phrase whole (`add-localized-string`). A kind's
    /// phrases are one entry here and one `PrimaryKindDescriptor`; a new kind's steps are the
    /// "A primary kind in Swift" row of "Adding a primary kind" in `add-seeded-vocabulary`.
    struct PrimaryKindCopy: Sendable {
        let promoteSection, promoteNew, promoteSearchPlaceholder, promoteSearchNoMatches, promoteDuplicateBody: LocalizedStringResource
        let graphTool, graphArmedHint, graphAddTitle, graphEditTitle, graphDefaultLabel: LocalizedStringResource
        let openPage, openAccessibility: LocalizedStringResource
        let unpromoteKeeps, unpromoteCheckFailed, unpromoteDeletes: LocalizedStringResource
        let searchHit: LocalizedStringResource
        /// The workspace section's title: the sidebar row, the history row and the page's crumb.
        let sectionTitle: LocalizedStringResource
        /// The research label dialog's subtitle: the one sentence with the kind's noun.
        let researchLabelSubtitle: LocalizedStringResource
        /// The line a record page of the kind leaves with when its record was deleted or merged;
        /// nil says the generic `L10n.Errors.conclusionDetailsNotFound`.
        let goneNotice: LocalizedStringResource?
        /// Promote's research label field: its spoken label, what the row's record lacks (after the ref),
        /// and the placeholder.
        let promoteLabelPrompt, promoteLabelMissing, promoteLabelPlaceholder: LocalizedStringResource

        static let person = PrimaryKindCopy(
            promoteSection: LocalizedStringResource("promote.page.kind.person", defaultValue: "People", comment: "Promote section of person rows"),
            promoteNew: LocalizedStringResource("promote.new.person", defaultValue: "New Person", comment: "Promote target choice: mint a new handle"),
            promoteSearchPlaceholder: LocalizedStringResource("promote.search.placeholder.person", defaultValue: "Search people", comment: "Placeholder of the Promote record search field for this kind"),
            promoteSearchNoMatches: LocalizedStringResource("promote.search.noMatches.person", defaultValue: "No people match “%@”", comment: "Line of the Promote record search list when nothing of this kind matches; argument is the typed query"),
            promoteDuplicateBody: LocalizedStringResource("promote.warning.duplicateBody.person", defaultValue: "These may be the same person. Combine them on the Evidence graph, or pick another target for one row.", comment: "Warning body when two person rows may be the same person"),
            graphTool: LocalizedStringResource("evidenceGraph.palette.person", defaultValue: "Add person", comment: "Evidence graph palette tool to place a Person subject"),
            graphArmedHint: LocalizedStringResource("evidenceGraph.armed.hintPerson", defaultValue: "Click the grid to place a person", comment: "Banner when Add person is armed"),
            graphAddTitle: LocalizedStringResource("evidenceGraph.create.personTitle", defaultValue: "Add person", comment: "Create-subject dialog title when placing a Person"),
            graphEditTitle: LocalizedStringResource("evidenceGraph.edit.personTitle", defaultValue: "Edit person", comment: "Edit-subject dialog title for a Person"),
            graphDefaultLabel: LocalizedStringResource("evidenceGraph.create.defaultLabelPerson", defaultValue: "New person", comment: "Prefill label when creating a Person from the palette"),
            openPage: LocalizedStringResource("evidenceGraph.subject.openHandlePage.person", defaultValue: "Open person page", comment: "Evidence card footer, beside the record's ref, when the record has no stored name"),
            openAccessibility: LocalizedStringResource("evidenceGraph.subject.openHandleAccessibility.person", defaultValue: "Open person %@", comment: "VoiceOver action on a promoted card that opens its handle page; argument is the handle's title and ref (e.g. John Smith, PER-7KD45), or the ref alone"),
            unpromoteKeeps: LocalizedStringResource("unpromote.confirmMessage.person", defaultValue: "This promotion is removed. The cards stay on the graph, and the person stays.", comment: "Message of the Unpromote confirm when the person keeps another record"),
            unpromoteCheckFailed: LocalizedStringResource("unpromote.confirmPreflightFailed.person", defaultValue: "The check for whether this person is deleted could not run. Confirming may still delete this person. The cards stay on the graph.", comment: "Unpromote confirm when GetUnpromoteImpact fails for a person"),
            unpromoteDeletes: LocalizedStringResource("unpromote.confirmMessageDeletes.person", defaultValue: "%@ has no other records, so this person is deleted. The cards stay on the graph.", comment: "Unpromote confirm when the Person handle is deleted; argument is the titled record, as in John Smith (PER-7KD45)"),
            searchHit: LocalizedStringResource("workspace.omnibar.kind.person", defaultValue: "Person", comment: "Kind chip on an omnibar hit for a Person"),
            sectionTitle: L10n.Workspace.personsTitle,
            researchLabelSubtitle: LocalizedStringResource(
                "conclusions.researchLabel.subtitle.persons",
                defaultValue: "A custom label to help identify persons whose researched name is unknown or non-existent.",
                comment: "Subtitle of the research label dialog on a Person page"
            ),
            goneNotice: LocalizedStringResource(
                "conclusions.person.gone",
                defaultValue: "This person no longer exists. They may have been merged into another person.",
                comment: "Toast and notice when a Person page's person was deleted or merged"
            ),
            promoteLabelPrompt: LocalizedStringResource("promote.label.prompt.person", defaultValue: "This person has no name. Add a research label?", comment: "VoiceOver label of the Promote research label field on person rows"),
            promoteLabelMissing: LocalizedStringResource("promote.label.missing.person", defaultValue: "no name", comment: "Promote row, after the ref: what the person card lacks, so a research label is offered; follows a middle dot"),
            promoteLabelPlaceholder: LocalizedStringResource("promote.label.placeholder.person", defaultValue: "e.g. Mother of James", comment: "Placeholder of the Promote research label field on person rows")
        )

        static let event = PrimaryKindCopy(
            promoteSection: LocalizedStringResource("promote.page.kind.event", defaultValue: "Events", comment: "Promote section of event rows"),
            promoteNew: LocalizedStringResource("promote.new.event", defaultValue: "New Event", comment: "Promote target choice: mint a new handle"),
            promoteSearchPlaceholder: LocalizedStringResource("promote.search.placeholder.event", defaultValue: "Search events", comment: "Placeholder of the Promote record search field for this kind"),
            promoteSearchNoMatches: LocalizedStringResource("promote.search.noMatches.event", defaultValue: "No events match “%@”", comment: "Line of the Promote record search list when nothing of this kind matches; argument is the typed query"),
            promoteDuplicateBody: LocalizedStringResource("promote.warning.duplicateBody.event", defaultValue: "These may be the same event. Combine them on the Evidence graph, or pick another target for one row.", comment: "Warning body when two event rows may be the same event"),
            graphTool: LocalizedStringResource("evidenceGraph.palette.event", defaultValue: "Add event", comment: "Evidence graph palette tool to place an Event subject"),
            graphArmedHint: LocalizedStringResource("evidenceGraph.armed.hintEvent", defaultValue: "Click the grid to place an event", comment: "Banner when Add event is armed"),
            graphAddTitle: LocalizedStringResource("evidenceGraph.create.eventTitle", defaultValue: "Add event", comment: "Create-subject dialog title when placing an Event"),
            graphEditTitle: LocalizedStringResource("evidenceGraph.edit.eventTitle", defaultValue: "Edit event", comment: "Edit-subject dialog title for an Event"),
            graphDefaultLabel: LocalizedStringResource("evidenceGraph.create.defaultLabelEvent", defaultValue: "New event", comment: "Prefill label when creating an Event from the palette"),
            openPage: LocalizedStringResource("evidenceGraph.subject.openHandlePage.event", defaultValue: "Open event page", comment: "Evidence card footer, beside the record's ref, when the record has no stored name"),
            openAccessibility: LocalizedStringResource("evidenceGraph.subject.openHandleAccessibility.event", defaultValue: "Open event %@", comment: "VoiceOver action on a promoted card that opens its handle page; argument is the handle's title and ref (e.g. John Smith, PER-7KD45), or the ref alone"),
            unpromoteKeeps: LocalizedStringResource("unpromote.confirmMessage.event", defaultValue: "This promotion is removed. The cards stay on the graph, and the event stays.", comment: "Message of the Unpromote confirm when the event keeps another record"),
            unpromoteCheckFailed: LocalizedStringResource("unpromote.confirmPreflightFailed.event", defaultValue: "The check for whether this event is deleted could not run. Confirming may still delete this event. The cards stay on the graph.", comment: "Unpromote confirm when GetUnpromoteImpact fails for an event"),
            unpromoteDeletes: LocalizedStringResource("unpromote.confirmMessageDeletes.event", defaultValue: "%@ has no other records, so this event is deleted. The cards stay on the graph.", comment: "Unpromote confirm when the Event handle is deleted; argument is the titled record, as in John Smith (PER-7KD45)"),
            searchHit: LocalizedStringResource("workspace.omnibar.kind.event", defaultValue: "Event", comment: "Kind chip on an omnibar hit for an Event"),
            sectionTitle: L10n.Workspace.eventsTitle,
            researchLabelSubtitle: LocalizedStringResource(
                "conclusions.researchLabel.subtitle.events",
                defaultValue: "A custom label to help identify events whose researched name is unknown or non-existent.",
                comment: "Subtitle of the research label dialog on an Event page"
            ),
            goneNotice: nil,
            promoteLabelPrompt: LocalizedStringResource("promote.label.prompt.event", defaultValue: "This event has no name. Add a research label?", comment: "VoiceOver label of the Promote research label field on event rows"),
            promoteLabelMissing: LocalizedStringResource("promote.label.missing.event", defaultValue: "no name", comment: "Promote row, after the ref: what the event card lacks, so a research label is offered; follows a middle dot"),
            promoteLabelPlaceholder: LocalizedStringResource("promote.label.placeholder.event", defaultValue: "e.g. The Smith wedding", comment: "Placeholder of the Promote research label field on event rows")
        )

        static let place = PrimaryKindCopy(
            promoteSection: LocalizedStringResource("promote.page.kind.place", defaultValue: "Places", comment: "Promote section of place rows"),
            promoteNew: LocalizedStringResource("promote.new.place", defaultValue: "New Place", comment: "Promote target choice: mint a new handle"),
            promoteSearchPlaceholder: LocalizedStringResource("promote.search.placeholder.place", defaultValue: "Search places", comment: "Placeholder of the Promote record search field for this kind"),
            promoteSearchNoMatches: LocalizedStringResource("promote.search.noMatches.place", defaultValue: "No places match “%@”", comment: "Line of the Promote record search list when nothing of this kind matches; argument is the typed query"),
            promoteDuplicateBody: LocalizedStringResource("promote.warning.duplicateBody.place", defaultValue: "These may be the same place. Combine them on the Evidence graph, or pick another target for one row.", comment: "Warning body when two place rows may be the same place"),
            graphTool: LocalizedStringResource("evidenceGraph.palette.place", defaultValue: "Add place", comment: "Evidence graph palette tool to place a Place subject"),
            graphArmedHint: LocalizedStringResource("evidenceGraph.armed.hintPlace", defaultValue: "Click the grid to place a place", comment: "Banner when Add place is armed"),
            graphAddTitle: LocalizedStringResource("evidenceGraph.create.placeTitle", defaultValue: "Add place", comment: "Create-subject dialog title when placing a Place"),
            graphEditTitle: LocalizedStringResource("evidenceGraph.edit.placeTitle", defaultValue: "Edit place", comment: "Edit-subject dialog title for a Place"),
            graphDefaultLabel: LocalizedStringResource("evidenceGraph.create.defaultLabelPlace", defaultValue: "New place", comment: "Prefill label when creating a Place from the palette"),
            openPage: LocalizedStringResource("evidenceGraph.subject.openHandlePage.place", defaultValue: "Open place page", comment: "Evidence card footer, beside the record's ref, when the record has no stored name"),
            openAccessibility: LocalizedStringResource("evidenceGraph.subject.openHandleAccessibility.place", defaultValue: "Open place %@", comment: "VoiceOver action on a promoted card that opens its handle page; argument is the handle's title and ref (e.g. John Smith, PER-7KD45), or the ref alone"),
            unpromoteKeeps: LocalizedStringResource("unpromote.confirmMessage.place", defaultValue: "This promotion is removed. The cards stay on the graph, and the place stays.", comment: "Message of the Unpromote confirm when the place keeps another record"),
            unpromoteCheckFailed: LocalizedStringResource("unpromote.confirmPreflightFailed.place", defaultValue: "The check for whether this place is deleted could not run. Confirming may still delete this place. The cards stay on the graph.", comment: "Unpromote confirm when GetUnpromoteImpact fails for a place"),
            unpromoteDeletes: LocalizedStringResource("unpromote.confirmMessageDeletes.place", defaultValue: "%@ has no other records, so this place is deleted. The cards stay on the graph.", comment: "Unpromote confirm when the Place handle is deleted; argument is the titled record, as in John Smith (PER-7KD45)"),
            searchHit: LocalizedStringResource("workspace.omnibar.kind.place", defaultValue: "Place", comment: "Kind chip on an omnibar hit for a Place"),
            sectionTitle: L10n.Workspace.placesTitle,
            researchLabelSubtitle: LocalizedStringResource(
                "conclusions.researchLabel.subtitle.places",
                defaultValue: "A custom label to help identify places whose researched name is unknown or non-existent.",
                comment: "Subtitle of the research label dialog on a Place page"
            ),
            goneNotice: nil,
            promoteLabelPrompt: LocalizedStringResource("promote.label.prompt.place", defaultValue: "This place has no toponym. Add a research label?", comment: "VoiceOver label of the Promote research label field on place rows"),
            promoteLabelMissing: LocalizedStringResource("promote.label.missing.place", defaultValue: "no toponym", comment: "Promote row, after the ref: what the place card lacks, so a research label is offered; follows a middle dot"),
            promoteLabelPlaceholder: LocalizedStringResource("promote.label.placeholder.place", defaultValue: "e.g. The family farm", comment: "Placeholder of the Promote research label field on place rows")
        )

        static let organization = PrimaryKindCopy(
            promoteSection: LocalizedStringResource("promote.page.kind.organization", defaultValue: "Organizations", comment: "Promote section of organization rows"),
            promoteNew: LocalizedStringResource("promote.new.organization", defaultValue: "New Organization", comment: "Promote target choice: mint a new handle"),
            promoteSearchPlaceholder: LocalizedStringResource("promote.search.placeholder.organization", defaultValue: "Search organizations", comment: "Placeholder of the Promote record search field for this kind"),
            promoteSearchNoMatches: LocalizedStringResource("promote.search.noMatches.organization", defaultValue: "No organizations match “%@”", comment: "Line of the Promote record search list when nothing of this kind matches; argument is the typed query"),
            promoteDuplicateBody: LocalizedStringResource("promote.warning.duplicateBody.organization", defaultValue: "These may be the same organization. Combine them on the Evidence graph, or pick another target for one row.", comment: "Warning body when two organization rows may be the same organization"),
            graphTool: LocalizedStringResource("evidenceGraph.palette.organization", defaultValue: "Add organization", comment: "Evidence graph palette tool to place an Organization subject"),
            graphArmedHint: LocalizedStringResource("evidenceGraph.armed.hintOrganization", defaultValue: "Click the grid to place an organization", comment: "Banner when Add organization is armed"),
            graphAddTitle: LocalizedStringResource("evidenceGraph.create.organizationTitle", defaultValue: "Add organization", comment: "Create-subject dialog title when placing an Organization"),
            graphEditTitle: LocalizedStringResource("evidenceGraph.edit.organizationTitle", defaultValue: "Edit organization", comment: "Edit-subject dialog title for an Organization"),
            graphDefaultLabel: LocalizedStringResource("evidenceGraph.create.defaultLabelOrganization", defaultValue: "New organization", comment: "Prefill label when creating an Organization from the palette"),
            openPage: LocalizedStringResource("evidenceGraph.subject.openHandlePage.organization", defaultValue: "Open organization page", comment: "Evidence card footer, beside the record's ref, when the record has no stored name"),
            openAccessibility: LocalizedStringResource("evidenceGraph.subject.openHandleAccessibility.organization", defaultValue: "Open organization %@", comment: "VoiceOver action on a promoted card that opens its handle page; argument is the handle's title and ref (e.g. John Smith, PER-7KD45), or the ref alone"),
            unpromoteKeeps: LocalizedStringResource("unpromote.confirmMessage.organization", defaultValue: "This promotion is removed. The cards stay on the graph, and the organization stays.", comment: "Message of the Unpromote confirm when the organization keeps another record"),
            unpromoteCheckFailed: LocalizedStringResource("unpromote.confirmPreflightFailed.organization", defaultValue: "The check for whether this organization is deleted could not run. Confirming may still delete this organization. The cards stay on the graph.", comment: "Unpromote confirm when GetUnpromoteImpact fails for an organization"),
            unpromoteDeletes: LocalizedStringResource("unpromote.confirmMessageDeletes.organization", defaultValue: "%@ has no other records, so this organization is deleted. The cards stay on the graph.", comment: "Unpromote confirm when the Organization handle is deleted; argument is the titled record, as in John Smith (PER-7KD45)"),
            searchHit: LocalizedStringResource("workspace.omnibar.kind.organization", defaultValue: "Organization", comment: "Kind chip on an omnibar hit for an Organization"),
            sectionTitle: L10n.Workspace.organizationsTitle,
            researchLabelSubtitle: LocalizedStringResource(
                "conclusions.researchLabel.subtitle.organizations",
                defaultValue: "A custom label to help identify organizations whose researched name is unknown or non-existent.",
                comment: "Subtitle of the research label dialog on an Organization page"
            ),
            goneNotice: nil,
            promoteLabelPrompt: LocalizedStringResource("promote.label.prompt.organization", defaultValue: "This organization has no name. Add a research label?", comment: "VoiceOver label of the Promote research label field on organization rows"),
            promoteLabelMissing: LocalizedStringResource("promote.label.missing.organization", defaultValue: "no name", comment: "Promote row, after the ref: what the organization card lacks, so a research label is offered; follows a middle dot"),
            promoteLabelPlaceholder: LocalizedStringResource("promote.label.placeholder.organization", defaultValue: "e.g. The Smith household", comment: "Placeholder of the Promote research label field on organization rows")
        )
    }

    /// One bridge kind's copy, every phrase whole (`add-localized-string`). A kind's phrases are one
    /// static here and one `BridgeKindDescriptor`; the resources are declared once, in
    /// `EvidenceGraph` and `CitationComposer`.
    struct BridgeKindCopy: Sendable {
        /// The Citation composer's name for the kind, above its sentence.
        let composerKind: LocalizedStringResource
        /// The composer's hint for the pair the kind joins; nil when the kind names no pair.
        let composerPairHint: LocalizedStringResource?
        /// The composer term combo's placeholder.
        let composerTermPlaceholder: LocalizedStringResource

        static let relationship = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindRelationship,
            composerPairHint: CitationComposer.pairPersonPerson,
            composerTermPlaceholder: CitationComposer.termPlaceholderRelationship
        )

        static let participation = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindParticipation,
            composerPairHint: CitationComposer.pairPersonEvent,
            composerTermPlaceholder: CitationComposer.termPlaceholderRole
        )

        static let location = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindLocation,
            composerPairHint: CitationComposer.pairEventPlace,
            composerTermPlaceholder: CitationComposer.termPlaceholderRelationship
        )

        static let placeRelationship = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindPlace,
            composerPairHint: CitationComposer.pairPlacePlace,
            composerTermPlaceholder: CitationComposer.termPlaceholderRelation
        )

        static let organizationMembership = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindOrganizationMembership,
            composerPairHint: CitationComposer.pairPersonOrganization,
            composerTermPlaceholder: CitationComposer.termPlaceholderRole
        )

        static let organizationParticipation = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindOrganizationParticipation,
            composerPairHint: CitationComposer.pairOrganizationEvent,
            composerTermPlaceholder: CitationComposer.termPlaceholderRelationship
        )

        /// A bridge type with no `EvidenceBridgeKind` (a plugin's).
        static let generic = BridgeKindCopy(
            composerKind: CitationComposer.bridgeKindOther,
            composerPairHint: nil,
            composerTermPlaceholder: CitationComposer.termPlaceholderRelationship
        )
    }

    enum DesignSystem {
        static let requiredMarker = LocalizedStringResource(
            "designSystem.field.requiredMarker",
            defaultValue: "*",
            comment: "Marks a required PVField as required, shown beside its label"
        )
        static let optionalMarker = LocalizedStringResource(
            "designSystem.field.optionalMarker",
            defaultValue: "(optional)",
            comment: "Marks an optional PVField, shown muted beside its label"
        )
        static let formReadAgain = LocalizedStringResource(
            "designSystem.formLoad.readAgain",
            defaultValue: "Read again",
            comment: "Button that reads a form's loaded parts again after they failed to load"
        )
        static let checkboxPartlyChecked = LocalizedStringResource(
            "designSystem.checkbox.partlyChecked",
            defaultValue: "partly checked",
            comment: "Spoken value of a PVCheckbox that is checked for some of what it covers, not all"
        )
        static let checkboxLocked = LocalizedStringResource(
            "designSystem.checkbox.locked",
            defaultValue: "Locked",
            comment: "Spoken value of a PVCheckbox for a link or binding the researcher cannot clear"
        )
        static let switchOn = LocalizedStringResource(
            "designSystem.switch.on",
            defaultValue: "On",
            comment: "Spoken value of a PVSwitch that is on"
        )
        static let switchOff = LocalizedStringResource(
            "designSystem.switch.off",
            defaultValue: "Off",
            comment: "Spoken value of a PVSwitch that is off"
        )
        static func badgeMoreCount(_ count: Int) -> String {
            let resource = LocalizedStringResource(
                "designSystem.badge.moreCount",
                defaultValue: "+%lld",
                comment: "Badge after a list row title or line: how many more names or places there are. Argument is the count."
            )
            return L10n.format(resource, count)
        }
        static let datePlaceLineDateUnknown = LocalizedStringResource(
            "designSystem.datePlaceLine.dateUnknown",
            defaultValue: "date unknown",
            comment: "A date · place line (a Person's birth or death line, an Event's summary): its date is not known"
        )
        static let datePlaceLinePlaceUnknown = LocalizedStringResource(
            "designSystem.datePlaceLine.placeUnknown",
            defaultValue: "place unknown",
            comment: "A date · place line (a Person's birth or death line, an Event's summary): its place is not known"
        )
        static func showMoreRowLabel(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.showMoreRow.label",
                defaultValue: "Show %lld more",
                comment: "Button under a folded list that shows the next page of it; argument is how many that page adds"
            ), count)
        }
        static func segmentShortcutHelp(_ label: String, key: String) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.segmentedControl.shortcutHelp",
                defaultValue: "%1$@ (⌘%2$@)",
                comment: "Tooltip of a PVSegmentedControl segment that has a keyboard shortcut; arguments are the segment's label and the key pressed with Command"
            ), label, key)
        }

        static let formDialogDiscardTitle = LocalizedStringResource(
            "designSystem.formDialog.discardTitle",
            defaultValue: "Discard changes?",
            comment: "Title of the confirm shown when a form sheet with unsaved edits is about to drop them (outside click, Escape, a row that navigates)"
        )
        static let formDialogDiscardMessage = LocalizedStringResource(
            "designSystem.formDialog.discardMessage",
            defaultValue: "Your changes will be lost.",
            comment: "Body of the confirm shown when a form sheet with unsaved edits is about to drop them (outside click, Escape, a row that navigates)"
        )
        static func discardNamedMessage(_ list: String) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.discard.namedMessage",
                defaultValue: "This discards %@.",
                comment: "Body of the Discard changes confirm when the window leaves work unsaved; the argument names what is lost, such as 3 Promote decisions"
            ), list)
        }
        static let formDialogDiscardConfirm = LocalizedStringResource(
            "designSystem.formDialog.discardConfirm",
            defaultValue: "Discard",
            comment: "Confirms dropping the edits of a form sheet with unsaved edits (outside click, Escape, a row that navigates)"
        )
        static let formDialogDiscardKeep = LocalizedStringResource(
            "designSystem.formDialog.discardKeep",
            defaultValue: "Keep editing",
            comment: "Keeps the edits of a form sheet with unsaved edits and returns to the form (outside click, Escape, a row that navigates)"
        )

        static let toastDismiss = LocalizedStringResource(
            "designSystem.toast.dismiss",
            defaultValue: "Dismiss",
            comment: "Accessibility label for a PVToast's dismiss button"
        )

        static func spokenJoin(_ first: String, _ second: String) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.spokenJoin",
                defaultValue: "%1$@, %2$@",
                comment: "VoiceOver join of two spoken parts (a label and its detail, a title and its message)"
            ), first, second)
        }

        /// The format that joins two facts: the one resource, exposed so a caller that styles its parts
        /// (a Promote row's ref and what its record lacks) draws them through `StyledFormat`.
        static let factsJoinFormat = LocalizedStringResource(
            "designSystem.factsJoin",
            defaultValue: "%1$@ · %2$@",
            comment: "Join of two facts on one line (a type, a role, a date, a place, a provenance summary part); the non-empty facts are joined two at a time. Also joins a Promote row's ref and what its record lacks, each in its own font."
        )

        /// The non-empty facts of one line (a type, a role, a date, a place, a summary part) joined in one
        /// pass, with the separator and the order of the two slots read from the catalog's format; "" when
        /// none is left.
        static func factsJoin(_ parts: [String]) -> String {
            let facts = parts.filter { !$0.isEmpty }
            guard !facts.isEmpty else { return "" }
            let (literals, order) = StyledFormat.pieces(format: L10n.string(factsJoinFormat), arguments: 2)
            guard order.count == 2 else {
                return facts.joined(separator: literals.count > 2 ? literals[1] : literals.joined())
            }
            return (order[0] < order[1] ? facts : facts.reversed()).joined(separator: literals[1])
        }

        /// The non-empty parts spoken as one line, joined two at a time through the
        /// catalog; nil when none is left.
        static func spokenJoin(_ parts: [String]) -> String? {
            let spoken = parts.filter { !$0.isEmpty }
            guard let first = spoken.first else { return nil }
            return spoken.dropFirst().reduce(first) { spokenJoin($0, $1) }
        }

        static let reorderHandle = LocalizedStringResource(
            "designSystem.reorder.handle",
            defaultValue: "Drag to reorder",
            comment: "Accessibility label for a PVReorderHandle drag affordance"
        )

        static let tableSortNone = LocalizedStringResource(
            "designSystem.table.sortNone",
            defaultValue: "Not sorted. Activate to sort ascending",
            comment: "Spoken sort state of an unsorted PVTable column header"
        )

        static let tableSortAscending = LocalizedStringResource(
            "designSystem.table.sortAscending",
            defaultValue: "Sorted ascending. Activate to sort descending",
            comment: "Spoken sort state of a PVTable column header sorted ascending"
        )

        static let tableSortDescending = LocalizedStringResource(
            "designSystem.table.sortDescending",
            defaultValue: "Sorted descending. Activate to sort ascending",
            comment: "Spoken sort state of a PVTable column header sorted descending"
        )

        static func tableFilterColumn(column: String) -> String {
            return L10n.format(LocalizedStringResource(
                "designSystem.table.filterColumn",
                defaultValue: "Filter %@",
                comment: "Accessibility label for a PVTable column's filter menu; argument is the column title"
            ), column)
        }

        static let disclosureState = LocalizedStringResource(
            "designSystem.disclosure.state",
            defaultValue: "State",
            comment: "VoiceOver custom-content key for whether something is shown: a disclosure, a menu, an expandable row"
        )

        static let disclosureExpanded = LocalizedStringResource(
            "designSystem.disclosure.expanded",
            defaultValue: "Expanded",
            comment: "VoiceOver value when a disclosure, menu or expandable row is open"
        )

        static let disclosureCollapsed = LocalizedStringResource(
            "designSystem.disclosure.collapsed",
            defaultValue: "Collapsed",
            comment: "VoiceOver value when a disclosure, menu or expandable row is closed"
        )

        static let selectPosition = LocalizedStringResource(
            "designSystem.select.position",
            defaultValue: "Position",
            comment: "VoiceOver custom-content key for the highlighted PVSelect option index"
        )

        static func selectOptionPosition(current: Int, count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "designSystem.select.optionPosition",
                defaultValue: "%1$lld of %2$lld",
                comment: "VoiceOver position of the highlighted option in a PVSelect or a popup list; arguments are 1-based index and count"
            ), current, count)
        }

        static func tableFilterOptionCount(label: String, count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "designSystem.table.filterOptionCount",
                defaultValue: "%1$@ (%2$lld)",
                comment: "A PVTable filter menu option with its row count; arguments are the option label and the count"
            ), label, count)
        }

        static let thumbnailEmpty = LocalizedStringResource(
            "designSystem.thumbnail.empty",
            defaultValue: "No preview",
            comment: "Accessibility label for an empty PVThumbnail placeholder"
        )

        static let listLoading = LocalizedStringResource(
            "designSystem.list.loading",
            defaultValue: "Loading",
            comment: "Accessibility label for a PVList skeleton shown on first load"
        )

        static func completionInserted(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.textArea.completionInserted",
                defaultValue: "%@ inserted",
                comment: "Spoken after a completion row is put in the text; the argument is its name"
            ), name)
        }

        static func popupListResultCount(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "designSystem.popupList.resultCount",
                defaultValue: "%#@results@",
                comment: "Spoken when a popup list's results land; argument is the number of rows"
            ), count)
        }

        static let popupListSearching = LocalizedStringResource(
            "designSystem.popupList.searching",
            defaultValue: "Searching…",
            comment: "Kit popup list line while a remote search runs and no results are in yet"
        )

        static let thumbnailLoading = LocalizedStringResource(
            "designSystem.thumbnail.loading",
            defaultValue: "Loading preview",
            comment: "Accessibility label for a PVThumbnail in the loading state"
        )

        static let markFilePDF = LocalizedStringResource(
            "designSystem.mark.filePdf",
            defaultValue: "PDF file",
            comment: "Accessibility name for the file_pdf evidence glyph"
        )
        static let markFileDoc = LocalizedStringResource(
            "designSystem.mark.fileDoc",
            defaultValue: "Word-processed file",
            comment: "Accessibility name for the file_doc evidence glyph"
        )
        static let markFileTxt = LocalizedStringResource(
            "designSystem.mark.fileTxt",
            defaultValue: "Plain text file",
            comment: "Accessibility name for the file_txt evidence glyph"
        )
        static let markFileSheet = LocalizedStringResource(
            "designSystem.mark.fileSheet",
            defaultValue: "Spreadsheet file",
            comment: "Accessibility name for the file_sheet evidence glyph"
        )
        static let markFileSlides = LocalizedStringResource(
            "designSystem.mark.fileSlides",
            defaultValue: "Presentation file",
            comment: "Accessibility name for the file_slides evidence glyph"
        )
        static let markFileVideo = LocalizedStringResource(
            "designSystem.mark.fileVideo",
            defaultValue: "Video file",
            comment: "Accessibility name for the file_video evidence glyph"
        )
        static let markFileAudio = LocalizedStringResource(
            "designSystem.mark.fileAudio",
            defaultValue: "Audio file",
            comment: "Accessibility name for the file_audio evidence glyph"
        )
        static let markFileImageMissing = LocalizedStringResource(
            "designSystem.mark.fileImageMissing",
            defaultValue: "Image file, preview unavailable",
            comment: "Accessibility name for the file_image_missing evidence glyph"
        )
        static let markFileGeneric = LocalizedStringResource(
            "designSystem.mark.fileGeneric",
            defaultValue: "File of unknown type",
            comment: "Accessibility name for the file_generic evidence glyph"
        )
        static let markTypeCertificate = LocalizedStringResource(
            "designSystem.mark.typeCertificate",
            defaultValue: "Certificate source type",
            comment: "Accessibility name for the type_certificate evidence glyph"
        )
        static let markTypeBook = LocalizedStringResource(
            "designSystem.mark.typeBook",
            defaultValue: "Book source type",
            comment: "Accessibility name for the type_book evidence glyph"
        )
        static let markTypeDocument = LocalizedStringResource(
            "designSystem.mark.typeDocument",
            defaultValue: "Document source type",
            comment: "Accessibility name for the type_document evidence glyph"
        )
        static let markTypeScroll = LocalizedStringResource(
            "designSystem.mark.typeScroll",
            defaultValue: "Register source type",
            comment: "Accessibility name for the type_scroll evidence glyph"
        )
        static let markTypePhotograph = LocalizedStringResource(
            "designSystem.mark.typePhotograph",
            defaultValue: "Photograph source type",
            comment: "Accessibility name for the type_photograph evidence glyph"
        )
        static let markTypeNewspaper = LocalizedStringResource(
            "designSystem.mark.typeNewspaper",
            defaultValue: "Newspaper source type",
            comment: "Accessibility name for the type_newspaper evidence glyph"
        )
        static let markTypeMap = LocalizedStringResource(
            "designSystem.mark.typeMap",
            defaultValue: "Map source type",
            comment: "Accessibility name for the type_map evidence glyph"
        )
        static let markTypeMicrofilm = LocalizedStringResource(
            "designSystem.mark.typeMicrofilm",
            defaultValue: "Microfilm source type",
            comment: "Accessibility name for the type_microfilm evidence glyph"
        )
        static let markTypeCassette = LocalizedStringResource(
            "designSystem.mark.typeCassette",
            defaultValue: "Magnetic tape source type",
            comment: "Accessibility name for the type_cassette evidence glyph"
        )
        static let markTypeOralHistory = LocalizedStringResource(
            "designSystem.mark.typeOralHistory",
            defaultValue: "Oral history source type",
            comment: "Accessibility name for the type_oral_history evidence glyph"
        )
        static let markTypeVideo = LocalizedStringResource(
            "designSystem.mark.typeVideo",
            defaultValue: "Moving image source type",
            comment: "Accessibility name for the type_video evidence glyph"
        )
        static let markTypeWebsite = LocalizedStringResource(
            "designSystem.mark.typeWebsite",
            defaultValue: "Website source type",
            comment: "Accessibility name for the type_website evidence glyph"
        )
        static let markTypeCensus = LocalizedStringResource(
            "designSystem.mark.typeCensus",
            defaultValue: "Census source type",
            comment: "Accessibility name for the type_census evidence glyph"
        )
        static let markTypeDNA = LocalizedStringResource(
            "designSystem.mark.typeDna",
            defaultValue: "DNA match source type",
            comment: "Accessibility name for the type_dna evidence glyph"
        )
        static let markTypeGEDCOM = LocalizedStringResource(
            "designSystem.mark.typeGedcom",
            defaultValue: "GEDCOM source type",
            comment: "Accessibility name for the type_gedcom evidence glyph"
        )
        static let markTypeGrave = LocalizedStringResource(
            "designSystem.mark.typeGrave",
            defaultValue: "Memorial source type",
            comment: "Accessibility name for the type_grave evidence glyph"
        )
        static let markTypeScrapbook = LocalizedStringResource(
            "designSystem.mark.typeScrapbook",
            defaultValue: "Scrapbook source type",
            comment: "Accessibility name for the type_scrapbook evidence glyph"
        )
        static let markTypeEvidence = LocalizedStringResource(
            "designSystem.mark.typeEvidence",
            defaultValue: "Evidence source type",
            comment: "Accessibility name for the type_evidence evidence glyph"
        )
        static let markTypeFolderArchive = LocalizedStringResource(
            "designSystem.mark.typeFolderArchive",
            defaultValue: "Archival container source type",
            comment: "Accessibility name for the type_folder_archive evidence glyph"
        )
        static let markTypeEmail = LocalizedStringResource(
            "designSystem.mark.typeEmail",
            defaultValue: "Correspondence source type",
            comment: "Accessibility name for the type_email evidence glyph"
        )
        static let markTypePostcard = LocalizedStringResource(
            "designSystem.mark.typePostcard",
            defaultValue: "Postcard source type",
            comment: "Accessibility name for the type_postcard evidence glyph"
        )
        static let markTypePassport = LocalizedStringResource(
            "designSystem.mark.typePassport",
            defaultValue: "Passport source type",
            comment: "Accessibility name for the type_passport evidence glyph"
        )

        // Short titles for the Source-type icon picker (design pack names).
        static let markTypeCertificateTitle = LocalizedStringResource(
            "designSystem.mark.typeCertificate.title", defaultValue: "Certificate",
            comment: "Short title for type_certificate in the icon picker"
        )
        static let markTypeBookTitle = LocalizedStringResource(
            "designSystem.mark.typeBook.title", defaultValue: "Book",
            comment: "Short title for type_book in the icon picker"
        )
        static let markTypeDocumentTitle = LocalizedStringResource(
            "designSystem.mark.typeDocument.title", defaultValue: "Document",
            comment: "Short title for type_document in the icon picker"
        )
        static let markTypeScrollTitle = LocalizedStringResource(
            "designSystem.mark.typeScroll.title", defaultValue: "Register",
            comment: "Short title for type_scroll in the icon picker"
        )
        static let markTypePhotographTitle = LocalizedStringResource(
            "designSystem.mark.typePhotograph.title", defaultValue: "Photograph",
            comment: "Short title for type_photograph in the icon picker"
        )
        static let markTypeNewspaperTitle = LocalizedStringResource(
            "designSystem.mark.typeNewspaper.title", defaultValue: "Newspaper",
            comment: "Short title for type_newspaper in the icon picker"
        )
        static let markTypeMapTitle = LocalizedStringResource(
            "designSystem.mark.typeMap.title", defaultValue: "Map",
            comment: "Short title for type_map in the icon picker"
        )
        static let markTypeMicrofilmTitle = LocalizedStringResource(
            "designSystem.mark.typeMicrofilm.title", defaultValue: "Microfilm",
            comment: "Short title for type_microfilm in the icon picker"
        )
        static let markTypeCassetteTitle = LocalizedStringResource(
            "designSystem.mark.typeCassette.title", defaultValue: "Magnetic tape",
            comment: "Short title for type_cassette in the icon picker"
        )
        static let markTypeOralHistoryTitle = LocalizedStringResource(
            "designSystem.mark.typeOralHistory.title", defaultValue: "Oral history",
            comment: "Short title for type_oral_history in the icon picker"
        )
        static let markTypeVideoTitle = LocalizedStringResource(
            "designSystem.mark.typeVideo.title", defaultValue: "Moving image",
            comment: "Short title for type_video in the icon picker"
        )
        static let markTypeWebsiteTitle = LocalizedStringResource(
            "designSystem.mark.typeWebsite.title", defaultValue: "Website",
            comment: "Short title for type_website in the icon picker"
        )
        static let markTypeCensusTitle = LocalizedStringResource(
            "designSystem.mark.typeCensus.title", defaultValue: "Census",
            comment: "Short title for type_census in the icon picker"
        )
        static let markTypeDNATitle = LocalizedStringResource(
            "designSystem.mark.typeDNA.title", defaultValue: "DNA match",
            comment: "Short title for type_dna in the icon picker"
        )
        static let markTypeGEDCOMTitle = LocalizedStringResource(
            "designSystem.mark.typeGEDCOM.title", defaultValue: "GEDCOM",
            comment: "Short title for type_gedcom in the icon picker"
        )
        static let markTypeGraveTitle = LocalizedStringResource(
            "designSystem.mark.typeGrave.title", defaultValue: "Memorial",
            comment: "Short title for type_grave in the icon picker"
        )
        static let markTypeScrapbookTitle = LocalizedStringResource(
            "designSystem.mark.typeScrapbook.title", defaultValue: "Scrapbook",
            comment: "Short title for type_scrapbook in the icon picker"
        )
        static let markTypeEvidenceTitle = LocalizedStringResource(
            "designSystem.mark.typeEvidence.title", defaultValue: "Evidence",
            comment: "Short title for type_evidence in the icon picker"
        )
        static let markTypeFolderArchiveTitle = LocalizedStringResource(
            "designSystem.mark.typeFolderArchive.title", defaultValue: "Archival container",
            comment: "Short title for type_folder_archive in the icon picker"
        )
        static let markTypeEmailTitle = LocalizedStringResource(
            "designSystem.mark.typeEmail.title", defaultValue: "Correspondence",
            comment: "Short title for type_email in the icon picker"
        )
        static let markTypePostcardTitle = LocalizedStringResource(
            "designSystem.mark.typePostcard.title", defaultValue: "Postcard",
            comment: "Short title for type_postcard in the icon picker"
        )
        static let markTypePassportTitle = LocalizedStringResource(
            "designSystem.mark.typePassport.title", defaultValue: "Passport",
            comment: "Short title for type_passport in the icon picker"
        )

        static let markTypeCertificateMetaphor = LocalizedStringResource(
            "designSystem.mark.typeCertificate.metaphor",
            defaultValue: "Ruled formal record under an impressed seal",
            comment: "Metaphor for type_certificate in the icon picker footer"
        )
        static let markTypeBookMetaphor = LocalizedStringResource(
            "designSystem.mark.typeBook.metaphor",
            defaultValue: "Bound volume seen spine-on",
            comment: "Metaphor for type_book in the icon picker footer"
        )
        static let markTypeDocumentMetaphor = LocalizedStringResource(
            "designSystem.mark.typeDocument.metaphor",
            defaultValue: "Loose sheet with a turned corner — a letter, a note, a form",
            comment: "Metaphor for type_document in the icon picker footer"
        )
        static let markTypeScrollMetaphor = LocalizedStringResource(
            "designSystem.mark.typeScroll.metaphor",
            defaultValue: "Parchment rolled at both ends — parish register, roll, cartulary",
            comment: "Metaphor for type_scroll in the icon picker footer"
        )
        static let markTypePhotographMetaphor = LocalizedStringResource(
            "designSystem.mark.typePhotograph.metaphor",
            defaultValue: "A print with its white margin below the image",
            comment: "Metaphor for type_photograph in the icon picker footer"
        )
        static let markTypeNewspaperMetaphor = LocalizedStringResource(
            "designSystem.mark.typeNewspaper.metaphor",
            defaultValue: "Masthead over a photo block and columns",
            comment: "Metaphor for type_newspaper in the icon picker footer"
        )
        static let markTypeMapMetaphor = LocalizedStringResource(
            "designSystem.mark.typeMap.metaphor",
            defaultValue: "Sheet folded into panels",
            comment: "Metaphor for type_map in the icon picker footer"
        )
        static let markTypeMicrofilmMetaphor = LocalizedStringResource(
            "designSystem.mark.typeMicrofilm.metaphor",
            defaultValue: "Reel on its hub — film or fiche as delivered by an archive",
            comment: "Metaphor for type_microfilm in the icon picker footer"
        )
        static let markTypeCassetteMetaphor = LocalizedStringResource(
            "designSystem.mark.typeCassette.metaphor",
            defaultValue: "Shell with two hubs — the physical medium, not the recording",
            comment: "Metaphor for type_cassette in the icon picker footer"
        )
        static let markTypeOralHistoryMetaphor = LocalizedStringResource(
            "designSystem.mark.typeOralHistory.metaphor",
            defaultValue: "A person speaking outward — testimony, not equipment",
            comment: "Metaphor for type_oral_history in the icon picker footer"
        )
        static let markTypeVideoMetaphor = LocalizedStringResource(
            "designSystem.mark.typeVideo.metaphor",
            defaultValue: "Sprocketed strip with a frame to play",
            comment: "Metaphor for type_video in the icon picker footer"
        )
        static let markTypeWebsiteMetaphor = LocalizedStringResource(
            "designSystem.mark.typeWebsite.metaphor",
            defaultValue: "Captured page — window chrome around a globe",
            comment: "Metaphor for type_website in the icon picker footer"
        )
        static let markTypeCensusMetaphor = LocalizedStringResource(
            "designSystem.mark.typeCensus.metaphor",
            defaultValue: "Enumeration schedule — ruled both ways, no prose",
            comment: "Metaphor for type_census in the icon picker footer"
        )
        static let markTypeDNAMetaphor = LocalizedStringResource(
            "designSystem.mark.typeDNA.metaphor",
            defaultValue: "Two strands crossing on three rungs — scientific, not decorative",
            comment: "Metaphor for type_dna in the icon picker footer"
        )
        static let markTypeGEDCOMMetaphor = LocalizedStringResource(
            "designSystem.mark.typeGEDCOM.metaphor",
            defaultValue: "Structured genealogy data — a pedigree bracket inside a file",
            comment: "Metaphor for type_gedcom in the icon picker footer"
        )
        static let markTypeGraveMetaphor = LocalizedStringResource(
            "designSystem.mark.typeGrave.metaphor",
            defaultValue: "Inscribed stone on its plinth — a cemetery record",
            comment: "Metaphor for type_grave in the icon picker footer"
        )
        static let markTypeScrapbookMetaphor = LocalizedStringResource(
            "designSystem.mark.typeScrapbook.metaphor",
            defaultValue: "Album leaf with clippings pasted at an angle",
            comment: "Metaphor for type_scrapbook in the icon picker footer"
        )
        static let markTypeEvidenceMetaphor = LocalizedStringResource(
            "designSystem.mark.typeEvidence.metaphor",
            defaultValue: "A catalogued tag — the fallback for any custom type",
            comment: "Metaphor for type_evidence in the icon picker footer"
        )
        static let markTypeFolderArchiveMetaphor = LocalizedStringResource(
            "designSystem.mark.typeFolderArchive.metaphor",
            defaultValue: "Lidded box with a written label — a box, folder or bundle",
            comment: "Metaphor for type_folder_archive in the icon picker footer"
        )
        static let markTypeEmailMetaphor = LocalizedStringResource(
            "designSystem.mark.typeEmail.metaphor",
            defaultValue: "Digital letter — correspondence that was never on paper",
            comment: "Metaphor for type_email in the icon picker footer"
        )
        static let markTypePostcardMetaphor = LocalizedStringResource(
            "designSystem.mark.typePostcard.metaphor",
            defaultValue: "Divided back — message, stamp, address",
            comment: "Metaphor for type_postcard in the icon picker footer"
        )
        static let markTypePassportMetaphor = LocalizedStringResource(
            "designSystem.mark.typePassport.metaphor",
            defaultValue: "Travel booklet — cover emblem over the title line",
            comment: "Metaphor for type_passport in the icon picker footer"
        )

        static let markSubjectPerson = LocalizedStringResource(
            "designSystem.mark.subjectPerson",
            defaultValue: "Person subject"
        )
        static let markSubjectEvent = LocalizedStringResource(
            "designSystem.mark.subjectEvent",
            defaultValue: "Event subject"
        )
        static let markSubjectPlace = LocalizedStringResource(
            "designSystem.mark.subjectPlace",
            defaultValue: "Place subject"
        )
        static let markSubjectRelationship = LocalizedStringResource(
            "designSystem.mark.subjectRelationship",
            defaultValue: "Relationship bridge"
        )
        static let markSubjectParticipation = LocalizedStringResource(
            "designSystem.mark.subjectParticipation",
            defaultValue: "Participation bridge"
        )
        static let markSubjectLocation = LocalizedStringResource(
            "designSystem.mark.subjectLocation",
            defaultValue: "Location bridge"
        )
        static let markSubjectPlaceRelationship = LocalizedStringResource(
            "designSystem.mark.subjectPlaceRelationship",
            defaultValue: "Place relationship bridge"
        )
        static let markSubjectOrganization = LocalizedStringResource(
            "designSystem.mark.subjectOrganization",
            defaultValue: "Organization subject"
        )
        static let markSubjectOrganizationMembership = LocalizedStringResource(
            "designSystem.mark.subjectOrganizationMembership",
            defaultValue: "Membership bridge"
        )
        static let markSubjectOrganizationParticipation = LocalizedStringResource(
            "designSystem.mark.subjectOrganizationParticipation",
            defaultValue: "Organization participation bridge"
        )
        static let markSubjectSource = LocalizedStringResource(
            "designSystem.mark.subjectSource",
            defaultValue: "Source subject"
        )
    }

    enum Onboarding {
        static let welcomeTitle = LocalizedStringResource(
            "onboarding.chooseFile.welcomeTitle",
            defaultValue: "Welcome to Provenencia",
            comment: "Onboarding choose-file headline"
        )

        static func bodySignedIn(displayName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.chooseFile.bodySignedIn",
                defaultValue: "You're signed in as %@. Open a project you already have, or create a new one.",
                comment: "Onboarding choose-file body when researcher is locked; argument is display name"
            ), displayName)
        }

        static let bodyChoose = LocalizedStringResource(
            "onboarding.chooseFile.bodyChoose",
            defaultValue: "Do you already have a Provenencia project, or do you want to start a new one?",
            comment: "Onboarding choose-file body when researcher is not locked"
        )

        static let createNewTitle = LocalizedStringResource(
            "onboarding.chooseFile.createNewTitle",
            defaultValue: "Create new",
            comment: "Create-new mode card title"
        )

        static let createNewSubtitle = LocalizedStringResource(
            "onboarding.chooseFile.createNewSubtitle",
            defaultValue: "Start a new project folder",
            comment: "Create-new mode card subtitle"
        )

        static let haveFileTitle = LocalizedStringResource(
            "onboarding.chooseFile.haveFileTitle",
            defaultValue: "I have a file",
            comment: "Open-existing mode card title"
        )

        static let haveFileSubtitle = LocalizedStringResource(
            "onboarding.chooseFile.haveFileSubtitle",
            defaultValue: "Open a project you already have",
            comment: "Open-existing mode card subtitle"
        )

        static let signOut = LocalizedStringResource(
            "onboarding.common.signOut",
            defaultValue: "Sign out",
            comment: "Sign out button"
        )

        static func signOutConfirmTitle(displayName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.signOut.confirmTitle",
                defaultValue: "Sign out %@?",
                comment: "Title of the confirm before Sign out; argument is the researcher's display name"
            ), displayName)
        }

        static let signOutConfirmMessage = LocalizedStringResource(
            "onboarding.signOut.confirmMessage",
            defaultValue: "This Mac forgets who you are. Your projects stay as they are, and opening one lets you continue as yourself.",
            comment: "Message of the confirm before Sign out"
        )

        static let signOutConfirmKeep = LocalizedStringResource(
            "onboarding.signOut.confirmKeep",
            defaultValue: "Stay signed in",
            comment: "Cancel button of the confirm before Sign out"
        )

        static let continueAction = LocalizedStringResource(
            "onboarding.common.continue",
            defaultValue: "Continue",
            comment: "Continue button"
        )

        static let back = LocalizedStringResource(
            "onboarding.common.back",
            defaultValue: "Back",
            comment: "Back button"
        )

        static let nameResearchTitle = LocalizedStringResource(
            "onboarding.identify.nameResearchTitle",
            defaultValue: "Name this research",
            comment: "Create-mode identify headline"
        )

        static let nameResearchBody = LocalizedStringResource(
            "onboarding.identify.nameResearchBody",
            defaultValue: "Your researcher name is how work is attributed. The project name is a label; the folder on disk uses a simple slug.",
            comment: "Create-mode identify helper copy"
        )

        static let researcherName = LocalizedStringResource(
            "onboarding.identify.researcherName",
            defaultValue: "Researcher name",
            comment: "Researcher name field label"
        )

        static let researcherNamePrompt = LocalizedStringResource(
            "onboarding.identify.researcherNamePrompt",
            defaultValue: "Jane Smith",
            comment: "Placeholder for researcher name field"
        )

        static let familyName = LocalizedStringResource(
            "onboarding.identify.familyName",
            defaultValue: "Family / project name",
            comment: "Family / project name field label"
        )

        static let familyNamePrompt = LocalizedStringResource(
            "onboarding.identify.familyNamePrompt",
            defaultValue: "Smith Family",
            comment: "Placeholder for family / project name field"
        )

        static func folderNamePreview(folderName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.identify.folderNamePreview",
                defaultValue: "Folder: %@",
                comment: "Live preview of kebab-case project folder name; argument is folder basename"
            ), folderName)
        }

        static let whoAreYouTitle = LocalizedStringResource(
            "onboarding.identify.whoAreYouTitle",
            defaultValue: "Who are you in this file?",
            comment: "Open-mode identify headline"
        )

        static let thisProject = LocalizedStringResource(
            "onboarding.identify.thisProject",
            defaultValue: "this project",
            comment: "Fallback project name when folder basename is unknown"
        )

        static func contributorsBody(projectName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.identify.contributorsBody",
                defaultValue: "These are the contributors already in %@. Choose yourself to keep the same ID, or add a new contributor.",
                comment: "Open-mode identify body; argument is project folder name"
            ), projectName)
        }

        static func contributorOption(displayName: String, ref: String) -> String {
            if ref.isEmpty {
                return displayName
            }
            return L10n.format(LocalizedStringResource(
                "onboarding.identify.contributorOption",
                defaultValue: "%1$@ (%2$@)",
                comment: "Contributor accessibility/combined label; arguments are display name then USR-… ref"
            ), displayName, ref)
        }

        static func contributorRef(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.identify.contributorRef",
                defaultValue: "(%@)",
                comment: "Parenthesized short ref beside a display name; argument is USR-… ref"
            ), ref)
        }

        static let notListed = LocalizedStringResource(
            "onboarding.identify.notListed",
            defaultValue: "I’m not listed — add me",
            comment: "Picker option to add a new contributor"
        )

        static let signedInTitle = LocalizedStringResource(
            "onboarding.home.signedInTitle",
            defaultValue: "You're signed in",
            comment: "Home screen headline after successful open/create"
        )

        static func homeFolder(folderName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.home.folder",
                defaultValue: "Folder: %@",
                comment: "Home screen project folder line; argument is folder basename"
            ), folderName)
        }

        static func homeCreated(date: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.home.created",
                defaultValue: "Created %@",
                comment: "Home screen created date; argument is localized date"
            ), date)
        }

        static func homeUpdated(date: String) -> String {
            return L10n.format(LocalizedStringResource(
                "onboarding.home.updated",
                defaultValue: "Updated %@",
                comment: "Home screen updated date; argument is localized date"
            ), date)
        }

        static func homeUpdatedBy(displayName: String, ref: String) -> String {
            if ref.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "onboarding.home.updatedByName",
                    defaultValue: "Last edited by %@",
                    comment: "Home screen last editor without ref; argument is display name"
                ), displayName)
            }
            return L10n.format(LocalizedStringResource(
                "onboarding.home.updatedBy",
                defaultValue: "Last edited by %1$@ (%2$@)",
                comment: "Home screen last editor; arguments are display name then USR-… ref"
            ), displayName, ref)
        }

        static let projectFolder = LocalizedStringResource(
            "onboarding.open.projectFolder",
            defaultValue: "Project folder",
            comment: "Section label above project folder picker"
        )

        static let noProjectsInDocuments = LocalizedStringResource(
            "onboarding.open.noProjectsInDocuments",
            defaultValue: "No project folders in Documents.",
            comment: "Empty state when Documents has no .provenencia folders"
        )

        static let chooseFolder = LocalizedStringResource(
            "onboarding.open.chooseFolder",
            defaultValue: "Choose…",
            comment: "Button to open a folder picker"
        )

        static let selectProject = LocalizedStringResource(
            "onboarding.open.selectProject",
            defaultValue: "Select a project",
            comment: "Placeholder row in existing-project picker"
        )

        static let openPanelPrompt = LocalizedStringResource(
            "onboarding.open.openPanelPrompt",
            defaultValue: "Open",
            comment: "NSOpenPanel confirm button"
        )

        static let openPanelMessage = LocalizedStringResource(
            "onboarding.open.openPanelMessage",
            defaultValue: "Choose a Provenencia project folder.",
            comment: "NSOpenPanel message for choosing a project folder"
        )

        static func openFailureTitle(folderName: String) -> String {
            L10n.format(LocalizedStringResource(
                "onboarding.open.failureTitle",
                defaultValue: "“%@” could not be opened",
                comment: "Title of the error when a project folder could not be opened; argument is the folder name"
            ), folderName)
        }

        static func openFailureMessage(reason: String) -> String {
            L10n.format(LocalizedStringResource(
                "onboarding.open.failureMessage",
                defaultValue: "%@ Choose another project, or create a new one.",
                comment: "Message of the open error; argument is the engine's reason sentence"
            ), reason)
        }

        static let openFailureTryAgain = LocalizedStringResource(
            "onboarding.open.tryAgain",
            defaultValue: "Try again",
            comment: "Button on the open error that reads the selected project folder again"
        )

        static let missingProject = LocalizedStringResource(
            "onboarding.missingProject",
            defaultValue: "The last project could not be found. Create or open a project.",
            comment: "Error when the last active project folder is missing"
        )

        static let workspaceMissingContext = LocalizedStringResource(
            "onboarding.workspaceMissingContext",
            defaultValue: "Provenencia could not open the workspace because the project or your account is missing. Create or open a project to continue.",
            comment: "Error when entering the workspace without a project directory or user id"
        )

        static let createNewFolderNote = LocalizedStringResource(
            "onboarding.chooseFile.createNewFolderNote",
            defaultValue: "The folder is written to ~/Documents when you continue. You name the research on the next screen.",
            comment: "Info note shown when create-new mode is selected, explaining where the project folder is written"
        )

        static let newContributorIDNote = LocalizedStringResource(
            "onboarding.identify.newContributorIDNote",
            defaultValue: "A new ID is minted on continue",
            comment: "Note under the new-contributor name field explaining an ID will be assigned"
        )

        static let loadingFooterNote = LocalizedStringResource(
            "onboarding.loading.footerNote",
            defaultValue: "No project is opened until you choose one",
            comment: "Footer note on the loading screen, reassuring no project is auto-opened"
        )
    }

    enum Workspace {
        static let readNoticeTryAgain = LocalizedStringResource(
            "workspace.readNotice.tryAgain",
            defaultValue: "Try again",
            comment: "Button on a page's or section's read-failure notice that reads again"
        )

        /// The notice's message when a re-read failed and the old data stays on screen.
        static func readNoticeStaleMessage(_ error: String) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.readNotice.staleMessage",
                defaultValue: "%@ What is shown is from the last time it was read.",
                comment: "Message of a page's or section's read-failure notice over data that stays on screen; the argument is the error's text, a full sentence"
            ), error)
        }

        static let sourcesTitle = LocalizedStringResource(
            "workspace.section.sources.title",
            defaultValue: "Sources",
            comment: "Workspace sidebar destination and page title: Sources"
        )

        static let sourceTypesTitle = LocalizedStringResource(
            "workspace.section.sourceTypes.title",
            defaultValue: "Source types",
            comment: "Workspace sidebar destination and page title: Source types"
        )

        static let metadataTitle = LocalizedStringResource(
            "workspace.section.metadata.title",
            defaultValue: "Metadata",
            comment: "Workspace sidebar destination and page title: Metadata"
        )

        static let propertiesTitle = LocalizedStringResource(
            "workspace.section.properties.title",
            defaultValue: "Properties",
            comment: "Workspace sidebar destination and page title: Properties"
        )

        static let personsTitle = LocalizedStringResource(
            "workspace.section.persons.title",
            defaultValue: "Persons",
            comment: "Workspace sidebar destination and page title: Persons (Conclude section)"
        )

        static let eventsTitle = LocalizedStringResource(
            "workspace.section.events.title",
            defaultValue: "Events",
            comment: "Workspace sidebar destination and page title: Events (Conclude section)"
        )

        static let placesTitle = LocalizedStringResource(
            "workspace.section.places.title",
            defaultValue: "Places",
            comment: "Workspace sidebar destination and page title: Places (Conclude section)"
        )

        static let organizationsTitle = LocalizedStringResource(
            "workspace.section.organizations.title",
            defaultValue: "Organizations",
            comment: "Workspace sidebar destination and page title: Organizations (Conclude section)"
        )

        /// Places list header meta: "1 place · by name" / "N places · by name".
        static func placeCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.places.count",
                defaultValue: "%lld places · by name",
                comment: "Places list header meta; argument is how many Places are listed. Includes the name sort."
            ), count)
        }

        static let placesEmptyTitle = LocalizedStringResource(
            "workspace.places.emptyTitle",
            defaultValue: "No places yet",
            comment: "Places list empty state title"
        )

        static let placesEmptyMessage = LocalizedStringResource(
            "workspace.places.emptyMessage",
            defaultValue: "A Place is created when you promote a place subject from a card on an Evidence graph. Promoted places appear here, by name.",
            comment: "Places list empty state body; explains Promote"
        )

        /// VoiceOver label for one Places row. Extra names and the chain are
        /// omitted when the row has none.
        static func placeRowAccessibility(title: String, extra: Int, chain: String, ref: String) -> String {
            if extra > 0 && !chain.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "workspace.places.rowAccessibilityExtraInChain",
                    defaultValue: "%1$@, and %#@extra@, in %3$@, %4$@",
                    comment: "VoiceOver label for a Places row with other names and a parent chain; arguments are the title, the extra-name count, the chain, and the ref"
                ), title, extra, chain, ref)
            }
            if extra > 0 {
                return L10n.format(LocalizedStringResource(
                    "workspace.places.rowAccessibilityExtra",
                    defaultValue: "%1$@, and %#@extra@, %3$@",
                    comment: "VoiceOver label for a Places row with other names and no chain; arguments are the title, the extra-name count, and the ref"
                ), title, extra, ref)
            }
            if !chain.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "workspace.places.rowAccessibilityInChain",
                    defaultValue: "%1$@, in %2$@, %3$@",
                    comment: "VoiceOver label for a Places row with a parent chain; arguments are the title, the chain, and the ref"
                ), title, chain, ref)
            }
            return L10n.format(LocalizedStringResource(
                "workspace.places.rowAccessibility",
                defaultValue: "%1$@, %2$@",
                comment: "VoiceOver label for a Places row with one name and no chain; arguments are the title and the ref"
            ), title, ref)
        }

        /// Header meta while any Conclusion list reloads: the count text, then "refreshing".
        static func listCountRefreshing(_ countText: String) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.list.countRefreshing",
                defaultValue: "%@ · refreshing",
                comment: "Conclusion list header meta while the list reloads; argument is the list's count text"
            ), countText)
        }

        /// Organizations list header meta: "1 organization · by name" / "N organizations · by name".
        static func organizationCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.organizations.count",
                defaultValue: "%lld organizations · by name",
                comment: "Organizations list header meta; argument is how many Organizations are listed. Includes the name sort."
            ), count)
        }

        static let organizationsEmptyTitle = LocalizedStringResource(
            "workspace.organizations.emptyTitle",
            defaultValue: "No organizations yet",
            comment: "Organizations list empty state title"
        )

        static let organizationsEmptyMessage = LocalizedStringResource(
            "workspace.organizations.emptyMessage",
            defaultValue: "An Organization is created when you promote an organization subject from a card on an Evidence graph. Promoted organizations appear here, by name.",
            comment: "Organizations list empty state body; explains Promote"
        )

        /// VoiceOver label for one Organizations row. Extra names and the type are
        /// omitted when the row has none.
        static func organizationRowAccessibility(title: String, extra: Int, type: String, ref: String) -> String {
            if extra > 0 && !type.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "workspace.organizations.rowAccessibilityExtraTyped",
                    defaultValue: "%1$@, and %#@extra@, %3$@, %4$@",
                    comment: "VoiceOver label for an Organizations row with other names and a type; arguments are the title, the extra-name count, the type, and the ref"
                ), title, extra, type, ref)
            }
            if extra > 0 {
                return L10n.format(LocalizedStringResource(
                    "workspace.organizations.rowAccessibilityExtra",
                    defaultValue: "%1$@, and %#@extra@, %3$@",
                    comment: "VoiceOver label for an Organizations row with other names and no type; arguments are the title, the extra-name count, and the ref"
                ), title, extra, ref)
            }
            if !type.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "workspace.organizations.rowAccessibilityTyped",
                    defaultValue: "%1$@, %2$@, %3$@",
                    comment: "VoiceOver label for an Organizations row with one name and a type; arguments are the title, the type, and the ref"
                ), title, type, ref)
            }
            return L10n.format(LocalizedStringResource(
                "workspace.organizations.rowAccessibility",
                defaultValue: "%1$@, %2$@",
                comment: "VoiceOver label for an Organizations row with one name and no type; arguments are the title and the ref"
            ), title, ref)
        }

        static let sidebarSourceTitle = LocalizedStringResource(
            "workspace.sidebar.section.source",
            defaultValue: "Source",
            comment: "Sidebar section title above Sources (workflow stage)"
        )

        static let sidebarConcludeTitle = LocalizedStringResource(
            "workspace.sidebar.section.conclude",
            defaultValue: "Conclude",
            comment: "Sidebar section title above Persons, Events and Places (workflow stage)"
        )

        static let sidebarConfigureTitle = LocalizedStringResource(
            "workspace.sidebar.section.configure",
            defaultValue: "Configure",
            comment: "Sidebar section title above Source types, Metadata and Properties"
        )

        /// Persons list header meta: "1 person" / "N persons".
        static func personCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.persons.count",
                defaultValue: "%lld persons",
                comment: "Persons list header meta; argument is how many Persons are listed"
            ), count)
        }

        static let personsEmptyTitle = LocalizedStringResource(
            "workspace.persons.emptyTitle",
            defaultValue: "No persons yet",
            comment: "Persons list empty state title"
        )

        static let personsEmptyMessage = LocalizedStringResource(
            "workspace.persons.emptyMessage",
            defaultValue: "A Person is created when you promote a subject from a card on an Evidence graph. Promoted subjects appear here, one row per Person.",
            comment: "Persons list empty state body; explains Promote"
        )

        /// VoiceOver label for one Persons row: "James Robins, PER-7KD45".
        static func personRowAccessibility(title: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.persons.rowAccessibility",
                defaultValue: "%1$@, %2$@",
                comment: "VoiceOver label for a Persons list row; arguments are the title and the ref"
            ), title, ref)
        }

        /// Events list header meta: "1 event · by date" / "N events · by date".
        static func eventCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "workspace.events.count",
                defaultValue: "%lld events · by date",
                comment: "Events list header meta; argument is how many Events are listed. Includes the date sort."
            ), count)
        }

        static let eventsEmptyTitle = LocalizedStringResource(
            "workspace.events.emptyTitle",
            defaultValue: "No events yet",
            comment: "Events list empty state title"
        )

        static let eventsEmptyMessage = LocalizedStringResource(
            "workspace.events.emptyMessage",
            defaultValue: "An Event is created when you promote an event subject from a card on an Evidence graph. Promoted events appear here, in date order.",
            comment: "Events list empty state body; explains Promote"
        )

        /// VoiceOver label for one Events row. The date is omitted when the row has none.
        static func eventRowAccessibility(title: String, date: String, ref: String) -> String {
            if date.isEmpty {
                return L10n.format(LocalizedStringResource(
                    "workspace.events.rowAccessibility",
                    defaultValue: "%1$@, %2$@",
                    comment: "VoiceOver label for an Events list row with no date; arguments are the title and the ref"
                ), title, ref)
            }
            return L10n.format(LocalizedStringResource(
                "workspace.events.rowAccessibilityDated",
                defaultValue: "%1$@, %2$@, %3$@",
                comment: "VoiceOver label for an Events list row; arguments are the title, the date, and the ref"
            ), title, date, ref)
        }

        static let evidenceGraphTitle = LocalizedStringResource(
            "workspace.section.evidenceGraph.title",
            defaultValue: "Evidence graph",
            comment: "Evidence graph deep place title (toolbar breadcrumb and stub)"
        )

        static let evidenceGraphStubBody = LocalizedStringResource(
            "workspace.stub.evidenceGraph.body",
            defaultValue: "Interpret subjects on this source — canvas coming soon.",
            comment: "Evidence graph coming-soon stub body"
        )

        static let countsRefreshFailedTitle = LocalizedStringResource(
            "workspace.counts.refreshFailedTitle",
            defaultValue: "Couldn’t refresh catalog counts",
            comment: "Toast title when GetWorkspaceNavCounts fails at workspace appear"
        )

        static let savedNotReadTitle = LocalizedStringResource(
            "workspace.savedNotReadTitle",
            defaultValue: "Saved",
            comment: "Toast title when a save landed but the call that made it failed"
        )

        static let navigationHistoryLoadFailedTitle = LocalizedStringResource(
            "workspace.navigation.historyLoadFailedTitle",
            defaultValue: "Couldn’t restore navigation history",
            comment: "Toast title when navigation history JSON is missing or corrupt on project open"
        )

        static let navigationHistoryLoadFailedBody = LocalizedStringResource(
            "workspace.navigation.historyLoadFailedBody",
            defaultValue: "Starting from Sources. Back and Forward may not match your last session.",
            comment: "Toast body when navigation history could not be loaded; workspace still opens"
        )

        static let navigationHistoryPersistFailedTitle = LocalizedStringResource(
            "workspace.navigation.historyPersistFailedTitle",
            defaultValue: "Couldn’t save navigation history",
            comment: "Toast title when writing navigation history JSON fails"
        )

        static let navigationHistoryPersistFailedBody = LocalizedStringResource(
            "workspace.navigation.historyPersistFailedBody",
            defaultValue: "Back and Forward still work now, but may not survive quitting the app.",
            comment: "Toast body when navigation history could not be persisted"
        )

        static let collapseSidebar = LocalizedStringResource(
            "workspace.sidebar.collapse",
            defaultValue: "Collapse labels",
            comment: "Tooltip/accessibility label for the sidebar toggle when expanded"
        )

        static let expandSidebar = LocalizedStringResource(
            "workspace.sidebar.expand",
            defaultValue: "Show labels",
            comment: "Tooltip/accessibility label for the sidebar toggle when collapsed"
        )

        static let closeProject = LocalizedStringResource(
            "workspace.menu.closeProject",
            defaultValue: "Close Project",
            comment: "File menu command that closes the open project and returns to choose-file"
        )

        static let goBack = LocalizedStringResource(
            "workspace.navigation.goBack",
            defaultValue: "Back",
            comment: "Menu / keyboard command to go back in workspace navigation history (⌘[)"
        )

        static let goForward = LocalizedStringResource(
            "workspace.navigation.goForward",
            defaultValue: "Forward",
            comment: "Menu / keyboard command to go forward in workspace navigation history (⌘])"
        )

        static let focusOmnibar = LocalizedStringResource(
            "workspace.navigation.focusOmnibar",
            defaultValue: "Focus Search",
            comment: "Menu / keyboard command to focus the workspace omnibar field (⌘K)"
        )

        static let omnibarPlaceholder = LocalizedStringResource(
            "workspace.omnibar.placeholder",
            defaultValue: "Search people, sources, places and files",
            comment: "Placeholder in the main-column toolbar omnibar field shell"
        )

        static let omnibarAccessibilityLabel = LocalizedStringResource(
            "workspace.omnibar.accessibilityLabel",
            defaultValue: "Search everything",
            comment: "Accessibility label for the toolbar omnibar field"
        )

        static let omnibarKindSource = LocalizedStringResource(
            "workspace.omnibar.kind.source",
            defaultValue: "Source",
            comment: "Kind chip on an omnibar hit for a Source"
        )

        static let omnibarKindType = LocalizedStringResource(
            "workspace.omnibar.kind.type",
            defaultValue: "Type",
            comment: "Kind chip on an omnibar hit for a source type"
        )

        static let omnibarKindMetadataField = LocalizedStringResource(
            "workspace.omnibar.kind.metadataField",
            defaultValue: "Metadata field",
            comment: "Kind chip on an omnibar hit for a metadata field"
        )

        static let omnibarKindEvidenceGraph = LocalizedStringResource(
            "workspace.omnibar.kind.evidenceGraph",
            defaultValue: "Evidence graph",
            comment: "Kind chip on an omnibar hit for an Evidence graph"
        )

        static func omnibarNoMatchesTitle(query: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.noMatchesTitle",
                defaultValue: "No matches for “%@”.",
                comment: "Omnibar empty-state title; argument is the typed query"
            ), query)
        }

        static let omnibarNoMatchesHint = LocalizedStringResource(
            "workspace.omnibar.noMatchesHint",
            defaultValue: "Check the spelling, or paste a catalog reference such as SRC-3K9M2",
            comment: "Omnibar empty-state hint under no matches"
        )

        static let omnibarResultsAccessibilityLabel = LocalizedStringResource(
            "workspace.omnibar.resultsAccessibilityLabel",
            defaultValue: "Search results",
            comment: "Accessibility label for the omnibar's results list"
        )

        /// Omnibar match-context line for a note body hit; argument is the raw snippet.
        static func omnibarMatchNote(snippet: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.match.note",
                defaultValue: "Note: %@",
                comment: "Omnibar match context when the query hit a Source note; argument is a short snippet"
            ), snippet)
        }

        /// Omnibar match-context line for metadata text; argument is the raw snippet.
        static func omnibarMatchMetadata(snippet: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.match.metadata",
                defaultValue: "Metadata: %@",
                comment: "Omnibar match context when the query hit Source metadata; argument is a short snippet"
            ), snippet)
        }

        /// Omnibar match-context line for a filename/artifact label; argument is the raw snippet.
        static func omnibarMatchFilename(snippet: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.match.filename",
                defaultValue: "Filename: %@",
                comment: "Omnibar match context when the query hit a filename or artifact label; argument is a short snippet"
            ), snippet)
        }

        static func omnibarMatchName(snippet: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.match.name",
                defaultValue: "Name: %@",
                comment: "Omnibar match context when an alternate name matched; argument is that name"
            ), snippet)
        }

        static func omnibarMatchPlace(snippet: String) -> String {
            return L10n.format(LocalizedStringResource(
                "workspace.omnibar.match.place",
                defaultValue: "Place: %@",
                comment: "Omnibar match context when an alternate place name matched; argument is that name"
            ), snippet)
        }

        static let omnibarMatchDescription = LocalizedStringResource(
            "workspace.omnibar.match.description",
            defaultValue: "Description",
            comment: "Omnibar match context when the query hit a description field"
        )

        static let jumpMenuAccessibilityLabel = LocalizedStringResource(
            "workspace.navigation.jumpMenuAccessibilityLabel",
            defaultValue: "History jump menu",
            comment: "Accessibility label for the Back/Forward history jump menu panel"
        )
    }

    /// Promote flow place (S9-11, board S9-D9). Generated table; kind-specific
    /// copy switches on the subject's kind.
    enum Promote {
        static let pageTitle = LocalizedStringResource("promote.page.title", defaultValue: "Promote", comment: "Promote page title")
        static func mapRest(count: Int) -> String {
            L10n.format(LocalizedStringResource("promote.page.mapRest", defaultValue: "Map the rest of this graph (%lld)", comment: "Adds every other Subject of a primary kind; argument is how many"), count)
        }
        static let decided = LocalizedStringResource("promote.row.decided", defaultValue: "Decided", comment: "A Promote row the researcher has changed")
        static let updated = LocalizedStringResource("promote.row.updated", defaultValue: "Updated", comment: "A suggested Promote row that moved after a re-proposal")
        static let targetPlaceholder = LocalizedStringResource("promote.target.placeholder", defaultValue: "Select where this promotes", comment: "Promote target menu when no record, New, or Skip is chosen yet")
        static let skip = LocalizedStringResource("promote.target.skip", defaultValue: "Skip — not promoted yet", comment: "Leave this subject unpromoted; Skip is not a rejection")
        static func via(neighbor: String, ref: String, role: String) -> String {
            L10n.format(LocalizedStringResource("promote.reason.via", defaultValue: "via %1$@ → %2$@ (%3$@)", comment: "Why a row was matched: neighbor name, neighbor ref, relationship"), neighbor, ref, role)
        }
        static func viaNeighbor(neighbor: String, ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.reason.viaNeighbor", defaultValue: "via %1$@ → %2$@", comment: "Why a row was matched when the connection has no phrase: neighbor name, neighbor's handle ref"), neighbor, ref)
        }
        static let reasonVia = LocalizedStringResource("promote.reason.viaUnknown", defaultValue: "Reached from a matched neighbor", comment: "Why a row was matched, when the neighbor row is not on the page")
        static func updatedDetail(_ reason: String) -> String {
            L10n.format(LocalizedStringResource("promote.row.updatedDetail", defaultValue: "Updated · %@", comment: "A suggested row moved on the last proposal; argument is why, e.g. via a neighbor"), reason)
        }
        static func neighborPlaced(neighbor: String, ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.reason.neighborPlaced", defaultValue: "after %1$@ → %2$@ was matched", comment: "Why a row moved on the last proposal: a neighbor was matched; 1 = neighbor name, 2 = its ref. Follows \"Updated · \""), neighbor, ref)
        }
        static func neighborMoved(neighbor: String, ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.reason.neighborMoved", defaultValue: "after %1$@ moved to %2$@", comment: "Why a row moved: a neighbor was matched to another record; 1 = neighbor name, 2 = its new ref. Follows \"Updated · \""), neighbor, ref)
        }
        static func neighborReleased(neighbor: String) -> String {
            L10n.format(LocalizedStringResource("promote.reason.neighborReleased", defaultValue: "after %@ was unmatched", comment: "Why a row moved: a neighbor lost its match; argument is the neighbor name. Follows \"Updated · \""), neighbor)
        }
        static let reasonMoveUnknown = LocalizedStringResource("promote.reason.moveUnknown", defaultValue: "after a connected row changed", comment: "Why a row moved, when the neighbor is not on the page. Follows \"Updated · \"")
        /// The state text of a connection subrow: "Promotes on Done", or "Waits for <end>". nil for a
        /// self-link or a loop, whose copy is the warning under the sentence. `endName` is the waiting end's
        /// name; empty reads "its other end".
        static func connectionState(_ state: PromoteFlow.ConnectionState, endName: String) -> String? {
            switch state {
            case .promotes:
                return L10n.string(LocalizedStringResource("promote.connection.promotes", defaultValue: "Promotes on Done", comment: "Subrow state of a Promote connection that promotes on Done"))
            case .waits:
                if endName.isEmpty {
                    return L10n.string(LocalizedStringResource("promote.connection.waitsEnd", defaultValue: "Waits for its other end", comment: "Subrow state of a Promote connection that waits when the end has no name"))
                }
                return L10n.format(LocalizedStringResource("promote.connection.waits", defaultValue: "Waits for %@", comment: "Subrow state of a Promote connection that waits; argument is the name of the end it waits for"), endName)
            case .selfLink, .closesCycle:
                return nil
            }
        }
        /// What VoiceOver reads for a subrow: the sentence, then why it promotes or waits. `endName` is
        /// the waiting end's name; the self-link names its own record.
        static func connectionSpoken(sentence: String, state: PromoteFlow.ConnectionState, endName: String) -> String {
            let part: String
            switch state {
            case .promotes:
                part = L10n.string(LocalizedStringResource("promote.connection.spoken.promotes", defaultValue: "Promotes on Done.", comment: "VoiceOver: a Promote connection that promotes on Done"))
            case .waits(_, let why):
                if endName.isEmpty {
                    part = L10n.string(LocalizedStringResource("promote.connection.spoken.waitsEnd", defaultValue: "Waits for its other end.", comment: "VoiceOver: a Promote connection that waits when the end has no name"))
                } else {
                    switch why {
                    case .skipped:
                        part = L10n.format(LocalizedStringResource("promote.connection.spoken.skipped", defaultValue: "Waits for %@, who is skipped.", comment: "VoiceOver: a Promote connection that waits for an end that is skipped; argument is its name"), endName)
                    case .unset:
                        part = L10n.format(LocalizedStringResource("promote.connection.spoken.unset", defaultValue: "Waits for %@, who has no target yet.", comment: "VoiceOver: a Promote connection that waits for an end with no target yet; argument is its name"), endName)
                    default:
                        part = L10n.format(LocalizedStringResource("promote.connection.spoken.notOnPage", defaultValue: "Waits for %@, who is not on this page.", comment: "VoiceOver: a Promote connection that waits for an end that is not on the page; argument is its name"), endName)
                    }
                }
            case .selfLink(let ref):
                part = L10n.format(LocalizedStringResource("promote.connection.spoken.selfLink", defaultValue: "Not promoted, both ends are %@.", comment: "VoiceOver: a Promote connection whose ends land on one record; argument is that record's ref"), ref)
            case .closesCycle:
                part = L10n.string(LocalizedStringResource("promote.connection.spoken.cycle", defaultValue: "Not promoted, these places would form a loop.", comment: "VoiceOver: a Promote connection that would make places loop"))
            }
            return sentence + ". " + part
        }
        /// The warning under a self-link subrow; `ref` is the record both ends land on.
        static func connectionSelfLink(ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.connection.selfLink", defaultValue: "Not promoted · both ends are %@", comment: "Warning under a Promote connection whose ends land on one record; argument is that record's ref"), ref)
        }
        /// The warning under a subrow that would make places loop.
        static func connectionCycle() -> String {
            L10n.string(LocalizedStringResource("promote.connection.cycle", defaultValue: "Not promoted · these places would form a loop", comment: "Warning under a Promote connection that would make places loop"))
        }
        /// The note under a subrow whose other end is not a row to work on; `name` is that end.
        static func connectionOtherEnd(name: String, promoted: Bool) -> String {
            if promoted {
                return L10n.format(LocalizedStringResource("promote.connection.otherEnd.promoted", defaultValue: "%@ is already promoted", comment: "Note under a Promote connection whose other end is already promoted; argument is its name"), name)
            }
            return L10n.format(LocalizedStringResource("promote.connection.otherEnd.notOnPage", defaultValue: "%@ is not on this page", comment: "Note under a Promote connection whose other end is not on the page; argument is its name"), name)
        }
        /// VoiceOver name of a row's list of subrows; `name` is the row's name.
        static func connectionsOf(name: String) -> String {
            L10n.format(LocalizedStringResource("promote.connection.of", defaultValue: "Connections of %@", comment: "VoiceOver name of the list of connections under a Promote row; argument is the row's name"), name)
        }
        /// The footer: what Done promotes, skips and leaves unselected, and how many connections promote.
        /// A zero skip or unselected part is left out. `connections` always shows.
        static func doneSummary(promote: Int, skip: Int, unselected: Int, connections: Int) -> String {
            var parts = [L10n.format(LocalizedStringResource("promote.done.promote", defaultValue: "Promote %lld", comment: "Footer part: how many rows Done promotes"), promote)]
            if skip > 0 {
                parts.append(L10n.format(LocalizedStringResource("promote.done.skip", defaultValue: "Skip %lld", comment: "Footer part: how many rows are skipped"), skip))
            }
            if unselected > 0 {
                parts.append(L10n.format(LocalizedStringResource("promote.done.unselected", defaultValue: "%lld unselected", comment: "Footer part: how many rows have no target yet"), unselected))
            }
            parts.append(L10n.format(LocalizedStringResource("promote.done.connections", defaultValue: "%lld connections", comment: "Footer part: how many connections Done promotes"), connections))
            return L10n.DesignSystem.factsJoin(parts)
        }
        static let promoting = LocalizedStringResource("promote.done.promoting", defaultValue: "Promoting", comment: "Done button while the batch is writing")
        static let done = LocalizedStringResource("promote.done.action", defaultValue: "Done", comment: "Promotes the rows on the Promote page")
        static let cancel = LocalizedStringResource("promote.cancel", defaultValue: "Cancel", comment: "Leaves the Promote page")
        static let staleTitle = LocalizedStringResource("promote.stale.title", defaultValue: "Nothing was promoted — the catalog changed while this page was open", comment: "Callout title when Done loses the revision race")
        static let graphUnavailable = LocalizedStringResource("promote.error.graphUnavailable", defaultValue: "Provenencia couldn't read this Evidence graph, so it can't list the rows to promote.", comment: "Callout when the Promote page opens without its Evidence graph; the page would otherwise look empty")
        static let tryAgain = LocalizedStringResource("promote.error.tryAgain", defaultValue: "Try again", comment: "Button in the Promote load error callout that loads the page again")
        static let graphUnavailableRepropose = LocalizedStringResource("promote.error.graphUnavailableRepropose", defaultValue: "Provenencia couldn't read this Evidence graph to propose the rows again. Your rows and decisions are kept.", comment: "Callout when proposing again after a decision can't read the Evidence graph")
        static let stale = LocalizedStringResource("promote.stale.notice", defaultValue: "Provenencia proposed the rows again. Rows you decided are kept. Review the updated rows and press Done.", comment: "Callout body when Done loses the revision race")
        static func promotedTitle(promoted: Int, connections: Int) -> String {
            L10n.format(LocalizedStringResource("promote.toast.promotedTitle", defaultValue: "Promoted %1$lld subjects and %2$lld connections", comment: "Toast title after Done; 1 = subjects promoted, 2 = connections promoted"), promoted, connections)
        }
        static func promotedBody(skipped: Int) -> String {
            L10n.format(LocalizedStringResource("promote.toast.promotedBody", defaultValue: "%lld subjects are still on the graph, not promoted yet", comment: "Toast body after Done; skipped subjects are not a rejection"), skipped)
        }
        static func unsavedDecisions(count: Int) -> String {
            L10n.format(LocalizedStringResource("promote.unsaved.decisions", defaultValue: "%#@decisions@", comment: "Names the Promote rows with a decided target, mid-sentence; argument is how many"), count)
        }
        static func unsavedResearchLabels(count: Int) -> String {
            L10n.format(LocalizedStringResource("promote.unsaved.researchLabels", defaultValue: "%#@labels@", comment: "Names the research labels typed on the Promote page and not yet saved, mid-sentence; argument is how many"), count)
        }
        static func openedFrom(name: String) -> String {
            L10n.format(LocalizedStringResource("promote.page.openedFrom", defaultValue: "Opened from %@", comment: "Shown once the rest of the graph is mapped; argument is the subject the page opened on"), name)
        }
        static func promoting(count: Int) -> String {
            L10n.format(LocalizedStringResource("promote.page.promoting", defaultValue: "%lld subjects on this graph", comment: "Header count once the whole graph is mapped"), count)
        }
        static func rowSummary(rows: Int, promoted: Int) -> String {
            L10n.format(LocalizedStringResource("promote.page.rowSummary", defaultValue: "%1$lld rows · %2$lld already promoted", comment: "Header once the whole graph is mapped; 1 = row count, 2 = already-promoted anchors"), rows, promoted)
        }
        static func singleSummary(more: Int) -> String {
            L10n.format(LocalizedStringResource("promote.page.singleSummary", defaultValue: "1 row · %lld more on this graph", comment: "Header before the rest of the graph is mapped; argument is how many other subjects"), more)
        }
        static let mapRestHint = LocalizedStringResource("promote.page.mapRestHint", defaultValue: "Adds a row for every other subject on this Evidence graph", comment: "Beside the control that maps the rest of the graph")
        static let columnSource = LocalizedStringResource("promote.page.column.source", defaultValue: "On this Source", comment: "Promote row column: the subject on this Source")
        static let columnTarget = LocalizedStringResource("promote.page.column.target", defaultValue: "Promotes to", comment: "Promote row column: the handle the subject will promote to")
        static let columnResearchLabel = LocalizedStringResource("promote.column.researchLabel", defaultValue: "Research label", comment: "Name of the help icon beside a Promote research label field")
        static let columnResearchLabelOptional = LocalizedStringResource("promote.column.researchLabelOptional", defaultValue: "Research label (optional)", comment: "Promote section column header over the research label fields")
        static let researchLabelHelp = LocalizedStringResource("promote.researchLabel.help", defaultValue: "Add a custom label to help identify people, places, events, organizations who don't have documented names or whose documented names are not yet known.", comment: "Help card on the Promote research label column")
        static func sectionCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource("promote.section.count", defaultValue: "%lld", comment: "How many rows are in a Promote section"), count)
        }
        static func sectionCountPromoted(rows: Int, promoted: Int) -> String {
            L10n.format(LocalizedStringResource("promote.section.countPromoted", defaultValue: "%1$lld · %2$lld already promoted", comment: "Promote section count when some rows were promoted earlier; 1 = rows, 2 = already promoted"), rows, promoted)
        }
        static let alreadyPromotedHeading = LocalizedStringResource("promote.row.alreadyPromotedHeading", defaultValue: "Already promoted", comment: "Heading above read-only rows promoted from this Source earlier")
        static let promotedEarlier = LocalizedStringResource("promote.row.promotedEarlier", defaultValue: "Promoted from this Source earlier", comment: "On a read-only already-promoted row, in the slot after the record it was promoted to")
        static func promotesTo(name: String) -> String {
            L10n.format(LocalizedStringResource("promote.target.promotesTo", defaultValue: "Promotes %@ to", comment: "Accessibility label for a row's target menu; argument is the subject's name"), name)
        }
        static func duplicateTitle(name: String, ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.warning.duplicateTitle", defaultValue: "%1$@ has also been selected to be promoted to %2$@", comment: "Warning title when two rows share a handle; 1 = the other subject's name, 2 = the handle ref"), name, ref)
        }
        static func duplicateNewTitle(name: String) -> String {
            L10n.format(LocalizedStringResource("promote.warning.duplicateNewTitle", defaultValue: "%@ has also been selected to be promoted as New and looks the same", comment: "Warning title when two New rows on the page match each other; argument is the other subject's name"), name)
        }
        static func duplicateBody(_ kind: EvidencePrimaryKind) -> String {
            L10n.string(kind.descriptor.copy.promoteDuplicateBody)
        }
        static func conflictTitle(ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.warning.conflictTitle", defaultValue: "A stronger match is %@", comment: "Warning title when a decided row disagrees with a new proposal; argument is the other handle ref"), ref)
        }
        static let conflictBody = LocalizedStringResource("promote.warning.conflictBody", defaultValue: "This choice is kept.", comment: "Warning body when a decided row disagrees with a new proposal")
        static let findOption = LocalizedStringResource("promote.target.find", defaultValue: "Find another record…", comment: "Promote target menu entry that opens a search over every record of the row's kind")
        static func searchLabel(name: String) -> String {
            L10n.format(LocalizedStringResource("promote.search.label", defaultValue: "Find another record for %@", comment: "VoiceOver label of the Promote record search field; argument is the subject's name"), name)
        }
        static let searchCancel = LocalizedStringResource("promote.search.cancel", defaultValue: "Cancel search", comment: "Button that closes the Promote record search and brings the target menu back")
        static let searchHint = LocalizedStringResource("promote.search.hint", defaultValue: "Type at least two letters of a name or a ref", comment: "Line of the Promote record search list before the query is long enough to search")
        static func searchNoMatches(_ kind: EvidencePrimaryKind, query: String) -> String {
            L10n.format(kind.descriptor.copy.promoteSearchNoMatches, query)
        }
        static func breadcrumb(ref: String) -> String {
            L10n.format(LocalizedStringResource("promote.breadcrumb", defaultValue: "Promote %@", comment: "Toolbar breadcrumb for the Promote place; argument is the subject ref"), ref)
        }
    }

    enum EvidenceGraph {
        static let goneNotice = LocalizedStringResource(
            "evidenceGraph.page.goneNotice",
            defaultValue: "This Evidence graph no longer exists.",
            comment: "Notice after leaving an Evidence graph page, or its Promote page, whose graph or its Source was deleted; the graph's name is gone with it"
        )

        static let emptyTitle = LocalizedStringResource(
            "evidenceGraph.empty.title",
            defaultValue: "No subjects yet",
            comment: "Empty Evidence graph title before any Person/Event/Place cards exist"
        )

        static let emptyMessage = LocalizedStringResource(
            "evidenceGraph.empty.message",
            defaultValue: "Pick a tool above, then click the grid to place the first person, event, place or organization from this source.",
            comment: "Empty Evidence graph body guiding the researcher to arm a palette tool"
        )

        static let uncitedAccessibility = LocalizedStringResource(
            "evidenceGraph.subject.uncitedAccessibility",
            defaultValue: "Uncited — no citations attached yet",
            comment: "VoiceOver fragment when a primary subject card has no Observations"
        )

        static let citedAccessibility = LocalizedStringResource(
            "evidenceGraph.subject.citedAccessibility",
            defaultValue: "Cited",
            comment: "VoiceOver fragment when a primary subject card has at least one Observation"
        )

        static let subjectsRotor = LocalizedStringResource(
            "evidenceGraph.rotor.subjects",
            defaultValue: "Subjects",
            comment: "VoiceOver rotor name for jumping between Evidence graph subject cards"
        )

        static let toolRole = LocalizedStringResource(
            "evidenceGraph.palette.toolRole",
            defaultValue: "tool",
            comment: "VoiceOver middle token for a palette toggle (Add person, tool, off)"
        )

        static let toolOn = LocalizedStringResource(
            "evidenceGraph.palette.toolOn",
            defaultValue: "on",
            comment: "VoiceOver state when a palette tool is armed"
        )

        static let toolOff = LocalizedStringResource(
            "evidenceGraph.palette.toolOff",
            defaultValue: "off",
            comment: "VoiceOver state when a palette tool is idle"
        )

        static let armedEscHint = LocalizedStringResource(
            "evidenceGraph.armed.escHint",
            defaultValue: "esc to cancel",
            comment: "Secondary hint beside the armed placement banner"
        )

        static let createConfirm = LocalizedStringResource(
            "evidenceGraph.create.confirm",
            defaultValue: "Add",
            comment: "Confirm button on the Evidence graph create-subject dialog"
        )

        static let createCancel = LocalizedStringResource(
            "evidenceGraph.create.cancel",
            defaultValue: "Cancel",
            comment: "Cancel button on the Evidence graph's create, edit, Move and Connect dialogs"
        )

        static let editConfirm = LocalizedStringResource(
            "evidenceGraph.edit.confirm",
            defaultValue: "Save",
            comment: "Confirm button on the Evidence graph edit-subject dialog and on the Connect sheet that edits a connection's term"
        )

        static let editAccessibility = LocalizedStringResource(
            "evidenceGraph.subject.editAccessibility",
            defaultValue: "Edit label and description",
            comment: "VoiceOver action / tooltip for the subject card edit pencil"
        )

        static let editPropertyAccessibility = LocalizedStringResource(
            "evidenceGraph.subject.editPropertyAccessibility",
            defaultValue: "Edit property",
            comment: "VoiceOver action on a Subject card that opens its first property row for editing in place, in a sheet for a name or date row, or in the citation composer for a picture row"
        )

        /// VoiceOver for card trash: "Delete {kind} {label or sentence}, {ref}".
        static func deleteAccessibility(kind: String, label: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.subject.deleteAccessibility",
                defaultValue: "Delete %1$@ %2$@, %3$@",
                comment: "VoiceOver for graph card trash; arguments are kind, label or sentence, catalog ref"
            ), kind, label, ref)
        }

        static let addProperty = LocalizedStringResource(
            "evidenceGraph.subject.addProperty",
            defaultValue: "Add property",
            comment: "Add property on a subject card: opens a row on the card to type a property into"
        )

        static let addPropertyUnavailable = LocalizedStringResource(
            "evidenceGraph.subject.addPropertyUnavailable",
            defaultValue: "Add property, unavailable — this evidence graph has no artifacts",
            comment: "VoiceOver when Add property is disabled because the graph has no Artifact"
        )

        static let addPropertyNeedsCitation = LocalizedStringResource(
            "evidenceGraph.subject.addPropertyNeedsCitation",
            defaultValue: "Add a Citation to add properties",
            comment: "Add property's words on a card when the shown Artifact has no Citation; a click starts a new Citation"
        )

        static let rowPropertyPlaceholder = LocalizedStringResource(
            "evidenceGraph.row.propertyPlaceholder",
            defaultValue: "Property",
            comment: "Placeholder of the open row's property picker on a card"
        )

        static let rowNoPropertyMatches = LocalizedStringResource(
            "evidenceGraph.row.noPropertyMatches",
            defaultValue: "No property matches",
            comment: "Line in the open row's property list when the typed text matches no Property"
        )

        static let rowValuePlaceholder = LocalizedStringResource(
            "evidenceGraph.row.valuePlaceholder",
            defaultValue: "Value",
            comment: "Placeholder of the open row's text value field"
        )

        static let rowNumberPlaceholder = LocalizedStringResource(
            "evidenceGraph.row.numberPlaceholder",
            defaultValue: "Number",
            comment: "Placeholder of the open row's whole-number value field"
        )

        static let rowTermPlaceholder = LocalizedStringResource(
            "evidenceGraph.row.termPlaceholder",
            defaultValue: "Term",
            comment: "Placeholder of the open row's term picker"
        )

        static let rowYesNoPlaceholder = LocalizedStringResource(
            "evidenceGraph.row.yesNoPlaceholder",
            defaultValue: "Yes or no",
            comment: "Placeholder of the open row's yes-or-no picker"
        )

        static let rowNewTerm = LocalizedStringResource(
            "evidenceGraph.row.newTerm",
            defaultValue: "New term…",
            comment: "Last option of a term list: the open row's, which opens the New term sheet, and the Connect sheet's, which shows its New term field"
        )

        static let rowSaving = LocalizedStringResource(
            "evidenceGraph.row.saving",
            defaultValue: "Saving",
            comment: "Quiet word on the open row while its Observation is being written"
        )

        static let rowInSheet = LocalizedStringResource(
            "evidenceGraph.row.inSheet",
            defaultValue: "In the sheet",
            comment: "The open row's words while its value is edited in the sheet over the graph"
        )

        static let rowNegative = LocalizedStringResource(
            "evidenceGraph.row.negative",
            defaultValue: "Negative",
            comment: "Label of the open row's checkbox that saves the Observation as a negative one; also what VoiceOver says"
        )

        static let rowNegativeHelp = LocalizedStringResource(
            "evidenceGraph.row.negativeHelp",
            defaultValue: "The record says this is not so",
            comment: "VoiceOver help of the open row's Negative checkbox"
        )

        static func rowPropertyAccessibility(subject: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.row.propertyAccessibility",
                defaultValue: "Add property to %@",
                comment: "VoiceOver name of the open row's property picker; argument is the Subject's label"
            ), subject)
        }

        static func rowUnsavedLabel(property: String, subject: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.row.unsavedLabel",
                defaultValue: "%1$@ on %2$@",
                comment: "Name of an unsaved open row in the Discard changes question; arguments are the Property and the Subject"
            ), property, subject)
        }

        static func newTermTitle(property: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.newTerm.title",
                defaultValue: "New term for %@",
                comment: "Title of the New term sheet; argument is the Property's label"
            ), property)
        }

        static let newTermField = LocalizedStringResource(
            "evidenceGraph.newTerm.field",
            defaultValue: "Term",
            comment: "Label of the New term sheet's one field"
        )

        static let newTermConfirm = LocalizedStringResource(
            "evidenceGraph.newTerm.confirm",
            defaultValue: "Add term",
            comment: "Confirm button of the New term sheet"
        )

        // MARK: Promote + membership footer (S9-D8 / S9-04)

        static let promote = LocalizedStringResource(
            "evidenceGraph.subject.promote",
            defaultValue: "Promote",
            comment: "Footer button on an unpromoted primary card that creates its Person, Event or Place"
        )

        static func promoteAccessibility(label: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.subject.promoteAccessibility",
                defaultValue: "Promote %1$@, %2$@",
                comment: "VoiceOver for the Promote footer; arguments are the subject label and its candidate ref"
            ), label, ref)
        }

        static func openHandleAccessibility(kind: EvidencePrimaryKind, ref: String) -> String {
            L10n.format(kind.descriptor.copy.openAccessibility, ref)
        }

        static func canvasAccessibility(graph: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.canvas.accessibilityLabel",
                defaultValue: "Evidence graph, %@",
                comment: "VoiceOver label of the Evidence graph canvas; argument is the graph's name"
            ), graph)
        }

        static let promoteAll = LocalizedStringResource(
            "evidenceGraph.header.promoteAll",
            defaultValue: "Promote all",
            comment: "Secondary header button that opens Promote with every subject expanded; also the breadcrumb for that entry"
        )

        static let jumpToSourcePage = LocalizedStringResource(
            "evidenceGraph.header.jumpToSourcePage",
            defaultValue: "Jump to Source page",
            comment: "Secondary header button that opens this Source’s page"
        )

        static func jumpToSourcePageAccessibility(title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.header.jumpToSourcePageAccessibility",
                defaultValue: "Jump to Source page — %@",
                comment: "VoiceOver for the header jump; argument is the Source title"
            ), title)
        }

        static let citationsArtifact = LocalizedStringResource(
            "evidenceGraph.citations.artifactSwitcher",
            defaultValue: "Artifact",
            comment: "VoiceOver label of the Citations control's select that picks which Artifact it shows"
        )

        static let openFile = LocalizedStringResource(
            "evidenceGraph.citations.openFile",
            defaultValue: "Open",
            comment: "Secondary button in the Citations control that opens the shown Artifact's file in its own app"
        )

        static let openFileHelp = LocalizedStringResource(
            "evidenceGraph.citations.openFileHelp",
            defaultValue: "Open in its app",
            comment: "Tooltip on the Citations control's Open button"
        )

        static func openFileAccessibility(filename: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.citations.openFileAccessibility",
                defaultValue: "Open %@ in its app",
                comment: "VoiceOver for the Citations control's Open button; argument is the file name"
            ), filename)
        }

        static func citationHelpCount(named: String, count: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.citations.citationHelpCount",
                defaultValue: "%1$@ · %2$@",
                comment: "Tooltip of a Citation row in the Citations control; arguments are the ref and label text, then the count of Observations in words"
            ), named, count)
        }

        static let toastCitationDeletedTitle = LocalizedStringResource(
            "evidenceGraph.toast.citationDeletedTitle",
            defaultValue: "Citation deleted",
            comment: "Toast title after a Citation is deleted from the Evidence graph"
        )

        static let toastObservationDeletedTitle = LocalizedStringResource(
            "evidenceGraph.toast.observationDeletedTitle",
            defaultValue: "Observation deleted",
            comment: "Toast title after an Observation is deleted from a row's menu on the Evidence graph"
        )

        static let rowMenuEdit = LocalizedStringResource(
            "evidenceGraph.rowMenu.edit",
            defaultValue: "Edit",
            comment: "Item of the right-click menu on an Evidence graph card's saved row, which opens the row for editing, and on a connection's sentence, which opens the Connect sheet to change its term"
        )

        static let rowMenuDelete = LocalizedStringResource(
            "evidenceGraph.rowMenu.delete",
            defaultValue: "Delete…",
            comment: "Item of a saved row's right-click menu on an Evidence graph card that shows what deleting the row removes"
        )

        static let moveTitle = LocalizedStringResource(
            "evidenceGraph.move.title",
            defaultValue: "Move to Citation",
            comment: "Title of the Move to Citation sheet on the Evidence graph"
        )

        static let moveArtifactField = LocalizedStringResource(
            "evidenceGraph.move.artifactField",
            defaultValue: "Artifact",
            comment: "Label of the Artifact selector in the Move to Citation sheet"
        )

        static let moveCitationField = LocalizedStringResource(
            "evidenceGraph.move.citationField",
            defaultValue: "Citation",
            comment: "Label of the Citation selector in the Move to Citation sheet"
        )

        static let moveCurrent = LocalizedStringResource(
            "evidenceGraph.move.current",
            defaultValue: "Current",
            comment: "Badge on the row's own Citation in the Move to Citation sheet's Citation selector"
        )

        static let movePictureHint = LocalizedStringResource(
            "evidenceGraph.move.pictureHint",
            defaultValue: "A picture stays on its Artifact.",
            comment: "Hint under the Move to Citation sheet's Artifact selector when the row is a picture, which cannot change Artifact"
        )

        static let moveSentenceHint = LocalizedStringResource(
            "evidenceGraph.move.sentenceHint",
            defaultValue: "Moves the connection. Its other rows stay on their own Citations.",
            comment: "Hint under the Move to Citation sheet's Citation selector when it moves a connection's sentence"
        )

        static let moveConfirm = LocalizedStringResource(
            "evidenceGraph.move.confirm",
            defaultValue: "Move",
            comment: "Confirm button of the Move to Citation sheet"
        )

        static let rowMenuMove = LocalizedStringResource(
            "evidenceGraph.rowMenu.move",
            defaultValue: "Move to Citation…",
            comment: "Item of a saved row's or a connection sentence's right-click menu on an Evidence graph card that opens the Move to Citation sheet"
        )

        static let toastObservationMovedTitle = LocalizedStringResource(
            "evidenceGraph.toast.observationMovedTitle",
            defaultValue: "Observation moved",
            comment: "Toast title after an Observation is moved to another Citation on the Evidence graph"
        )

        static let toastConnectionMovedTitle = LocalizedStringResource(
            "evidenceGraph.toast.connectionMovedTitle",
            defaultValue: "Connection moved",
            comment: "Toast title after a connection is moved to another Citation on the Evidence graph"
        )

        static func toastMovedBody(ref: String, citationRef: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.toast.movedBody",
                defaultValue: "%1$@ now cites %2$@.",
                comment: "Toast body after a row or connection is moved to another Citation; arguments are its ref and the target Citation's ref"
            ), ref, citationRef)
        }

        static let toastSubjectDeletedTitle = LocalizedStringResource(
            "evidenceGraph.toast.subjectDeletedTitle",
            defaultValue: "Subject deleted",
            comment: "Toast title after a Subject is deleted from the Evidence graph"
        )

        static func toastDeletedBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.toast.deletedBody",
                defaultValue: "%@ was deleted.",
                comment: "Toast body after a Citation, Subject or Observation is deleted from the Evidence graph; argument is its ref"
            ), ref)
        }

        static func citationHelp(ref: String, label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.citations.citationHelp",
                defaultValue: "%1$@ — %2$@",
                comment: "Tooltip of a Citation row in the Citations control; arguments are the Citation's ref and its label"
            ), ref, label)
        }

        static func fileMeta(filename: String, kind: String, size: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.citations.fileMeta",
                defaultValue: "%1$@ · %2$@ · %3$@",
                comment: "Meta line of a file row in the Citations control's Artifact menu; arguments are the file name, the kind, and the size"
            ), filename, kind, size)
        }

        static let citationsTitle = LocalizedStringResource(
            "evidenceGraph.citations.title",
            defaultValue: "Citations",
            comment: "Title and VoiceOver label of the Citations control on the Evidence graph"
        )

        static let newCitation = LocalizedStringResource(
            "evidenceGraph.citations.new",
            defaultValue: "New Citation",
            comment: "Label of the Citations control's button that opens the Citation composer on a blank Citation"
        )

        static let editCitation = LocalizedStringResource(
            "evidenceGraph.citations.edit",
            defaultValue: "Edit Citation",
            comment: "Item of a Citation's right-click menu in the Citations control that opens it in the Citation composer"
        )

        static let deleteCitation = LocalizedStringResource(
            "evidenceGraph.citations.delete",
            defaultValue: "Delete Citation…",
            comment: "Item of a Citation's right-click menu in the Citations control that shows what deleting it removes"
        )

        static let hideCitations = LocalizedStringResource(
            "evidenceGraph.citations.hide",
            defaultValue: "Hide Citations",
            comment: "Tooltip and VoiceOver label of the button that collapses the Citations control"
        )

        static let showCitations = LocalizedStringResource(
            "evidenceGraph.citations.show",
            defaultValue: "Show Citations",
            comment: "Tooltip and VoiceOver label of the button that expands the collapsed Citations control"
        )

        static let previousArtifact = LocalizedStringResource(
            "evidenceGraph.citations.previousArtifact",
            defaultValue: "Previous Artifact",
            comment: "Tooltip and VoiceOver label of the Citations control's button that shows the previous Artifact"
        )

        static let nextArtifact = LocalizedStringResource(
            "evidenceGraph.citations.nextArtifact",
            defaultValue: "Next Artifact",
            comment: "Tooltip and VoiceOver label of the Citations control's button that shows the next Artifact"
        )

        static let noFileToOpen = LocalizedStringResource(
            "evidenceGraph.citations.noFileToOpen",
            defaultValue: "This Artifact has no file to open.",
            comment: "Tooltip of the disabled Open button in the Citations control when the shown Artifact has no file"
        )

        static let noCitations = LocalizedStringResource(
            "evidenceGraph.citations.noCitations",
            defaultValue: "No Citations on this Artifact yet.",
            comment: "Note in the Citations control when the shown Artifact has no Citations"
        )

        static let citationsReadFailedTitle = LocalizedStringResource(
            "evidenceGraph.citations.readFailedTitle",
            defaultValue: "Citations could not be read",
            comment: "Title of the callout in the Citations control when the list of Citations failed to load"
        )

        static let citationNoLabel = LocalizedStringResource(
            "evidenceGraph.citations.noLabel",
            defaultValue: "No label",
            comment: "Second line of a collapsed Citations control button when the Citation has no label"
        )

        static let fileOpenFailedTitle = LocalizedStringResource(
            "evidenceGraph.fileOpenFailed.title",
            defaultValue: "Can't open the file",
            comment: "Title of the danger callout when Open cannot find or refuses the Artifact file"
        )

        static func fileNotFoundMessage(name: String, filename: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.fileNotFound.message",
                defaultValue: "%1$@ points at %2$@, which is no longer where Provenencia stored it.",
                comment: "Body of the missing-file callout; arguments are the Artifact name and the file name"
            ), name, filename)
        }

        static let negatedPrefix = LocalizedStringResource(
            "evidenceGraph.row.negatedPrefix",
            defaultValue: "Not",
            comment: "Pill before a negative Observation value on a card row"
        )

        static let negatedAccessibility = LocalizedStringResource(
            "evidenceGraph.row.negatedAccessibility",
            defaultValue: "Negated",
            comment: "VoiceOver mark when a cited graph row has polarity negative"
        )

        static func conflictOneOf(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.row.conflictOneOf",
                defaultValue: "one of %lld values",
                comment: "VoiceOver fragment when a cited row shares its Property; argument is how many"
            ), count)
        }

        static let citedRowEditHint = LocalizedStringResource(
            "evidenceGraph.row.editHint",
            defaultValue: "Edit property",
            comment: "Trailing VoiceOver hint on a cited graph row that opens its value in a sheet (a name or date) or the composer (a picture)"
        )

        static let legendConflict = LocalizedStringResource(
            "evidenceGraph.legend.conflict",
            defaultValue: "Conflict — competing values",
            comment: "Canvas legend line for the ochre conflict bracket"
        )

        static let noArtifactTitle = LocalizedStringResource(
            "evidenceGraph.noArtifact.title",
            defaultValue: "No artifacts in this evidence graph",
            comment: "Title on the graph-wide No-Artifact warning callout"
        )

        static let noArtifactMessage = LocalizedStringResource(
            "evidenceGraph.noArtifact.message",
            defaultValue: "Citing needs an artifact linked to this evidence graph. Place tools, Connect, and Add property stay disabled until one is linked.",
            comment: "Body on the graph-wide No-Artifact warning callout"
        )

        static let noArtifactAction = LocalizedStringResource(
            "evidenceGraph.noArtifact.action",
            defaultValue: "Go to Source page",
            comment: "Callout action that navigates to the Source page to link an Artifact"
        )

        static let readErrorTitle = LocalizedStringResource(
            "evidenceGraph.readError.title",
            defaultValue: "This evidence graph could not be read",
            comment: "Title on the canvas callout when the Evidence graph's rows failed to load; the body is the error text"
        )

        static let readAgain = LocalizedStringResource(
            "evidenceGraph.readError.readAgain",
            defaultValue: "Read again",
            comment: "Button that reads a canvas's Evidence graph again after it failed to load"
        )

        static let labelField = LocalizedStringResource(
            "evidenceGraph.create.labelField",
            defaultValue: "Label",
            comment: "Label field title on the create-subject dialog"
        )

        static let workingLabelHint = LocalizedStringResource(
            "evidenceGraph.create.workingLabelHint",
            defaultValue: "Working label. Cards show the cited name once one is recorded.",
            comment: "Caption under Label on the graph primary create/edit dialog"
        )

        static let descriptionField = LocalizedStringResource(
            "evidenceGraph.create.descriptionField",
            defaultValue: "Description",
            comment: "Description field title on the create-subject dialog"
        )

        static let labelRequired = LocalizedStringResource(
            "evidenceGraph.create.labelRequired",
            defaultValue: "Enter a working label",
            comment: "Validation when create-subject label is blank"
        )

        static let typesUnavailable = LocalizedStringResource(
            "evidenceGraph.create.typesUnavailable",
            defaultValue: "Subject types are not available for this project",
            comment: "Error when seeded Person/Event/Place types could not be loaded"
        )

        static let positionPersistFailedTitle = LocalizedStringResource(
            "evidenceGraph.position.persistFailedTitle",
            defaultValue: "Couldn't save position",
            comment: "Toast title when setSubjectPosition fails after drag or arrow move"
        )

        static let toolConnect = LocalizedStringResource(
            "evidenceGraph.palette.connect",
            defaultValue: "Connect",
            comment: "Evidence graph palette tool to link two primary subjects with a bridge"
        )

        static let toolSelect = LocalizedStringResource(
            "evidenceGraph.palette.select",
            defaultValue: "Select",
            comment: "Evidence graph palette tool that draws a rectangle to select subject cards"
        )

        static let toolSelectHelp = LocalizedStringResource(
            "evidenceGraph.palette.selectHelp",
            defaultValue: "Hold Shift to select",
            comment: "Tooltip on the palette Select tool; Shift-drag on empty canvas draws the same rectangle"
        )

        static let armedHintConnect = LocalizedStringResource(
            "evidenceGraph.armed.hintConnect",
            defaultValue: "Select the first subject",
            comment: "Banner when Connect is armed and no origin is chosen yet"
        )

        static let armedHintConnectPickB = LocalizedStringResource(
            "evidenceGraph.armed.hintConnectPickB",
            defaultValue: "Select the second subject",
            comment: "Banner when Connect has origin A and is waiting for B"
        )

        static let connectingFrom = LocalizedStringResource(
            "evidenceGraph.connect.connectingFrom",
            defaultValue: "connecting from",
            comment: "Mono status line on primary card A while Connect waits for B"
        )

        static let defaultLabelRelationship = LocalizedStringResource(
            "evidenceGraph.create.defaultLabelRelationship",
            defaultValue: "New relationship",
            comment: "Prefill label when creating a relationship bridge"
        )

        static let defaultLabelParticipation = LocalizedStringResource(
            "evidenceGraph.create.defaultLabelParticipation",
            defaultValue: "New participation",
            comment: "Prefill label when creating a participation bridge"
        )

        static let defaultLabelLocation = LocalizedStringResource(
            "evidenceGraph.create.defaultLabelLocation",
            defaultValue: "New location",
            comment: "Prefill label when creating a location bridge"
        )

        static let bridgeHonestyBody = LocalizedStringResource(
            "evidenceGraph.bridge.honestyBody",
            defaultValue: "Prototype link — not cited evidence",
            comment: "Permanent honesty copy on S6-04 bridge cards"
        )

        static let bridgeHonestyAccessibility = LocalizedStringResource(
            "evidenceGraph.bridge.honestyAccessibility",
            defaultValue: "Prototype link, not cited evidence",
            comment: "VoiceOver fragment for bridge honesty"
        )

        /// Location: "{event} took place in {place}".
        static func bridgeSummaryLocation(event: String, place: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.location",
                defaultValue: "%1$@ took place in %2$@",
                comment: "Location edge summary; arguments are event label then place label"
            ), event, place)
        }

        /// Location mid-phrase when endpoint labels are incomplete.
        static let bridgeSummaryLocationBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.locationBare",
            defaultValue: "Took place in",
            comment: "Location edge summary when event/place endpoint labels are missing"
        )

        /// Relationship: "{person} is the {type} of {related_to}".
        static func bridgeSummaryRelationship(person: String, type: String, related: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.relationship",
                defaultValue: "%1$@ is the %2$@ of %3$@",
                comment: "Relationship edge summary; arguments are person, relationship_type, related_to"
            ), person, type, related)
        }

        /// Relationship without type: "{person} is related to {related_to}".
        static func bridgeSummaryRelationshipFallback(person: String, related: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.relationshipFallback",
                defaultValue: "%1$@ is related to %2$@",
                comment: "Relationship edge summary without relationship_type; person then related_to"
            ), person, related)
        }

        /// Relationship mid-phrase when only the type term is known.
        static func bridgeSummaryRelationshipTypeOnly(type: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.relationshipTypeOnly",
                defaultValue: "Is the %@ of",
                comment: "Relationship edge summary when endpoint labels are missing; argument is type"
            ), type)
        }

        static let bridgeSummaryRelationshipBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.relationshipBare",
            defaultValue: "Is related to",
            comment: "Relationship edge summary when type and endpoint labels are missing"
        )

        /// Place relationship: "{from} is {type} {to}".
        static func bridgeSummaryPlaceRelationship(from: String, type: String, to: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.placeRelationship",
                defaultValue: "%1$@ is %2$@ %3$@",
                comment: "Place relationship edge summary; arguments are from place, type, to place"
            ), from, type, to)
        }

        static func bridgeSummaryPlaceRelationshipFallback(from: String, to: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.placeRelationshipFallback",
                defaultValue: "%1$@ relates to %2$@",
                comment: "Place relationship edge summary without type; from then to"
            ), from, to)
        }

        static func bridgeSummaryPlaceRelationshipTypeOnly(type: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.placeRelationshipTypeOnly",
                defaultValue: "Is %@ of",
                comment: "Place relationship mid-phrase when endpoints missing; argument is type"
            ), type)
        }

        static let bridgeSummaryPlaceRelationshipBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.placeRelationshipBare",
            defaultValue: "Relates to",
            comment: "Place relationship edge summary when type and endpoints are missing"
        )

        /// Participation with role: "{person} participated as {role} at {event}".
        static func bridgeSummaryParticipation(person: String, role: String, event: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.participation",
                defaultValue: "%1$@ participated as %2$@ at %3$@",
                comment: "Participation edge summary; arguments are person, role, event"
            ), person, role, event)
        }

        /// Participation without role: "{person} participated in {event}".
        static func bridgeSummaryParticipationFallback(person: String, event: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.participationFallback",
                defaultValue: "%1$@ participated in %2$@",
                comment: "Participation edge summary without role; arguments are person then event"
            ), person, event)
        }

        /// Participation mid-phrase when only the role term is known.
        static func bridgeSummaryParticipationRoleOnly(role: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.participationRoleOnly",
                defaultValue: "Participated as %@",
                comment: "Participation edge summary when endpoint labels are missing; argument is role"
            ), role)
        }

        static let bridgeSummaryParticipationBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.participationBare",
            defaultValue: "Participated in",
            comment: "Participation edge summary when role and endpoint labels are missing"
        )

        /// Membership with role: "{person} belonged to {organization} as {role}".
        static func bridgeSummaryOrganizationMembership(person: String, role: String, organization: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.organizationMembership",
                defaultValue: "%1$@ belonged to %3$@ as %2$@",
                comment: "Membership edge summary; arguments are person, role, organization"
            ), person, role, organization)
        }

        /// Membership without role: "{person} belonged to {organization}".
        static func bridgeSummaryOrganizationMembershipFallback(person: String, organization: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.organizationMembershipFallback",
                defaultValue: "%1$@ belonged to %2$@",
                comment: "Membership edge summary without role; arguments are person then organization"
            ), person, organization)
        }

        /// Membership mid-phrase when only the role term is known.
        static func bridgeSummaryOrganizationMembershipRoleOnly(role: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.organizationMembershipRoleOnly",
                defaultValue: "Belonged as %@",
                comment: "Membership edge summary when endpoint labels are missing; argument is role"
            ), role)
        }

        static let bridgeSummaryOrganizationMembershipBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.organizationMembershipBare",
            defaultValue: "Belonged to",
            comment: "Membership edge summary when role and endpoint labels are missing"
        )

        /// Organization participation: "{organization} took part in {event}".
        static func bridgeSummaryOrganizationParticipation(organization: String, event: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.summary.organizationParticipation",
                defaultValue: "%1$@ took part in %2$@",
                comment: "Organization participation edge summary; arguments are organization then event"
            ), organization, event)
        }

        static let bridgeSummaryOrganizationParticipationBare = LocalizedStringResource(
            "evidenceGraph.bridge.summary.organizationParticipationBare",
            defaultValue: "Took part in",
            comment: "Organization participation edge summary when endpoint labels are missing"
        )

        /// "%1$@ was born" for a subject's birth; the argument is the person.
        static func bridgeSentenceBirthSubject(person: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.birthSubject",
                defaultValue: "%1$@ was born",
                comment: "Connection sentence for a person who is the subject of a birth; the argument is the person"
            ), person)
        }

        /// "%1$@ died" for a subject's death; the argument is the person.
        static func bridgeSentenceDeathSubject(person: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.deathSubject",
                defaultValue: "%1$@ died",
                comment: "Connection sentence for a person who is the subject of a death; the argument is the person"
            ), person)
        }

        /// "%1$@ was baptized" for a subject's baptism; the argument is the person.
        static func bridgeSentenceBaptismSubject(person: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.baptismSubject",
                defaultValue: "%1$@ was baptized",
                comment: "Connection sentence for a person who is the subject of a baptism; the argument is the person"
            ), person)
        }

        /// "%1$@ married (%2$@)" for a subject's marriage; arguments are person then event title.
        static func bridgeSentenceMarriageSubject(person: String, event: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.marriageSubject",
                defaultValue: "%1$@ married (%2$@)",
                comment: "Connection sentence for a person who is the subject of a marriage; arguments are person then event title"
            ), person, event)
        }

        /// "%1$@'s funeral (%2$@)" for a subject's funeral; arguments are person then event title.
        static func bridgeSentenceFuneralSubject(person: String, event: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.funeralSubject",
                defaultValue: "%1$@'s funeral (%2$@)",
                comment: "Connection sentence for a person who is the subject of a funeral; arguments are person then event title"
            ), person, event)
        }

        /// "%1$@ was buried" for a subject's burial; the argument is the person.
        static func bridgeSentenceBurialSubject(person: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.burialSubject",
                defaultValue: "%1$@ was buried",
                comment: "Connection sentence for a person who is the subject of a burial; the argument is the person"
            ), person)
        }

        /// "%1$@ is part of %2$@"; arguments are the part, then the whole.
        static func bridgeSentencePlacePartOf(part: String, whole: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.placePartOf",
                defaultValue: "%1$@ is part of %2$@",
                comment: "Connection sentence for part of; arguments are the part, then the whole"
            ), part, whole)
        }

        /// "%1$@ was succeeded by %2$@"; arguments are the earlier place, then the later.
        static func bridgeSentencePlaceSucceededBy(earlier: String, later: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.placeSucceededBy",
                defaultValue: "%1$@ was succeeded by %2$@",
                comment: "Connection sentence for succeeded by; arguments are the earlier place, then the later"
            ), earlier, later)
        }

        /// "%1$@ and %2$@ are spouses"; arguments are the two people.
        static func bridgeSentenceSpouse(a: String, b: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.spouse",
                defaultValue: "%1$@ and %2$@ are spouses",
                comment: "Connection sentence for spouses; arguments are the two people"
            ), a, b)
        }

        /// "%1$@ and %2$@ are siblings"; arguments are the two people.
        static func bridgeSentenceSibling(a: String, b: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.sibling",
                defaultValue: "%1$@ and %2$@ are siblings",
                comment: "Connection sentence for siblings; arguments are the two people"
            ), a, b)
        }

        /// "%1$@ was a member of %2$@"; arguments are the person, then the organization.
        static func bridgeSentenceOrganizationMembershipMember(person: String, organization: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.sentence.organizationMembershipMember",
                defaultValue: "%1$@ was a member of %2$@",
                comment: "Connection sentence for a person who was a member of an organization; arguments are the person, then the organization"
            ), person, organization)
        }

        static let bridgeSentenceOrganizationMembershipMemberPhrase = LocalizedStringResource(
            "evidenceGraph.bridge.sentence.organizationMembershipMemberPhrase",
            defaultValue: "Member of",
            comment: "Card phrase of a membership whose role is Member"
        )

        static let linksRotor = LocalizedStringResource(
            "evidenceGraph.rotor.links",
            defaultValue: "Links",
            comment: "VoiceOver rotor name for jumping between Evidence graph bridge cards"
        )

        static let connectRulesUnavailableTitle = LocalizedStringResource(
            "evidenceGraph.connect.rulesUnavailableTitle",
            defaultValue: "Connect is unavailable",
            comment: "Toast title when the connect-rules catalog read fails"
        )

        static let connectNewTitle = LocalizedStringResource(
            "evidenceGraph.connect.newTitle",
            defaultValue: "New connection",
            comment: "Title of the Connect sheet that asks for the term of a connection between two picked cards"
        )

        static let connectEditTitle = LocalizedStringResource(
            "evidenceGraph.connect.editTitle",
            defaultValue: "Edit connection",
            comment: "Title of the Connect sheet that changes the term of a saved connection"
        )

        static let connectConfirm = LocalizedStringResource(
            "evidenceGraph.connect.confirm",
            defaultValue: "Connect",
            comment: "Confirm button of the Connect sheet that writes a new connection"
        )

        static let connectTermPlaceholder = LocalizedStringResource(
            "evidenceGraph.connect.termPlaceholder",
            defaultValue: "Choose a term",
            comment: "Placeholder of the Connect sheet's term list, before a term is chosen"
        )

        static let connectNewTermField = LocalizedStringResource(
            "evidenceGraph.connect.newTermField",
            defaultValue: "New term",
            comment: "Label of the field the Connect sheet shows under its term list after New term… is chosen"
        )

        static let connectNewTermPlaceholder = LocalizedStringResource(
            "evidenceGraph.connect.newTermPlaceholder",
            defaultValue: "Type the new term",
            comment: "Placeholder of the Connect sheet's New term field"
        )

        static let connectNewTermSpoken = LocalizedStringResource(
            "evidenceGraph.connect.newTermSpoken",
            defaultValue: "New term, action",
            comment: "What VoiceOver says for the pinned New term… row of the Connect sheet's term list: it names an action, not a term"
        )

        static func connectCites(citation: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.connect.cites",
                defaultValue: "Cites %@",
                comment: "Help text under the Connect sheet's term list; the argument is the selected Citation's ref and description"
            ), citation)
        }

        static let connectNeedsCitationTitle = LocalizedStringResource(
            "evidenceGraph.connect.needsCitationTitle",
            defaultValue: "No Citation to cite",
            comment: "Toast title when two cards are picked to connect and the shown Artifact has no Citation"
        )

        static let connectNeedsCitationBody = LocalizedStringResource(
            "evidenceGraph.connect.needsCitationBody",
            defaultValue: "Add a Citation in the Citations control, then connect.",
            comment: "Toast body when two cards are picked to connect and the shown Artifact has no Citation"
        )

        static let connectEndGone = LocalizedStringResource(
            "evidenceGraph.connect.endGone",
            defaultValue: "One of these cards is no longer on the graph.",
            comment: "Error in the Connect sheet when one of the two picked cards has left the graph"
        )

        static let connectFailedTitle = LocalizedStringResource(
            "evidenceGraph.connect.failedTitle",
            defaultValue: "Connection not saved",
            comment: "Toast title when writing a connection with no term fails; the body is the engine's message"
        )

        static let toastConnectionSavedTitle = LocalizedStringResource(
            "evidenceGraph.toast.connectionSavedTitle",
            defaultValue: "Connection saved",
            comment: "Toast title after Connect writes a connection on the Evidence graph"
        )

        static func toastConnectionSavedBody(sentence: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.toast.connectionSavedBody",
                defaultValue: "%1$@ · %2$@",
                comment: "Toast body after Connect writes a connection; arguments are the connection's sentence and its ref"
            ), sentence, ref)
        }

        static let connectRefusedPairBody = LocalizedStringResource(
            "evidenceGraph.connectRefusedPairBody",
            defaultValue: "Pick a different second subject, or press esc to cancel.",
            comment: "Toast body when Connect picks a pair the engine refuses and no pair copy names it"
        )

        /// Endpoint noun fallback: "{type} {ref}".
        static func bridgeNounTypeAndRef(type: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.nounTypeAndRef",
                defaultValue: "%1$@ %2$@",
                comment: "Bridge endpoint noun when the working label is blank; type label then ref"
            ), type, ref)
        }

        /// Whole-name fallback: "{kind phrase} · {ref}".
        static func bridgeNameKindAndRef(phrase: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "evidenceGraph.bridge.nameKindAndRef",
                defaultValue: "%1$@ · %2$@",
                comment: "Bridge name when edges cannot be read; kind phrase then bridge ref"
            ), phrase, ref)
        }

        static func subjectCount(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "evidenceGraph.header.subjectCount",
                defaultValue: "%lld subjects",
                comment: "Evidence graph header count; argument is how many placed primaries are on the canvas"
            ), count)
        }
    }

    /// A life line's copy (S16-81): what a Person's birth and death lines and a couple's marriage line
    /// say, drawn and spoken, as whole phrases. A phrase takes data (a date, a place, a name) and never a
    /// translated word, so a translation is a sentence, not a splice. Adding an event type that draws a
    /// line is one `Copy` and one case in `copy(eventTypeKey:origin:)`; `TestSwiftVocabularyMatchesGo`
    /// fails when a spouse event type has none.
    enum LifeLine {
        /// The phrases of a line that names the other spouse ("married 3 May 1812, Altona, with Heinrich Weber").
        struct SpouseCopy: Equatable {
            let dateAndPlace: LocalizedStringResource
            let dateOnly: LocalizedStringResource
            let placeOnly: LocalizedStringResource
            let bare: LocalizedStringResource
            /// What is drawn after the place: ", with Heinrich Weber".
            let drawn: LocalizedStringResource
        }

        struct Copy: Equatable {
            /// Drawn before the date and place ("b.").
            let abbreviation: LocalizedStringResource
            /// The header's line, both halves stated; nil for a line that is never stated.
            let stated: LocalizedStringResource?
            let dateAndPlace: LocalizedStringResource
            let dateOnly: LocalizedStringResource
            let placeOnly: LocalizedStringResource
            /// Spoken with neither half; nil when such a line is left out.
            let bare: LocalizedStringResource?
            let withSpouse: SpouseCopy?
        }

        static let birth = Copy(
            abbreviation: LocalizedStringResource(
                "lifeLine.birth.abbreviation",
                defaultValue: "b.",
                comment: "Abbreviation before a Person's birth date and place on a life line"
            ),
            stated: LocalizedStringResource(
                "lifeLine.birth.stated",
                defaultValue: "Born %1$@, %2$@",
                comment: "Spoken birth line of the Person header; 1 = the date or its unknown copy, 2 = the place or its unknown copy"
            ),
            dateAndPlace: LocalizedStringResource(
                "lifeLine.birth.dateAndPlace",
                defaultValue: "born %1$@, %2$@",
                comment: "Spoken birth line of a person tile, mid-sentence; 1 = the date, 2 = the place"
            ),
            dateOnly: LocalizedStringResource(
                "lifeLine.birth.dateOnly",
                defaultValue: "born %@",
                comment: "Spoken birth line of a person tile with only a date, mid-sentence; the argument is the date"
            ),
            placeOnly: LocalizedStringResource(
                "lifeLine.birth.placeOnly",
                defaultValue: "born in %@",
                comment: "Spoken birth line of a person tile with only a place, mid-sentence; the argument is the place"
            ),
            bare: nil,
            withSpouse: nil
        )

        static let death = Copy(
            abbreviation: LocalizedStringResource(
                "lifeLine.death.abbreviation",
                defaultValue: "d.",
                comment: "Abbreviation before a Person's death date and place on a life line"
            ),
            stated: LocalizedStringResource(
                "lifeLine.death.stated",
                defaultValue: "Died %1$@, %2$@",
                comment: "Spoken death line of the Person header; 1 = the date or its unknown copy, 2 = the place or its unknown copy"
            ),
            dateAndPlace: LocalizedStringResource(
                "lifeLine.death.dateAndPlace",
                defaultValue: "died %1$@, %2$@",
                comment: "Spoken death line of a person tile, mid-sentence; 1 = the date, 2 = the place"
            ),
            dateOnly: LocalizedStringResource(
                "lifeLine.death.dateOnly",
                defaultValue: "died %@",
                comment: "Spoken death line of a person tile with only a date, mid-sentence; the argument is the date"
            ),
            placeOnly: LocalizedStringResource(
                "lifeLine.death.placeOnly",
                defaultValue: "died in %@",
                comment: "Spoken death line of a person tile with only a place, mid-sentence; the argument is the place"
            ),
            bare: nil,
            withSpouse: nil
        )

        static let marriage = Copy(
            abbreviation: LocalizedStringResource(
                "lifeLine.marriage.abbreviation",
                defaultValue: "m.",
                comment: "Abbreviation before a couple's marriage date and place on a life line"
            ),
            stated: nil,
            dateAndPlace: LocalizedStringResource(
                "lifeLine.marriage.dateAndPlace",
                defaultValue: "married %1$@, %2$@",
                comment: "Spoken marriage line of a couple; 1 = the date, 2 = the place. The date may be a one-sided period ('from 1849', 'until 1851')."
            ),
            dateOnly: LocalizedStringResource(
                "lifeLine.marriage.dateOnly",
                defaultValue: "married %@",
                comment: "Spoken marriage line of a couple with only a date; the argument is the date. The date may be a one-sided period ('from 1849', 'until 1851')."
            ),
            placeOnly: LocalizedStringResource(
                "lifeLine.marriage.placeOnly",
                defaultValue: "married in %@",
                comment: "Spoken marriage line of a couple with only a place; the argument is the place"
            ),
            bare: LocalizedStringResource(
                "lifeLine.marriage.bare",
                defaultValue: "married",
                comment: "Spoken marriage line of a couple with neither a date nor a place"
            ),
            withSpouse: SpouseCopy(
                dateAndPlace: LocalizedStringResource(
                    "lifeLine.marriage.withSpouse.dateAndPlace",
                    defaultValue: "married %1$@, %2$@, with %3$@",
                    comment: "Spoken marriage line that names the other spouse; 1 = the date, 2 = the place, 3 = the spouse's name. The date may be a one-sided period ('from 1849', 'until 1851')."
                ),
                dateOnly: LocalizedStringResource(
                    "lifeLine.marriage.withSpouse.dateOnly",
                    defaultValue: "married %1$@, with %2$@",
                    comment: "Spoken marriage line that names the other spouse, with only a date; 1 = the date, 2 = the spouse's name. The date may be a one-sided period ('from 1849', 'until 1851')."
                ),
                placeOnly: LocalizedStringResource(
                    "lifeLine.marriage.withSpouse.placeOnly",
                    defaultValue: "married in %1$@, with %2$@",
                    comment: "Spoken marriage line that names the other spouse, with only a place; 1 = the place, 2 = the spouse's name"
                ),
                bare: LocalizedStringResource(
                    "lifeLine.marriage.withSpouse.bare",
                    defaultValue: "married, with %@",
                    comment: "Spoken marriage line that names the other spouse, with neither a date nor a place; the argument is the spouse's name"
                ),
                drawn: LocalizedStringResource(
                    "lifeLine.marriage.withSpouse.drawn",
                    defaultValue: ", with %@",
                    comment: "Drawn after a marriage line's place, the comma attached, to name the other spouse; the argument is the spouse's name"
                )
            )
        )

        /// The copy of an event type's life line; nil for a type that draws none, or one the product
        /// does not seed (`origin` is the type term's).
        static func copy(eventTypeKey: String, origin: String) -> Copy? {
            guard CatalogOrigin.isProduct(origin) else { return nil }
            switch eventTypeKey {
            case SeededEventTypeTerm.birth: return birth
            case SeededEventTypeTerm.death: return death
            case SeededEventTypeTerm.marriage: return marriage
            default: return nil
            }
        }

        /// A life line as plain text: the abbreviation, then its date and place ("b. 3 May 1790 · Bremen").
        static func text(abbreviation: String, rest: String) -> String {
            let resource = LocalizedStringResource(
                "lifeLine.text",
                defaultValue: "%1$@ %2$@",
                comment: "A life line as plain text: the abbreviation, then its date and place (the compact person card's tooltip line, \"b. 3 May 1790 · Bremen\"). Arguments are the abbreviation and the date and place."
            )
            return L10n.format(resource, abbreviation, rest)
        }
    }

    /// Seeded Property-term names (`propertyTerm.<propertyKey>.<termKey>`): one constant for every
    /// seeded term, beside its siblings. Adding a seeded term is one constant and one case in
    /// `resource(propertyKey:termKey:)`; `TestSwiftVocabularyMatchesGo` fails when one has none.
    enum PropertyTerm {
        /// The term's name; nil for a term the product does not seed.
        static func resource(propertyKey: String, termKey: String) -> LocalizedStringResource? {
            switch (propertyKey, termKey) {
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.birth): return eventTypeBirth
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.death): return eventTypeDeath
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.marriage): return eventTypeMarriage
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.engagement): return eventTypeEngagement
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.baptism): return eventTypeBaptism
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.burial): return eventTypeBurial
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.funeral): return eventTypeFuneral
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.residence): return eventTypeResidence
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.migration): return eventTypeMigration
            case (SeededPropertyKey.eventType, SeededEventTypeTerm.travel): return eventTypeTravel
            case (SeededPropertyKey.role, SeededRoleTerm.subject): return roleSubject
            case (SeededPropertyKey.role, SeededRoleTerm.father): return roleFather
            case (SeededPropertyKey.role, SeededRoleTerm.mother): return roleMother
            case (SeededPropertyKey.role, SeededRoleTerm.child): return roleChild
            case (SeededPropertyKey.role, SeededRoleTerm.witness): return roleWitness
            case (SeededPropertyKey.role, SeededRoleTerm.informant): return roleInformant
            case (SeededPropertyKey.role, SeededRoleTerm.pallbearer): return rolePallbearer
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.spouse): return relationshipSpouse
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.sibling): return relationshipSibling
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.cousin): return relationshipCousin
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.parent): return relationshipParent
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.child): return relationshipChild
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.grandparent): return relationshipGrandparent
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.grandchild): return relationshipGrandchild
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.pibling): return relationshipPibling
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.nibling): return relationshipNibling
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.guardian): return relationshipGuardian
            case (SeededPropertyKey.relationshipType, SeededRelationshipTypeTerm.ward): return relationshipWard
            case (SeededPropertyKey.placeRelationshipType, SeededPlaceRelationshipTypeTerm.partOf): return placeRelationshipPartOf
            case (SeededPropertyKey.placeRelationshipType, SeededPlaceRelationshipTypeTerm.succeededBy): return placeRelationshipSucceededBy
            case (SeededPropertyKey.membershipRole, SeededMembershipRoleTerm.member): return membershipRoleMember
            case (SeededPropertyKey.gender, SeededGenderTerm.man): return genderMan
            case (SeededPropertyKey.gender, SeededGenderTerm.woman): return genderWoman
            case (SeededPropertyKey.gender, SeededGenderTerm.nonBinary): return genderNonBinary
            case (SeededPropertyKey.sexAtBirth, SeededSexAtBirthTerm.female): return sexAtBirthFemale
            case (SeededPropertyKey.sexAtBirth, SeededSexAtBirthTerm.male): return sexAtBirthMale
            case (SeededPropertyKey.sexAtBirth, SeededSexAtBirthTerm.intersex): return sexAtBirthIntersex
            case (SeededPropertyKey.sexAtBirth, SeededSexAtBirthTerm.indeterminate): return sexAtBirthIndeterminate
            case (SeededPropertyKey.sexAtBirth, SeededSexAtBirthTerm.unknown): return sexAtBirthUnknown
            default: return nil
            }
        }

        static let eventTypeBirth = LocalizedStringResource(
            "propertyTerm.event_type.birth",
            defaultValue: "Birth",
            comment: "Product event_type term: birth"
        )
        static let eventTypeDeath = LocalizedStringResource(
            "propertyTerm.event_type.death",
            defaultValue: "Death",
            comment: "Product event_type term: death"
        )
        static let eventTypeMarriage = LocalizedStringResource(
            "propertyTerm.event_type.marriage",
            defaultValue: "Marriage",
            comment: "Product event_type term: marriage"
        )
        static let eventTypeEngagement = LocalizedStringResource(
            "propertyTerm.event_type.engagement",
            defaultValue: "Engagement",
            comment: "Product event_type term: engagement"
        )
        static let eventTypeBaptism = LocalizedStringResource(
            "propertyTerm.event_type.baptism",
            defaultValue: "Baptism",
            comment: "Product event_type term: baptism"
        )
        static let eventTypeBurial = LocalizedStringResource(
            "propertyTerm.event_type.burial",
            defaultValue: "Burial",
            comment: "Product event_type term: burial"
        )
        static let eventTypeFuneral = LocalizedStringResource(
            "propertyTerm.event_type.funeral",
            defaultValue: "Funeral",
            comment: "Product event_type term: funeral"
        )
        static let eventTypeResidence = LocalizedStringResource(
            "propertyTerm.event_type.residence",
            defaultValue: "Residence",
            comment: "Product event_type term: residence"
        )
        static let eventTypeMigration = LocalizedStringResource(
            "propertyTerm.event_type.migration",
            defaultValue: "Migration",
            comment: "Product event_type term: migration"
        )
        static let eventTypeTravel = LocalizedStringResource(
            "propertyTerm.event_type.travel",
            defaultValue: "Travel",
            comment: "Product event_type term: travel"
        )
        static let roleSubject = LocalizedStringResource(
            "propertyTerm.role.subject",
            defaultValue: "Subject",
            comment: "Product role term: subject"
        )
        static let roleFather = LocalizedStringResource(
            "propertyTerm.role.father",
            defaultValue: "Father",
            comment: "Product role term: father"
        )
        static let roleMother = LocalizedStringResource(
            "propertyTerm.role.mother",
            defaultValue: "Mother",
            comment: "Product role term: mother"
        )
        static let roleChild = LocalizedStringResource(
            "propertyTerm.role.child",
            defaultValue: "Child",
            comment: "Product role term: child"
        )
        static let roleWitness = LocalizedStringResource(
            "propertyTerm.role.witness",
            defaultValue: "Witness",
            comment: "Product role term: witness"
        )
        static let roleInformant = LocalizedStringResource(
            "propertyTerm.role.informant",
            defaultValue: "Informant",
            comment: "Product role term: informant"
        )
        static let rolePallbearer = LocalizedStringResource(
            "propertyTerm.role.pallbearer",
            defaultValue: "Pallbearer",
            comment: "Product role term: pallbearer"
        )
        static let relationshipSpouse = LocalizedStringResource(
            "propertyTerm.relationship_type.spouse",
            defaultValue: "Spouse",
            comment: "Product relationship_type term: spouse"
        )
        static let relationshipSibling = LocalizedStringResource(
            "propertyTerm.relationship_type.sibling",
            defaultValue: "Sibling",
            comment: "Product relationship_type term: sibling"
        )
        static let relationshipCousin = LocalizedStringResource(
            "propertyTerm.relationship_type.cousin",
            defaultValue: "Cousin",
            comment: "Product relationship_type term: cousin"
        )
        static let relationshipParent = LocalizedStringResource(
            "propertyTerm.relationship_type.parent",
            defaultValue: "Parent",
            comment: "Product relationship_type term: parent"
        )
        static let relationshipChild = LocalizedStringResource(
            "propertyTerm.relationship_type.child",
            defaultValue: "Child",
            comment: "Product relationship_type term: child"
        )
        static let relationshipGrandparent = LocalizedStringResource(
            "propertyTerm.relationship_type.grandparent",
            defaultValue: "Grandparent",
            comment: "Product relationship_type term: grandparent"
        )
        static let relationshipGrandchild = LocalizedStringResource(
            "propertyTerm.relationship_type.grandchild",
            defaultValue: "Grandchild",
            comment: "Product relationship_type term: grandchild"
        )
        static let relationshipPibling = LocalizedStringResource(
            "propertyTerm.relationship_type.pibling",
            defaultValue: "Aunt / uncle",
            comment: "Product relationship_type term: pibling"
        )
        static let relationshipNibling = LocalizedStringResource(
            "propertyTerm.relationship_type.nibling",
            defaultValue: "Niece / nephew",
            comment: "Product relationship_type term: nibling"
        )
        static let relationshipGuardian = LocalizedStringResource(
            "propertyTerm.relationship_type.guardian",
            defaultValue: "Guardian",
            comment: "Product relationship_type term: guardian"
        )
        static let relationshipWard = LocalizedStringResource(
            "propertyTerm.relationship_type.ward",
            defaultValue: "Ward",
            comment: "Product relationship_type term: ward"
        )
        static let placeRelationshipPartOf = LocalizedStringResource(
            "propertyTerm.place_relationship_type.part_of",
            defaultValue: "Part of",
            comment: "Product place_relationship_type term: part_of"
        )
        static let membershipRoleMember = LocalizedStringResource(
            "propertyTerm.membership_role.member",
            defaultValue: "Member",
            comment: "Product membership_role term: member"
        )
        static let placeRelationshipSucceededBy = LocalizedStringResource(
            "propertyTerm.place_relationship_type.succeeded_by",
            defaultValue: "Succeeded by",
            comment: "Product place_relationship_type term: succeeded_by"
        )
        static let genderMan = LocalizedStringResource(
            "propertyTerm.gender.man",
            defaultValue: "Man",
            comment: "Product gender term: man"
        )
        static let genderWoman = LocalizedStringResource(
            "propertyTerm.gender.woman",
            defaultValue: "Woman",
            comment: "Product gender term: woman"
        )
        static let genderNonBinary = LocalizedStringResource(
            "propertyTerm.gender.non_binary",
            defaultValue: "Non-binary",
            comment: "Product gender term: non_binary"
        )
        static let sexAtBirthFemale = LocalizedStringResource(
            "propertyTerm.sex_at_birth.female",
            defaultValue: "Female",
            comment: "Product sex_at_birth term: female"
        )
        static let sexAtBirthMale = LocalizedStringResource(
            "propertyTerm.sex_at_birth.male",
            defaultValue: "Male",
            comment: "Product sex_at_birth term: male"
        )
        static let sexAtBirthIntersex = LocalizedStringResource(
            "propertyTerm.sex_at_birth.intersex",
            defaultValue: "Intersex",
            comment: "Product sex_at_birth term: intersex"
        )
        static let sexAtBirthIndeterminate = LocalizedStringResource(
            "propertyTerm.sex_at_birth.indeterminate",
            defaultValue: "Indeterminate",
            comment: "Product sex_at_birth term: indeterminate"
        )
        static let sexAtBirthUnknown = LocalizedStringResource(
            "propertyTerm.sex_at_birth.unknown",
            defaultValue: "Unknown",
            comment: "Product sex_at_birth term: unknown"
        )
    }

    /// Shared genealogical DateValue display (list rows, previews). Not Source-page-owned.
    enum Dates {
        static func displayAbout(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.display.about",
                defaultValue: "About %@",
                comment: "DateValue summary prefix for ABT; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func displayBefore(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.display.before",
                defaultValue: "Before %@",
                comment: "DateValue summary prefix for BEF; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func displayAfter(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.display.after",
                defaultValue: "After %@",
                comment: "DateValue summary prefix for AFT; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func displayBetween(start: String, end: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.display.between",
                defaultValue: "Between %1$@ and %2$@",
                comment: "DateValue summary for a range; arguments are formatted start then end"
            )
            return L10n.format(resource, locale: locale, start, end)
        }

        static let rowUndated = LocalizedStringResource(
            "dates.row.undated",
            defaultValue: "Undated",
            comment: "A list cell's date when there is none"
        )

        static func rowAbout(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.about",
                defaultValue: "abt %@",
                comment: "Events list date prefix for ABT; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func rowBefore(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.before",
                defaultValue: "bef %@",
                comment: "Events list date prefix for BEF; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func rowAfter(_ date: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.after",
                defaultValue: "aft %@",
                comment: "Events list date prefix for AFT; argument is the formatted point date"
            )
            return L10n.format(resource, locale: locale, date)
        }

        static func rowBetween(start: String, end: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.between",
                defaultValue: "bet %1$@ and %2$@",
                comment: "Events list date for a range; arguments are the formatted start and end"
            )
            return L10n.format(resource, locale: locale, start, end)
        }

        static func rowSpan(start: String, end: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.span",
                defaultValue: "%1$@–%2$@",
                comment: "A period's two known ends on a row (an Event, a membership). Arguments are the two formatted dates. The separator is an en dash."
            )
            return L10n.format(resource, locale: locale, start, end)
        }

        /// The format of an As of line: the one resource the header's date line and an event's Date
        /// row both word it by, so the row can draw its words muted around the date.
        static let rowAsOfFormat = LocalizedStringResource(
            "dates.row.asOf",
            defaultValue: "as of %@",
            comment: "Event date line when only an as-of date dates the event and its period is open on both sides. Argument is the formatted as-of date. Also each As of line on an event's Date row, where the words around the date are drawn muted."
        )

        static let rowFromFormat = LocalizedStringResource(
            "dates.row.from",
            defaultValue: "from %@",
            comment: "A period's known start on a row when its end is unknown, or a start beside As of dates; argument is the date. On an Event's Date row the words around the date are drawn muted."
        )

        static let rowUntilFormat = LocalizedStringResource(
            "dates.row.until",
            defaultValue: "until %@",
            comment: "A period's known end on a row when its start is unknown, or an end beside As of dates; argument is the date. On an Event's Date row the words around the date are drawn muted."
        )

        static func rowAsOfRange(start: String, end: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.asOfRange",
                defaultValue: "as of %1$@–%2$@",
                comment: "Event date line when as-of dates date the event and its period is open on both sides. Arguments are the earliest and the latest as-of date. The separator is an en dash."
            )
            return L10n.format(resource, locale: locale, start, end)
        }

        static func rowFromAsOf(start: String, asOf: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.fromAsOf",
                defaultValue: "from %1$@, as of %2$@",
                comment: "Event date line when a start date closes the earliest side and an as-of date is the latest. Arguments are the start date and the as-of date."
            )
            return L10n.format(resource, locale: locale, start, asOf)
        }

        static func rowAsOfUntil(asOf: String, end: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.asOfUntil",
                defaultValue: "as of %1$@, until %2$@",
                comment: "Event date line when an as-of date is the earliest and an end date closes the latest side. Arguments are the as-of date and the end date."
            )
            return L10n.format(resource, locale: locale, asOf, end)
        }

        static func rowDayMonthYear(day: Int32, month: String, year: Int32, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.dayMonthYear",
                defaultValue: "%1$@ %2$@ %3$@",
                comment: "Row date with day, abbreviated month, and year (14 May 1817). Day and year are digits, never grouped. Reorder for your locale."
            )
            return L10n.format(resource, locale: locale, String(day), month, String(year))
        }

        static func rowMonthYear(month: String, year: Int32, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.monthYear",
                defaultValue: "%1$@ %2$@",
                comment: "Row date with abbreviated month and year (Mar 1790). The year is digits, never grouped."
            )
            return L10n.format(resource, locale: locale, month, String(year))
        }

        static func rowDayMonth(day: Int32, month: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.dayMonth",
                defaultValue: "%1$@ %2$@",
                comment: "Row date with day and abbreviated month, no year (14 May)."
            )
            return L10n.format(resource, locale: locale, String(day), month)
        }

        static func rowDayYear(day: Int32, year: Int32, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.dayYear",
                defaultValue: "%1$@ %2$@",
                comment: "Row date with a day and a year but no month. The year is digits, never grouped."
            )
            return L10n.format(resource, locale: locale, String(day), String(year))
        }

        static func rowWithPhrase(_ date: String, phrase: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "dates.row.withPhrase",
                defaultValue: "%1$@ · %2$@",
                comment: "Row date followed by its recorded phrase. Arguments are the formatted date and the phrase."
            )
            return L10n.format(resource, locale: locale, date, phrase)
        }

        static let formKindLabel = LocalizedStringResource(
            "dates.form.kindLabel",
            defaultValue: "Kind",
            comment: "Label above DateValue kind segmented control"
        )

        static let formKindPoint = LocalizedStringResource(
            "dates.form.kindPoint",
            defaultValue: "Single",
            comment: "DateValue kind: point"
        )

        static let formKindRange = LocalizedStringResource(
            "dates.form.kindRange",
            defaultValue: "Bounded",
            comment: "DateValue kind: range"
        )

        static let formKindRangeHint = LocalizedStringResource(
            "dates.form.kindRangeHint",
            defaultValue: "A single date somewhere in this window — not how long something lasted",
            comment: "Hint under Between kind"
        )

        static let formQualifierLabel = LocalizedStringResource(
            "dates.form.qualifierLabel",
            defaultValue: "Qualifier",
            comment: "Label above DateValue qualifier chips"
        )

        static let formQualifierAsStated = LocalizedStringResource(
            "dates.form.qualifierAsStated",
            defaultValue: "As stated",
            comment: "DateValue qualifier empty"
        )

        static let formQualifierAbout = LocalizedStringResource(
            "dates.form.qualifierAbout",
            defaultValue: "About",
            comment: "DateValue qualifier ABT"
        )

        static let formQualifierBefore = LocalizedStringResource(
            "dates.form.qualifierBefore",
            defaultValue: "Before",
            comment: "DateValue qualifier BEF"
        )

        static let formQualifierAfter = LocalizedStringResource(
            "dates.form.qualifierAfter",
            defaultValue: "After",
            comment: "DateValue qualifier AFT"
        )

        static let formEarliestHeading = LocalizedStringResource(
            "dates.form.earliestHeading",
            defaultValue: "Earliest — not before",
            comment: "Spoken name of the earliest side's group on a range; not drawn"
        )

        static let formLatestHeading = LocalizedStringResource(
            "dates.form.latestHeading",
            defaultValue: "Latest — not after",
            comment: "Spoken name of the latest side's group on a range; not drawn"
        )

        static let formEarliestShort = LocalizedStringResource(
            "dates.form.earliestShort",
            defaultValue: "Earliest",
            comment: "Label for a range's start side, over its note"
        )

        static let formEarliestNote = LocalizedStringResource(
            "dates.form.earliestNote",
            defaultValue: "not before",
            comment: "Note under the Earliest label on a range's start side"
        )

        static let formLatestShort = LocalizedStringResource(
            "dates.form.latestShort",
            defaultValue: "Latest",
            comment: "Label for a range's end side, over its note"
        )

        static let formLatestNote = LocalizedStringResource(
            "dates.form.latestNote",
            defaultValue: "not after",
            comment: "Note under the Latest label on a range's end side"
        )

        static let formTimeZonePrompt = LocalizedStringResource(
            "dates.form.timeZonePrompt",
            defaultValue: "Europe/London, +01:00…",
            comment: "Placeholder for the DateValue time zone field"
        )

        static let formLeaveEmptyHint = LocalizedStringResource(
            "dates.form.leaveEmptyHint",
            defaultValue: "Leave a part empty when the record does not say",
            comment: "Hint on the Calendar and phrase link's line"
        )

        static let formYear = LocalizedStringResource(
            "dates.form.year",
            defaultValue: "Year",
            comment: "DateValue year field label"
        )

        static let formMonth = LocalizedStringResource(
            "dates.form.month",
            defaultValue: "Month",
            comment: "DateValue month field label"
        )

        static let formMonthNone = LocalizedStringResource(
            "dates.form.month.none",
            defaultValue: "—",
            comment: "DateValue month option for no month"
        )

        static let formDay = LocalizedStringResource(
            "dates.form.day",
            defaultValue: "Day",
            comment: "DateValue day field label"
        )

        static let formHour = LocalizedStringResource(
            "dates.form.hour",
            defaultValue: "Hour",
            comment: "DateValue hour field label"
        )

        static let formMinute = LocalizedStringResource(
            "dates.form.minute",
            defaultValue: "Min",
            comment: "DateValue minute field label"
        )

        static let formSecond = LocalizedStringResource(
            "dates.form.second",
            defaultValue: "Sec",
            comment: "DateValue second field label"
        )

        static let formMillisecond = LocalizedStringResource(
            "dates.form.millisecond",
            defaultValue: "Ms",
            comment: "DateValue millisecond field label"
        )

        static let formTimeZone = LocalizedStringResource(
            "dates.form.timeZone",
            defaultValue: "Time zone",
            comment: "DateValue free-text timezone label"
        )

        static let formShowAdvanced = LocalizedStringResource(
            "dates.form.showAdvanced",
            defaultValue: "Calendar and phrase…",
            comment: "Link to reveal calendar and phrase"
        )

        static let formHideAdvanced = LocalizedStringResource(
            "dates.form.hideAdvanced",
            defaultValue: "Hide calendar and phrase",
            comment: "Link to hide calendar and phrase"
        )

        static let formCalendar = LocalizedStringResource(
            "dates.form.calendar",
            defaultValue: "Calendar",
            comment: "DateValue calendar picker label"
        )

        static let formCalendarGregorian = LocalizedStringResource(
            "dates.form.calendar.gregorian",
            defaultValue: "Gregorian",
            comment: "DateValue calendar picker option: Gregorian"
        )

        static let formCalendarJulian = LocalizedStringResource(
            "dates.form.calendar.julian",
            defaultValue: "Julian",
            comment: "DateValue calendar picker option: Julian"
        )

        static let formCalendarFrenchRepublican = LocalizedStringResource(
            "dates.form.calendar.frenchRepublican",
            defaultValue: "French Republican",
            comment: "DateValue calendar picker option: French Republican"
        )

        static let formCalendarHebrew = LocalizedStringResource(
            "dates.form.calendar.hebrew",
            defaultValue: "Hebrew",
            comment: "DateValue calendar picker option: Hebrew"
        )

        static let formPhrase = LocalizedStringResource(
            "dates.form.phrase",
            defaultValue: "Phrase",
            comment: "DateValue phrase field label"
        )

        static let formPhrasePrompt = LocalizedStringResource(
            "dates.form.phrasePrompt",
            defaultValue: "Michaelmas term",
            comment: "Placeholder for DateValue phrase"
        )

        static let formPhraseHint = LocalizedStringResource(
            "dates.form.phraseHint",
            defaultValue: "A short gloss carried on the date itself — not the source's wording",
            comment: "Hint under DateValue phrase"
        )

        static let formRangeOrderError = LocalizedStringResource(
            "dates.form.rangeOrderError",
            defaultValue: "The latest bound falls before the earliest bound. The date has to sit inside the window.",
            comment: "Inline error when range end precedes start"
        )

        static let formUnsavableRangeBoth = LocalizedStringResource(
            "dates.form.unsavableRangeBoth",
            defaultValue: "A bounded date needs an earliest and a latest bound. Add both, or choose Single.",
            comment: "Line under the date form when a Between date has no date or time on either bound"
        )

        static let formUnsavableRangeStart = LocalizedStringResource(
            "dates.form.unsavableRangeStart",
            defaultValue: "Add the earliest bound.",
            comment: "Line under the date form when a Between date has no date or time on its earliest bound"
        )

        static let formUnsavableRangeEnd = LocalizedStringResource(
            "dates.form.unsavableRangeEnd",
            defaultValue: "Add the latest bound, or choose Single.",
            comment: "Line under the date form when a Between date has no date or time on its latest bound"
        )

        static let formUnsavableZone = LocalizedStringResource(
            "dates.form.unsavableZone",
            defaultValue: "A time zone needs a date or a time. Add one, or clear the time zone.",
            comment: "Line under the date form when a single date has a time zone but no date or time"
        )

        static let formUnsavableZoneAndMillisecond = LocalizedStringResource(
            "dates.form.unsavableZoneAndMillisecond",
            defaultValue: "A time zone and a millisecond need a date or a time. Add one, or clear them.",
            comment: "Line under the date form when a single date has a time zone and a millisecond but no date or time"
        )

        static let formUnsavableMillisecond = LocalizedStringResource(
            "dates.form.unsavableMillisecond",
            defaultValue: "A millisecond needs a date or a time. Add one, or clear the millisecond.",
            comment: "Line under the date form when a single date has a millisecond but no date or time"
        )

        static let formUnsavableOther = LocalizedStringResource(
            "dates.form.unsavableOther",
            defaultValue: "This date can't be saved as typed. Check its fields, or clear them.",
            comment: "Line under the date form when a typed date cannot be saved and no other line applies"
        )

        static let formYearOutOfRange = LocalizedStringResource(
            "dates.form.yearOutOfRange",
            defaultValue: "Enter a year between 1 and 9999.",
            comment: "Inline error when DateValue year is out of range"
        )

        static let formMonthOutOfRange = LocalizedStringResource(
            "dates.form.monthOutOfRange",
            defaultValue: "Month must be between 1 and 12.",
            comment: "Inline error when DateValue month is out of range"
        )

        static let formDayOutOfRange = LocalizedStringResource(
            "dates.form.dayOutOfRange",
            defaultValue: "Day must be between 1 and 31.",
            comment: "Inline error when DateValue day is out of range"
        )

        static let formHourOutOfRange = LocalizedStringResource(
            "dates.form.hourOutOfRange",
            defaultValue: "Hour must be between 0 and 23.",
            comment: "Inline error when DateValue hour is out of range"
        )

        static let formMinuteOutOfRange = LocalizedStringResource(
            "dates.form.minuteOutOfRange",
            defaultValue: "Minute must be between 0 and 59.",
            comment: "Inline error when DateValue minute is out of range"
        )

        static let formSecondOutOfRange = LocalizedStringResource(
            "dates.form.secondOutOfRange",
            defaultValue: "Second must be between 0 and 59.",
            comment: "Inline error when DateValue second is out of range"
        )

        static let formMillisecondOutOfRange = LocalizedStringResource(
            "dates.form.millisecondOutOfRange",
            defaultValue: "Millisecond must be between 0 and 999.",
            comment: "Inline error when DateValue millisecond is out of range"
        )
    }

    /// A picture's copy (a Likeness, an Event or Place picture), shared by the hosts that draw one.
    enum Depiction {
        static let hint = LocalizedStringResource(
            "depiction.hint",
            defaultValue: "Choose the rectangle tool, then drag around the picture.",
            comment: "Hint in the picture sheet before a rectangle is drawn"
        )
        static let needsPage = LocalizedStringResource(
            "depiction.needsPage",
            defaultValue: "This citation has no page in the file. Set its page in the composer to add a picture.",
            comment: "Refusal when a picture is added to a PDF citation that has no page"
        )
        static let regionHidden = LocalizedStringResource(
            "depiction.regionHidden",
            defaultValue: "This region no longer matches the citation's page. Draw it again.",
            comment: "Picture sheet notice when the saved region is hidden because it no longer fits the citation's page"
        )
        static func pageLabel(_ page: Int, of total: Int) -> String {
            L10n.format(LocalizedStringResource(
                "depiction.pageLabel",
                defaultValue: "Page %1$lld of %2$lld",
                comment: "Picture sheet page label; arguments are the page shown then the page count"
            ), page, total)
        }
    }

    /// Shared genealogical NameValue editor (S7-02b / S7-D5). Not composer-owned.
    enum NameValue {
        static let formLabel = LocalizedStringResource(
            "nameValue.form.label",
            defaultValue: "Full form",
            comment: "Required NameValue form field label"
        )
        static let formRequired = LocalizedStringResource(
            "nameValue.form.required",
            defaultValue: "required",
            comment: "Required badge next to the NameValue form label"
        )
        static let formHint = LocalizedStringResource(
            "nameValue.form.hint",
            defaultValue: "The name as you read it, in normalized spelling — the source's own wording stays on the citation",
            comment: "Hint under the NameValue form field"
        )
        static let formPlaceholder = LocalizedStringResource(
            "nameValue.form.placeholder",
            defaultValue: "John William Alderwick",
            comment: "Placeholder in the NameValue full-form field"
        )
        static let formErrorMissing = LocalizedStringResource(
            "nameValue.form.error.missing",
            defaultValue: "Enter the name as one full form. Parts are optional; the form is not.",
            comment: "Validation error when NameValue form is empty"
        )
        static let partsHeading = LocalizedStringResource(
            "nameValue.parts.heading",
            defaultValue: "Parts · optional",
            comment: "Heading above the optional NameValue parts list"
        )
        static let partsEmpty = LocalizedStringResource(
            "nameValue.parts.empty",
            defaultValue: "No parts — the form stands alone.",
            comment: "Empty-state title when NameValue has no parts"
        )
        static let partsEmptyHint = LocalizedStringResource(
            "nameValue.parts.empty.hint",
            defaultValue: "Leaving the full form fills parts from it while this list is empty. Add parts only when the segments matter to your research",
            comment: "Empty-state hint when NameValue has no parts"
        )
        static let partsAdd = LocalizedStringResource(
            "nameValue.parts.add",
            defaultValue: "Add part",
            comment: "Button that appends a NameValue part row"
        )

        static func partsCount(_ count: Int) -> String {
            if count == 0 {
                return L10n.string(LocalizedStringResource(
                    "nameValue.parts.count.none",
                    defaultValue: "none",
                    comment: "Parts heading count when the NameValue has no parts"
                ))
            }
            return L10n.format(LocalizedStringResource(
                "nameValue.parts.count",
                defaultValue: "%lld parts",
                comment: "Parts heading count; argument is the part count"
            ), count)
        }
        static let partsHint = LocalizedStringResource(
            "nameValue.parts.hint",
            defaultValue: "Order is the order you enter. Leave a part untyped when no type fits",
            comment: "Hint under the NameValue parts list"
        )
        static let partValueLabel = LocalizedStringResource(
            "nameValue.part.value.label",
            defaultValue: "Value",
            comment: "Label for a NameValue part value field"
        )
        static let partTypeLabel = LocalizedStringResource(
            "nameValue.part.type.label",
            defaultValue: "Type",
            comment: "Label for a NameValue part type picker"
        )
        static let partTypeNone = LocalizedStringResource(
            "nameValue.part.type.none",
            defaultValue: "No type",
            comment: "Picker option for an untyped NameValue part"
        )
        static let partTypePrefix = LocalizedStringResource(
            "nameValue.part.type.prefix",
            defaultValue: "Prefix",
            comment: "NameValue part type: prefix"
        )
        static let partTypeGiven = LocalizedStringResource(
            "nameValue.part.type.given",
            defaultValue: "Given name",
            comment: "NameValue part type: given"
        )
        static let partTypeNick = LocalizedStringResource(
            "nameValue.part.type.nick",
            defaultValue: "Nickname",
            comment: "NameValue part type: nick"
        )
        static let partTypeSurnamePrefix = LocalizedStringResource(
            "nameValue.part.type.surname_prefix",
            defaultValue: "Surname prefix",
            comment: "NameValue part type: surname_prefix"
        )
        static let partTypeSurname = LocalizedStringResource(
            "nameValue.part.type.surname",
            defaultValue: "Surname",
            comment: "NameValue part type: surname"
        )
        static let partTypeFormerSurname = LocalizedStringResource(
            "nameValue.part.type.former_surname",
            defaultValue: "Former surname",
            comment: "NameValue part type: former_surname"
        )
        static let displayNick = LocalizedStringResource(
            "nameValue.display.nick",
            defaultValue: "“%@”",
            comment: "A nickname inside a displayed name; the argument is the nickname. Keep exactly one %@"
        )
        static func a11yNick(_ nickname: String) -> String {
            L10n.format(LocalizedStringResource(
                "nameValue.a11y.nick",
                defaultValue: "%@, nickname",
                comment: "VoiceOver: a nickname inside a spoken name; the argument is the nickname. Keep exactly one %@"
            ), nickname)
        }
        static func a11yFormerSurname(_ surname: String) -> String {
            L10n.format(LocalizedStringResource(
                "nameValue.a11y.former_surname",
                defaultValue: "former surname %@",
                comment: "VoiceOver: a former surname inside a spoken name; the argument is the surname. Keep exactly one %@"
            ), surname)
        }
        static let displayFormerSurname = LocalizedStringResource(
            "nameValue.display.former_surname",
            defaultValue: "(%@)",
            comment: "A former surname inside a displayed name; the argument is the surname. Keep exactly one %@"
        )
        static let partTypeSuffix = LocalizedStringResource(
            "nameValue.part.type.suffix",
            defaultValue: "Suffix",
            comment: "NameValue part type: suffix"
        )
        static let partTypeUndetermined = LocalizedStringResource(
            "nameValue.part.type.undetermined",
            defaultValue: "Undetermined",
            comment: "NameValue part type: undetermined"
        )
        static let split = LocalizedStringResource(
            "nameValue.split",
            defaultValue: "Split into parts",
            comment: "Button that fills NameValue parts from the full form"
        )
        static let splitConfirmTitle = LocalizedStringResource(
            "nameValue.split.confirm.title",
            defaultValue: "Replace the edited parts?",
            comment: "Confirm title before Split replaces hand-edited name parts"
        )
        static let splitConfirmMessage = LocalizedStringResource(
            "nameValue.split.confirm.message",
            defaultValue: "Split rebuilds the parts from the full form, and the changes you made to them are not kept. Nothing is written to the catalog until you save.",
            comment: "Confirm message before Split replaces hand-edited name parts"
        )
        static let splitConfirmPending = LocalizedStringResource(
            "nameValue.split.confirm.pending",
            defaultValue: "Parts after the split",
            comment: "Heading on the parts Split would write"
        )
        static let splitConfirmReplace = LocalizedStringResource(
            "nameValue.split.confirm.replace",
            defaultValue: "Replace parts",
            comment: "Confirm button that replaces hand-edited name parts"
        )
        static let splitConfirmKeep = LocalizedStringResource(
            "nameValue.split.confirm.keep",
            defaultValue: "Keep my parts",
            comment: "Cancel button that keeps hand-edited name parts"
        )
        static let storedAs = LocalizedStringResource(
            "nameValue.storedAs",
            defaultValue: "Stored as",
            comment: "Heading for the NameValue draft readout"
        )
        static let partMoveUpLabel = LocalizedStringResource(
            "nameValue.part.moveUp",
            defaultValue: "Move up",
            comment: "Tooltip for moving a NameValue part up"
        )
        static let partMoveDownLabel = LocalizedStringResource(
            "nameValue.part.moveDown",
            defaultValue: "Move down",
            comment: "Tooltip for moving a NameValue part down"
        )
        static let partRemoveLabel = LocalizedStringResource(
            "nameValue.part.remove",
            defaultValue: "Remove part",
            comment: "Tooltip for removing a NameValue part"
        )

        static func partEmptyValue(position: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "nameValue.part.error.emptyValue",
                defaultValue: "Part %lld cannot be empty — remove it instead.",
                comment: "Validation when a NameValue part value is blank; argument is 1-based index"
            ), position)
        }

        static func partAccessibility(position: Int, of count: Int, typeLabel: String) -> String {
            return L10n.format(LocalizedStringResource(
                "a11y.nameValue.part",
                defaultValue: "Part %1$lld of %2$lld, %3$@",
                comment: "VoiceOver name for a NameValue part row; arguments are index, count, type label"
            ), position, count, typeLabel)
        }

        static func partMoveUp(position: Int) -> String {
            L10n.format(LocalizedStringResource(
                "a11y.nameValue.part.moveUp",
                defaultValue: "Move part %lld up",
                comment: "VoiceOver for move-up; argument is 1-based part index"
            ), position)
        }

        static func partMoveDown(position: Int) -> String {
            L10n.format(LocalizedStringResource(
                "a11y.nameValue.part.moveDown",
                defaultValue: "Move part %lld down",
                comment: "VoiceOver for move-down; argument is 1-based part index"
            ), position)
        }

        static func partRemove(position: Int) -> String {
            L10n.format(LocalizedStringResource(
                "a11y.nameValue.part.remove",
                defaultValue: "Remove part %lld",
                comment: "VoiceOver for remove; argument is 1-based part index"
            ), position)
        }

        static func partMoved(position: Int, of count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "a11y.nameValue.part.moved",
                defaultValue: "Part moved to position %1$lld of %2$lld",
                comment: "Announcement after Option-arrow reorder; arguments are new index and count"
            ), position, count)
        }
    }

    /// Artifact document viewer (S7-06) — image/PDF now; audio/video kinds reserved.
    enum ArtifactViewer {
        static let previousPage = LocalizedStringResource(
            "artifactViewer.previousPage",
            defaultValue: "Previous page",
            comment: "Artifact viewer: go to previous PDF page"
        )

        static let nextPage = LocalizedStringResource(
            "artifactViewer.nextPage",
            defaultValue: "Next page",
            comment: "Artifact viewer: go to next PDF page"
        )

        static let pageField = LocalizedStringResource(
            "artifactViewer.pageField",
            defaultValue: "Page number",
            comment: "Accessibility label for the editable PDF page field"
        )

        static func pageOf(total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.pageOf",
                defaultValue: "of %lld",
                comment: "Artifact viewer page count suffix; argument is total pages"
            ), total)
        }

        static let zoomOut = LocalizedStringResource(
            "artifactViewer.zoomOut",
            defaultValue: "Zoom out",
            comment: "Artifact viewer: decrease magnification"
        )

        static let zoomIn = LocalizedStringResource(
            "artifactViewer.zoomIn",
            defaultValue: "Zoom in",
            comment: "Artifact viewer: increase magnification"
        )

        static func zoomPercent(percent: Int) -> String {
            L10n.format(LocalizedStringResource(
                "artifactViewer.zoomPercent",
                defaultValue: "Zoom %lld percent",
                comment: "VoiceOver label for the live zoom percentage"
            ), percent)
        }

        static let canvasAccessibility = LocalizedStringResource(
            "artifactViewer.canvasAccessibility",
            defaultValue: "Artifact document",
            comment: "VoiceOver name for the pan/zoom document canvas"
        )

        static let emptyIdleTitle = LocalizedStringResource(
            "artifactViewer.emptyIdleTitle",
            defaultValue: "No Artifact selected",
            comment: "Empty canvas title before a document is loaded"
        )

        static let emptyIdleMessage = LocalizedStringResource(
            "artifactViewer.emptyIdleMessage",
            defaultValue: "Choose an Artifact to view it here.",
            comment: "Empty canvas body before a document is loaded"
        )

        static let unsupportedTitle = LocalizedStringResource(
            "artifactViewer.unsupportedTitle",
            defaultValue: "Can't preview this file",
            comment: "Title when mediaType is not a supported viewer kind"
        )

        static let unsupportedMessage = LocalizedStringResource(
            "artifactViewer.unsupportedMessage",
            defaultValue: "This Artifact type isn't supported in the viewer yet.",
            comment: "Body when mediaType is unsupported"
        )

        static let mediaComingSoonTitle = LocalizedStringResource(
            "artifactViewer.mediaComingSoonTitle",
            defaultValue: "Audio and video coming later",
            comment: "Title when kind is audio/video (players not shipped)"
        )

        static let mediaComingSoonMessage = LocalizedStringResource(
            "artifactViewer.mediaComingSoonMessage",
            defaultValue: "You can still cite this Artifact; in-app playback isn't available yet.",
            comment: "Body when kind is audio/video"
        )

        static let missingFileTitle = LocalizedStringResource(
            "artifactViewer.missingFileTitle",
            defaultValue: "File missing",
            comment: "Title when ProjectFiles cannot resolve or find the object"
        )

        static let missingFileMessage = LocalizedStringResource(
            "artifactViewer.missingFileMessage",
            defaultValue: "The stored file could not be found in this project.",
            comment: "Body when the object file is missing"
        )

        static let loadFailedTitle = LocalizedStringResource(
            "artifactViewer.loadFailedTitle",
            defaultValue: "Couldn't open file",
            comment: "Title when image/PDF decode fails"
        )

        static let loadFailedMessage = LocalizedStringResource(
            "artifactViewer.loadFailedMessage",
            defaultValue: "The file exists but couldn't be read as an image or PDF.",
            comment: "Body when decode fails"
        )

        static let imageTooLargeTitle = LocalizedStringResource(
            "artifactViewer.imageTooLargeTitle",
            defaultValue: "Image too large to show",
            comment: "Title when an image declares a size over the viewer's budget"
        )

        static let imageTooLargeMessage = LocalizedStringResource(
            "artifactViewer.imageTooLargeMessage",
            defaultValue: "This image is larger than Provenencia can display. A smaller copy of the file will open.",
            comment: "Body when an image declares a size over the viewer's budget"
        )

        static let setPage = LocalizedStringResource(
            "artifactViewer.setPage",
            defaultValue: "Set page",
            comment: "Commits the current viewer page into the citation locator"
        )

        static func pageSet(page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "artifactViewer.pageSet",
                defaultValue: "Page %lld set",
                comment: "Set page button after the locator page matches the viewer; argument is page number"
            ), page)
        }

        static let regionRectangle = LocalizedStringResource(
            "artifactViewer.regionRectangle",
            defaultValue: "Rectangle",
            comment: "Region tool: axis-aligned rectangle"
        )

        static let regionLOpenTopRight = LocalizedStringResource(
            "artifactViewer.regionLOpenTopRight",
            defaultValue: "L open top-right",
            comment: "Region tool: L-shape with the missing quarter at top-right"
        )

        static let regionLOpenTopLeft = LocalizedStringResource(
            "artifactViewer.regionLOpenTopLeft",
            defaultValue: "L open top-left",
            comment: "Region tool: L-shape with the missing quarter at top-left"
        )

        static let regionLOpenBottomRight = LocalizedStringResource(
            "artifactViewer.regionLOpenBottomRight",
            defaultValue: "L open bottom-right",
            comment: "Region tool: L-shape with the missing quarter at bottom-right"
        )

        static let regionLOpenBottomLeft = LocalizedStringResource(
            "artifactViewer.regionLOpenBottomLeft",
            defaultValue: "L open bottom-left",
            comment: "Region tool: L-shape with the missing quarter at bottom-left"
        )

        static let regionCircle = LocalizedStringResource(
            "artifactViewer.regionCircle",
            defaultValue: "Circle",
            comment: "Region tool: circle stored as a 32-point ring"
        )

        static let regionFreeform = LocalizedStringResource(
            "artifactViewer.regionFreeform",
            defaultValue: "Freeform",
            comment: "Region tool: click-to-place polygon vertices"
        )

        static func freeformCapReached(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "artifactViewer.freeformCapReached",
                defaultValue: "This freehand region holds its most points, %lld. Click the first point to close it.",
                comment: "VoiceOver announcement when a freehand region has its most points; argument is that number"
            ), count)
        }

        static let regionEditRefused = LocalizedStringResource(
            "artifactViewer.regionEditRefused",
            defaultValue: "The region can't be changed that way, so it was put back.",
            comment: "VoiceOver announcement when an edit to a saved region is refused and the region is put back"
        )

        static let findToggle = LocalizedStringResource(
            "artifactViewer.findToggle",
            defaultValue: "Find in PDF",
            comment: "Opens PDF Find on the citation composer tool strip; also the find field prompt"
        )

        static let findUnavailable = LocalizedStringResource(
            "artifactViewer.findUnavailable",
            defaultValue: "Find unavailable, no text layer",
            comment: "VoiceOver label for PDF Find when the document has no extractable text"
        )

        static let findField = LocalizedStringResource(
            "artifactViewer.findField",
            defaultValue: "Find in PDF",
            comment: "Accessibility label for the PDF Find keyword field"
        )

        static let findPrevious = LocalizedStringResource(
            "artifactViewer.findPrevious",
            defaultValue: "Previous match",
            comment: "PDF Find: go to the previous matching string"
        )

        static let findNext = LocalizedStringResource(
            "artifactViewer.findNext",
            defaultValue: "Next match",
            comment: "PDF Find: go to the next matching string"
        )

        static let findDone = LocalizedStringResource(
            "artifactViewer.findDone",
            defaultValue: "Done",
            comment: "Closes the PDF Find row"
        )

        static func findMatchOf(current: Int, total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findMatchOf",
                defaultValue: "%1$lld of %2$lld",
                comment: "Find field suffix; arguments are current match index then total matches"
            ), current, total)
        }

        static let findNoteNoTextLayer = LocalizedStringResource(
            "artifactViewer.findNoteNoTextLayer",
            defaultValue: "This PDF has no text layer — it’s a scanned image, so there is nothing to find",
            comment: "PDF Find note when every page has empty extractable text"
        )

        static func findNoteNoMatches(pageCount: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findNoteNoMatches",
                defaultValue: "No matches in %lld pages",
                comment: "PDF Find note when the query hits nothing; argument is page count"
            ), pageCount)
        }

        static func findNoteJumped(page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findNoteJumped",
                defaultValue: "Jumped to page %lld.",
                comment: "PDF Find note after the active hit changes the viewer page"
            ), page)
        }

        static func findNoteNextPage(page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findNoteNextPage",
                defaultValue: "Next match is on page %lld.",
                comment: "PDF Find note when the following hit is on another page"
            ), page)
        }

        static func findNoteWrappedFirst(page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findNoteWrappedFirst",
                defaultValue: "Wrapped to the first match, page %lld",
                comment: "PDF Find note after next wraps from the last hit to the first"
            ), page)
        }

        static func findNoteWrappedLast(page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactViewer.findNoteWrappedLast",
                defaultValue: "Wrapped to the last match, page %lld",
                comment: "PDF Find note after previous wraps from the first hit to the last"
            ), page)
        }
    }

    /// Citation composer place (S7-08 thin submit path; board-aligned shell).
    enum CitationComposer {
        static func breadcrumbCitationFor(scope: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.breadcrumb.citationFor",
                defaultValue: "Citation for %@",
                comment: "Composer breadcrumb leaf; argument is subject label or bridge edge sentence"
            ), scope)
        }

        static let breadcrumbCitations = LocalizedStringResource(
            "citationComposer.breadcrumb.citations",
            defaultValue: "Citations",
            comment: "Composer breadcrumb leaf when its location names no Subject; the Citations control's places"
        )

        static let accessibilityTitle = LocalizedStringResource(
            "citationComposer.accessibilityTitle",
            defaultValue: "Citation composer",
            comment: "VoiceOver name for the citation composer workspace place"
        )

        static func savedToast(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.savedToast",
                defaultValue: "Saved %@",
                comment: "Toast title after a Save of a Citation returns to the Evidence graph; argument is the Citation ref (CIT-…)"
            ), ref)
        }

        static let save = LocalizedStringResource(
            "citationComposer.save",
            defaultValue: "Save citation",
            comment: "Citation fields button that writes only the Citation row"
        )

        static let deleteCitation = LocalizedStringResource(
            "citationComposer.deleteCitation",
            defaultValue: "Delete citation",
            comment: "Citation fields button that presents DeleteImpact for the saved Citation"
        )

        static func deleteCitationAccessibility(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.deleteCitationAccessibility",
                defaultValue: "Delete citation %@",
                comment: "VoiceOver for Delete citation; argument is CIT-…"
            ), ref)
        }

        static let done = LocalizedStringResource(
            "citationComposer.done",
            defaultValue: "Done",
            comment: "Footer button that returns to the Evidence graph through the leave guard"
        )

        static let depictionDraw = LocalizedStringResource(
            "citationComposer.depictionDraw",
            defaultValue: "Draw on the file",
            comment: "Button that starts drawing a depiction's region on the open file"
        )

        static let depictionRedraw = LocalizedStringResource(
            "citationComposer.depictionRedraw",
            defaultValue: "Draw again",
            comment: "Button that redraws a depiction's region on the open file"
        )

        static let depictionUseWholePhoto = LocalizedStringResource(
            "citationComposer.depictionUseWholePhoto",
            defaultValue: "Use the whole photo",
            comment: "Button that sets a depiction's region to the whole photo"
        )

        static let depictionUseWholePage = LocalizedStringResource(
            "citationComposer.depictionUseWholePage",
            defaultValue: "Use the whole page",
            comment: "Button that sets a depiction's region to the whole PDF page"
        )

        static let depictionUseCitationRegion = LocalizedStringResource(
            "citationComposer.depictionUseCitationRegion",
            defaultValue: "Use the citation's region",
            comment: "Button that sets a depiction's region to the citation's own region"
        )

        static let depictionDrawingHint = LocalizedStringResource(
            "citationComposer.depictionDrawingHint",
            defaultValue: "Draw the region with the tools above. Escape goes back to the observation.",
            comment: "Hint above the viewer while a depiction's region is drawn"
        )

        static let depictionCancel = LocalizedStringResource(
            "citationComposer.depictionCancel",
            defaultValue: "Cancel",
            comment: "Button above the viewer that stops drawing a depiction's region"
        )

        static let depictionPreviewLabel = LocalizedStringResource(
            "citationComposer.depictionPreviewLabel",
            defaultValue: "Image to save",
            comment: "VoiceOver label of the depiction preview in the observation dialog"
        )

        static let depictionNeedsPage = LocalizedStringResource(
            "citationComposer.depictionNeedsPage",
            defaultValue: "This citation has no page in the file yet. Save the viewer's page to it to draw a region.",
            comment: "Warning when an existing PDF citation has no page, so a depiction cannot be drawn"
        )

        static let observationSaveFailed = LocalizedStringResource(
            "citationComposer.observationSaveFailed",
            defaultValue: "The observation could not be saved. Try again.",
            comment: "Fallback error when an observation save fails with no specific message"
        )

        static let depictionRegionHidden = LocalizedStringResource(
            "citationComposer.depictionRegionHidden",
            defaultValue: "This region no longer matches the citation's page. Draw it again or use a region button below.",
            comment: "Warning when a saved depiction's region no longer matches its citation's page"
        )

        static let depictionRenderFailed = LocalizedStringResource(
            "citationComposer.depictionRenderFailed",
            defaultValue: "The region could not be cut from the file. Draw it again.",
            comment: "Error when the app cannot cut the drawn region from the open file"
        )

        static let depictionCaptionCutFailed = LocalizedStringResource(
            "citationComposer.depictionCaptionCutFailed",
            defaultValue: "The region could not be cut from the file. Check that the file is still in the project, then draw it again.",
            comment: "Caption under the depiction preview when the drawn region could not be cut from the open file"
        )

        static let depictionCaptionEmpty = LocalizedStringResource(
            "citationComposer.depictionCaptionEmpty",
            defaultValue: "Nothing drawn yet. Draw on the file, or use a region button below",
            comment: "Caption beside the depiction preview when no region is drawn"
        )

        static let depictionCaptionBox = LocalizedStringResource(
            "citationComposer.depictionCaptionBox",
            defaultValue: "The rectangle around the region, up to 2,048 px on its long edge",
            comment: "Caption beside the depiction preview when a region is drawn"
        )

        static let depictionCaptionRedrawn = LocalizedStringResource(
            "citationComposer.depictionCaptionRedrawn",
            defaultValue: "Redrawn. Saving replaces the saved image",
            comment: "Caption beside the depiction preview after a saved depiction is redrawn"
        )

        static let depictionCaptionNeedsPage = LocalizedStringResource(
            "citationComposer.depictionCaptionNeedsPage",
            defaultValue: "Draw and the region buttons wait until the citation has a page in the file",
            comment: "Caption beside the depiction preview when the citation has no page"
        )

        static let depictionCaptionHidden = LocalizedStringResource(
            "citationComposer.depictionCaptionHidden",
            defaultValue: "Save waits for the region to be drawn again",
            comment: "Caption beside the depiction preview when the saved region is hidden"
        )

        static let depictionCaptionCannotCut = LocalizedStringResource(
            "citationComposer.depictionCaptionCannotCut",
            defaultValue: "Draw is unavailable: the file is not showing in the viewer",
            comment: "Caption beside the depiction preview when the viewer holds nothing the region can be cut from"
        )

        static let depictionPreviewSavedLabel = LocalizedStringResource(
            "citationComposer.depictionPreviewSavedLabel",
            defaultValue: "Saved image",
            comment: "VoiceOver label of the depiction preview when it shows the image already saved"
        )

        static func depictionSavePage(_ page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.depictionSavePage",
                defaultValue: "Save page %lld to this citation",
                comment: "Button in the no-page warning that saves the viewer's page to the citation; argument is the viewer's page"
            ), page)
        }

        static func depictionWrongPage(_ page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.depictionWrongPage",
                defaultValue: "Draw on page %lld, this citation's page.",
                comment: "Hint while drawing on the wrong PDF page; argument is the citation's page"
            ), page)
        }

        static func depictionThumbLabel(_ property: String, _ person: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.depictionThumbLabel",
                defaultValue: "%1$@ of %2$@",
                comment: "VoiceOver label of a saved depiction's thumbnail; arguments are the property label and the person"
            ), property, person)
        }

        static func depictionLineLabel(_ property: String, _ person: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.depictionLineLabel",
                defaultValue: "%1$@, %2$@",
                comment: "VoiceOver label of a saved depiction line; arguments are the property label and the person"
            ), property, person)
        }

        static func editDepictionSubtitle(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.editDepictionSubtitle",
                defaultValue: "%1$@ · saves on its own. A redraw replaces the image",
                comment: "Depiction edit sheet subtitle; argument is the observation ref"
            ), ref)
        }

        static func depictionDuplicatedFrom(_ person: String, _ property: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.depictionDuplicatedFrom",
                defaultValue: "Duplicated from %1$@’s %2$@. Saving cuts its own image; the original is unchanged",
                comment: "Note on a duplicated depiction draft; arguments are the person and the property label"
            ), person, property)
        }

        static func leaveDepictionDraft(property: String, person: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.leaveDepictionDraft",
                defaultValue: "The %1$@ of %2$@ you drew is not saved. Everything already saved on %3$@ stays.",
                comment: "Leave confirm for an unsaved depiction; arguments are the property label, the person, and the citation ref"
            ), property, person, ref)
        }

        static let rowStateError = LocalizedStringResource(
            "citationComposer.rowStateError",
            defaultValue: "Not saved",
            comment: "Badge when a row-level Save failed; also the title of a save-error Callout"
        )

        static let connectionTermNotChosen = LocalizedStringResource(
            "citationComposer.connectionTermNotChosen",
            defaultValue: "not chosen",
            comment: "VoiceOver fallback when a connection role or type is empty"
        )

        static let subjectRequiredError = LocalizedStringResource(
            "citationComposer.subjectRequiredError",
            defaultValue: "Choose a subject.",
            comment: "Row error when Save is pressed with no subject"
        )

        static let newSubjectTitle = LocalizedStringResource(
            "citationComposer.newSubjectTitle",
            defaultValue: "New subject",
            comment: "Dialog title when creating a subject from a row picker"
        )

        static let newSubjectConfirm = LocalizedStringResource(
            "citationComposer.newSubjectConfirm",
            defaultValue: "Create",
            comment: "Confirm creating a subject from the composer"
        )

        static let newSubjectLabel = LocalizedStringResource(
            "citationComposer.newSubjectLabel",
            defaultValue: "Label",
            comment: "Label field on the composer new-subject dialog"
        )

        static let leaveTitle = LocalizedStringResource(
            "citationComposer.leaveTitle",
            defaultValue: "Leave with unsaved work?",
            comment: "Leave-guard confirm title"
        )

        static let leaveDiscard = LocalizedStringResource(
            "citationComposer.leaveDiscard",
            defaultValue: "Discard and leave",
            comment: "Leave-guard confirm that discards unsaved composer work"
        )

        static let leaveKeepEditing = LocalizedStringResource(
            "citationComposer.leaveKeepEditing",
            defaultValue: "Keep editing",
            comment: "Leave-guard cancel that stays on the composer"
        )

        static func newSubject(typeKey: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.newSubjectOption",
                defaultValue: "New %@…",
                comment: "Subject picker option; argument is person, event, place or organization"
            ), typeKey)
        }

        static func unsavedSummary(
            citationDirty: Bool,
            observationCount: Int,
            connectionTouched: Bool
        ) -> String {
            var parts: [String] = []
            if citationDirty {
                parts.append(L10n.string(LocalizedStringResource(
                    "citationComposer.unsavedCitationPart",
                    defaultValue: "the citation",
                    comment: "Unsaved-summary clause for dirty citation fields"
                )))
            }
            if observationCount > 0 {
                parts.append(L10n.format(LocalizedStringResource(
                    "citationComposer.unsavedObservations",
                    defaultValue: "%lld observations",
                    comment: "Unsaved-summary clause for dirty observation rows; argument is how many"
                ), observationCount))
            }
            if connectionTouched {
                parts.append(L10n.string(LocalizedStringResource(
                    "citationComposer.unsavedConnectionPart",
                    defaultValue: "a new connection",
                    comment: "Unsaved-summary clause for a touched pending connection"
                )))
            }
            let joined = parts.joined(separator: ", ")
            return L10n.format(LocalizedStringResource(
                "citationComposer.unsavedSummary",
                defaultValue: "Unsaved: %@",
                comment: "Footer and leave-guard body; argument is the joined unsaved parts"
            ), joined)
        }

        static let cancel = LocalizedStringResource(
            "citationComposer.cancel",
            defaultValue: "Cancel",
            comment: "Cancel button that returns to the Evidence graph without writing"
        )

        static let transcriptionLabel = LocalizedStringResource(
            "citationComposer.transcriptionLabel",
            defaultValue: "Transcription",
            comment: "Label for the Citation transcription field"
        )
        static let untitledCitation = LocalizedStringResource(
            "citationComposer.untitledCitation",
            defaultValue: "Untitled citation",
            comment: "DeleteImpact title when the citation has no transcription"
        )

        static let uncertainLabel = LocalizedStringResource(
            "citationComposer.uncertainLabel",
            defaultValue: "Transcription is uncertain or difficult to read",
            comment: "Checkbox when the researcher is unsure of the transcription"
        )

        static let autoTranscribe = LocalizedStringResource(
            "citationComposer.autoTranscribe",
            defaultValue: "Auto transcribe",
            comment: "Button that fills transcription from Vision OCR of the image"
        )

        static let autoTranscribeHintWholeImage = LocalizedStringResource(
            "citationComposer.autoTranscribeHintWholeImage",
            defaultValue: "Reads the whole image. Draw a region to transcribe a crop.",
            comment: "Hint under transcription when OCR will read the full image"
        )

        static let autoTranscribeHintRegion = LocalizedStringResource(
            "citationComposer.autoTranscribeHintRegion",
            defaultValue: "Reads the drawn region.",
            comment: "Hint under transcription when a locator region will be cropped"
        )

        static let pasteTranscription = LocalizedStringResource(
            "citationComposer.pasteTranscription",
            defaultValue: "Paste from selection",
            comment: "Button that copies the PDF I-beam selection into transcription"
        )

        static let pasteHintSelect = LocalizedStringResource(
            "citationComposer.pasteHintSelect",
            defaultValue: "Select text on the page, then paste it here",
            comment: "Hint when the PDF has a text layer but no I-beam selection"
        )

        static let pasteHintNoTextLayer = LocalizedStringResource(
            "citationComposer.pasteHintNoTextLayer",
            defaultValue: "This PDF has no text layer, so there is no text to select",
            comment: "Hint when every PDF page has empty extractable text"
        )

        static func pasteHintSelected(lines: Int, page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.pasteHintSelected",
                defaultValue: "Pastes the %1$lld lines selected on page %2$lld",
                comment: "Hint when an I-beam selection can be pasted; arguments are line count and page"
            ), lines, page)
        }

        static func pasteHintAfter(page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.pasteHintAfter",
                defaultValue: "Pasted from page %lld. Check it against the page, then Save citation",
                comment: "Hint after a successful paste; argument is the selection page"
            ), page)
        }

        static let pasteReplaceConfirm = LocalizedStringResource(
            "citationComposer.pasteReplaceConfirm",
            defaultValue: "Replace",
            comment: "Confirm button that overwrites transcription with the PDF selection"
        )

        static func pasteReplaceMessage(selectedLines: Int, page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.pasteReplaceMessage",
                defaultValue: "Paste replaces the text already in the field with the %1$lld lines selected on page %2$lld. The current text isn’t kept. Nothing is written until Save citation.",
                comment: "Confirm message when paste would overwrite; arguments are selected line count then page"
            ), selectedLines, page)
        }

        static let autoTranscribeHintAudio = LocalizedStringResource(
            "citationComposer.autoTranscribeHintAudio",
            defaultValue: "Audio cannot be read as text.",
            comment: "Disabled hint when the Artifact is audio"
        )

        static let autoTranscribeHintVideo = LocalizedStringResource(
            "citationComposer.autoTranscribeHintVideo",
            defaultValue: "Video cannot be read as text.",
            comment: "Disabled hint when the Artifact is video"
        )

        static let autoTranscribeHintMissingFile = LocalizedStringResource(
            "citationComposer.autoTranscribeHintMissingFile",
            defaultValue: "There is no file to read.",
            comment: "Disabled hint when the Artifact file is missing"
        )

        static let autoTranscribeHintNoRaster = LocalizedStringResource(
            "citationComposer.autoTranscribeHintNoRaster",
            defaultValue: "There is no image to read.",
            comment: "Disabled hint when the image raster failed to load"
        )

        static let autoTranscribeReplaceTitle = LocalizedStringResource(
            "citationComposer.autoTranscribeReplaceTitle",
            defaultValue: "Replace the transcription?",
            comment: "Confirm title when Auto transcribe would overwrite existing text"
        )

        static let autoTranscribeReplaceMessage = LocalizedStringResource(
            "citationComposer.autoTranscribeReplaceMessage",
            defaultValue: "Auto transcribe will replace the text in this field. Nothing is written until you save the citation.",
            comment: "Confirm message when replacing a non-empty transcription"
        )

        static let autoTranscribeWholePageTitle = LocalizedStringResource(
            "citationComposer.autoTranscribeWholePageTitle",
            defaultValue: "Transcribe the whole page?",
            comment: "Confirm title when OCR would read a large image with no region"
        )

        static let autoTranscribeWholePageMessage = LocalizedStringResource(
            "citationComposer.autoTranscribeWholePageMessage",
            defaultValue: "This image is large and has no region. Reading the whole page can be slow and inaccurate. Draw a region, or continue.",
            comment: "Confirm message for a large no-region Auto transcribe job"
        )

        static let autoTranscribeReplaceAndWholePageMessage = LocalizedStringResource(
            "citationComposer.autoTranscribeReplaceAndWholePageMessage",
            defaultValue: "Auto transcribe will replace the text in this field. This image is large and has no region, so the whole page will be read — that can be slow and inaccurate. Nothing is written until you save the citation.",
            comment: "Confirm message when replacing text and reading a large whole page"
        )

        static let autoTranscribeKeep = LocalizedStringResource(
            "citationComposer.autoTranscribeKeep",
            defaultValue: "Keep",
            comment: "Cancel Auto transcribe confirm and leave the existing transcription"
        )

        static let autoTranscribeConfirm = LocalizedStringResource(
            "citationComposer.autoTranscribeConfirm",
            defaultValue: "Transcribe",
            comment: "Confirm button that starts Auto transcribe after a warning"
        )

        static let autoTranscribeFailed = LocalizedStringResource(
            "citationComposer.autoTranscribeFailed",
            defaultValue: "Provenencia couldn’t read this image. The transcription is unchanged.",
            comment: "Callout when Vision OCR fails"
        )

        static let autoTranscribeNothingFound = LocalizedStringResource(
            "citationComposer.autoTranscribeNothingFound",
            defaultValue: "Nothing was found in this image. The transcription is unchanged.",
            comment: "Callout when OCR returns no text"
        )

        static let descriptionLabel = LocalizedStringResource(
            "citationComposer.descriptionLabel",
            defaultValue: "Label",
            comment: "Short name for this citation"
        )

        static let metadataLabel = LocalizedStringResource(
            "citationComposer.metadataLabel",
            defaultValue: "Metadata",
            comment: "Label of the citation form's metadata line, under Label"
        )

        static let editMetadata = LocalizedStringResource(
            "citationComposer.editMetadata",
            defaultValue: "Edit metadata…",
            comment: "Button on the citation form's metadata line that opens the Citation's metadata sheet"
        )

        static let metadataNew = LocalizedStringResource(
            "citationComposer.metadataNew",
            defaultValue: "Metadata",
            comment: "Off button on the metadata line of a Citation not yet saved"
        )

        /// The count of a Citation's own and inherited values, both not zero.
        static func metadataCount(own: Int, inherited: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.metadataCount",
                defaultValue: "%1$lld own · %2$lld inherited",
                comment: "Count beside the metadata button when a Citation holds own and inherited values; arguments are the own count and the inherited count"
            ), own, inherited)
        }

        static func metadataCountOwn(_ own: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.metadataCountOwn",
                defaultValue: "%lld own",
                comment: "Count beside the metadata button when a Citation holds own values and inherits none; argument is the own count"
            ), own)
        }

        static func metadataCountInherited(_ inherited: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.metadataCountInherited",
                defaultValue: "%lld inherited",
                comment: "Count beside the metadata button when a Citation holds no own values and inherits some; argument is the inherited count"
            ), inherited)
        }

        static let metadataNone = LocalizedStringResource(
            "citationComposer.metadataNone",
            defaultValue: "None yet",
            comment: "Count beside the metadata button when a Citation holds no own values and inherits none"
        )

        static func metadataInheritsNew(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.metadataInheritsNew",
                defaultValue: "Inherits %lld values. Add its own after the first save",
                comment: "Caption on the metadata line of a Citation not yet saved; argument is how many values it would inherit"
            ), count)
        }

        static let metadataSheetTitle = LocalizedStringResource(
            "citationComposer.metadataSheetTitle",
            defaultValue: "Citation metadata",
            comment: "Title of the sheet that edits a Citation's metadata"
        )

        static func metadataSheetSubtitle(ref: String, label: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.metadataSheetSubtitle",
                defaultValue: "%1$@ · %2$@. Saves on its own; the rest of the citation is not resaved",
                comment: "Subtitle of the Citation metadata sheet; arguments are the Citation's ref and its label (or the no-label word)"
            ), ref, label)
        }

        static let metadataNoLabel = LocalizedStringResource(
            "citationComposer.metadataNoLabel",
            defaultValue: "no label",
            comment: "Stands for the label of a Citation that has none, in the Citation metadata sheet's subtitle"
        )

        static let saveMetadata = LocalizedStringResource(
            "citationComposer.saveMetadata",
            defaultValue: "Save metadata",
            comment: "Confirm button of the Citation metadata sheet"
        )

        static let metadataBoardUnavailable = LocalizedStringResource(
            "citationComposer.metadataBoardUnavailable",
            defaultValue: "The Citation's metadata can't be shown. Close the composer and open it again from the Source.",
            comment: "Error shown in place of the citation form's metadata line when the Citation's board cannot be read"
        )

        static let observationsSection = LocalizedStringResource(
            "citationComposer.observationsSection",
            defaultValue: "Observations",
            comment: "Section header for the Observations list"
        )

        static func observationsCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.observationsCount",
                defaultValue: "%lld observations",
                comment: "Observations section count in the composer; argument is saved line count"
            ), count)
        }

        static let savedBadge = LocalizedStringResource(
            "citationComposer.savedBadge",
            defaultValue: "Saved",
            comment: "Badge on the line just written"
        )

        static let newObservationTitle = LocalizedStringResource(
            "citationComposer.newObservationTitle",
            defaultValue: "New observation",
            comment: "Title of the property draft"
        )

        static let newBridgeTitle = LocalizedStringResource(
            "citationComposer.newBridgeTitle",
            defaultValue: "New bridge",
            comment: "Title of the bridge draft"
        )

        static let saveBridge = LocalizedStringResource(
            "citationComposer.saveBridge",
            defaultValue: "Save bridge",
            comment: "Writes the bridge draft"
        )

        static let discardDraft = LocalizedStringResource(
            "citationComposer.discardDraft",
            defaultValue: "Discard",
            comment: "Closes the authoring draft without writing"
        )

        static let negativeLabel = LocalizedStringResource(
            "citationComposer.negativeLabel",
            defaultValue: "Negative",
            comment: "Checkbox that records the observation as not so"
        )

        static let negativeDescription = LocalizedStringResource(
            "citationComposer.negativeDescription",
            defaultValue: "The record says this is not so",
            comment: "Description under the Negative checkbox"
        )

        static let notWord = LocalizedStringResource(
            "citationComposer.notWord",
            defaultValue: "not",
            comment: "Italic word before a negative observation value"
        )

        static let noObservations = LocalizedStringResource(
            "citationComposer.noObservations",
            defaultValue: "No observations yet",
            comment: "Empty state title in the observations column"
        )

        static let emptyObservationsMessage = LocalizedStringResource(
            "citationComposer.emptyObservationsMessage",
            defaultValue: "An empty citation can still be saved as a reading. Add observation records the first one.",
            comment: "Empty state body in the observations column"
        )

        static let deleteBridge = LocalizedStringResource(
            "citationComposer.deleteBridge",
            defaultValue: "Delete bridge…",
            comment: "Deletes the bridge subject, which removes both lines"
        )

        static let deleteObservation = LocalizedStringResource(
            "citationComposer.deleteObservation",
            defaultValue: "Delete observation…",
            comment: "Menu item that deletes one property observation"
        )

        static let unsavedDraft = LocalizedStringResource(
            "citationComposer.unsavedDraft",
            defaultValue: "Unsaved draft",
            comment: "Italic hint in the observations header while a draft is open"
        )

        static let lockEndsNote = LocalizedStringResource(
            "citationComposer.lockEndsNote",
            defaultValue: "A saved bridge keeps its ends. To change one, delete the bridge, or duplicate it and save the copy",
            comment: "Note in the bridge edit sheet"
        )

        static let editBridgeTitle = LocalizedStringResource(
            "citationComposer.editBridgeTitle",
            defaultValue: "Edit bridge",
            comment: "Title of the bridge edit sheet"
        )

        static let choosePropertyFirst = LocalizedStringResource(
            "citationComposer.choosePropertyFirst",
            defaultValue: "Choose a property first",
            comment: "Value slot before a property is chosen"
        )

        static let chooseSubjectFirst = LocalizedStringResource(
            "citationComposer.chooseSubjectFirst",
            defaultValue: "Choose a subject first",
            comment: "Property list line while no subject is chosen"
        )

        static let fromGraph = LocalizedStringResource(
            "citationComposer.fromGraph",
            defaultValue: "From Connect on the evidence graph. The ends are filled; the type is yours to choose",
            comment: "Note on a bridge draft opened from Connect"
        )

        static let duplicatedNote = LocalizedStringResource(
            "citationComposer.duplicatedNote",
            defaultValue: "Duplicated. Nothing is saved yet",
            comment: "Note on a draft copied from a saved line when the source line has no readable phrase"
        )

        static func duplicatedFrom(_ subject: String, _ phrase: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.duplicatedFrom",
                defaultValue: "Duplicated from %1$@, %2$@. Nothing is saved yet",
                comment: "Note on a duplicated draft; arguments are the subject and the copied line"
            ), subject, phrase)
        }

        static func imagePixels(width: Int, height: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.imagePixels",
                defaultValue: "%1$lld × %2$lld px",
                comment: "Image size on an artifact menu row; arguments are width and height in pixels"
            ), width, height)
        }

        static func citationLoadFailed(ref: String, reason: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.citationLoadFailed",
                defaultValue: "Couldn't open %1$@. %2$@",
                comment: "Under the Citation picker when a Citation fails to load; 1 = the Citation's ref, 2 = the reason"
            ), ref, reason)
        }

        static func citationLoadFailedUnnamed(reason: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.citationLoadFailedUnnamed",
                defaultValue: "Couldn't open this citation. %@",
                comment: "Under the Citation picker when a Citation fails to load and its ref is not known; argument is the reason"
            ), reason)
        }

        static let pairPickBoth = LocalizedStringResource(
            "citationComposer.pairPickBoth",
            defaultValue: "Pick two subjects on this Evidence graph. The pair decides what the bridge can say",
            comment: "Bridge draft before either end is chosen"
        )

        static let pairPickSecond = LocalizedStringResource(
            "citationComposer.pairPickSecond",
            defaultValue: "Pick the second subject. The pair decides what the bridge can say",
            comment: "Bridge draft with one end chosen"
        )

        static let sameSubjectTitle = LocalizedStringResource(
            "citationComposer.sameSubjectTitle",
            defaultValue: "Pick two different subjects",
            comment: "Callout title when both bridge ends are the same subject"
        )

        static let sameSubjectBody = LocalizedStringResource(
            "citationComposer.sameSubjectBody",
            defaultValue: "A bridge joins two cards on the graph.",
            comment: "Callout body when both bridge ends are the same subject"
        )

        static let refusedPairTitle = LocalizedStringResource(
            "citationComposer.refusedPairTitle",
            defaultValue: "No bridge joins this pair",
            comment: "Callout title when the product matrix refuses the pair"
        )

        static let refusedPairBody = LocalizedStringResource(
            "citationComposer.refusedPairBody",
            defaultValue: "Choose a pair the evidence graph can draw.",
            comment: "Callout body when the product matrix refuses the pair"
        )

        static let organizationPlaceTitle = LocalizedStringResource(
            "citationComposer.organizationPlaceTitle",
            defaultValue: "An organization and a place have no bridge",
            comment: "Callout title for an organization and place pair"
        )

        static func organizationPlaceBody(organization: String, place: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.organizationPlaceBody",
                defaultValue: "Bridge %1$@ to an event held at %2$@.",
                comment: "Callout body for an organization and a place; arguments are the organization and the place"
            ), organization, place)
        }

        static let personPlaceTitle = LocalizedStringResource(
            "citationComposer.personPlaceTitle",
            defaultValue: "A person and a place have no bridge",
            comment: "Callout title for a person and place pair"
        )

        static let twoEventsTitle = LocalizedStringResource(
            "citationComposer.twoEventsTitle",
            defaultValue: "Two events have no bridge",
            comment: "Callout title for two events"
        )

        static let twoEventsBody = LocalizedStringResource(
            "citationComposer.twoEventsBody",
            defaultValue: "Bridge each event to a person, a place or an organization.",
            comment: "Callout body for two events"
        )

        static let firstPerson = LocalizedStringResource(
            "citationComposer.firstPerson",
            defaultValue: "First person",
            comment: "Label for the first end of a person-to-person bridge"
        )

        static let secondPerson = LocalizedStringResource(
            "citationComposer.secondPerson",
            defaultValue: "Second person",
            comment: "Label for the second end of a person-to-person bridge"
        )

        static let firstPlace = LocalizedStringResource(
            "citationComposer.firstPlace",
            defaultValue: "First place",
            comment: "Label for the first end of a place-to-place bridge"
        )

        static let secondPlace = LocalizedStringResource(
            "citationComposer.secondPlace",
            defaultValue: "Second place",
            comment: "Label for the second end of a place-to-place bridge"
        )

        static let participantEnd = LocalizedStringResource(
            "citationComposer.participantEnd",
            defaultValue: "Participant",
            comment: "Label for the person end of a participation"
        )

        static let memberEnd = LocalizedStringResource(
            "citationComposer.memberEnd",
            defaultValue: "Member",
            comment: "Label for the person end of a membership"
        )

        static let organizationEnd = LocalizedStringResource(
            "citationComposer.organizationEnd",
            defaultValue: "Organization",
            comment: "Label for the organization end of a bridge"
        )

        static let eventEnd = LocalizedStringResource(
            "citationComposer.eventEnd",
            defaultValue: "Event",
            comment: "Label for the event end of a bridge"
        )

        static let placeEnd = LocalizedStringResource(
            "citationComposer.placeEnd",
            defaultValue: "Place",
            comment: "Label for the place end of a bridge"
        )

        static let endA = LocalizedStringResource(
            "citationComposer.endA",
            defaultValue: "First subject",
            comment: "Fallback label for the first bridge end"
        )

        static let endB = LocalizedStringResource(
            "citationComposer.endB",
            defaultValue: "Second subject",
            comment: "Fallback label for the second bridge end"
        )

        static let bridgeSavedTitle = LocalizedStringResource(
            "citationComposer.bridgeSavedTitle",
            defaultValue: "Bridge saved",
            comment: "Toast title after a bridge is written"
        )

        static let addObservation = LocalizedStringResource(
            "citationComposer.addObservation",
            defaultValue: "Add observation",
            comment: "Button / dialog confirm that commits an Observation"
        )

        static let editObservation = LocalizedStringResource(
            "citationComposer.editObservation",
            defaultValue: "Edit observation",
            comment: "Icon button that reopens the observation dialog for a row"
        )

        static let connectSystemBadge = LocalizedStringResource(
            "citationComposer.connectSystemBadge",
            defaultValue: "System · Connect",
            comment: "Badge on fixed connect-edge Observation rows prefilled from Connect (Frame 10)"
        )

        static let propertyLabel = LocalizedStringResource(
            "citationComposer.propertyLabel",
            defaultValue: "Property",
            comment: "ComboBox label for choosing which Property an Observation asserts"
        )

        static let propertyPlaceholder = LocalizedStringResource(
            "citationComposer.propertyPlaceholder",
            defaultValue: "Search properties",
            comment: "Placeholder in the Property picker ComboBox"
        )

        static let polarityLabel = LocalizedStringResource(
            "citationComposer.polarityLabel",
            defaultValue: "Polarity",
            comment: "Label above Asserts / Negates chips"
        )

        static let polarityAsserts = LocalizedStringResource(
            "citationComposer.polarityAsserts",
            defaultValue: "Asserts",
            comment: "Positive Observation polarity chip"
        )

        static let polarityNegates = LocalizedStringResource(
            "citationComposer.polarityNegates",
            defaultValue: "Negates",
            comment: "Negative Observation polarity chip"
        )

        static let valueLabel = LocalizedStringResource(
            "citationComposer.valueLabel",
            defaultValue: "Value",
            comment: "Generic value label before a Property type is chosen"
        )

        static let valueLabelText = LocalizedStringResource(
            "citationComposer.valueLabelText",
            defaultValue: "Value — text",
            comment: "Value slot label for a text Property"
        )

        static let valueLabelTerm = LocalizedStringResource(
            "citationComposer.valueLabelTerm",
            defaultValue: "Value — term",
            comment: "Value slot label for a term Property"
        )

        static let valueLabelDate = LocalizedStringResource(
            "citationComposer.valueLabelDate",
            defaultValue: "Value — date",
            comment: "Value slot label for a date Property"
        )

        static let valueLabelInteger = LocalizedStringResource(
            "citationComposer.valueLabelInteger",
            defaultValue: "Value — whole number",
            comment: "Value slot label for an integer Property"
        )

        static let valueLabelName = LocalizedStringResource(
            "citationComposer.valueLabelName",
            defaultValue: "Value — name",
            comment: "Value slot label for a name Property"
        )

        static let termPlaceholder = LocalizedStringResource(
            "citationComposer.termPlaceholder",
            defaultValue: "Search terms",
            comment: "Placeholder in the term picker"
        )

        static let termEmpty = LocalizedStringResource(
            "citationComposer.termEmpty",
            defaultValue: "No matching terms",
            comment: "Empty state when term search has no hits"
        )

        static let addCustomTerm = LocalizedStringResource(
            "citationComposer.addCustomTerm",
            defaultValue: "Add custom term…",
            comment: "Opens dialog to mint a user Property term"
        )

        static let addTermTitle = LocalizedStringResource(
            "citationComposer.addTermTitle",
            defaultValue: "Add custom term",
            comment: "Dialog title for creating a user Property term"
        )

        static let addTermConfirm = LocalizedStringResource(
            "citationComposer.addTermConfirm",
            defaultValue: "Add",
            comment: "Confirm creating a user Property term"
        )

        static let addTermLabel = LocalizedStringResource(
            "citationComposer.addTermLabel",
            defaultValue: "Label",
            comment: "Label field when minting a custom Property term"
        )

        static let artifactKindPDF = LocalizedStringResource(
            "citationComposer.artifactKindPDF",
            defaultValue: "PDF",
            comment: "Media kind label for a PDF Artifact"
        )

        static let artifactKindImage = LocalizedStringResource(
            "citationComposer.artifactKindImage",
            defaultValue: "Image",
            comment: "Media kind label for an image Artifact"
        )

        static let artifactKindUnknown = LocalizedStringResource(
            "citationComposer.artifactKindUnknown",
            defaultValue: "File",
            comment: "Media kind fallback when type is neither image nor PDF"
        )

        static let mediaCaptionPDF = LocalizedStringResource(
            "citationComposer.mediaCaptionPDF",
            defaultValue: "PDF",
            comment: "Caption under an Artifact tile for PDF media"
        )

        static let mediaCaptionImage = LocalizedStringResource(
            "citationComposer.mediaCaptionImage",
            defaultValue: "Image · 1 page",
            comment: "Caption under an Artifact tile for image media"
        )

        static let mediaCaptionNoFile = LocalizedStringResource(
            "citationComposer.mediaCaptionNoFile",
            defaultValue: "No file",
            comment: "Caption under a fileless Artifact tile in the picker"
        )

        static func mediaCaptionNoFileDetail(detail: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.mediaCaptionNoFileDetail",
                defaultValue: "No file · %@",
                comment: "Caption under a fileless Artifact tile; argument is the Artifact description"
            ), detail)
        }

        static func locatorPage(_ page: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.locatorPage",
                defaultValue: "Page %lld",
                comment: "Locator list row for a committed page; argument is page number"
            ), page)
        }

        static let clearMenu = LocalizedStringResource(
            "citationComposer.clearMenu",
            defaultValue: "Clear",
            comment: "Opens the Clear region / Reset to entire artifact menu"
        )

        static let clearRegion = LocalizedStringResource(
            "citationComposer.clearRegion",
            defaultValue: "Clear region",
            comment: "Menu item that drops the region locator layer only"
        )

        static let resetToEntireArtifact = LocalizedStringResource(
            "citationComposer.resetToEntireArtifact",
            defaultValue: "Reset to entire artifact",
            comment: "Menu item that drops page and region, leaving the artifact floor"
        )

        static let locatorEntireArtifact = LocalizedStringResource(
            "citationComposer.locatorEntireArtifact",
            defaultValue: "Entire artifact",
            comment: "Floor locator row — always present, not removable"
        )

        static func locatorPoints(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.locatorPoints",
                defaultValue: "%lld points",
                comment: "Locator list helper for a region; argument is vertex count"
            ), count)
        }

        static let locatorRectangle = LocalizedStringResource(
            "citationComposer.locatorRectangle",
            defaultValue: "Rectangle",
            comment: "Locator list noun for a rectangle region"
        )

        static let locatorLShape = LocalizedStringResource(
            "citationComposer.locatorLShape",
            defaultValue: "L-shape",
            comment: "Locator list noun for an L-shaped region"
        )

        static let locatorCircle = LocalizedStringResource(
            "citationComposer.locatorCircle",
            defaultValue: "Circle",
            comment: "Locator list noun for a circle region"
        )

        static let locatorPolygon = LocalizedStringResource(
            "citationComposer.locatorPolygon",
            defaultValue: "Polygon",
            comment: "Locator list noun for a freeform region"
        )

        static let removeLocatorLayer = LocalizedStringResource(
            "citationComposer.removeLocatorLayer",
            defaultValue: "Remove",
            comment: "Tooltip on the locator list remove control"
        )

        static let freeformDeleteVertex = LocalizedStringResource(
            "citationComposer.freeformDeleteVertex",
            defaultValue: "Drag a vertex to reshape, or the outline to move. Right-click a vertex to delete it. At least three points remain, and a shape that crosses itself is put back.",
            comment: "Tooltip while a freeform region is committed"
        )

        static let noArtifactsCallout = LocalizedStringResource(
            "citationComposer.noArtifactsCallout",
            defaultValue: "Every citation needs an artifact linked to this evidence graph. Add one on the Source page, or link an existing one from its card, then return here.",
            comment: "Left-pane callout when the Evidence graph links no Artifacts"
        )

        static let goToSourcePage = LocalizedStringResource(
            "citationComposer.goToSourcePage",
            defaultValue: "Go to Source page",
            comment: "Recovery action from the no-Artifact cite gate"
        )

        static let loadFailedBack = LocalizedStringResource(
            "citationComposer.loadFailedBack",
            defaultValue: "Back to evidence graph",
            comment: "Leaves the citation composer after catalog data failed to load"
        )

        static let citationMissing = LocalizedStringResource(
            "citationComposer.citationMissing",
            defaultValue: "That citation no longer exists. It may have been deleted.",
            comment: "Neutral callout when an edit link or history entry points at a missing citation"
        )

        static let catalogUnavailable = LocalizedStringResource(
            "citationComposer.catalogUnavailable",
            defaultValue: "The catalog did not finish loading. Go back to the evidence graph and try again.",
            comment: "Load-failed callout when composer catalog query handles never became ready"
        )

        static let fieldsDisabledHint = LocalizedStringResource(
            "citationComposer.fieldsDisabledHint",
            defaultValue: "Fields disabled until an artifact is attached",
            comment: "Hint on the inert form pane when no Artifact exists"
        )

        static let needArtifact = LocalizedStringResource(
            "citationComposer.needArtifact",
            defaultValue: "Choose an Artifact before saving.",
            comment: "Validation when Save is pressed without an Artifact"
        )

        static let dialogValuePickPropertyFirst = LocalizedStringResource(
            "citationComposer.dialogValuePickPropertyFirst",
            defaultValue: "Pick a Property first — the editor follows its type",
            comment: "Placeholder in the value slot before a Property is chosen"
        )

        static let missingPropertyError = LocalizedStringResource(
            "citationComposer.missingPropertyError",
            defaultValue: "Each observation needs a Property.",
            comment: "Validation when a committed Observation has no Property"
        )

        static let invalidIntegerError = LocalizedStringResource(
            "citationComposer.invalidIntegerError",
            defaultValue: "Enter a whole number for the integer value.",
            comment: "Validation when integer Observation text is not Int64"
        )

        static let invalidDateError = LocalizedStringResource(
            "citationComposer.invalidDateError",
            defaultValue: "Enter a valid date for each date observation.",
            comment: "Validation when a date Observation DateValue draft is incomplete"
        )

        static let unsupportedValueTypeError = LocalizedStringResource(
            "citationComposer.unsupportedValueTypeError",
            defaultValue: "This Property type is not editable here yet.",
            comment: "Shown for name/subject rows deferred past the thin composer"
        )

        static let newCitation = LocalizedStringResource(
            "citationComposer.newCitation",
            defaultValue: "New citation",
            comment: "Citation identity control when composing a new reading"
        )

        static let subjectLabel = LocalizedStringResource(
            "citationComposer.subjectLabel",
            defaultValue: "Subject",
            comment: "ComboBox label for the Observation subject"
        )

        static let subjectPlaceholder = LocalizedStringResource(
            "citationComposer.subjectPlaceholder",
            defaultValue: "Person, event, place or organization",
            comment: "Placeholder in the Observation subject picker"
        )

        static let viewerGroup = LocalizedStringResource(
            "citationComposer.viewerGroup",
            defaultValue: "Artifact viewer",
            comment: "VoiceOver group name for the composer viewer pane"
        )

        static let noArtifactsTitle = LocalizedStringResource(
            "citationComposer.noArtifactsTitle",
            defaultValue: "This evidence graph has no artifacts",
            comment: "Callout title when the Evidence graph links no Artifacts"
        )

        static let identityChangedNew = LocalizedStringResource(
            "citationComposer.identityChangedNew",
            defaultValue: "Now composing a new citation",
            comment: "VoiceOver announcement when Citation identity resets to New"
        )

        static let artifactEyebrow = LocalizedStringResource(
            "citationComposer.artifactEyebrow",
            defaultValue: "Artifact",
            comment: "Eyebrow above the artifact stepper"
        )

        static let citationEyebrow = LocalizedStringResource(
            "citationComposer.citationEyebrow",
            defaultValue: "Citation",
            comment: "Eyebrow above the citation stepper"
        )

        static func citationsCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.citationsCount",
                defaultValue: "%lld citations",
                comment: "Citation column count in the composer's side layout; argument is citation count"
            ), count)
        }

        static let newPosition = LocalizedStringResource(
            "citationComposer.newPosition",
            defaultValue: "New",
            comment: "Citation stepper position while composing a citation that is not saved"
        )

        static let notSavedYet = LocalizedStringResource(
            "citationComposer.notSavedYet",
            defaultValue: "not saved yet",
            comment: "Closed citation menu for a citation that has not been saved"
        )

        static let transcriptionPrompt = LocalizedStringResource(
            "citationComposer.transcriptionPrompt",
            defaultValue: "Type the entry as written",
            comment: "Placeholder in the transcription field"
        )

        static let descriptionPrompt = LocalizedStringResource(
            "citationComposer.descriptionPrompt",
            defaultValue: "A short name, e.g. Schedule 18 · Alderwick household",
            comment: "Placeholder in the citation label field"
        )

        static let deleteReading = LocalizedStringResource(
            "citationComposer.deleteReading",
            defaultValue: "Delete",
            comment: "Ghost button that deletes the saved citation"
        )

        static let onThisArtifact = LocalizedStringResource(
            "citationComposer.onThisArtifact",
            defaultValue: "on this artifact",
            comment: "Italic note beside New citation in the citation menu"
        )

        static let newObservationSubtitle = LocalizedStringResource(
            "citationComposer.newObservationSubtitle",
            defaultValue: "Saves on its own. Lands under its subject",
            comment: "Subtitle of the new observation dialog"
        )

        static let newBridgeSubtitle = LocalizedStringResource(
            "citationComposer.newBridgeSubtitle",
            defaultValue: "Saves on its own. Lands under both ends",
            comment: "Subtitle of the new observation dialog in bridge mode"
        )

        static let kindLocked = LocalizedStringResource(
            "citationComposer.kindLocked",
            defaultValue: "A saved row keeps its kind. Duplicate it to record the other",
            comment: "Note when a saved observation cannot change between property and bridge"
        )

        static let observationKind = LocalizedStringResource(
            "citationComposer.observationKind",
            defaultValue: "Kind of observation",
            comment: "Accessible name for the Property and Bridge chips"
        )

        static let kindProperty = LocalizedStringResource(
            "citationComposer.kindProperty",
            defaultValue: "Property",
            comment: "Chip that records a property observation"
        )

        static let kindBridge = LocalizedStringResource(
            "citationComposer.kindBridge",
            defaultValue: "Bridge",
            comment: "Chip that records a bridge"
        )

        static let bridgeIsThe = LocalizedStringResource(
            "citationComposer.bridgeIsThe",
            defaultValue: "is the",
            comment: "Words before the relationship type in the bridge sentence"
        )

        static let bridgeOf = LocalizedStringResource(
            "citationComposer.bridgeOf",
            defaultValue: "of",
            comment: "Word before the second person in the bridge sentence"
        )

        static let bridgeTookPartIn = LocalizedStringResource(
            "citationComposer.bridgeTookPartIn",
            defaultValue: "took part in",
            comment: "Words between the person and the event in a participation sentence"
        )

        static let bridgeBelongedTo = LocalizedStringResource(
            "citationComposer.bridgeBelongedTo",
            defaultValue: "belonged to",
            comment: "Words between the person and the organization in a membership sentence"
        )

        static let bridgeAs = LocalizedStringResource(
            "citationComposer.bridgeAs",
            defaultValue: "as",
            comment: "Word before the role in a participation sentence"
        )

        static let bridgeTheWord = LocalizedStringResource(
            "citationComposer.bridgeTheWord",
            defaultValue: "The",
            comment: "First word of a location sentence"
        )

        static let bridgeTookPlaceAtWords = LocalizedStringResource(
            "citationComposer.bridgeTookPlaceAtWords",
            defaultValue: "took place at",
            comment: "Words between the event and the place in a location sentence"
        )

        static func bridgeTheEvent(_ event: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.bridgeTheEvent",
                defaultValue: "the %@",
                comment: "The event, with its article, in a participation sentence"
            ), event)
        }

        static let termPlaceholderRelationship = LocalizedStringResource(
            "citationComposer.termPlaceholderRelationship",
            defaultValue: "relationship",
            comment: "Placeholder in the relationship type control"
        )

        static let termPlaceholderRole = LocalizedStringResource(
            "citationComposer.termPlaceholderRole",
            defaultValue: "role",
            comment: "Placeholder in the participation role control"
        )

        static let termPlaceholderRelation = LocalizedStringResource(
            "citationComposer.termPlaceholderRelation",
            defaultValue: "relation",
            comment: "Placeholder in the place-relationship type control"
        )

        static let placeTermPartOf = LocalizedStringResource(
            "citationComposer.placeTermPartOf",
            defaultValue: "is part of",
            comment: "Place-relationship type as it reads in the sentence"
        )

        static let placeTermSucceededBy = LocalizedStringResource(
            "citationComposer.placeTermSucceededBy",
            defaultValue: "was succeeded by",
            comment: "Place-relationship type as it reads in the sentence"
        )

        static let swap = LocalizedStringResource(
            "citationComposer.swap",
            defaultValue: "Swap",
            comment: "Swaps the two ends of a relationship or place relationship"
        )

        static let valueAsWritten = LocalizedStringResource(
            "citationComposer.valueAsWritten",
            defaultValue: "As written on the record",
            comment: "Placeholder for a text observation value"
        )

        static let yearsSuffix = LocalizedStringResource(
            "citationComposer.yearsSuffix",
            defaultValue: "years",
            comment: "Suffix on an age value"
        )

        static let saveObservation = LocalizedStringResource(
            "citationComposer.saveObservation",
            defaultValue: "Save observation",
            comment: "Writes the property draft, and confirms the observation edit sheet"
        )

        static let unsavedDraftBridge = LocalizedStringResource(
            "citationComposer.unsavedDraftBridge",
            defaultValue: "Unsaved: a draft bridge",
            comment: "Observations header while a bridge draft holds unsaved work"
        )

        static let unsavedDraftObservation = LocalizedStringResource(
            "citationComposer.unsavedDraftObservation",
            defaultValue: "Unsaved: a draft observation",
            comment: "Observations header while a property draft holds unsaved work"
        )

        static let bridgeKindRelationship = LocalizedStringResource(
            "citationComposer.bridgeKindRelationship",
            defaultValue: "Relationship",
            comment: "Kind label between the ends of a person-to-person bridge"
        )

        static let bridgeKindParticipation = LocalizedStringResource(
            "citationComposer.bridgeKindParticipation",
            defaultValue: "Participation",
            comment: "Kind label between a person and an event"
        )

        static let bridgeKindOrganizationMembership = LocalizedStringResource(
            "citationComposer.bridgeKindOrganizationMembership",
            defaultValue: "Membership",
            comment: "Kind label between a person and an organization"
        )

        static let bridgeKindOrganizationParticipation = LocalizedStringResource(
            "citationComposer.bridgeKindOrganizationParticipation",
            defaultValue: "Organization participation",
            comment: "Kind label between an organization and an event"
        )

        static let bridgeKindLocation = LocalizedStringResource(
            "citationComposer.bridgeKindLocation",
            defaultValue: "Location",
            comment: "Kind label between an event and a place"
        )

        static let bridgeKindPlace = LocalizedStringResource(
            "citationComposer.bridgeKindPlace",
            defaultValue: "Place relationship",
            comment: "Kind label between two places"
        )

        static let bridgeKindOther = LocalizedStringResource(
            "citationComposer.bridgeKindOther",
            defaultValue: "Connection",
            comment: "Kind label and Connect phrase for a bridge type the app has no wording for, in the Citation composer and in Connect's pending title"
        )

        static let pairPersonPerson = LocalizedStringResource(
            "citationComposer.pairPersonPerson",
            defaultValue: "Person and person",
            comment: "Pair hint beside Relationship"
        )

        static let pairPersonEvent = LocalizedStringResource(
            "citationComposer.pairPersonEvent",
            defaultValue: "Person and event",
            comment: "Pair hint beside Participation"
        )

        static let pairPersonOrganization = LocalizedStringResource(
            "citationComposer.pairPersonOrganization",
            defaultValue: "Person and organization",
            comment: "Pair hint beside Membership"
        )

        static let pairOrganizationEvent = LocalizedStringResource(
            "citationComposer.pairOrganizationEvent",
            defaultValue: "Organization and event · nothing further to pick",
            comment: "Pair hint beside Organization participation"
        )

        static let pairEventPlace = LocalizedStringResource(
            "citationComposer.pairEventPlace",
            defaultValue: "Event and place · nothing further to pick",
            comment: "Pair hint beside Location"
        )

        static let pairPlacePlace = LocalizedStringResource(
            "citationComposer.pairPlacePlace",
            defaultValue: "Place and place",
            comment: "Pair hint beside Place relationship"
        )

        static let noBridgeJoins = LocalizedStringResource(
            "citationComposer.noBridgeJoins",
            defaultValue: "No bridge joins this pair",
            comment: "Italic line when the chosen ends cannot be a bridge"
        )

        static let partEnd = LocalizedStringResource(
            "citationComposer.partEnd",
            defaultValue: "Part",
            comment: "First end when the place relationship is part of"
        )

        static let wholeEnd = LocalizedStringResource(
            "citationComposer.wholeEnd",
            defaultValue: "Whole",
            comment: "Second end when the place relationship is part of"
        )

        static let earlierPlace = LocalizedStringResource(
            "citationComposer.earlierPlace",
            defaultValue: "Earlier place",
            comment: "First end when one place was succeeded by another"
        )

        static let laterPlace = LocalizedStringResource(
            "citationComposer.laterPlace",
            defaultValue: "Later place",
            comment: "Second end when one place was succeeded by another"
        )

        static let locatorEyebrow = LocalizedStringResource(
            "citationComposer.locatorEyebrow",
            defaultValue: "Locator",
            comment: "Eyebrow on the locator strip under the region tools"
        )

        static let locatorDrawHint = LocalizedStringResource(
            "citationComposer.locatorDrawHint",
            defaultValue: "Draw with the region tools to change it",
            comment: "Trailing hint on the locator strip; truncates first when the strip is tight"
        )

        static let atWord = LocalizedStringResource(
            "citationComposer.atWord",
            defaultValue: "At",
            comment: "Location line label on the event"
        )

        static let siteOfWord = LocalizedStringResource(
            "citationComposer.siteOfWord",
            defaultValue: "Site of",
            comment: "Location line label on the place"
        )

        /// Far-end label of part of; matches `L10n.Conclusions.placeContains` on the Place page.
        static let containsWord = LocalizedStringResource(
            "citationComposer.containsWord",
            defaultValue: "Contains",
            comment: "Place-relationship line label on the whole place, read from its side of part of. Matches conclusions.place.contains"
        )

        /// Far-end label of succeeded by; matches `L10n.Conclusions.placeSucceeded` on the Place page.
        static let succeededWord = LocalizedStringResource(
            "citationComposer.succeededWord",
            defaultValue: "Succeeded",
            comment: "Place-relationship line label on the later place, read from its side of succeeded by. Matches conclusions.place.succeeded"
        )

        static let belongs = LocalizedStringResource(
            "citationComposer.belongs",
            defaultValue: "Belongs",
            comment: "Membership line label before a role is chosen"
        )

        static let takesPart = LocalizedStringResource(
            "citationComposer.takesPart",
            defaultValue: "Takes part",
            comment: "Participation line label before a role is chosen"
        )

        static let noObservationsCount = LocalizedStringResource(
            "citationComposer.noObservationsCount",
            defaultValue: "No observations",
            comment: "Citation card count when the citation has no observations"
        )

        static let noCitationsCount = LocalizedStringResource(
            "citationComposer.noCitationsCount",
            defaultValue: "No citations",
            comment: "Artifact card count when the file has no citations"
        )

        static let duplicateObservation = LocalizedStringResource(
            "citationComposer.duplicateObservation",
            defaultValue: "Duplicate observation",
            comment: "Tooltip on the duplicate button of a property line"
        )

        static let duplicateBridge = LocalizedStringResource(
            "citationComposer.duplicateBridge",
            defaultValue: "Duplicate bridge",
            comment: "Tooltip on the duplicate button of a bridge line"
        )

        static func personPlaceBody(person: String, place: String) -> String {
            let trimmed = person.trimmingCharacters(in: .whitespacesAndNewlines)
            let first: String
            if let space = trimmed.firstIndex(of: " ") {
                first = String(trimmed[..<space])
            } else {
                first = trimmed
            }
            return L10n.format(LocalizedStringResource(
                "citationComposer.personPlaceBody",
                defaultValue: "Record where %1$@ was born or lived as an observation on %2$@, or bridge %1$@ to an event held at %3$@.",
                comment: "Callout body for a person and a place; arguments are the given name, the full name, and the place"
            ), first, person, place)
        }

        static func termOf(_ term: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.termOf",
                defaultValue: "%1$@ of",
                comment: "Relationship line label; argument is Parent, Child, Spouse, and so on"
            ), term)
        }

        static func roleIn(_ role: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.roleIn",
                defaultValue: "%1$@ in",
                comment: "Participation line label on the person; argument is the role"
            ), role)
        }

        static func addForNamedSubject(_ name: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.addForNamedSubject",
                defaultValue: "Add observation for %1$@",
                comment: "Plus button on a subject group; argument is the subject's name"
            ), name)
        }

        static func pageOfCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.pageOfCount",
                defaultValue: "of %lld",
                comment: "Locator chip; argument is how many pages the artifact has"
            ), count)
        }

        static func citationStepperCount(count: Int) -> String {
            if count == 0 {
                return L10n.string(noObservationsCount)
            }
            return L10n.format(LocalizedStringResource(
                "citationComposer.citationStepperCount",
                defaultValue: "%lld observations",
                comment: "Citation card count; argument is how many observations"
            ), count)
        }

        static func artifactCitationCount(count: Int) -> String {
            if count == 0 {
                return L10n.string(noCitationsCount)
            }
            return L10n.format(LocalizedStringResource(
                "citationComposer.artifactCitationCount",
                defaultValue: "%lld citations",
                comment: "Artifact card count; argument is how many citations"
            ), count)
        }

        static func artifactKindDetail(kind: String, detail: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.artifactKindDetail",
                defaultValue: "%1$@ · %2$@",
                comment: "Artifact card meta; arguments are the kind and the size or page count"
            ), kind, detail)
        }

        static func editObservationSubtitle(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.editObservationSubtitle",
                defaultValue: "%1$@ · saves on its own. The citation is not resaved",
                comment: "Observation edit sheet subtitle; argument is the observation ref"
            ), ref)
        }

        static func editBridgeSubtitle(ref: String, openedFrom: String, endA: String, endB: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.editBridgeSubtitle",
                defaultValue: "%1$@ · opened from %2$@’s line. It is one bridge, listed under %3$@ and under %4$@; saving updates both",
                comment: "Bridge edit sheet subtitle; arguments are the bridge ref, the subject whose line opened it, and the two ends"
            ), ref, openedFrom, endA, endB)
        }

        static func leaveDraft(detail: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.leaveDraft",
                defaultValue: "The draft, %1$@, is not saved. Everything already saved on %2$@ stays.",
                comment: "Leave confirm when a draft is open; arguments are what would be lost and the citation ref"
            ), detail, ref)
        }

        static func bridgeEndsReading(endA: String, endB: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.bridgeEndsReading",
                defaultValue: "%1$@, %2$@",
                comment: "Sentence for a bridge type the app has no wording for, and the fallback when the pair has no reading, in the Citation composer and in Connect's pending title; arguments are the two subject names"
            ), endA, endB)
        }

        static func bridgeSavedBody(reading: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.bridgeSavedBody",
                defaultValue: "%1$@ · %2$@. Its card is on the evidence graph, halfway between the two.",
                comment: "Toast after a bridge save; arguments are the reading and the bridge ref"
            ), reading, ref)
        }

        static func duplicateSavedBody(reading: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.duplicateSavedBody",
                defaultValue: "%1$@ · %2$@. The line you duplicated is unchanged.",
                comment: "Toast after saving a duplicated bridge; arguments are the reading and the new bridge ref"
            ), reading, ref)
        }

        static func pageCount(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "citationComposer.pageCount",
                defaultValue: "%lld pages",
                comment: "Page count on an artifact stepper card"
            ), count)
        }

        static func identityChangedCitation(ref: String, count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.identityChangedCitation",
                defaultValue: "Now citing %1$@, %2$lld observations",
                comment: "VoiceOver announcement after switching Citation; arguments are ref and count"
            ), ref, count)
        }

        static func identityChangedArtifact(title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "citationComposer.identityChangedArtifact",
                defaultValue: "Now citing %@",
                comment: "VoiceOver announcement after switching Artifact; argument is Artifact title"
            ), title)
        }

    }

    /// Origin markers shared by every catalog vocabulary destination —
    /// `OriginBadge` on a detail panel, `OriginPill` inline in a list.
    enum Origin {
        static let provenencia = LocalizedStringResource(
            "origin.badge.provenencia",
            defaultValue: "provenencia",
            comment: "Origin badge for a vocabulary row seeded by Provenencia"
        )

        static let user = LocalizedStringResource(
            "origin.badge.user",
            defaultValue: "you",
            comment: "Origin badge for a vocabulary row the researcher added"
        )

        static let seededPill = LocalizedStringResource(
            "origin.pill.seeded",
            defaultValue: "Seeded by Provenencia",
            comment: "Accessibility label and tooltip for the pill marking a Provenencia-seeded row in a vocabulary list"
        )

        static func pluginPill(pluginID: String) -> String {
            L10n.format(LocalizedStringResource(
                "origin.pill.plugin",
                defaultValue: "Supplied by the %@ plugin",
                comment: "Accessibility label and tooltip for the pill marking a plugin-owned row in a vocabulary list; argument is the plugin id"
            ), pluginID)
        }

        /// The one mapping from an origin to its words, wherever a line names where a row comes from:
        /// the pill's words for a seeded or plugin row, "you" for the researcher's own. A short form
        /// (`Properties.originUserShort`) is a deliberate exception.
        static func words(for origin: String) -> String {
            if origin == CatalogOrigin.provenencia { return string(seededPill) }
            if origin == CatalogOrigin.user { return string(user) }
            if CatalogOrigin.isPlugin(origin) { return pluginPill(pluginID: CatalogOrigin.pluginID(from: origin)) }
            return origin
        }
    }

    /// Opening a stored file in its own app, shared by every surface that offers
    /// Open (the Source page, the Evidence graph's Files pane).
    enum ObjectOpen {
        static let opening = LocalizedStringResource(
            "objectOpen.opening",
            defaultValue: "Opening…",
            comment: "Accessibility value on a file's Open control while Provenencia makes the copy it hands to the file's app"
        )

        static func refused(filename: String) -> String {
            L10n.format(LocalizedStringResource(
                "objectOpen.refused.message",
                defaultValue: "Provenencia won't open “%@”. Its file type could run a program, or it isn't a type Provenencia stores.",
                comment: "Error when Open refuses a stored file; argument is the file name"
            ), filename)
        }

        static func notOpened(filename: String) -> String {
            L10n.format(LocalizedStringResource(
                "objectOpen.notOpened.message",
                defaultValue: "macOS couldn't open “%@” in its app.",
                comment: "Error when Open hands a stored file to its app and macOS fails to open it; argument is the file name"
            ), filename)
        }

        /// The one mapping from a refusal to the sentence a surface shows.
        /// `missing` is the surface's own sentence for a file that is not there.
        static func message(for refusal: ProjectFiles.ObjectRefusal, filename: String, missing: String) -> String {
            switch refusal {
            case .unsafe: refused(filename: filename)
            case .notOpened: notOpened(filename: filename)
            case .missing: missing
            }
        }
    }

    /// The **Sources** workspace destination (S2-17–18): browse Sources as an
    /// evidence list, create via a thin dialog, open a separate Source page.
    enum Sources {
        static let description = LocalizedStringResource(
            "sources.list.description",
            defaultValue: "Every record behind this project. Open a source to read its artifacts and citation.",
            comment: "Explanatory copy under the Sources page title"
        )

        static func countLine(total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.list.countLine",
                defaultValue: "%lld sources",
                comment: "Sources list count when unfiltered; argument is total"
            ), total)
        }

        static func countLineFiltered(visible: Int, total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.list.countLineFiltered",
                defaultValue: "%1$lld of %2$lld sources",
                comment: "Sources list count when search/filter narrows the list; arguments are visible then total"
            ), visible, total)
        }

        static let addSource = LocalizedStringResource(
            "sources.list.addSource",
            defaultValue: "Add source",
            comment: "Button: open the Add Source dialog"
        )

        static let noFilterMatchesTitle = LocalizedStringResource(
            "sources.list.noFilterMatchesTitle",
            defaultValue: "No matching sources",
            comment: "Empty-state title when the Sources type, status, and search filters match nothing"
        )

        static let noFilterMatchesMessage = LocalizedStringResource(
            "sources.list.noFilterMatchesMessage",
            defaultValue: "Try another filter, or clear them to see every source.",
            comment: "Empty-state body when the Sources type, status, and search filters match nothing"
        )

        static let filterAllTypes = LocalizedStringResource(
            "sources.list.filterAllTypes",
            defaultValue: "All types",
            comment: "Sources type filter menu: show every type"
        )

        static let filterMenu = LocalizedStringResource(
            "sources.list.filterMenu",
            defaultValue: "Filter by type",
            comment: "Accessibility label for the Sources type filter control"
        )

        static let searchPrompt = LocalizedStringResource(
            "sources.list.searchPrompt",
            defaultValue: "Search title or ref",
            comment: "Placeholder of the Sources list search field"
        )

        static let statusMenu = LocalizedStringResource(
            "sources.list.statusMenu",
            defaultValue: "Evidence status",
            comment: "Accessibility label for the Sources evidence-status filter control"
        )

        static let statusAll = LocalizedStringResource(
            "sources.list.status.all",
            defaultValue: "All statuses",
            comment: "Sources evidence-status filter menu: show every status"
        )

        static let clearFilters = LocalizedStringResource(
            "sources.list.clearFilters",
            defaultValue: "Clear filters",
            comment: "Button on the Sources empty filter result: reset type, status, and search"
        )

        static let statusEmpty = LocalizedStringResource(
            "sources.list.status.empty",
            defaultValue: "Not started",
            comment: "Status filter option and badge: a graph with no subjects"
        )

        static let statusInProgress = LocalizedStringResource(
            "sources.list.status.inProgress",
            defaultValue: "In progress",
            comment: "Sources evidence-status filter option: at least one subject and none promoted"
        )

        static let statusPromoted = LocalizedStringResource(
            "sources.list.status.promoted",
            defaultValue: "Promoted",
            comment: "Sources evidence-status filter option: graphs with at least one promoted subject"
        )

        static let emptyTitle = LocalizedStringResource(
            "sources.list.emptyTitle",
            defaultValue: "No sources yet",
            comment: "Empty-state title when the project has no Sources"
        )

        static let emptyMessage = LocalizedStringResource(
            "sources.list.emptyMessage",
            defaultValue: "Every fact should trace back to a record. Add the first source, then attach the scans and files it came from.",
            comment: "Empty-state body when the project has no Sources"
        )

        static let graphNotStarted = LocalizedStringResource(
            "sources.list.graphNotStarted",
            defaultValue: "not started",
            comment: "Italic words in a graph count line when a Source has zero canvas subjects"
        )

        static let graphCountsLoading = LocalizedStringResource(
            "sources.list.graphCountsLoading",
            defaultValue: "counts loading",
            comment: "VoiceOver while Sources list graph-progress counts have not arrived"
        )

        static let graphsUnavailable = LocalizedStringResource(
            "sources.list.graphsUnavailable",
            defaultValue: "graphs unavailable",
            comment: "VoiceOver for the Evidence cell of a Source whose graph list could not be read"
        )

        static let graphCountsUnavailable = LocalizedStringResource(
            "sources.graph.countsUnavailable",
            defaultValue: "Counts could not load",
            comment: "Evidence graph row help and Source page count line when graph counts failed to load"
        )

        static func graphSubjectCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.subjectCount",
                defaultValue: "%lld subjects",
                comment: "Sources list graph subject count; argument is canvas subject count"
            ), count)
        }

        static func graphObservationCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.observationCount",
                defaultValue: "%lld observations",
                comment: "Sources list graph observation count; argument is Observation count"
            ), count)
        }

        static func graphCountLine(subjects: Int, observations: Int) -> String {
            "\(graphSubjectCount(subjects)) · \(graphObservationCount(observations))"
        }

        /// How a graph's counts read. `full` is the visible line, `spoken` what
        /// VoiceOver says.
        enum GraphCountsStyle {
            case full
            case spoken
        }

        /// How a graph that has not started reads: in words ("0 subjects · not
        /// started", the Source page's card) or as zero counts (the Sources list's
        /// graph row, whose badge says "not started").
        enum NotStartedReading {
            case words
            case zeroCounts
        }

        /// The one formatter for a graph's counts (`SourcesGraphCounts`), so the
        /// visible text, the help and VoiceOver agree.
        static func graphCounts(
            _ counts: SourcesGraphCounts,
            style: GraphCountsStyle,
            notStarted: NotStartedReading = .words
        ) -> String {
            switch counts {
            case .loading:
                return L10n.string(graphCountsLoading)
            case .unavailable(let message):
                let lead = L10n.string(graphCountsUnavailable)
                return style == .spoken ? "\(lead). \(message)" : lead
            case .notStarted where notStarted == .zeroCounts:
                return graphCounts(.counts(subjects: 0, observations: 0, filed: 0), style: style)
            case .notStarted:
                switch style {
                case .full: return "\(graphSubjectCount(0)) · \(L10n.string(graphNotStarted))"
                case .spoken: return "\(graphSubjectCount(0)), \(L10n.string(graphNotStarted))"
                }
            case .counts(let subjects, let observations, _):
                switch style {
                case .full: return graphCountLine(subjects: subjects, observations: observations)
                case .spoken: return "\(graphSubjectCount(subjects)), \(graphObservationCount(observations))"
                }
            }
        }

        /// The count of a Source's graphs in the Evidence column: "1 graph", "8 graphs".
        static func graphSummaryCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.graphSummaryCount",
                defaultValue: "%lld graphs",
                comment: "A Source's graph count in the Sources list's Evidence column; argument is the number of Evidence graphs"
            ), count)
        }

        static let showGraphs = LocalizedStringResource(
            "sources.list.showGraphs",
            defaultValue: "Show evidence graphs",
            comment: "VoiceOver action on a closed Source row in the Sources list: opens it to list its Evidence graphs"
        )

        static let hideGraphs = LocalizedStringResource(
            "sources.list.hideGraphs",
            defaultValue: "Hide evidence graphs",
            comment: "VoiceOver action on an open Source row in the Sources list: closes it"
        )

        static let menuOpen = LocalizedStringResource(
            "sources.list.menu.open",
            defaultValue: "Open",
            comment: "Sources list right-click menu: opens the Source's page or the graph's canvas"
        )

        static func menuOpenGraph(_ name: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.menu.openGraph",
                defaultValue: "Open %@",
                comment: "Sources list right-click menu on a closed Source: opens one of its Evidence graphs; argument is the graph name"
            ), name)
        }

        static let needsArtifact = LocalizedStringResource(
            "sources.list.needsArtifact",
            defaultValue: "Needs an artifact",
            comment: "Evidence column of a Sources list row for a Source with no Artifact"
        )

        static let columnTitle = LocalizedStringResource(
            "sources.list.column.title",
            defaultValue: "Title",
            comment: "Sources table column title: the Source's title, ref and type"
        )

        static let columnEvidence = LocalizedStringResource(
            "sources.list.column.evidence",
            defaultValue: "Evidence",
            comment: "Sources table column title: how many Evidence graphs a Source has, or a graph's counts"
        )

        static let columnStatus = LocalizedStringResource(
            "sources.list.column.status",
            defaultValue: "Status",
            comment: "Sources table column title: the Evidence status of a Source or graph"
        )

        static let columnType = LocalizedStringResource(
            "sources.list.column.type",
            defaultValue: "Type",
            comment: "Sources table column title: the Source type"
        )

        static let columnPublished = LocalizedStringResource(
            "sources.list.column.published",
            defaultValue: "Published",
            comment: "Sources table column title: the Source's own date"
        )

        static let columnAdded = LocalizedStringResource(
            "sources.list.column.added",
            defaultValue: "Added",
            comment: "Sources table column title: when the Source was added to the project"
        )

        static let columnUpdated = LocalizedStringResource(
            "sources.list.column.updated",
            defaultValue: "Updated",
            comment: "Sources table column title: when the Source was last worked on"
        )

        static func addedHelp(stamp: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.addedHelp",
                defaultValue: "Added %@",
                comment: "Hover help of a Source's Added cell; argument is the full date and time"
            ), stamp)
        }

        static func addedSpoken(_ text: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.list.addedSpoken",
                defaultValue: "added %@",
                comment: "VoiceOver reading of a Source's Added cell; argument is the spoken time (Yesterday, October 12, 2026)"
            ), text)
        }

        static var addedUnknown: String {
            L10n.string(LocalizedStringResource(
                "sources.list.addedUnknown",
                defaultValue: "date added unknown",
                comment: "VoiceOver reading of a Source's Added cell when no time is recorded"
            ))
        }

        static let graphNeedsArtifactTooltip = LocalizedStringResource(
            "sources.graph.needsArtifact",
            defaultValue: "Add an artifact to open this evidence graph",
            comment: "Tooltip and VoiceOver hint on a disabled Open for an Evidence graph that links no Artifact"
        )

        static let graphNeedsArtifactToOpen = LocalizedStringResource(
            "sources.list.graphNeedsArtifactToOpen",
            defaultValue: "Needs an artifact to open",
            comment: "Evidence column of a Sources list graph row whose graph links no Artifact"
        )

        static let graphsLoading = LocalizedStringResource(
            "sources.list.graphsLoading",
            defaultValue: "Evidence graphs loading",
            comment: "VoiceOver label while a Source's graph list loads"
        )

        static let addDialogTitle = LocalizedStringResource(
            "sources.add.title",
            defaultValue: "Add source",
            comment: "Add Source dialog title"
        )

        static let addDialogSubtitle = LocalizedStringResource(
            "sources.add.subtitle",
            defaultValue: "A thin record now — artifacts, notes and metadata live on the Source page.",
            comment: "Add Source dialog subtitle"
        )

        static let formType = LocalizedStringResource(
            "sources.add.formType",
            defaultValue: "Type",
            comment: "Add Source form label: source type"
        )

        static let typePlaceholder = LocalizedStringResource(
            "sources.add.typePlaceholder",
            defaultValue: "Search source types",
            comment: "Placeholder in the Add Source type combo box before a type is chosen"
        )

        static let typeNoMatch = LocalizedStringResource(
            "sources.add.typeNoMatch",
            defaultValue: "No type matches that search",
            comment: "Empty state in the Add Source type combo box when the query matches nothing"
        )

        static let typePoolEmpty = LocalizedStringResource(
            "sources.add.typePoolEmpty",
            defaultValue: "No source types in this project yet — add one under Source types.",
            comment: "Empty state in the Add Source type combo when the project has no types loaded"
        )

        static let formTitle = LocalizedStringResource(
            "sources.add.formTitle",
            defaultValue: "Title",
            comment: "Add Source form label: title"
        )

        static let formDescription = LocalizedStringResource(
            "sources.add.formDescription",
            defaultValue: "Description",
            comment: "Add Source form label: optional description"
        )

        static let formDescriptionHint = LocalizedStringResource(
            "sources.add.formDescriptionHint",
            defaultValue: "Optional — a short note on what this record is",
            comment: "Hint under the optional description field on Add Source"
        )

        static let formPublishedDate = LocalizedStringResource(
            "sources.add.formPublishedDate",
            defaultValue: "Published date",
            comment: "Add Source form label: published date"
        )

        static let formPublishedDateHint = LocalizedStringResource(
            "sources.add.formPublishedDateHint",
            defaultValue: "Optional. If the source gives no date, tick Published date unknown.",
            comment: "Hint under the optional published date on Add Source"
        )

        static let createAction = LocalizedStringResource(
            "sources.add.create",
            defaultValue: "Create source",
            comment: "Primary button on the Add Source dialog"
        )

        static let cancelAction = LocalizedStringResource(
            "sources.add.cancel",
            defaultValue: "Cancel",
            comment: "Cancel button on the Add Source dialog"
        )

        static let titleRequired = LocalizedStringResource(
            "sources.add.titleRequired",
            defaultValue: "Give the source a title — name the record as it identifies itself.",
            comment: "Inline validation when Add Source is submitted without a title"
        )

        static func toastCreatedTitle(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.add.toastCreatedTitle",
                defaultValue: "%@",
                comment: "Toast title after creating a Source; argument is the SRC- ref"
            ), ref)
        }

        static func toastCreatedBody(title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.add.toastCreatedBody",
                defaultValue: "%@. Opening its Source page.",
                comment: "Toast body after creating a Source; argument is the title"
            ), title)
        }

        static func copySourceTitlePrefill(_ title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.copy.titlePrefill",
                defaultValue: "Copy of %@",
                comment: "Prefilled title of a copied Source; argument is the original title"
            ), title)
        }

        static let copySourceEntry = LocalizedStringResource(
            "sources.copy.entry",
            defaultValue: "Copy…",
            comment: "Sources list row menu entry that opens the Copy Source form"
        )

        static let copySourceDialogTitle = LocalizedStringResource(
            "sources.copy.dialogTitle",
            defaultValue: "Copy Source",
            comment: "Title of the Copy Source dialog"
        )

        static func copySourceDialogSubtitle(_ title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.copy.dialogSubtitle",
                defaultValue: "Start a new Source from %@. Notes and the Evidence graph are not copied.",
                comment: "Subtitle of the Copy Source dialog; argument is the original Source title"
            ), title)
        }

        static let copySourceConfirm = LocalizedStringResource(
            "sources.copy.confirm",
            defaultValue: "Copy",
            comment: "Confirm button on the Copy Source dialog"
        )

        static let copySourcePartsHeading = LocalizedStringResource(
            "sources.copy.partsHeading",
            defaultValue: "Copy from the original",
            comment: "Heading above the Copy Source part checkboxes"
        )

        static let copySourceMetadata = LocalizedStringResource(
            "sources.copy.metadata",
            defaultValue: "Metadata",
            comment: "Label of the Copy Source metadata board"
        )

        static let copySourceMetadataLoading = LocalizedStringResource(
            "sources.copy.metadataLoading",
            defaultValue: "Reading the original's metadata",
            comment: "Copy Source metadata board's loading state while the original's metadata is read"
        )

        static let copySourceMetadataLoadErrorTitle = LocalizedStringResource(
            "sources.copy.metadataLoadErrorTitle",
            defaultValue: "The metadata could not be read.",
            comment: "Copy Source metadata board's callout title when the board's read fails"
        )

        static let copySourceMetadataLoadErrorMessage = LocalizedStringResource(
            "sources.copy.metadataLoadErrorMessage",
            defaultValue: "The original or the chosen type may have changed. Your entries are kept. Try reading it again.",
            comment: "Copy Source metadata board's load error message; the board's edits survive a failed read"
        )

        static let copySourceCredibility = LocalizedStringResource(
            "sources.copy.credibility",
            defaultValue: "Credibility",
            comment: "Copy Source checkbox: copy the original's credibility"
        )

        static let copySourceCredibilityHint = LocalizedStringResource(
            "sources.copy.credibilityHint",
            defaultValue: "Grade and argument",
            comment: "Hint under the Copy Source Credibility checkbox"
        )

        static let copySourcePartAbsent = LocalizedStringResource(
            "sources.copy.partAbsent",
            defaultValue: "None on this Source",
            comment: "Hint under a Copy Source checkbox when the original has none of that part"
        )

        static let copySourceLoading = LocalizedStringResource(
            "sources.copy.loading",
            defaultValue: "Reading the original's parts and Artifacts",
            comment: "Copy Source loading state while the original's parts are read"
        )

        static let copySourceLoadErrorTitle = LocalizedStringResource(
            "sources.copy.loadErrorTitle",
            defaultValue: "The original's parts could not be read.",
            comment: "Copy Source callout title when the original's workspace fails to load"
        )

        static func copySourceLoadErrorMessage(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.copy.loadErrorMessage",
                defaultValue: "Your entries are kept. Try reading them again. %@",
                comment: "Copy Source load error message; the sheet's fields survive a failed read of the parts; argument is the error text"
            ), error)
        }

        static let copySourceSaveErrorTitle = LocalizedStringResource(
            "sources.copy.saveErrorTitle",
            defaultValue: "The copy could not be saved.",
            comment: "Copy Source callout title when the copy fails"
        )

        static func copySourceSaveErrorMessage(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.copy.saveErrorMessage",
                defaultValue: "Nothing was written. Your choices are kept. %@",
                comment: "Copy Source save error message; argument is the error text"
            ), error)
        }

        // MARK: Source page (S2-18)

        static let unsavedTitle = LocalizedStringResource(
            "sources.unsaved.title",
            defaultValue: "the edit to the title",
            comment: "Names the unsaved title edit of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedType = LocalizedStringResource(
            "sources.unsaved.type",
            defaultValue: "the edit to the type",
            comment: "Names the unsaved type edit of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedDescription = LocalizedStringResource(
            "sources.unsaved.description",
            defaultValue: "the edit to the description",
            comment: "Names the unsaved description edit of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedNote = LocalizedStringResource(
            "sources.unsaved.note",
            defaultValue: "the edit to a note",
            comment: "Names the unsaved edit of a note on a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedNewNote = LocalizedStringResource(
            "sources.unsaved.newNote",
            defaultValue: "the new note",
            comment: "Names the unsaved new-note text of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedCredibility = LocalizedStringResource(
            "sources.unsaved.credibility",
            defaultValue: "the changes to the credibility assessment",
            comment: "Names the unsaved credibility assessment of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let unsavedMetadata = LocalizedStringResource(
            "sources.unsaved.metadata",
            defaultValue: "the changes to the metadata",
            comment: "Names the unsaved metadata board changes of a Source page, mid-sentence, in the Discard changes confirm"
        )

        static let pageTitleRequired = LocalizedStringResource(
            "sources.page.titleRequired",
            defaultValue: "A source needs a title.",
            comment: "Inline validation when Source page title is cleared"
        )

        static let descriptionPlaceholder = LocalizedStringResource(
            "sources.page.descriptionPlaceholder",
            defaultValue: "What this source is, and where you consulted it",
            comment: "Placeholder for the Source description field"
        )

        static let descriptionEmptyTitle = LocalizedStringResource(
            "sources.page.descriptionEmptyTitle",
            defaultValue: "No description yet",
            comment: "Empty-state title when a Source has no description"
        )

        static let descriptionEmptyMessage = LocalizedStringResource(
            "sources.page.descriptionEmptyMessage",
            defaultValue: "Say what this source is, and where you consulted it.",
            comment: "Empty-state body when a Source has no description"
        )

        static let descriptionHeading = LocalizedStringResource(
            "sources.page.descriptionHeading",
            defaultValue: "Description",
            comment: "Section heading above Source description"
        )

        static let credibilityHeading = LocalizedStringResource(
            "sources.page.credibilityHeading",
            defaultValue: "Credibility",
            comment: "Heading for the Source credibility control"
        )

        static let credibilityArgumentPlaceholder = LocalizedStringResource(
            "sources.page.credibilityArgumentPlaceholder",
            defaultValue: "Why this grade — optional",
            comment: "Placeholder for optional credibility argument"
        )

        static let credibilityHint = LocalizedStringResource(
            "sources.page.credibilityHint",
            defaultValue: "How far you trust this source as evidence.",
            comment: "Italic aside when a credibility assessment is saved"
        )

        static let credibilityHintUnset = LocalizedStringResource(
            "sources.page.credibilityHintUnset",
            defaultValue: "Not assessed — treated as standard",
            comment: "Italic aside when no credibility assessment row exists"
        )

        static let saveAssessment = LocalizedStringResource(
            "sources.page.saveAssessment",
            defaultValue: "Save assessment",
            comment: "Button to save credibility grade and argument"
        )

        static let cancelEdit = LocalizedStringResource(
            "sources.page.cancelEdit",
            defaultValue: "Cancel",
            comment: "Cancel an in-progress edit on the Source page"
        )

        static let saveAction = LocalizedStringResource(
            "sources.page.saveAction",
            defaultValue: "Save",
            comment: "Primary save for title or type edit"
        )

        static let editTitle = LocalizedStringResource(
            "sources.page.editTitle",
            defaultValue: "Edit title",
            comment: "Accessibility label for pencil to edit Source title"
        )

        static let editType = LocalizedStringResource(
            "sources.page.editType",
            defaultValue: "Edit type",
            comment: "Accessibility label for pencil to edit Source type"
        )

        static let saveMetadataValue = LocalizedStringResource(
            "sources.page.saveMetadataValue",
            defaultValue: "Save value",
            comment: "Accessibility label for check to save an inline metadata text edit"
        )

        /// Trash on a saved metadata row. Argument is the field label.
        static func deleteMetadataValueLabel(field: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.deleteMetadataValueLabel",
                defaultValue: "Delete %@",
                comment: "VoiceOver label for trash on a saved metadata row; argument is the field label"
            ), field)
        }

        /// Pencil on a saved metadata row. Argument is the field label.
        static func editMetadataValueLabel(field: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.editMetadataValueLabel",
                defaultValue: "Edit %@",
                comment: "VoiceOver label for the pencil on a saved metadata row; argument is the field label"
            ), field)
        }

        /// Pencil on a board row that inherits its value. Argument is the field label.
        static func overrideMetadataValueLabel(field: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.overrideMetadataValueLabel",
                defaultValue: "Override %@",
                comment: "VoiceOver label for the pencil on a metadata row that shows the value its owner inherits; argument is the field label"
            ), field)
        }

        /// Caption under an inherited value. Argument is the level it comes from.
        static func metadataInheritedFrom(level: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataInheritedFrom",
                defaultValue: "From %@",
                comment: "Caption under a metadata value the owner inherits; argument is the level that holds it (Source, Artifact or Evidence graph)"
            ), level)
        }

        /// Spoken label of an inherited row's value. Arguments are the field's spoken name (its label, with its citation need when marked), the level and the value.
        static func metadataInheritedAccessibility(field: String, level: String, value: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataInheritedAccessibility",
                defaultValue: "%1$@, Inherited from %2$@: %3$@",
                comment: "VoiceOver label of a metadata row's value that its owner inherits; arguments are the field's spoken name (its label, with its citation need when marked), the level that holds the value (Source, Artifact or Evidence graph) and the value"
            ), field, level, value)
        }

        static let metadataInheritedHint = LocalizedStringResource(
            "sources.page.metadataInheritedHint",
            defaultValue: "Opens a field to type a value that overrides it",
            comment: "VoiceOver hint on the pencil of a metadata row that shows an inherited value"
        )

        /// VoiceOver hint of a possibly required metadata row's input, naming the other fields that would also answer it; "Or fill in Author". Argument is the names of the fields that would also answer, joined by `CitationFormats.missingJoin`.
        static func metadataNeededAlternatives(_ names: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataNeededAlternatives",
                defaultValue: "Or fill in %@",
                comment: "VoiceOver hint of a possibly required metadata row's input, naming the other fields that would also answer it; the argument is their names joined by \", or \""
            ), names)
        }

        static let metadataMarkRequired = LocalizedStringResource(
            "sources.page.metadataMarkRequired",
            defaultValue: "Required",
            comment: "Legend item under the type-suggested metadata fields: the solid dot on an empty field the citation needs and nothing answers"
        )

        static let metadataMarkPossiblyRequired = LocalizedStringResource(
            "sources.page.metadataMarkPossiblyRequired",
            defaultValue: "Possibly required",
            comment: "Legend item under the type-suggested metadata fields: the ring on an empty field the citation needs unless another field of its chain is filled"
        )

        static let metadataMarkCovered = LocalizedStringResource(
            "sources.page.metadataMarkCovered",
            defaultValue: "Covered",
            comment: "Legend item under the type-suggested metadata fields: the dot with a check on an empty field the citation needs and another field or an inherited value already answers"
        )

        static let metadataMarkOptional = LocalizedStringResource(
            "sources.page.metadataMarkOptional",
            defaultValue: "Optional",
            comment: "Legend item under the type-suggested metadata fields: the small quiet dot on an empty field the citation uses only if it has a value"
        )

        /// The legend's and the spoken name's word for a mark kind.
        static func metadataMarkName(_ kind: MetadataBoardMarkKind) -> LocalizedStringResource {
            switch kind {
            case .required: metadataMarkRequired
            case .possiblyRequired: metadataMarkPossiblyRequired
            case .covered: metadataMarkCovered
            case .optional: metadataMarkOptional
            }
        }

        /// Spoken label of the legend. Argument is the four item names, in order, joined by commas.
        static func metadataMarksLegend(_ names: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataMarksLegend",
                defaultValue: "Marks: %@",
                comment: "VoiceOver label of the legend under the type-suggested metadata fields; the argument is the four mark names (Required, Possibly required, Covered, Optional) joined by commas"
            ), names)
        }

        /// Spoken name of a metadata row's input: the field label, and what its mark kind says. Arguments are the field label and the kind.
        static func metadataRequirementName(field: String, kind: MetadataBoardMarkKind?) -> String {
            switch kind {
            case .required:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataRequirementRequired",
                    defaultValue: "%@, required for citation",
                    comment: "VoiceOver label of the input of an empty metadata row the citation needs and nothing answers; the argument is the field label"
                ), field)
            case .possiblyRequired:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataRequirementPossiblyRequired",
                    defaultValue: "%@, possibly required for citation",
                    comment: "VoiceOver label of the input of an empty metadata row the citation needs unless another field of its chain is filled; the argument is the field label"
                ), field)
            case .covered:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataRequirementCovered",
                    defaultValue: "%@, required for citation, covered",
                    comment: "VoiceOver label of the input of an empty metadata row the citation needs and another field or an inherited value already answers; the argument is the field label"
                ), field)
            case .optional:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataRequirementOptional",
                    defaultValue: "%@, optional, used in citation",
                    comment: "VoiceOver label of the input of an empty metadata row the citation uses only if it has a value; the argument is the field label"
                ), field)
            case nil:
                field
            }
        }

        /// Caption under a value that overrides an inherited one. Arguments are the level and the value.
        static func metadataOverrides(level: String, value: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataOverrides",
                defaultValue: "Overrides %1$@: %2$@",
                comment: "Caption under a metadata value, saved or being typed, that overrides one its owner inherits; arguments are the level that holds the inherited value (Source, Artifact or Evidence graph) and the value"
            ), level, value)
        }

        static let metadataListBelow = LocalizedStringResource(
            "sources.page.metadataListBelow",
            defaultValue: "This field cannot be read in the source list citation format. It probably belongs at the source level.",
            comment: "Legend above the saved metadata rows below the Source, and the spoken hint of each row it marks: the source list never prints a value set below the Source, because it reads the field from the Source alone"
        )

        static let metadataUnknownValue = LocalizedStringResource(
            "sources.page.metadataUnknownValue",
            defaultValue: "Unknown",
            comment: "Shown for a metadata value, its own or an inherited one, marked unknown whose field prints no unknown text"
        )

        static let metadataSuppliedWaiting = LocalizedStringResource(
            "sources.page.metadataSuppliedWaiting",
            defaultValue: "Supplied when saved",
            comment: "Caption under a metadata value input after Mark supplied is chosen on a row with no text: the mark is saved with the text"
        )

        /// VoiceOver label of the row menu button. Argument is the field label.
        static func metadataRowMenuLabel(field: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataRowMenuLabel",
                defaultValue: "More for %@",
                comment: "VoiceOver label and tooltip of the ellipsis button that opens a metadata row's menu (mark unknown or supplied, dismiss); argument is the field label"
            ), field)
        }

        /// Tooltip and VoiceOver label of the Source page header's menu button.
        static func sourceMenuLabel(ref: String, title: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.sourceMenuLabel",
                defaultValue: "More for %1$@, %2$@",
                comment: "Tooltip and VoiceOver label of the Source page header's ⋮ menu; the Source's ref and title"
            ), ref, title)
        }

        static let copySourceListEntry = LocalizedStringResource(
            "sources.page.sourceMenu.copySourceListEntry",
            defaultValue: "Copy source-list entry",
            comment: "Source menu row that copies the Source's bibliography entry"
        )

        static let buildingSourceListEntry = LocalizedStringResource(
            "sources.page.sourceMenu.buildingSourceListEntry",
            defaultValue: "Building source-list entry…",
            comment: "The same row, disabled, while the entry is built"
        )

        static let sourceMenuCopy = LocalizedStringResource(
            "sources.page.sourceMenu.copySource",
            defaultValue: "Copy Source…",
            comment: "Source menu row that opens the Copy Source form"
        )

        static let sourceMenuDelete = LocalizedStringResource(
            "sources.page.sourceMenu.deleteSource",
            defaultValue: "Delete Source…",
            comment: "Source menu row that opens the delete confirm"
        )

        static let toastSourceListEntryCopiedTitle = LocalizedStringResource(
            "sources.toast.sourceListEntryCopied.title",
            defaultValue: "Source-list entry copied",
            comment: "Success toast title; its message is the entry"
        )

        static let toastSourceListEntryFailedTitle = LocalizedStringResource(
            "sources.toast.sourceListEntryFailed.title",
            defaultValue: "Couldn't build the source-list entry",
            comment: "Danger toast title"
        )

        static let toastSourceListEntryEmptyTitle = LocalizedStringResource(
            "sources.toast.sourceListEntryEmpty.title",
            defaultValue: "Nothing to copy: the source-list entry is empty.",
            comment: "Info toast title"
        )

        static let dismissMetadataSuggestion = LocalizedStringResource(
            "sources.page.dismissMetadataSuggestion",
            defaultValue: "Dismiss suggestion",
            comment: "Metadata row menu item that permanently hides a type's empty suggestion"
        )

        /// Spoken label of a metadata value marked unknown or supplied. Arguments are the field's spoken name and the value as the citation prints it.
        static func metadataMarkedValueAccessibility(field: String, mark: CatalogValueMark, value: String) -> String {
            switch mark {
            case .unknown:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataUnknownAccessibility",
                    defaultValue: "%1$@, unknown: %2$@",
                    comment: "VoiceOver label of a metadata value marked unknown; arguments are the field's spoken name and the value as the citation prints it (its unknown text)"
                ), field, value)
            case .supplied:
                L10n.format(LocalizedStringResource(
                    "sources.page.metadataSuppliedAccessibility",
                    defaultValue: "%1$@, supplied: %2$@",
                    comment: "VoiceOver label of a metadata value marked supplied; arguments are the field's spoken name and the value as the citation prints it (in square brackets)"
                ), field, value)
            }
        }

        static func markMetadataUnknownConfirmTitle(label: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.markMetadataUnknownConfirmTitle",
                defaultValue: "Mark %@ unknown?",
                comment: "Confirm title when marking a metadata value that has text unknown; argument is the field label"
            ), label)
        }

        static func markMetadataUnknownConfirmMessage(value: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.markMetadataUnknownConfirmMessage",
                defaultValue: "Its value “%@” is removed.",
                comment: "Confirm message when marking a metadata value unknown removes its text; argument is the value"
            ), value)
        }

        static let markMetadataUnknownConfirm = LocalizedStringResource(
            "sources.page.markMetadataUnknownConfirm",
            defaultValue: "Mark unknown",
            comment: "Confirm button that marks a metadata value unknown and removes its text"
        )

        static let openMetadataURL = LocalizedStringResource(
            "sources.page.openMetadataURL",
            defaultValue: "Open in browser",
            comment: "Tooltip on a clickable saved url metadata value"
        )

        static func deleteMetadataConfirmTitle(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.deleteMetadataConfirmTitle",
                defaultValue: "Delete %@?",
                comment: "Confirm title when clearing a saved metadata value; argument is the field label"
            ), label)
        }

        static let deleteMetadataConfirmMessage = LocalizedStringResource(
            "sources.page.deleteMetadataConfirmMessage",
            defaultValue: "This removes the saved value. Suggested fields return to the dashed list; extra fields disappear.",
            comment: "Confirm message when clearing a saved metadata value"
        )

        static let deleteMetadataConfirm = LocalizedStringResource(
            "sources.page.deleteMetadataConfirm",
            defaultValue: "Delete value",
            comment: "Confirm button that clears a saved metadata value"
        )

        static let deleteMetadataKeep = LocalizedStringResource(
            "sources.page.deleteMetadataKeep",
            defaultValue: "Keep value",
            comment: "Cancel button on the metadata-value delete confirm"
        )

        static let deleteArtifact = LocalizedStringResource(
            "sources.page.deleteArtifact",
            defaultValue: "Delete artifact",
            comment: "Accessibility label for deleting an Artifact"
        )

        static let toastArtifactDeletedTitle = LocalizedStringResource(
            "sources.page.toastArtifactDeletedTitle",
            defaultValue: "Artifact deleted",
            comment: "Toast title after an Artifact is erased"
        )

        static func toastArtifactDeletedBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastArtifactDeletedBody",
                defaultValue: "%@ was erased from this source.",
                comment: "Toast body after Artifact erase; argument is ART-…"
            ), ref)
        }

        static let toastGraphDeletedTitle = LocalizedStringResource(
            "sources.page.toastGraphDeletedTitle",
            defaultValue: "Evidence graph deleted",
            comment: "Toast title after an Evidence graph is erased"
        )

        static func toastGraphDeletedBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastGraphDeletedBody",
                defaultValue: "%@ was erased from this source.",
                comment: "Toast body after Evidence graph erase; argument is GPH-…"
            ), ref)
        }

        static let deleteNoteConfirmTitle = LocalizedStringResource(
            "sources.page.deleteNoteConfirmTitle",
            defaultValue: "Delete this note?",
            comment: "Confirm title when deleting a Source note"
        )

        static let deleteNoteConfirmMessage = LocalizedStringResource(
            "sources.page.deleteNoteConfirmMessage",
            defaultValue: "This removes the note from the source.",
            comment: "Confirm message when deleting a Source note"
        )

        static let deleteNoteConfirm = LocalizedStringResource(
            "sources.page.deleteNoteConfirm",
            defaultValue: "Delete note",
            comment: "Confirm button that deletes a Source note"
        )

        static let deleteNoteKeep = LocalizedStringResource(
            "sources.page.deleteNoteKeep",
            defaultValue: "Keep note",
            comment: "Cancel button on the note delete confirm"
        )

        static let editDescription = LocalizedStringResource(
            "sources.page.editDescription",
            defaultValue: "Edit",
            comment: "Button to enter description edit mode"
        )

        static let saveDescription = LocalizedStringResource(
            "sources.page.saveDescription",
            defaultValue: "Save description",
            comment: "Button to save Source description"
        )

        static let credibilitySavedStatus = LocalizedStringResource(
            "sources.page.credibilitySavedStatus",
            defaultValue: "Saved assessment",
            comment: "Status when credibility draft matches saved assessment"
        )

        static let credibilityUnsavedStatus = LocalizedStringResource(
            "sources.page.credibilityUnsavedStatus",
            defaultValue: "No assessment saved",
            comment: "Status when there is no credibility row and draft is clean at standard"
        )

        static let noUnsavedChanges = LocalizedStringResource(
            "sources.page.noUnsavedChanges",
            defaultValue: "No unsaved changes",
            comment: "Status under artifact fields when drafts match saved values"
        )

        static let sourceDateAdd = LocalizedStringResource(
            "sources.page.sourceDate.add",
            defaultValue: "Add published date",
            comment: "Button in the Source page header: open the published date dialog for an undated Source"
        )

        static let sourceDateEdit = LocalizedStringResource(
            "sources.page.sourceDate.edit",
            defaultValue: "Edit published date",
            comment: "Accessibility label and help of the pencil beside the Source's published date"
        )

        static func sourceDateAccessibility(date: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.sourceDate.accessibility",
                defaultValue: "Published, %@",
                comment: "Accessibility label of the Source's published date in the page header; argument is the date as shown, e.g. abt 12 Mar 1880"
            ), date)
        }

        static let sourceDateDialogTitle = LocalizedStringResource(
            "sources.page.sourceDate.dialogTitle",
            defaultValue: "Published date",
            comment: "Title of the published date dialog"
        )

        static let sourceDateDialogSubtitle = LocalizedStringResource(
            "sources.page.sourceDate.dialogSubtitle",
            defaultValue: "When the record was made or first published.",
            comment: "Subtitle of the published date dialog"
        )

        static let sourceDateSave = LocalizedStringResource(
            "sources.page.sourceDate.save",
            defaultValue: "Save",
            comment: "Confirm button of the published date dialog"
        )

        static let sourceDateClear = LocalizedStringResource(
            "sources.page.sourceDate.clear",
            defaultValue: "Clear date",
            comment: "Button in the published date dialog: empty the form so that saving removes the date"
        )

        static let sourceDateClearsCaption = LocalizedStringResource(
            "sources.page.sourceDate.clearsCaption",
            defaultValue: "Saving removes this Source's published date.",
            comment: "Caption under Clear date in the published date dialog once the form is emptied"
        )

        static let sourceDateMarksGroup = LocalizedStringResource(
            "sources.page.sourceDate.marksGroup",
            defaultValue: "About this date",
            comment: "VoiceOver label of the group of two checkboxes above the published date form: Published date unknown and Date from outside the source"
        )

        static let sourceDateUnknownLabel = LocalizedStringResource(
            "sources.page.sourceDate.unknownLabel",
            defaultValue: "Published date unknown",
            comment: "Checkbox label: the record gives no date, so its citations print n.d."
        )

        static let sourceDateUnknownDescription = LocalizedStringResource(
            "sources.page.sourceDate.unknownDescription",
            defaultValue: "The source gives no date. Citations print n.d.",
            comment: "Description under the Published date unknown checkbox"
        )

        static let sourceDateSuppliedLabel = LocalizedStringResource(
            "sources.page.sourceDate.suppliedLabel",
            defaultValue: "Date from outside the source",
            comment: "Checkbox label: the date was found elsewhere, so its citations print it in square brackets"
        )

        static let sourceDateSuppliedDescription = LocalizedStringResource(
            "sources.page.sourceDate.suppliedDescription",
            defaultValue: "You found it elsewhere. Citations print it in [brackets].",
            comment: "Description under the Date from outside the source checkbox when a date is entered"
        )

        static let sourceDateSuppliedWaiting = LocalizedStringResource(
            "sources.page.sourceDate.suppliedWaiting",
            defaultValue: "Enter the date below. Citations print it in [brackets].",
            comment: "Description under the Date from outside the source checkbox while the date form is still empty"
        )

        static let sourceDateNeededHelp = LocalizedStringResource(
            "sources.page.sourceDate.neededHelp",
            defaultValue: "Needed for this type's citations",
            comment: "Help text of the red or amber dot before Add published date in the Source page header"
        )

        static let privateSwitch = LocalizedStringResource(
            "sources.page.private.switch",
            defaultValue: "Private",
            comment: "Label of the switch that marks a Source private"
        )

        static let privateHelpLabel = LocalizedStringResource(
            "sources.page.private.helpLabel",
            defaultValue: "About Private",
            comment: "VoiceOver label for the help icon beside the Private checkbox in Add Source"
        )

        static let privateSwitchHelp = LocalizedStringResource(
            "sources.page.private.help",
            defaultValue: "Private Sources will be kept out of sharing. Nothing else changes yet.",
            comment: "Help text of the Private switch on the Source page"
        )

        static let privateFailedTitle = LocalizedStringResource(
            "sources.page.private.failedTitle",
            defaultValue: "Couldn’t change Private",
            comment: "Title of the error banner when the Private switch could not be saved"
        )

        static func privateFailedMessage(detail: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.private.failedMessage",
                defaultValue: "The Source was not changed. Try again. %@",
                comment: "Body of the error banner when the Private switch could not be saved; argument is the error's own message"
            ), detail)
        }

        static func sourceDeletedNotice(title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.deletedNotice",
                defaultValue: "“%@” was deleted.",
                comment: "Notice after leaving a Source page whose Source was deleted (Back to it, or a write on its cached page); argument is the Source title"
            ), title)
        }

        static func artifactsCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifactsCount",
                defaultValue: "%lld artifacts",
                comment: "Artifacts section count; argument is artifact count"
            ), count)
        }

        static func notesCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.notesCount",
                defaultValue: "%lld notes",
                comment: "Notes section count; argument is note count"
            ), count)
        }

        static func graphsCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.graphsCount",
                defaultValue: "%lld evidence graphs",
                comment: "Evidence graphs section count; argument is graph count"
            ), count)
        }

        static let graphsHeading = LocalizedStringResource(
            "sources.page.graphsHeading",
            defaultValue: "Evidence graphs",
            comment: "Heading for the Evidence graphs section on the Source page"
        )

        static let openEvidenceGraph = LocalizedStringResource(
            "sources.page.graph.open",
            defaultValue: "Open",
            comment: "Button on an Evidence graph row that opens its canvas"
        )

        static func openEvidenceGraphLabel(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.graph.openLabel",
                defaultValue: "Open graph %@",
                comment: "VoiceOver label for opening an Evidence graph from the Source page or a Sources list graph row; argument is the graph name"
            ), name)
        }

        static func deleteEvidenceGraphLabel(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.graph.deleteLabel",
                defaultValue: "Delete %@",
                comment: "VoiceOver label for deleting an Evidence graph; argument is the graph name"
            ), name)
        }

        static let addEvidenceGraph = LocalizedStringResource(
            "sources.page.addEvidenceGraph",
            defaultValue: "Add evidence graph",
            comment: "Button in the Evidence graphs header that opens the Add evidence graph form"
        )

        static let addEvidenceGraphNeedsArtifact = LocalizedStringResource(
            "sources.graph.addNeedsArtifact",
            defaultValue: "Add an artifact before you add an evidence graph",
            comment: "Tooltip and VoiceOver hint of Add evidence graph when the Source has no Artifact"
        )

        static func editEvidenceGraphLabel(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.graph.editLabel",
                defaultValue: "Edit %@",
                comment: "VoiceOver label for editing an Evidence graph; argument is the graph name"
            ), name)
        }

        static let graphFormAddTitle = LocalizedStringResource(
            "sources.graphForm.addTitle",
            defaultValue: "Add evidence graph",
            comment: "Title of the Add evidence graph form"
        )

        static let graphFormAddSubtitle = LocalizedStringResource(
            "sources.graphForm.addSubtitle",
            defaultValue: "An evidence graph is a discrete group of subjects and their relationships. Use different graphs to isolate groups of data from a large source.",
            comment: "Subtitle of the Add evidence graph form"
        )

        static let graphFormArtifactsHint = LocalizedStringResource(
            "sources.graphForm.artifactsHint",
            defaultValue: "Select all the artifacts that are relevant to this evidence graph.",
            comment: "Caption under the Artifacts heading in the evidence graph form"
        )

        static let graphFormOpenInComposer = LocalizedStringResource(
            "sources.graphForm.openInComposer",
            defaultValue: "Open in citation composer",
            comment: "Link under a locked artifact row in the evidence graph form; closes the form and opens the graph's citation composer on that artifact"
        )

        static func graphFormOpenInComposerLabel(artifact: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.graphForm.openInComposerLabel",
                defaultValue: "Open %@ in citation composer",
                comment: "VoiceOver label of the Open in citation composer link; argument is the artifact's label"
            ), artifact)
        }

        static let graphFormMetadataLabel = LocalizedStringResource(
            "sources.graphForm.metadataLabel",
            defaultValue: "Evidence graph metadata",
            comment: "Label of the metadata board in the evidence graph form"
        )

        static let graphFormAddConfirm = LocalizedStringResource(
            "sources.graphForm.addConfirm",
            defaultValue: "Add",
            comment: "Confirm button of the Add evidence graph form"
        )

        static let graphFormEditTitle = LocalizedStringResource(
            "sources.graphForm.editTitle",
            defaultValue: "Edit evidence graph",
            comment: "Title of the Edit evidence graph form"
        )

        static let graphFormSaveConfirm = LocalizedStringResource(
            "sources.graphForm.saveConfirm",
            defaultValue: "Save",
            comment: "Confirm button of the Edit evidence graph form"
        )

        static let graphFormName = LocalizedStringResource(
            "sources.graphForm.name",
            defaultValue: "Name",
            comment: "Label of the evidence graph name field"
        )

        static let graphFormNamePlaceholder = LocalizedStringResource(
            "sources.graphForm.namePlaceholder",
            defaultValue: "Jones household",
            comment: "Placeholder of the evidence graph name field"
        )

        static let graphFormNameRequired = LocalizedStringResource(
            "sources.graphForm.nameRequired",
            defaultValue: "Give the evidence graph a name.",
            comment: "Error under the evidence graph name field when it is blank"
        )

        static let graphFormDescription = LocalizedStringResource(
            "sources.graphForm.description",
            defaultValue: "Description",
            comment: "Label of the evidence graph description field"
        )

        static let graphFormDescriptionHint = LocalizedStringResource(
            "sources.graphForm.descriptionHint",
            defaultValue: "Which part of the source this graph covers",
            comment: "Hint under the evidence graph description field"
        )

        static let graphFormNoneChecked = LocalizedStringResource(
            "sources.graphForm.noneChecked",
            defaultValue: "Check at least one artifact.",
            comment: "Line under the Artifact checklist when no Artifact is checked"
        )

        static func graphLockCitations(count: Int) -> String {
            let resource = LocalizedStringResource(
                "sources.graphLock.citations",
                defaultValue: "%lld citations in this graph use this artifact",
                comment: "Hint under a locked Artifact row: how many of the graph's Citations are on the Artifact. Argument is the count."
            )
            return L10n.format(resource, count)
        }

        static let graphFormLoading = LocalizedStringResource(
            "sources.graphForm.loading",
            defaultValue: "Reading the artifacts…",
            comment: "Evidence graph form loading line while the locked Artifacts are read"
        )

        static let graphFormLoadErrorTitle = LocalizedStringResource(
            "sources.graphForm.loadErrorTitle",
            defaultValue: "Couldn’t read the artifacts",
            comment: "Evidence graph form callout title when the kept links fail to load"
        )

        static func graphFormLoadErrorMessage(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.graphForm.loadErrorMessage",
                defaultValue: "Name and description are kept. Read the artifacts again to change the links. %@",
                comment: "Evidence graph form load error message; argument is the error text"
            ), error)
        }

        static let graphFormSaveErrorTitle = LocalizedStringResource(
            "sources.graphForm.saveErrorTitle",
            defaultValue: "Couldn’t save the evidence graph",
            comment: "Evidence graph form callout title when the save fails"
        )

        static func graphFormSaveErrorMessage(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.graphForm.saveErrorMessage",
                defaultValue: "Nothing was saved. Your changes are kept. %@",
                comment: "Evidence graph form save error message; argument is the error text"
            ), error)
        }

        static let artifactGraphsLabel = LocalizedStringResource(
            "sources.page.artifact.graphs.label",
            defaultValue: "Evidence graphs",
            comment: "Label of the evidence graph checkbox group in the Artifact sheet"
        )

        static let artifactGraphsHint = LocalizedStringResource(
            "sources.page.artifact.graphs.hint",
            defaultValue: "Which evidence graphs can cite this artifact",
            comment: "Hint under the evidence graph checkbox group label in the Artifact sheet"
        )

        static let artifactGraphsNone = LocalizedStringResource(
            "sources.page.artifact.graphs.none",
            defaultValue: "This artifact won’t be in an evidence graph. Citations can’t use it until it is linked.",
            comment: "Muted line under the evidence graph group in the Artifact sheet when no box is checked"
        )

        static let artifactNotInGraph = LocalizedStringResource(
            "sources.page.artifact.notInGraph",
            defaultValue: "Not in an evidence graph",
            comment: "Badge on an Artifact row when no evidence graph links the artifact"
        )

        static let artifactLinkToGraph = LocalizedStringResource(
            "sources.page.artifact.linkToGraph",
            defaultValue: "Link to a graph",
            comment: "Button on an Artifact row in no evidence graph; opens the Artifact sheet at its graph boxes"
        )

        /// Argument is the ART- ref.
        static func artifactLinkToGraphLabel(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.artifact.linkToGraphLabel",
                defaultValue: "Link %@ to an evidence graph",
                comment: "VoiceOver label of the Link to a graph button; argument is the artifact ref"
            ), ref)
        }

        static let artifactGraphsLoading = LocalizedStringResource(
            "sources.page.artifact.graphs.loading",
            defaultValue: "Reading the evidence graphs…",
            comment: "Loading line in the Artifact sheet while its evidence graph links are read"
        )

        static let artifactGraphsLoadErrorTitle = LocalizedStringResource(
            "sources.page.artifact.graphs.loadErrorTitle",
            defaultValue: "Couldn’t read the evidence graphs",
            comment: "Callout title in the Artifact sheet when its evidence graph links fail to load"
        )

        static func artifactGraphsLoadErrorMessage(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifact.graphs.loadErrorMessage",
                defaultValue: "Label and description are kept. Read the evidence graphs again to change the links. %@",
                comment: "Callout message in the Artifact sheet when its evidence graph links fail to load; argument is the error text"
            ), error)
        }

        static let artifactCardSaveErrorTitle = LocalizedStringResource(
            "sources.page.artifact.saveErrorTitle",
            defaultValue: "Couldn’t save the artifact",
            comment: "Callout title on the Artifact sheet when saving it fails"
        )

        static func artifactCardSaveErrorKept(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifact.saveErrorKept",
                defaultValue: "Your changes are kept. %@",
                comment: "Callout message on the Artifact sheet when saving it fails before anything was written; argument is the error text"
            ), error)
        }

        static func artifactCardSaveErrorGraphKeeps(graph: String, error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifact.saveErrorGraphKeeps",
                defaultValue: "%1$@ keeps this artifact. Your changes are kept. %2$@",
                comment: "Callout message on the Artifact sheet when an evidence graph refused to drop the artifact and nothing was saved; %1$@ is the graph name, %2$@ is the error text"
            ), graph, error)
        }

        static let toastGraphAddedTitle = LocalizedStringResource(
            "sources.page.toastGraphAddedTitle",
            defaultValue: "Evidence graph added",
            comment: "Toast title after an Evidence graph is added"
        )

        static func toastGraphAddedBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastGraphAddedBody",
                defaultValue: "%@ is ready to open.",
                comment: "Toast body after an Evidence graph is added; argument is GPH-…"
            ), ref)
        }

        static let metadataHeading = LocalizedStringResource(
            "sources.page.metadataHeading",
            defaultValue: "Metadata",
            comment: "Heading for the Metadata section on the Source page"
        )

        static let addMetadata = LocalizedStringResource(
            "sources.page.addMetadata",
            defaultValue: "Add field",
            comment: "Button that opens the inline Add field row"
        )

        static let metadataIntro = LocalizedStringResource(
            "sources.page.metadataIntro",
            defaultValue: "Metadata describes the source itself — what the record says about its own making: a registration number, a call number, the reel it sits on. Facts the record asserts about people or events are not metadata; those become citations and asserted facts, so they can move on to the entities they describe.",
            comment: "Tooltip on the Metadata section's help icon"
        )

        static let metadataEmptyTitle = LocalizedStringResource(
            "sources.page.metadataEmptyTitle",
            defaultValue: "No metadata yet",
            comment: "Empty-state title when a Source has no metadata rows"
        )

        static let metadataEmptyMessage = LocalizedStringResource(
            "sources.page.metadataEmptyMessage",
            defaultValue: "Accept a type suggestion or add a field from the vocabulary.",
            comment: "Empty-state body when a Source has no metadata rows"
        )

        static let metadataField = LocalizedStringResource(
            "sources.page.metadataField",
            defaultValue: "Field",
            comment: "Label for metadata field picker"
        )

        static let metadataValue = LocalizedStringResource(
            "sources.page.metadataValue",
            defaultValue: "Value",
            comment: "Label for metadata value entry"
        )

        static func metadataAddRowFieldTaken(field: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataAddRowFieldTaken",
                defaultValue: "%@ is now suggested by this type.",
                comment: "Notice under the inline Add field row when a change of the Source's type put its picked field on the board; argument is the field label"
            ), field)
        }

        static let metadataHelpLabel = LocalizedStringResource(
            "sources.page.metadataHelpLabel",
            defaultValue: "About metadata",
            comment: "VoiceOver label for the help icon beside the Metadata heading"
        )

        static let metadataAddRowCancelLabel = LocalizedStringResource(
            "sources.page.metadataAddRowCancelLabel",
            defaultValue: "Stop adding a field",
            comment: "VoiceOver label for the cancel on the inline Add field row"
        )

        static let metadataAddRowConfirmLabel = LocalizedStringResource(
            "sources.page.metadataAddRowConfirmLabel",
            defaultValue: "Add this field",
            comment: "VoiceOver label for the check on the inline Add field row"
        )

        static let metadataSuggestionPlaceholder = LocalizedStringResource(
            "sources.page.metadataSuggestionPlaceholder",
            defaultValue: "Add a value…",
            comment: "Placeholder on an empty type-suggestion metadata row"
        )

        static let metadataSuggestionsHeading = LocalizedStringResource(
            "sources.page.metadataSuggestionsHeading",
            defaultValue: "Suggested by this type",
            comment: "Subheading above type-suggested metadata fields without values"
        )

        static let saveMetadataSuggestion = LocalizedStringResource(
            "sources.page.saveMetadataSuggestion",
            defaultValue: "Save",
            comment: "Button to save a value on a type-suggested metadata row"
        )

        static let artifactsHeading = LocalizedStringResource(
            "sources.page.artifactsHeading",
            defaultValue: "Artifacts",
            comment: "Heading for the Artifacts section on the Source page"
        )

        static let addArtifact = LocalizedStringResource(
            "sources.page.addArtifact",
            defaultValue: "Add artifact",
            comment: "Button to open the Artifact sheet in add mode"
        )

        static let artifactsEmptyTitle = LocalizedStringResource(
            "sources.page.artifactsEmptyTitle",
            defaultValue: "No artifacts yet",
            comment: "Empty state title when a Source has no Artifacts"
        )

        static let artifactsEmptyMessage = LocalizedStringResource(
            "sources.page.artifactsEmptyMessage",
            defaultValue: "Add a scan, photo, or a fileless stand-in for something you only saw in person.",
            comment: "Empty state message for Artifacts"
        )

        static let artifactLabel = LocalizedStringResource(
            "sources.page.artifactLabel",
            defaultValue: "Label",
            comment: "Field label for an Artifact's required list headline"
        )

        static let artifactDescription = LocalizedStringResource(
            "sources.page.artifactDescription",
            defaultValue: "Description",
            comment: "Field label for optional Artifact description"
        )

        static let artifactDescriptionHint = LocalizedStringResource(
            "sources.page.artifactDescriptionHint",
            defaultValue: "Optional — folio, entry number, condition of the scan",
            comment: "Hint under Artifact description on the page"
        )

        static let moveDialogTitle = LocalizedStringResource(
            "sources.move.title",
            defaultValue: "Move to another Source",
            comment: "Title of the Move to another Source dialog"
        )

        static let moveConfirm = LocalizedStringResource(
            "sources.move.confirm",
            defaultValue: "Move",
            comment: "Confirm button of the Move to another Source dialog"
        )

        static let moveTargetLabel = LocalizedStringResource(
            "sources.move.target.label",
            defaultValue: "Move to",
            comment: "Label of the target Source field in the Move dialog; also its spoken label"
        )

        static let moveTargetPlaceholder = LocalizedStringResource(
            "sources.move.target.placeholder",
            defaultValue: "Choose a Source",
            comment: "Placeholder of the target Source field in the Move dialog"
        )

        static let moveTargetNoMatch = LocalizedStringResource(
            "sources.move.target.noMatch",
            defaultValue: "No Source matches",
            comment: "Shown in the Move dialog's Source picker when nothing matches what was typed"
        )

        static let moveNowhere = LocalizedStringResource(
            "sources.move.nowhere",
            defaultValue: "There is no other Source to move to. Add a Source first, or copy this one.",
            comment: "Callout in the Move dialog when the project holds no other Source"
        )

        static let moveTogether = LocalizedStringResource(
            "sources.move.together",
            defaultValue: "Moves together",
            comment: "Header of the list of Artifacts and graphs that move together in the Move dialog"
        )

        static let moveTogetherWhy = LocalizedStringResource(
            "sources.move.togetherWhy",
            defaultValue: "A graph moves with all its Artifacts, so these move together.",
            comment: "Line under the Moves together header when more than one Artifact moves, saying why"
        )

        static let moveLoading = LocalizedStringResource(
            "sources.move.loading",
            defaultValue: "Reading what moves with it",
            comment: "Loading text in the Move dialog while the bundle is read"
        )

        static let moveLoadErrorTitle = LocalizedStringResource(
            "sources.move.loadError.title",
            defaultValue: "What moves could not be read.",
            comment: "Title of the Move dialog's load failure"
        )

        static let moveTargetsLoading = LocalizedStringResource(
            "sources.move.targets.loading",
            defaultValue: "Reading your Sources",
            comment: "Loading text where the Move dialog's target field goes, while the Sources list is read"
        )

        static let moveTargetsLoadErrorTitle = LocalizedStringResource(
            "sources.move.targets.loadError.title",
            defaultValue: "Your Sources could not be read.",
            comment: "Title of the Move dialog's failure to read the Sources list, where the target field goes"
        )

        static func moveAssessedAs(_ grade: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.assessedAs",
                defaultValue: "assessed %@",
                comment: "A Source's credibility in the Move dialog's credibility note when it has an assessment; argument is the grade label"
            ), grade)
        }

        static let moveNotAssessed = LocalizedStringResource(
            "sources.move.notAssessed",
            defaultValue: "not assessed",
            comment: "A Source's credibility in the Move dialog's credibility note when it has no assessment"
        )

        static let moveFailedTitle = LocalizedStringResource(
            "sources.move.failed.title",
            defaultValue: "Couldn’t move",
            comment: "Title of the Move dialog's failure callout"
        )

        static func moveLoadErrorMessage(_ reason: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.loadError.message",
                defaultValue: "Nothing was moved. Try reading it again. %@",
                comment: "Message of the Move dialog's load failure; argument is the reason"
            ), reason)
        }

        static func moveFailedMessage(_ reason: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.failed.message",
                defaultValue: "Nothing was moved. %@",
                comment: "Message of the Move dialog's failure callout; argument is the reason"
            ), reason)
        }

        static func moveLeavesEmpty(_ title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.leavesEmpty",
                defaultValue: "“%@” will have no Artifacts left. It is not deleted.",
                comment: "Move dialog note when every Artifact of the Source moves; argument is the Source title"
            ), title)
        }

        static func moveLeavesNoGraph(_ title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.leavesNoGraph",
                defaultValue: "“%@” gets a new empty graph named Default, so it keeps one.",
                comment: "Move dialog note when every graph of the Source moves; argument is the Source title"
            ), title)
        }

        static func moveDoneTitle(target: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.done.title",
                defaultValue: "Moved to “%@”",
                comment: "Toast title after a Move; argument is the target Source title"
            ), target)
        }

        static func moveArtifactLabel(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifact.move.label",
                defaultValue: "Move %@ to another Source",
                comment: "Accessibility label and tooltip of an Artifact row's Move button; argument is the Artifact's name"
            ), name)
        }

        static func moveGraphLabel(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.graph.move.label",
                defaultValue: "Move %@ to another Source",
                comment: "Accessibility label and tooltip of an Evidence graph card's Move button; argument is the graph's name"
            ), name)
        }

        static func moveCredibilityMessage(
            origin: String,
            originGrade: String,
            target: String,
            targetGrade: String,
            weighedAs: String
        ) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.credibility.message",
                defaultValue: "“%1$@” is %2$@; “%3$@” is %4$@. The moved records will be weighed as %5$@, so conclusions that rest on them can change.",
                comment: "Move dialog credibility note; arguments are the old Source title, its grade phrase, the target Source title, its grade phrase (“assessed …” or “not assessed”) and the grade the moved records will be weighed as"
            ), origin, originGrade, target, targetGrade, weighedAs)
        }

        static let moveCredibilityTitle = LocalizedStringResource(
            "sources.move.credibility.title",
            defaultValue: "Credibility changes",
            comment: "Title of the Move dialog's credibility note"
        )

        static func moveDoneBody(artifacts: Int, graphs: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.done.body",
                defaultValue: "%1$lld Artifacts and %2$lld graphs",
                comment: "Toast body after a Move of Artifacts and graphs; arguments are the Artifact count and the graph count"
            ), artifacts, graphs)
        }

        static func moveDoneArtifacts(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.done.artifacts",
                defaultValue: "%lld Artifacts",
                comment: "Toast body after a Move of Artifacts only; argument is the count"
            ), count)
        }

        static func moveDoneGraphs(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.move.done.graphs",
                defaultValue: "%lld graphs",
                comment: "Toast body after a Move of graphs only; argument is the count"
            ), count)
        }

        static let artifactLabelRequired = LocalizedStringResource(
            "sources.page.artifactLabelRequired",
            defaultValue: "Give the artifact a label.",
            comment: "Validation when the Artifact sheet (add or edit) is saved without a label"
        )

        /// Argument is the graph names, already joined for speech.
        static func artifactGraphsSpoken(names: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.artifact.graphsSpoken",
                defaultValue: "Evidence graphs: %@",
                comment: "VoiceOver label of an Artifact row's graph line; argument is the graph names"
            ), names)
        }

        static let artifactOpenFileTip = LocalizedStringResource(
            "sources.page.artifactOpenFileTip",
            defaultValue: "Open file",
            comment: "Tooltip on an artifact preview that opens the file in its default app"
        )

        static let artifactAddFileTip = LocalizedStringResource(
            "sources.page.artifactAddFileTip",
            defaultValue: "Add file",
            comment: "Tooltip on a fileless artifact preview that opens the Artifact sheet at its File field"
        )

        static let pageDropHint = LocalizedStringResource(
            "sources.page.dropHint",
            defaultValue: "Release to add an artifact with this file",
            comment: "Status shown while a file is dragged over the Source page"
        )

        static let pageReadErrorTitle = LocalizedStringResource(
            "sources.page.readErrorTitle",
            defaultValue: "This Source could not be read",
            comment: "Title of the retry notice when a Source page could not be read or re-read"
        )

        /// Pencil on an Artifact row. Argument is the ART- ref.
        static func editArtifactLabel(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.editArtifactLabel",
                defaultValue: "Edit %@",
                comment: "Tooltip and VoiceOver label for the pencil on an Artifact row, and the Artifact sheet title; argument is the ART- ref"
            ), ref)
        }

        static let saveArtifact = LocalizedStringResource(
            "sources.page.saveArtifact",
            defaultValue: "Save artifact",
            comment: "Button to save edited Artifact label and description"
        )

        static let artifactCopyDetailsLabel = LocalizedStringResource(
            "sources.page.artifactCopyDetailsLabel",
            defaultValue: "Artifact metadata",
            comment: "Label of the Artifact metadata section of the Artifact sheet"
        )

        static func metadataDetailsMore(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataDetailsMore",
                defaultValue: "+%lld more",
                comment: "Button on an Artifact or Evidence graph row after its first metadata values; argument is how many more it holds"
            ), count)
        }

        static func metadataDetailsMoreLabel(count: Int, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.metadataDetailsMoreLabel",
                defaultValue: "%#@details@ of %2$@",
                comment: "VoiceOver label of the more button on an Artifact or Evidence graph row; %1$lld is how many more, %2$@ is the ART- or GPH- ref"
            ), count, ref)
        }

        static let artifactFileNotAttachedTitle = LocalizedStringResource(
            "sources.page.artifactSheet.fileNotAttachedTitle",
            defaultValue: "The file wasn\u{2019}t attached",
            comment: "Callout title on the Artifact sheet when its file did not attach for a reason other than the file being refused: the artifact was written (add), or the artifact was saved (edit)"
        )

        static func artifactFileNotAttachedBody(_ error: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.artifactSheet.fileNotAttachedBody",
                defaultValue: "The artifact was added without it. %@ Choose Add artifact to try the file again.",
                comment: "Callout message on the Artifact sheet when the artifact was made but its file failed to attach; argument is the engine's error message"
            ), error)
        }

        static func artifactFileNotAttachedEditBody(_ error: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.artifactSheet.fileNotAttachedEditBody",
                defaultValue: "%@ Choose Save artifact to try the file again.",
                comment: "Callout message on the Artifact sheet in edit mode when the file failed to attach; argument is the engine's error message"
            ), error)
        }

        static func artifactFileNotAttachedEditSavedBody(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.artifactSheet.fileNotAttachedEditSavedBody",
                defaultValue: "Your changes to the artifact were saved without %@. Choose Add file on it to add the file.",
                comment: "Toast message when an Artifact edit saved and its reply was lost, so the chosen file was not attached; argument is the file's name"
            ), name)
        }

        static let artifactFileKeptHint = LocalizedStringResource(
            "sources.page.artifactSheet.fileKeptHint",
            defaultValue: "Once this artifact has a file it keeps it — a better scan becomes a new artifact.",
            comment: "Hint under the read-only File field of the Artifact sheet in edit mode"
        )

        static func artifactFileNotAttachedSavedBody(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.artifactSheet.fileNotAttachedSavedBody",
                defaultValue: "The artifact was added without %@. Choose Add file on it to add the file.",
                comment: "Toast message when an Artifact was added and the reply was lost, so the chosen file was not attached; argument is the file's name"
            ), name)
        }

        static let metadataFinishOpenField = LocalizedStringResource(
            "sources.page.metadataFinishOpenField",
            defaultValue: "Finish the open field first: save its value or clear it.",
            comment: "Callout on any form that holds a draft metadata board when Save is pressed while a field holds text not yet confirmed"
        )

        /// VoiceOver label for an artifact preview that has a file. Argument is the file name.
        static func openArtifactFile(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.openArtifactFile",
                defaultValue: "Open %@ in its default app",
                comment: "VoiceOver label for an artifact preview; argument is the file name"
            ), name)
        }

        /// VoiceOver label for a fileless artifact preview. Argument is the ART- ref.
        static func addFileToArtifact(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "sources.page.addFileToArtifact",
                defaultValue: "Add a file to %@",
                comment: "VoiceOver label for a fileless artifact preview; argument is the ART- ref"
            ), ref)
        }

        static let notesHeading = LocalizedStringResource(
            "sources.page.notesHeading",
            defaultValue: "Notes",
            comment: "Heading for the Notes stream on the Source page"
        )

        static let notesEmptyTitle = LocalizedStringResource(
            "sources.page.notesEmptyTitle",
            defaultValue: "No notes yet",
            comment: "Empty-state title when a Source has no notes"
        )

        static let notesEmptyMessage = LocalizedStringResource(
            "sources.page.notesEmptyMessage",
            defaultValue: "Record what the record itself cannot say — legibility, gaps in the film, what to order on the next visit.",
            comment: "Empty-state body under Notes"
        )

        static let notePlaceholder = LocalizedStringResource(
            "sources.page.notePlaceholder",
            defaultValue: "Add a note about this source",
            comment: "Placeholder for the new-note composer"
        )

        /// Composer byline beside the draft field (`Jake Robins · now`).
        static func noteComposerAttribution(displayName: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.noteComposerAttribution",
                defaultValue: "%@ · now",
                comment: "Note composer byline; argument is the session display name"
            ), displayName)
        }

        static let addNote = LocalizedStringResource(
            "sources.page.addNote",
            defaultValue: "Add note",
            comment: "Button to save a new Source note"
        )

        static let editNote = LocalizedStringResource(
            "sources.page.editNote",
            defaultValue: "Edit note",
            comment: "Accessibility label for pencil to edit a Source note"
        )

        static let saveNote = LocalizedStringResource(
            "sources.page.saveNote",
            defaultValue: "Save note",
            comment: "Button to commit an edited Source note"
        )

        static let noteBodyRequired = LocalizedStringResource(
            "sources.page.noteBodyRequired",
            defaultValue: "A note needs some text.",
            comment: "Validation when saving an empty Source note body"
        )

        static let noteEditRefused = LocalizedStringResource(
            "sources.page.noteEditRefused",
            defaultValue: "Save or cancel the open note edit first.",
            comment: "Announced when Edit on a note is refused because another note's edit is open with unsaved text or saving"
        )

        static let deleteNote = LocalizedStringResource(
            "sources.page.deleteNote",
            defaultValue: "Delete note",
            comment: "Accessibility label for deleting a Source note"
        )

        static let addArtifactDialogTitle = LocalizedStringResource(
            "sources.page.addArtifactDialogTitle",
            defaultValue: "Add artifact",
            comment: "Title of the Artifact sheet in add mode"
        )

        static let addArtifactConfirm = LocalizedStringResource(
            "sources.page.addArtifactConfirm",
            defaultValue: "Add artifact",
            comment: "Confirm button on the Artifact sheet in add mode"
        )

        static let optionalFile = LocalizedStringResource(
            "sources.page.optionalFile",
            defaultValue: "File",
            comment: "Label for the file field in the Artifact sheet"
        )

        static let chooseFile = LocalizedStringResource(
            "sources.page.chooseFile",
            defaultValue: "Choose file…",
            comment: "Button to pick a file in the Artifact sheet"
        )

        static let clearFile = LocalizedStringResource(
            "sources.page.clearFile",
            defaultValue: "Remove",
            comment: "Clear a chosen file in the Artifact sheet before Save"
        )

        static let filePickPrompt = LocalizedStringResource(
            "sources.page.filePickPrompt",
            defaultValue: "Choose",
            comment: "NSOpenPanel confirm button for Artifact file pick"
        )

        static let filePickMessage = LocalizedStringResource(
            "sources.page.filePickMessage",
            defaultValue: "Choose a file to attach to this artifact. Provenencia copies it into the project.",
            comment: "NSOpenPanel message for Artifact file pick"
        )

        static let ingestAllowedTypesCaption = LocalizedStringResource(
            "sources.page.ingestAllowedTypesCaption",
            defaultValue: "Images, PDF, Word, text (CSV, Markdown), audio, or video · 512 MB maximum",
            comment: "Always-visible caption under the ingest file drop row"
        )

        static let ingestDropIdleCreate = LocalizedStringResource(
            "sources.page.ingestDropIdleCreate",
            defaultValue: "Drop a file here, or skip — the artifact stays physical-only",
            comment: "Idle drop hint in the Artifact sheet in add mode when no file is chosen"
        )

        static let ingestDropIdleAttach = LocalizedStringResource(
            "sources.page.ingestDropIdleAttach",
            defaultValue: "Drop a file here, or choose one",
            comment: "Idle drop hint in the Artifact sheet in edit mode when no file is chosen"
        )

        static let ingestDropActive = LocalizedStringResource(
            "sources.page.ingestDropActive",
            defaultValue: "Drop to attach",
            comment: "Drop-target active hint while dragging a file over the ingest row"
        )

        static let fileOpenMissing = LocalizedStringResource(
            "sources.page.fileOpenMissing",
            defaultValue: "That file is missing from the project folder.",
            comment: "Error when Open cannot find the object on disk"
        )

        static let pageFormType = LocalizedStringResource(
            "sources.page.formType",
            defaultValue: "Type",
            comment: "Source type field on the Source page"
        )

        static func toastArtifactCreatedTitle(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastArtifactCreatedTitle",
                defaultValue: "%@",
                comment: "Toast title after creating an Artifact; argument is ART- ref"
            ), ref)
        }

        static let toastArtifactCreatedFileless = L10n.string(LocalizedStringResource(
            "sources.page.toastArtifactCreatedFileless",
            defaultValue: "Created with no file yet — physical only.",
            comment: "Toast body after creating a fileless Artifact"
        ))

        static let toastArtifactCreatedWithFile = L10n.string(LocalizedStringResource(
            "sources.page.toastArtifactCreatedWithFile",
            defaultValue: "Created and the file was ingested.",
            comment: "Toast body after creating an Artifact with a file"
        ))

        static let toastFileAttachedTitle = L10n.string(LocalizedStringResource(
            "sources.page.toastFileAttachedTitle",
            defaultValue: "File attached",
            comment: "Toast title after the Artifact sheet attached a file to an existing artifact"
        ))

        static func toastFileAttachedBody(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastFileAttachedBody",
                defaultValue: "%@ was ingested into the project.",
                comment: "Toast body after the Artifact sheet attached a file; argument is original filename"
            ), name)
        }

        static let toastNoPreviewTitle = L10n.string(LocalizedStringResource(
            "sources.page.toastNoPreviewTitle",
            defaultValue: "No preview for this file",
            comment: "Warning toast title after attaching an image file whose thumbnail could not be made"
        ))

        static func toastNoPreviewBody(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastNoPreviewBody",
                defaultValue: "%@ is attached, but no thumbnail could be made from it. The image may be damaged, cut off, or too large.",
                comment: "Warning toast body after attaching an image file whose thumbnail could not be made; argument is original filename"
            ), name)
        }

        static let coverBadge = LocalizedStringResource(
            "sources.page.coverBadge",
            defaultValue: "Cover",
            comment: "Badge on the Artifact currently used as the Source thumbnail"
        )

        static let useAsThumbnail = LocalizedStringResource(
            "sources.page.useAsThumbnail",
            defaultValue: "Set cover",
            comment: "Button and row menu item that pins an Artifact as the Source cover"
        )

        static let thumbnailMenuTitle = LocalizedStringResource(
            "sources.page.thumbnailMenuTitle",
            defaultValue: "Source thumbnail",
            comment: "Context menu title on the Source identity cover"
        )

        static let thumbnailImageLabel = LocalizedStringResource(
            "sources.page.thumbnailImageLabel",
            defaultValue: "Source cover",
            comment: "Accessibility label of the Source identity cover thumbnail while it shows an Artifact image"
        )

        static let thumbnailMenuHint = LocalizedStringResource(
            "sources.page.thumbnailMenuHint",
            defaultValue: "Right-click for thumbnail options",
            comment: "Hover tooltip on the Source identity cover thumbnail"
        )

        static let thumbnailRevertToDefault = LocalizedStringResource(
            "sources.page.thumbnailRevertToDefault",
            defaultValue: "Revert to default",
            comment: "Context menu action to use the Source type icon as cover"
        )

        static let thumbnailDefaultInUse = LocalizedStringResource(
            "sources.page.thumbnailDefaultInUse",
            defaultValue: "Default icon is in use",
            comment: "Disabled context menu item when the type icon is already the cover"
        )

        static let toastThumbnailUpdatedTitle = L10n.string(LocalizedStringResource(
            "sources.page.toastThumbnailUpdatedTitle",
            defaultValue: "Thumbnail updated",
            comment: "Toast title after changing Source cover"
        ))

        static func toastThumbnailUpdatedArtifactBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sources.page.toastThumbnailUpdatedArtifactBody",
                defaultValue: "Using %@ as the Source thumbnail.",
                comment: "Toast body after pinning an Artifact; argument is ART- ref"
            ), ref)
        }

        static let toastThumbnailUpdatedTypeIconBody = L10n.string(LocalizedStringResource(
            "sources.page.toastThumbnailUpdatedTypeIconBody",
            defaultValue: "Using the Source type icon as the thumbnail.",
            comment: "Toast body after reverting cover to the type icon"
        ))
    }

    enum Metadata {
        static let description = LocalizedStringResource(
            "metadata.list.description",
            defaultValue: "The metadata a source can carry in this project. Provenencia seeds the common fields; you add the ones your records actually use.",
            comment: "Explanatory copy under the Metadata page title"
        )

        static func countLine(total: Int, seeded: Int, user: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.list.countLine",
                defaultValue: "%1$lld fields · %2$lld seeded · %3$lld yours",
                comment: "Metadata count summary; arguments are total, seeded (provenencia), and user field counts"
            ), total, seeded, user)
        }

        static func countLineWithPlugin(total: Int, seeded: Int, user: Int, plugin: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.list.countLineWithPlugin",
                defaultValue: "%1$lld fields · %2$lld seeded · %3$lld yours · %4$lld plugin",
                comment: "Metadata count summary including plugin-origin fields; arguments are total, seeded, user, and plugin field counts"
            ), total, seeded, user, plugin)
        }

        static let addField = LocalizedStringResource(
            "metadata.list.addField",
            defaultValue: "Add field",
            comment: "Button: add a new Metadata field (toolbar, empty state, and add-form submit)"
        )

        static let columnLabel = LocalizedStringResource(
            "metadata.list.columnLabel",
            defaultValue: "Label",
            comment: "Metadata list column header: label"
        )

        static let columnKey = LocalizedStringResource(
            "metadata.list.columnKey",
            defaultValue: "Key",
            comment: "Metadata list column header: key"
        )

        static let columnDataType = LocalizedStringResource(
            "metadata.list.columnDataType",
            defaultValue: "Data type",
            comment: "Metadata list column header: data type"
        )

        static let dataTypeText = LocalizedStringResource(
            "metadata.dataType.text",
            defaultValue: "text",
            comment: "Metadata field data type badge/option: text"
        )

        static let dataTypeDate = LocalizedStringResource(
            "metadata.dataType.date",
            defaultValue: "date",
            comment: "Metadata field data type badge/option: date"
        )

        static let dataTypeUrl = LocalizedStringResource(
            "metadata.dataType.url",
            defaultValue: "url",
            comment: "Metadata field data type badge/option: url"
        )

        static let deleteField = LocalizedStringResource(
            "metadata.delete.action",
            defaultValue: "Delete field",
            comment: "Tooltip on the Metadata inspector trash"
        )

        static func deleteFieldAccessibility(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.delete.accessibility",
                defaultValue: "Delete field %@",
                comment: "VoiceOver for Metadata trash; argument is the field label"
            ), label)
        }

        static let toastDeletedTitle = LocalizedStringResource(
            "metadata.toast.deletedTitle",
            defaultValue: "Field deleted",
            comment: "Toast title after a metadata field is deleted"
        )

        static func toastDeletedBody(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.toast.deletedBody",
                defaultValue: "%@ is no longer in this project's vocabulary.",
                comment: "Toast body after a metadata field is deleted; argument is the field label"
            ), label)
        }

        static let emptyProjectTitle = LocalizedStringResource(
            "metadata.emptyProject.title",
            defaultValue: "No metadata fields yet",
            comment: "Title of the empty state when the project has zero metadata fields"
        )

        static let emptyProjectBody = LocalizedStringResource(
            "metadata.emptyProject.body",
            defaultValue: "This project has no metadata vocabulary. Add the fields your records actually carry — a certificate number, a photographer, an album code.",
            comment: "Body of the empty state when the project has zero metadata fields"
        )

        static func resultLine(shown: Int, total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.list.resultLineAll",
                defaultValue: "%lld fields",
                comment: "Footer result count for the Metadata list; argument is the total"
            ), total)
        }

        static let detailEyebrowField = LocalizedStringResource(
            "metadata.detail.eyebrowField",
            defaultValue: "Field",
            comment: "Eyebrow label above an existing field's detail panel"
        )

        static let detailEyebrowNewField = LocalizedStringResource(
            "metadata.detail.eyebrowNewField",
            defaultValue: "New field",
            comment: "Eyebrow label above the add-field panel"
        )

        static let keyHintAdd = LocalizedStringResource(
            "metadata.detail.keyHintAdd",
            defaultValue: "Provenencia mints the key from the label when the field is added",
            comment: "Hint under the live key preview while adding a field"
        )

        static let keyHintEdit = LocalizedStringResource(
            "metadata.detail.keyHintEdit",
            defaultValue: "The key is minted once from the label and never changes — renaming the field keeps existing sources attached",
            comment: "Hint under the key on an existing field's detail panel"
        )

        static func lockedNotePlugin(pluginID: String) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.detail.lockedNotePlugin",
                defaultValue: "Supplied by the %@ plugin. The plugin owns this definition — Provenencia will not edit it.",
                comment: "Callout explaining why a plugin-origin field can't be edited; argument is the plugin id"
            ), pluginID)
        }

        static let dataTypeSectionLabel = LocalizedStringResource(
            "metadata.detail.dataTypeSectionLabel",
            defaultValue: "Data type",
            comment: "Section label above the read-only data type line on a locked field's detail"
        )

        static let descriptionSectionLabel = LocalizedStringResource(
            "metadata.detail.descriptionSectionLabel",
            defaultValue: "Description",
            comment: "Section label above the read-only description on a locked field's detail"
        )

        static let unknownTextSectionLabel = LocalizedStringResource(
            "metadata.detail.unknownTextSectionLabel",
            defaultValue: "Unknown text",
            comment: "Section label above the read-only unknown text on a locked field's detail"
        )

        static let panelEmptyTitle = LocalizedStringResource(
            "metadata.detail.panelEmptyTitle",
            defaultValue: "No field selected",
            comment: "Title of the empty state shown in the detail panel before any field is selected"
        )

        static let panelEmptyBody = LocalizedStringResource(
            "metadata.detail.panelEmptyBody",
            defaultValue: "Select a field to read or edit its definition. Fields supplied by a plugin are read-only; the rest of this project's vocabulary stays editable.",
            comment: "Body of the empty state shown in the detail panel before any field is selected"
        )

        static let formLabel = LocalizedStringResource(
            "metadata.form.label",
            defaultValue: "Label",
            comment: "Add/edit form field: label"
        )

        static let formLabelPlaceholder = LocalizedStringResource(
            "metadata.form.labelPlaceholder",
            defaultValue: "Grandma’s album code",
            comment: "Placeholder text for the add-field label input"
        )

        static let formDataType = LocalizedStringResource(
            "metadata.form.dataType",
            defaultValue: "Data type",
            comment: "Add/edit form field: data type picker"
        )

        static let formDataTypeHint = LocalizedStringResource(
            "metadata.form.dataTypeHint",
            defaultValue: "Text or url — chosen at create and immutable afterward",
            comment: "Hint under the data type picker on add"
        )

        static let formDataTypeImmutableHint = LocalizedStringResource(
            "metadata.form.dataTypeImmutableHint",
            defaultValue: "Data type is fixed when the field is created so existing values stay valid.",
            comment: "Hint under the read-only data type on edit"
        )

        static let formDescription = LocalizedStringResource(
            "metadata.form.description",
            defaultValue: "Description",
            comment: "Add/edit form field: description"
        )

        static let formDescriptionHint = LocalizedStringResource(
            "metadata.form.descriptionHint",
            defaultValue: "What a researcher should put in this field, in your own words",
            comment: "Hint under the description field"
        )

        static let formDescriptionPlaceholder = LocalizedStringResource(
            "metadata.form.descriptionPlaceholder",
            defaultValue: "Pencil code on the back of prints from the album",
            comment: "Placeholder text for the add-field description input"
        )

        static let formUnknownText = LocalizedStringResource(
            "metadata.form.unknownText",
            defaultValue: "Unknown text",
            comment: "Add/edit form field: the text a citation prints for a value marked unknown"
        )

        static let formUnknownTextHint = LocalizedStringResource(
            "metadata.form.unknownTextHint",
            defaultValue: "What a citation prints when a value is marked unknown, like n.p. Empty prints nothing.",
            comment: "Hint under the unknown text field"
        )

        static let formUnknownTextPlaceholder = LocalizedStringResource(
            "metadata.form.unknownTextPlaceholder",
            defaultValue: "not stated",
            comment: "Placeholder text for the add-field unknown text input"
        )

        static let errorLabelRequired = LocalizedStringResource(
            "metadata.form.errorLabelRequired",
            defaultValue: "A label is required — it is how the field reads on a source.",
            comment: "Inline validation error when the label is blank"
        )

        static let errorUnslugifiable = LocalizedStringResource(
            "metadata.form.errorUnslugifiable",
            defaultValue: "That label cannot be turned into a key. Use at least one letter or number.",
            comment: "Inline validation error when the label has no letters or digits to slug"
        )

        static let saveSaving = LocalizedStringResource(
            "metadata.form.saveSaving",
            defaultValue: "Saving",
            comment: "Primary button label while a Metadata field add/edit is in flight"
        )

        static let saveChanges = LocalizedStringResource(
            "metadata.form.saveChanges",
            defaultValue: "Save changes",
            comment: "Primary button label for committing an edit to an existing field"
        )

        static let cancel = LocalizedStringResource(
            "metadata.form.cancel",
            defaultValue: "Cancel",
            comment: "Secondary button label that dismisses the add-field form"
        )

        static let revert = LocalizedStringResource(
            "metadata.form.revert",
            defaultValue: "Revert",
            comment: "Secondary button label that discards unsaved edits to an existing field"
        )

        static let toastAddedTitle = LocalizedStringResource(
            "metadata.toast.addedTitle",
            defaultValue: "Field added",
            comment: "Success toast title after creating a Metadata field"
        )

        static func toastAddedBody(label: String, key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.toast.addedBody",
                defaultValue: "%1$@ is in this project’s vocabulary as %2$@.",
                comment: "Success toast body after creating a Metadata field; arguments are label then minted key"
            ), label, key)
        }

        static let toastUpdatedTitle = LocalizedStringResource(
            "metadata.toast.updatedTitle",
            defaultValue: "Field updated",
            comment: "Success toast title after editing a Metadata field"
        )

        static let unsavedChanges = LocalizedStringResource(
            "metadata.unsaved.changes",
            defaultValue: "the changes to this metadata field",
            comment: "Names the unsaved edits of a Metadata field, mid-sentence, in the Discard changes confirm"
        )

        static let addFieldRefused = LocalizedStringResource(
            "metadata.form.addFieldRefused",
            defaultValue: "Save or revert the changes to this field first.",
            comment: "Announced when Add field is refused because the open field has unsaved changes or is saving"
        )

        static let unsavedNewField = LocalizedStringResource(
            "metadata.unsaved.newField",
            defaultValue: "the new metadata field",
            comment: "Names the unsaved add form of the Metadata page, mid-sentence, in the Discard changes confirm"
        )

        static func toastUpdatedBody(label: String, key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "metadata.toast.updatedBody",
                defaultValue: "%1$@ — the key stays %2$@.",
                comment: "Success toast body after editing a Metadata field; arguments are label then key"
            ), label, key)
        }
    }

    enum Properties {
        static let description = LocalizedStringResource(
            "properties.list.description",
            defaultValue: "The properties a subject can carry, and which of the seven subject types carry them.",
            comment: "Explanatory copy under the Properties page title"
        )
        static let allProperties = LocalizedStringResource(
            "properties.strip.all",
            defaultValue: "All properties",
            comment: "Type strip card that clears the subject-type filter"
        )
        static let bridgeRole = LocalizedStringResource(
            "properties.strip.bridge",
            defaultValue: "bridge",
            comment: "Micro-label on bridge subject-type strip cards; rendered uppercase (BRIDGE)"
        )
        static let typeStripAccessibility = LocalizedStringResource(
            "properties.strip.accessibility",
            defaultValue: "Subject types",
            comment: "Accessibility label for the type strip pressed-button group"
        )
        static func stripFieldCount(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.strip.fieldCount",
                defaultValue: "%lld fields",
                comment: "Type strip count under a subject type; argument is binding count"
            ), count)
        }
        static let searchPlaceholder = LocalizedStringResource(
            "properties.search.placeholder",
            defaultValue: "Search properties",
            comment: "List-card search field placeholder on Properties"
        )
        static let originUserShort = LocalizedStringResource(
            "properties.table.originUser",
            defaultValue: "user",
            comment: "Table origin column for researcher-created properties"
        )
        static let originSeededShort = LocalizedStringResource(
            "properties.table.originSeeded",
            defaultValue: "seeded",
            comment: "Table origin column for Provenencia-seeded properties"
        )
        static let valueTypeText = LocalizedStringResource(
            "properties.valueType.text",
            defaultValue: "Text",
            comment: "Property value type label: text"
        )
        static let valueTypeInteger = LocalizedStringResource(
            "properties.valueType.integer",
            defaultValue: "Integer",
            comment: "Property value type label: integer"
        )
        static let valueTypeBoolean = LocalizedStringResource(
            "properties.valueType.boolean",
            defaultValue: "Yes / no",
            comment: "Property value type label: boolean (a yes/no fact)"
        )
        static let valueBooleanYes = LocalizedStringResource(
            "properties.value.booleanYes",
            defaultValue: "Yes",
            comment: "A boolean Property value that is true"
        )
        static let valueBooleanNo = LocalizedStringResource(
            "properties.value.booleanNo",
            defaultValue: "No",
            comment: "A boolean Property value that is false"
        )
        static let valueTypeDate = LocalizedStringResource(
            "properties.valueType.date",
            defaultValue: "Date",
            comment: "Property value type label: date"
        )
        static let valueTypeName = LocalizedStringResource(
            "properties.valueType.name",
            defaultValue: "Name",
            comment: "Property value type label: name"
        )
        static let valueTypeSubject = LocalizedStringResource(
            "properties.valueType.subject",
            defaultValue: "Subject",
            comment: "Property value type label: subject"
        )
        static let valueTypeDepiction = LocalizedStringResource(
            "properties.valueType.depiction",
            defaultValue: "Depiction",
            comment: "Property value type label: depiction (registry-only)"
        )
        static let valueTypeTerm = LocalizedStringResource(
            "properties.valueType.term",
            defaultValue: "Term",
            comment: "Property value type label: term (registry-only)"
        )
        static let columnOn = LocalizedStringResource(
            "properties.table.columnOn",
            defaultValue: "On",
            comment: "Properties table column: binding toggle for the focused type"
        )
        static let columnProperty = LocalizedStringResource(
            "properties.table.columnProperty",
            defaultValue: "Property",
            comment: "Properties table column: property label"
        )
        static let columnValueType = LocalizedStringResource(
            "properties.table.columnValueType",
            defaultValue: "Value type",
            comment: "Properties table column: value type"
        )
        static let columnOrigin = LocalizedStringResource(
            "properties.table.columnOrigin",
            defaultValue: "Origin",
            comment: "Properties table column: origin"
        )
        static let columnBoundTo = LocalizedStringResource(
            "properties.table.columnBoundTo",
            defaultValue: "Bound to",
            comment: "Properties table column: bound subject types"
        )
        static func boundOverflow(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.table.boundOverflow",
                defaultValue: "+%lld",
                comment: "Overflow when more than three Bound-to chips; argument is remaining count"
            ), count)
        }
        static func rowBoundAnnouncement(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.table.rowBoundAnnouncement",
                defaultValue: "bound to %lld types",
                comment: "VoiceOver fragment for how many types a property is bound to"
            ), count)
        }
        static func rowAccessibility(label: String, key: String, valueType: String, origin: String, bound: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.table.rowAccessibility",
                defaultValue: "%1$@, %2$@, %3$@, %4$@, %5$@",
                comment: "VoiceOver label of a Properties table row; 1 = label, 2 = key (tells Properties that share a label apart), 3 = value type, 4 = origin, 5 = how many types it is bound to"
            ), label, key, valueType, origin, bound)
        }
        static func noMatchTitle(query: String, typeLabel: String?) -> String {
            guard let typeLabel else {
                return L10n.format(LocalizedStringResource(
                    "properties.table.emptySearchTitleQuery",
                    defaultValue: "No property matches “%@”",
                    comment: "Empty table title when search matches nothing; argument is the query"
                ), query)
            }
            return L10n.format(LocalizedStringResource(
                "properties.table.noMatchOnTypeTitle",
                defaultValue: "No property on %1$@ matches “%2$@”",
                comment: "Title of the Properties empty state when the search matches none of the selected subject type's Properties; argument 1 is the type's label, argument 2 the query"
            ), typeLabel, query)
        }
        static let noMatchMessage = LocalizedStringResource(
            "properties.table.noMatchMessage",
            defaultValue: "Try another word, or clear the search.",
            comment: "Message of the Properties empty state when the search matches no Property"
        )
        static let clearSearch = LocalizedStringResource(
            "properties.table.clearSearch",
            defaultValue: "Clear search",
            comment: "Button in the Properties empty state: empty the search field"
        )
        static func emptyTypeTitle(typeLabel: String) -> String {
            L10n.format(LocalizedStringResource(
                "properties.table.emptyTypeTitle",
                defaultValue: "No properties on %@",
                comment: "Title of the Properties empty state when the selected subject type has no Properties; argument is the type's label"
            ), typeLabel)
        }
        static let emptyTypeMessage = LocalizedStringResource(
            "properties.table.emptyTypeMessage",
            defaultValue: "Add one with the field above.",
            comment: "Message of the Properties empty state for a type with no Properties; the field above is the Add a property combo box"
        )
        static let newProperty = LocalizedStringResource(
            "properties.toolbar.newProperty",
            defaultValue: "New property",
            comment: "Toolbar button to open create Property sheet"
        )
        static func addPropertyPlaceholder(typeLabel: String) -> String {
            L10n.format(LocalizedStringResource(
                "properties.toolbar.addPropertyPlaceholder",
                defaultValue: "Add a property to %@",
                comment: "ComboBox placeholder when a subject type is focused; argument is type label"
            ), typeLabel)
        }
        static let addPropertyEmpty = LocalizedStringResource(
            "properties.toolbar.addPropertyEmpty",
            defaultValue: "No unbound property matches that name",
            comment: "ComboBox empty state when binding an existing property to the focused type"
        )
        static let inspectorAccessibility = LocalizedStringResource(
            "properties.inspector.accessibility",
            defaultValue: "Property inspector",
            comment: "Accessibility label for the property inspector card"
        )
        static let inspectorEmpty = LocalizedStringResource(
            "properties.inspector.empty",
            defaultValue: "Select a property to see its description and bindings.",
            comment: "Inspector empty state"
        )
        static let inspectorValueType = LocalizedStringResource(
            "properties.inspector.valueType",
            defaultValue: "Value type",
            comment: "Inspector meta label: value type"
        )
        static let valueTypeImmutable = LocalizedStringResource(
            "properties.inspector.valueTypeImmutable",
            defaultValue: "Cannot be changed once the property exists",
            comment: "The lock's spoken label and tooltip beside value type in the inspector"
        )
        static let holds = LocalizedStringResource(
            "properties.inspector.holds",
            defaultValue: "Holds",
            comment: "Inspector and create-form label for property cardinality"
        )
        static let holdsOne = LocalizedStringResource(
            "properties.inspector.holdsOne",
            defaultValue: "One value",
            comment: "Cardinality choice: the engine narrows records to one value"
        )
        static let holdsOneDescription = LocalizedStringResource(
            "properties.inspector.holdsOneDescription",
            defaultValue: "Records are narrowed to one value, or shown as mixed",
            comment: "Explanation under the one-value cardinality choice"
        )
        static let holdsSeveral = LocalizedStringResource(
            "properties.inspector.holdsSeveral",
            defaultValue: "Several values",
            comment: "Cardinality choice: every distinct surviving value is kept"
        )
        static let holdsSeveralDescription = LocalizedStringResource(
            "properties.inspector.holdsSeveralDescription",
            defaultValue: "Every distinct value is kept; spellings still merge",
            comment: "Explanation under the several-values cardinality choice"
        )
        static let holdsEventsHint = LocalizedStringResource(
            "properties.inspector.holdsEventsHint",
            defaultValue: "Facts that change over time usually belong in events, like a residence, or in memberships, like a job",
            comment: "Standing hint under Holds, and the create-form field hint"
        )
        static func holdsReconciled(label: String) -> String {
            L10n.format(LocalizedStringResource(
                "properties.inspector.holdsReconciled",
                defaultValue: "Every Person, Event and Place carrying %@ is reconciled again; no values are deleted",
                comment: "Hint after a cardinality change until another property is selected; argument is the property label"
            ), label)
        }
        static let holdsLocked = LocalizedStringResource(
            "properties.inspector.holdsLocked",
            defaultValue: "Set by Provenencia",
            comment: "The lock's spoken label and tooltip beside a seeded property's Holds value"
        )
        static func holdsSingleOnly(typeLabel: String) -> String {
            L10n.format(LocalizedStringResource(
                "properties.inspector.holdsSingleOnly",
                defaultValue: "%@ Properties hold one value",
                comment: "Why Holds is locked for a single-only value type; argument is the type's label, such as Yes / no"
            ), typeLabel)
        }
        static func holdsGroup(label: String) -> String {
            L10n.format(LocalizedStringResource(
                "properties.inspector.holdsGroup",
                defaultValue: "%@ holds",
                comment: "Accessibility label for the Holds radio group; argument is the property label"
            ), label)
        }
        static let inspectorOrigin = LocalizedStringResource(
            "properties.inspector.origin",
            defaultValue: "Origin",
            comment: "Inspector meta label: origin"
        )
        static let inspectorOriginUser = LocalizedStringResource(
            "properties.inspector.originUser",
            defaultValue: "User — you created this",
            comment: "Inspector origin line for researcher-created properties"
        )
        static let inspectorUsedOn = LocalizedStringResource(
            "properties.inspector.usedOn",
            defaultValue: "In use by",
            comment: "Inspector label beside the count of Observations and terms using the Property"
        )
        static func usedOnCount(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.inspector.usedOnCount",
                defaultValue: "%lld observations and terms",
                comment: "Inspector count of Observations and terms using the Property; argument is UsedBy"
            ), count)
        }
        static let bindingsSection = LocalizedStringResource(
            "properties.inspector.bindings",
            defaultValue: "Bound to",
            comment: "Inspector section label for bindings list"
        )
        static let bindingsAccessibility = LocalizedStringResource(
            "properties.inspector.bindingsAccessibility",
            defaultValue: "Subject type bindings",
            comment: "Accessibility label for the Bound-to checkbox list"
        )
        static func bindCount(bound: Int, total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.inspector.bindCount",
                defaultValue: "%1$lld of %2$lld",
                comment: "Inspector bound-type count beside Bound to; bound, then total types"
            ), bound, total)
        }
        static let termNote = LocalizedStringResource(
            "properties.inspector.termNote",
            defaultValue: "Values come from the product vocabulary. You choose one when citing this property.",
            comment: "Inspector note for term-typed seeded properties"
        )
        static let deleteProperty = LocalizedStringResource(
            "properties.delete.action",
            defaultValue: "Delete property",
            comment: "Tooltip on the Properties inspector trash"
        )
        static func deletePropertyAccessibility(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.delete.accessibility",
                defaultValue: "Delete property %@",
                comment: "VoiceOver for Properties trash; argument is the property label"
            ), label)
        }
        static let editAction = LocalizedStringResource(
            "properties.edit.action",
            defaultValue: "Edit label and description",
            comment: "Tooltip on the Properties inspector pencil"
        )
        static let editSave = LocalizedStringResource(
            "properties.edit.save",
            defaultValue: "Save",
            comment: "Save tooltip for in-place property label/description edit"
        )
        static let editCancel = LocalizedStringResource(
            "properties.edit.cancel",
            defaultValue: "Cancel editing",
            comment: "Cancel tooltip for in-place property label/description edit"
        )
        static func editKeyStays(key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.edit.keyStays",
                defaultValue: "The key stays %@ — Observations already cite it",
                comment: "Lock line under the label input while editing; argument is the property key"
            ), key)
        }
        static let editDescriptionPlaceholder = LocalizedStringResource(
            "properties.edit.descriptionPlaceholder",
            defaultValue: "Say what this property records",
            comment: "Placeholder for the in-place property description textarea"
        )
        static func lockedBindingReason(typeLabel: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.inspector.lockedBinding",
                defaultValue: "The Interpretation subject registry requires this property on %@. The binding cannot be removed.",
                comment: "Callout when activating a locked binding; argument is subject type label"
            ), typeLabel)
        }
        static let bindingBound = LocalizedStringResource(
            "properties.inspector.bindingBound",
            defaultValue: "Bound",
            comment: "Accessibility label for an active unbound-able binding"
        )
        static let bindingNotBound = LocalizedStringResource(
            "properties.inspector.bindingNotBound",
            defaultValue: "not bound",
            comment: "Accessibility label for an inactive binding checkbox"
        )
        static let bindingRegistry = LocalizedStringResource(
            "properties.inspector.bindingRegistry",
            defaultValue: "registry",
            comment: "Micro-label beside a locked Bound-to row (registry-held)"
        )
        static let createTitle = LocalizedStringResource(
            "properties.create.title",
            defaultValue: "New property",
            comment: "Create property sheet title"
        )
        static let createOriginNote = LocalizedStringResource(
            "properties.create.originNote",
            defaultValue: "Origin is recorded as user — seeded properties come from Provenencia",
            comment: "Create property sheet note about origin"
        )
        static let createBindSection = LocalizedStringResource(
            "properties.create.bindSection",
            defaultValue: "Bind to subject types",
            comment: "Create property sheet: bind checklist section"
        )
        static let createLabel = LocalizedStringResource(
            "properties.create.label",
            defaultValue: "Label",
            comment: "Create property form: label field"
        )
        static let createLabelHint = LocalizedStringResource(
            "properties.create.labelHint",
            defaultValue: "What a researcher sees on the subject",
            comment: "Hint under create property label"
        )
        static let createLabelPlaceholder = LocalizedStringResource(
            "properties.create.labelPlaceholder",
            defaultValue: "Burial ground",
            comment: "Placeholder for create property label field"
        )
        static let createKey = LocalizedStringResource(
            "properties.create.key",
            defaultValue: "Key",
            comment: "Create property form: machine key field"
        )
        static let createKeyHint = LocalizedStringResource(
            "properties.create.keyHint",
            defaultValue: "Generated from the label",
            comment: "Hint under create property key; key is minted server-side from label"
        )
        static let createKeyPlaceholder = LocalizedStringResource(
            "properties.create.keyPlaceholder",
            defaultValue: "burial-ground",
            comment: "Placeholder for create property key preview"
        )
        static let createValueType = LocalizedStringResource(
            "properties.create.valueType",
            defaultValue: "Value type",
            comment: "Create property form: value type picker"
        )
        static let createValueTypeHint = LocalizedStringResource(
            "properties.create.valueTypeHint",
            defaultValue: "Cannot be changed once the property exists",
            comment: "Hint under create property value type chips"
        )
        static let createDescription = LocalizedStringResource(
            "properties.create.description",
            defaultValue: "Description",
            comment: "Create property form: description"
        )
        static let createDescriptionPlaceholder = LocalizedStringResource(
            "properties.create.descriptionPlaceholder",
            defaultValue: "How the value should be read from the record",
            comment: "Placeholder for create property description"
        )
        static let createCancel = LocalizedStringResource(
            "properties.create.cancel",
            defaultValue: "Cancel",
            comment: "Create property sheet cancel"
        )
        static let createSubmit = LocalizedStringResource(
            "properties.create.submit",
            defaultValue: "Create property",
            comment: "Create property sheet primary action"
        )
        static let errorLabelRequired = LocalizedStringResource(
            "properties.create.errorLabelRequired",
            defaultValue: "Enter a label for this property.",
            comment: "Validation when create label is empty"
        )
        static let errorValueType = LocalizedStringResource(
            "properties.create.errorValueType",
            defaultValue: "Choose a researcher value type. Term properties are product vocabulary only.",
            comment: "Validation when create value type is invalid"
        )
        static let toastCreatedTitle = LocalizedStringResource(
            "properties.toast.createdTitle",
            defaultValue: "Property created",
            comment: "Success toast title after creating a property"
        )
        static func toastCreatedBody(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.toast.createdBody",
                defaultValue: "%@ is ready to bind.",
                comment: "Success toast body after creating a property; argument is label"
            ), label)
        }
        static let toastDeletedTitle = LocalizedStringResource(
            "properties.toast.deletedTitle",
            defaultValue: "Property deleted",
            comment: "Success toast title after deleting a property"
        )
        static func toastDeletedBody(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.toast.deletedBody",
                defaultValue: "%@ was removed from this project.",
                comment: "Success toast body after deleting a property; argument is label"
            ), label)
        }
        static let toastUpdatedTitle = LocalizedStringResource(
            "properties.toast.updatedTitle",
            defaultValue: "Property updated",
            comment: "Success toast title after editing a property label or description"
        )
        static func toastUpdatedBody(label: String, key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "properties.toast.updatedBody",
                defaultValue: "%1$@ — the key stays %2$@.",
                comment: "Success toast body after editing a property; arguments are label then key"
            ), label, key)
        }
    }

    /// The names of a Source type's three citation formats.
    enum CitationForms {
        static func name(_ form: CitationForm) -> LocalizedStringResource {
            switch form {
            case .full:
                return LocalizedStringResource(
                    "citationForms.full",
                    defaultValue: "Full note",
                    comment: "Name of a Source type's full citation format, the first note a Source is cited by"
                )
            case .short:
                return LocalizedStringResource(
                    "citationForms.short",
                    defaultValue: "Short note",
                    comment: "Name of a Source type's short citation format, for later notes to the same Source"
                )
            case .list:
                return LocalizedStringResource(
                    "citationForms.list",
                    defaultValue: "Source-list entry",
                    comment: "Name of a Source type's citation format for the Source list or bibliography"
                )
            }
        }
    }

    enum SourceTypes {
        static let description = LocalizedStringResource(
            "sourceTypes.list.description",
            defaultValue: "The kinds of record this project cites, and the fields each kind usually carries. The fields are suggestions — a source of this type may leave any of them blank.",
            comment: "Explanatory copy under the Source types page title"
        )

        static func countLine(total: Int, seeded: Int, user: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.list.countLine",
                defaultValue: "%1$lld types · %2$lld seeded · %3$lld yours",
                comment: "Source types count summary; arguments are total, seeded (provenencia), and user type counts"
            ), total, seeded, user)
        }

        static func countLineWithPlugin(total: Int, seeded: Int, user: Int, plugin: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.list.countLineWithPlugin",
                defaultValue: "%1$lld types · %2$lld seeded · %3$lld yours · %4$lld plugin",
                comment: "Source types count summary including plugin-origin types; arguments are total, seeded, user, and plugin type counts"
            ), total, seeded, user, plugin)
        }

        static let addDialogTitle = LocalizedStringResource(
            "sourceTypes.add.title",
            defaultValue: "Add source type",
            comment: "Title of the Add type dialog"
        )

        static let addDialogSubtitle = LocalizedStringResource(
            "sourceTypes.add.subtitle",
            defaultValue: "A kind of record. Suggested fields and citation formats are added on the type afterwards.",
            comment: "Subtitle of the Add type dialog"
        )

        static let addKey = LocalizedStringResource(
            "sourceTypes.add.key",
            defaultValue: "Key",
            comment: "Label of the read-only key field in the Add type dialog"
        )

        static let addKeyPlaceholder = LocalizedStringResource(
            "sourceTypes.add.keyPlaceholder",
            defaultValue: "Minted from the label",
            comment: "Placeholder of the Add type dialog's key field before a label is typed"
        )

        static let addErrorTitle = LocalizedStringResource(
            "sourceTypes.add.errorTitle",
            defaultValue: "The type was not added",
            comment: "Title of the error callout in the Add type dialog"
        )

        static let addIconGroupLabel = LocalizedStringResource(
            "sourceTypes.add.iconGroup",
            defaultValue: "Icon for the new source type",
            comment: "VoiceOver group label of the icon grid in the Add type dialog"
        )

        static let addType = LocalizedStringResource(
            "sourceTypes.list.addType",
            defaultValue: "Add type",
            comment: "Button: add a new Source type (toolbar, empty state, and add-form submit)"
        )

        static let columnLabel = LocalizedStringResource(
            "sourceTypes.list.columnLabel",
            defaultValue: "Label",
            comment: "Source types list column header: label"
        )

        static let columnKey = LocalizedStringResource(
            "sourceTypes.list.columnKey",
            defaultValue: "Key",
            comment: "Source types list column header: key"
        )

        static let columnFields = LocalizedStringResource(
            "sourceTypes.list.columnFields",
            defaultValue: "Associated fields",
            comment: "Source types list column header: how many metadata fields the type suggests, each once"
        )

        static let columnUsedBy = LocalizedStringResource(
            "sourceTypes.list.columnUsedBy",
            defaultValue: "Used by",
            comment: "Source types list column header: how many sources are classified as the type"
        )

        static let columnDescription = LocalizedStringResource(
            "sourceTypes.list.columnDescription",
            defaultValue: "Description",
            comment: "Source types list column header, shown on wide windows: the type's description"
        )

        static let countNone = LocalizedStringResource(
            "sourceTypes.list.countNone",
            defaultValue: "—",
            comment: "Shown in a count column (Associated fields, Used by) when the count is 0"
        )

        static func suggestedFieldsSpoken(count: Int) -> String {
            switch count {
            case 0: L10n.string(suggestedFieldsNone)
            default: L10n.format(LocalizedStringResource(
                "sourceTypes.list.suggestedFields",
                defaultValue: "%lld suggested fields",
                comment: "VoiceOver label for the Associated fields count in the Source types list; argument is the count"
            ), count)
            }
        }

        private static let suggestedFieldsNone = LocalizedStringResource(
            "sourceTypes.list.suggestedFieldsNone",
            defaultValue: "no suggested fields",
            comment: "VoiceOver label for the Associated fields count in the Source types list when the count is 0"
        )

        static func resultLine(shown: Int, total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.list.resultLineAll",
                defaultValue: "%lld types",
                comment: "Footer result count for the Source types list; argument is the total"
            ), total)
        }

        static let emptyProjectTitle = LocalizedStringResource(
            "sourceTypes.emptyProject.title",
            defaultValue: "No source types yet",
            comment: "Title of the empty state when the project has zero source types"
        )

        static let emptyProjectBody = LocalizedStringResource(
            "sourceTypes.emptyProject.body",
            defaultValue: "This project has no record classes to cite against. Add the kinds of record you actually hold — a parish register, a scrapbook, a headstone photograph.",
            comment: "Body of the empty state when the project has zero source types"
        )

        static let detailEyebrowType = LocalizedStringResource(
            "sourceTypes.detail.eyebrowType",
            defaultValue: "Source type",
            comment: "Eyebrow label above an existing type's page"
        )

        static let detailsSectionLabel = LocalizedStringResource(
            "sourceTypes.detail.detailsSection",
            defaultValue: "Details",
            comment: "Section title over a Source type page's Label, Icon and Description form"
        )

        static func goneNotice(label: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.page.goneNotice",
                defaultValue: "“%@” was deleted.",
                comment: "Notice after leaving a Source type page whose type was deleted; argument is the type label"
            ), label)
        }

        static let goneNoticeUnnamed = LocalizedStringResource(
            "sourceTypes.page.goneNoticeUnnamed",
            defaultValue: "This source type no longer exists.",
            comment: "Notice after leaving a Source type page whose type is gone before the page ever showed its label"
        )

        static let pageLoadErrorTitle = LocalizedStringResource(
            "sourceTypes.page.loadErrorTitle",
            defaultValue: "The source type could not be loaded",
            comment: "Title of the retry notice on a Source type's page when the types list could not be read"
        )

        static let suggestionsLoadErrorTitle = LocalizedStringResource(
            "sourceTypes.suggested.loadErrorTitle",
            defaultValue: "Suggested fields could not be loaded",
            comment: "Title of the retry notice in a Source type page's suggested fields when they could not be read"
        )

        static let keyHintAdd = LocalizedStringResource(
            "sourceTypes.detail.keyHintAdd",
            defaultValue: "Provenencia mints the key from the label when the type is added",
            comment: "Hint under the live key preview while adding a type"
        )

        static let keyHintEdit = LocalizedStringResource(
            "sourceTypes.detail.keyHintEdit",
            defaultValue: "The key is minted once from the label and never changes — renaming the type keeps existing sources attached",
            comment: "Hint under the key on an existing type's page"
        )

        static func usage(count: Int) -> String {
            switch count {
            case 0: L10n.string(usageNone)
            default: L10n.format(LocalizedStringResource(
                "sourceTypes.detail.usage",
                defaultValue: "in use on %lld sources",
                comment: "Line under a type's title; argument is how many sources are classified as it"
            ), count)
            }
        }

        private static let usageNone = LocalizedStringResource(
            "sourceTypes.detail.usageNone",
            defaultValue: "no sources yet",
            comment: "Line under a type's title when no source is classified as it"
        )

        static func lockedNotePlugin(pluginID: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.detail.lockedNotePlugin",
                defaultValue: "Supplied by the %@ plugin. The plugin owns this type, its description and the fields it suggests — Provenencia will not edit or delete them.",
                comment: "Callout explaining why a plugin-origin type can't be edited; argument is the plugin id"
            ), pluginID)
        }

        static let descriptionSectionLabel = LocalizedStringResource(
            "sourceTypes.detail.descriptionSectionLabel",
            defaultValue: "Description",
            comment: "Section label above the read-only description on a locked type's detail"
        )

        static let formLabel = LocalizedStringResource(
            "sourceTypes.form.label",
            defaultValue: "Label",
            comment: "Add/edit form field: label"
        )

        static let formLabelPlaceholder = LocalizedStringResource(
            "sourceTypes.form.labelPlaceholder",
            defaultValue: "Parish register",
            comment: "Placeholder text for the add-type label input"
        )

        static let formDescription = LocalizedStringResource(
            "sourceTypes.form.description",
            defaultValue: "Description",
            comment: "Add/edit form field: description"
        )

        static let formDescriptionHint = LocalizedStringResource(
            "sourceTypes.form.descriptionHint",
            defaultValue: "What kind of record belongs to this type, in your own words",
            comment: "Hint under the description field"
        )

        static let formDescriptionPlaceholder = LocalizedStringResource(
            "sourceTypes.form.descriptionPlaceholder",
            defaultValue: "A bound register of baptisms, marriages or burials kept by a parish",
            comment: "Placeholder text for the add-type description input"
        )

        static let formIcon = LocalizedStringResource(
            "sourceTypes.form.icon",
            defaultValue: "Icon",
            comment: "Add/edit form field: evidence icon for this type"
        )

        static let formIconHint = LocalizedStringResource(
            "sourceTypes.form.iconHint",
            defaultValue: "The mark that stands for this type wherever a source of it is listed",
            comment: "Hint under the source-type icon field"
        )

        static let formIconChange = LocalizedStringResource(
            "sourceTypes.form.iconChange",
            defaultValue: "Change icon",
            comment: "Link-styled control that opens the icon picker dialog"
        )

        static func formIconChangeAccessibility(name: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.form.iconChangeAccessibility",
                defaultValue: "Icon: %@ — choose a different one",
                comment: "Accessibility label for the icon field button; argument is the current mark name"
            ), name)
        }

        static let iconPickerTitle = LocalizedStringResource(
            "sourceTypes.iconPicker.title",
            defaultValue: "Choose an icon",
            comment: "Title of the Source-type icon picker dialog"
        )

        static let iconPickerSubtitle = LocalizedStringResource(
            "sourceTypes.iconPicker.subtitle",
            defaultValue: "The mark that stands for this type wherever a source of it is listed. Each mark names a kind of record, not a file format.",
            comment: "Subtitle of the Source-type icon picker dialog"
        )

        static let iconPickerConfirm = LocalizedStringResource(
            "sourceTypes.iconPicker.confirm",
            defaultValue: "Use icon",
            comment: "Commits the selected icon in the Source-type icon picker form dialog"
        )

        static let iconPickerCancel = LocalizedStringResource(
            "sourceTypes.iconPicker.cancel",
            defaultValue: "Keep current",
            comment: "Dismisses the Source-type icon picker without changing the draft icon"
        )

        static let iconPickerGroupLabel = LocalizedStringResource(
            "sourceTypes.iconPicker.group",
            defaultValue: "Icon for this source type",
            comment: "Accessibility label for the icon picker radio group"
        )

        static let errorLabelRequired = LocalizedStringResource(
            "sourceTypes.form.errorLabelRequired",
            defaultValue: "A label is required — it is how the type reads on a source.",
            comment: "Inline validation error when the label is blank"
        )

        static let errorUnslugifiable = LocalizedStringResource(
            "sourceTypes.form.errorUnslugifiable",
            defaultValue: "That label cannot be turned into a key. Use at least one letter or number.",
            comment: "Inline validation error when the label has no letters or digits to slug"
        )

        static let saveSaving = LocalizedStringResource(
            "sourceTypes.form.saveSaving",
            defaultValue: "Saving",
            comment: "Primary button label while a Source type add/edit is in flight"
        )

        static let saveChanges = LocalizedStringResource(
            "sourceTypes.form.saveChanges",
            defaultValue: "Save changes",
            comment: "Primary button label for committing an edit to an existing type"
        )

        static let cancel = LocalizedStringResource(
            "sourceTypes.form.cancel",
            defaultValue: "Cancel",
            comment: "Secondary button label that dismisses the add-type form"
        )

        static let revert = LocalizedStringResource(
            "sourceTypes.form.revert",
            defaultValue: "Revert",
            comment: "Secondary button label that discards unsaved edits to an existing type"
        )

        static let suggestedSectionLabel = LocalizedStringResource(
            "sourceTypes.suggested.sectionLabel",
            defaultValue: "Suggested fields",
            comment: "Section label above the fields a type suggests"
        )

        static let suggestedHint = LocalizedStringResource(
            "sourceTypes.suggested.hint",
            defaultValue: "Suggestions, not a schema — a record may leave any of them blank",
            comment: "Hint under the suggested fields section label"
        )

        static func assignedCount(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.count",
                defaultValue: "%lld fields",
                comment: "Count beside the suggestion list's title, and on the Copy source type sheet's tick; argument is how many fields the type suggests"
            ), count)
        }

        static let copyEntry = LocalizedStringResource(
            "sourceTypes.copy.entry",
            defaultValue: "Copy…",
            comment: "Tooltip and spoken label of the Copy button in a Source type page's header; opens the Copy source type sheet"
        )

        static let copyDialogTitle = LocalizedStringResource(
            "sourceTypes.copy.title",
            defaultValue: "Copy source type",
            comment: "Title of the sheet that copies a Source type"
        )

        static let copyLabelPlaceholder = LocalizedStringResource(
            "sourceTypes.copy.labelPlaceholder",
            defaultValue: "State census",
            comment: "Placeholder of the Label field in the Copy source type sheet"
        )

        static let copyPartsHeading = LocalizedStringResource(
            "sourceTypes.copy.parts",
            defaultValue: "Copy from the original",
            comment: "Heading above the parts the Copy source type sheet can bring over from the original type"
        )

        static let copyIcon = LocalizedStringResource(
            "sourceTypes.copy.icon",
            defaultValue: "Icon",
            comment: "Label of the tick that copies the original type's icon"
        )

        static let copyDescription = LocalizedStringResource(
            "sourceTypes.copy.description",
            defaultValue: "Description",
            comment: "Label of the tick that copies the original type's description"
        )

        static let copyFormats = LocalizedStringResource(
            "sourceTypes.copy.formats",
            defaultValue: "Citation formats",
            comment: "Label of the tick that copies the original type's three citation formats"
        )

        static let copyDescriptionHint = LocalizedStringResource(
            "sourceTypes.copy.descriptionHint",
            defaultValue: "The original's description, as written",
            comment: "Hint under the Description tick of the Copy source type sheet"
        )

        static let copyPartAbsent = LocalizedStringResource(
            "sourceTypes.copy.partAbsent",
            defaultValue: "None on this type",
            comment: "Hint of a Copy source type tick whose part the original type lacks; the tick is unchecked and disabled"
        )

        static let copyLoading = LocalizedStringResource(
            "sourceTypes.copy.loading",
            defaultValue: "Reading the original's formats",
            comment: "Caption under the skeleton bars while the Copy source type sheet reads the original; the sheet reads only the formats, and the suggestion count comes from the type row"
        )

        static let copyLoadErrorTitle = LocalizedStringResource(
            "sourceTypes.copy.loadErrorTitle",
            defaultValue: "The original's parts could not be read.",
            comment: "Title of the callout shown when the Copy source type sheet could not read the original"
        )

        static let copyConfirm = LocalizedStringResource(
            "sourceTypes.copy.confirm",
            defaultValue: "Copy type",
            comment: "Primary button of the Copy source type sheet"
        )

        static let copyErrorTitle = LocalizedStringResource(
            "sourceTypes.copy.errorTitle",
            defaultValue: "The type was not copied",
            comment: "Title of the callout shown when copying a Source type failed"
        )

        static func copyDialogSubtitle(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.copy.subtitle",
                defaultValue: "Start a new type of yours from %@. Its Sources and their values are not copied.",
                comment: "Subtitle of the Copy source type sheet; argument is the original type's label"
            ), label)
        }

        static let unsavedChanges = LocalizedStringResource(
            "sourceTypes.unsaved.changes",
            defaultValue: "the changes to this Source type",
            comment: "Names the unsaved edits of a Source type's page, mid-sentence, in the Discard changes confirm"
        )

        static func copyMadeKeptEditing(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.copy.madeKeptEditing",
                defaultValue: "Copied as “%@”.",
                comment: "Toast on a Source type's page when Copy type made the copy but the move to it was held by unsaved edits and the researcher kept editing; argument is the new type's label"
            ), label)
        }

        static let suggestedMeaning = LocalizedStringResource(
            "sourceTypes.suggested.meaning",
            defaultValue: "Offered on every Source, Artifact, Evidence graph and Citation of this type",
            comment: "Italic line under a Source type page's suggested fields hint: where the type's suggestions show"
        )

        static let suggestedEmpty = LocalizedStringResource(
            "sourceTypes.suggested.empty",
            defaultValue: "No suggested fields yet. Assign the fields these records usually carry.",
            comment: "Body of the notice shown when a type suggests no fields"
        )

        static let suggestedPickerLabel = LocalizedStringResource(
            "sourceTypes.suggested.pickerLabel",
            defaultValue: "Metadata field to suggest",
            comment: "Accessibility label for the assign-field combo box"
        )

        /// The Copy source type sheet's tick for the type's suggested fields; its hint is the field count.
        static let copySuggestions = LocalizedStringResource(
            "sourceTypes.copy.suggestions",
            defaultValue: "Suggested fields",
            comment: "Label of the Copy source type tick for the type's suggested fields; its hint is the field count"
        )

        /// The suggestion list's spoken label: its title and how many fields it holds.
        static func listAccessibilityLabel(title: String, count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.listLabel",
                defaultValue: "%1$@, %#@count@",
                comment: "Spoken label for the suggestion list on a Source type page; arguments are the list's title then how many fields it holds"
            ), title, count)
        }

        static let assignPlaceholder = LocalizedStringResource(
            "sourceTypes.suggested.assignPlaceholder",
            defaultValue: "Field label or key",
            comment: "Placeholder in the assign-field combo box, naming both things it searches"
        )

        static let assignNoMatch = LocalizedStringResource(
            "sourceTypes.suggested.assignNoMatch",
            defaultValue: "No field in the vocabulary matches that — add it in Metadata first",
            comment: "Shown inside the assign-field combo box list when the typed query matches no field"
        )

        static func assignField(type: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.assignField",
                defaultValue: "Suggest a field for %@ Sources",
                comment: "Spoken label for the plus button when no field is picked yet; argument is the type's label"
            ), type)
        }

        static func assignFieldNamed(field: String, type: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.assignFieldNamed",
                defaultValue: "Suggest %1$@ for %2$@ Sources",
                comment: "Spoken label for the plus button; arguments are the picked field label then the type's label"
            ), field, type)
        }

        static let assignTipPoolEmpty = LocalizedStringResource(
            "sourceTypes.suggested.assignTipPoolEmpty",
            defaultValue: "Every field is already in this list",
            comment: "Tooltip on the disabled assign button when the list already holds the whole vocabulary"
        )

        static let assignTipChoose = LocalizedStringResource(
            "sourceTypes.suggested.assignTipChoose",
            defaultValue: "Choose a field to assign",
            comment: "Tooltip on the disabled assign button before a field is picked"
        )

        static func assignTipField(label: String, type: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.assignTipField",
                defaultValue: "Suggest %1$@ for %2$@ Sources",
                comment: "Tooltip on the enabled assign button; arguments are the picked field label then the type's label"
            ), label, type)
        }

        static let poolHint = LocalizedStringResource(
            "sourceTypes.suggested.poolHint",
            defaultValue: "The pool is the Metadata vocabulary — add a new field there first if it is missing",
            comment: "Hint once under the suggested fields section hint naming where the list's pool comes from"
        )

        static let poolHintEmpty = LocalizedStringResource(
            "sourceTypes.suggested.poolHintEmpty",
            defaultValue: "Every field in the vocabulary is already in this list",
            comment: "Hint under the list's picker when nothing is left to assign to the list"
        )

        static func removeSuggestion(label: String, type: String) -> String {
            L10n.format(LocalizedStringResource(
                "sourceTypes.suggested.remove",
                defaultValue: "Stop suggesting %1$@ for %2$@ Sources",
                comment: "Accessibility label and tooltip on the control that detaches one suggested field; arguments are the field label then the type's label"
            ), label, type)
        }

        static let toastAssignedTitle = LocalizedStringResource(
            "sourceTypes.toast.assignedTitle",
            defaultValue: "Field assigned",
            comment: "Toast title after attaching a field to a type"
        )

        static func toastAssignedBody(field: String, type: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.toast.assignedBody",
                defaultValue: "%1$@ is now suggested for %2$@ Sources.",
                comment: "Toast body after attaching a field to a type's list; arguments are the field label then the type's label"
            ), field, type)
        }

        static let toastRemovedTitle = LocalizedStringResource(
            "sourceTypes.toast.removedTitle",
            defaultValue: "Suggestion removed",
            comment: "Toast title after detaching a field from a type"
        )

        /// The reassurance that carries T-20: detaching the join deletes
        /// neither the field nor the values sources already hold for it.
        /// `valueCount` is the field's `usedBy`: Sources, Artifacts, graphs and
        /// Citations holding a value, plus Source types that name the field in a format.
        static func toastRemovedBody(field: String, type: String, valueCount: Int) -> String {
            if valueCount == 0 {
                return L10n.format(removedBodyNoValues, field, type)
            }
            return L10n.format(removedBodyWithValues, field, type, valueCount)
        }

        private static let removedBodyNoValues = LocalizedStringResource(
            "sourceTypes.toast.removedBodyNoValues",
            defaultValue: "%1$@ is no longer suggested for %2$@ Sources. The field stays in this project’s vocabulary.",
            comment: "Toast body after detaching a field no Source, Artifact, graph, Citation or Source type uses; arguments are the field label then the type's label"
        )

        private static let removedBodyWithValues = LocalizedStringResource(
            "sourceTypes.toast.removedBodyWithValues",
            defaultValue: "%1$@ is no longer suggested for %2$@ Sources. The field stays in this project’s vocabulary, and the %3$lld Sources, Artifacts, graphs, Citations and Source types that use it are unchanged.",
            comment: "Toast body after detaching a field that Sources, Artifacts, graphs, Citations or Source types still use; arguments are the field label, the type's label, then how many Sources, Artifacts, graphs and Citations hold a value plus how many Source types name it in a citation format"
        )

        static let toastUpdatedTitle = LocalizedStringResource(
            "sourceTypes.toast.updatedTitle",
            defaultValue: "Type updated",
            comment: "Success toast title after editing a Source type"
        )

        static func toastUpdatedBody(label: String, key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.toast.updatedBody",
                defaultValue: "%1$@ — the key stays %2$@.",
                comment: "Success toast body after editing a Source type; arguments are label then key"
            ), label, key)
        }

        static let deleteType = LocalizedStringResource(
            "sourceTypes.delete.action",
            defaultValue: "Delete type",
            comment: "Tooltip on the Source types inspector trash"
        )

        static func deleteTypeAccessibility(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "sourceTypes.delete.accessibility",
                defaultValue: "Delete type %@",
                comment: "VoiceOver for Source types trash; argument is the type label"
            ), label)
        }
    }

    /// The provenance sheet's words (S13-36): the recipe's own copy, read by the
    /// sheet and its record rows.
    enum ProvenanceSheet {
        static let otherRecords = LocalizedStringResource(
            "provenanceSheet.otherRecords",
            defaultValue: "Other records",
            comment: "Provenance sheet heading over the records that count under no displayed value"
        )

        static func ownerShown(_ line: String) -> String {
            L10n.format(LocalizedStringResource(
                "provenanceSheet.ownerShown",
                defaultValue: "%@, shown value",
                comment: "VoiceOver for the group line of the owner behind the shown value; argument is the spoken group line"
            ), line)
        }

        static let ownerShownMark = LocalizedStringResource(
            "provenanceSheet.ownerShownMark",
            defaultValue: "· shown",
            comment: "Visible mark after the group line of the owner behind the shown value"
        )

        static let columnReadAs = LocalizedStringResource(
            "provenanceSheet.column.readAs",
            defaultValue: "Read as",
            comment: "Provenance table column heading: what the record says"
        )

        static let columnCitation = LocalizedStringResource(
            "provenanceSheet.column.citation",
            defaultValue: "Citation",
            comment: "Provenance sheet column heading: the record's citation line"
        )

        static let columnOutcome = LocalizedStringResource(
            "provenanceSheet.column.outcome",
            defaultValue: "Outcome",
            comment: "Provenance table column heading: what the auto-reconciler did with the record"
        )

        static let columnRecord = LocalizedStringResource(
            "provenanceSheet.column.record",
            defaultValue: "Record",
            comment: "Provenance sheet column heading: the record's Observation and Subject refs"
        )

        static let sourceLink = LocalizedStringResource(
            "provenanceSheet.link.source",
            defaultValue: "Source",
            comment: "Provenance sheet link that opens the record's Source"
        )

        static func sourceLinkSpoken(_ title: String) -> String {
            L10n.format(LocalizedStringResource(
                "provenanceSheet.link.sourceSpoken",
                defaultValue: "Source %@",
                comment: "VoiceOver label of the provenance sheet link that opens the record's Source; argument is the Source title"
            ), title)
        }

        static func observationLink(_ ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "provenanceSheet.link.observation",
                defaultValue: "Observation %@",
                comment: "Provenance sheet link that opens the record's Observation; argument is the Observation ref"
            ), ref)
        }

        static let copyCitation = LocalizedStringResource(
            "provenanceSheet.copyCitation",
            defaultValue: "Copy citation",
            comment: "Tooltip and VoiceOver label of the provenance sheet button that copies a record's citation line"
        )

        static let citationCopied = LocalizedStringResource(
            "provenanceSheet.citationCopied",
            defaultValue: "Citation copied",
            comment: "VoiceOver announcement after the provenance sheet's copy citation button copies the citation line"
        )

        static let copyWordFull = LocalizedStringResource(
            "provenanceSheet.copyWordFull",
            defaultValue: "Full",
            comment: "Word on the provenance sheet's copy button that copies a record's full citation"
        )

        static let copyWordShort = LocalizedStringResource(
            "provenanceSheet.copyWordShort",
            defaultValue: "Short",
            comment: "Word on the provenance sheet's copy button that copies a record's short citation"
        )

        static let copyWordCitation = LocalizedStringResource(
            "provenanceSheet.copyWordCitation",
            defaultValue: "Copy",
            comment: "Word on the provenance sheet's copy button that copies a record's citation line when its Source type has no citation format"
        )

        static let copyFullCitation = LocalizedStringResource(
            "provenanceSheet.copyFullCitation",
            defaultValue: "Copy full citation",
            comment: "Tooltip and VoiceOver label of the provenance sheet button that copies a record's full citation"
        )

        static let copyShortCitation = LocalizedStringResource(
            "provenanceSheet.copyShortCitation",
            defaultValue: "Copy short citation",
            comment: "Tooltip and VoiceOver label of the provenance sheet button that copies a record's short citation"
        )

        static let fullCitationCopied = LocalizedStringResource(
            "provenanceSheet.fullCitationCopied",
            defaultValue: "Full citation copied",
            comment: "VoiceOver announcement after the provenance sheet copies a record's full citation"
        )

        static let shortCitationCopied = LocalizedStringResource(
            "provenanceSheet.shortCitationCopied",
            defaultValue: "Short citation copied",
            comment: "VoiceOver announcement after the provenance sheet copies a record's short citation"
        )

        static let recordsLoading = LocalizedStringResource(
            "provenanceSheet.recordsLoading",
            defaultValue: "Loading records",
            comment: "Caption and VoiceOver label of the provenance sheet's record area while its records are being read"
        )

        static let recordsFailedTitle = LocalizedStringResource(
            "provenanceSheet.recordsFailedTitle",
            defaultValue: "Records could not be read",
            comment: "Title of the provenance sheet's notice when its records could not be read"
        )

        static let done = LocalizedStringResource(
            "provenanceSheet.done",
            defaultValue: "Done",
            comment: "Button that closes the provenance sheet"
        )

        static func recordCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "provenanceSheet.recordCount",
                defaultValue: "%lld records",
                comment: "Provenance sheet summary: how many records sit behind the value; argument is the count"
            ), count)
        }

        /// "4 records from 2 birth events", "… death events", "… Places".
        static func recordsFromOwners(records: Int, owners: Int, kind: CatalogDerivedRowKind) -> String {
            let resource: LocalizedStringResource
            switch kind {
            case .birthDate:
                resource = LocalizedStringResource(
                    "provenanceSheet.recordsFromBirthEvents",
                    defaultValue: "%1$lld records from %2$lld birth events",
                    comment: "Provenance sheet summary of a birth date backed by several birth events; arguments are the record count and the event count"
                )
            case .deathDate:
                resource = LocalizedStringResource(
                    "provenanceSheet.recordsFromDeathEvents",
                    defaultValue: "%1$lld records from %2$lld death events",
                    comment: "Provenance sheet summary of a death date backed by several death events; arguments are the record count and the event count"
                )
            case .birthPlace, .deathPlace:
                resource = LocalizedStringResource(
                    "provenanceSheet.recordsFromPlaces",
                    defaultValue: "%1$lld records from %2$lld Places",
                    comment: "Provenance sheet summary of a birth or death place backed by several Places; arguments are the record count and the Place count"
                )
            }
            return L10n.format(resource, records, owners)
        }

        static func stateSingle(_ sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "provenanceSheet.stateSingle",
                defaultValue: "from %@",
                comment: "Provenance sheet summary state of a field with one value from one Source; argument is the Source count text"
            ), sources)
        }

        static let badgeMerged = LocalizedStringResource(
            "provenanceSheet.badge.merged",
            defaultValue: "Merged",
            comment: "Badge on a Conclusion field whose one value several Sources agree on"
        )

        static let badgeMixed = LocalizedStringResource(
            "provenanceSheet.badge.mixed",
            defaultValue: "Mixed",
            comment: "Badge on a Conclusion field whose records disagree, so several values are shown"
        )

        static let badgeConcluded = LocalizedStringResource(
            "provenanceSheet.badge.concluded",
            defaultValue: "Concluded",
            comment: "Badge on a Conclusion field whose value the researcher concluded"
        )
    }

    /// The person card's own copy (`PVPersonCard`).
    enum PersonCard {
        static let thisPerson = LocalizedStringResource(
            "personCard.thisPerson",
            defaultValue: "This person",
            comment: "Badge on a person card that stands for the person whose page it is"
        )

        static let thisPersonSpoken = LocalizedStringResource(
            "personCard.thisPersonSpoken",
            defaultValue: "this person",
            comment: "VoiceOver ending of the person card that stands for the person whose page it is, mid-sentence"
        )

        static let noLikeness = LocalizedStringResource(
            "personCard.noLikeness",
            defaultValue: "No likeness recorded",
            comment: "Accessibility label of the empty portrait slot of a person: the card's thumbnail and the Person page header"
        )
    }

    /// The Unpromote confirm and its buttons, shared by the Evidence graph and the Person page.
    enum Unpromote {
        static let button = LocalizedStringResource(
            "unpromote.button",
            defaultValue: "Unpromote",
            comment: "Footer icon button's tooltip and VoiceOver action on a promoted card, the confirm button, and the Person page's button on a record's line, that takes its promotion back"
        )

        static let keep = LocalizedStringResource(
            "unpromote.keep",
            defaultValue: "Keep promotion",
            comment: "Cancel button of the Unpromote confirm"
        )

        static func confirmTitle(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "unpromote.confirmTitle",
                defaultValue: "Unpromote %1$@?",
                comment: "Title of the Unpromote confirm; argument is the subject's name"
            ), name)
        }

        static func unpromotedAnnouncement(name: String) -> String {
            L10n.format(LocalizedStringResource(
                "unpromote.unpromotedAnnouncement",
                defaultValue: "%@ unpromoted.",
                comment: "VoiceOver announcement after a record is unpromoted and its person, event or place stays; the argument is the record's name"
            ), name)
        }

        static func deletedAnnouncement(ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "unpromote.deletedAnnouncement",
                defaultValue: "%@ deleted.",
                comment: "VoiceOver announcement after a record's Unpromote deleted the person, event or place the page showed; the argument is its ref"
            ), ref)
        }

        static func confirmMessage(kind: EvidencePrimaryKind) -> String {
            L10n.string(kind.descriptor.copy.unpromoteKeeps)
        }

        static func confirmPreflightFailed(kind: EvidencePrimaryKind) -> String {
            L10n.string(kind.descriptor.copy.unpromoteCheckFailed)
        }

        static func confirmMessageDeletes(kind: EvidencePrimaryKind, handle: String) -> String {
            L10n.format(kind.descriptor.copy.unpromoteDeletes, handle)
        }

        static let confirmBridgesHeader = LocalizedStringResource(
            "unpromote.confirmBridgesHeader",
            defaultValue: "Also unpromoted",
            comment: "Header over the relationships, participations, and locations the Unpromote confirm lists"
        )

        static let confirmBridgesUnlisted = LocalizedStringResource(
            "unpromote.confirmBridgesUnlisted",
            defaultValue: "The connections that come off with it could not be listed. The other end of each stays promoted.",
            comment: "Unpromote confirm, in place of the connection list, when the engine or the graph could not supply it"
        )

        static let confirmBridgesNote = LocalizedStringResource(
            "unpromote.confirmBridgesNote",
            defaultValue: "The other end of each stays promoted.",
            comment: "Note under the list in the Unpromote confirm"
        )
    }

    enum CitationMenuRow {
        static func citationClosed(_ ref: String, _ detail: String) -> String {
            L10n.format(LocalizedStringResource(
                "citationMenuRow.citationClosed",
                defaultValue: "%1$@ · %2$@",
                comment: "Closed citation menu; arguments are the ref and the names, description, or empty reading"
            ), ref, detail)
        }

        static let menuRegion = LocalizedStringResource(
            "citationMenuRow.menuRegion",
            defaultValue: "region",
            comment: "Short region locator on a citation menu row"
        )

        static let noTranscriptionLine = LocalizedStringResource(
            "citationMenuRow.noTranscriptionLine",
            defaultValue: "No transcription yet",
            comment: "Citation menu when the reading is empty"
        )
    }

    enum DeleteImpact {
        /// One plural catalog key per Go `catalogmodel.Kind`, holding the bare
        /// noun for a count ("citation" / "citations"). `TestSwiftVocabularyMatchesGo`
        /// keeps this table equal to Go's kinds; a kind with no entry reads "item".
        static let kindNouns: [String: LocalizedStringResource] = [
            "source": LocalizedStringResource(
                "deleteImpact.kind.source",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "artifact": LocalizedStringResource(
                "deleteImpact.kind.artifact",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "evidence_graph": LocalizedStringResource(
                "deleteImpact.kind.evidence_graph",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "citation": LocalizedStringResource(
                "deleteImpact.kind.citation",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "observation": LocalizedStringResource(
                "deleteImpact.kind.observation",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "subject": LocalizedStringResource(
                "deleteImpact.kind.subject",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "source_type": LocalizedStringResource(
                "deleteImpact.kind.source_type",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "metadata_field": LocalizedStringResource(
                "deleteImpact.kind.metadata_field",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "source_credibility_grade": LocalizedStringResource(
                "deleteImpact.kind.source_credibility_grade",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "subject_type": LocalizedStringResource(
                "deleteImpact.kind.subject_type",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "property": LocalizedStringResource(
                "deleteImpact.kind.property",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "property_term": LocalizedStringResource(
                "deleteImpact.kind.property_term",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "canonical_entity": LocalizedStringResource(
                "deleteImpact.kind.canonical_entity",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count for a Conclusion handle (PER-…, EVT-…, PLC-…, ORG-…)"
            ),
            "user": LocalizedStringResource(
                "deleteImpact.kind.user",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count (infra)"
            ),
            "project": LocalizedStringResource(
                "deleteImpact.kind.project",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count (infra)"
            ),
            "file": LocalizedStringResource(
                "deleteImpact.kind.file",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
            "identity_claim": LocalizedStringResource(
                "deleteImpact.kind.identity_claim",
                defaultValue: "%#@noun@",
                comment: "Impact kind noun, bare, by count"
            ),
        ]

        private static let itemNoun = LocalizedStringResource(
            "deleteImpact.kind.item",
            defaultValue: "%#@noun@",
            comment: "Impact kind noun, bare, by count; fallback for a kind with no noun"
        )

        static func noun(_ kind: String, count: Int = 1) -> String {
            L10n.format(kindNouns[kind] ?? itemNoun, count)
        }

        static func confirmTitle(noun: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.title",
                defaultValue: "Delete %1$@ %2$@?",
                comment: "Allowed-delete confirm title; arguments are kind noun and ref"
            ), noun, ref)
        }

        /// A record named in a delete or unpromote confirm: its title, then its ref.
        static func titledHandle(title: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.titledHandle",
                defaultValue: "%1$@ (%2$@)",
                comment: "A record named in a delete or unpromote confirm: its title, then its ref"
            ), title, ref)
        }

        /// Allowed Subject delete: the handle(s) the Subject leaves. Arguments: the titled handles (joined).
        static func leavesHandle(handles: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.leavesHandle",
                defaultValue: "It’s removed from %@. That record stays.",
                comment: "Allowed Subject delete confirm, appended after the consequence; argument is the titled record(s), as in John Smith (PER-7KD45)"
            ), handles)
        }

        /// Allowed graph delete: the Citations it takes with it. Arguments: how many, citation refs (joined).
        static func deletesCitations(count: Int, refs: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.deletesCitations",
                defaultValue: "The graph’s %1$lld citations are deleted with it: %2$@.",
                comment: "Allowed graph delete confirm, appended after the consequence; arguments are how many Citations and the citation ref(s), e.g. CIT-7KD45"
            ), count, refs)
        }

        /// Allowed Subject delete: handle(s) with no other records. Arguments: count, the titled handles (joined).
        static func deletesHandles(count: Int, handles: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.deletesHandles",
                defaultValue: "%2$@ %#@records@",
                comment: "Allowed Subject delete confirm when handles are deleted; arguments are count and the titled record(s), as in John Smith (PER-7KD45)"
            ), count, handles)
        }

        /// Allowed graph delete confirm: Artifacts left in no evidence graph. Arguments: count, artifact refs (joined).
        static func leavesNoGraph(count: Int, refs: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.leavesNoGraph",
                defaultValue: "%2$@ %#@graphs@",
                comment: "Allowed graph delete confirm, appended after the Citations line; arguments are how many Artifacts and the artifact ref(s), such as ART-7KD45"
            ), count, refs)
        }

        /// Fallback for a cascade via the Mac has no specific copy for. Arguments: kind noun, refs.
        static func alsoAffects(noun: String, refs: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.alsoAffects",
                defaultValue: "This also changes %1$@ %2$@.",
                comment: "Allowed-delete confirm line for a non-blocking cascade without specific copy; arguments are kind noun and ref list"
            ), noun, refs)
        }

        static let confirmMessage = LocalizedStringResource(
            "deleteImpact.confirm.message",
            defaultValue: "It’s erased from the catalog. This can’t be undone.",
            comment: "Allowed-delete confirm consequence"
        )

        static let nothingReferences = LocalizedStringResource(
            "deleteImpact.confirm.nothingReferences",
            defaultValue: "Nothing else references it.",
            comment: "Quiet line on an allowed delete confirm"
        )

        static func deleteAction(noun: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.delete",
                defaultValue: "Delete %@",
                comment: "Allowed-delete confirm button; argument is kind noun"
            ), noun)
        }

        static func keepAction(noun: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.confirm.keep",
                defaultValue: "Keep %@",
                comment: "Allowed-delete keep button; argument is kind noun"
            ), noun)
        }

        static func noticeTitle(noun: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.notice.title",
                defaultValue: "You can’t delete this %@",
                comment: "Blocked-delete notice title; argument is kind noun"
            ), noun)
        }

        static let noticeSubtitle = LocalizedStringResource(
            "deleteImpact.notice.subtitle",
            defaultValue: "The following items need to be deleted before this one can.",
            comment: "Blocked-delete notice subtitle when inbound groups are listed"
        )

        static let done = LocalizedStringResource(
            "deleteImpact.notice.done",
            defaultValue: "Done",
            comment: "Dismiss the blocked-delete notice"
        )

        static func overflow(count: Int, kind: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.overflow",
                defaultValue: "And %1$lld more %2$@",
                comment: "Overflow under a capped inbound list; arguments are remainder and plural kind noun"
            ), count, noun(kind, count: count))
        }

        static func viaHeading(via: String, kind: String, total: Int) -> String {
            if let format = viaFormats[via] {
                return L10n.format(format, total)
            }
            return viaFallback(kind: kind, total: total)
        }

        static func isKnownVia(_ via: String) -> Bool {
            viaFormats[via] != nil
        }

        static func viaFallback(kind: String, total: Int) -> String {
            L10n.format(LocalizedStringResource(
                "deleteImpact.via.unknown",
                defaultValue: "%1$lld %2$@ %#@verb@ this",
                comment: "Unknown-via group heading; arguments are total and kind noun (plural noun); the verb agrees with the total"
            ), total, noun(kind, count: total))
        }

        private static let viaFormats: [String: LocalizedStringResource] = [
            "observations.citation_id": LocalizedStringResource(
                "deleteImpact.via.observationsCitationId",
                defaultValue: "%lld observations still belong to this",
                comment: "Inbound heading for observations.citation_id; argument is how many"
            ),
            "observations.subject_id": LocalizedStringResource(
                "deleteImpact.via.observationsSubjectId",
                defaultValue: "This subject has %lld observations",
                comment: "Inbound heading for observations.subject_id; argument is how many"
            ),
            "observations.value_subject_id": LocalizedStringResource(
                "deleteImpact.via.observationsValueSubjectId",
                defaultValue: "%lld observations use this as an endpoint",
                comment: "Inbound heading for observations.value_subject_id; argument is how many"
            ),
            "artifacts.source_id": LocalizedStringResource(
                "deleteImpact.via.artifactsSourceId",
                defaultValue: "%lld artifacts belong to this source",
                comment: "Inbound heading for artifacts.source_id; argument is how many"
            ),
            "subjects.source_id": LocalizedStringResource(
                "deleteImpact.via.subjectsSourceId",
                defaultValue: "%lld subjects belong to this source",
                comment: "Inbound heading for subjects.source_id; argument is how many"
            ),
            "subjects.graph_id": LocalizedStringResource(
                "deleteImpact.via.subjectsGraphId",
                defaultValue: "This graph has %lld subjects",
                comment: "Inbound heading for subjects.graph_id; argument is how many"
            ),
            "citations.artifact_id": LocalizedStringResource(
                "deleteImpact.via.citationsArtifactId",
                defaultValue: "%lld citations are drawn from this artifact",
                comment: "Inbound heading for citations.artifact_id; argument is how many"
            ),
            "sources.source_type_id": LocalizedStringResource(
                "deleteImpact.via.sourcesSourceTypeId",
                defaultValue: "%lld sources have this type",
                comment: "Inbound heading for sources.source_type_id; argument is how many"
            ),
            "artifact_metadata.field_id": LocalizedStringResource(
                "deleteImpact.via.artifactMetadataFieldId",
                defaultValue: "%lld artifacts record a value for this field",
                comment: "Inbound heading for artifact_metadata.field_id; argument is how many"
            ),
            "evidence_graph_metadata.field_id": LocalizedStringResource(
                "deleteImpact.via.evidenceGraphMetadataFieldId",
                defaultValue: "%lld Evidence graphs record a value for this field",
                comment: "Inbound heading for evidence_graph_metadata.field_id; argument is how many"
            ),
            "citation_metadata.field_id": LocalizedStringResource(
                "deleteImpact.via.citationMetadataFieldId",
                defaultValue: "%lld citations record a value for this field",
                comment: "Inbound heading for citation_metadata.field_id; argument is how many"
            ),
            "source_metadata.field_id": LocalizedStringResource(
                "deleteImpact.via.sourceMetadataFieldId",
                defaultValue: "%lld sources record a value for this field",
                comment: "Inbound heading for source_metadata.field_id; argument is how many"
            ),
            "source_credibility_assessments.credibility_grade_id": LocalizedStringResource(
                "deleteImpact.via.credibilityGradeId",
                defaultValue: "%lld sources use this grade",
                comment: "Inbound heading for source_credibility_assessments.credibility_grade_id; argument is how many"
            ),
            "subjects.subject_type_id": LocalizedStringResource(
                "deleteImpact.via.subjectsSubjectTypeId",
                defaultValue: "%lld subjects have this type",
                comment: "Inbound heading for subjects.subject_type_id; argument is how many"
            ),
            "observations.property_id": LocalizedStringResource(
                "deleteImpact.via.observationsPropertyId",
                defaultValue: "%lld observations use this property",
                comment: "Inbound heading for observations.property_id; argument is how many"
            ),
            "property_terms.property_id": LocalizedStringResource(
                "deleteImpact.via.propertyTermsPropertyId",
                defaultValue: "%lld terms belong to this property",
                comment: "Inbound heading for property_terms.property_id; argument is how many"
            ),
            "observations.value_term_id": LocalizedStringResource(
                "deleteImpact.via.observationsValueTermId",
                defaultValue: "%lld observations use this term",
                comment: "Inbound heading for observations.value_term_id; argument is how many"
            ),
            "artifacts.file_id": LocalizedStringResource(
                "deleteImpact.via.artifactsFileId",
                defaultValue: "%lld artifacts use this file",
                comment: "Inbound heading for artifacts.file_id; argument is how many"
            ),
            "canonical_entities.subject_type_id": LocalizedStringResource(
                "deleteImpact.via.canonicalEntitiesSubjectTypeId",
                defaultValue: "%lld people, events, places or organizations have this type",
                comment: "Inbound heading for canonical_entities.subject_type_id; argument is how many"
            ),
            "canonical_entities.merged_into_id": LocalizedStringResource(
                "deleteImpact.via.canonicalEntitiesMergedIntoId",
                defaultValue: "%lld people, events, places or organizations were merged into this one",
                comment: "Inbound heading for canonical_entities.merged_into_id; argument is how many"
            ),
            "source_types.citation_formats": LocalizedStringResource(
                "deleteImpact.via.sourceTypesCitationFormats",
                defaultValue: "%lld source types name this field in their citation formats",
                comment: "Inbound heading for source_types.citation_formats; argument is how many"
            ),
        ]

        static let gateNotFoundTitle = LocalizedStringResource(
            "deleteImpact.gate.notFound.title",
            defaultValue: "Already gone",
            comment: "Extra-gate title for not_found"
        )
        static func gateNotFoundBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.gate.notFound.body",
                defaultValue: "%@ no longer exists. There is nothing left to delete.",
                comment: "Extra-gate body for not_found; argument is the target ref"
            ), ref)
        }

        static let gateEdgeLockedTitle = LocalizedStringResource(
            "deleteImpact.gate.edgeLocked.title",
            defaultValue: "This observation is part of a connection",
            comment: "Extra-gate title for edge_locked"
        )
        static let gateEdgeLockedBody = LocalizedStringResource(
            "deleteImpact.gate.edgeLocked.body",
            defaultValue: "It ties a bridge to its endpoints, so you can’t delete it here. Delete the bridge on the evidence graph instead.",
            comment: "Extra-gate body for edge_locked"
        )

        static let gateOriginLockedTitle = LocalizedStringResource(
            "deleteImpact.gate.originLocked.title",
            defaultValue: "This is built-in vocabulary",
            comment: "Extra-gate title for origin_locked"
        )
        static let gateOriginLockedBody = LocalizedStringResource(
            "deleteImpact.gate.originLocked.body",
            defaultValue: "Provenencia-seeded properties and terms can’t be deleted. Plugin vocabulary is removed from the plugin manager, not here.",
            comment: "Extra-gate body for origin_locked"
        )

        static let gateLastGraphTitle = LocalizedStringResource(
            "deleteImpact.gate.lastGraph.title",
            defaultValue: "This is the source’s only evidence graph",
            comment: "Extra-gate title for last_graph"
        )
        static let gateLastGraphBody = LocalizedStringResource(
            "deleteImpact.gate.lastGraph.body",
            defaultValue: "A source keeps at least one evidence graph. Use Add evidence graph to make another, then delete this one. A new evidence graph needs an artifact.",
            comment: "Extra-gate body for last_graph"
        )

        static let gateInfraTitle = LocalizedStringResource(
            "deleteImpact.gate.infra.title",
            defaultValue: "This can’t be deleted here",
            comment: "Extra-gate title for infra"
        )
        static let gateInfraBody = LocalizedStringResource(
            "deleteImpact.gate.infra.body",
            defaultValue: "This record is part of the project itself, not a research record.",
            comment: "Extra-gate body for infra"
        )

        static let gateUnknownTitle = LocalizedStringResource(
            "deleteImpact.gate.unknown.title",
            defaultValue: "Not available right now",
            comment: "Fallback extra-gate title"
        )
        static func gateUnknownBody(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.gate.unknown.body",
                defaultValue: "%@ can’t be deleted right now.",
                comment: "Fallback extra-gate body; argument is the target ref"
            ), ref)
        }

        static func summaryAllowed(noun: String, ref: String, title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.summary.allowed",
                defaultValue: "Delete %1$@ %2$@, %3$@. This erases it and can’t be undone.",
                comment: "VoiceOver for allowed delete; arguments are noun, ref, title"
            ), noun, ref, title)
        }

        static func summaryBlocked(noun: String, ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.summary.blocked",
                defaultValue: "Blocked. You can’t delete %1$@ %2$@.",
                comment: "VoiceOver lead-in for a blocked delete; arguments are noun and ref"
            ), noun, ref)
        }

        static func summaryGroup(heading: String, refs: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.summary.group",
                defaultValue: "%1$@: %2$@.",
                comment: "VoiceOver one inbound group; arguments are heading and comma-separated refs"
            ), heading, refs)
        }

        static func summaryMore(count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.summary.more",
                defaultValue: ", and %lld more",
                comment: "VoiceOver remainder after the first named refs"
            ), count)
        }

        static func rowAccessibility(ref: String, title: String) -> String {
            return L10n.format(LocalizedStringResource(
                "deleteImpact.row.goTo",
                defaultValue: "%1$@, %2$@. Go to it.",
                comment: "Blocker row accessibility; arguments are ref and title"
            ), ref, title)
        }
    }

    /// Event title templates (S9-22). `EventTitleDisplay` fills them. The
    /// type word is the product name for the type key, else the catalog
    /// label, else `fallbackType` when the event has no type.
    enum EventTitle {
        static func ofOne(type: String, subject: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "eventTitle.ofOne",
                defaultValue: "%1$@ of %2$@",
                comment: "Event title for one subject. Arguments are the type word, then the subject."
            )
            return L10n.format(resource, locale: locale, type, subject)
        }

        static func couple(type: String, a: String, b: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "eventTitle.couple",
                defaultValue: "%1$@ of %2$@ and %3$@",
                comment: "Event title for exactly two subjects. Arguments are the type word, then the two people."
            )
            return L10n.format(resource, locale: locale, type, a, b)
        }

        static func etAl(type: String, first: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "eventTitle.etAl",
                defaultValue: "%1$@ of %2$@ et al.",
                comment: "Event title for three or more subjects. Arguments are the type word, then the first subject."
            )
            return L10n.format(resource, locale: locale, type, first)
        }

        static func atPlace(type: String, place: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "eventTitle.atPlace",
                defaultValue: "%1$@ at %2$@",
                comment: "Event title when there is no recorded name, subject, or label, and there is a place. Arguments are the type word, then the place."
            )
            return L10n.format(resource, locale: locale, type, place)
        }

        static func unspecified(type: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "eventTitle.unspecified",
                defaultValue: "Unspecified %@",
                comment: "Event title when there is no recorded name, subject, label, or place. Argument is the type word."
            )
            return L10n.format(resource, locale: locale, type)
        }

        static let unnamedPerson = LocalizedStringResource(
            "eventTitle.unnamedPerson",
            defaultValue: "unnamed person",
            comment: "Subject name in an event title when that person has no reconciled name"
        )

        static let fallbackType = LocalizedStringResource(
            "eventTitle.fallbackType",
            defaultValue: "Event",
            comment: "Event title type word when the event has no event type"
        )
    }

    /// Conclusion detail copy (S9-15, S9-16): field states, auto-reconciler
    /// outcomes and the Person page. `ReconciledValueDisplay`
    /// and `PersonDetailContent` compose them.
    enum Conclusions {
        static let stateEmpty = LocalizedStringResource(
            "conclusions.state.empty",
            defaultValue: "Nothing recorded",
            comment: "Empty Conclusion field with no specific wording for its Property"
        )

        static let likenessValue = LocalizedStringResource(
            "conclusions.value.likeness",
            defaultValue: "Likeness",
            comment: "A likeness value worded as text where no crop is drawn"
        )

        static let countConcluded = LocalizedStringResource(
            "conclusions.count.concluded",
            defaultValue: "by you",
            comment: "Support column of a concluded Conclusion field: the researcher set the value"
        )

        static let outcomeKept = LocalizedStringResource(
            "conclusions.outcome.kept",
            defaultValue: "kept",
            comment: "Auto-reconciler outcome: the record counted toward the value shown"
        )

        static let outcomeFolded = LocalizedStringResource(
            "conclusions.outcome.folded",
            defaultValue: "folded",
            comment: "Auto-reconciler outcome: the record's value was merged into another value"
        )

        static let outcomeOutvoted = LocalizedStringResource(
            "conclusions.outcome.outvoted",
            defaultValue: "outvoted",
            comment: "Auto-reconciler outcome: more Sources read another spelling"
        )

        static let outcomeWeak = LocalizedStringResource(
            "conclusions.outcome.weak",
            defaultValue: "weak",
            comment: "Auto-reconciler outcome: weak evidence that stronger evidence disagrees with"
        )

        static let outcomeDenied = LocalizedStringResource(
            "conclusions.outcome.denied",
            defaultValue: "denied",
            comment: "Auto-reconciler outcome: a stronger negative record says the value is wrong"
        )

        static let outcomeProvisional = LocalizedStringResource(
            "conclusions.outcome.provisional",
            defaultValue: "provisional record",
            comment: "Auto-reconciler outcome: the record's Subject is only provisionally linked to this person, so it is reasoning only"
        )

        static let outcomeNoEvidence = LocalizedStringResource(
            "conclusions.outcome.noEvidence",
            defaultValue: "no usable value",
            comment: "Auto-reconciler outcome: the record states nothing usable for this field, such as a name without parts"
        )

        static let outcomeAgainst = LocalizedStringResource(
            "conclusions.outcome.against",
            defaultValue: "disagrees · did not eliminate",
            comment: "Auto-reconciler outcome of a negative record that eliminated nothing; it still counts against the value"
        )

        static let weakLowTrustSource = LocalizedStringResource(
            "conclusions.weak.lowTrustSource",
            defaultValue: "low-trust Source",
            comment: "Why evidence is weak: the Source's credibility is below standard"
        )

        static let weakUncertainTranscription = LocalizedStringResource(
            "conclusions.weak.uncertainTranscription",
            defaultValue: "uncertain transcription",
            comment: "Why evidence is weak: the Citation's transcription is marked uncertain"
        )

        static let readAsNone = LocalizedStringResource(
            "conclusions.readAs.none",
            defaultValue: "—",
            comment: "Provenance table, Read as column: the record states nothing for this field"
        )

        static func provenanceOpen(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.provenance.open",
                defaultValue: "Provenance of %@",
                comment: "Tooltip and VoiceOver label of the control that opens the records behind a field's value; argument is the field label"
            ), label)
        }

        static let citationLineSeparator = LocalizedStringResource(
            "conclusions.citationLine.separator",
            defaultValue: ", ",
            comment: "Joins the parts of a record's citation line (Source, Artifact, Citation, page)"
        )

        static func citationPagePrinted(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.citationLine.pagePrinted",
                defaultValue: "p. %@",
                comment: "Citation line: the page's printed label; argument is the label"
            ), label)
        }

        static func citationPageImage(_ page: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.citationLine.pageImage",
                defaultValue: "image %lld",
                comment: "Citation line: the page of the digital image when the page has no printed label; argument is the page number"
            ), page)
        }

        static let openEvent = LocalizedStringResource(
            "conclusions.detail.openEvent",
            defaultValue: "Open event",
            comment: "Icon button on a Person's birth or death date row that opens the event the date is read from"
        )

        static func openPlace(_ place: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.detail.openPlace",
                defaultValue: "Open %@",
                comment: "Icon button on a derived place row that opens the Place page; argument is the place name"
            ), place)
        }

        static func lifeSpan(born: String, died: String, locale: Locale = .autoupdatingCurrent) -> String {
            let resource = LocalizedStringResource(
                "conclusions.life.span",
                defaultValue: "%1$@ – %2$@",
                comment: "A row's two known ends with spaces round the dash: a Person's birth and death, or a Place's period and its related places' periods. Arguments are the two formatted dates."
            )
            return L10n.format(resource, locale: locale, born, died)
        }

        static func lifeSpanOpen(born: String) -> String {
            let resource = LocalizedStringResource(
                "conclusions.life.spanOpen",
                defaultValue: "%@ –",
                comment: "Persons row with a birth and no death: the birth date and an open dash. Argument is the formatted date."
            )
            return L10n.format(resource, born)
        }

        static func lifeSpanDeathOnly(died: String) -> String {
            let resource = LocalizedStringResource(
                "conclusions.life.spanDeathOnly",
                defaultValue: "– %@",
                comment: "Persons row with a death and no birth: an open dash, then the death date, so it doesn't read as a birth. Argument is the formatted date."
            )
            return L10n.format(resource, died)
        }

        static func lifePlaceDeathOnly(died: String) -> String {
            let resource = LocalizedStringResource(
                "conclusions.life.placeDeathOnly",
                defaultValue: "→ %@",
                comment: "Persons row with a death place and no birth place: the arrow marks it as where they died. Argument is the place name."
            )
            return L10n.format(resource, died)
        }

        static func lifePlaces(born: String, died: String) -> String {
            let resource = LocalizedStringResource(
                "conclusions.life.places",
                defaultValue: "%1$@ → %2$@",
                comment: "Persons row: birth place, then death place. Arguments are the two place names."
            )
            return L10n.format(resource, born, died)
        }

        static let chainSeparator = LocalizedStringResource(
            "conclusions.place.chainSeparator",
            defaultValue: ", ",
            comment: "Separator between a Place and its parents in the parent chain (York, Upper Canada)"
        )

        static func chainOrPair(first: String, second: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.place.chainOr",
                defaultValue: "%1$@ or %2$@",
                comment: "Joins two simultaneous parent places when the date cannot pick one"
            ), first, second)
        }

        static let placeSucceeded = LocalizedStringResource(
            "conclusions.place.succeeded",
            defaultValue: "Succeeded",
            comment: "Role on a Succession row: this Place succeeded the named Place"
        )

        static let placeSucceededBy = LocalizedStringResource(
            "conclusions.place.succeededBy",
            defaultValue: "Succeeded by",
            comment: "Role on a Succession row: this Place was succeeded by the named Place"
        )

        static func placeContainsMore(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.place.containsMore",
                defaultValue: "%lld more",
                comment: "Remainder when Contains truncates a long list of child Places"
            ), count)
        }

        static func morePlaces(count: Int) -> String {
            let resource = LocalizedStringResource(
                "conclusions.a11y.morePlaces",
                defaultValue: "%lld more places",
                comment: "VoiceOver: other places a row stands for beyond the one it shows. Argument is the count."
            )
            return L10n.format(resource, count)
        }

        static let pageSectionVitals = LocalizedStringResource(
            "conclusions.section.vitals",
            defaultValue: "Vitals",
            comment: "Name of the Vitals section of a Person page: the Person's fields"
        )

        static let pageSectionFamily = LocalizedStringResource(
            "conclusions.section.family",
            defaultValue: "Family",
            comment: "Name of the Family section of a Person page"
        )

        static let pageSectionTimeline = LocalizedStringResource(
            "conclusions.section.timeline",
            defaultValue: "Timeline",
            comment: "Name of the Timeline section of a Person page"
        )

        static let pageSectionGallery = LocalizedStringResource(
            "conclusions.section.gallery",
            defaultValue: "Gallery",
            comment: "Name of the Gallery section of a Person page: its likenesses"
        )

        static let pageSectionSources = LocalizedStringResource(
            "conclusions.section.sources",
            defaultValue: "Sources",
            comment: "Name of the Sources section of a Person page"
        )

        static let pageSectionsLabel = LocalizedStringResource(
            "conclusions.sections",
            defaultValue: "Sections",
            comment: "VoiceOver label of the control that switches the sections of a record page"
        )

        static let galleryEmptyTitle = LocalizedStringResource(
            "conclusions.gallery.empty.title",
            defaultValue: "No likenesses yet",
            comment: "Title of the empty Gallery section of a Person page"
        )

        static let galleryEmptyMessage = LocalizedStringResource(
            "conclusions.gallery.empty.message",
            defaultValue: "A likeness is drawn on a Citation’s image — draw one there and it appears here.",
            comment: "Message of the empty Gallery section of a Person page"
        )

        static let detailRefreshing = LocalizedStringResource(
            "conclusions.detail.refreshing",
            defaultValue: "Refreshing",
            comment: "Shown beside a small spinner while a record page re-reads its data"
        )

        static let pageReadErrorTitle = LocalizedStringResource(
            "conclusions.detail.errorTitle",
            defaultValue: "This page could not be read",
            comment: "Title of the Callout shown when a record page could not be read or re-read"
        )

        /// The line a record page leaves with when its record was deleted or merged.
        /// The kind of the page supplies it; a kind without its own line says the generic one.
        static func goneNotice(section: WorkspaceSection) -> LocalizedStringResource {
            section.primaryKind?.descriptor.copy.goneNotice ?? L10n.Errors.conclusionDetailsNotFound
        }

        static let researchLabelCaption = LocalizedStringResource(
            "conclusions.researchLabel.caption",
            defaultValue: "Research label",
            comment: "Caption over the research label slot in a record page's header"
        )

        static let researchLabelAdd = LocalizedStringResource(
            "conclusions.researchLabel.add",
            defaultValue: "Add research label",
            comment: "Button in a record page's header that adds a research label; also the title of the add dialog"
        )

        static let researchLabelEditTitle = LocalizedStringResource(
            "conclusions.researchLabel.editTitle",
            defaultValue: "Edit research label",
            comment: "Title of the dialog that edits a record's research label"
        )

        static let researchLabelEdit = LocalizedStringResource(
            "conclusions.researchLabel.edit",
            defaultValue: "Edit research label",
            comment: "Accessibility label and tooltip of the pencil beside a record's research label"
        )

        static let researchLabelField = LocalizedStringResource(
            "conclusions.researchLabel.field",
            defaultValue: "Research label",
            comment: "Field label in the research label dialog"
        )

        static let researchLabelPlaceholder = LocalizedStringResource(
            "conclusions.researchLabel.placeholder",
            defaultValue: "e.g., Mother of John Smith, The Smith Homestead, Smith Family Immigration from England",
            comment: "Placeholder of the research label field"
        )

        static let researchLabelSave = LocalizedStringResource(
            "conclusions.researchLabel.save",
            defaultValue: "Save",
            comment: "Confirm button of the research label dialog"
        )

        static let researchLabelCancel = LocalizedStringResource(
            "conclusions.researchLabel.cancel",
            defaultValue: "Cancel",
            comment: "Cancel button of the research label dialog"
        )

        static let researchLabelSaveError = LocalizedStringResource(
            "conclusions.researchLabel.saveError",
            defaultValue: "The research label could not be saved. Try again.",
            comment: "Danger notice in the research label dialog when the save failed"
        )

        static func researchLabelA11y(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.researchLabel.a11y",
                defaultValue: "Research label, %@",
                comment: "VoiceOver label of the research label slot in a record page's header; argument is the label"
            ), label)
        }

        static func pageSectionLeaf(_ title: String, _ section: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.section.leaf",
                defaultValue: "%1$@ · %2$@",
                comment: "Back menu entry for a section of a record page; arguments are the record's title and the section name"
            ), title, section)
        }

        static func sectionShownAnnouncement(_ section: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sectionShownAnnouncement",
                defaultValue: "%@ shown.",
                comment: "VoiceOver announcement after a record page's section switcher opens a section; the argument is the section's name"
            ), section)
        }

        static let detailsSection = LocalizedStringResource(
            "conclusions.detail.details",
            defaultValue: "Details",
            comment: "Section heading over a Person's fields"
        )

        static let likenessesSection = LocalizedStringResource(
            "conclusions.detail.likenesses",
            defaultValue: "Likenesses",
            comment: "Section heading over a Person's likeness crops"
        )

        static func likenessesCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "conclusions.detail.likenessesCount",
                defaultValue: "%lld likenesses",
                comment: "Likenesses section count on a Person page; argument is likeness count"
            ), count)
        }

        static let personLikenessThumb = LocalizedStringResource(
            "conclusions.person.likeness",
            defaultValue: "Likeness",
            comment: "Label of the Person page header thumb when it shows a likeness no gallery tile matches"
        )

        static let likenessViewHint = LocalizedStringResource(
            "conclusions.person.likenessView",
            defaultValue: "Opens the likeness in the viewer",
            comment: "Spoken hint of a likeness tile's image button in a Person's gallery"
        )

        /// "Likeness of {person}" — the title of the likeness viewer.
        static func likenessViewerTitle(_ person: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.likenessViewer.title",
                defaultValue: "Likeness of %@",
                comment: "Title of the likeness viewer over a Person page; the argument is the person's title"
            ), person)
        }

        /// "Likeness 2 of 7, from {citation line}" — the spoken label of the viewer's image.
        static func likenessViewerLabel(index: Int, count: Int, line: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.likenessViewer.label",
                defaultValue: "Likeness %1$lld of %2$lld, from %3$@",
                comment: "Accessibility label of the likeness viewer's image; arguments are the 1-based position, the count of likenesses and the citation line"
            ), index, count, line)
        }

        /// "Likeness 1 of 7, from {citation line}, portrait" — the spoken label of the portrait's image in the viewer.
        static func likenessViewerLabelLead(index: Int, count: Int, line: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.likenessViewer.labelLead",
                defaultValue: "Likeness %1$lld of %2$lld, from %3$@, portrait",
                comment: "Accessibility label of the likeness viewer's image when it shows the portrait; arguments are the 1-based position, the count of likenesses and the citation line"
            ), index, count, line)
        }

        static let likenessViewerImageUnavailable = LocalizedStringResource(
            "conclusions.person.likenessViewer.imageUnavailable",
            defaultValue: "Image unavailable",
            comment: "Accessibility value of the likeness viewer's image when the file is missing or could not be shown"
        )

        static let likenessViewerPrevious = LocalizedStringResource(
            "conclusions.person.likenessViewer.previous",
            defaultValue: "Previous likeness",
            comment: "Label of the likeness viewer's previous button"
        )

        static let likenessViewerNext = LocalizedStringResource(
            "conclusions.person.likenessViewer.next",
            defaultValue: "Next likeness",
            comment: "Label of the likeness viewer's next button"
        )

        static let likenessViewerClose = LocalizedStringResource(
            "conclusions.person.likenessViewer.close",
            defaultValue: "Close the viewer",
            comment: "Label of the likeness viewer's close button"
        )

        /// "Likeness from {Source title or citation line}" — the header thumb's and a gallery tile's spoken label.
        static func likenessLabel(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.likenessFrom",
                defaultValue: "Likeness from %@",
                comment: "Accessibility label of the Person page header thumb when it shows a likeness; the argument is that likeness's Source title (the header thumb) or citation line (a gallery tile)"
            ), source)
        }

        /// "Likeness from {citation line}, portrait" — the spoken label of the portrait's tile.
        static func likenessTileLabelLead(_ citation: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.likenessTile.lead",
                defaultValue: "Likeness from %@, portrait",
                comment: "Accessibility label of the portrait's tile in a Person's gallery; the argument is the citation line"
            ), citation)
        }

        static let familyThisPerson = LocalizedStringResource(
            "conclusions.family.thisPerson",
            defaultValue: "This person",
            comment: "The label of the person's group with no parents and no siblings in the Family section."
        )

        static let familyRoleParent = LocalizedStringResource(
            "conclusions.family.role.parent",
            defaultValue: "Parent",
            comment: "VoiceOver role of a parent's tile in the Family section"
        )

        static let familyRoleSibling = LocalizedStringResource(
            "conclusions.family.role.sibling",
            defaultValue: "Sibling",
            comment: "VoiceOver role of a sibling's tile in the Family section"
        )

        static let familyRolePartner = LocalizedStringResource(
            "conclusions.family.role.partner",
            defaultValue: "Partner",
            comment: "VoiceOver role of a partner's tile in the Family section"
        )

        static let familyRoleChild = LocalizedStringResource(
            "conclusions.family.role.child",
            defaultValue: "Child",
            comment: "VoiceOver role of a child's tile in the Family section"
        )

        static let familyCaptionParent = LocalizedStringResource(
            "conclusions.family.caption.parent",
            defaultValue: "Parent",
            comment: "Caption over a single parent in the Family section (drawn in capitals)"
        )

        static let familyCaptionParents = LocalizedStringResource(
            "conclusions.family.caption.parents",
            defaultValue: "Parents",
            comment: "Caption over a pair of parents in the Family section (drawn in capitals)"
        )

        static let familyCaptionSiblings = LocalizedStringResource(
            "conclusions.family.caption.siblings",
            defaultValue: "Siblings",
            comment: "Caption over the person and siblings with no recorded parents in the Family section (drawn in capitals)"
        )

        static let familyCaptionSharedParent = LocalizedStringResource(
            "conclusions.family.caption.sharedParent",
            defaultValue: "Shared parent",
            comment: "Caption over a group of siblings who share one parent with the person in the Family section (drawn in capitals)"
        )

        static let familyCaptionSharedParents = LocalizedStringResource(
            "conclusions.family.caption.sharedParents",
            defaultValue: "Shared parents",
            comment: "Caption over a group of siblings who share several parents with the person, but not all of the person's, in the Family section (drawn in capitals)"
        )

        static let familyCaptionOtherSiblings = LocalizedStringResource(
            "conclusions.family.caption.otherSiblings",
            defaultValue: "Other siblings",
            comment: "Caption over siblings with no recorded parent in common with the person in the Family section (drawn in capitals)"
        )

        static let familyGroupThisPersonSiblingsAndParents = LocalizedStringResource(
            "conclusions.family.group.thisPersonSiblingsAndParents",
            defaultValue: "This person, siblings and parents",
            comment: "VoiceOver label of the group holding the person, their parents and their siblings in the Family section"
        )

        static let familyGroupThisPersonAndParents = LocalizedStringResource(
            "conclusions.family.group.thisPersonAndParents",
            defaultValue: "This person and parents",
            comment: "VoiceOver label of the group holding the person and their parents, with no sibling, in the Family section"
        )

        static let familyGroupThisPersonSiblingsAndParent = LocalizedStringResource(
            "conclusions.family.group.thisPersonSiblingsAndParent",
            defaultValue: "This person, siblings and parent",
            comment: "VoiceOver label of the group holding the person, their one parent and their siblings in the Family section"
        )

        static let familyGroupThisPersonAndParent = LocalizedStringResource(
            "conclusions.family.group.thisPersonAndParent",
            defaultValue: "This person and parent",
            comment: "VoiceOver label of the group holding the person and their one parent, with no sibling, in the Family section"
        )

        static func familyGroupChildrenOf(_ parents: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.family.group.childrenOf",
                defaultValue: "Children of %@",
                comment: "VoiceOver label of a group of siblings under parents they share with the person in the Family section; argument is the parents' names"
            ), parents)
        }

        static let familyCaptionPartner = LocalizedStringResource(
            "conclusions.family.caption.partner",
            defaultValue: "Partner",
            comment: "Caption over one partner with no children in the Family section (drawn in capitals)"
        )

        static let familyCaptionPartners = LocalizedStringResource(
            "conclusions.family.caption.partners",
            defaultValue: "Partners",
            comment: "Caption over several partners with no children in the Family section (drawn in capitals)"
        )

        static let familyCaptionPartnerAndChildren = LocalizedStringResource(
            "conclusions.family.caption.partnerAndChildren",
            defaultValue: "Partner and children",
            comment: "Caption over one partner and the children in the Family section (drawn in capitals)"
        )

        static let familyCaptionPartnersAndChildren = LocalizedStringResource(
            "conclusions.family.caption.partnersAndChildren",
            defaultValue: "Partners and children",
            comment: "Caption over several partners and their children in the Family section (drawn in capitals)"
        )

        static let familyCaptionChildren = LocalizedStringResource(
            "conclusions.family.caption.children",
            defaultValue: "Children",
            comment: "Caption over children with no recorded partner in the Family section (drawn in capitals)"
        )

        static let familyGroupThisPersonAndSiblings = LocalizedStringResource(
            "conclusions.family.group.thisPersonAndSiblings",
            defaultValue: "This person and siblings",
            comment: "VoiceOver label of the group holding the person and their siblings in the Family section"
        )

        static func familyGroupPartner(_ name: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.family.group.partner",
                defaultValue: "Partner %@",
                comment: "VoiceOver label of a partner's group with no children in the Family section; argument is the partner's name"
            ), name)
        }

        static func familyGroupPartnerAndChildren(_ name: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.family.group.partnerAndChildren",
                defaultValue: "Partner %@ and children",
                comment: "VoiceOver label of a partner's group with children in the Family section; argument is the partner's name"
            ), name)
        }

        static let familyEmptyTitle = LocalizedStringResource(
            "conclusions.family.emptyTitle",
            defaultValue: "No family yet",
            comment: "Title of the empty Family section of a Person page"
        )

        static let familyEmptyMessage = LocalizedStringResource(
            "conclusions.family.emptyMessage",
            defaultValue: "Relatives appear here when people linked to this person in an Evidence graph are promoted.",
            comment: "Message of the empty Family section of a Person page"
        )

        static let familyErrorTitle = LocalizedStringResource(
            "conclusions.family.errorTitle",
            defaultValue: "Family could not be read",
            comment: "Title of the Callout shown when a Person's Family section could not be read"
        )

        static let timelineEmptyTitle = LocalizedStringResource(
            "conclusions.timeline.emptyTitle",
            defaultValue: "No events yet",
            comment: "Title of the empty Timeline section of a Person page"
        )

        static let recordLinksTitle = LocalizedStringResource(
            "conclusions.recordLinks.title",
            defaultValue: "How the records connect",
            comment: "Title of the diagram beside a Person's Sources rows"
        )

        static let recordLinksCaption = LocalizedStringResource(
            "conclusions.recordLinks.caption",
            defaultValue: "An arc per shared person · thick when 2+ facts agree",
            comment: "Caption under the record links diagram's title"
        )

        static let recordLinksNotCounted = LocalizedStringResource(
            "conclusions.recordLinks.notCounted",
            defaultValue: "Too many records to compare. The links between them are not drawn.",
            comment: "Note in place of the record links caption when the engine did not compare the records"
        )

        static let recordLinksPartial = LocalizedStringResource(
            "conclusions.recordLinks.partial",
            defaultValue: "Too many records to draw them all. Some records and links are left out.",
            comment: "Note in place of the record links caption when the diagram leaves records or links out"
        )

        static let recordLinksErrorTitle = LocalizedStringResource(
            "conclusions.recordLinks.errorTitle",
            defaultValue: "The connections could not be read",
            comment: "Title of the Callout shown when a Person's record links could not be read"
        )

        static let recordLinksOneRecord = LocalizedStringResource(
            "conclusions.recordLinks.oneRecord",
            defaultValue: "One record — nothing to connect yet",
            comment: "Line under the record links diagram of a person with one record"
        )

        static func recordLinksNodeHelp(graph: String, source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.recordLinks.nodeHelp",
                defaultValue: "%1$@ — %2$@",
                comment: "Help tag of a record in the record links diagram; arguments are the graph's name and the Source's title"
            ), graph, source)
        }

        static func recordLinksGroupAccessibility(count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.recordLinks.groupAccessibility",
                defaultValue: "How the records connect, %#@records@",
                comment: "Spoken label of the record links diagram; argument is the number of records"
            ), count)
        }

        static func recordLinksNodeAccessibility(ref: String, graph: String, source: String, connected: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.recordLinks.nodeAccessibility",
                defaultValue: "%1$@, %2$@, %3$@, connected to %#@records@",
                comment: "Spoken label of a record in the record links diagram that shares a person with others; arguments are the node's label, the graph's name, the Source's title and the number of records it connects to"
            ), ref, graph, source, connected)
        }

        static func recordLinksNodeApartAccessibility(ref: String, graph: String, source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.recordLinks.nodeApartAccessibility",
                defaultValue: "%1$@, %2$@, %3$@, shares no one",
                comment: "Spoken label of a record in the record links diagram that shares no person with another; arguments are the node's label, the graph's name and the Source's title"
            ), ref, graph, source)
        }

        static func recordLinksNodeUncountedAccessibility(ref: String, graph: String, source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.recordLinks.nodeUncountedAccessibility",
                defaultValue: "%1$@, %2$@, %3$@",
                comment: "Spoken label of a record in the record links diagram when the records were not compared; arguments are the node's label, the graph's name and the Source's title"
            ), ref, graph, source)
        }

        static let sourcesColumnSource = LocalizedStringResource(
            "conclusions.sources.columnSource",
            defaultValue: "Source",
            comment: "Column heading over the title of each Source on a Person's Sources section"
        )

        static let sourcesColumnType = LocalizedStringResource(
            "conclusions.sources.columnType",
            defaultValue: "Type",
            comment: "Column heading over the type of each Source on a Person's Sources section"
        )

        static let sourcesColumnDate = LocalizedStringResource(
            "conclusions.sources.columnDate",
            defaultValue: "Published",
            comment: "Column heading over the published date of each Source on a Person's Sources section"
        )

        static let sourcesColumnRef = LocalizedStringResource(
            "conclusions.sources.columnRef",
            defaultValue: "Ref",
            comment: "Column heading over the ref of each Source on a Person's Sources section"
        )

        static let sourcesEmptyMessage = LocalizedStringResource(
            "conclusions.sources.emptyMessage",
            defaultValue: "This person has no promoted records.",
            comment: "Message of the empty Sources section of a Person page"
        )

        static let sourcesEmptyTitle = LocalizedStringResource(
            "conclusions.sources.emptyTitle",
            defaultValue: "No records",
            comment: "Title of the empty Sources section of a Person page"
        )

        static let sourcesErrorTitle = LocalizedStringResource(
            "conclusions.sources.errorTitle",
            defaultValue: "Sources could not be read",
            comment: "Title of the Callout shown when a Person's Sources section could not be read"
        )

        static func sourcesOpenSource(_ title: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sources.openSource",
                defaultValue: "Open %@",
                comment: "Spoken label of a Source's title link on a Person's Sources section; argument is the Source title"
            ), title)
        }

        static func sourcesUnpromoteAccessibility(graph: String, subject: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sources.unpromoteAccessibility",
                defaultValue: "Unpromote %1$@, record %2$@, %3$@",
                comment: "Spoken label of the Unpromote button on a record's line on a Person's Sources section; arguments are the graph's name, the record's name and the record's ref"
            ), graph, subject, ref)
        }

        static func sourcesOpenGraph(graph: String, subject: String, ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sources.openGraph",
                defaultValue: "Open %1$@, record %2$@, %3$@",
                comment: "Spoken label of a record's Evidence graph link on a Person's Sources section; arguments are the graph's name, the record's name and the record's ref"
            ), graph, subject, ref)
        }

        static let timelineEmptyMessage = LocalizedStringResource(
            "conclusions.timeline.emptyMessage",
            defaultValue: "Events appear here when events this person took part in are promoted from an Evidence graph.",
            comment: "Message of the empty Timeline section of a Person page"
        )

        static let timelineErrorTitle = LocalizedStringResource(
            "conclusions.timeline.errorTitle",
            defaultValue: "Timeline could not be read",
            comment: "Title of the Callout shown when a Person's Timeline section could not be read"
        )

        static let timelineUndatedHint = LocalizedStringResource(
            "conclusions.timeline.undatedHint",
            defaultValue: "No date, so no place on the line",
            comment: "Hint under the Undated heading of the Timeline: these events have no place on the lifeline"
        )

        static func timelineAgeRange(lo: Int, hi: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageRange",
                defaultValue: "%1$lld–%2$lld",
                comment: "Age at an event when the dates leave it uncertain; arguments are the lowest and highest possible age in years"
            ), lo, hi)
        }

        static func timelineAgeHelp(_ age: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageHelp",
                defaultValue: "Age %@",
                comment: "Tooltip of a Timeline row's age flag; argument is the age as shown on the flag"
            ), age)
        }

        static let timelineAgeUnknown = LocalizedStringResource(
            "conclusions.timeline.ageUnknown",
            defaultValue: "Age unknown",
            comment: "Tooltip of a Timeline row's age flag when the person's age on the event cannot be told"
        )

        static func timelineAgeSpoken(_ age: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageSpoken",
                defaultValue: "age %@",
                comment: "VoiceOver tail of a Timeline row: the person's age on the event; argument is the age as shown on the flag"
            ), age)
        }

        static func timelineAgeAtMost(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtMost",
                defaultValue: "≤ %lld",
                comment: "Age flag of a Timeline row when only the highest possible age is known (the event or birth is dated before or after); argument is that age in years"
            ), age)
        }

        static func timelineAgeAtLeast(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtLeast",
                defaultValue: "≥ %lld",
                comment: "Age flag of a Timeline row when only the lowest possible age is known (the event or birth is dated before or after); argument is that age in years"
            ), age)
        }

        static func timelineAgeAtMostHelp(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtMostHelp",
                defaultValue: "Age at most %lld",
                comment: "Tooltip of a Timeline row's age flag when only the highest possible age is known; argument is that age in years"
            ), age)
        }

        static func timelineAgeAtLeastHelp(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtLeastHelp",
                defaultValue: "Age at least %lld",
                comment: "Tooltip of a Timeline row's age flag when only the lowest possible age is known; argument is that age in years"
            ), age)
        }

        static func timelineAgeAtMostSpoken(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtMostSpoken",
                defaultValue: "age at most %lld",
                comment: "VoiceOver tail of a Timeline row when only the highest possible age on the event is known; argument is that age in years"
            ), age)
        }

        static func timelineAgeAtLeastSpoken(_ age: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageAtLeastSpoken",
                defaultValue: "age at least %lld",
                comment: "VoiceOver tail of a Timeline row when only the lowest possible age on the event is known; argument is that age in years"
            ), age)
        }

        static func timelineAgeSpokenRange(lo: Int, hi: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.ageSpokenRange",
                defaultValue: "age %1$lld to %2$lld",
                comment: "VoiceOver tail of a Timeline row when the age on the event is uncertain; arguments are the lowest and highest possible age in years"
            ), lo, hi)
        }

        static func timelineAsRole(_ roles: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.asRole",
                defaultValue: "as %@",
                comment: "VoiceOver tail of a Timeline row: the person's role on the event; argument is the role names"
            ), roles)
        }

        static let timelineVia = LocalizedStringResource(
            "conclusions.timeline.via",
            defaultValue: "via %@",
            comment: "A Timeline row reached through an organization: the organization's title on screen, or every such title joined for VoiceOver"
        )

        static func timelineViaSpoken(_ titles: String) -> String {
            String(StyledFormat.attributed(timelineVia, [.init(text: titles)]).characters)
        }

        static func timelineOpenOrganization(_ title: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.timeline.openOrganization",
                defaultValue: "Open %@",
                comment: "Spoken label of an organization's link on a Timeline row; argument is the organization's title"
            ), title)
        }

        static let timelineBirthUnknown = LocalizedStringResource(
            "conclusions.timeline.birthUnknown",
            defaultValue: "Birth unknown",
            comment: "Timeline marker shown where the person's birth is not recorded"
        )

        static let timelineDeathUnknown = LocalizedStringResource(
            "conclusions.timeline.deathUnknown",
            defaultValue: "Death unknown",
            comment: "Timeline marker shown where the person's death is not recorded"
        )

        static let timelineUndated = LocalizedStringResource(
            "conclusions.timeline.undated",
            defaultValue: "Undated",
            comment: "Heading over the Timeline events that have no date"
        )

        static let portraitBadge = LocalizedStringResource(
            "conclusions.person.portraitBadge",
            defaultValue: "Portrait",
            comment: "Badge on the gallery likeness chosen as the Person's portrait"
        )

        static let useAsPortrait = LocalizedStringResource(
            "conclusions.person.useAsPortrait",
            defaultValue: "Use as portrait",
            comment: "Button under a gallery likeness that makes it the Person's portrait"
        )

        /// "Use the likeness from {Source title} as portrait" — the button's spoken label.
        static func useAsPortraitLabel(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.useAsPortraitLabel",
                defaultValue: "Use the likeness from %@ as portrait",
                comment: "Accessibility label of the button that makes a gallery likeness the Person's portrait; the argument is the Source title (or the Observation ref when the title is empty)"
            ), source)
        }

        static let useEarliestLikeness = LocalizedStringResource(
            "conclusions.person.useEarliestLikeness",
            defaultValue: "Use earliest likeness",
            comment: "Header thumb menu item and accessibility action that clears the Person's portrait"
        )

        static let portraitMenuTitle = LocalizedStringResource(
            "conclusions.person.portraitMenuTitle",
            defaultValue: "Person portrait",
            comment: "Title of the Person page header thumb menu"
        )

        static let portraitMenuHint = LocalizedStringResource(
            "conclusions.person.portraitMenuHint",
            defaultValue: "Right-click for portrait options",
            comment: "Help and accessibility hint on the Person page header thumb while a portrait is chosen"
        )

        static let toastPortraitUpdatedTitle = L10n.string(LocalizedStringResource(
            "conclusions.person.toastPortraitUpdatedTitle",
            defaultValue: "Portrait updated",
            comment: "Toast title after choosing or clearing the Person's portrait"
        ))

        static func toastPortraitChosenBody(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.person.toastPortraitChosenBody",
                defaultValue: "Using the likeness from %@ as the portrait.",
                comment: "Toast body after choosing a portrait; the argument is the tile's Source title"
            ), source)
        }

        static let toastPortraitEarliestBody = L10n.string(LocalizedStringResource(
            "conclusions.person.toastPortraitEarliestBody",
            defaultValue: "Using the earliest likeness as the portrait.",
            comment: "Toast body after clearing the portrait"
        ))

        static let picturesSection = LocalizedStringResource(
            "conclusions.detail.pictures",
            defaultValue: "Pictures",
            comment: "Section heading over an Event's or Place's picture crops"
        )

        static let affiliationsSection = LocalizedStringResource(
            "conclusions.detail.affiliations",
            defaultValue: "Affiliations",
            comment: "Section heading over the organizations a Person belongs to, other than households"
        )

        static let householdsSection = LocalizedStringResource(
            "conclusions.detail.households",
            defaultValue: "Households",
            comment: "Section heading over a Person's households"
        )

        static func organizationRowsCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "conclusions.detail.organizationRowsCount",
                defaultValue: "%lld",
                comment: "Rows in an Affiliations or Households block on a Person page; argument is organization count"
            ), count)
        }

        static func picturesCount(_ count: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "conclusions.detail.picturesCount",
                defaultValue: "%lld pictures",
                comment: "Pictures section count on an Event or Place page; argument is picture count"
            ), count)
        }

        static let pictureOpenTip = LocalizedStringResource(
            "conclusions.picture.open",
            defaultValue: "Open citation",
            comment: "Spoken hint of a picture tile's image button in an Event's or Place's gallery, and its tooltip"
        )

        /// "Picture from {citation line}, thumbnail" — the spoken label of the thumbnail's tile.
        static func pictureTileLabelLead(_ citation: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.picture.tile.lead",
                defaultValue: "Picture from %@, thumbnail",
                comment: "Accessibility label of the thumbnail's tile in an Event's or Place's gallery; the argument is the citation line"
            ), citation)
        }

        /// "Picture from {Source title or citation line}" — the header thumb's and a gallery tile's spoken label.
        static func pictureFrom(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.picture.from",
                defaultValue: "Picture from %@",
                comment: "Accessibility label of the Event or Place page header thumb when it shows a picture; the argument is that picture's Source title (the header thumb) or citation line (a gallery tile)"
            ), source)
        }

        static let eventPictureThumb = LocalizedStringResource(
            "conclusions.event.pictureThumb",
            defaultValue: "Event picture",
            comment: "Label of the Event page header thumb when it shows a picture"
        )

        static let placePictureThumb = LocalizedStringResource(
            "conclusions.place.pictureThumb",
            defaultValue: "Place picture",
            comment: "Label of the Place page header thumb when it shows a picture"
        )

        static let thumbnailBadge = LocalizedStringResource(
            "conclusions.thumbnail.badge",
            defaultValue: "Thumbnail",
            comment: "Badge on the gallery picture chosen as the Event's or Place's thumbnail"
        )

        static let useAsThumbnail = LocalizedStringResource(
            "conclusions.thumbnail.useAs",
            defaultValue: "Use as thumbnail",
            comment: "Button under a gallery picture that makes it the Event's or Place's thumbnail"
        )

        static func useAsThumbnailLabel(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.thumbnail.useAsLabel",
                defaultValue: "Use the picture from %@ as thumbnail",
                comment: "Accessibility label of the button that makes a gallery picture the thumbnail; the argument is the Source title (or the Observation ref when the title is empty)"
            ), source)
        }

        static let useEarliestPicture = LocalizedStringResource(
            "conclusions.thumbnail.useEarliest",
            defaultValue: "Use earliest picture",
            comment: "Header thumb menu item and accessibility action that clears the Event's or Place's thumbnail choice"
        )

        static let eventThumbnailMenuTitle = LocalizedStringResource(
            "conclusions.event.thumbnailMenuTitle",
            defaultValue: "Event thumbnail",
            comment: "Title of the Event page header thumb menu"
        )

        static let placeThumbnailMenuTitle = LocalizedStringResource(
            "conclusions.place.thumbnailMenuTitle",
            defaultValue: "Place thumbnail",
            comment: "Title of the Place page header thumb menu"
        )

        static let thumbnailMenuHint = LocalizedStringResource(
            "conclusions.thumbnail.menuHint",
            defaultValue: "Right-click for thumbnail options",
            comment: "Help and accessibility hint on the Event or Place page header thumb while a thumbnail is chosen"
        )

        static let toastThumbnailUpdatedTitle = L10n.string(LocalizedStringResource(
            "conclusions.thumbnail.toastTitle",
            defaultValue: "Thumbnail updated",
            comment: "Toast title after choosing or clearing an Event's or Place's thumbnail"
        ))

        static func toastThumbnailChosenBody(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.thumbnail.toastChosenBody",
                defaultValue: "Using the picture from %@ as the thumbnail.",
                comment: "Toast body after choosing a thumbnail; the argument is the tile's Source title"
            ), source)
        }

        static let toastThumbnailEarliestBody = L10n.string(LocalizedStringResource(
            "conclusions.thumbnail.toastEarliestBody",
            defaultValue: "Using the earliest picture as the thumbnail.",
            comment: "Toast body after clearing the thumbnail choice"
        ))

        static let eventNoImage = LocalizedStringResource(
            "conclusions.event.noImage",
            defaultValue: "No image recorded",
            comment: "Thumbnail placeholder on an Event page when no image is recorded"
        )

        static let placeNoImage = LocalizedStringResource(
            "conclusions.place.noImage",
            defaultValue: "No image recorded",
            comment: "Thumbnail placeholder on a Place page when no image is recorded"
        )

        static let organizationMark = LocalizedStringResource(
            "conclusions.organization.mark",
            defaultValue: "Organization",
            comment: "Spoken label of the organization mark in an Organization page's header; an organization has no pictures"
        )

        static let eventDate = LocalizedStringResource(
            "conclusions.event.date",
            defaultValue: "Date",
            comment: "Row label on an Event page"
        )

        static let eventPlace = LocalizedStringResource(
            "conclusions.event.place",
            defaultValue: "Place",
            comment: "Row label on an Event page"
        )

        static let emptyEventDate = LocalizedStringResource(
            "conclusions.event.emptyDate",
            defaultValue: "No date recorded",
            comment: "Empty Date row on an Event page"
        )

        static let emptyEventPlace = LocalizedStringResource(
            "conclusions.event.emptyPlace",
            defaultValue: "No place recorded",
            comment: "Empty Place row on an Event page until places are filled"
        )

        static let placeNames = LocalizedStringResource(
            "conclusions.place.names",
            defaultValue: "Names",
            comment: "Row label for a Place's toponyms"
        )

        static let emptyPlaceNames = LocalizedStringResource(
            "conclusions.place.emptyNames",
            defaultValue: "No names recorded",
            comment: "Empty Names row on a Place page"
        )

        static let organizationNames = LocalizedStringResource(
            "conclusions.organization.names",
            defaultValue: "Names",
            comment: "Row label for an Organization's names"
        )

        static let emptyOrganizationNames = LocalizedStringResource(
            "conclusions.organization.emptyNames",
            defaultValue: "No names recorded",
            comment: "Empty Names row on an Organization page"
        )

        static let organizationType = LocalizedStringResource(
            "conclusions.organization.type",
            defaultValue: "Type",
            comment: "Row label for an Organization's type"
        )

        static let organizationNoType = LocalizedStringResource(
            "conclusions.organization.noType",
            defaultValue: "No type recorded",
            comment: "Line under an Organization page's title, and its empty Type row, when no type is recorded"
        )

        static let placePeriod = LocalizedStringResource(
            "conclusions.place.period",
            defaultValue: "Period",
            comment: "Row label for when a Place was current"
        )

        static let emptyPlacePeriod = LocalizedStringResource(
            "conclusions.place.emptyPeriod",
            defaultValue: "No period recorded",
            comment: "Empty Period row on a Place page until periods are filled"
        )

        static let placeNoParent = LocalizedStringResource(
            "conclusions.place.noParent",
            defaultValue: "No parent place recorded",
            comment: "Header line when a Place has no parent in the hierarchy"
        )

        static let placePartOf = LocalizedStringResource(
            "conclusions.place.partOf",
            defaultValue: "Part of",
            comment: "Section heading for the places this Place belongs to"
        )

        static let placePartOfAside = LocalizedStringResource(
            "conclusions.place.partOfAside",
            defaultValue: "Span is when the link holds",
            comment: "Aside under the Part of heading on a Place page"
        )

        static let placePartOfEmpty = LocalizedStringResource(
            "conclusions.place.partOfEmpty",
            defaultValue: "Not part of any recorded place",
            comment: "Empty Part of section on a Place page"
        )

        static let placeContains = LocalizedStringResource(
            "conclusions.place.contains",
            defaultValue: "Contains",
            comment: "Section heading for the places inside this Place"
        )

        static let placeContainsAside = LocalizedStringResource(
            "conclusions.place.containsAside",
            defaultValue: "Direct children only",
            comment: "Aside under the Contains heading on a Place page"
        )

        static let placeContainsEmpty = LocalizedStringResource(
            "conclusions.place.containsEmpty",
            defaultValue: "No places recorded as part of this one",
            comment: "Empty Contains section on a Place page"
        )

        static let placeSuccession = LocalizedStringResource(
            "conclusions.place.succession",
            defaultValue: "Succession",
            comment: "Section heading for a Place's renames and mergers"
        )

        static let placeSuccessionAside = LocalizedStringResource(
            "conclusions.place.successionAside",
            defaultValue: "Renames and mergers · not part of the hierarchy",
            comment: "Aside under the Succession heading on a Place page"
        )

        static let placeSuccessionEmpty = LocalizedStringResource(
            "conclusions.place.successionEmpty",
            defaultValue: "No predecessor or successor recorded",
            comment: "Empty Succession section on a Place page"
        )

        static let personName = LocalizedStringResource(
            "conclusions.person.name",
            defaultValue: "Name",
            comment: "Row label on a Person page"
        )

        static let personBirthDate = LocalizedStringResource(
            "conclusions.person.birthDate",
            defaultValue: "Birth date",
            comment: "Row label on a Person page"
        )

        static let personBirthPlace = LocalizedStringResource(
            "conclusions.person.birthPlace",
            defaultValue: "Birth place",
            comment: "Row label on a Person page"
        )

        static let personDeathDate = LocalizedStringResource(
            "conclusions.person.deathDate",
            defaultValue: "Death date",
            comment: "Row label on a Person page"
        )

        static let personDeathPlace = LocalizedStringResource(
            "conclusions.person.deathPlace",
            defaultValue: "Death place",
            comment: "Row label on a Person page"
        )

        static let emptyName = LocalizedStringResource(
            "conclusions.empty.name",
            defaultValue: "No name recorded",
            comment: "Empty Name row on a Person page"
        )

        static let emptySexAtBirth = LocalizedStringResource(
            "conclusions.empty.sexAtBirth",
            defaultValue: "No sex at birth recorded",
            comment: "Empty Sex at birth row on a Person page"
        )

        static let emptyBirthDate = LocalizedStringResource(
            "conclusions.empty.birthDate",
            defaultValue: "No birth date recorded",
            comment: "Empty Birth date row on a Person page"
        )

        static let emptyBirthPlace = LocalizedStringResource(
            "conclusions.empty.birthPlace",
            defaultValue: "No birth place recorded",
            comment: "Empty Birth place row on a Person page"
        )

        static let emptyDeathDate = LocalizedStringResource(
            "conclusions.empty.deathDate",
            defaultValue: "No death date recorded",
            comment: "Empty Death date row on a Person page"
        )

        static let emptyDeathPlace = LocalizedStringResource(
            "conclusions.empty.deathPlace",
            defaultValue: "No death place recorded",
            comment: "Empty Death place row on a Person page"
        )

        static let a11yConcluded = LocalizedStringResource(
            "conclusions.a11y.concluded",
            defaultValue: "concluded",
            comment: "VoiceOver state of a concluded Conclusion field"
        )

        static func sourceCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sourceCount",
                defaultValue: "%lld Sources",
                comment: "How many Sources support a value; argument is the count"
            ), count)
        }

        static func againstCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.againstCount",
                defaultValue: "%lld records disagree",
                comment: "Negative records that count against a Conclusion field's value; argument is the count"
            ), count)
        }

        static func otherValues(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.otherValues",
                defaultValue: "%lld other values",
                comment: "Button on a mixed Conclusion field that shows its other values; argument is how many"
            ), count)
        }

        static func memberCount(_ count: Int) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.memberCount",
                defaultValue: "%lld records",
                comment: "Page header: how many records (Identity Claims) this person, event, place or organization has; argument is the count"
            ), count)
        }

        static func outcomeFoldedInto(_ value: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.outcome.foldedInto",
                defaultValue: "folded into %@",
                comment: "Auto-reconciler outcome: the record's value was merged into another; argument is that value"
            ), value)
        }

        static func outcomeOutvotedBy(_ support: Int, sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.outcome.outvotedBy",
                defaultValue: "outvoted (%1$lld of %2$@)",
                comment: "Auto-reconciler outcome: a majority read otherwise; arguments are the winning value's Source count and every voting Source as text (e.g. 3 Sources)"
            ), support, sources)
        }

        static func outcomeWeakBecause(_ causes: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.outcome.weakBecause",
                defaultValue: "weak · %@",
                comment: "Auto-reconciler outcome: weak evidence; argument lists why (low-trust Source, uncertain transcription)"
            ), causes)
        }

        static func outcomeDeniedBy(_ source: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.outcome.deniedBy",
                defaultValue: "denied by %@",
                comment: "Auto-reconciler outcome: a stronger negative record says the value is wrong; argument is that record's Source"
            ), source)
        }

        static func readAsNot(_ value: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.readAs.not",
                defaultValue: "not %@",
                comment: "Provenance table, Read as column: a negative record saying the value is not this; argument is the value"
            ), value)
        }

        static func otherValuesList(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.otherValues.list",
                defaultValue: "Other values of %@",
                comment: "VoiceOver label of a mixed field's other values; argument is the field label"
            ), label)
        }

        static func a11ySingle(_ sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.single",
                defaultValue: "single, %@",
                comment: "VoiceOver state of a field with one value from one Source; argument is the Source count text"
            ), sources)
        }

        static func a11yMerged(_ sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.merged",
                defaultValue: "merged from %@",
                comment: "VoiceOver state of a field whose value several Sources agree on; argument is the Source count text"
            ), sources)
        }

        static func a11yMixed(_ sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.mixed",
                defaultValue: "mixed from %@",
                comment: "VoiceOver state of a field showing several values; argument is the Source count text"
            ), sources)
        }

        static func a11yMultiple(_ count: Int, sources: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.multiple",
                defaultValue: "%#@values@ from %2$@",
                comment: "VoiceOver state of a field that keeps several values; arguments are how many values and the Source count text"
            ), count, sources)
        }

        static func a11yEmpty(_ label: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.empty",
                defaultValue: "%@, empty",
                comment: "VoiceOver label of an empty field; argument is the field label"
            ), label)
        }

        static func sexAtBirthBadge(_ value: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.sexAtBirthBadge",
                defaultValue: "%@ · at birth",
                comment: "Person page badge when only sex at birth is recorded; argument is the term label"
            ), value)
        }

        static func a11yRef(_ ref: String) -> String {
            L10n.format(LocalizedStringResource(
                "conclusions.a11y.ref",
                defaultValue: "Reference %@",
                comment: "VoiceOver label of a handle's ref (PER-…)"
            ), ref)
        }
    }

    /// Strings shared by every id checklist (`PVChecklistCheckbox`).
    enum Checklist {
        static func lockedValue(ref: String) -> String {
            return L10n.format(LocalizedStringResource(
                "checklist.lockedValue",
                defaultValue: "Locked, %@",
                comment: "Spoken value of a locked checklist row; argument is the row's ref"
            ), ref)
        }
    }

    /// The Artifact checklist recipe (`PVArtifactChecklist`).
    enum ArtifactChecklist {
        static let heading = LocalizedStringResource(
            "artifactChecklist.heading",
            defaultValue: "Artifacts",
            comment: "Heading of an Artifact checklist"
        )

        static let all = LocalizedStringResource(
            "artifactChecklist.all",
            defaultValue: "All Artifacts",
            comment: "Checklist checkbox that checks or unchecks every Artifact"
        )

        static let empty = LocalizedStringResource(
            "artifactChecklist.empty",
            defaultValue: "This Source has no Artifacts.",
            comment: "Artifact checklist note when the Source has no Artifacts"
        )

        static func count(_ selected: Int, _ total: Int) -> String {
            return L10n.format(LocalizedStringResource(
                "artifactChecklist.count",
                defaultValue: "%1$lld of %2$lld",
                comment: "Artifact checklist count; arguments are the checked count and the total"
            ), selected, total)
        }
    }

    /// The mark choice on a value: unknown or supplied (`PVValueMarkMenu`).
    enum ValueMark {
        static let unknown = LocalizedStringResource(
            "valueMark.unknown",
            defaultValue: "Mark unknown",
            comment: "Menu item that marks a value unknown: the record does not give it"
        )

        static let supplied = LocalizedStringResource(
            "valueMark.supplied",
            defaultValue: "Mark supplied",
            comment: "Menu item that marks a value supplied: taken from elsewhere than the record"
        )

        static let remove = LocalizedStringResource(
            "valueMark.remove",
            defaultValue: "Remove mark",
            comment: "Menu item that removes a value's unknown or supplied mark"
        )
    }

    /// A Source's published date on a Sources list row and in the Person page's
    /// Sources section: the label, the text for no date, the hover help and the
    /// spoken parts.
    enum PublishedDate {
        static func help(date: String) -> String {
            return L10n.format(LocalizedStringResource(
                "publishedDate.help",
                defaultValue: "Published %@",
                comment: "Hover text on a Source's published date in the Sources list and the Person page's Sources section; argument is the date"
            ), date)
        }

        static func spoken(date: String) -> String {
            return L10n.format(LocalizedStringResource(
                "publishedDate.spoken",
                defaultValue: "published %@",
                comment: "VoiceOver part of a Source's row in the Sources list and the Person page's Sources section; argument is the date"
            ), date)
        }

        static let noneSpoken = LocalizedStringResource(
            "publishedDate.noneSpoken",
            defaultValue: "no published date",
            comment: "VoiceOver part of a Source's row in the Sources list and the Person page's Sources section with no date"
        )
    }

    /// Last-updated cell on a list row: the hover help and the spoken suffix.
    /// The day words and the stamp are `L10n.Timestamp`.
    enum LastUpdated {
        static func a11yUpdated(_ text: String) -> String {
            L10n.format(LocalizedStringResource(
                "lastUpdated.a11y.updated",
                defaultValue: "updated %@",
                comment: "VoiceOver suffix of a list row; argument is the spoken time (Today at 3:15 PM, Yesterday, October 12, 2026)"
            ), text)
        }

        static var a11yUnknown: String {
            L10n.string(LocalizedStringResource(
                "lastUpdated.a11y.unknown",
                defaultValue: "last updated unknown",
                comment: "VoiceOver suffix of a list row with no recorded last-updated time"
            ))
        }

        static func help(stamp: String) -> String {
            L10n.format(LocalizedStringResource(
                "lastUpdated.help",
                defaultValue: "Last updated %@",
                comment: "Hover help of the last-updated cell; argument is the full date and time"
            ), stamp)
        }
    }

    /// Day words and the stamp joiner `TimestampFormat` uses for every catalog timestamp.
    enum Timestamp {
        static func today(time: String) -> String {
            L10n.format(LocalizedStringResource(
                "timestamp.today",
                defaultValue: "Today, %@",
                comment: "Relative timestamp for a time today; argument is the time of day"
            ), time)
        }

        static func todayAt(time: String) -> String {
            L10n.format(LocalizedStringResource(
                "timestamp.todayAt",
                defaultValue: "Today at %@",
                comment: "Spoken timestamp for a time today; argument is the time of day"
            ), time)
        }

        static var yesterday: String {
            L10n.string(LocalizedStringResource(
                "timestamp.yesterday",
                defaultValue: "Yesterday",
                comment: "Relative and spoken timestamp for a time yesterday"
            ))
        }

        static func stamp(date: String, time: String) -> String {
            L10n.format(LocalizedStringResource(
                "timestamp.stamp",
                defaultValue: "%1$@ · %2$@",
                comment: "Full timestamp: date, then time with zone, joined by a middle dot"
            ), date, time)
        }
    }

    /// Maps stable Go/FFI error codes to localized user-facing copy.
    enum Errors {
        static let catalogAlreadyExists = LocalizedStringResource(
            "error.catalog.already_exists",
            defaultValue: "Project already exists.",
            comment: "FFI error catalog.already_exists"
        )
        static let catalogAlreadyOpen = LocalizedStringResource(
            "error.catalog.already_open",
            defaultValue: "This project is open in another app or another copy of Provenencia. Close it there.",
            comment: "FFI error catalog.already_open; another process holds the project"
        )
        static let catalogNotAProject = LocalizedStringResource(
            "error.catalog.not_a_project",
            defaultValue: "This folder does not hold a Provenencia project.",
            comment: "FFI error catalog.not_a_project"
        )
        static func catalogUnsupportedVersion(version: String) -> String {
            return L10n.format(LocalizedStringResource(
                "error.catalog.unsupported_version",
                defaultValue: "This project was saved by a newer version of Provenencia (format %@). Update Provenencia to open it.",
                comment: "FFI error catalog.unsupported_version; argument is the project's format number"
            ), version)
        }
        static let catalogInvalidFolderName = LocalizedStringResource(
            "error.catalog.invalid_folder_name",
            defaultValue: "Folder name must end in .provenencia.",
            comment: "FFI error catalog.invalid_folder_name"
        )
        static let catalogClosed = LocalizedStringResource(
            "error.catalog.closed",
            defaultValue: "The project is closed.",
            comment: "FFI error catalog.closed"
        )
        static let catalogSchemaMismatch = LocalizedStringResource(
            "error.catalog.schema_mismatch",
            defaultValue: "This project’s database does not match this version of Provenencia.",
            comment: "FFI error catalog.schema_mismatch"
        )
        static let projectInvalidMetadata = LocalizedStringResource(
            "error.project.invalid_metadata",
            defaultValue: "Invalid project metadata.",
            comment: "FFI error project.invalid_metadata"
        )
        static let projectMissingMetadata = LocalizedStringResource(
            "error.project.missing_metadata",
            defaultValue: "Project metadata missing.",
            comment: "FFI error project.missing_metadata"
        )
        static let usersInvalid = LocalizedStringResource(
            "error.users.invalid",
            defaultValue: "Invalid user ID, display name, or ref.",
            comment: "FFI error users.invalid"
        )
        static let auditInvalid = LocalizedStringResource(
            "error.audit.invalid",
            defaultValue: "Invalid audit record.",
            comment: "FFI error audit.invalid"
        )
        static let writesReentry = LocalizedStringResource(
            "error.writes.reentry",
            defaultValue: "A save was already in progress.",
            comment: "FFI error writes.reentry"
        )
        static let writesSavedNotRead = LocalizedStringResource(
            "error.writes.saved_not_read",
            defaultValue: "Your change is saved. The page was reloaded to show it.",
            comment: "FFI error writes.saved_not_read (a write that saved, then a call that failed)"
        )
        static let identityNotFound = LocalizedStringResource(
            "error.identity.not_found",
            defaultValue: "Identity file not found.",
            comment: "FFI error identity.not_found"
        )
        static let identityInvalidName = LocalizedStringResource(
            "error.identity.invalid_name",
            defaultValue: "Display name is empty.",
            comment: "FFI error identity.invalid_name"
        )
        static let identityInvalidID = LocalizedStringResource(
            "error.identity.invalid_id",
            defaultValue: "User ID must be UUIDv7.",
            comment: "FFI error identity.invalid_id"
        )
        static let identityInvalidRef = LocalizedStringResource(
            "error.identity.invalid_ref",
            defaultValue: "User ref is invalid.",
            comment: "FFI error identity.invalid_ref"
        )
        static let installNotFound = LocalizedStringResource(
            "error.install.not_found",
            defaultValue: "Active project file not found.",
            comment: "FFI error install.not_found"
        )
        static let installInvalid = LocalizedStringResource(
            "error.install.invalid",
            defaultValue: "Project dir is empty.",
            comment: "FFI error install.invalid"
        )
        static let onboardingBlankName = LocalizedStringResource(
            "error.onboarding.blank_name",
            defaultValue: "Name is empty.",
            comment: "FFI error onboarding.blank_name"
        )
        static let onboardingInvalidFamilyName = LocalizedStringResource(
            "error.onboarding.invalid_family_name",
            defaultValue: "Invalid family name.",
            comment: "FFI error onboarding.invalid_family_name"
        )
        static let onboardingUnknownUser = LocalizedStringResource(
            "error.onboarding.unknown_user",
            defaultValue: "User not in project.",
            comment: "FFI error onboarding.unknown_user"
        )
        static let fileNotFound = LocalizedStringResource(
            "error.file.not_found",
            defaultValue: "File not found.",
            comment: "FFI error file.not_found"
        )
        static let requestInvalidID = LocalizedStringResource(
            "error.request.invalid_id",
            defaultValue: "Provenencia couldn't read the ID of that record.",
            comment: "FFI error request.invalid_id: a request named a record (any kind) by a malformed ID"
        )
        static let sourcesInvalid = LocalizedStringResource(
            "error.sources.invalid",
            defaultValue: "Invalid source.",
            comment: "FFI error sources.invalid"
        )
        static let sourcesCoverNotImage = LocalizedStringResource(
            "error.sources.cover_not_image",
            defaultValue: "This artifact can't be the cover: Provenencia can only use an image it can read.",
            comment: "FFI error sources.cover_not_image: the chosen cover Artifact is a PDF, an image that can't be decoded, or a file that can't be read"
        )
        static let sourcesInUse = LocalizedStringResource(
            "error.sources.in_use",
            defaultValue: "This source still has artifacts or subjects.",
            comment: "FFI error sources.in_use"
        )
        static let subjectsInvalid = LocalizedStringResource(
            "error.subjects.invalid",
            defaultValue: "Invalid subject.",
            comment: "FFI error subjects.invalid"
        )
        static let subjectsInUse = LocalizedStringResource(
            "error.subjects.in_use",
            defaultValue: "This subject still has citations or is used as a property value.",
            comment: "FFI error subjects.in_use when Observations still reference the subject"
        )
        static let identityClaimsInvalid = LocalizedStringResource(
            "error.identityclaims.invalid",
            defaultValue: "Invalid identity claim.",
            comment: "FFI error identityclaims.invalid"
        )
        static let identityClaimsAlreadyMember = LocalizedStringResource(
            "error.identityclaims.already_member",
            defaultValue: "This subject already belongs to a person, event, place or organization.",
            comment: "FFI error identityclaims.already_member when Promote targets a subject that already has an accepted claim"
        )
        static let identityClaimsTypeMismatch = LocalizedStringResource(
            "error.identityclaims.type_mismatch",
            defaultValue: "A subject can only join a record of its own kind.",
            comment: "FFI error identityclaims.type_mismatch when the handle's type differs from the subject's"
        )
        static let canonicalEntitiesInvalid = LocalizedStringResource(
            "error.canonicalentities.invalid",
            defaultValue: "Invalid person, event, place or organization record.",
            comment: "FFI error canonicalentities.invalid"
        )
        static let promoteInvalid = LocalizedStringResource(
            "error.promote.invalid",
            defaultValue: "This subject can’t be promoted.",
            comment: "FFI error promote.invalid"
        )
        static let promoteUnsupportedType = LocalizedStringResource(
            "error.promote.unsupported_type",
            defaultValue: "Only people, events, places and organizations can be promoted.",
            comment: "FFI error promote.unsupported_type for bridge subjects"
        )
        static let promoteStale = LocalizedStringResource(
            "error.promote.stale",
            defaultValue: "The catalog changed while this proposal was open. Review it again.",
            comment: "FFI error promote.stale when a Done loses the revision race"
        )
        static let conclusionDetailsNotFound = LocalizedStringResource(
            "error.conclusiondetails.not_found",
            defaultValue: "This record no longer exists. It may have been merged into another.",
            comment: "FFI error conclusiondetails.not_found: the handle was merged or deleted"
        )
        static let sourcesNotFound = LocalizedStringResource(
            "error.sources.not_found",
            defaultValue: "This Source no longer exists.",
            comment: "FFI error sources.not_found: the Source was deleted"
        )
        static let sourceMoveInvalid = LocalizedStringResource(
            "error.sourcemove.invalid",
            defaultValue: "This move could not be made.",
            comment: "FFI error sourcemove.invalid: no seed, two seeds, or the target is the same Source"
        )
        static let sourceMoveNotFound = LocalizedStringResource(
            "error.sourcemove.not_found",
            defaultValue: "The Artifact or Evidence graph to move no longer exists.",
            comment: "FFI error sourcemove.not_found: the picked Artifact or graph was deleted"
        )
        static let subjectPositionsInvalid = LocalizedStringResource(
            "error.subjectpositions.invalid",
            defaultValue: "Invalid subject position.",
            comment: "FFI error subjectpositions.invalid"
        )
        static let subjectTypesInvalid = LocalizedStringResource(
            "error.subjecttypes.invalid",
            defaultValue: "Invalid subject type.",
            comment: "FFI error subjecttypes.invalid"
        )
        static let subjectTypesDuplicatePrefix = LocalizedStringResource(
            "error.subjecttypes.duplicate_prefix",
            defaultValue: "That subject-type prefix is already in use.",
            comment: "FFI error subjecttypes.duplicate_prefix"
        )
        static let artifactsInvalid = LocalizedStringResource(
            "error.artifacts.invalid",
            defaultValue: "Invalid artifact.",
            comment: "FFI error artifacts.invalid"
        )
        static let artifactsInUse = LocalizedStringResource(
            "error.artifacts.in_use",
            defaultValue: "This artifact still has citations.",
            comment: "FFI error artifacts.in_use"
        )
        static let artifactsFileAlreadyAttached = LocalizedStringResource(
            "error.artifacts.file_already_attached",
            defaultValue: "This artifact already has a file. Add a new artifact for a better scan.",
            comment: "FFI error artifacts.file_already_attached"
        )
        static let sourceCredibilityInvalid = LocalizedStringResource(
            "error.sourcecredibility.invalid",
            defaultValue: "Invalid source credibility assessment.",
            comment: "FFI error sourcecredibility.invalid"
        )
        static let sourceMetadataInvalid = LocalizedStringResource(
            "error.sourcemetadata.invalid",
            defaultValue: "This metadata change can't be saved.",
            comment: "FFI error sourcemetadata.invalid"
        )
        static let filesInvalid = LocalizedStringResource(
            "error.files.invalid",
            defaultValue: "Invalid file.",
            comment: "FFI error files.invalid"
        )
        static let ingestInvalid = LocalizedStringResource(
            "error.ingest.invalid",
            defaultValue: "Could not ingest that file.",
            comment: "FFI error ingest.invalid"
        )
        static let ingestUnsafeObjectsTitle = LocalizedStringResource(
            "error.ingest.unsafe_objects.title",
            defaultValue: "This project’s objects folder can’t be used",
            comment: "Callout title for ingest.unsafe_objects"
        )
        static let ingestUnsafeObjectsHelp = LocalizedStringResource(
            "error.ingest.unsafe_objects.help",
            defaultValue: "Its objects folder is a link to another location. Provenencia stores files only inside the project folder. Replace the link with a real folder, then try again.",
            comment: "Callout help for ingest.unsafe_objects"
        )
        static let ingestPermissionDeniedTitle = LocalizedStringResource(
            "error.ingest.permission_denied.title",
            defaultValue: "The file could not be read.",
            comment: "Callout title for ingest.permission_denied"
        )
        static let ingestPermissionDeniedHelp = LocalizedStringResource(
            "error.ingest.permission_denied.help",
            defaultValue: "Check that the volume is mounted and that Provenencia has access to the folder, then try again.",
            comment: "Callout help for ingest.permission_denied"
        )
        static let ingestPermissionDenied = LocalizedStringResource(
            "error.ingest.permission_denied",
            defaultValue: "Permission denied reading that file.",
            comment: "FFI error ingest.permission_denied (banner fallback)"
        )
        static let ingestUnsupportedOfficeTitle = LocalizedStringResource(
            "error.ingest.unsupported_office.title",
            defaultValue: "Spreadsheets and presentations aren’t accepted as artifact files",
            comment: "Callout title for ingest.unsupported_office"
        )
        static let ingestUnsupportedOfficeHelp = LocalizedStringResource(
            "error.ingest.unsupported_office.help",
            defaultValue: "Word documents are fine — Excel, PowerPoint, and similar apps are not. Export to PDF or attach a Word file, scan, or image instead (up to 512 MB).",
            comment: "Callout help for ingest.unsupported_office"
        )
        static let ingestUnsupportedArchiveTitle = LocalizedStringResource(
            "error.ingest.unsupported_archive.title",
            defaultValue: "Archives aren’t accepted as artifact files",
            comment: "Callout title for ingest.unsupported_archive"
        )
        static let ingestUnsupportedArchiveHelp = LocalizedStringResource(
            "error.ingest.unsupported_archive.help",
            defaultValue: "Unzip the archive and attach the scan, PDF, or recording inside. Artifacts hold images, PDFs, Word documents, plain text (including CSV and Markdown), audio, or video — up to 512 MB.",
            comment: "Callout help for ingest.unsupported_archive"
        )
        static let ingestUnsupportedExecutableTitle = LocalizedStringResource(
            "error.ingest.unsupported_executable.title",
            defaultValue: "Programs and installers can’t be attached",
            comment: "Callout title for ingest.unsupported_executable"
        )
        static let ingestUnsupportedExecutableHelp = LocalizedStringResource(
            "error.ingest.unsupported_executable.help",
            defaultValue: "Attach the evidence file itself — a scan, PDF, transcription, or recording — not an application.",
            comment: "Callout help for ingest.unsupported_executable"
        )
        static let ingestUnsupportedTypeHelp = LocalizedStringResource(
            "error.ingest.unsupported_type.help",
            defaultValue: "Artifacts hold images, PDFs, Word documents, plain text (including CSV and Markdown), audio, or video — up to 512 MB. Choose a different file.",
            comment: "Callout help for ingest.unsupported_type"
        )
        static let ingestUnsupportedTypeGenericTitle = LocalizedStringResource(
            "error.ingest.unsupported_type.genericTitle",
            defaultValue: "That file type isn’t accepted",
            comment: "Callout title when unsupported type has no short label"
        )
        static let ingestUnidentifiedTitle = LocalizedStringResource(
            "error.ingest.unidentified.title",
            defaultValue: "We couldn’t identify that file",
            comment: "Callout title for ingest.unidentified"
        )
        static let ingestUnidentifiedHelp = LocalizedStringResource(
            "error.ingest.unidentified.help",
            defaultValue: "Artifacts hold images, PDFs, Word documents, plain text (including CSV and Markdown), audio, or video — up to 512 MB. Try a clearer export from the original app.",
            comment: "Callout help for ingest.unidentified"
        )
        static let ingestEmptyTitle = LocalizedStringResource(
            "error.ingest.empty.title",
            defaultValue: "That file is empty",
            comment: "Callout title for ingest.empty"
        )
        static let ingestEmptyHelp = LocalizedStringResource(
            "error.ingest.empty.help",
            defaultValue: "Choose a real scan, PDF, or recording with content.",
            comment: "Callout help for ingest.empty"
        )
        static let ingestTooLargeTitle = LocalizedStringResource(
            "error.ingest.too_large.title",
            defaultValue: "That file is over the 512 MB cap",
            comment: "Callout title for ingest.too_large"
        )
        static let ingestTooLargeHelp = LocalizedStringResource(
            "error.ingest.too_large.help",
            defaultValue: "This file is %@. Downsample or export a smaller copy, then choose that file.",
            comment: "Callout help for ingest.too_large; argument is human-readable size"
        )
        static let ingestNotAFileTitle = LocalizedStringResource(
            "error.ingest.not_a_file.title",
            defaultValue: "That isn’t a regular file",
            comment: "Callout title for ingest.not_a_file"
        )
        static let ingestNotAFileHelp = LocalizedStringResource(
            "error.ingest.not_a_file.help",
            defaultValue: "Choose a single file — not a folder or special device.",
            comment: "Callout help for ingest.not_a_file"
        )
        static let ingestSymlinkTitle = LocalizedStringResource(
            "error.ingest.symlink.title",
            defaultValue: "Symbolic links can’t be ingested",
            comment: "Callout title for ingest.symlink"
        )
        static let ingestSymlinkHelp = LocalizedStringResource(
            "error.ingest.symlink.help",
            defaultValue: "Choose the real file the link points to.",
            comment: "Callout help for ingest.symlink"
        )
        static let ingestMissingTitle = LocalizedStringResource(
            "error.ingest.missing.title",
            defaultValue: "That file is no longer available",
            comment: "Callout title for ingest.missing"
        )
        static let ingestMissingHelp = LocalizedStringResource(
            "error.ingest.missing.help",
            defaultValue: "It may have moved or the volume was unmounted. Choose the file again.",
            comment: "Callout help for ingest.missing"
        )
        static let ingestMultiFileTitle = LocalizedStringResource(
            "error.ingest.multi_file.title",
            defaultValue: "Drop a single file",
            comment: "Callout title when multiple files are dropped"
        )
        static let ingestMultiFileHelp = LocalizedStringResource(
            "error.ingest.multi_file.help",
            defaultValue: "Artifacts attach one file at a time. Drop or choose a single scan, PDF, or recording.",
            comment: "Callout help when multiple files are dropped"
        )
        static let ingestUnreadableTitle = LocalizedStringResource(
            "error.ingest.unreadable.title",
            defaultValue: "The file could not be read.",
            comment: "Callout title when a dropped/picked URL cannot be resolved"
        )
        static let ingestUnreadableHelp = LocalizedStringResource(
            "error.ingest.unreadable.help",
            defaultValue: "Check that the volume is mounted and that Provenencia has access to the folder, then try again.",
            comment: "Callout help when a dropped/picked URL cannot be resolved"
        )

        /// Title + body for ingest reject Callouts (local precheck or FFI).
        struct IngestCallout: Equatable {
            var title: LocalizedStringResource
            var message: String
        }

        static func ingestCallout(
            reason: IngestMediaPolicy.Reason,
            sizeLabel: String? = nil,
            typeLabel: String? = nil
        ) -> IngestCallout {
            switch reason {
            case .office:
                return IngestCallout(
                    title: ingestUnsupportedOfficeTitle,
                    message: L10n.string(ingestUnsupportedOfficeHelp)
                )
            case .archive:
                return IngestCallout(
                    title: ingestUnsupportedArchiveTitle,
                    message: L10n.string(ingestUnsupportedArchiveHelp)
                )
            case .executable:
                return IngestCallout(
                    title: ingestUnsupportedExecutableTitle,
                    message: L10n.string(ingestUnsupportedExecutableHelp)
                )
            case .empty:
                return IngestCallout(
                    title: ingestEmptyTitle,
                    message: L10n.string(ingestEmptyHelp)
                )
            case .tooLarge:
                let size = sizeLabel ?? "?"
                return IngestCallout(
                    title: ingestTooLargeTitle,
                    message: L10n.format(ingestTooLargeHelp, size)
                )
            case .unidentified:
                return IngestCallout(
                    title: ingestUnidentifiedTitle,
                    message: L10n.string(ingestUnidentifiedHelp)
                )
            case .disallowedSniff, .genericType:
                if let typeLabel, !typeLabel.isEmpty, typeLabel != "That" {
                    return IngestCallout(
                        title: ingestUnsupportedTypeGenericTitle,
                        message: L10n.format(LocalizedStringResource(
                            "error.ingest.unsupported_type.helpWithLabel",
                            defaultValue: "%@ files aren’t accepted. Artifacts hold images, PDFs, Word documents, plain text (including CSV and Markdown), audio, or video — up to 512 MB. Choose a different file.",
                            comment: "Callout help for unsupported type with label; argument is short type"
                        ), typeLabel)
                    )
                }
                return IngestCallout(
                    title: ingestUnsupportedTypeGenericTitle,
                    message: L10n.string(ingestUnsupportedTypeHelp)
                )            case .notAFile:
                return IngestCallout(
                    title: ingestNotAFileTitle,
                    message: L10n.string(ingestNotAFileHelp)
                )
            case .symlink:
                return IngestCallout(
                    title: ingestSymlinkTitle,
                    message: L10n.string(ingestSymlinkHelp)
                )
            case .missing:
                return IngestCallout(
                    title: ingestMissingTitle,
                    message: L10n.string(ingestMissingHelp)
                )
            case .permission, .unreadable:
                return IngestCallout(
                    title: ingestPermissionDeniedTitle,
                    message: L10n.string(ingestPermissionDeniedHelp)
                )
            case .multiFile:
                return IngestCallout(
                    title: ingestMultiFileTitle,
                    message: L10n.string(ingestMultiFileHelp)
                )
            }
        }

        static func ingestCallout(code: String, params: [String] = []) -> IngestCallout? {
            switch code {
            case "ingest.unsupported_office":
                return ingestCallout(reason: .office)
            case "ingest.unsupported_archive":
                return ingestCallout(reason: .archive)
            case "ingest.unsupported_executable":
                return ingestCallout(reason: .executable)
            case "ingest.unsupported_type":
                return ingestCallout(reason: .disallowedSniff, typeLabel: params.first)
            case "ingest.unidentified":
                return ingestCallout(reason: .unidentified)
            case "ingest.empty":
                return ingestCallout(reason: .empty)
            case "ingest.too_large":
                return ingestCallout(reason: .tooLarge, sizeLabel: params.first)
            case "ingest.not_a_file":
                return ingestCallout(reason: .notAFile)
            case "ingest.symlink":
                return ingestCallout(reason: .symlink)
            case "ingest.missing":
                return ingestCallout(reason: .missing)
            case "ingest.permission_denied":
                return ingestCallout(reason: .permission)
            case "ingest.invalid":
                return IngestCallout(
                    title: LocalizedStringResource(
                        "error.ingest.invalid.title",
                        defaultValue: "Could not ingest that file",
                        comment: "Callout title for ingest.invalid"
                    ),
                    message: L10n.string(ingestInvalid)
                )
            case "ingest.unsafe_objects":
                return IngestCallout(
                    title: ingestUnsafeObjectsTitle,
                    message: L10n.string(ingestUnsafeObjectsHelp)
                )
            default:
                return nil
            }
        }
        static let sourceTypesInvalid = LocalizedStringResource(
            "error.sourcetypes.invalid",
            defaultValue: "Invalid source type.",
            comment: "FFI error sourcetypes.invalid"
        )
        static let sourceTypesInUse = LocalizedStringResource(
            "error.sourcetypes.in_use",
            defaultValue: "That source type is still used by one or more sources.",
            comment: "FFI error sourcetypes.in_use"
        )
        static let sourceTypesOriginLocked = LocalizedStringResource(
            "error.sourcetypes.origin_locked",
            defaultValue: "A plugin owns that source type, so it cannot be deleted.",
            comment: "FFI error sourcetypes.origin_locked"
        )
        static func sourceTypesDuplicateKey(key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "error.sourcetypes.duplicate_key",
                defaultValue: "You already have a type with the key %@. Give this one a different label.",
                comment: "FFI error sourcetypes.duplicate_key; argument is the colliding key"
            ), key)
        }
        static let metadataInvalid = LocalizedStringResource(
            "error.metadatafields.invalid",
            defaultValue: "Invalid metadata field.",
            comment: "FFI error metadatafields.invalid"
        )
        static func metadataDuplicateKey(key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "error.metadatafields.duplicate_key",
                defaultValue: "You already have a field with the key %@. Give this one a different label.",
                comment: "FFI error metadatafields.duplicate_key; argument is the colliding key"
            ), key)
        }
        static let metadataInUse = LocalizedStringResource(
            "error.metadatafields.in_use",
            defaultValue: "That metadata field still holds a value on a Source, Artifact, Evidence graph or Citation.",
            comment: "FFI error metadatafields.in_use"
        )
        static let metadataOriginLocked = LocalizedStringResource(
            "error.metadatafields.origin_locked",
            defaultValue: "A plugin owns that metadata field, so it cannot be deleted.",
            comment: "FFI error metadatafields.origin_locked"
        )
        static let sourceVocabInvalid = LocalizedStringResource(
            "error.sourcevocab.invalid",
            defaultValue: "Invalid source vocabulary.",
            comment: "FFI error sourcevocab.invalid"
        )
        static let propertiesInvalid = LocalizedStringResource(
            "error.properties.invalid",
            defaultValue: "Invalid property.",
            comment: "FFI error properties.invalid"
        )
        static func propertiesDuplicateKey(key: String) -> String {
            return L10n.format(LocalizedStringResource(
                "error.properties.duplicate_key",
                defaultValue: "You already have a property with the key %@. Give this one a different label.",
                comment: "FFI error properties.duplicate_key; argument is the colliding key"
            ), key)
        }
        static let propertiesInUse = LocalizedStringResource(
            "error.properties.in_use",
            defaultValue: "That property is still used on observations or still has terms.",
            comment: "FFI error properties.in_use"
        )
        static let propertiesOriginLocked = LocalizedStringResource(
            "error.properties.origin_locked",
            defaultValue: "Provenencia-seeded and plugin properties cannot be deleted here.",
            comment: "FFI error properties.origin_locked"
        )
        static let propertyTermsInvalid = LocalizedStringResource(
            "error.propertyterms.invalid",
            defaultValue: "Invalid property term.",
            comment: "FFI error propertyterms.invalid"
        )
        static func propertyTermsDuplicateKey(label: String) -> String {
            return L10n.format(LocalizedStringResource(
                "error.propertyterms.duplicate_key",
                defaultValue: "This property already has the term “%@”. Use that one, or give this one a different label.",
                comment: "FFI error propertyterms.duplicate_key; argument is the existing term's label"
            ), label)
        }
        static let propertyTermsLocked = LocalizedStringResource(
            "error.propertyterms.locked",
            defaultValue: "That term is locked by the product vocabulary and cannot be changed.",
            comment: "FFI error propertyterms.locked"
        )
        static let propertyTermsInUse = LocalizedStringResource(
            "error.propertyterms.in_use",
            defaultValue: "That term is still used by one or more observations.",
            comment: "FFI error propertyterms.in_use"
        )
        static let deleteImpactInvalid = LocalizedStringResource(
            "error.deleteimpact.invalid",
            defaultValue: "That delete preview isn’t valid.",
            comment: "FFI error deleteimpact.invalid"
        )
        static let subjectVocabInvalid = LocalizedStringResource(
            "error.subjectvocab.invalid",
            defaultValue: "Invalid subject vocabulary.",
            comment: "FFI error subjectvocab.invalid"
        )
        static let subjectVocabLocked = LocalizedStringResource(
            "error.subjectvocab.locked",
            defaultValue: "That binding is locked by the product vocabulary and cannot be removed.",
            comment: "FFI error subjectvocab.locked"
        )
        static let connectInvalid = LocalizedStringResource(
            "error.connect.invalid",
            defaultValue: "That connection isn’t valid.",
            comment: "FFI error connect.invalid"
        )
        static let connectRefused = LocalizedStringResource(
            "error.connect.refused",
            defaultValue: "Those subjects can’t be connected.",
            comment: "FFI error connect.refused"
        )
        static let locatorInvalid = LocalizedStringResource(
            "error.locator.invalid",
            defaultValue: "That citation locator isn’t valid.",
            comment: "FFI error locator.invalid"
        )
        static let citationsInvalid = LocalizedStringResource(
            "error.citations.invalid",
            defaultValue: "That citation isn’t valid.",
            comment: "FFI error citations.invalid"
        )
        static let citationsNotFound = LocalizedStringResource(
            "error.citations.not_found",
            defaultValue: "This citation no longer exists.",
            comment: "FFI error citations.not_found: the Citation was deleted"
        )
        static let citationsInUse = LocalizedStringResource(
            "error.citations.in_use",
            defaultValue: "This citation still has observations.",
            comment: "FFI error citations.in_use"
        )
        static let evidenceGraphsInvalid = LocalizedStringResource(
            "error.evidencegraphs.invalid",
            defaultValue: "That evidence graph isn’t valid.",
            comment: "FFI error evidencegraphs.invalid"
        )
        static let evidenceGraphsArtifactInUse = LocalizedStringResource(
            "error.evidencegraphs.artifact_in_use",
            defaultValue: "Citations in this evidence graph still use an artifact you removed, so it stays linked.",
            comment: "FFI error evidencegraphs.artifact_in_use"
        )
        static let evidenceGraphsLastArtifact = LocalizedStringResource(
            "error.evidencegraphs.last_artifact",
            defaultValue: "An evidence graph needs at least one artifact.",
            comment: "FFI error evidencegraphs.last_artifact"
        )
        static let evidenceGraphsInUse = LocalizedStringResource(
            "error.evidencegraphs.in_use",
            defaultValue: "Subjects still need this evidence graph.",
            comment: "FFI error evidencegraphs.in_use"
        )
        static let evidenceGraphsLastGraph = LocalizedStringResource(
            "error.evidencegraphs.last_graph",
            defaultValue: "A source keeps at least one evidence graph.",
            comment: "FFI error evidencegraphs.last_graph"
        )
        static let observationsInvalid = LocalizedStringResource(
            "error.observations.invalid",
            defaultValue: "That observation isn’t valid.",
            comment: "FFI error observations.invalid"
        )
        static let observationsOtherGraph = LocalizedStringResource(
            "error.observations.other_graph",
            defaultValue: "That subject or artifact is in another evidence graph.",
            comment: "FFI error observations.other_graph"
        )
        static let observationsPictureOffPage = LocalizedStringResource(
            "error.observations.picture_off_page",
            defaultValue: "A picture moves only to a Citation on its own page.",
            comment: "FFI error observations.picture_off_page"
        )

        static let observationsEdgeLocked = LocalizedStringResource(
            "error.observations.edge_locked",
            defaultValue: "That connection edge cannot be edited or deleted.",
            comment: "FFI error observations.edge_locked"
        )
        static let observationsInUse = LocalizedStringResource(
            "error.observations.in_use",
            defaultValue: "This observation is still in use.",
            comment: "FFI error observations.in_use"
        )
        static let dateValuesInvalid = LocalizedStringResource(
            "error.datevalues.invalid",
            defaultValue: "This date isn't valid. Check the year, month and day.",
            comment: "FFI error datevalues.invalid"
        )
        static let depictionValuesInvalid = LocalizedStringResource(
            "error.depictionvalues.invalid",
            defaultValue: "Invalid depiction value.",
            comment: "FFI error depictionvalues.invalid"
        )
        static let ingestUnsupportedImage = LocalizedStringResource(
            "error.ingest.unsupported_image",
            defaultValue: "The picture of that region couldn’t be read. Draw the region again, or try a smaller one.",
            comment: "FFI error ingest.unsupported_image (a depiction crop Go could not decode)"
        )
        static let nameValuesInvalid = LocalizedStringResource(
            "error.namevalues.invalid",
            defaultValue: "Invalid name value.",
            comment: "FFI error namevalues.invalid"
        )
        static let fileDerivativesInvalid = LocalizedStringResource(
            "error.filederivatives.invalid",
            defaultValue: "Invalid file derivative.",
            comment: "FFI error filederivatives.invalid"
        )
        static let fileDerivativesUnprocessable = LocalizedStringResource(
            "error.filederivatives.unprocessable",
            defaultValue: "Cannot generate a preview for that file.",
            comment: "FFI error filederivatives.unprocessable"
        )
        static let fileDerivativesCorruptObject = LocalizedStringResource(
            "error.filederivatives.corrupt_object",
            defaultValue: "Stored file object is corrupt.",
            comment: "FFI error filederivatives.corrupt_object"
        )
        static let unknown = LocalizedStringResource(
            "error.internal.unknown",
            defaultValue: "Something went wrong. Please try again.",
            comment: "FFI error internal.unknown and other unmapped codes"
        )
        static let internalUnknownMethod = LocalizedStringResource(
            "error.internal.unknown_method",
            defaultValue: "That action isn’t supported in this version of Provenencia.",
            comment: "FFI error internal.unknown_method"
        )
        static let internalMigrations = LocalizedStringResource(
            "error.internal.migrations",
            defaultValue: "Provenencia could not update this project to this version.",
            comment: "FFI error internal.migrations"
        )

        /// Resolves a wire error code (+ params) to localized UI copy.
        static func message(code: String, params: [String] = []) -> String {
            switch code {
            case "catalog.already_exists":
                return L10n.string(catalogAlreadyExists)
            case "catalog.already_open":
                return L10n.string(catalogAlreadyOpen)
            case "catalog.not_a_project":
                return L10n.string(catalogNotAProject)
            case "catalog.unsupported_version":
                return catalogUnsupportedVersion(version: params.first ?? "?")
            case "catalog.invalid_folder_name":
                return L10n.string(catalogInvalidFolderName)
            case "catalog.closed":
                return L10n.string(catalogClosed)
            case "catalog.schema_mismatch":
                return L10n.string(catalogSchemaMismatch)
            case "project.invalid_metadata":
                return L10n.string(projectInvalidMetadata)
            case "project.missing_metadata":
                return L10n.string(projectMissingMetadata)
            case "users.invalid":
                return L10n.string(usersInvalid)
            case "audit.invalid":
                return L10n.string(auditInvalid)
            case "writes.reentry":
                return L10n.string(writesReentry)
            case "writes.saved_not_read":
                return L10n.string(writesSavedNotRead)
            case "identity.not_found":
                return L10n.string(identityNotFound)
            case "identity.invalid_name":
                return L10n.string(identityInvalidName)
            case "identity.invalid_id":
                return L10n.string(identityInvalidID)
            case "identity.invalid_ref":
                return L10n.string(identityInvalidRef)
            case "install.not_found":
                return L10n.string(installNotFound)
            case "install.invalid":
                return L10n.string(installInvalid)
            case "onboarding.blank_name":
                return L10n.string(onboardingBlankName)
            case "onboarding.invalid_family_name":
                return L10n.string(onboardingInvalidFamilyName)
            case "onboarding.unknown_user":
                return L10n.string(onboardingUnknownUser)
            case "file.not_found":
                return L10n.string(fileNotFound)
            case "request.invalid_id":
                return L10n.string(requestInvalidID)
            case "sources.invalid":
                return L10n.string(sourcesInvalid)
            case "sources.cover_not_image":
                return L10n.string(sourcesCoverNotImage)
            case "sources.in_use":
                return L10n.string(sourcesInUse)
            case "subjects.invalid":
                return L10n.string(subjectsInvalid)
            case "subjects.in_use":
                return L10n.string(subjectsInUse)
            case "identityclaims.invalid":
                return L10n.string(identityClaimsInvalid)
            case "identityclaims.already_member":
                return L10n.string(identityClaimsAlreadyMember)
            case "identityclaims.type_mismatch":
                return L10n.string(identityClaimsTypeMismatch)
            case "canonicalentities.invalid":
                return L10n.string(canonicalEntitiesInvalid)
            case "promote.invalid":
                return L10n.string(promoteInvalid)
            case "promote.unsupported_type":
                return L10n.string(promoteUnsupportedType)
            case "promote.stale":
                return L10n.string(promoteStale)
            case "conclusiondetails.not_found":
                return L10n.string(conclusionDetailsNotFound)
            case "sources.not_found":
                return L10n.string(sourcesNotFound)
            case "sourcemove.invalid":
                return L10n.string(sourceMoveInvalid)
            case "sourcemove.not_found":
                return L10n.string(sourceMoveNotFound)
            case "subjectpositions.invalid":
                return L10n.string(subjectPositionsInvalid)
            case "subjecttypes.invalid":
                return L10n.string(subjectTypesInvalid)
            case "subjecttypes.duplicate_prefix":
                return L10n.string(subjectTypesDuplicatePrefix)
            case "artifacts.invalid":
                return L10n.string(artifactsInvalid)
            case "artifacts.in_use":
                return L10n.string(artifactsInUse)
            case "artifacts.file_already_attached":
                return L10n.string(artifactsFileAlreadyAttached)
            case "sourcecredibility.invalid":
                return L10n.string(sourceCredibilityInvalid)
            case "sourcemetadata.invalid":
                return L10n.string(sourceMetadataInvalid)
            case "files.invalid":
                return L10n.string(filesInvalid)
            case "ingest.invalid":
                return L10n.string(ingestInvalid)
            case "ingest.permission_denied":
                return L10n.string(ingestPermissionDenied)
            case "ingest.unsupported_office":
                return L10n.string(ingestUnsupportedOfficeHelp)
            case "ingest.unsupported_archive":
                return L10n.string(ingestUnsupportedArchiveHelp)
            case "ingest.unsupported_executable":
                return L10n.string(ingestUnsupportedExecutableHelp)
            case "ingest.unsupported_type":
                return ingestCallout(reason: .disallowedSniff, typeLabel: params.first).message
            case "ingest.unidentified":
                return L10n.string(ingestUnidentifiedHelp)
            case "ingest.empty":
                return L10n.string(ingestEmptyHelp)
            case "ingest.too_large":
                return ingestCallout(reason: .tooLarge, sizeLabel: params.first).message
            case "ingest.not_a_file":
                return L10n.string(ingestNotAFileHelp)
            case "ingest.symlink":
                return L10n.string(ingestSymlinkHelp)
            case "ingest.missing":
                return L10n.string(ingestMissingHelp)
            case "ingest.unsupported_image":
                return L10n.string(ingestUnsupportedImage)
            case "sourcetypes.invalid":
                return L10n.string(sourceTypesInvalid)
            case "sourcetypes.in_use":
                return L10n.string(sourceTypesInUse)
            case "sourcetypes.origin_locked":
                return L10n.string(sourceTypesOriginLocked)
            case "sourcetypes.duplicate_key":
                return sourceTypesDuplicateKey(key: params.first ?? "?")
            case "metadatafields.invalid":
                return L10n.string(metadataInvalid)
            case "metadatafields.duplicate_key":
                return metadataDuplicateKey(key: params.first ?? "?")
            case "metadatafields.in_use":
                return L10n.string(metadataInUse)
            case "metadatafields.origin_locked":
                return L10n.string(metadataOriginLocked)
            case "sourcevocab.invalid":
                return L10n.string(sourceVocabInvalid)
            case "properties.invalid":
                return L10n.string(propertiesInvalid)
            case "properties.duplicate_key":
                return propertiesDuplicateKey(key: params.first ?? "?")
            case "properties.in_use":
                return L10n.string(propertiesInUse)
            case "properties.origin_locked":
                return L10n.string(propertiesOriginLocked)
            case "propertyterms.invalid":
                return L10n.string(propertyTermsInvalid)
            case "propertyterms.duplicate_key":
                return propertyTermsDuplicateKey(label: params.first ?? "?")
            case "propertyterms.locked":
                return L10n.string(propertyTermsLocked)
            case "propertyterms.in_use":
                return L10n.string(propertyTermsInUse)
            case "subjectvocab.invalid":
                return L10n.string(subjectVocabInvalid)
            case "subjectvocab.locked":
                return L10n.string(subjectVocabLocked)
            case "connect.invalid":
                return L10n.string(connectInvalid)
            case "connect.refused":
                return L10n.string(connectRefused)
            case "locator.invalid":
                return L10n.string(locatorInvalid)
            case "citations.invalid":
                return L10n.string(citationsInvalid)
            case "citations.not_found":
                return L10n.string(citationsNotFound)
            case "citations.in_use":
                return L10n.string(citationsInUse)
            case "evidencegraphs.invalid":
                return L10n.string(evidenceGraphsInvalid)
            case "evidencegraphs.artifact_in_use":
                return L10n.string(evidenceGraphsArtifactInUse)
            case "evidencegraphs.last_artifact":
                return L10n.string(evidenceGraphsLastArtifact)
            case "evidencegraphs.in_use":
                return L10n.string(evidenceGraphsInUse)
            case "evidencegraphs.last_graph":
                return L10n.string(evidenceGraphsLastGraph)
            case "observations.invalid":
                return L10n.string(observationsInvalid)
            case "observations.other_graph":
                return L10n.string(observationsOtherGraph)
            case "observations.picture_off_page":
                return L10n.string(observationsPictureOffPage)
            case "observations.edge_locked":
                return L10n.string(observationsEdgeLocked)
            case "observations.in_use":
                return L10n.string(observationsInUse)
            case "datevalues.invalid":
                return L10n.string(dateValuesInvalid)
            case "namevalues.invalid":
                return L10n.string(nameValuesInvalid)
            case "depictionvalues.invalid":
                return L10n.string(depictionValuesInvalid)
            case "deleteimpact.invalid":
                return L10n.string(deleteImpactInvalid)
            case "filederivatives.invalid":
                return L10n.string(fileDerivativesInvalid)
            case "filederivatives.unprocessable":
                return L10n.string(fileDerivativesUnprocessable)
            case "filederivatives.corrupt_object":
                return L10n.string(fileDerivativesCorruptObject)
            case "internal.unknown":
                return L10n.string(unknown)
            case "internal.unknown_method":
                return L10n.string(internalUnknownMethod)
            case "internal.migrations":
                return L10n.string(internalMigrations)
            default:
                return L10n.string(unknown)
            }
        }

        static func message(for error: Error) -> String {
            if error is CatalogSavedWithoutRow {
                return message(code: CoreInvokeError.savedNotReadCode, params: [])
            }
            if let coded = error as? CoreInvokeError {
                switch coded {
                case .coded(_, let code, _, let params):
                    return message(code: code, params: params)
                case .savedNotRead:
                    return message(code: CoreInvokeError.savedNotReadCode, params: [])
                case .failed:
                    return L10n.string(unknown)
                }
            }
            return L10n.string(unknown)
        }

        /// `ref.invalid` / `ref.invalid_prefix` / `ref.reserved_prefix` are
        /// minting / reserved-prefix failures and intentionally fall through to
        /// `unknown` unless a future client surfaces them as distinct copy.
    }
}

// MARK: - Citation formats

extension L10n.SourceTypes {
    /// The citation format editor on a Source type's page.
    enum Formats {
        static let sectionTitle = LocalizedStringResource(
            "sourceTypes.formats.sectionTitle",
            defaultValue: "Citation formats",
            comment: "Title of the citation formats section on a Source type page"
        )

        static let sectionHint = LocalizedStringResource(
            "sourceTypes.formats.sectionHint",
            defaultValue: "How citations of this type are written. Fields in braces fill from the Source, its Artifact, its Evidence graph and the citation; text in square brackets drops out when a field in it is empty.",
            comment: "Hint under the citation formats section title on an editable type"
        )

        static let sectionHintLocked = LocalizedStringResource(
            "sourceTypes.formats.sectionHintLocked",
            defaultValue: "How citations of this type are written. A plugin supplies these formats; they cannot be changed here.",
            comment: "Hint under the citation formats section title on a plugin type"
        )

        static let syntaxField = LocalizedStringResource(
            "sourceTypes.formats.syntax.field",
            defaultValue: "a field",
            comment: "Syntax strip meaning of { }, the braces around a field"
        )

        static let syntaxOr = LocalizedStringResource(
            "sourceTypes.formats.syntax.or",
            defaultValue: "or, if empty, the next",
            comment: "Syntax strip meaning of |, which takes the first field that has a value"
        )

        static let syntaxGroup = LocalizedStringResource(
            "sourceTypes.formats.syntax.group",
            defaultValue: "drops out when empty",
            comment: "Syntax strip meaning of [ ], an optional group"
        )

        static let syntaxItalic = LocalizedStringResource(
            "sourceTypes.formats.syntax.italic",
            defaultValue: "italic",
            comment: "Syntax strip meaning of * *, italic text"
        )

        static let syntaxEscape = LocalizedStringResource(
            "sourceTypes.formats.syntax.escape",
            defaultValue: "a literal { [ * or \\",
            comment: "Syntax strip meaning of a backslash, which makes the next character literal"
        )

        static let notShown = LocalizedStringResource(
            "sourceTypes.formats.notShown",
            defaultValue: "Not shown while the format has a warning",
            comment: "Preview line shown for a form whose format has a warning"
        )

        static let placeholderFull = LocalizedStringResource(
            "sourceTypes.formats.placeholder.full",
            defaultValue: "No full note: citations of this type show their plain citation line. Type { to add a field.",
            comment: "Placeholder of an empty full note format"
        )

        static let placeholderShort = LocalizedStringResource(
            "sourceTypes.formats.placeholder.short",
            defaultValue: "No short note. Type { to add a field.",
            comment: "Placeholder of an empty short note format"
        )

        static let placeholderList = LocalizedStringResource(
            "sourceTypes.formats.placeholder.list",
            defaultValue: "No source list entry. Type { to add a field.",
            comment: "Placeholder of an empty source list format"
        )

        static func completionEmpty(query: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.completion.empty",
            defaultValue: "No field matches “%@”",
            comment: "Line in the completion list when nothing matches; the argument is what was typed"
        ), query)
        }

        static func completionHighlighted(name: String, level: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.completion.highlighted",
            defaultValue: "%1$@, %2$@",
            comment: "Spoken for the highlighted completion row, for a row with a level; arguments are the placeholder name then its level"
        ), name, level)
        }

        static func countLine(used: String, limit: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.count",
            defaultValue: "%1$@ / %2$@",
            comment: "Character count of a format against its limit; arguments are the count then the limit, formatted for the locale"
        ), used, limit)
        }

        static func countSpoken(used: String, limit: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.countSpoken",
            defaultValue: "%1$@ of %2$@ characters",
            comment: "Spoken character count of a format; arguments are the count then the limit"
        ), used, limit)
        }

        static func warningAt(message: String, quote: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.warning.at",
            defaultValue: "%1$@ at “%2$@”",
            comment: "Warning line; arguments are the message then the quoted text it is about"
        ), message, quote)
        }

        static let warningHint = LocalizedStringResource(
            "sourceTypes.formats.warning.hint",
            defaultValue: "Selects it in the format",
            comment: "VoiceOver hint of a warning line, which selects the text it is about"
        )

        static func sharedKeyLabel(key: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.sharedKey.label",
            defaultValue: "Which %@ field?",
            comment: "Label of the select on a warning about a key two fields share; the argument is the key"
        ), key)
        }

        static func sharedKeyOption(label: String, origin: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.sharedKey.option",
            defaultValue: "%1$@ · %2$@",
            comment: "Option of that select; arguments are the field label then where it comes from"
        ), label, origin)
        }

        static let previewTitle = LocalizedStringResource(
            "sourceTypes.formats.preview.title",
            defaultValue: "Preview",
            comment: "Micro-caps tag over a format's rendered preview"
        )

        static let previewWith = LocalizedStringResource(
            "sourceTypes.formats.preview.with",
            defaultValue: "Preview with",
            comment: "Label of the Source picker above the previews"
        )

        static func previewPlaceholder(type: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.preview.placeholder",
            defaultValue: "Choose a %@ Source",
            comment: "Placeholder of the preview Source picker; the argument is the type's label"
        ), type)
        }

        static let previewHint = LocalizedStringResource(
            "sourceTypes.formats.preview.hint",
            defaultValue: "Full and short notes use the Source's first citation.",
            comment: "Hint under the preview Source picker"
        )

        static let noFormat = LocalizedStringResource(
            "sourceTypes.formats.preview.noFormat",
            defaultValue: "No format",
            comment: "Shown for a form with no format"
        )

        static func noSources(type: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.preview.noSources",
            defaultValue: "No %@ Source yet. Add one to preview these formats; warnings still show.",
            comment: "Note where the preview picker would be when the type has no Sources; the argument is the type's label"
        ), type)
        }

        static let previewFailedTitle = LocalizedStringResource(
            "sourceTypes.formats.preview.failedTitle",
            defaultValue: "The preview could not be shown",
            comment: "Title of the retry callout when the preview call fails"
        )

        static func previewSpoken(form: String, text: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.preview.spoken",
            defaultValue: "%1$@: %2$@",
            comment: "VoiceOver text of one preview; arguments are the form title then the rendered text"
        ), form, text)
        }

        static let saveRefused = LocalizedStringResource(
            "sourceTypes.formats.saveRefused",
            defaultValue: "Fix the marked formats, then save.",
            comment: "Danger callout beside Save when a format has a warning and nothing was saved"
        )

        static let toastSavedTitle = LocalizedStringResource(
            "sourceTypes.formats.toast.savedTitle",
            defaultValue: "Citation formats saved",
            comment: "Toast title after saving only citation formats"
        )

        static func toastSavedBody(label: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.toast.savedBody",
            defaultValue: "%@’s citations now use these formats.",
            comment: "Toast body after saving only citation formats; the argument is the type's label"
        ), label)
        }

        static func toastBothBody(label: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.toast.bothBody",
            defaultValue: "%@ and its citation formats are saved.",
            comment: "Toast body after saving the details and the citation formats together; the argument is the type's label"
        ), label)
        }

        static let loading = LocalizedStringResource(
            "sourceTypes.formats.loading",
            defaultValue: "Reading the citation formats",
            comment: "Caption while a Source type's citation formats are read"
        )

        static let loadErrorTitle = LocalizedStringResource(
            "sourceTypes.formats.loadErrorTitle",
            defaultValue: "The citation formats could not be read",
            comment: "Title of the notice when a Source type's citation formats could not be read"
        )

        static let previewNoMatch = LocalizedStringResource(
            "sourceTypes.formats.preview.noMatch",
            defaultValue: "No Source matches",
            comment: "Line in the preview Source picker when nothing matches what was typed"
        )

        static func readerLabel(form: String) -> String {
            return L10n.format(LocalizedStringResource(
            "sourceTypes.formats.readerLabel",
            defaultValue: "%@, read only",
            comment: "VoiceOver label of a read-only format; the argument is the form title"
        ), form)
        }
    }
}

extension L10n {
    /// Domain copy for citation formats: the names of the built-in placeholders and of the levels,
    /// each form's title and meaning, the missing line, and one message per diagnostic code.
    enum CitationFormats {
        static let nameSourceTitle = LocalizedStringResource(
            "citationFormats.builtin.sourceTitle",
            defaultValue: "Title",
            comment: "Name of the built-in placeholder sourceTitle"
        )

        static let nameSourceType = LocalizedStringResource(
            "citationFormats.builtin.sourceType",
            defaultValue: "Type",
            comment: "Name of the built-in placeholder sourceType"
        )

        static let nameSourceDate = LocalizedStringResource(
            "citationFormats.builtin.sourceDate",
            defaultValue: "Date",
            comment: "Name of the built-in placeholder sourceDate"
        )

        static let nameArtifactLabel = LocalizedStringResource(
            "citationFormats.builtin.artifactLabel",
            defaultValue: "Label",
            comment: "Name of the built-in placeholder artifactLabel"
        )

        static let nameGraphName = LocalizedStringResource(
            "citationFormats.builtin.graphName",
            defaultValue: "Name",
            comment: "Name of the built-in placeholder graphName"
        )

        static let nameCitationImage = LocalizedStringResource(
            "citationFormats.builtin.citationImage",
            defaultValue: "Image",
            comment: "Name of the built-in placeholder citationImage"
        )

        static let nameCitationLabel = LocalizedStringResource(
            "citationFormats.builtin.citationLabel",
            defaultValue: "Label",
            comment: "Name of the built-in placeholder citationLabel"
        )

        static let nameDateYear = LocalizedStringResource(
            "citationFormats.builtin.sourceDate.year",
            defaultValue: "Date, year only",
            comment: "Name of the Source date placeholder that prints only the year"
        )

        static let levelSource = LocalizedStringResource(
            "citationFormats.level.source",
            defaultValue: "Source",
            comment: "Plain name of the source level of a citation"
        )

        static let levelArtifact = LocalizedStringResource(
            "citationFormats.level.artifact",
            defaultValue: "Artifact",
            comment: "Plain name of the artifact level of a citation"
        )

        static let levelGraph = LocalizedStringResource(
            "citationFormats.level.graph",
            defaultValue: "Evidence graph",
            comment: "Plain name of the graph level of a citation"
        )

        static let levelCitation = LocalizedStringResource(
            "citationFormats.level.citation",
            defaultValue: "Citation",
            comment: "Plain name of the citation level of a citation"
        )

        static let titleFull = LocalizedStringResource(
            "citationFormats.form.full.title",
            defaultValue: "Full note",
            comment: "Title of the full citation form"
        )

        static let meaningFull = LocalizedStringResource(
            "citationFormats.form.full.meaning",
            defaultValue: "The first time a source is cited",
            comment: "Meaning line of the full citation form"
        )

        static let titleShort = LocalizedStringResource(
            "citationFormats.form.short.title",
            defaultValue: "Short note",
            comment: "Title of the short citation form"
        )

        static let meaningShort = LocalizedStringResource(
            "citationFormats.form.short.meaning",
            defaultValue: "Each later citation",
            comment: "Meaning line of the short citation form"
        )

        static let titleList = LocalizedStringResource(
            "citationFormats.form.list.title",
            defaultValue: "Source list",
            comment: "Title of the list citation form"
        )

        static let meaningList = LocalizedStringResource(
            "citationFormats.form.list.meaning",
            defaultValue: "The entry in a list of sources",
            comment: "Meaning line of the list citation form"
        )

        static func missingLine(options: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.missing",
            defaultValue: "Missing: %@",
            comment: "Line under a preview naming what a needed placeholder lacks; the argument is the options"
        ), options)
        }

        static func missingOption(name: String, level: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.missing.option",
            defaultValue: "%1$@ on the %2$@",
            comment: "One option of a missing line; arguments are the name then the level name"
        ), name, level)
        }

        static func missingOptionSameName(level: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.missing.optionSameName",
            defaultValue: "on the %@",
            comment: "A later option of a missing line with the first one's name; the argument is the level name"
        ), level)
        }

        static let missingJoin = LocalizedStringResource(
            "citationFormats.missing.join",
            defaultValue: ", or ",
            comment: "Joins a chain's options wherever they are listed: a missing line, and a metadata row's \"Or fill in\" hint"
        )

        static let diagGeneric = LocalizedStringResource(
            "citationFormats.diagnostic.generic",
            defaultValue: "This part of the format cannot be read",
            comment: "Warning message for the generic mistake in a citation format"
        )

        static func diagTooLong(characters: String, over: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.diagnostic.too_long",
            defaultValue: "Too long: %1$@ characters, %2$@ over",
            comment: "Warning message for the too_long mistake in a citation format"
        ), characters, over)
        }

        static let diagTooLongStored = LocalizedStringResource(
            "citationFormats.diagnostic.too_long_stored",
            defaultValue: "Too many fields for one format",
            comment: "Warning message for the too_long mistake when the format is within the character limit but too large once stored"
        )

        static let diagTooDeep = LocalizedStringResource(
            "citationFormats.diagnostic.too_deep",
            defaultValue: "Too many groups and italics inside each other",
            comment: "Warning message for the too_deep mistake in a citation format"
        )

        static let diagUnclosedPlaceholder = LocalizedStringResource(
            "citationFormats.diagnostic.unclosed_placeholder",
            defaultValue: "Unclosed field",
            comment: "Warning message for the unclosed_placeholder mistake in a citation format"
        )

        static let diagStrayCloseBrace = LocalizedStringResource(
            "citationFormats.diagnostic.stray_close_brace",
            defaultValue: "This brace closes nothing",
            comment: "Warning message for the stray_close_brace mistake in a citation format"
        )

        static let diagUnclosedGroup = LocalizedStringResource(
            "citationFormats.diagnostic.unclosed_group",
            defaultValue: "Unclosed group",
            comment: "Warning message for the unclosed_group mistake in a citation format"
        )

        static let diagStrayCloseBracket = LocalizedStringResource(
            "citationFormats.diagnostic.stray_close_bracket",
            defaultValue: "This bracket closes no group",
            comment: "Warning message for the stray_close_bracket mistake in a citation format"
        )

        static let diagUnclosedItalic = LocalizedStringResource(
            "citationFormats.diagnostic.unclosed_italic",
            defaultValue: "Unclosed italic",
            comment: "Warning message for the unclosed_italic mistake in a citation format"
        )

        static let diagBadEscape = LocalizedStringResource(
            "citationFormats.diagnostic.bad_escape",
            defaultValue: "A backslash can only come before { } [ ] * or \\",
            comment: "Warning message for the bad_escape mistake in a citation format"
        )

        static let diagGroupWithoutPlaceholder = LocalizedStringResource(
            "citationFormats.diagnostic.group_without_placeholder",
            defaultValue: "A group needs a field in it",
            comment: "Warning message for the group_without_placeholder mistake in a citation format"
        )

        static let diagEmptyOption = LocalizedStringResource(
            "citationFormats.diagnostic.empty_option",
            defaultValue: "Empty field",
            comment: "Warning message for the empty_option mistake in a citation format"
        )

        static let diagBadCharacter = LocalizedStringResource(
            "citationFormats.diagnostic.bad_character",
            defaultValue: "A field name cannot hold this character",
            comment: "Warning message for the bad_character mistake in a citation format"
        )

        static let diagMetaAtLevel = LocalizedStringResource(
            "citationFormats.diagnostic.meta_at_level",
            defaultValue: "Write meta. with no level: a field is read from the nearest level that has it",
            comment: "Warning message for the meta_at_level mistake in a citation format"
        )

        static let diagUnknownLevel = LocalizedStringResource(
            "citationFormats.diagnostic.unknown_level",
            defaultValue: "Not a field or a level: write meta. and the field, or source, artifact, graph or citation before a built-in",
            comment: "Warning message for the unknown_level mistake in a citation format"
        )

        static let diagBadField = LocalizedStringResource(
            "citationFormats.diagnostic.bad_field",
            defaultValue: "Not a field key",
            comment: "Warning message for the bad_field mistake in a citation format"
        )

        static let diagUnknownBuiltin = LocalizedStringResource(
            "citationFormats.diagnostic.unknown_builtin",
            defaultValue: "Not a built-in field at this level",
            comment: "Warning message for the unknown_builtin mistake in a citation format"
        )

        static let diagUnknownOption = LocalizedStringResource(
            "citationFormats.diagnostic.unknown_option",
            defaultValue: "This option does not apply here",
            comment: "Warning message for the unknown_option mistake in a citation format"
        )

        static let diagNotInListForm = LocalizedStringResource(
            "citationFormats.diagnostic.not_in_list_form",
            defaultValue: "The source list reads the Source only",
            comment: "Warning message for the not_in_list_form mistake in a citation format"
        )

        static func diagUnknownField(key: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.diagnostic.unknown_field",
            defaultValue: "No field has the key %@",
            comment: "Warning message for the unknown_field mistake in a citation format"
        ), key)
        }

        static func diagAmbiguousField(key: String) -> String {
            return L10n.format(LocalizedStringResource(
            "citationFormats.diagnostic.ambiguous_field",
            defaultValue: "Two fields have the key %@: choose one",
            comment: "Warning message for the ambiguous_field mistake in a citation format"
        ), key)
        }
    }
}

extension L10n.CitationFormats {
    /// The form's title as a resource, for a spoken label.
    static func formTitleResource(_ form: CitationForm) -> LocalizedStringResource {
        switch form {
        case .full: titleFull
        case .short: titleShort
        case .list: titleList
        }
    }

    /// A built-in placeholder's name; `.sourceDate` with `.year` is "Date, year only".
    static func builtinName(_ builtin: CitationBuiltin, option: CitationOption? = nil) -> String {
        switch builtin {
        case .sourceTitle: L10n.string(nameSourceTitle)
        case .sourceType: L10n.string(nameSourceType)
        case .sourceDate: L10n.string(option == .year ? nameDateYear : nameSourceDate)
        case .artifactLabel: L10n.string(nameArtifactLabel)
        case .graphName: L10n.string(nameGraphName)
        case .citationImage: L10n.string(nameCitationImage)
        case .citationLabel: L10n.string(nameCitationLabel)
        }
    }

    /// The plain name of a level: "Source", "Artifact", "Evidence graph", "Citation".
    static func levelName(_ level: Level) -> String {
        switch level {
        case .source: L10n.string(levelSource)
        case .artifact: L10n.string(levelArtifact)
        case .graph: L10n.string(levelGraph)
        case .citation: L10n.string(levelCitation)
        }
    }

    static func formTitle(_ form: CitationForm) -> String {
        switch form {
        case .full: L10n.string(titleFull)
        case .short: L10n.string(titleShort)
        case .list: L10n.string(titleList)
        }
    }

    static func formMeaning(_ form: CitationForm) -> String {
        switch form {
        case .full: L10n.string(meaningFull)
        case .short: L10n.string(meaningShort)
        case .list: L10n.string(meaningList)
        }
    }

    /// The message of one mistake. `key` is the text the warning is about (what `unknown_field` and
    /// `ambiguous_field` name); `characters` is how long a too-long format is. A code Swift does not
    /// know, or none, reads as the generic message.
    static func diagnostic(_ code: CitationDiagnosticCode?, key: String, characters: Int = 0) -> String {
        guard let code else { return L10n.string(diagGeneric) }
        switch code {
        case .unknownForm: return L10n.string(diagGeneric)
        case .tooLong:
            // Within the character limit, it is the stored form (fields written as ids) that is too large.
            guard characters > CitationFormatLimit.maxCharacters else { return L10n.string(diagTooLongStored) }
            let over = characters - CitationFormatLimit.maxCharacters
            return diagTooLong(characters: grouped(characters), over: grouped(over))
        case .tooDeep: return L10n.string(diagTooDeep)
        case .unclosedPlaceholder: return L10n.string(diagUnclosedPlaceholder)
        case .strayCloseBrace: return L10n.string(diagStrayCloseBrace)
        case .unclosedGroup: return L10n.string(diagUnclosedGroup)
        case .strayCloseBracket: return L10n.string(diagStrayCloseBracket)
        case .unclosedItalic: return L10n.string(diagUnclosedItalic)
        case .badEscape: return L10n.string(diagBadEscape)
        case .groupWithoutPlaceholder: return L10n.string(diagGroupWithoutPlaceholder)
        case .emptyOption: return L10n.string(diagEmptyOption)
        case .badCharacter: return L10n.string(diagBadCharacter)
        case .metaAtLevel: return L10n.string(diagMetaAtLevel)
        case .unknownLevel: return L10n.string(diagUnknownLevel)
        case .badField: return L10n.string(diagBadField)
        case .unknownBuiltin: return L10n.string(diagUnknownBuiltin)
        case .unknownOption: return L10n.string(diagUnknownOption)
        case .notInListForm: return L10n.string(diagNotInListForm)
        case .unknownField: return diagUnknownField(key: key)
        case .ambiguousField: return diagAmbiguousField(key: key)
        }
    }

    /// A count grouped by the locale: "4,012".
    static func grouped(_ number: Int) -> String {
        number.formatted(.number.locale(L10n.formattingLocale))
    }

    /// The name of one option of a chain: its field's label, else its built-in's name, else "".
    static func optionName(_ option: CatalogCitationOption) -> String {
        if let field = option.field { return field.label }
        return option.builtin.map { builtinName($0) } ?? ""
    }

    /// The names of a chain's options, joined as a missing line joins them, with no level: an
    /// option with no name and a name already listed are skipped.
    static func optionNames(_ chain: [CatalogCitationOption]) -> String {
        var names: [String] = []
        for option in chain {
            let name = optionName(option)
            if !name.isEmpty, !names.contains(name) { names.append(name) }
        }
        return names.joined(separator: L10n.string(missingJoin))
    }

    /// The missing line for one needed chain: "Missing: Line on the Evidence graph, or on the Source". An
    /// option with no level (a field read from the nearest level that has it) reads its name alone; one with
    /// a level that has the name of an earlier option with a level reads "on the <level>" alone.
    static func missing(_ chain: [CatalogCitationOption]) -> String {
        var parts: [String] = []
        var namesWithALevel: Set<String> = []
        for option in chain {
            let name = optionName(option)
            guard let level = option.level else {
                parts.append(name)
                continue
            }
            parts.append(
                namesWithALevel.contains(name)
                    ? missingOptionSameName(level: levelName(level))
                    : missingOption(name: name, level: levelName(level))
            )
            namesWithALevel.insert(name)
        }
        guard !parts.isEmpty else { return "" }
        return missingLine(options: parts.joined(separator: L10n.string(missingJoin)))
    }
}
