import Foundation
import Observation

/// Property value type wording. Which types a researcher may create is Go's
/// rule (`propertymeta.Types`), read from the snapshot.
enum SubjectPropertyValueType {
    static func label(_ valueType: String) -> LocalizedStringResource {
        PropertyValueType(rawValue: valueType)?.label ?? L10n.Properties.valueTypeText
    }
}

/// State for the **Properties** workspace destination (S7-D2 board / S7-05).
@MainActor
@Observable
final class PropertiesModel {
    struct Draft: Equatable {
        var label: String
        var valueType: String
        var description: String
        /// `single` or `multiple`. Create defaults to one value.
        var cardinality: String = PropertyCardinality.single.rawValue
        var bindTypeIDs: Set<String>

        /// Picks the value type. A type whose Holds is locked holds one value,
        /// so the draft goes back to it.
        mutating func chooseValueType(_ valueType: String, holdsLocked: Bool) {
            self.valueType = valueType
            if holdsLocked { cardinality = PropertyCardinality.single.rawValue }
        }

        mutating func toggleBind(typeID: String) {
            if bindTypeIDs.contains(typeID) {
                bindTypeIDs.remove(typeID)
            } else {
                bindTypeIDs.insert(typeID)
            }
        }
    }

    private(set) var selectedTypeKey: String?
    var searchQuery = ""
    /// ComboBox selection for “Add a property to {Type}” (resets after bind).
    var addPropertySelection = ""
    private(set) var selectedPropertyID: String?
    private(set) var createOpen = false
    var draft: Draft?
    private(set) var isEditingIdentity = false
    /// Shown after a cardinality change until the researcher picks another property.
    private(set) var cardinalityNotice = false
    private(set) var isSaving = false
    var formError: String?
    /// The create sheet's own error: its validation and write failures. Only the sheet draws it.
    private(set) var createError: String?
    private(set) var lockedCallout: String?
    let deleteImpact = DeleteImpactFlow()
    var pendingImpact: PVDeleteImpactRequest? {
        get { deleteImpact.request }
        set { deleteImpact.applyRequest(newValue) }
    }
    var isDeleting: Bool { deleteImpact.isRunning }
    var deleteError: String? { deleteImpact.error }
    var searchFocused = false

    private let userID: String
    private let store: any GenealogyStore
    private let session: WorkspaceSession

    init(
        session: WorkspaceSession,
        userID: String,
        store: any GenealogyStore
    ) {
        self.session = session
        self.userID = userID
        self.store = store
    }

    static func workspaceKey(for session: WorkspaceSession) -> CatalogQueryKey {
        .propertiesWorkspace(project: session.projectKey)
    }

    static func usedByKey(for session: WorkspaceSession) -> CatalogQueryKey {
        .usedBy(project: session.projectKey, kind: .property)
    }

    func warmWorkspaceQuery() {
        let _: QueryHandle<PropertiesSnapshot> = session.query(Self.workspaceKey(for: session))
        let _: QueryHandle<[String: Int]> = session.query(Self.usedByKey(for: session))
    }

    /// How many Observations and terms hold a Property (the delete-impact total).
    /// Nil until the counts have a value; a Property created after they were read
    /// is absent from them and reads 0. After a failed reload the last value stays.
    func usedBy(propertyID: String) -> Int? {
        let handle: QueryHandle<[String: Int]>? = session.queryHandle(Self.usedByKey(for: session))
        guard let counts = handle?.value else { return nil }
        return counts[propertyID] ?? 0
    }

    var snapshot: PropertiesSnapshot {
        session.queryHandle(Self.workspaceKey(for: session))?.value ?? .empty
    }

    var loadError: Error? {
        guard snapshot.properties.isEmpty else { return nil }
        let handle: QueryHandle<PropertiesSnapshot>? = session.queryHandle(Self.workspaceKey(for: session))
        return handle?.error
    }

    var types: [CatalogSubjectType] { snapshot.typesInPaletteOrder }

    var selectedType: CatalogSubjectType? {
        guard let selectedTypeKey else { return nil }
        return snapshot.types.first { $0.key == selectedTypeKey }
    }

    /// Board: type filter + keyword search only (no origin / value-type filters).
    var visibleProperties: [CatalogProperty] {
        let q = TextMatch.Query(searchQuery)
        return snapshot.properties
            .filter { property in
                if let selectedTypeKey,
                   let type = snapshot.types.first(where: { $0.key == selectedTypeKey }) {
                    let bound = snapshot.propertiesByTypeID[type.id]?.contains { $0.property.id == property.id } == true
                    if !bound { return false }
                }
                return q.matches(property.label, property.key)
            }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }

