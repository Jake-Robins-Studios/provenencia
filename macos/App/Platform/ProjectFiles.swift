import AppKit
import Foundation
import UniformTypeIdentifiers

/// Resolves content-addressed object paths under a `.provenencia` project and
/// opens user-selected files for ingest. Swift never writes `objects/` itself:
/// Open hands the other app a read-only copy of an object, never the object.
enum ProjectFiles {
    /// The project folder that holds every object; mirrors `objectpath.Dir`.
    private static let objectsDir = "objects"

    /// Why a stored object was not opened.
    enum ObjectRefusal: Error, Equatable {
        /// The object is not there to open: an empty, rejected or missing path, or a
        /// symlink, Finder alias or other non-regular file at it.
        case missing
        /// The object is there but its name has no extension, or its type could
        /// run a program or open another item.
        case unsafe
        /// The object is there and safe, but macOS failed to hand it to the app.
        case notOpened
    }

    /// Joins `projectDir` with a slash-separated `relPath` from the catalog
    /// (e.g. `objects/ab/cd/abcd…`). Returns `nil` when `relPath` is empty,
    /// is not under `objects/`, contains `..` / absolute-ish segments, resolves
    /// outside `projectDir`, names a missing file, passes through a symlink at
    /// or under `objects/`, is a Finder alias, or is not a regular file. It does
    /// not refuse by extension: thumbnails and the viewer read through it.
    static func objectURL(projectDir: String, relPath: String) -> URL? {
        try? checkedObject(projectDir: projectDir, relPath: relPath).get()
    }

    /// The URL `objectURL` would return, or why it refuses: always `.missing` (a
    /// symlink, alias or non-regular object counts as not there).
    private static func checkedObject(projectDir: String, relPath: String) -> Result<URL, ObjectRefusal> {
        let trimmed = relPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failure(.missing) }

        let projectURL = URL(fileURLWithPath: projectDir, isDirectory: true).standardizedFileURL
        var url = projectURL
        var segments: [String] = []
        for part in trimmed.split(separator: "/") where !part.isEmpty {
            let segment = String(part)
            if segment == ".." || segment == "." {
                return .failure(.missing)
            }
            // Absolute or home-relative segments must not be joined as relatives.
            if segment.hasPrefix("/") || segment.hasPrefix("~") {
                return .failure(.missing)
            }
            url.appendPathComponent(segment, isDirectory: false)
            segments.append(segment)
        }
        guard segments.count >= 2, segments[0] == objectsDir else { return .failure(.missing) }

