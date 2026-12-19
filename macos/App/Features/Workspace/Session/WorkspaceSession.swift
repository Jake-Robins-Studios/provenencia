import Foundation
import Observation

/// One Evidence graph's view memory for the session: the canvas camera. The Citations control's
/// Artifact and selection live apart, observed (``WorkspaceSession/graphCitationMemory``): the
/// camera writes on every pan. The next thing a graph remembers that nothing observes is a field here.
struct EvidenceGraphViewMemory: Equatable {
    var camera: GraphCanvasCamera?
}

/// A graph location's ask that the graph select and centre a Subject: the Subject (nil clears it) and
/// a count that rises each time one is set, so asking for the same Subject again is a new request.
struct EvidenceGraphOpenRequest: Equatable {
    var subjectID: String?
    var request = 0
}

/// Project-scoped catalog query cache. Each kind's loader, policies, patches,
/// and refresh live on `CatalogQueryKey.Kind.descriptor`.
@MainActor
@Observable
final class WorkspaceSession {
    let projectKey: ProjectKey
    let store: any GenealogyStore
    let registry: CatalogQueryRegistry
    /// The window's toasts, newest first. Every toast the workspace raises outside a sheet joins
    /// this one list (`CatalogCounts` adds its recount failure here); `WorkspaceContent` draws it.
    /// A sheet draws its own (`PVSheetChrome`).
    let toasts: PVToastList
    /// Default name-format orders. Empty until the catalog read finishes,
    /// which keeps stored part order.
    var nameFormat = NameFormatOrders()

    private var handles: [CatalogQueryKey: any AnyQueryHandle] = [:]
    private var valueTypes: [CatalogQueryKey: ObjectIdentifier] = [:]
    private var generations: [CatalogQueryKey: Int] = [:]
    private var inFlight: [CatalogQueryKey: (generation: Int, task: Task<Void, Never>)] = [:]
    /// The card that names the shared lists that did not load, so a later failure refreshes it
    /// instead of stacking a second one.
    @ObservationIgnored
    private var sharedFailureToastID: PVToastEntry.ID?
    /// Keys of the place on screen, from the last `apply(location:)`.
    private(set) var visibleKeys: Set<CatalogQueryKey> = []
    /// The entities a shown page's keys are deleted with (`deletedWith`, read by `entityId`), least recently shown first.
    private var shownOrder: [String] = []
    /// Hidden entities whose per-entity keys stay cached.
    static let maxHiddenEntities = 50 // decided: user, 2026-11-08
    /// Recounts the sidebar after a write whose effects report the `counts` list (`WriteEffects.lists`). Set by `WorkspaceView`.
    @ObservationIgnored
    var onNavCountsMoved: (@MainActor () async -> Void)?
    /// What each Evidence graph remembers of its view, keyed by graph id: pan and zoom.
    /// Not catalog data; quit drops it, and so does a graph delete (`evictDeleted(by:)`).
    @ObservationIgnored
    private var graphViews: [String: EvidenceGraphViewMemory] = [:]
    /// The Artifact each Evidence graph shows and the Citation selected on each, keyed by graph id.
    /// The only copy: the Citations control reads and writes it here, and a composer location
    /// writes it through ``applyGraphLocation(_:kind:)``. Observed, apart from the camera, so a
    /// selection redraws the control and a pan redraws nothing. Not catalog data; quit drops it.
    private(set) var graphCitationMemory: [String: EvidenceGraphCitationMemory] = [:]
    /// The Subject each Evidence graph's latest location asked to open on, keyed by graph id: written
    /// by ``applyGraphLocation(_:kind:)`` on every commit but an in-place one, read by the graph's root.
    /// Observed, so a link to a Subject on a graph already open reaches it. Not catalog data; quit
    /// drops it, and so does a graph delete (`evictDeleted(by:)`).
    private(set) var graphOpenRequests: [String: EvidenceGraphOpenRequest] = [:]
    /// The one Source open in the Sources list, to show its Evidence graphs. Observed: the list draws
    /// from it. View state, not catalog data: never written to history, settings or the catalog; a new
    /// session (a relaunch, another project) starts with every Source closed.
    private(set) var openSourceID: String?
    /// Derived values, their build counts and, in debug builds, the keys each
    /// running build reads (`WorkspaceSession+Derived.swift`). Not observed:
    /// filling them while a view reads must not invalidate that view.
    @ObservationIgnored
    var derivedEntries: [DerivedValueID: DerivedEntry] = [:]
    @ObservationIgnored
    var derivedBuilds: [DerivedValueID: Int] = [:]
    @ObservationIgnored
    var derivedReads: [Set<CatalogQueryKey>] = []
    #if DEBUG
    /// The keys each id's last build read without naming them in its inputs,
    /// and whether such a read stops the build (a test turns that off to read
    /// the record).
    @ObservationIgnored
    var derivedUndeclaredReads: [DerivedValueID: Set<CatalogQueryKey>] = [:]
    @ObservationIgnored
    var derivedAssertsUndeclaredReads = true
    #endif

