# Keep a file's quarantine mark

**Status:** idea only, not on the roadmap. From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L10), parked 2026-12-07.

## Problem

macOS marks a file that came from the internet (`com.apple.quarantine`), and asks before it first opens one that can run code. Provenencia copies an ingested file's bytes only (`ProjectFiles.swift:224`, `fcopyfile` with `COPYFILE_DATA`), so the stored original has no mark, and the temporary copy Open hands to another app (S18-16) has none either. A downloaded file opened from an Artifact skips the check it would get in Finder.

Most Artifacts are images and PDFs, which the system does not gate. The gap matters for file types that can run or carry macros, and it widens when projects are shared ([`share-packages.md`](share-packages.md#harden-before-sharing)) or files are saved back out ([`download-files.md`](download-files.md)).

## Shape

- Record at ingest whether the file was quarantined (a flag on the File row, or the attribute's value).
- Put the mark on every copy that leaves the store: Open's temporary copy, and a downloaded or exported file.
- A file with no record is treated as quarantined.

## Open questions

- Whether to keep the attribute on the object in `objects/` itself. The store is content-addressed and read-only, so the flag on the row may be cleaner.
- Whether a project received from someone else marks every file it holds.
