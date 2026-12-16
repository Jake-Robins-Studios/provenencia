import Foundation
import Observation
import SwiftUI

enum PendingNavigation: Equatable, Sendable {
    case location(WorkspaceLocation)
    case back
    case forward
    case index(Int)
    /// Quit, the window's close, Sign out and Close project: the workspace is left, not moved within.
    case leaveWorkspace
    /// A move that rewrites the current entry in place (the composer switching Citation or
    /// Artifact): asked like a move, then its step writes the entry.
    case inPlace
}

/// How a commit came.
enum WorkspaceArrivalKind: Equatable, Sendable {
    /// `go(to:)`, the project attaching, a place replaced.
    case push
    /// Back, Forward or a jump in the history menu.
    case history
}

/// A page that asks its own question when a move away is held (today only the Citation composer).
/// `workspaceLeaveGuard(_:)` bridges it onto the window's list of unsaved work as an entry that
/// asks itself. A page whose question is the shared "Discard changes?" adds an asked entry through
/// `pvUnsavedWork(_:)` instead.
@MainActor
protocol WorkspaceLeaveGuard: AnyObject {
    /// The navigation the guard resumes or cancels; `workspaceLeaveGuard(_:)` sets it while the
    /// guard's page is on screen.
    var navigation: WorkspaceNavigation? { get set }

    /// Return true to hold this navigation. The guard must later call
    /// `resumeHeldNavigation()` or `cancelHeldNavigation()`.
    func shouldHoldNavigation(_ pending: PendingNavigation) -> Bool
}

/// First-class workspace navigation history (`go(to:)` / Back / Forward).
/// Owned by `WorkspaceView` and injected via `.environment` so any destination
/// can commit or apply places without talking to sidebar chrome.
/// See `docs/deployment-plan/archive/spike-3/navigation-history.md`.
@MainActor
@Observable
final class WorkspaceNavigation {
    /// Derived from history; updated by `go` / Back / Forward / apply.
    private(set) var selectedSection: WorkspaceSection
    /// Current history leaf (section + deep ids). Views apply deep state from this.
    private(set) var currentLocation: WorkspaceLocation
    /// Stored (not computed) so `@Observable` publishes when the stack index moves.
    private(set) var canGoBack = false
    private(set) var canGoForward = false
    /// Latest load/persist failure for chrome toast; cleared via `acknowledgeHistoryIssue()`.
    private(set) var lastHistoryIssue: NavigationHistoryIssue?
    /// Fired synchronously whenever a location is committed (including history restore), with how it came.
    var onLocationCommit: ((WorkspaceLocation, WorkspaceArrivalKind) -> Void)?
    /// The window's leave check. Every move that leaves the place asks it first; it holds the one
    /// held leave. `WindowCoordinators` owns it and the workspace is handed it.
    let leaveCheck: WorkspaceLeaveCheck

    private var history: NavigationHistoryStore?
    private(set) var projectUuid: String = ""
    /// The visit being shown. Changes when a visit to a page begins: another page, or any history move;
    /// a coalesced `go(to:)` and another row selected on the page (`WorkspaceLocation.isSamePage(as:)`)
    /// keep it. Observed: the page's scroll view restores once per arrival, and a note of another is stale.
    private(set) var arrival = 0
    /// What the visit has noted so far: the list's selection, the scroll view's y, the section
    /// anchor; the open Source is read as it is stamped. Stamped onto the entry on the next Back, Forward, jump or `go(to:)`, and by `flush()`;
    /// on a new arrival it starts as the entry's own. Scrolling does not write the history file or
    /// notify observers; only `listSelection` does.
    @ObservationIgnored private var revisit = WorkspaceRevisit()
    /// Whether a y was noted in this visit: the restore is over.
    @ObservationIgnored private var scrollIsNoted = false
    /// The Source open in the Sources list, read when the Sources list root is left. `WorkspaceView` sets it.
    @ObservationIgnored var openSourceProvider: (() -> String?)?
    /// The visible list's selected row (the list draws it selected). Its view readers are the lists
    /// and `ListSelectionModifier`.
    private(set) var listSelection: String? {
        get {
            _$observationRegistrar.access(self, keyPath: \.listSelection)
            return revisit.listSelection
        }
        set {
            _$observationRegistrar.withMutation(of: self, keyPath: \.listSelection) {
                revisit.listSelection = newValue
            }
        }
    }