    init(
        projectKey: ProjectKey,
        store: any GenealogyStore,
        registry: CatalogQueryRegistry = .standard,
        toasts: PVToastList = PVToastList()
    ) {
        self.projectKey = projectKey
        self.store = store
        self.registry = registry
        self.toasts = toasts
    }

    /// Set by `close()`. Once true, the session starts no store call: loads, refreshes and recounts
    /// all stop at it.
    @ObservationIgnored
    private(set) var isClosed = false

    /// Ends the session: supersedes every load and refresh, waits for the ones already running to
    /// end (a call already in Go finishes; its result is dropped), then closes the engine's catalog
    /// session. A second call returns at once. Close Project and Sign out await this before they
    /// read the folder or reset, so what the next read opens stays open.
    func close() async {
        guard !isClosed else { return }
        isClosed = true
        var pending: [Task<Void, Never>] = []
        for key in Array(inFlight.keys) {
            if let task = cancelLoad(key) { pending.append(task) }
        }
        // Tracked tasks carry no generation to bump, so they are cancelled directly.
        for entry in trackedTasks.values {
            entry.task.cancel()
            pending.append(entry.task)
        }
        trackedTasks = [:]
        for task in pending {
            await task.value
        }
        do {
            try await store.closeCatalogSession(projectDir: projectKey.projectDir)
        } catch {
            #if DEBUG
            assertionFailure("closeCatalogSession failed: \(error)")
            #endif
        }
    }

    /// What the workspace reads when it opens: the shared lists (`WorkspaceSharedList`), started and
    /// not waited for, then the default name format and the sidebar recount (`onNavCountsMoved`) in
    /// one tracked task, so `close()` waits for it. A shared list that fails to load is toasted once,
    /// where its load ends (`ensureQuery`).
    func loadOpeningReads() async {
        if !isClosed {
            for list in WorkspaceSharedList.allCases {
                let key = list.key(project: projectKey)
                key.kind.descriptor.warm(self, key)
            }
        }
        let task = track {
            let orders: NameFormatOrders
            do {
                orders = try await self.store.nameFormat(projectDir: self.projectKey.projectDir)
            } catch {
                orders = NameFormatOrders()
            }
            guard !self.isClosed else { return }
            self.nameFormat = orders
            await self.onNavCountsMoved?()
        }
        await task?.value
    }

    func graphCamera(for graphID: String) -> GraphCanvasCamera? {
        graphViews[graphID]?.camera
    }

    func setGraphCamera(_ camera: GraphCanvasCamera, for graphID: String) {
        guard graphViews[graphID]?.camera != camera else { return }
        graphViews[graphID, default: EvidenceGraphViewMemory()].camera = camera
    }

    func graphCitations(for graphID: String) -> EvidenceGraphCitationMemory {
        graphCitationMemory[graphID] ?? EvidenceGraphCitationMemory()
    }

    func setGraphCitations(_ citations: EvidenceGraphCitationMemory, for graphID: String) {
        guard graphCitations(for: graphID) != citations else { return }
        graphCitationMemory[graphID] = citations
    }

    func graphOpenRequest(for graphID: String) -> EvidenceGraphOpenRequest {
        graphOpenRequests[graphID] ?? EvidenceGraphOpenRequest()
    }

    /// What a committed graph or composer location does to the graph it names. Called on every commit.
    ///
    /// A composer location names the Artifact and Citation the graph shows when the researcher
    /// returns to it: the location is the truth while the composer shows. With a Citation the graph
    /// selects it on that Artifact; with an Artifact alone it shows that Artifact and keeps every
    /// selection; a location naming neither changes nothing.
    ///
    /// A graph location asks the graph to open on its Subject (`subjectId`; none clears the ask),
    /// each commit a new request when it names one, unless it is an in-place rewrite of the entry
    /// shown (`WorkspaceArrivalKind.inPlace`), which changes the entry and not where the researcher is.
    /// A pushed graph location naming an Artifact shows it and keeps every selection; Back and Forward
    /// leave the Artifact the researcher last showed, as the session keeps it.
    func applyGraphLocation(_ location: WorkspaceLocation, kind: WorkspaceArrivalKind) {
        guard let graphID = location.graphId else { return }
        switch location.sourceSurface {
        case .citationComposer:
            // A cold mount on the composer page must not replay an old Subject request, so Return to graph keeps
            // the camera the graph was left on (AC-1.3): arriving here lets go of the ask.
            if kind != .inPlace, var open = graphOpenRequests[graphID], open.subjectID != nil {
                open.subjectID = nil
                graphOpenRequests[graphID] = open
            }
            guard let artifactID = location.artifactId else { return }
            let memory = graphCitations(for: graphID)
            if let citationID = location.citationId {
                setGraphCitations(memory.selecting(citationID: citationID, artifactID: artifactID), for: graphID)
            } else {
                setGraphCitations(memory.showing(artifactID: artifactID), for: graphID)
            }
        case .graph:
            guard kind != .inPlace else { return }
            if kind == .push, let artifactID = location.artifactId {
                setGraphCitations(graphCitations(for: graphID).showing(artifactID: artifactID), for: graphID)
            }
            var open = graphOpenRequest(for: graphID)
            open.subjectID = location.subjectId
            if location.subjectId != nil { open.request += 1 }
            guard open != graphOpenRequest(for: graphID) else { return }
            graphOpenRequests[graphID] = open
        case .page, .promote:
            return
        }
    }

