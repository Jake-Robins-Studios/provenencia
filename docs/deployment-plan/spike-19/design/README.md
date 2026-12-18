# Spike 19 — Claude Design briefs

**UI in this spike is designed in Claude Design before it is implemented.** Workflow: [`add-design-brief`](../../../../.agents/skills/add-design-brief/SKILL.md).

Briefs are written one at a time, just before the PR they gate. Design track and gating: [`../deployment-plan.md`](../deployment-plan.md#design-track). A brief covers one view, except S19-D3: one brief for the whole card, gating every PR that changes how a card looks, each requirement naming its PR ([working rules](../deployment-plan.md#working-rules)).

## Scheduled

| Brief | View | Board | Gates |
| --- | --- | --- | --- |
| [S19-D3](S19-D3-card.md) | The Subject and bridge card, every state the spike adds | Agreed 2026-12-10; S19-08 shipped its first part (#1238), S19-09 its Negative checkbox and pill (#1242), S19-10 CD-20 (the open row on a saved row), S19-13 CD-22 (the row menu, its targeted row and the Delete confirm, on property rows only), S19-15 CD-23 and CD-24 (the connection card without Edit or the pencil, and its open row), S19-18 CD-25 (the focused card and part) (with the user's changes on the brief's Board line) | S19-08, S19-09, S19-10, S19-13, S19-15, S19-18, S19-20 |
| S19-D10 | The keyboard ghost card and the Connect picker | Descoped (2026-12-16): S19-21 reuses the placement preview and the kit's picker | — |
| S19-D11 | The cue on a region reached by Next Region | Descoped (2026-12-16): the system focus ring is the cue (user) | — |

## Archive

| Brief | Gated | Landed |
| --- | --- | --- |
| [S19-D1](archive/S19-D1-citations-control.md) | S19-06 | [#1223](https://github.com/Jake-Robins-Studios/provenencia/pull/1223) |
| [S19-D2](archive/S19-D2-citations-new-menu-count.md) | S19-07 | [#1228](https://github.com/Jake-Robins-Studios/provenencia/pull/1228) |
| [S19-D4](archive/S19-D4-value-sheet.md) | S19-11 | [#1252](https://github.com/Jake-Robins-Studios/provenencia/pull/1252) |
| [S19-D5](archive/S19-D5-picture-sheet.md) | S19-12 | [#1263](https://github.com/Jake-Robins-Studios/provenencia/pull/1263) |
| [S19-D6](archive/S19-D6-move-to-citation.md) | S19-14 | [#1275](https://github.com/Jake-Robins-Studios/provenencia/pull/1275) |
| [S19-D7](archive/S19-D7-connect-sheet.md) | S19-15 | [#1282](https://github.com/Jake-Robins-Studios/provenencia/pull/1282) |
| [S19-D8](archive/S19-D8-composer-without-observations.md) | S19-16 | [#1291](https://github.com/Jake-Robins-Studios/provenencia/pull/1291) |
| [S19-D13](archive/S19-D13-composer-joins-graph-board.md) | S19-28 | [#1302](https://github.com/Jake-Robins-Studios/provenencia/pull/1302) |
| [S19-D9](archive/S19-D9-composer-two-columns.md) | S19-17 | [#1307](https://github.com/Jake-Robins-Studios/provenencia/pull/1307) |
| [S19-D12](archive/S19-D12-auto-transcribe-cancel.md) | S19-29 | [#1318](https://github.com/Jake-Robins-Studios/provenencia/pull/1318) |
