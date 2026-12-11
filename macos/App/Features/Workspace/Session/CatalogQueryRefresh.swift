import Foundation

/// What a warmed key does when a write reports ids its `follows` slot names.
/// The session reads a descriptor's list in order.
struct CatalogQueryRefresh: Sendable {
    typealias Run = @MainActor @Sendable (WorkspaceSession, CatalogQueryKey, [String]) async -> Void

    /// The ids a key depends on, read from the key or its cached value; nil means any id.
    typealias DependsOn = @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) -> Set<String>?

    enum Action: Sendable {
        /// Re-applies the hidden policy to the key, synchronously and at most
        /// once per `apply`, when `concerns` holds for the write.
        case revalidate
        /// A partial reload merged into the cached value, run in a task with
        /// the ids `follows` names, when `concerns` holds for the write.
        case run(Run)
    }

    var follows: CatalogQueryFollows
    var action: Action
    /// The ids the key depends on; the one filter for every action. A nil field means any id.
    let dependsOn: DependsOn?
    /// For a `.run` only: the ids a hidden key still runs for. A hidden key a write reaches through
    /// other ids takes its hidden policy instead (`WorkspaceSession.apply`). Nil runs a hidden key
    /// for every id `concerns` accepts.
    let hiddenRunsFor: DependsOn?

    fileprivate init(
        follows: CatalogQueryFollows,
        action: Action,
        dependsOn: DependsOn? = nil,
        hiddenRunsFor: DependsOn? = nil
    ) {
        self.follows = follows
        self.action = action
        self.dependsOn = dependsOn
        self.hiddenRunsFor = hiddenRunsFor
    }

    /// A partial reload (`.run`). `merged`, `mergedRows` and `mergedPart` are the only ways to declare one.
    fileprivate init(
        follows: CatalogQueryFollows,
        dependsOn: DependsOn? = nil,
        hiddenRunsFor: DependsOn? = nil,
        run: @escaping Run
    ) {
        self.init(follows: follows, action: .run(run), dependsOn: dependsOn, hiddenRunsFor: hiddenRunsFor)
    }

    /// Whether a `.run` runs for a key that is not on screen: always without `hiddenRunsFor`, else
    /// when the reported ids meet the ids it names.
    @MainActor
    func runsWhenHidden(_ session: WorkspaceSession, _ key: CatalogQueryKey, reported: Set<String>) -> Bool {
        guard let hiddenRunsFor, let ids = hiddenRunsFor(session, key) else { return true }
        return !ids.isDisjoint(with: reported)
    }

    /// Whether a write that reported `reported` ids on `follows` concerns the key: false when it
    /// reported none, true when the refresh depends on any id (a nil field, or one that returns
    /// nil), else when the ids the key depends on meet them. The one filter `WorkspaceSession`
    /// applies to every refresh.
    @MainActor
    func concerns(_ session: WorkspaceSession, _ key: CatalogQueryKey, reported: Set<String>) -> Bool {
        if reported.isEmpty { return false }
        guard let dependsOn, let ids = dependsOn(session, key) else { return true }
        return !ids.isDisjoint(with: reported)
    }

    /// A partial reload of a warmed value: `read` fetches one id's part and
    /// `merge` folds it into the cached value (`WorkspaceSession.refreshCached`).
    /// The key's `isFetching` stays true while it runs; a failed read reloads
    /// the key through its hidden policy. `afterMerge`, when given, runs once
    /// the merge landed, with the parts read (by id) and the handle's revision
    /// from just before the merge, so a derived index can follow the merge
    /// instead of rebuilding.
    static func merged<Value: Sendable, Part: Sendable>(
        follows: CatalogQueryFollows,
        as _: Value.Type,
        read: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey, String) async throws -> Part,
        merge: @escaping @MainActor @Sendable (inout Value, String, Part) -> Void,
        afterMerge: (@MainActor @Sendable (
            WorkspaceSession, CatalogQueryKey, _ parts: [String: Part], _ previousRevision: Int
        ) -> Void)? = nil
    ) -> CatalogQueryRefresh {
        follows.requireRowIDs()
        return CatalogQueryRefresh(follows: follows, run: { session, key, ids in
            await session.refreshCached(
                key,
                as: Value.self,
                ids: ids,
                read: { ids in
                    var parts: [(String, Part)] = []
                    for id in ids {
                        parts.append((id, try await read(session, key, id)))
                    }
                    return parts
                },
                merge: { value, parts in
                    for (id, part) in parts {
                        merge(&value, id, part)
                    }
                },
                afterMerge: afterMerge.map { after in
                    { parts, previous in
                        after(session, key, Dictionary(parts, uniquingKeysWith: { _, last in last }), previous)
                    }
                }
            )
        })
    }

    /// A partial reload of one part of a warmed value that is not rows by id (the Evidence graph's
    /// memberships and Event titles): `read` runs once per key with no ids, whichever ids
    /// `follows` reported, and `merge` folds its part into the cached value in one
    /// `refreshCached` call. `dependsOn` is the refresh's key filter (`concerns`);
    /// `hiddenRunsFor`, when given, limits a hidden key to the ids it names.
    static func mergedPart<Value: Sendable, Part: Sendable>(
        follows: CatalogQueryFollows,
        as _: Value.Type,
        dependsOn: @escaping DependsOn,
        hiddenRunsFor: DependsOn? = nil,
        read: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) async throws -> Part,
        merge: @escaping @MainActor @Sendable (inout Value, Part) -> Void
    ) -> CatalogQueryRefresh {
        follows.requireRowIDs()
        return CatalogQueryRefresh(follows: follows, dependsOn: dependsOn, hiddenRunsFor: hiddenRunsFor, run: { session, key, ids in
            await session.refreshCached(
                key,
                as: Value.self,
                ids: ids,
                read: { _ in try await read(session, key) },
                merge: { value, part in merge(&value, part) }
            )
        })
    }

    /// A partial reload of a list that Go orders (S16-26): `read` fetches the rows of the named ids
    /// in one store call, and the rows are put where their `listKey` falls, the ids it returned
    /// no row for dropped (`CatalogListRows.merge`). The key's `isFetching` stays true while it runs;
    /// a failed read reloads the key through its hidden policy.
    static func mergedRows<Row: CatalogListRow>(
        _: Row.Type,
        follows: CatalogQueryFollows,
        read: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey, [String]) async throws -> [Row]
    ) -> CatalogQueryRefresh {
        follows.requireRowIDs()
        return CatalogQueryRefresh(follows: follows, run: { session, key, ids in
            await session.refreshCached(
                key,
                as: CatalogListRows<Row>.self,
                ids: ids,
                read: { try await read(session, key, $0) },
                merge: { rows, fresh in rows.merge(fresh, replacing: ids) }
            )
        })
    }

    /// A refresh that re-applies the hidden policy to a warmed key when the
    /// write names one of the `ids` the key depends on.
    static func applyHiddenPolicy(
        follows: CatalogQueryFollows,
        ids: @escaping @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) -> Set<String>
    ) -> CatalogQueryRefresh {
        follows.requireRowIDs()
        return CatalogQueryRefresh(follows: follows, action: .revalidate, dependsOn: { session, key in ids(session, key) })
    }

    /// `applyHiddenPolicy(follows:ids:)` for a key whose id is the one row it
    /// names: the entity id its descriptor declares (`CatalogQueryDescriptor.entityId`, `ownId`
    /// unless a two-id kind says which id is the entity's).
    static func applyHiddenPolicy(followsOwnId follows: CatalogQueryFollows) -> CatalogQueryRefresh {
        .applyHiddenPolicy(follows: follows) { _, key in key.kind.descriptor.entityId(key).map { [$0] } ?? [] }
    }

    /// A refresh whose ids come from the key's cached `Value`. Until the key
    /// holds a value its first load is in flight and its ids are unknown, so
    /// the refresh matches any id the slot names.
    static func applyHiddenPolicy<Value>(
        followsValue follows: CatalogQueryFollows,
        ids: @escaping @Sendable (Value) -> Set<String>
    ) -> CatalogQueryRefresh {
        follows.requireRowIDs()
        return CatalogQueryRefresh(follows: follows, action: .revalidate, dependsOn: { session, key in
            let value: Value? = session.queryHandle(key)?.value
            return value.map(ids)
        })
    }

    /// The refreshes of a key whose cached value reports its inputs: one per
    /// slot of `inputs` (handles on `.touchedHandles`, Evidence graphs on
    /// `.evidenceGraphs`, Sources on `.reads(.sourceRecords)`). Until the key
    /// holds a value its inputs are unknown, so each follows any id of its slot.
    static func followsInputs<Value: CatalogPageValue>(_ type: Value.Type) -> [CatalogQueryRefresh] {
        [
            followsInputHandles(type),
            .applyHiddenPolicy(followsValue: .evidenceGraphs) { (value: Value) in value.inputs.evidenceGraphs },
            .applyHiddenPolicy(followsValue: .reads(.sourceRecords)) { (value: Value) in value.inputs.sources },
        ]
    }

    /// The handles refresh of `followsInputs`.
    private static func followsInputHandles<Value: CatalogPageValue>(_: Value.Type) -> CatalogQueryRefresh {
        .applyHiddenPolicy(followsValue: .touchedHandles) { (value: Value) in value.inputs.handles }
    }

    /// A refresh that re-applies the hidden policy to a warmed key whenever the
    /// write reports the catalog-wide slot. It is the only constructor for a catalog-wide slot
    /// (`.list(_:)`, `.structure`). `matches` picks the keys of the kind the slot moves
    /// (default: all), so a list that moves one kind's key leaves the others settled.
    static func applyHiddenPolicyOnAny(
        follows: CatalogQueryFollows,
        where matches: @escaping @Sendable (CatalogQueryKey) -> Bool = { _ in true }
    ) -> CatalogQueryRefresh {
        precondition(follows.isCatalogWide, "a row slot names ids; use applyHiddenPolicy(follows:ids:)")
        return CatalogQueryRefresh(follows: follows, action: .revalidate, dependsOn: { _, key in matches(key) ? nil : [] })
    }

    /// A key whose rows carry a Property, term or Subject type label.
    static let followsPropertyLabels: CatalogQueryRefresh = .applyHiddenPolicyOnAny(follows: .list(.propertyVocabulary))
}