    /// Opens this Source in the Sources list and closes the one open before it; nil closes the open one.
    func setOpenSource(_ id: String?) {
        guard id != openSourceID else { return }
        openSourceID = id
    }

    /// Back, Forward and a jump put the Sources list back as it was left: the entry's open Source
    /// (nil closes it). A push, and a history move to any other place, leave the session as it is.
    func applyHistoryState(_ location: WorkspaceLocation, kind: WorkspaceArrivalKind) {
        guard kind == .history, location.section == .sources, location.isListRoot else { return }
        setOpenSource(location.revisit.openSourceId)
    }

    /// Returns an existing handle without starting a load.
    func queryHandle<Value>(_ key: CatalogQueryKey) -> QueryHandle<Value>? {
        #if DEBUG
        if !derivedReads.isEmpty { derivedReads[derivedReads.count - 1].insert(key) }
        #endif
        return handles[key] as? QueryHandle<Value>
    }

    /// The key's handle revision, or -1 when it has no handle: what a derived
    /// value stamps for an input. Reads `handles`, so a view that reads a
    /// derived value observes its inputs.
    func inputRevision(_ key: CatalogQueryKey) -> Int {
        handles[key]?.revision ?? -1
    }

    /// Whether the key's handle holds a value or an error (see ``AnyQueryHandle/hasAnswered``).
    func hasAnswered(_ key: CatalogQueryKey) -> Bool {
        handles[key]?.hasAnswered == true
    }

    /// The lists of `lists` that have not loaded, in the order given: each one whose handle holds a
    /// failure and no value. Not stored, so a retry reads as loading and a value set by a patch
    /// clears it. Reads the handles, so a view that asks observes the lists.
    func unloadedSharedLists(among lists: [WorkspaceSharedList]) -> [WorkspaceSharedList] {
        lists.filter { handles[$0.key(project: projectKey)]?.isFailed == true }
    }

    /// Whether the shared list holds a value or has not loaded: false before its first answer and
    /// while a retry after a failure runs, which reads as loading.
    func hasAnswered(_ list: WorkspaceSharedList) -> Bool {
        handles[list.key(project: projectKey)].map { $0.hasValue || $0.isFailed } ?? false
    }

    /// True while the key's handle holds a value and is reloading it behind
    /// that value: "refreshing" for a section whose first load is its own spinner.
    func isRefreshing(_ key: CatalogQueryKey) -> Bool {
        handles[key].map { $0.hasValue && $0.isFetching } ?? false
    }

    /// Waits out an in-flight load and every partial re-read a write started
    /// for the key, then returns the cached value.
    /// Does not start a load. Nil when the key was never warmed, is stale, or the load failed.
    func readyValue<Value>(_ key: CatalogQueryKey) async -> Value? {
        while true {
            var pending: [Task<Void, Never>] = []
            if let task = inFlight[key]?.task { pending.append(task) }
            pending += trackedTasks.values.filter { $0.key == key }.map(\.task)
            if pending.isEmpty { break }
            for task in pending {
                await task.value
            }
        }
        if handles[key]?.isStale == true {
            return nil
        }
        return queryHandle(key)?.value
    }

    /// Registry-backed get-or-load.
    @discardableResult
    func query<Value>(_ key: CatalogQueryKey) -> QueryHandle<Value> {
        key.kind.descriptor.warm(self, key)
        guard let handle: QueryHandle<Value> = queryHandle(key) else {
            preconditionFailure("CatalogQueryKey \(key) warmed a different value type than \(Value.self)")
        }
        return handle
    }

    /// Invalidates the key, then queries it: the read-it-again path. Keeps any
    /// stale value on the handle while the new read runs.
    @discardableResult
    func reread<Value>(_ key: CatalogQueryKey) -> QueryHandle<Value> {
        invalidate(key)
        return query(key)
    }

