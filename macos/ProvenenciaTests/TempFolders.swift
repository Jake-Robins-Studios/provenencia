import Foundation
import Testing
@testable import Provenencia

/// The temporary folders one test case makes, under one root removed when the test ends.
/// Mark the suite `.tempFolders`: the trait makes `provenencia-tests-<UUID>` under the temporary
/// directory before each test and removes it after the body, passing or throwing. A test that
/// needs a folder asks `TempFolders` for one under `current`, so none is left behind.
enum TempFolders {
    /// The running test's root; nil outside the `.tempFolders` trait.
    @TaskLocal static var current: URL?

    /// Makes the root, runs `body` with `current` set to it, and removes the root after, whether
    /// the body returns or throws. The work of `TempFoldersTrait`.
    static func withRoot(
        fileManager: FileManager = .default,
        _ body: @Sendable () async throws -> Void
    ) async throws {
        let root = fileManager.temporaryDirectory
            .appendingPathComponent("provenencia-tests-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: root) }
        try await $current.withValue(root) { try await body() }
    }

    /// A new folder under the running test's root.
    static func makeFolder() throws -> URL {
        guard let root = current else {
            Issue.record("Build test folders under the .tempFolders trait.")
            throw TempFoldersError.noRoot
        }
        let folder = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// A history file path in a new folder under the root; the file is not written.
    static func historyFile() throws -> URL {
        try makeFolder().appendingPathComponent("history.json", isDirectory: false)
    }

    /// A navigation attached to the project `uuid`, its history file under the root (a new one
    /// unless `fileURL` is given). Returns the file beside it.
    @MainActor
    static func attachedNavigation(
        uuid: String,
        fileURL: URL? = nil,
        leaveCheck: WorkspaceLeaveCheck = WorkspaceLeaveCheck()
    ) throws -> (WorkspaceNavigation, URL) {
        let url = try fileURL ?? historyFile()
        let navigation = WorkspaceNavigation(leaveCheck: leaveCheck)
        navigation.attachProject(uuid: uuid, fileURL: url)
        return (navigation, url)
    }
}

enum TempFoldersError: Error {
    case noRoot
}

/// Gives each test case its own temporary root and removes it after the body, passing or throwing.
struct TempFoldersTrait: TestTrait, SuiteTrait, TestScoping {
    var isRecursive: Bool { true }

    func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? {
        testCase == nil ? nil : self
    }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await TempFolders.withRoot(function)
    }
}

extension Trait where Self == TempFoldersTrait {
    static var tempFolders: Self { Self() }
}