        let resolved = url.standardizedFileURL
        let projectPath = projectURL.path
        let resolvedPath = resolved.path
        // The segment rules above already guarantee a real child of the project
        // directory; this stays as defence in depth in case they change.
        guard resolvedPath.hasPrefix(projectPath + "/") else {
            return .failure(.missing)
        }
        if let refusal = objectRefusal(segments: segments, projectURL: projectURL) {
            return .failure(refusal)
        }
        return .success(resolved)
    }

    /// Mirrors core/objectstore openObjectsRoot + openRegular: every folder from
    /// objects/ down is a real folder and the object is a regular file (lstat,
    /// never followed), not a Finder alias. Every refusal is `.missing`. The
    /// project folder path itself may be a symlink. The open-time half, on the
    /// descriptor, is `copyForOpening`.
    private static func objectRefusal(segments: [String], projectURL: URL) -> ObjectRefusal? {
        var url = projectURL
        for (i, segment) in segments.enumerated() {
            url.appendPathComponent(segment, isDirectory: false)
            var st = stat()
            guard lstat(url.path, &st) == 0 else { return .missing }
            let kind = st.st_mode & S_IFMT
            let isObject = i == segments.count - 1
            guard kind == (isObject ? S_IFREG : S_IFDIR) else { return .missing }
            if isObject {
                // A Finder alias is a regular file to lstat, but Launch Services
                // resolves it when the object is opened. Read the key from a
                // freshly built URL so no cached value is trusted; an error
                // refuses the object.
                let fresh = URL(fileURLWithPath: url.path)
                guard let isAlias = try? fresh.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile,
                      !isAlias
                else { return .missing }
            }
        }
        return nil
    }

    /// The URL to hand to Launch Services for a stored object: `checkedObject`'s,
    /// then `.unsafe` when the name has no extension or its type could run a
    /// program (`IngestMediaPolicy.isExecutableType`) or open another item
    /// (`IngestMediaPolicy.opensAnotherItem`). Go decides which types are stored;
    /// this refuses only what no stored type should look like.
    static func openableObjectURL(projectDir: String, relPath: String) -> Result<URL, ObjectRefusal> {
        let checked = checkedObject(projectDir: projectDir, relPath: relPath)
        guard case .success(let url) = checked else { return checked }
        let ext = url.pathExtension
        if ext.isEmpty { return .failure(.unsafe) }
        if let type = UTType(filenameExtension: ext),
           IngestMediaPolicy.isExecutableType(type) || IngestMediaPolicy.opensAnotherItem(type)
        {
            return .failure(.unsafe)
        }
        return checked
    }

    /// The app that opens `url`, chosen from the file's type alone: the default
    /// handler for the type its extension names. Nothing stored on the file (a
    /// `com.apple.LaunchServices.OpenWith` attribute travels with a copied or
    /// zipped file) chooses it. Nil when the extension names no type or no app
    /// opens it.
    static func openingApplication(for url: URL) -> URL? {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return nil }
        return NSWorkspace.shared.urlForApplication(toOpen: type)
    }

    /// Hands `url` to the app for its type. Throws `ObjectRefusal.missing` when no
    /// app opens the type, and whatever `NSWorkspace` throws when macOS fails to
    /// open it. The default `launch` of `openObject`.
    @MainActor
    static func launch(_ url: URL) async throws {
        guard let app = openingApplication(for: url) else { throw ObjectRefusal.missing }
        try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
    }

    /// `{temporaryDirectory}/provenencia-opened`: where Open puts the copies it hands
    /// to other apps. The app removes it when it launches and when it quits.
    static func openedCopiesDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("provenencia-opened", isDirectory: true)
    }

    /// Copies `object` to `{directory}/{UUID}/{object.lastPathComponent}`, mode 0400, locks
    /// the `{UUID}` folder 0500 so an app cannot save a new file beside the copy, and returns
    /// the copy. The object is opened without following a symlink (`O_NOFOLLOW` refuses one at
    /// the object itself; the shard folders above it are checked by `objectRefusal`'s walk
    /// only) and checked with `fstat` after the open (as Go `openRegular`), so a symlink or
    /// FIFO swapped in at the object after the path check is never followed or blocked on:
    /// `.missing`. A clone's Finder info is dropped, since it can mark an alias, and the copy
    /// carries the quarantine mark (`com.apple.quarantine`), set by Provenencia. Any other
    /// failure is `.notOpened`. A failed copy removes its `{UUID}` folder. `clone: false`
    /// takes the byte copy a volume that cannot clone takes; tests pass it.
    static func copyForOpening(_ object: URL, in directory: URL, clone: Bool = true) throws -> URL {
        let srcfd = open(object.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard srcfd >= 0 else {
            throw errno == ELOOP || errno == ENOENT ? ObjectRefusal.missing : ObjectRefusal.notOpened
        }
        defer { close(srcfd) }
        var st = stat()
        guard fstat(srcfd, &st) == 0 else { throw ObjectRefusal.notOpened }
        guard st.st_mode & S_IFMT == S_IFREG else { throw ObjectRefusal.missing }

        let folder = directory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let private700: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        let name = object.lastPathComponent
        do {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true, attributes: private700)
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: false, attributes: private700)
            let dirfd = open(folder.path, O_RDONLY | O_DIRECTORY)
            guard dirfd >= 0 else { throw ObjectRefusal.notOpened }
            defer { close(dirfd) }
            if !clone {
                try copyDescriptor(srcfd, toDirectory: dirfd, name: name)
            } else if fclonefileat(srcfd, dirfd, name, UInt32(CLONE_NOFOLLOW)) != 0 {
                guard errno == ENOTSUP || errno == EXDEV else { throw ObjectRefusal.notOpened }
                try copyDescriptor(srcfd, toDirectory: dirfd, name: name)
            }
            let copyPath = folder.appendingPathComponent(name, isDirectory: false).path
            // The copy keeps the object's 0400, and macOS refuses to remove an attribute
            // from a file its owner cannot write: unlock it first; the chmod below locks it.
            guard fchmodat(dirfd, name, 0o600, AT_SYMLINK_NOFOLLOW) == 0 else { throw ObjectRefusal.notOpened }
            guard removexattr(copyPath, "com.apple.FinderInfo", XATTR_NOFOLLOW) == 0 || errno == ENOATTR
            else { throw ObjectRefusal.notOpened }
            // Every copy that leaves the store is marked as downloaded, whatever the object had,
            // so the opening app gives it the checks it gives a downloaded file.
            let mark = Array(String(format: "0001;%08x;Provenencia;", Int(Date().timeIntervalSince1970)).utf8)
            guard setxattr(copyPath, "com.apple.quarantine", mark, mark.count, 0, XATTR_NOFOLLOW) == 0
            else { throw ObjectRefusal.notOpened }
            guard fchmodat(dirfd, name, 0o400, AT_SYMLINK_NOFOLLOW) == 0 else { throw ObjectRefusal.notOpened }
            guard fchmod(dirfd, 0o500) == 0 else { throw ObjectRefusal.notOpened }
            return URL(fileURLWithPath: copyPath)
        } catch {
            removeWritable(folder)
            throw error as? ObjectRefusal ?? ObjectRefusal.notOpened
        }
    }

    /// Removes one copy folder, making it writable first (a finished copy's is 0500). Errors
    /// are ignored: a folder already gone is no error.
    private static func removeWritable(_ folder: URL) {
        chmod(folder.path, 0o700)
        try? FileManager.default.removeItem(at: folder)
    }

    /// Removes the copies folder: each `{UUID}` child is made writable first, since a copy's
    /// folder is locked 0500. Errors are ignored.
    static func removeOpenedCopies(at directory: URL) {
        let children = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        for child in children { chmod(child.path, 0o700) }
        try? FileManager.default.removeItem(at: directory)
    }

    /// The fallback copy of `copyForOpening`, for a volume that cannot clone: writes the
    /// bytes of `srcfd` into a new `{dirfd}/{name}`, mode 0400. A name already there, or a
    /// failed copy, is `.notOpened`; a partial file is removed.
    static func copyDescriptor(_ srcfd: Int32, toDirectory dirfd: Int32, name: String) throws {
        let dstfd = openat(dirfd, name, O_WRONLY | O_CREAT | O_EXCL, 0o400)
        guard dstfd >= 0 else { throw ObjectRefusal.notOpened }
        let copied = fcopyfile(srcfd, dstfd, nil, copyfile_flags_t(COPYFILE_DATA))
        let closed = close(dstfd)
        guard copied == 0, closed == 0 else {
            unlinkat(dirfd, name, 0)
            throw ObjectRefusal.notOpened
        }
    }

    /// Opens a stored object in the app for its type, through a read-only copy in
    /// `copies` (never the object, so the other app cannot save into it). Returns `nil`
    /// when the copy was handed to that app, else why not: `.unsafe` from
    /// `openableObjectURL`, `.missing` when the path is rejected, the copy step finds no
    /// regular file, or no app opens the type, and `.notOpened` when the copy or
    /// `launch` fails for any other reason. The copy runs off the main actor.
    @MainActor
    static func openObject(
        projectDir: String,
        relPath: String,
        copies: URL = ProjectFiles.openedCopiesDirectory(),
        launch: @MainActor (URL) async throws -> Void = ProjectFiles.launch
    ) async -> ObjectRefusal? {
        switch openableObjectURL(projectDir: projectDir, relPath: relPath) {
        case .failure(let refusal):
            return refusal
        case .success(let url):
            do {
                let copy = try await Task.detached(priority: .userInitiated) {
                    try copyForOpening(url, in: copies)
                }.value
                try await launch(copy)
                return nil
            } catch let refusal as ObjectRefusal {
                return refusal
            } catch {
                return .notOpened
            }
        }
    }

    /// Presents a single-file open panel. Returns an absolute path, or nil if cancelled.
    @MainActor
    static func pickFileForIngest(
        prompt: String,
        message: String
    ) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = IngestMediaPolicy.allowedContentTypes
        panel.prompt = prompt
        panel.message = message
        guard panel.runModal() == .OK, let url = panel.url else {
            return nil
        }
        return url.path
    }
}