    /// Synchronous cache write. Clears stale flag without calling the loader.
    /// If a load was in flight, the patch wins immediately and that load is
    /// restarted so a later refetch is not dropped.
    func setQueryValue<Value>(_ key: CatalogQueryKey, value: Value) {
        replaceValue(key, clearStale: true) { (handle: QueryHandle<Value>) in
            handle.applySuccess(value)
            return true
        }
    }

    /// The one patch primitive: replaces the cached value now. An in-flight
    /// load is cancelled and restarted, so an older response cannot overwrite
    /// the patch; a patch that changes nothing restarts it too, leaving the value
    /// as it was, so a read that began before the write cannot be dropped or land
    /// last. `clearStale` says whether a patch that changed something makes the key current.
    @discardableResult
    private func replaceValue<Value>(
        _ key: CatalogQueryKey,
        clearStale: Bool,
        install: (QueryHandle<Value>) -> Bool
    ) -> Bool {
        let handle = typedHandle(for: key, as: Value.self)
        let hadInFlight = inFlight[key] != nil
        let changed = install(handle)
        guard changed || hadInFlight else { return false }
        cancelLoad(key)
        if changed, clearStale {
            handle.clearStale()
        }
        if hadInFlight {
            handle.markStale()
            revalidate(key)
        }
        return changed
    }

    /// Edits the cached value in place. `change` returns whether it changed
    /// anything; nothing happens when it did not or the key has no value. The
    /// stale flag is left as it was: a partial patch does not make the key current.
    /// A key whose first load is in flight has no value to patch and that load
    /// may have read before the write: the result says so (`.needsReload`)
    /// and `apply` restarts or stales the key.
    @discardableResult
    func patchCached<Value>(
        _ key: CatalogQueryKey,
        as _: Value.Type,
        _ change: (inout Value) -> Bool
    ) -> CatalogPatchResult {
        if awaitsFirstValue(key) { return .needsReload }
        guard let existing: QueryHandle<Value> = queryHandle(key), existing.hasValue else { return .unchanged }
        let changed = replaceValue(key, clearStale: false) { (handle: QueryHandle<Value>) in
            handle.modifyValue(change)
        }
        return changed ? .applied : .unchanged
    }

    /// Re-reads part of a warmed value and merges it in: `read` runs once with every id, and its
    /// part is merged in one `patchCached`. A failed read falls back to the key's hidden policy (a
    /// reload) and merges nothing. Nothing happens for a key evicted before it starts. `apply`
    /// holds the handle's `isFetching` count for the whole run. After an applied merge,
    /// `afterMerge` gets the part and the handle revision from just before the patch.
    ///
    /// Called only by `CatalogQueryRefresh.merged`, `.mergedRows` and `.mergedPart`, inside `apply`'s gate and
    /// count; it is not a feature API.
    func refreshCached<Value, Part>(
        _ key: CatalogQueryKey,
        as _: Value.Type,
        ids: [String],
        read: @MainActor ([String]) async throws -> Part,
        merge: @MainActor (inout Value, Part) -> Void,
        afterMerge: (@MainActor (Part, _ previousRevision: Int) -> Void)? = nil
    ) async {
        guard !isClosed, let _: QueryHandle<Value> = queryHandle(key) else { return }
        let part: Part
        do {
            part = try await read(ids)
        } catch {
            if !isClosed { applyHiddenPolicy(to: key) }
            return
        }
        guard !isClosed else { return }
        let previousRevision = queryHandle(key).map { (handle: QueryHandle<Value>) in handle.revision }
        let result = patchCached(key, as: Value.self) { value in
            merge(&value, part)
            return true
        }
        // Any other result (needs a reload, unchanged) is `apply`'s to settle.
        if case .applied = result, let previousRevision, let afterMerge {
            afterMerge(part, previousRevision)
        }
    }

    /// What a key does when a write reaches it: a visible one revalidates, a
    /// hidden one follows its descriptor's `whenHidden`.
    private func effectivePolicy(for key: CatalogQueryKey) -> CatalogHiddenPolicy {
        visibleKeys.contains(key) ? .revalidate : registry.hiddenPolicy(key)
    }

    /// The key has no value yet and its first load is in flight; that load
    /// may have read before the write that is being applied.
    private func awaitsFirstValue(_ key: CatalogQueryKey) -> Bool {
        handles[key].map { !$0.hasValue } == true && inFlight[key] != nil
    }

