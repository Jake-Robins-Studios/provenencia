# Download a Source's files

**Status:** idea only — not roadmapped. Raised by the user on 2026-12-03, after S18-16 made stored originals read-only. Today the only way to get a stored file back out is Open, then Duplicate, Export or Save As in the other app. In Finder, `objects/` names each file by its checksum, not its original name.

The case: the original is lost, and the project is the only place the file still exists. Getting it back should take one action in the app.

## Save all files from the Source page

The Source page header's menu (the ellipsis at the top right: Copy source-list entry, Copy Source…, Delete Source…; `SourcePageMenu.items`) gains **Save all files…**. It saves one zip of every Artifact file on that Source to a place the researcher picks in a save panel.

- Each file in the zip takes its Artifact file's original name (`originalFilename`), not the checksum name.
- Open questions:
  - Two Artifacts with the same file name: suffix the second, or put each in a folder named after its Artifact?
  - An Artifact with no file: leave it out. Say how many were left out?
  - The zip's own name: the Source's title, or its ref?
  - Which side builds the zip: Go, or Swift?
- The original name is free text from the import. It needs sanitising before it becomes a file name: no `/`, no `..`, no control characters, and a length limit. S18-16 left this out for the same reason.
- The menu item is disabled when the Source has no Artifact with a file.

## A menu on each Artifact row

Today each Artifact row has these actions in a row (`SourcePageArtifactRow.actions`): Use as thumbnail, Edit (pencil), Move to another Source (folder icon) and Delete (trash). Fold Edit, Move and Delete into one ellipsis menu on the row, the same control as the header's `PVMenuButton`, and add **Download file…** to it. Download file saves that Artifact's file under its original name, through a save panel.

- Download file is disabled, or absent, on an Artifact with no file.
- Open questions:
  - The user named the row's actions "edit, copy, and delete". The middle one is Move to another Source; confirm it goes into the menu.
  - Does Use as thumbnail stay a visible button, or go into the menu too?
- This changes the row's layout. It needs a board before a plan (`add-design-brief`).

## Shared with both

- One save path: copy from the checked object by descriptor, as `ProjectFiles.copyForOpening` does, never by following the raw path. The saved file is the researcher's own copy, so it is writable (not `0400`) and carries no Finder info. It carries the quarantine mark, as every copy that leaves the store does (Spike 20 Batch 14; S20-34Q did it for Open).
- A large file or a large Source needs a working state, as Open has since S18-16.
