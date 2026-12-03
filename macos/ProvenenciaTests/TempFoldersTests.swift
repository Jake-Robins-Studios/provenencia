import Foundation
import Testing
@testable import Provenencia

@Suite
struct TempFoldersTests {
    private struct BodyError: Error {}

    /// T-10 (D-13, AC-3.1).
    @Test func rootIsRemovedAfterTheBody() async throws {
        let seen = Seen()
        try await TempFolders.withRoot {
            let root = try #require(TempFolders.current)
            try Data("x".utf8).write(to: root.appendingPathComponent("file.txt"))
            #expect(FileManager.default.fileExists(atPath: root.path))
            seen.root = root
        }
        let root = try #require(seen.root)
        #expect(root.lastPathComponent.hasPrefix("provenencia-tests-"))
        #expect(!FileManager.default.fileExists(atPath: root.path))
        #expect(TempFolders.current == nil)
    }

    @Test func rootIsRemovedWhenTheBodyThrows() async throws {
        let seen = Seen()
        await #expect(throws: BodyError.self) {
            try await TempFolders.withRoot {
                let root = try #require(TempFolders.current)
                try Data("x".utf8).write(to: root.appendingPathComponent("file.txt"))
                seen.root = root
                throw BodyError()
            }
        }
        let root = try #require(seen.root)
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    @Test func rootIsRemovedWhenItHoldsALockedFolder() async throws {
        let seen = Seen()
        try await TempFolders.withRoot {
            let root = try #require(TempFolders.current)
            let locked = root.appendingPathComponent("a/locked", isDirectory: true)
            try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
            let file = locked.appendingPathComponent("file.txt")
            try Data("x".utf8).write(to: file)
            try FileManager.default.setAttributes([.posixPermissions: 0o400], ofItemAtPath: file.path)
            try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: locked.path)
            seen.root = root
        }
        let root = try #require(seen.root)
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    private final class Seen: @unchecked Sendable {
        var root: URL?
    }
}