    init(selectedSection: WorkspaceSection = .sources, leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck()) {
        self.leaveCheck = leaveCheck
        self.selectedSection = selectedSection
        self.currentLocation = .sectionRoot(selectedSection)
    }

    /// Load or create persisted history for this catalog project UUID.
    func attachProject(
        uuid: String,
        fileURL: URL? = nil,
        fileManager: FileManager = .default
    ) {
        let trimmed = uuid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if trimmed == projectUuid, history != nil { return }
        projectUuid = trimmed
        let url: URL
        if let fileURL {
            url = fileURL
        } else {
            do {
                url = try InstallPaths.navigationFile(projectUuid: trimmed, fileManager: fileManager)
            } catch {
                lastHistoryIssue = .persistFailed
                return
            }
        }
        let store = NavigationHistoryStore(
            projectUuid: trimmed,
            fileURL: url,
            fileManager: fileManager,
            seed: .sectionRoot(.sources)
        )
        history = store
        apply(store.current, kind: .push, beginsVisit: true)
        refreshHistoryIssue()
    }

    /// Wires the session to the navigation: a commit applies the location to the session, and a history
    /// move also puts the Sources list's open Source back as it was left. The
    /// open Source is read from the session when the Sources list root is left. A composer location
    /// also puts its Artifact and Citation on the graph (``WorkspaceSession/selectFromComposer(_:)``).
    func connect(to session: WorkspaceSession) {
        openSourceProvider = { [weak session] in session?.openSourceID }
        onLocationCommit = { location, kind in
            session.apply(location: location)
            session.applyHistoryState(location, kind: kind)
            session.selectFromComposer(location)
        }
    }

    /// Clears a surfaced history issue so it is not shown again until a new failure.
    func acknowledgeHistoryIssue() {
        history?.clearLastIssue()
        lastHistoryIssue = nil
    }

    /// The visible list reports its selected row (Persons, Events, Places, Sources).
    /// This does not push a history entry and does not write the history file.
    func noteListSelection(_ selection: String?) {
        guard currentLocation.isListRoot else { return }
        listSelection = Self.normalizedSelection(selection)
    }

    /// A scroll view reports its y. A note of another visit (a closing page's last scroll) is dropped.
    /// This does not push a history entry and does not write the history file.
    func noteScrollOffset(_ y: Double, arrival: Int) {
        guard arrival == self.arrival, revisit.note(y) else { return }
        scrollIsNoted = true
    }

    /// What the page's scroll view is asked to remember: this visit's id, the y it was left
    /// at (until a y is noted in this visit), and where to report a new one.
    var scrollMemory: PVScrollMemory {
        let arrival = arrival
        return PVScrollMemory(arrival: arrival) { [weak self] in
            guard let self, arrival == self.arrival, !scrollIsNoted else { return nil }
            return revisit.scrollOffset
        } note: { [weak self] y in
            self?.noteScrollOffset(y, arrival: arrival)
        }
    }

    /// Writes the visit's y onto the current entry and the file, so a quit keeps where the
    /// researcher was.
    func flush() {
        stampLeaving()
        history?.persist()
    }

    /// Committed navigation. Coalesces identical locations; truncates forward. When the leave is
    /// held and the answer is Keep editing, `onKeepEditing` runs (the Source type page's toast that
    /// the copy was made); a Discard or a move nothing holds never runs it. Returns true when it
    /// went now (or coalesced) and false when a question holds the move or the move waits on a running save.
    @discardableResult
    func go(to location: WorkspaceLocation, onKeepEditing: (@MainActor () -> Void)? = nil) -> Bool {
        if location == currentLocation {
            performGo(to: location)
            return true
        }
        if leaveCheck.hold(
            .location(location),
            step: { [weak self] in self?.performGo(to: location) },
            onKeepEditing: onKeepEditing
        ) { return false }
        performGo(to: location)
        return true
    }

