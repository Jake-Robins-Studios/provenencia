# Citation window

**Status:** idea, not scheduled. Parked from [Spike 19](../deployment-plan/spike-19/evidence-entry-on-cards.md#4-seeing-the-artifact-while-typing) (user, 2026-12-07), which moved Observation entry onto the Evidence graph's cards.

**The idea.** A Citation's context menu in the Citations control gets **Open in new window**. It opens a read-only window showing the Source's document with that Citation highlighted: its page, its region outlined, and probably its transcription under the image. It sits beside the main window while the researcher types on the cards. Today they use the control's Open button, which hands the whole file to its default app and knows nothing about Citations.

- **Built on the composer's viewer** (`CitationComposerViewerPane`), not a second viewer. Since Spike 19 the composer is a page of the Evidence graph ([S19-28](../deployment-plan/spike-19/composer-in-graph.md)); its viewer pane stays a view of its own.
- **It stays put.** Decided 2026-12-01: selecting another Citation doesn't change it.
- **One workspace window.** Spike 16 locked the app to one workspace window (S16-60, [`multiple-windows-and-sync.md`](multiple-windows-and-sync.md)). This window writes nothing, so most of that file shouldn't apply; a plan has to confirm it. It must close when the project closes and cope with its Citation being deleted.
- **Shortcut.** ⌥⌘O was proposed (O for Open), and kept free in Spike 19's Graph menu.