    /// Resolves the place for `location` and starts loading its query keys (non-blocking).
    func apply(
        location: WorkspaceLocation,
        placeRegistry: PlaceRegistry = .standard
    ) {
        guard let place = placeRegistry.resolve(location, project: projectKey) else {
            visibleKeys = []
            return
        }
        visibleKeys = Set(place.queryKeys)
        #if DEBUG
        if ProcessInfo.processInfo.environment["PROVENENCIA_DEBUG_SESSION_APPLY"] == "1" {
            print("WorkspaceSession.apply location=\(location) place=\(place.presentation) keys=\(place.queryKeys)")
        }
        #endif
        for key in place.queryKeys {
            key.kind.descriptor.warm(self, key)
        }
        var onScreen = Set<String>()
        for key in place.queryKeys where key.kind.descriptor.countsTowardHiddenCap {
            guard let id = key.kind.descriptor.entityId(key) else { continue }
            onScreen.insert(id)
            shownOrder.removeAll { $0 == id }
            shownOrder.append(id)
        }
        trimHiddenEntities(keeping: onScreen)
    }

    /// Keeps at most `maxHiddenEntities` hidden entities' per-entity keys: past
    /// that, the least recently shown go, every key of an entity at once. An
    /// entity no place showed counts as least recently shown. The entities on
    /// screen are never hidden, whichever of their keys the place warms.
    private func trimHiddenEntities(keeping onScreen: Set<String>) {
        let hidden = Set(warmedEntityKeys().map(\.id).filter { !onScreen.contains($0) })
        guard hidden.count > Self.maxHiddenEntities else { return }
        let ordered = hidden.subtracting(shownOrder).sorted() + shownOrder.filter(hidden.contains)
        evictHiddenEntities(Set(ordered.prefix(hidden.count - Self.maxHiddenEntities)))
    }

    /// The one application of a write. First it evicts the hidden keys of the
    /// entities the effects deleted (`evictHiddenEntities(_:of:)`; a visible key is left to
    /// the pass below, which reloads it and reads gone). Then it patches in place, with no load:
    /// each warmed key runs its descriptor `patches` in order (last-updated
    /// cells from the effects, then an enriched Source row, the page shell and a
    /// Source page write's rows, `.sourcePageWrite()`).
    /// Then it revalidates, once per key through one dedupe set, the union of
    /// what the registry invalidates for the mutation (a type change's page, the
    /// metadata field list), the warmed keys whose descriptor
    /// `refreshes` follow what the effects reported (`revalidatedKeys`: ids, the
    /// catalog-wide lists, structure), the keys a patch
    /// found with their first load still in flight, and the keys a `.run`
    /// refresh cannot run for. Keys the registry marks stale when
    /// hidden are not loaded unless on screen. Last, it starts each warmed
    /// key's `.run` refreshes for the ids the effects reported (graph
    /// progress per graph, the graph list per Source, the Persons, Events and
    /// Places lists' touched rows, only the ids named), gated per key: one
    /// runs for a key that holds a value and is not stale, on screen or not,
    /// and holds a count on the handle's `isFetching` until it ends (a hidden
    /// key only for the ids its `hiddenRunsFor` names; reached through other
    /// ids it takes its hidden policy). Any other
    /// warmed key such an entry names joins the dedupe pass instead (reloaded
    /// when visible, marked stale when hidden), and a key in that pass starts
    /// no `.run`. It also runs `onNavCountsMoved`
    /// once when the effects report the `counts` list (it runs at open too, in `loadOpeningReads`). Features only
    /// call `apply`; they do not query afterward or tell sibling views to
    /// refresh.
    func apply(_ effects: CatalogWriteEffects = .empty, _ mutation: CatalogMutation? = nil) {
        guard !isClosed else { return }
        evictDeleted(by: effects)
        let needsReload = applyPatches(effects, mutation)
        let invalidated = mutation.map { cachedKeys(for: registry.invalidations(by: $0)) } ?? []
        let refreshed = revalidatedKeys(for: effects)
        var running: [(key: CatalogQueryKey, run: CatalogQueryRefresh.Run, ids: [String])] = []
        var fallbacks: [CatalogQueryKey] = []
        var reportedBySlot: [CatalogQueryFollows: ReportedIDs] = [:]
        for key in Array(handles.keys) where key.project == projectKey {
            guard let handle = handles[key] else { continue }
            for refresh in key.kind.descriptor.refreshes {
                guard case .run(let run) = refresh.action else { continue }
                let reported = reportedIDs(of: refresh.follows, in: effects, cache: &reportedBySlot)
                if !refresh.concerns(self, key, reported: reported.set) { continue }
                let runsNow = visibleKeys.contains(key) || refresh.runsWhenHidden(self, key, reported: reported.set)
                if !handle.isStale, handle.hasValue, runsNow {
                    running.append((key, run, reported.ordered))
                } else {
                    fallbacks.append(key)
                }
            }
        }
        var seen = Set<CatalogQueryKey>()
        for key in invalidated + refreshed + needsReload + fallbacks where seen.insert(key).inserted {
            applyHiddenPolicy(to: key)
        }
        for entry in running where !seen.contains(entry.key) {
            guard let handle = handles[entry.key] else { continue }
            handle.beginRefresh()
            track(for: entry.key) {
                await entry.run(self, entry.key, entry.ids)
                handle.endRefresh()
            }
        }
        recountIfMoved(by: effects)
    }