    /// What the table card's body draws. Searching means what the filter means
    /// by it (`TextMatch.Query`), so spaces or a lone `-` never show a no-match
    /// state over rows. A search wins over an empty type.
    var tablePresentation: PropertiesTablePresentation {
        let rows = visibleProperties
        if !rows.isEmpty { return .rows(rows) }
        if snapshot.properties.isEmpty { return .nothing }
        if !TextMatch.Query(searchQuery).isEmpty {
            return .noMatch(
                query: searchQuery.trimmingCharacters(in: .whitespacesAndNewlines),
                typeLabel: selectedType?.label
            )
        }
        if let selectedType { return .emptyType(label: selectedType.label) }
        return .nothing
    }

    /// Unbound properties offered by the “Add a property to {Type}” combo.
    var addPropertyOptions: [PVComboBoxOption] {
        guard let type = selectedType else { return [] }
        return snapshot.properties
            .filter { snapshot.binding(propertyID: $0.id, typeID: type.id) == nil }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
            .map {
                PVComboBoxOption(
                    value: $0.id,
                    label: $0.label,
                    subtext: "\($0.key) · \($0.valueType) · \($0.origin)",
                    spokenLabel: L10n.DesignSystem.spokenJoin([$0.label, $0.key, $0.valueType, $0.origin])
                )
            }
    }

    var selectedProperty: CatalogProperty? {
        guard let selectedPropertyID else { return nil }
        return snapshot.properties.first { $0.id == selectedPropertyID }
    }

    var draftKey: String {
        Self.draftKey(label: draft?.label ?? "")
    }

    static func draftKey(label: String) -> String {
        FieldSlug.kebab(label)
    }

    var canSubmitCreate: Bool {
        canSubmitCreate(draft)
    }

    func canSubmitCreate(_ draft: Draft?) -> Bool {
        guard let draft, !isSaving else { return false }
        let label = draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        return !label.isEmpty
            && !FieldSlug.kebab(label).isEmpty
            && acceptsValueType(draft.valueType)
    }

    /// The create picker's types: Go's creatable list, or the draft's own type
    /// until the first load (⌘N and Add can open create before it).
    var offeredValueTypes: [String] {
        snapshot.valueTypeRules.isEmpty
            ? [draft?.valueType ?? PropertyValueType.text.rawValue]
            : snapshot.creatableValueTypes
    }

    /// Whether create takes a value type. While the first load is pending Go
    /// decides, and its refusal shows through the create error path. After a
    /// failed load there is no list to go by, so create takes nothing.
    func acceptsValueType(_ valueType: String) -> Bool {
        if snapshot.valueTypeRules.isEmpty { return loadError == nil }
        return snapshot.creatableValueTypes.contains(valueType)
    }

    /// The failed first load that leaves create with no value types to offer.
    var createLoadError: Error? {
        snapshot.valueTypeRules.isEmpty ? loadError : nil
    }

    var showsDelete: Bool { selectedProperty != nil }
    var canDeleteSelected: Bool { selectedProperty != nil }

    var deleteTooltip: LocalizedStringResource { L10n.Properties.deleteProperty }

    var deleteAccessibilityLabel: String {
        guard let property = selectedProperty else {
            return L10n.string(L10n.Properties.deleteProperty)
        }
        return L10n.Properties.deletePropertyAccessibility(label: property.label)
    }

    /// What VoiceOver reads for a Property's table row: label, key (two Properties may share a
    /// label), value type, origin, how many types it is bound to, and their labels.
    func rowAccessibilityLabel(for property: CatalogProperty) -> String {
        let bound = snapshot.boundTypes(for: property.id)
        let spoken = L10n.Properties.rowAccessibility(
            label: property.label,
            key: property.key,
            valueType: L10n.string(SubjectPropertyValueType.label(property.valueType)),
            origin: PropertiesOriginCell.spokenOrigin(property.origin),
            bound: L10n.Properties.rowBoundAnnouncement(count: bound.count)
        )
        guard !bound.isEmpty else { return spoken }
        return spoken + ", " + bound.map(\.label).joined(separator: ", ")
    }