    /// A save's own navigation (Promote's Done going to the graph): it goes only while the
    /// researcher is still on the page the save was made from and no leave is held. A leave that
    /// was asked during the save, or a move elsewhere, decides where the app goes instead.
    func goAfterSave(
        from page: WorkspaceLocation,
        to location: WorkspaceLocation,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) {
        guard !leaveCheck.isHolding, currentLocation == page else { return }
        go(to: location, onKeepEditing: onKeepEditing)
    }

    /// For a form dialog's save: reads where the researcher is now (when Save is pressed) and
    /// returns the go-after-save to that page, so the dialog's step reads
    /// `goAfter(location)` once the sheet has gone.
    func goAfterSaveFromHere() -> @MainActor (WorkspaceLocation) -> Void {
        let page = currentLocation
        return { [weak self] location in self?.goAfterSave(from: page, to: location) }
    }

    /// Committed navigation from a row of a record page's section. Writes the row onto the
    /// entry being left so Back can return to it; a visit to the place already open writes
    /// nothing, and a nil anchor (a row id that cannot be kept) navigates all the same.
    func go(to location: WorkspaceLocation, from anchor: ConclusionSectionAnchor?) {
        if let anchor, location != currentLocation {
            revisit.sectionAnchor = anchor
        }
        go(to: location)
    }

    func goBack() {
        guard history != nil, canGoBack else { return }
        if leaveCheck.hold(.back, step: { [weak self] in self?.performBack() }) { return }
        performBack()
    }

    func goForward() {
        guard history != nil, canGoForward else { return }
        if leaveCheck.hold(.forward, step: { [weak self] in self?.performForward() }) { return }
        performForward()
    }

    func go(toIndex index: Int) {
        guard history != nil else { return }
        if leaveCheck.hold(.index(index), step: { [weak self] in self?.performIndex(index) }) { return }
        performIndex(index)
    }

    /// The reply the composer's bridge was handed for the leave it holds, answered once by
    /// `resumeHeldNavigation()` or `cancelHeldNavigation()` and then cleared; a late answer from
    /// an earlier question finds a newer reply or none, and answers nothing.
    @ObservationIgnored fileprivate(set) var heldGuardReply: PVUnsavedReply?

    /// A page that asked its own question lets the held leave go on.
    func resumeHeldNavigation() {
        let reply = heldGuardReply
        heldGuardReply = nil
        reply?.proceed()
    }

    /// A page that asked its own question keeps the place.
    func cancelHeldNavigation() {
        let reply = heldGuardReply
        heldGuardReply = nil
        reply?.keepEditing()
    }

    /// A move that rewrites the current entry in place (the composer switching Citation or
    /// Artifact): asked like a move, and `step` does the writes. True when it ran now; false when a
    /// question or a running save holds it (`step` then runs on Discard, or once the save ends).
    @discardableResult
    func moveInPlace(_ step: @escaping @MainActor () -> Void) -> Bool {
        if leaveCheck.hold(.inPlace, step: step) { return false }
        step()
        return true
    }

    /// Nearest history entries before current (nearest first) for the Back jump menu.
    func backJumpItems(limit: Int = 15) -> [(index: Int, location: WorkspaceLocation)] {
        history?.backJumpItems(limit: limit) ?? []
    }

    /// History entries after current (stack order) for the Forward jump menu.
    func forwardJumpItems(limit: Int = 15) -> [(index: Int, location: WorkspaceLocation)] {
        history?.forwardJumpItems(limit: limit) ?? []
    }

    /// When a deep id is missing after catalog load, land on the section list
    /// and rewrite the current stack entry so persistence stays honest.
    func fallbackToSectionRoot() {
        replaceCurrent(with: .sectionRoot(currentLocation.section))
    }