    /// Evicts the hidden keys of the entities `effects` deleted. The one evict step of a write.
    private func evictDeleted(by effects: CatalogWriteEffects) {
        for deleted in effects.deleted {
            evictHiddenEntities(Set(deleted.ids), of: deleted.entity)
            if deleted.entity == .evidenceGraph { dropGraphViewMemory(Set(deleted.ids)) }
        }
    }

    /// A deleted graph's pan and zoom and its Citations control's memory go with it, on screen or
    /// not. The cap does not drop them: an evicted graph keeps its view for the researcher's return.
    private func dropGraphViewMemory(_ ids: Set<String>) {
        for id in ids {
            graphViews[id] = nil
            graphCitationMemory[id] = nil
            graphOpenRequests[id] = nil
        }
    }

    /// Runs `onNavCountsMoved` once when `effects` report the `counts` list. The one recount step of a write.
    private func recountIfMoved(by effects: CatalogWriteEffects) {
        if effects.lists.contains(.counts), let recount = onNavCountsMoved {
            track { await recount() }
        }
    }

    /// A write that deleted the entity the page shows. Every key is hidden first so no page or list loads whole;
    /// each leaving key then follows `apply` (evicted when `effects.deleted` names its entity for
    /// its kind, else its hidden policy), then `leave` runs, which moves to the next place and
    /// loads its keys once. Nothing reads the deleted id whole in between; a hidden list may re-read it by id and drop its row.
    func apply(
        _ effects: CatalogWriteEffects,
        _ mutation: CatalogMutation? = nil,
        leavingPage leave: () -> Void
    ) {
        visibleKeys = []
        apply(effects, mutation)
        leave()
    }

    /// The ids one slot reported, in the write's order and as a set.
    private struct ReportedIDs {
        var ordered: [String]
        var set: Set<String>
    }

    /// The ids `slot` reported, read once per write through `cache`.
    private func reportedIDs(
        of slot: CatalogQueryFollows,
        in effects: CatalogWriteEffects,
        cache: inout [CatalogQueryFollows: ReportedIDs]
    ) -> ReportedIDs {
        if let known = cache[slot] { return known }
        let ordered = slot.ids(in: effects)
        let reported = ReportedIDs(ordered: ordered, set: Set(ordered))
        cache[slot] = reported
        return reported
    }

    /// The warmed keys of this project that a write revalidates through their
    /// descriptor `refreshes`: a `.revalidate` refresh names a key once when it
    /// `concerns` the key (the ids its `follows` slot reports meet the ids the key
    /// depends on, or, for a key that depends on any id, when the slot reports
    /// one). Each slot's reported ids are read once per write. Synchronous, so a
    /// key declared here is revalidated in the same pass as the registry's invalidations.
    func revalidatedKeys(for effects: CatalogWriteEffects) -> [CatalogQueryKey] {
        var named: [CatalogQueryKey] = []
        var seen = Set<CatalogQueryKey>()
        var reportedBySlot: [CatalogQueryFollows: ReportedIDs] = [:]
        for key in Array(handles.keys) where key.project == projectKey {
            for refresh in key.kind.descriptor.refreshes {
                guard case .revalidate = refresh.action else { continue }
                let reported = reportedIDs(of: refresh.follows, in: effects, cache: &reportedBySlot)
                if refresh.concerns(self, key, reported: reported.set), seen.insert(key).inserted {
                    named.append(key)
                }
            }
        }
        return named
    }

    /// Every task the session started and has not yet finished: write refreshes,
    /// recounts and the opening reads. Each removes itself when it ends, so the
    /// list does not grow. A refresh names its key so `readyValue` can wait for the rows it merges.
    private var trackedTasks: [UUID: (key: CatalogQueryKey?, task: Task<Void, Never>)] = [:]

    /// Starts `work` as a tracked task and returns it; nil, with nothing started, once closed.
    @discardableResult
    private func track(
        for key: CatalogQueryKey? = nil,
        _ work: @escaping @MainActor () async -> Void
    ) -> Task<Void, Never>? {
        guard !isClosed else { return nil }
        let id = UUID()
        let task = Task { @MainActor [weak self] in
            await work()
            self?.trackedTasks[id] = nil
        }
        trackedTasks[id] = (key, task)
        return task
    }

    /// Returns once every tracked task (refreshes, recounts, opening reads) and
    /// every query load in flight have finished, following any started while it waited.
    /// Tests await this instead of polling against a deadline, which a busy
    /// main actor can outlast. Each task is awaited once, so a load that
    /// finished under a superseded generation cannot keep it spinning.
    func settleWrites() async {
        var awaited = Set<Task<Void, Never>>()
        while true {
            let pending = trackedTasks.values.map(\.task) + inFlight.values.map(\.task)
            let next = pending.filter { !awaited.contains($0) }
            if next.isEmpty { return }
            for task in next {
                awaited.insert(task)
                await task.value
            }
            await Task.yield()
        }
    }