    var canEditSelected: Bool {
        guard let property = selectedProperty else { return false }
        return !CatalogOrigin.isPlugin(property.origin)
    }

    /// Why Holds is read-only, or nil when a researcher can change it. A
    /// single-only value type holds one value whoever made the Property; a
    /// seeded or plugin Property is set by Provenencia. With no rules loaded
    /// Go decides.
    func holdsLockReason(valueType: String, origin: String) -> String? {
        if snapshot.valueTypeRule(valueType)?.singleOnly == true {
            return L10n.Properties.holdsSingleOnly(
                typeLabel: L10n.string(SubjectPropertyValueType.label(valueType))
            )
        }
        if origin != CatalogOrigin.user { return L10n.string(L10n.Properties.holdsLocked) }
        return nil
    }

    var canEditCardinality: Bool {
        selectedProperty.map {
            holdsLockReason(valueType: $0.valueType, origin: $0.origin) == nil
        } ?? false
    }

    func isEditDirty(label: String, description: String) -> Bool {
        guard let property = selectedProperty else { return false }
        return label.trimmingCharacters(in: .whitespacesAndNewlines) != property.label
            || description.trimmingCharacters(in: .whitespacesAndNewlines) != property.description
    }

    func canSubmitEdit(label: String, description: String) -> Bool {
        guard canEditSelected, !isSaving else { return false }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && isEditDirty(label: label, description: description)
    }

    var pendingDeleteProperty: CatalogProperty? {
        guard let id = deleteImpact.request?.target.id else { return nil }
        return snapshot.properties.first { $0.id == id }
    }

    // MARK: Selection

    /// Reconciles strip category + inspector row to `location` once the snapshot is cached.
    /// Both levels are history identity; a missing type key or property id prunes to the list root.
    @discardableResult
    func syncSelection(from location: WorkspaceLocation) -> WorkspaceLocationReconcile {
        guard location.section == .properties else { return .ignored }
        guard let handle: QueryHandle<PropertiesSnapshot> = session.queryHandle(Self.workspaceKey(for: session)),
              handle.status == .ready || !snapshot.properties.isEmpty else { return .ignored }
        if createOpen { return .ignored }
        if let key = location.subjectTypeKey, !snapshot.types.contains(where: { $0.key == key }) {
            applySelection(typeKey: nil, propertyID: nil)
            return .missingDeepId
        }
        if let id = location.propertyId, !snapshot.properties.contains(where: { $0.id == id }) {
            applySelection(typeKey: location.subjectTypeKey, propertyID: nil)
            return .missingDeepId
        }
        applySelection(typeKey: location.subjectTypeKey, propertyID: location.propertyId)
        return .applied
    }

    /// Committed place for a strip press. Board: pressing the focused type again clears the filter.
    func location(afterPressingType key: String?) -> WorkspaceLocation {
        location(typeKey: typeKey(afterPressing: key), propertyID: selectedPropertyID)
    }

    /// Committed place for an inspector row pick; keeps the strip category.
    func location(selectingProperty id: String?) -> WorkspaceLocation {
        location(typeKey: selectedTypeKey, propertyID: id)
    }

    private func location(typeKey: String?, propertyID: String?) -> WorkspaceLocation {
        let property = propertyID.flatMap { id in snapshot.properties.first { $0.id == id } }
        let type = typeKey.flatMap { key in snapshot.types.first { $0.key == key } }
        return WorkspaceLocation(
            section: .properties,
            subjectTypeKey: typeKey,
            propertyId: propertyID,
            title: property?.label ?? type?.label
        )
    }

    private func typeKey(afterPressing key: String?) -> String? {
        (key != nil && key == selectedTypeKey) ? nil : key
    }

    /// Applies UI state for a strip press. History owns the committed place — see `location(afterPressingType:)`.
    func selectType(_ key: String?) {
        applyType(typeKey(afterPressing: key))
    }

    /// Applies UI state for a row pick. History owns the committed place — see `location(selectingProperty:)`.
    func selectProperty(_ id: String?) {
        cancelEdit()
        if id != selectedPropertyID {
            cardinalityNotice = false
        }
        selectedPropertyID = id
        lockedCallout = nil
        formError = nil
    }

    /// Idempotent: re-applying the current place must not discard an in-progress identity edit.
    private func applySelection(typeKey: String?, propertyID: String?) {
        if typeKey != selectedTypeKey {
            applyType(typeKey)
        }
        if propertyID != selectedPropertyID {
            selectProperty(propertyID)
        }
    }

