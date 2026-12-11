# Spike 19 — Evidence entry on the cards

## Status

**Open.** The PR map is cut (2026-12-07); no PR is planned yet. PR map: [`deployment-plan.md`](deployment-plan.md). Finished steps: [`completed.md`](completed.md).

Spikes 7 and 8 built a Citation composer where every Observation was entered in a dialog, beside an Evidence graph that only showed them. Dogfooding found few Citations and many Observations, and too much travel between the two. This spike moves Observation entry onto the Subject cards, citing a Citation picked in a floating control on the graph, gives the window keyboard regions and makes the graph usable from the keyboard, and shrinks the composer to a two-column Citation editor on a page of the Evidence graph.

## Documents

| Doc | Role |
| --- | --- |
| [**Deployment plan**](deployment-plan.md) | Goal, working rules, PR map, order |
| [**Evidence entry on the cards**](evidence-entry-on-cards.md) | Design: the Citations control, the row's key flow, Move to Citation, Connect, the Citation editor, keyboard and VoiceOver, the canvas kit |
| [Map review](deployment-plan.review.md) | The map review's findings and answers; what is left for the user |
| [**The composer as a page of the graph**](composer-in-graph.md) | Design: one graph place showing the cards or the composer, one selected Citation, history, links, Auto Transcribe's hold |
| [**Keyboard regions**](keyboard-regions.md) | Design: the window's sidebar, toolbar and page as keyboard regions, the sidebar as one stop, Next Region on ⌃` |
| [**Completed**](completed.md) | Finished steps |
| [**Design briefs**](design/README.md) | Claude Design briefs, written just before the PR they gate |
| PR plans (`prs/`) | One per PR, written just before the PR |

## Not this spike

- **A Citation window** (Open in new window). [`ideas/citation-window.md`](../../ideas/citation-window.md).
- **Structure shortcuts** (placing or pasting a cluster of cards). Spike 21; [`ideas/evidence-graph-structure-shortcuts.md`](../../ideas/evidence-graph-structure-shortcuts.md).
- **The metadata board's own redesign.** The composer hosts the board as it is; [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md).
- **Card image memory, keyboard add to a multi-selection, the reloading sign, the primary subject.** [`ideas/evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md).
- **A citation preview beside the metadata board.** [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md#a-citation-preview-beside-each-metadata-board).