    /// A mutation with no reported effects.
    func apply(_ mutation: CatalogMutation) {
        apply(.empty, mutation)
    }

    /// The one door for a store call that writes. It returns the call's value, and rethrows any
    /// error unchanged, except a write that saved while its call failed (`.savedNotRead`): no
    /// mutation reached the session, so no patch covers the keys the write touched. It evicts what
    /// `effects.deleted` names and recounts the sidebar when the effects report `counts`, the
    /// steps of `apply` that need no mutation, then runs the hidden policy once over every
    /// warmed key of the project (a visible key reloads, a hidden one follows its `whenHidden`, so
    /// no key loads twice), adds one info toast, and throws `CatalogSavedWithoutRow`. A save point
    /// catches it, closes as saved, and uses no row.
    func saving<T>(_ write: () async throws -> T) async throws -> T {
        do {
            return try await write()
        } catch CoreInvokeError.savedNotRead(let effects) {
            if !isClosed {
                evictDeleted(by: effects)
                for key in Array(handles.keys) where key.project == projectKey {
                    applyHiddenPolicy(to: key)
                }
                recountIfMoved(by: effects)
                _ = toasts.add(
                    tone: .info,
                    title: L10n.string(L10n.Workspace.savedNotReadTitle),
                    message: L10n.string(L10n.Errors.writesSavedNotRead)
                )
            }
            throw CatalogSavedWithoutRow()
        }
    }

    /// Runs each warmed key's descriptor patches. A patch with `follows` gets
    /// the ids that slot names.
    /// A patch with no `follows` reads the mutation. Returns the keys a patch
    /// answered `.needsReload` for (first load in flight, or a write the
    /// mutation does not cover).
    private func applyPatches(_ effects: CatalogWriteEffects, _ mutation: CatalogMutation?) -> [CatalogQueryKey] {
        var needsReload: [CatalogQueryKey] = []
        var reportedBySlot: [CatalogQueryFollows: ReportedIDs] = [:]
        for key in Array(handles.keys) where key.project == projectKey {
            for patch in key.kind.descriptor.patches {
                let result: CatalogPatchResult
                if let follows = patch.follows {
                    let ids = reportedIDs(of: follows, in: effects, cache: &reportedBySlot).set
                    if ids.isEmpty { continue }
                    result = patch.apply(self, key, ids, effects.activity, mutation)
                } else {
                    result = patch.apply(self, key, [], effects.activity, mutation)
                }
                if result == .needsReload { needsReload.append(key) }
            }
        }
        return needsReload
    }

    /// What an invalidated key does: a visible one reloads, a hidden one
    /// follows its descriptor's `whenHidden` (mark stale, or reload).
    /// The one path for a registry invalidation and for a descriptor
    /// `refreshes` entry that revalidates a key rather than patching it.
    func applyHiddenPolicy(to key: CatalogQueryKey) {
        switch effectivePolicy(for: key) {
        case .markStale:
            // The old value stays; the next `query` reloads it.
            handles[key]?.markStale()
        case .revalidate:
            invalidate(key)
            revalidate(key)
        }
    }

    private func cachedKeys(for kinds: [CatalogQueryKey.Kind]) -> [CatalogQueryKey] {
        handles.keys.filter { key in key.project == projectKey && kinds.contains(key.kind) }
    }

    /// Get-or-load with in-flight dedupe. Reuses cached `.ready` data until invalidated.
    @discardableResult
    func ensureQuery<Value>(
        _ key: CatalogQueryKey,
        loader: @Sendable @escaping () async throws -> Value
    ) -> QueryHandle<Value> {
        let handle = typedHandle(for: key, as: Value.self)
        if isClosed { return handle }

        if handle.status == .ready, !handle.isStale, inFlight[key] == nil {
            return handle
        }
        if inFlight[key] != nil {
            if !handle.isStale { return handle }
            // A write marked the key while its load was in flight: that load
            // may have read before the write, so start over.
            cancelLoad(key)
        }

        let captured = bumpGeneration(key)
        let hadStaleValue = handle.value != nil
        let heldFailure = handle.error != nil && handle.value == nil
        handle.beginLoading(keepingValue: hadStaleValue)

        let task = Task { @MainActor in
            guard !self.isClosed else { return }
            let outcome: Result<Value, Error>
            do {
                outcome = .success(try await loader())
            } catch {
                outcome = .failure(error)
            }
            if self.generations[key] != captured {
                return
            }
            switch outcome {
            case .success(let result):
                handle.applySuccess(result)
            case .failure(let error):
                handle.applyFailure(error, clearValue: !hadStaleValue)
                // A shared list's first failure is the workspace's to report, once: a read that
                // fails again on a page, or behind a value, says nothing more.
                if !hadStaleValue, !heldFailure, WorkspaceSharedList(key) != nil {
                    self.reportUnloadedSharedLists()
                }
            }
            if self.inFlight[key]?.generation == captured {
                self.inFlight[key] = nil
            }
        }
        inFlight[key] = (captured, task)
        return handle
    }