    /// Updates the current entry in place, without a push. A place whose
    /// visible keys change within one mount (the composer's Artifact) uses it
    /// so the session and the persisted entry follow.
    func replaceCurrent(with location: WorkspaceLocation) {
        guard let history else {
            apply(location, kind: .push)
            return
        }
        apply(history.replaceCurrent(with: location), kind: .push)
        refreshHistoryIssue()
    }

    /// The current location when it is this `surface` on this graph; nil once the place has moved on.
    private func locationIfOn(_ surface: SourceSurface, graphID: String) -> WorkspaceLocation? {
        let location = currentLocation
        return location.sourceSurface == surface && location.graphId == graphID ? location : nil
    }

    /// Writes the Artifact a place shows into the current entry, in place, so `PlaceRegistry`
    /// names that Artifact's Citation list as a visible key (``CatalogQueryKey/shownArtifactCitationKeys(project:location:)``).
    /// Only when the current entry is this `surface` on this graph: a place that has since
    /// moved on is left alone. "" or nil writes nil; an equal Artifact does nothing. `adjust`
    /// edits the location after the Artifact is set, and runs only when a write happens.
    func followArtifact(
        _ id: String?,
        surface: SourceSurface,
        graphID: String,
        adjust: (inout WorkspaceLocation) -> Void = { _ in }
    ) {
        guard var location = locationIfOn(surface, graphID: graphID) else { return }
        let value = (id?.isEmpty ?? true) ? nil : id
        guard location.artifactId != value else { return }
        location.artifactId = value
        adjust(&location)
        replaceCurrent(with: location)
    }

    /// Writes the Citation the composer has open into the current entry, in place, so the entry
    /// names it: Back, a Save that returns to the graph and the commit hook
    /// (``WorkspaceSession/selectFromComposer(_:)``) all read it from there. Same guard as
    /// ``followArtifact(_:surface:graphID:adjust:)``. "" or nil writes nil; an equal Citation does
    /// nothing; a changed one clears the Observation the entry focused.
    func followCitation(_ id: String?, surface: SourceSurface, graphID: String) {
        guard let location = locationIfOn(surface, graphID: graphID) else { return }
        let followed = location.followingCitation(id)
        guard followed != location else { return }
        replaceCurrent(with: followed)
    }

    private func performGo(to location: WorkspaceLocation) {
        guard let history else {
            apply(location, kind: .push)
            return
        }
        // Leaving a place stamps how it was left. Staying on it (a coalesced visit)
        // lets the incoming selection replace the held one, including nil.
        if location != currentLocation {
            stampLeaving()
        }
        apply(history.go(to: location), kind: .push)
        refreshHistoryIssue()
    }

    private func performBack() {
        guard let history, history.canGoBack else { return }
        stampLeaving()
        guard let location = history.goBack() else { return }
        apply(location, kind: .history)
        refreshHistoryIssue()
    }

    private func performForward() {
        guard let history, history.canGoForward else { return }
        stampLeaving()
        guard let location = history.goForward() else { return }
        apply(location, kind: .history)
        refreshHistoryIssue()
    }

    private func performIndex(_ index: Int) {
        guard let history, history.contains(index: index) else { return }
        stampLeaving()
        guard let location = history.go(toIndex: index) else { return }
        apply(location, kind: .history)
        refreshHistoryIssue()
    }

    private func stampLeaving() {
        revisit.openSourceId = openSourceProvider?()
        history?.stampLeaving(revisit)
    }