    private func applyType(_ key: String?) {
        selectedTypeKey = key
        lockedCallout = nil
        addPropertySelection = ""
    }

    func focusSearch() {
        searchFocused = true
    }

    /// Empties the search and focuses the field: the empty state's button,
    /// which had the pointer, disappears with the query.
    func clearSearch() {
        searchQuery = ""
        focusSearch()
    }

    func openCreate() {
        formError = nil
        createError = nil
        lockedCallout = nil
        createOpen = true
        var bind = Set<String>()
        if let selectedType {
            bind.insert(selectedType.id)
        }
        draft = Draft(
            label: "",
            valueType: PropertyValueType.text.rawValue,
            description: "",
            cardinality: PropertyCardinality.single.rawValue,
            bindTypeIDs: bind
        )
    }

    func closeCreate() {
        createOpen = false
        draft = nil
        formError = nil
        createError = nil
    }

    func beginEdit() {
        guard canEditSelected else { return }
        isEditingIdentity = true
        formError = nil
    }

    func cancelEdit() {
        isEditingIdentity = false
        formError = nil
    }

    @discardableResult
    func submitEdit(label: String, description: String) async -> Bool {
        guard let property = selectedProperty, canSubmitEdit(label: label, description: description) else {
            return false
        }
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        isSaving = true
        formError = nil
        defer { isSaving = false }
        do {
            let (updated, effects) = try await session.saving {
                try await store.updateProperty(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    propertyID: property.id,
                    label: trimmedLabel,
                    valueType: property.valueType,
                    description: trimmedDescription,
                    cardinality: property.cardinality
                )
            }
            session.apply(effects)
            isEditingIdentity = false
            session.toasts.add(
                tone: .success,
                title: L10n.string(L10n.Properties.toastUpdatedTitle),
                message: L10n.Properties.toastUpdatedBody(label: updated.label, key: updated.key)
            )
            return true
        } catch is CatalogSavedWithoutRow {
            isEditingIdentity = false
            return true
        } catch {
            formError = L10n.Errors.message(for: error)
            return false
        }
    }

    /// Saves Holds immediately. The value already stored is a no-op. Seeded, plugin and single-only Properties stay fixed.
    @discardableResult
    func setCardinality(_ cardinality: String) async -> Bool {
        guard canEditCardinality, let property = selectedProperty, !isSaving else { return false }
        guard cardinality == PropertyCardinality.single.rawValue
            || cardinality == PropertyCardinality.multiple.rawValue else { return false }
        guard cardinality != property.cardinality else { return false }
        isSaving = true
        formError = nil
        defer { isSaving = false }
        do {
            let (_, effects) = try await session.saving {
                try await store.updateProperty(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    propertyID: property.id,
                    label: property.label,
                    valueType: property.valueType,
                    description: property.description,
                    cardinality: cardinality
                )
            }
            session.apply(effects)
            cardinalityNotice = true
            return true
        } catch is CatalogSavedWithoutRow {
            cardinalityNotice = true
            return true
        } catch {
            formError = L10n.Errors.message(for: error)
            return false
        }
    }