    /// Raises the danger toast that names every shared list not loaded, in case order; it replaces
    /// the card it raised before while that card is listed.
    private func reportUnloadedSharedLists() {
        let lists = unloadedSharedLists(among: WorkspaceSharedList.allCases)
        guard !lists.isEmpty else { return }
        sharedFailureToastID = toasts.add(
            tone: .danger,
            title: L10n.string(L10n.Workspace.sharedListsFailedTitle),
            message: L10n.Workspace.sharedListsFailedMessage(WorkspaceSharedList.names(lists)),
            replacing: sharedFailureToastID
        )
    }

    func invalidate(_ key: CatalogQueryKey) {
        cancelLoad(key)
        handles[key]?.markStale()
    }

    /// This project's warmed keys that are deleted with an entity (`deletedWith`), each with that
    /// entity and the id `entityId` reads. One scan of the handles.
    private func warmedEntityKeys() -> [(key: CatalogQueryKey, entity: CatalogDeletedEntity, id: String)] {
        handles.keys.compactMap { key in
            let descriptor = key.kind.descriptor
            guard key.project == projectKey, let entity = descriptor.deletedWith, let id = descriptor.entityId(key) else { return nil }
            return (key, entity, id)
        }
    }

    /// Drops the hidden keys whose entity id is in `ids`, every key of an entity at once: those
    /// deleted with `entity` (the delete), or of every entity when `entity` is nil (the cap). A
    /// visible key stays: its page holds no handle across an eviction.
    private func evictHiddenEntities(_ ids: Set<String>, of entity: CatalogDeletedEntity? = nil) {
        for (key, keyEntity, id) in warmedEntityKeys() where (entity == nil || keyEntity == entity) && ids.contains(id) && !visibleKeys.contains(key) {
            evict(key)
        }
        shownOrder.removeAll { ids.contains($0) }
    }

    /// Drops a key the view that queried it no longer shows. A released kind has
    /// exactly one holder, that view (the provenance sheet). A key a place shows
    /// stays, as in `evictHiddenEntities(_:of:)`, so a release never pulls a page's live handle.
    func release(_ key: CatalogQueryKey) {
        guard !visibleKeys.contains(key) else { return }
        evict(key)
    }

    /// Drops a key: its in-flight load is cancelled and its handle forgotten,
    /// so the next `query` starts fresh.
    private func evict(_ key: CatalogQueryKey) {
        cancelLoad(key)
        handles[key] = nil
        valueTypes[key] = nil
        dropDerived(reading: key)
    }

    /// Supersedes the key's load: bumps its generation, cancels the load in flight and forgets it.
    /// Returns that task, so `close()` can wait for it.
    @discardableResult
    private func cancelLoad(_ key: CatalogQueryKey) -> Task<Void, Never>? {
        bumpGeneration(key)
        let task = inFlight[key]?.task
        task?.cancel()
        inFlight[key] = nil
        return task
    }

    @discardableResult
    private func bumpGeneration(_ key: CatalogQueryKey) -> Int {
        let next = (generations[key] ?? 0) + 1
        generations[key] = next
        return next
    }

    /// Starts the registry loader when this key is already cached.
    /// Unwarmed keys load on the next `apply(location:)` / `query`.
    private func revalidate(_ key: CatalogQueryKey) {
        guard handles[key] != nil else { return }
        key.kind.descriptor.warm(self, key)
    }

    private func typedHandle<Value>(for key: CatalogQueryKey, as type: Value.Type) -> QueryHandle<Value> {
        let typeID = ObjectIdentifier(type)
        if let existing = valueTypes[key], existing != typeID {
            #if DEBUG
            assertionFailure("CatalogQueryKey \(key) already bound to a different Value type")
            #endif
        }
        valueTypes[key] = typeID

        if let existing = handles[key] as? QueryHandle<Value> {
            return existing
        }
        let handle = QueryHandle<Value>()
        handles[key] = handle
        return handle
    }
}

/// What `WorkspaceSession.patchCached` did.
enum CatalogPatchResult: Sendable, Equatable {
    /// The cached value changed.
    case applied
    /// Nothing to change: no handle, no value, or the patch changed nothing.
    case unchanged
    /// The key needs a reload: its first load is in flight and may have read before the write, or
    /// the write changed the key in a way its mutation does not cover (`ownKey(_:as:coveredBy:_:)`).
    case needsReload
}
