# Ship log — S18-99 Close Spike 18 as a decisions note

**Plan:** [`S18-99-close-spike-18.md`](S18-99-close-spike-18.md) · **Branch:** `s18-99-close-spike-18` · **PR:** #1191
**State:** ready

## Round 0 — implement
Head `b1217b9fd` (local, not pushed). Gate FAIL: `guidance-names`. All other steps PASS.
STEP-5 deletes `spike-18/design/archive/`, the last `design/archive` directory in the repo, so seven skill mentions of `` `design/archive/` `` no longer resolve (add-design-brief ×3, archive-docs, implement-pr, plan-pr, plan-pr template). The plan's D-4 and Stop conditions do not cover it. ACs 1.1–1.4, 3.1–3.2 and T-1–T-4 hold per the report.
Stopped on: the plan has to pick between an allow-list entry for `design/archive/` (it is a convention for open spikes) and rewording the seven skill lines. Taken to the user.

User (2026-12-07): spike folders hold temporary information; what the skills need must have a permanent home or be deleted. The briefs are temporary and are deleted. The skills' convention is the permanent part, so the skills name the folder as per-spike: reword to `spike-N/design/archive/`. Approved as added scope for this PR.

### Fix plan 0
**F-1 — Skills name the briefs' folder as per-spike** (from the round-0 gate)
Files: `.agents/skills/add-design-brief/SKILL.md` (lines 146, 233, 238), `.agents/skills/archive-docs/SKILL.md:72`, `.agents/skills/implement-pr/SKILL.md:61`, `.agents/skills/plan-pr/SKILL.md:383`, `.agents/skills/plan-pr/template.md` (lines 193 and 224), `.agents/skills/review-pr/lenses/ux.md:16`.
Failing test first: the gate's `guidance-names` step, already red at `b1217b9fd`.
Do: write each `` `design/archive/` `` path as `` `spike-N/design/archive/` `` (ux.md: `` `spike-N/design/archive/S#-D#-<slug>.md` ``; template.md:224 is plain text, reword it the same way). Keep each sentence otherwise as is; where a line already says "the **open** spike's", drop the now-redundant words only if the sentence reads twice. Change nothing else: no allow-list entry, no script change.
Check: `git grep -n "design/archive" .agents` prints only `spike-N/design/archive` hits; scripts/check-pr.sh PASS. One commit, "Name the briefs' folder as per-spike in the skills.", then push, open the draft PR and finish round 0's DoD.

## Round 0 — fix plan 0
Head `b18a2bbab`. Gate PASS (orchestrator run). F-1 done; draft PR #1191. Deviation: add-design-brief line 238 keeps "the **open** spike's" beside the new path.

## Round 1 — review
Reviewers: CON, MNT. Skipped: UX (no `macos/App/**`, strings, or error codes); SEC+PRF (no security or performance path, no added SQL or URL code). Docs-only diff; no code reads stored data.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | Spike 20 map's overlap bullet still names open Spike 18 PRs and S18-36 changing the kit | Fix now → F-1 | verified: `spike-20/deployment-plan.md:263`, one block under line 258 this PR rewrites; S18-36 descoped |
| MNT-1 (+CON-3) | MNT | minor | b18a2bbab mixes `spike-N/design/…` and spike-relative `design/…` in one line | Fix now → F-2 | verified: archive-docs:72, template:193 and :224, add-design-brief:238 ("**open** spike's `spike-N/…`" names the spike twice). Allow-list option rejected: the user chose per-spike naming |
| CON-2 / MNT-2 | CON, MNT | nit | "Spike 18 closed on 2026-12-07 and Spike 17 on 2026-12-07" repeats the date | Fix now → F-1 | two lenses; same block as CON-1, one-word fix |

Nits (logged): `CON-3 · archive-docs:72, template:193,224 · one path form` (merged into MNT-1).

### Fix plan 1
**F-1 — Spike 20's note on Spike 18 says it is closed** (from CON-1, CON-2, MNT-2)
Files: `docs/deployment-plan/spike-20/deployment-plan.md` (lines 258 and 263).
Do: line 258 → "**Spikes 18 and 17 closed on 2026-12-07**" (keep both links). Line 263 → "- Spike 18 closed with every row landed or descoped, so no Spike 18 PR shares a file with a PR here."
Check: `rg -n 'S18-36|open Spike 18' docs/deployment-plan/spike-20/deployment-plan.md` prints nothing.

**F-2 — One path frame per skill line** (from MNT-1, CON-3)
Files: `.agents/skills/archive-docs/SKILL.md:72`, `.agents/skills/plan-pr/template.md:193` and `:224`, `.agents/skills/add-design-brief/SKILL.md:238`.
Do: archive-docs:72 sits in a list of spike-relative entries: write "`design/` Claude Design prompts, its `archive/` included". template:193 → "`spike-N/design/` (brief → `spike-N/design/archive/`)". template:224 → "Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)". add-design-brief:238 → "Archive the brief under the open spike's folder, `spike-N/design/archive/`; write `completed.md`". Change nothing else.
Check: `git grep -n "design/archive" .agents` prints only `spike-N/design/archive` hits; scripts/check-pr.sh PASS. One commit per F-#, push.

## Round 1 — fix
Head `2ffc9ca5b`. Gate PASS (orchestrator run). F-1 and F-2 done. Minors only, so no round 2: orchestrator read both fix commits. CON-1 Resolved; MNT-1/CON-3 Resolved (each line now one frame); CON-2/MNT-2 Resolved.

## Finish
Merged `origin/main` @ `9a8edb603` (S19-01 plan) into the branch; head `c6630e212`; gate PASS. No new link into `spike-18/`; S19-01's DoD sweep names the folder as text only ("hits only in"), still true after the close.

## Result
Gate PASS · open: none · follow-ups: none · to user: — (round 0 stop answered: per-spike `spike-N/design/archive/` wording)

## Cost
Plan: 5,039 words (wc -w).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 96k |
| 0 | implementer (F-1) | sonnet | 70k |
| 1 | CON | opus | 79k |
| 1 | MNT | opus | 72k |
| 1 | implementer (fix) | sonnet | 65k |
| | **Total** | | **448k** |
