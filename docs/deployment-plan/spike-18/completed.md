# Spike 18 — Completed

One short paragraph per landed PR, newest first. Written by the PR that lands it.

**S18-01 — One list of unsaved work behind navigation** ([#1075](https://github.com/Jake-Robins-Studios/provenencia/pull/1075)). The window has one list of unsaved work (`PVUnsavedWork`) and one leave check (`WorkspaceLeaveCheck`) that every navigation asks: it asks the entries that ask themselves, then raises one "Discard changes?" that names what is unsaved. Promote and the Source type page add entries in place of their own guards, and the composer joins unchanged. The test suites it touches clean up their temporary folders.
