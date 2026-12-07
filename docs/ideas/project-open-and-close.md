# Opening and closing a project: follow-ups

**Status:** idea only, not on the roadmap. Three items from the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md), parked 2026-12-07, about the edges of a project's life that Spike 18's Batch 4 (open failures, Close project, closing during a call) did not reach. None was seen to lose data.

## The thumbnail pass reopens a closed project (L9 c)

After a read returns, the thumbnail pass (`api/ffi/handlers/thumbnail_pass.go:121`) writes the thumbnails it could not make in time, through the catalog session. If the researcher closed the project in between, the session opens the catalog again to do it (`core/catalogsession/session.go:191`), and the project is held open with nobody using it: the next open, or another app, can find it locked. Fix shape: a `DoIfOpen` on the session that runs only when the project is still open, used by work that follows a read.

## An identity file that cannot be read still stops the app (L11)

S18-12 made a damaged `identity.json` read as no identity. A file that exists and cannot be read at all (no permission, a failing disk) still returns the read error (`core/identity/jsonfile.go:19`), and the app shows an error with no way forward. Decide whether that is a first run too, or an error that names the file and says what to do.

## `database.Open` migrates before it locks and verifies (L18)

`Open` (`core/database/catalog.go:177`) checks the application id, runs migrations, then takes the exclusive lock and verifies the schema. Two processes that open the same old-format project at once can both start migrating before either holds the lock. The single-window app does not do this today; a second window or a helper process would ([`multiple-windows-and-sync.md`](multiple-windows-and-sync.md)). Fix shape: take the lock first.

## Close project can re-warm the catalog it is closing

`OnboardingModel.closeProject()` closes the workspace (`takeCloseWorkspace()`) only after `removeActiveProject` returns, so a load the workspace starts during that call can open and warm the catalog again before the workspace closes. The end state is right; the cost is a wasted open, as with the thumbnail pass above. Closing the workspace before the call reverses S18-15's order, which waits for the call to succeed so a failed call leaves the workspace working. (S18-15 review)
