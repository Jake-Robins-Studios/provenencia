import AppKit
import SwiftUI
import Testing
@testable import Provenencia

@MainActor
@Observable
private final class UnsavedPageShown {
    var first = true
    var second = true
    var secondGone = false
}

private struct UnsavedPages: View {
    let shown: UnsavedPageShown
    let work: PVUnsavedWork?

    var body: some View {
        VStack {
            if shown.first {
                Text(verbatim: "first").pvUnsavedWork(.asksItself(ask: { _ in false }))
            }
            if shown.second {
                Text(verbatim: "second")
                    .pvUnsavedWork(.asksItself(ask: { _ in true }))
                    .onDisappear { shown.secondGone = true }
            }
        }
        .environment(\.pvUnsavedWork, work)
    }
}

@MainActor
@Observable
private final class UnsavedListShown {
    var list = true
}

private struct UnsavedListPages: View {
    let shown: UnsavedListShown
    let work: PVUnsavedWork

    private func entry(_ label: String) -> PVUnsavedEntry.Kind {
        .asked(PVUnsavedAsked(state: { .dirty }, label: { label }, discard: {}, show: {}, saveFailed: { false }))
    }

    var body: some View {
        VStack {
            if shown.list {
                Text(verbatim: "list").pvUnsavedWork([entry("a"), entry("b"), entry("c")])
            }
            Text(verbatim: "other").pvUnsavedWork(entry("other"))
        }
        .environment(\.pvUnsavedWork, work)
    }
}

@Suite(.hostedWindows)
@MainActor
struct PVUnsavedWorkTests {
    private func asked() -> PVUnsavedEntry.Kind {
        .asked(PVUnsavedAsked(state: { .dirty }, label: { "x" }, discard: {}, show: {}, saveFailed: { false }))
    }

    /// T-2 (D-3).
    @Test func addAndRemoveKeepOrder() {
        let work = PVUnsavedWork()
        let a = work.add(asked())
        let b = work.add(asked())
        let c = work.add(asked())
        #expect(work.entries.map(\.id) == [a, b, c])

        work.remove(b)
        #expect(work.entries.map(\.id) == [a, c])

        work.remove(UUID())
        #expect(work.entries.map(\.id) == [a, c])
    }

    @Test func modifierAddsOnAppearAndRemovesItsOwn() async {
        let work = PVUnsavedWork()
        let shown = UnsavedPageShown()
        let (_, host) = hostInBorderlessWindow(
            UnsavedPages(shown: shown, work: work), windowSize: CGSize(width: 200, height: 100)
        )
        host.layoutSubtreeIfNeeded()
        #expect(work.entries.count == 2)

        shown.second = false
        _ = await waitUntil(timeout: .seconds(10)) {
            host.layoutSubtreeIfNeeded()
            return shown.secondGone && work.entries.count == 1
        }
        #expect(shown.secondGone)
        // The first page's entry stays: it is the one that does not hold.
        let reply = PVUnsavedReply(proceed: {}, keepEditing: {})
        guard case .asksItself(let ask, _, _)? = work.entries.first?.kind else {
            Issue.record("The first page's entry asks itself.")
            return
        }
        #expect(ask(reply) == false)
    }

    /// T-2 (D-10).
    @Test func listModifierAddsInOrderAndRemovesItsOwn() async {
        let work = PVUnsavedWork()
        let shown = UnsavedListShown()
        let (_, host) = hostInBorderlessWindow(
            UnsavedListPages(shown: shown, work: work), windowSize: CGSize(width: 200, height: 100)
        )
        host.layoutSubtreeIfNeeded()
        func labels() -> [String] {
            work.entries.compactMap { entry in
                if case .asked(let asked) = entry.kind { return asked.label() }
                return nil
            }
        }
        #expect(labels().filter { $0 != "other" } == ["a", "b", "c"])
        #expect(labels().count == 4)

        shown.list = false
        _ = await waitUntil(timeout: .seconds(10)) {
            host.layoutSubtreeIfNeeded()
            return work.entries.count == 1
        }
        #expect(labels() == ["other"])
    }

    /// With no list in the environment (a preview), a page that installs an entry still lays out.
    @Test func aPageWithNoListInTheEnvironmentStillLaysOut() {
        let shown = UnsavedPageShown()
        let (_, host) = hostInBorderlessWindow(
            UnsavedPages(shown: shown, work: nil), windowSize: CGSize(width: 200, height: 100)
        )
        host.layoutSubtreeIfNeeded()
        #expect(!shown.secondGone)
    }

    @Test func savingWinsOverDirty() {
        #expect(PVUnsavedState.of(saving: true, dirty: true) == .saving)
        #expect(PVUnsavedState.of(saving: true, dirty: false) == .saving)
        #expect(PVUnsavedState.of(saving: false, dirty: true) == .dirty)
        #expect(PVUnsavedState.of(saving: false, dirty: false) == nil)
    }
}
