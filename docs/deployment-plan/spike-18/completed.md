# Spike 18 — Completed

One short paragraph per landed PR, newest first. Written by the PR that lands it.

**S18-02 — An inline edit keeps its draft through a reload** ([#1081](https://github.com/Jake-Robins-Studios/provenencia/pull/1081)). The Source page's title, type, description, note and credibility editors, and its new-note box, hold their drafts in `PVInlineDraft`s in their section models, which a reload of the page does not end: saving one field no longer closes another open edit. Each draft and the live metadata board add an entry to the window's list of unsaved work, so leaving with unsaved text asks, and Keep editing scrolls to the editor and focuses it (`pvShowsOnRequest`). The resets in `SourcePageModel.apply` go, but the board's. A save keeps text typed while it ran, and a refused note Edit announces why.

**S18-07 — A patch does not hide a failed reload** ([#1077](https://github.com/Jake-Robins-Studios/provenencia/pull/1077)). A patch that changes a cached value in place (`QueryHandle.modifyValue`) bumps its revision and leaves its status and error, so only a whole value clears a failed reload. A reload that fails behind a kept value marks the key stale, so the next visit reloads it and `readyValue` answers nil.

**S18-01 — One list of unsaved work behind navigation** ([#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)). The window has one list of unsaved work (`PVUnsavedWork`) and one leave check (`WorkspaceLeaveCheck`) that every navigation asks: it asks the entries that ask themselves, then raises one "Discard changes?" that names what is unsaved. Promote and the Source type page add entries in place of their own guards, and the composer joins unchanged. The test suites it touches clean up their temporary folders.