    /// The one commit. A visit begins on any history move, on another page, or when asked; then the held
    /// revisit becomes the entry's. Otherwise (a coalesced `go(to:)`, another row selected on the page)
    /// only the selection is taken from the committed entry: the live y and section anchor stay,
    /// and the entry takes them when it is left.
    private func apply(_ location: WorkspaceLocation, kind: WorkspaceArrivalKind, beginsVisit: Bool = false) {
        #if DEBUG
        if ProcessInfo.processInfo.environment["PROVENENCIA_DEBUG_NAV_TIMING"] == "1" {
            print(
                "WorkspaceNavigation.apply section=\(location.section.rawValue) " +
                    "sourceId=\(location.sourceId ?? "nil") fieldId=\(location.fieldId ?? "nil") " +
                    "typeId=\(location.typeId ?? "nil") t=\(CFAbsoluteTimeGetCurrent())"
            )
        }
        #endif
        let begins = beginsVisit || kind == .history || !location.isSamePage(as: currentLocation)
        currentLocation = location
        selectedSection = location.section
        canGoBack = history?.canGoBack ?? false
        canGoForward = history?.canGoForward ?? false
        if begins {
            arrival += 1
            scrollIsNoted = false
            revisit = location.revisit
            if !location.isListRoot { revisit.listSelection = nil }
            // Observers of the selection hear it change.
            listSelection = revisit.listSelection
        } else {
            listSelection = location.isListRoot ? location.revisit.listSelection : nil
        }
        onLocationCommit?(location, kind)
    }

    private func refreshHistoryIssue() {
        if let issue = history?.lastIssue {
            lastHistoryIssue = issue
        }
    }

    private static func normalizedSelection(_ selection: String?) -> String? {
        guard let selection, !selection.isEmpty else { return nil }
        return selection
    }
}

/// Clears a selected row that a list no longer shows. Once the list's read settles, a
/// `navigation.listSelection` with no row of that id (a record deleted since, a reload that
/// removed it) becomes nil; a listed one stays. The list itself binds `listSelection` as its selection.
struct ListSelectionModifier: ViewModifier {
    var rowIDs: [String]
    var isSettled: Bool

    @Environment(WorkspaceNavigation.self) private var navigation

    func body(content: Content) -> some View {
        content
            .onChange(of: isSettled, initial: true) { _, _ in clearIfGone() }
            .onChange(of: rowIDs) { _, _ in clearIfGone() }
            .onChange(of: navigation.listSelection) { _, _ in clearIfGone() }
    }

    private func clearIfGone() {
        guard isSettled, let selection = navigation.listSelection, !rowIDs.contains(selection) else { return }
        navigation.noteListSelection(nil)
    }
}

/// Leaves the page for its section's list once its entity is gone: it replaces the current
/// entry (`fallbackToSectionRoot`). Also fires on mount, so a page opened on a gone entity leaves.
/// A non-nil `notice` is added to the window's toasts first, so the list says why.
struct LeavesForSectionRoot: ViewModifier {
    let gone: Bool
    let notice: String?
    @Environment(WorkspaceNavigation.self) private var navigation
    @Environment(WorkspaceSession.self) private var session

    func body(content: Content) -> some View {
        content.onChange(of: gone, initial: true) { _, gone in
            guard gone else { return }
            Self.leave(notice: notice, navigation: navigation, session: session)
        }
    }

    /// Adds `notice` to the window's toasts when it is non-nil, then replaces the
    /// current entry with its section's list.
    static func leave(notice: String?, navigation: WorkspaceNavigation, session: WorkspaceSession) {
        if let notice {
            session.toasts.add(tone: .info, title: notice, message: nil)
        }
        navigation.fallbackToSectionRoot()
    }
}

/// The binding under a discard confirm that reads the question its owner holds, and clearing it
/// (Cancel, Escape, a click outside) is the owner's keep-editing answer. Its callers are the
/// window's confirm in `WorkspaceView` and the Citation composer's.
enum WorkspaceLeaveConfirm {
    /// `isDiscarding` is true from Discard being pressed until its step has run: the question reads
    /// as closed and its closing is not Keep editing.
    static func binding<Item: Sendable>(
        pending: @escaping @MainActor @Sendable () -> Item?,
        isDiscarding: @escaping @MainActor @Sendable () -> Bool = { false },
        keepEditing: @escaping @MainActor @Sendable () -> Void
    ) -> Binding<Item?> {
        Binding(
            get: { MainActor.assumeIsolated { isDiscarding() ? nil : pending() } },
            set: { newValue in
                let closed = newValue == nil
                MainActor.assumeIsolated {
                    if closed, !isDiscarding() { keepEditing() }
                }
            }
        )
    }
}

