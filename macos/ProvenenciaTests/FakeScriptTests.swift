import Foundation
import Testing
@testable import Provenencia

private enum ScriptBoom: Error { case boom }

@Suite
struct FakeScriptTests {
    private func seededInfo() -> ProjectInfo {
        ProjectInfo(
            label: "P", folderName: "p", createdAt: "", updatedAt: "",
            updatedByUserID: "", updatedByDisplayName: "", updatedByRef: ""
        )
    }

    @Test func scriptedErrorThrowsUntilCleared() async throws {
        let store = FakeStore()
        let info = seededInfo()
        store.projectInfos["/p"] = info
        store.script.fail(CoreMethod.getProjectInfo, with: ScriptBoom.boom)
        await #expect(throws: ScriptBoom.self) {
            _ = try await store.projectInfo(projectDir: "/p")
        }
        store.script.fail(CoreMethod.getProjectInfo, with: nil)
        let answered = try await store.projectInfo(projectDir: "/p")
        #expect(answered == info)
    }

    @Test func callsAreRecordedInOrderWithArguments() async throws {
        let store = FakeStore()
        _ = try await store.projectInfo(projectDir: "/a")
        _ = try await store.projectInfo(projectDir: "/b")
        #expect(store.script.calls(CoreMethod.getProjectInfo).map { $0.arguments(as: String.self) } == ["/a", "/b"])
        #expect(store.script.allCalls.map(\.method) == [CoreMethod.getProjectInfo, CoreMethod.getProjectInfo])
        #expect(store.script.allCalls.map { $0.arguments(as: String.self) } == ["/a", "/b"])
        store.script.resetCalls()
        _ = try await store.projectInfo(projectDir: "/c")
        #expect(store.script.allCalls.map { $0.arguments(as: String.self) } == ["/c"])
    }

    @Test func heldCallIsRecordedBeforeItAnswers() async throws {
        let store = FakeStore()
        let info = seededInfo()
        store.projectInfos["/p"] = info
        let hold = store.script.hold(CoreMethod.getProjectInfo)
        hold.isOn = true
        let task = Task { try await store.projectInfo(projectDir: "/p") }
        await hold.untilSuspended(1)
        #expect(store.script.calls(CoreMethod.getProjectInfo).count == 1)
        hold.release()
        #expect(try await task.value == info)
    }

    @Test func heldFailingCallThrowsOnRelease() async throws {
        let store = FakeStore()
        let hold = store.script.hold(CoreMethod.getProjectInfo)
        hold.isOn = true
        store.script.fail(CoreMethod.getProjectInfo, with: ScriptBoom.boom)
        let task = Task { try await store.projectInfo(projectDir: "/p") }
        await hold.untilSuspended(1)
        hold.release()
        await #expect(throws: ScriptBoom.self) {
            _ = try await task.value
        }
        #expect(store.script.calls(CoreMethod.getProjectInfo).count == 1)
    }
}