    func askDelete() async {
        guard let property = selectedProperty else { return }
        cancelEdit()
        await deleteImpact.ask(
            kind: .property,
            id: property.id,
            ref: property.key,
            title: property.label
        ) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: .property,
                id: property.id
            )
        }
    }

    func cancelDelete() {
        deleteImpact.cancel()
    }

    @discardableResult
    func confirmPendingImpact() async -> Bool {
        guard let property = pendingDeleteProperty else { return false }
        return await deleteImpact.confirm { target in
            do {
                let effects = try await session.saving {
                    try await store.deleteProperty(
                        projectDir: session.projectKey.projectDir,
                        userID: userID,
                        propertyID: target.id
                    )
                }
                session.apply(effects)
                session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.Properties.toastDeletedTitle),
                    message: L10n.Properties.toastDeletedBody(label: property.label)
                )
            } catch is CatalogSavedWithoutRow {}
            selectedPropertyID = nil
            cardinalityNotice = false
            formError = nil
            cancelEdit()
        }
    }

    /// ComboBox picked an unbound property — bind it to the focused type.
    /// Returns the place the caller must commit so the new inspector row survives reload.
    @discardableResult
    func addPropertyFromCombo() async -> WorkspaceLocation? {
        guard let type = selectedType,
              !addPropertySelection.isEmpty,
              let property = snapshot.properties.first(where: { $0.id == addPropertySelection })
        else { return nil }
        selectedPropertyID = property.id
        await toggleBinding(to: type)
        addPropertySelection = ""
        return location(selectingProperty: property.id)
    }

    /// `.saved` carries the created Property's place for the sheet's `onSave` to go to; the sheet
    /// closes itself, and `.savedWithoutRow` closes it with no place (the write saved and its reply
    /// was lost).
    @discardableResult
    func submitCreate(_ incoming: Draft? = nil) async -> CatalogSheetSave<WorkspaceLocation> {
        guard let draft = incoming ?? draft else { return .failed }
        let label = draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else {
            createError = L10n.string(L10n.Properties.errorLabelRequired)
            return .failed
        }
        guard acceptsValueType(draft.valueType) else {
            createError = L10n.string(L10n.Properties.errorValueType)
            return .failed
        }
        isSaving = true
        createError = nil
        defer { isSaving = false }
        do {
            let created: CatalogProperty
            let createdEffects: CatalogWriteEffects
            do {
                (created, createdEffects) = try await session.saving {
                    try await store.createProperty(
                        projectDir: session.projectKey.projectDir,
                        userID: userID,
                        label: label,
                        valueType: draft.valueType,
                        description: draft.description,
                        cardinality: draft.cardinality
                    )
                }
            } catch is CatalogSavedWithoutRow {
                // Saved with no row to bind or go to: the dialog closes and the list shows the Property.
                return .savedWithoutRow
            }
            // Each write's effects apply as it lands: a failed bind keeps the
            // dialog open with `createError` set, and the created Property is in
            // the list behind it.
            session.apply(createdEffects)
            for typeID in draft.bindTypeIDs {
                do {
                    let boundEffects = try await session.saving {
                        try await store.assignSubjectTypeProperty(
                            projectDir: session.projectKey.projectDir,
                            userID: userID,
                            subjectTypeID: typeID,
                            propertyID: created.id
                        )
                    }
                    session.apply(boundEffects)
                } catch is CatalogSavedWithoutRow {}
            }
            selectedPropertyID = created.id
            session.toasts.add(
                tone: .success,
                title: L10n.string(L10n.Properties.toastCreatedTitle),
                message: L10n.Properties.toastCreatedBody(label: created.label)
            )
            return .saved(WorkspaceLocation(
                section: .properties,
                subjectTypeKey: selectedTypeKey,
                propertyId: created.id,
                title: created.label
            ))
        } catch {
            createError = L10n.Errors.message(for: error)
            return .failed
        }
    }

    func toggleBinding(to type: CatalogSubjectType) async {
        guard let property = selectedProperty else { return }
        lockedCallout = nil
        if let existing = snapshot.binding(propertyID: property.id, typeID: type.id) {
            if existing.locked {
                lockedCallout = L10n.Properties.lockedBindingReason(typeLabel: type.label)
                return
            }
            do {
                let effects = try await session.saving {
                    try await store.removeSubjectTypeProperty(
                        projectDir: session.projectKey.projectDir,
                        userID: userID,
                        subjectTypeID: type.id,
                        propertyID: property.id
                    )
                }
                session.apply(effects)
            } catch is CatalogSavedWithoutRow {
            } catch {
                formError = L10n.Errors.message(for: error)
            }
            return
        }
        do {
            let effects = try await session.saving {
                try await store.assignSubjectTypeProperty(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    subjectTypeID: type.id,
                    propertyID: property.id
                )
            }
            session.apply(effects)
        } catch is CatalogSavedWithoutRow {
        } catch {
            formError = L10n.Errors.message(for: error)
        }
    }

    func toggleFocusedTypeBinding() async {
        guard let type = selectedType else { return }
        await toggleBinding(to: type)
    }

    func bindingLocked(propertyID: String, typeID: String) -> Bool {
        snapshot.binding(propertyID: propertyID, typeID: typeID)?.locked == true
    }

    func isBound(propertyID: String, typeID: String) -> Bool {
        snapshot.binding(propertyID: propertyID, typeID: typeID) != nil
    }
}

/// What the Properties table card's body shows.
enum PropertiesTablePresentation: Equatable {
    case rows([CatalogProperty])
    case noMatch(query: String, typeLabel: String?)
    case emptyType(label: String)
    case nothing
}