/// The discard confirm of `workspaceLeaveConfirm`. Discard goes through the sheet's close state
/// (`PVSheetCloseState`): the question closes, then `onDiscard` runs from the sheet's
/// `onDisappear`, so a step that asks something next starts once the question has gone.
private struct WorkspaceLeaveConfirmModifier<Item: Identifiable & Sendable>: ViewModifier {
    let pending: @MainActor @Sendable () -> Item?
    let copy: (Item) -> PVConfirmCopy
    let accessibilityIdentifierPrefix: String
    let onDiscard: () -> Void
    let onKeepEditing: @MainActor @Sendable () -> Void

    @State private var discarding = false

    func body(content: Content) -> some View {
        content.pvConfirm(
            item: WorkspaceLeaveConfirm.binding(
                pending: pending, isDiscarding: { discarding }, keepEditing: onKeepEditing
            ),
            copy: copy,
            tone: .danger,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            // Pressed: the question reads as closed. The step runs once its sheet has gone.
            onConfirmPressed: { discarding = true },
            onConfirm: {
                onDiscard()
                discarding = false
            },
            detail: { _ in EmptyView() }
        )
    }
}

/// Bridges a page's own leave question onto the window's list of unsaved work while the page is on
/// screen: sets the guard's `navigation` and adds an entry that asks itself, which asks the guard
/// about the leave the check holds and keeps the reply it was handed while the guard holds. The
/// page answers through `resumeHeldNavigation()` or `cancelHeldNavigation()`, which answer through
/// that reply, so an answer from an earlier question answers nothing.
struct WorkspaceLeaveGuardInstall<Guard: WorkspaceLeaveGuard>: ViewModifier {
    let leaveGuard: Guard
    @Environment(WorkspaceNavigation.self) private var navigation

    func body(content: Content) -> some View {
        content
            .onAppear { leaveGuard.navigation = navigation }
            .pvUnsavedWork(.asksItself(ask: { [weak nav = navigation, weak leaveGuard] reply in
                guard let nav, let leaveGuard, let pending = nav.leaveCheck.held else { return false }
                nav.heldGuardReply = reply
                if leaveGuard.shouldHoldNavigation(pending) { return true }
                nav.heldGuardReply = nil
                return false
            }))
    }
}

extension View {
    /// Puts `leaveGuard` on the window's list of unsaved work while this page is on screen, as an
    /// entry that asks itself, so a move away asks it (`go(to:)`, Back, Forward and the history
    /// menu; `fallbackToSectionRoot` does not ask). The Citation composer's bridge: a page whose
    /// question is the shared "Discard changes?" adds an asked entry with `pvUnsavedWork(_:)`.
    func workspaceLeaveGuard(_ leaveGuard: some WorkspaceLeaveGuard) -> some View {
        modifier(WorkspaceLeaveGuardInstall(leaveGuard: leaveGuard))
    }

    /// A discard confirm for a leave: shown while `pending` is non-nil, Discard runs `onDiscard`,
    /// and every other way out of it runs `onKeepEditing`. The window's (`OnboardingView`, over the
    /// leave check) and the composer's own.
    func workspaceLeaveConfirm<Item: Identifiable & Sendable>(
        pending: @escaping @MainActor @Sendable () -> Item?,
        copy: @escaping (Item) -> PVConfirmCopy,
        accessibilityIdentifierPrefix: String,
        onDiscard: @escaping () -> Void,
        onKeepEditing: @escaping @MainActor @Sendable () -> Void
    ) -> some View {
        modifier(WorkspaceLeaveConfirmModifier(
            pending: pending, copy: copy, accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            onDiscard: onDiscard, onKeepEditing: onKeepEditing
        ))
    }

    /// Leaves for the section's list when `gone` is true (the entity the page shows no longer exists),
    /// first adding `notice` to the window's toasts when it is non-nil.
    func leavesForSectionRoot(when gone: Bool, notice: String? = nil) -> some View {
        modifier(LeavesForSectionRoot(gone: gone, notice: notice))
    }
}
