import AppKit
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import Provenencia

@Suite(.tempFolders)
struct ProjectFilesTests {
    @Test func objectURLJoinsNormalContentAddressedPath() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/abcd")

        let url = ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/abcd")
        #expect(url?.path == project + "/objects/ab/cd/abcd")
    }

    @Test func objectURLJoinsPathWithExtension() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/abcd.jpg")

        let url = ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/abcd.jpg")
        #expect(url?.path.hasSuffix("objects/ab/cd/abcd.jpg") == true)
    }

    @Test func objectURLRejectsEmptyRelPath() {
        #expect(ProjectFiles.objectURL(projectDir: "/tmp/proj.provenencia", relPath: "") == nil)
        #expect(ProjectFiles.objectURL(projectDir: "/tmp/proj.provenencia", relPath: "   ") == nil)
    }

    @Test func objectURLRejectsParentDirectorySegments() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x")

        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/../ab/cd/x") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x") != nil)
    }

    @Test func objectURLRejectsDotSegments() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x")

        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/./ab/cd/x") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x") != nil)
    }

    @Test func objectURLRejectsHomeRelativeSegment() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x")
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/~/x")

        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/~/x") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x") != nil)
    }

    @Test func objectURLRefusesSymlinkedObjectsFolder() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let outside = try ArtifactFileFixtures.linkToOutsideFolder(
            at: project + "/objects",
            holding: "ab/cd/x.png"
        )
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") == nil)

        try fm.removeItem(atPath: project + "/objects")
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x.png")
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") != nil)
    }

    @Test func objectURLRefusesSymlinkedShardFolder() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let outside = try ArtifactFileFixtures.linkToOutsideFolder(
            at: project + "/objects/ab",
            holding: "cd/x.png"
        )
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") == nil)

        try fm.removeItem(atPath: project + "/objects/ab")
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x.png")
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") != nil)
    }

    @Test func objectURLRefusesSymlinkedObject() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/ab/cd/x.png"
        let outside = try ArtifactFileFixtures.linkToOutsidePNG(at: project + "/" + rel)
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) == nil)

        try fm.removeItem(atPath: project + "/" + rel)
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) != nil)
    }

    @Test func objectURLRefusesAliasObject() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/ab/cd/" + String(repeating: "a", count: 64) + ".png"
        let outside = try ArtifactFileFixtures.aliasToOutsidePNG(at: project + "/" + rel)
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) == nil)

        try fm.removeItem(atPath: project + "/" + rel)
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) != nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func objectURLRefusesNonRegularObject() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? fm.removeItem(atPath: project) }
        let rel = "objects/ab/cd/x.png"

        try fm.createDirectory(atPath: project + "/" + rel, withIntermediateDirectories: true)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) == nil)

        try fm.removeItem(atPath: project + "/" + rel)
        #expect(mkfifo(project + "/" + rel, 0o644) == 0)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) == nil)

        try fm.removeItem(atPath: project + "/" + rel)
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: rel)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) != nil)
    }

    @Test func objectURLRefusesMissingObject() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? fm.removeItem(atPath: project) }
        try fm.createDirectory(atPath: project + "/objects/ab/cd", withIntermediateDirectories: true)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") == nil)

        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x.png")
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") != nil)
    }

    @Test func objectURLRefusesPathOutsideObjects() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "provenencia.sqlite")
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "derivatives/x.jpg")
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x.png")

        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "provenencia.sqlite") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "derivatives/x.jpg") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects") == nil)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: "objects/ab/cd/x.png") != nil)
    }

    @Test func objectURLAllowsSymlinkedProjectFolder() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let link = ArtifactFileFixtures.uniqueProjectDir()
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: link)
        }
        try ArtifactFileFixtures.writePNG(projectDir: project, relPath: "objects/ab/cd/x.png")
        try fm.createSymbolicLink(atPath: link, withDestinationPath: project)

        let url = ProjectFiles.objectURL(projectDir: link, relPath: "objects/ab/cd/x.png")
        #expect(url?.path == link + "/objects/ab/cd/x.png")
    }

    /// A file system that cannot hold a permission bit (exFAT, FAT) reports every
    /// file as executable, so the bit alone never refuses an object.
    @Test func objectURLAcceptsExecuteBit() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/x.png"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o755)
        #expect(ProjectFiles.objectURL(projectDir: project, relPath: rel) != nil)
    }

    @Test(arguments: [
        ("objects/aa/bb/aabb", mode_t(0o644)),
        ("objects/aa/bb/aabb.sh", mode_t(0o644)),
        ("objects/aa/bb/aabb.command", mode_t(0o644)),
        ("objects/aa/bb/aabb.app", mode_t(0o644)),
        ("objects/aa/bb/aabb.webloc", mode_t(0o644)),
        ("objects/aa/bb/aabb.terminal", mode_t(0o644)),
    ])
    func openableObjectURLRefusesUnsafeObjects(relPath: String, mode: mode_t) throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: relPath, mode: mode)

        #expect(ProjectFiles.openableObjectURL(projectDir: project, relPath: relPath) == .failure(.unsafe))
    }

    @Test func openableObjectURLAcceptsAStoredPDF() throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/aa/bb/aabb.pdf"
        defer { try? fm.removeItem(atPath: project) }
        #expect(ProjectFiles.openableObjectURL(projectDir: project, relPath: rel) == .failure(.missing))

        try ArtifactFileFixtures.writeBlankPDF(projectDir: project, relPath: rel, pageCount: 1)
        let opened = try? ProjectFiles.openableObjectURL(projectDir: project, relPath: rel).get()
        #expect(opened?.path == project + "/" + rel)

        // The execute bit alone is not a reason to refuse (exFAT and FAT report it on every file).
        #expect(chmod(project + "/" + rel, 0o755) == 0)
        let withBit = try? ProjectFiles.openableObjectURL(projectDir: project, relPath: rel).get()
        #expect(withBit?.path == project + "/" + rel)

        try fm.removeItem(atPath: project + "/" + rel)
        let outside = try ArtifactFileFixtures.linkToOutsidePNG(at: project + "/" + rel)
        defer { try? fm.removeItem(atPath: outside) }
        #expect(ProjectFiles.openableObjectURL(projectDir: project, relPath: rel) == .failure(.missing))
    }

    @Test func openObjectReportsMissingForSymlinkedObject() async throws {
        let fm = FileManager.default
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/ab/cd/x.png"
        let outside = try ArtifactFileFixtures.linkToOutsidePNG(at: project + "/" + rel)
        defer {
            try? fm.removeItem(atPath: project)
            try? fm.removeItem(atPath: outside)
        }
        let copies = try TempFolders.makeFolder()
        #expect(await ProjectFiles.openObject(projectDir: project, relPath: rel, copies: copies) == .missing)
    }

    @Test func openObjectReportsNotOpenedWhenLaunchThrows() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.pdf"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o644)
        let copies = try TempFolders.makeFolder()
        let refusal = await ProjectFiles.openObject(projectDir: project, relPath: rel, copies: copies) { _ in
            throw CocoaError(.fileReadUnknown)
        }
        #expect(refusal == .notOpened)
    }

    @Test func openObjectPassesARefusalThrough() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.pdf"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o644)
        let copies = try TempFolders.makeFolder()
        let refusal = await ProjectFiles.openObject(projectDir: project, relPath: rel, copies: copies) { _ in
            throw ProjectFiles.ObjectRefusal.missing
        }
        #expect(refusal == .missing)
    }

    /// T-4 (AC-1.1).
    @Test func openObjectLaunchesAReadOnlyCopy() async throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.pdf"
        let bytes = Data("original bytes".utf8)
        // A stored object is installed read-only; the copy must still be made from one.
        try ArtifactFileFixtures.write(bytes, projectDir: project, relPath: rel, mode: 0o400)
        let object = URL(fileURLWithPath: project + "/" + rel)
        let copies = try TempFolders.makeFolder()

        var launched: URL?
        let refusal = await ProjectFiles.openObject(projectDir: project, relPath: rel, copies: copies) {
            launched = $0
        }
        #expect(refusal == nil)
        let copy = try #require(launched)
        #expect(copy.path != object.path)
        #expect(copy.path.hasPrefix(copies.path + "/"))
        #expect(copy.lastPathComponent == "abcd.pdf")
        #expect(try Data(contentsOf: copy) == bytes)
        let fm = FileManager.default
        #expect(try fm.attributesOfItem(atPath: copy.path)[.posixPermissions] as? Int == 0o400)
        #expect(try fm.attributesOfItem(atPath: copy.deletingLastPathComponent().path)[.posixPermissions] as? Int == 0o500)
        #expect(try Data(contentsOf: object) == bytes)
        #expect(try fm.attributesOfItem(atPath: object.path)[.posixPermissions] as? Int == 0o400)
    }

    /// T-5 (AC-1.7, D-5).
    @Test(.timeLimit(.minutes(1)), arguments: ["link", "fifo", "missing"])
    func copyForOpeningRefusesALinkOrFIFO(kind: String) throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        let rel = "objects/ab/cd/x.png"
        let path = project + "/" + rel
        var outside: String?
        defer {
            try? FileManager.default.removeItem(atPath: project)
            if let outside { try? FileManager.default.removeItem(atPath: outside) }
        }
        switch kind {
        case "link":
            outside = try ArtifactFileFixtures.linkToOutsidePNG(at: path)
        case "fifo":
            try FileManager.default.createDirectory(
                atPath: project + "/objects/ab/cd", withIntermediateDirectories: true)
            #expect(mkfifo(path, 0o644) == 0)
        default:
            break
        }
        let copies = try TempFolders.makeFolder()
        #expect(throws: ProjectFiles.ObjectRefusal.missing) {
            try ProjectFiles.copyForOpening(URL(fileURLWithPath: path), in: copies)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: copies.path).isEmpty)
    }

    /// A copies folder that cannot be written is `.notOpened` and leaves no entry.
    @Test func copyForOpeningFailsCleanlyWhenTheCopiesFolderIsLocked() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.pdf"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o644)
        let copies = try TempFolders.makeFolder()
        #expect(chmod(copies.path, 0o500) == 0)
        defer { chmod(copies.path, 0o700) }
        #expect(throws: ProjectFiles.ObjectRefusal.notOpened) {
            try ProjectFiles.copyForOpening(URL(fileURLWithPath: project + "/" + rel), in: copies)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: copies.path).isEmpty)
    }

    /// A copy never carries Finder alias info, even from a read-only object.
    @Test func copyForOpeningDropsFinderInfo() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.pdf"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o644)
        let object = project + "/" + rel
        var info = [UInt8](repeating: 0, count: 32)
        info[8] = 0x80
        #expect(setxattr(object, "com.apple.FinderInfo", info, info.count, 0, 0) == 0)
        #expect(chmod(object, 0o400) == 0)
        let copies = try TempFolders.makeFolder()

        let copy = try ProjectFiles.copyForOpening(URL(fileURLWithPath: object), in: copies)
        #expect(getxattr(copy.path, "com.apple.FinderInfo", nil, 0, 0, 0) == -1)
        #expect(errno == ENOATTR)
    }

    /// Every copy Open hands out carries the quarantine mark, so the opening app gives it the
    /// checks of a downloaded file (Word's Protected View), whether the object had one or not,
    /// by the clone and by the byte copy. The copy is still locked 0400.
    @Test(arguments: [true, false])
    func copyForOpeningMarksTheCopyQuarantined(clone: Bool) throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/ab/cd/abcd.docx"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o400)
        let object = project + "/" + rel
        let copies = try TempFolders.makeFolder()

        let copy = try ProjectFiles.copyForOpening(URL(fileURLWithPath: object), in: copies, clone: clone)
        let size = getxattr(copy.path, "com.apple.quarantine", nil, 0, 0, XATTR_NOFOLLOW)
        #expect(size > 0)
        var value = [UInt8](repeating: 0, count: max(size, 0))
        _ = getxattr(copy.path, "com.apple.quarantine", &value, value.count, 0, XATTR_NOFOLLOW)
        #expect(String(decoding: value, as: UTF8.self).contains(";Provenencia;"))
        #expect(try FileManager.default.attributesOfItem(atPath: copy.path)[.posixPermissions] as? Int == 0o400)
        #expect(getxattr(object, "com.apple.quarantine", nil, 0, 0, XATTR_NOFOLLOW) == -1)
    }

    /// T-6 (D-4, D-5).
    @Test func copyDescriptorWritesAReadOnlyFile() throws {
        let folder = try TempFolders.makeFolder()
        let source = folder.appendingPathComponent("source.bin")
        let bytes = Data("copy me".utf8)
        try bytes.write(to: source)
        let destination = try TempFolders.makeFolder()

        let srcfd = open(source.path, O_RDONLY)
        let dirfd = open(destination.path, O_RDONLY | O_DIRECTORY)
        #expect(srcfd >= 0 && dirfd >= 0)
        defer {
            close(srcfd)
            close(dirfd)
        }
        try ProjectFiles.copyDescriptor(srcfd, toDirectory: dirfd, name: "copy.bin")
        let copy = destination.appendingPathComponent("copy.bin")
        #expect(try Data(contentsOf: copy) == bytes)
        #expect(try FileManager.default.attributesOfItem(atPath: copy.path)[.posixPermissions] as? Int == 0o400)

        #expect(throws: ProjectFiles.ObjectRefusal.notOpened) {
            try ProjectFiles.copyDescriptor(srcfd, toDirectory: dirfd, name: "copy.bin")
        }
    }

    @Test func refusalMessages() {
        #expect(
            L10n.ObjectOpen.message(for: .notOpened, filename: "scan.pdf", missing: "x")
                == L10n.ObjectOpen.notOpened(filename: "scan.pdf")
        )
        #expect(
            L10n.ObjectOpen.message(for: .unsafe, filename: "scan.pdf", missing: "x")
                == L10n.ObjectOpen.refused(filename: "scan.pdf")
        )
        #expect(L10n.ObjectOpen.message(for: .missing, filename: "scan.pdf", missing: "x") == "x")
    }

    @Test func openObjectReportsMissingForRejectedRelPath() async {
        #expect(
            await ProjectFiles.openObject(
                projectDir: "/tmp/proj.provenencia",
                relPath: "../etc/passwd"
            ) == .missing
        )
    }

    /// A per-file Open With attribute (it survives a zip, `cp -p` and exFAT, so a
    /// shared project can carry one) must not choose the app: it comes from the
    /// file's type. Nothing is launched.
    @Test func openingApplicationIgnoresPerFileOverride() throws {
        let project = ArtifactFileFixtures.uniqueProjectDir()
        defer { try? FileManager.default.removeItem(atPath: project) }
        let rel = "objects/aa/bb/aabb.txt"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: project, relPath: rel, mode: 0o644)
        let url = URL(fileURLWithPath: project).appendingPathComponent(rel)

        let override: [String: Any] = [
            "bundleidentifier": "com.apple.Preview",
            "path": "/System/Applications/Preview.app",
            "version": 0,
        ]
        let plist = try PropertyListSerialization.data(fromPropertyList: override, format: .binary, options: 0)
        let set = plist.withUnsafeBytes {
            setxattr(url.path, "com.apple.LaunchServices.OpenWith", $0.baseAddress, $0.count, 0, 0)
        }
        #expect(set == 0)

        let expected = NSWorkspace.shared.urlForApplication(toOpen: UTType.plainText)
        #expect(expected != nil)
        #expect(ProjectFiles.openingApplication(for: url) == expected)
    }
}
