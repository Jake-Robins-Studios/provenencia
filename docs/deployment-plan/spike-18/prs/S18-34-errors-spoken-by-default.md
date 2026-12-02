# S18-34 — Errors are spoken by default

**Status:** Landed in #1087 (2026-12-01)
**Spike / slice:** Spike 18 · Batch 10 — Kit VoiceOver
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR changes what VoiceOver speaks and nothing drawn; the map's Design track marks it "spoken only")
**Board:** —
**Depends on:** —
**Blocks:** S18-04, S18-08, S18-13, S18-36
**Branch:** `s18-34-errors-spoken-by-default`
**Version bump:** patch — errors that were silent to VoiceOver are spoken, an accessibility bugfix ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [audit M24](../app-audit.md#m24--errors-are-silent-to-voiceover-unless-each-site-opts-in); working rules: "(Batch 10) The kit speaks; call sites do not opt in", spike-wide "The Citation composer is frozen"; the map's scope entry for S18-34 (the Add Source sheet's date line, moved from `docs/ideas/source-page-followups.md`)
**Landed:** Version bump was 0.63.7 to 0.63.8, since `main` had moved to 0.63.7 after planning. Review changes: the Add Source and Copy Source sheets show a Source field's own error on its edit and the other field's only after Save (the user's call in review, reversing `7c3e18fa0`'s "both errors once either is edited"); the measuring copy of a popup list speaks nothing (`pvAnnounceSuppressed`). Otherwise as planned.
**Planned:** 2026-12-01 against `main` @ `05b8aff`
**Review:** [`S18-34-errors-spoken-by-default.review.md`](S18-34-errors-spoken-by-default.review.md) — Fits with changes, Ready; 2 rounds

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

A failure shown in a danger callout, an error line or a field's error reaches VoiceOver without the call site asking. Today each site opts in with `announces: true`, and the sites that forgot are silent (audit M24; §4). The kit decides once, so later PRs (S18-04, S18-08, S18-13, S18-36) add no opt-in of their own.

**Why now.** It is preparatory: S18-04, S18-08 and S18-13 would otherwise add opt-ins this PR deletes.

**What stays.** Nothing drawn changes. Toasts speak as today. A non-danger callout stays silent unless it passes `announces: true`. The announce mechanism (`pvAnnounce`, priorities) is unchanged.

## 2. User stories

**US-1.** As a researcher using VoiceOver, when an action fails and a danger callout appears, I hear it, wherever it is in the app.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A `PVCallout(tone: .danger, message: "Could not bind.")` with no `announces` argument appears | VoiceOver speaks "Could not bind." at high priority |
| AC-1.2 | A `PVCallout(tone: .info, message: …)` with no `announces` argument appears | Nothing is spoken |
| AC-1.3 | A danger callout passes `announces: false`; an info callout passes `announces: true` | The first is silent; the second speaks |
| AC-1.4 | On Properties, Create Property with a label of three spaces, press Create | "Enter a label for this property." is spoken (the create sheet's callout, `PropertiesView.swift:830`, identifier `properties.create.error`) |

**US-2.** As a researcher using VoiceOver, when a field shows an error, I hear the error.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | A `PVErrorText("Enter a year.")` with no `announces` argument appears | It is spoken |
| AC-2.2 | On Add Source, set the date's kind to Bounded and type `1880` as the earliest Year only | The date line "Add the latest bound, or choose Single." under the Published date field is spoken |
| AC-2.3 | On Add type, type a label then delete it to blank | The Label's error is spoken (it was silent; only the duplicate-key refusal spoke) |
| AC-2.4 | A Source type's format with two warnings opens | The warnings are not spoken on their own; each is reached as a button, as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| A danger `PVCallout` speaks unless it passes `announces: false` | D-1, STEP-1, AC-1.1, AC-1.2, AC-1.3 |
| `PVErrorText` speaks unless it passes `announces: false` | D-2, STEP-1, AC-2.1, AC-2.2 |
| A `PVField`'s error speaks; `announcesError` goes | D-3, STEP-1, AC-2.2 |
| The danger opt-ins outside the composer go; `SourceTypeLabelCheck.announces` goes | D-4, D-5, STEP-1, STEP-2, AC-2.3 |
| The format warnings pass `announces: false` | D-6, STEP-2, AC-2.4 |
| The kit README, `PVAnnounce`'s comment and `add-ui-component` say the kit speaks | STEP-3 |

| Out | Home |
| --- | --- |
| A Try again on the Properties load | not planned (dropped in the map) |
| Removing the composer's five redundant `announces: true` | the composer redesign (spike-wide rule "The Citation composer is frozen") |
| Speaking the Properties locked-binding note (`lockedCallout`, an info callout that follows a toggle) | not planned |
| A plain callout speaking again for the same text after a second failure (`PVRetryCallout` does with `failureRevision`) | not planned |
| The highlighted option in Find and combo boxes | S18-35 |
| An invalid field's VoiceOver value and mark | S18-36 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Callout | `macos/App/DesignSystem/Components/Callout/PVCallout.swift` `PVCallout.init(… announces: Bool = false …)`, both inits; struct doc comment (lines 50–53) | Silent unless the site opts in; priority from `AccessibilityAnnouncement.priority(danger:)` |
| Speech policy | `macos/App/Platform/AccessibilityAnnouncement.swift` `priority(danger:)` | Owns how loudly; nothing owns whether |
| Retry callout | `macos/App/DesignSystem/Components/Callout/PVRetryCallout.swift` `body` | Passes `announces: true` to its danger `PVCallout` |
| Error line | `macos/App/DesignSystem/Components/ErrorText/PVErrorText.swift` `init(_:size:announces: Bool = false)` and its doc comment (line 23) | Silent unless the site opts in; hard-codes `priority: .high` |
| Field | `macos/App/DesignSystem/Components/Field/PVField.swift` `announcesError: Bool = false` | Passes it to `PVErrorText`; one caller sets it |
| Announce | `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift` `PVAnnounceModifier` | Speaks on appear and on a change to a different non-nil text; comment names `PVCallout(announces:)`, `PVErrorText(announces:)` |
| Label check | `Features/SourceTypes/SourceTypeDraft.swift` `SourceTypeLabelCheck.announces` | True only after `refuse(_:)`; read by `SourceTypeLabelKeyFields` `announcesError: check.announces` |
| Format warnings | `Features/SourceTypes/SourceTypeFormatsSection.swift` `PVErrorText(line, size: .caption)` inside the warning `Button` (line 339) | A list of lint lines refreshed by each engine reply; the button carries `accessibilityLabel(line)` |
| Silent sites (fixed with no edit) | `PropertiesView.swift` (`:53`, `:450`, `:485`, `:830`, `:834`), `MetadataDetailPane.swift:39`, `MetadataView.swift:58`, `OmnibarResultsHost.swift:115`, `SourcesListView.swift:165`, `:417`, `SourcePageView.swift:97`, `SourcePageGraphsView.swift:31`, `EvidenceGraphView.swift:254`, `PVListPage.swift` `failureArea`, `PVDeleteImpact.swift:395`; every `PVErrorText` and `PVField(error:)` without the flag (Add Source's date at `SourceFields.swift:48`) | Danger or error text that VoiceOver never hears |
| Opt-ins | the table in **Deletes** | Redundant once the default speaks |
| Tests | `macos/ProvenenciaTests/AccessibilityAnnouncementTests.swift`; `SourceTypesModelTests` `addingADuplicateUserKeySurfacesTheErrorUnderTheLabel`; `SourceTypeCopyModelTests` `duplicateKeyShowsUnderLabel` | The two model tests assert `labelCheck.announces` |

The survey of every `PVCallout(tone: .danger …)` site in `macos/App` found no static explanation present on load: each shows a failure. The other `tone: .danger` hits in `Features/` are toasts. Every unflagged `PVErrorText` and `PVField(error:)` shows a failure of an action or of what was typed, never stored data on open (Edges, Neighbors).

**Precedent.** S14-14 added `pvAnnounce` and made announcing opt-in (audit M24 "Origin"); `PVToast` already speaks with no argument (`PVToast.swift` `body`), which is the shape this PR gives danger callouts and error lines.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PVCallout`'s `announces` becomes `Bool?` defaulting to `nil`, resolved by `AccessibilityAnnouncement.speaks(danger:announces:)` beside `priority(danger:)`: danger speaks, other tones do not; an explicit value wins. | Working rule (Batch 10); one home for whether and how loudly; keeps the one info opt-in (`SourceDateDialog` clears caption) | A method on `PVCalloutTone` — a second home, unusable by `PVToastTone` and `PVErrorText`; `announces: Bool = true` — every info callout would speak |
| D-2 | `PVErrorText`'s `announces` defaults to `true` and stays private; its priority comes from `priority(danger: true)`. | An error line is always a failure or validation | — |
| D-3 | `PVField` loses `announcesError`; its error uses `PVErrorText`'s default. | No caller needs a silent field error; a dead knob is a second way | Keep it defaulting to true — unused |
| D-4 | Field errors that follow typing are spoken, `SourceTypeLabelCheck` included. `PVAnnounce` already skips the same text again, so a message speaks once per appearance or change. | Working rule (Batch 10); the map's Check speaks the date line, which follows typing | Keep the label check's typing silence — a call-site rule the working rule removes |
| D-5 | "Appears after the first render" is the component mounting or its text changing, as `pvAnnounce` does today. A site whose danger text is a static explanation present on load passes `announces: false`. | The kit cannot see its host's first render; the survey found no such callout | A host-supplied "loaded" flag — every site would opt in again |
| D-6 | The format warnings in `SourceTypeFormatsSection` pass `announces: false`. | They are a list present on load and replaced on each reply; each row is a labelled button | Speaking each — N high-priority posts interrupt one another |
| D-7 | Composer files are not edited; their `announces: true` stays, and their silent callouts and error lines (the date and name forms it hosts included) speak through the kit. | Spike-wide rule "The Citation composer is frozen": the kit is a hook the composer already has | Editing the five lines — breaks the freeze |
| D-8 | Priorities stay: a danger callout and an error line post at `.high`. | `AccessibilityAnnouncement.priority(danger:)` is the one rule | Medium for field errors — a second rule for one case |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `AccessibilityAnnouncement.speaks(danger: Bool, announces: Bool?) -> Bool` *(new)* | func | `AccessibilityAnnouncement.priority(danger:)` | Extends that enum; a sibling of it |

**Builds on.** `pvAnnounce` and `AccessibilityAnnouncement` unchanged; the `PVToast` shape (the kit speaks, no argument).

**Deletes.** `PVField.announcesError` and its init parameter; `SourceTypeLabelCheck.announces` and its four assignments; the `labelCheck.announces` expectations (three lines in two tests). The `announces: true` argument at:

| File | Line |
| --- | --- |
| `DesignSystem/Components/Callout/PVRetryCallout.swift` | 46 |
| `DesignSystem/Components/FormDialog/PVFormColumns.swift` | 26 |
| `DesignSystem/Recipes/UnpromoteConfirm/PVUnpromoteConfirm.swift` | 94 |
| `Features/EvidenceGraph/EvidenceGraphView.swift` | 258 |
| `Features/Conclusions/ConclusionPageSectionHost.swift` | 148 |
| `Features/MetadataBoard/MetadataBoardView.swift` (`PVErrorText`) | 340 |
| `Features/Promote/PromoteView.swift` | 84, 88, 91 |
| `Features/SourceTypes/SourceTypeCopyDialog.swift` | 50 |
| `Features/SourceTypes/SourceTypeSuggestedFields.swift` | 28 |
| `Features/SourceTypes/SourceTypePageHeader.swift` | 67 |
| `Features/SourceTypes/SourceTypesView.swift` | 51 |
| `Features/SourceTypes/SourceTypePageView.swift` | 209 |
| `Features/Sources/SourcesListView.swift` | 414 |
| `Features/Sources/SourceDateDialog.swift` | 52 (not 70: the info caption keeps it) |
| `Features/Sources/SourcePageView.swift` | 280 |
| `Features/Sources/IngestFileDropRow.swift` | 90 |
| `Features/Sources/SourceMoveDialog.swift` | 51 |

Paths are under `macos/App/`. Kept: `CitationMetadataSheet.swift:48`, `CitationComposerEvidenceColumn.swift:118`, `:277`, `CitationComposerAuthoringBox.swift:819` (D-7).

**Next adds.** S18-04, S18-08 and S18-13 show a danger callout with no argument. S18-36 reads `PVField`'s error for VoiceOver without a flag to thread.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A post where none was: the silent sites in §4 | `PVAnnounceModifier` | Shows nothing new; posts only on mount or a text change |
| A field error posted while typing | `PVErrorText` under `PVField` | Same text twice is not reposted; text → nil → text posts again (remount) |

### Scale

None — no write, list or loop changes. Posts per update are bounded by the errors on screen.

### Edges

- **Assumptions.** `pvAnnounce` posts on appear; a site that mounts its callout once per failure speaks once. `PVRetryCallout` remounts on `failureRevision` and still speaks per failure (unchanged, now through the default).
- **Neighbors.** Error lines that start speaking, each a failure or a typing error: `DateValueEditorForm.swift:153` and `NameValueEditorForm.swift:80`, `:225` (typing; also inside the composer), `PVInlineEdit.swift:151` (a failed save), `MetadataBoardView.swift:483` (a failed write), `SourcePageIdentityHeader.swift:296` (a failed type change), `EvidenceGraphView.swift:425` (a failed create), and every `PVField(error:)`. A danger callout speaks; a warning one (`noArtifactCallout`, Promote's conflict notes) does not; the neutral composer load failure does not. A danger callout present when a page opens on a failed read speaks on open, as `SourceTypesView`'s load error does today.
- **Two at once.** A save that shows a form callout and a field error in one update posts both at `.high`; VoiceOver may cut the first. Accepted: both stay reachable by navigation, and S18-36 makes the field's error part of its control.
- **Removed inputs / Real data / Untrusted size.** None — no data-driven rule.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Speech rule | `AccessibilityAnnouncement.speaks(danger:announces:)` | `AccessibilityAnnouncement.swift` | `announces ?? danger` |
| Callout | `PVCallout` | `PVCallout.swift` | Primary init: `self.announces = AccessibilityAnnouncement.speaks(danger: tone == .danger, announces: announces)`; the `EmptyView` init only changes its parameter to `Bool? = nil` and forwards it |
| Error line | `PVErrorText` | `PVErrorText.swift` | `announces: Bool = true`; `.pvAnnounce(…, priority: AccessibilityAnnouncement.priority(danger: true))` |
| Field | `PVField` | `PVField.swift` | `PVErrorText(error)` |

Sketch:

```swift
/// Whether a kit view speaks: what the site passed, else only a failure.
static func speaks(danger: Bool, announces: Bool?) -> Bool { announces ?? danger }
```

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The kit speaks**
Files: `AccessibilityAnnouncement.swift`, `PVCallout.swift`, `PVErrorText.swift`, `PVField.swift`, `PVRetryCallout.swift`, `PVFormColumns.swift`, `PVUnpromoteConfirm.swift`, `SourceTypeDraft.swift`, `SourceTypeLabelKeyFields.swift`, `AccessibilityAnnouncementTests.swift`, `SourceTypesModelTests.swift`, `SourceTypeCopyModelTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: D-1, D-2, D-3, D-4 as §6 macOS sketches; the kit and label-check rows of **Deletes**; rewrite the `PVCallout` struct comment and the `PVErrorText` init comment to say a danger callout and an error line speak unless `announces: false`, without the literal `announces: true`; reword `SourceTypeLabelCheck`'s comment to drop "announces"; add T-1.
Check: `scripts/check-pr.sh` passes; `rg -n "announcesError|labelCheck\.announces" macos` finds nothing.

**STEP-2 — The feature opt-ins go**
Files: the feature rows of **Deletes**; `SourceTypeFormatsSection.swift`.
Do: remove each listed `announces: true`; D-6.
Check: `rg -n '^[^/]*announces: true' macos/App --glob '!**/CitationComposer/**'` lists only `SourceDateDialog.swift:70`. `scripts/check-pr.sh` passes.

**STEP-3 — Docs and version**
Files: `macos/App/DesignSystem/README.md` (Callout, ErrorText and Field rows), `PVAnnounce.swift` comment, `.agents/skills/add-ui-component/SKILL.md` (the "Kit components announce themselves" line), `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`, `completed.md`, `deployment-plan.md` (map row), this plan.
Do: Callout row: "a danger callout speaks its title and message when it appears or changes; `announces:` overrides (`false` for a static explanation, `true` for another tone)"; `PVRetryCallout` "always announces" stays true. ErrorText row: "speaks the line unless `announces: false`". Field row: "its `error` shows as a `PVErrorText` and speaks when it appears or changes". The skill line: an error callout or error line speaks with no argument. Patch bump from the `VERSION` on `main` at the time (0.63.6 → 0.63.7 at the planning base) in all three places. Then the Definition of done.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence, ending in a period ("Speak danger callouts and error lines by default.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `AccessibilityAnnouncementTests` `failureSpeaksByDefault` *(new)* | `speaks(danger: true, announces: nil)` → true; `(true, false)` → false; `(false, nil)` → false; `(false, true)` → true | AC-1.1, AC-1.2, AC-1.3, D-1 |
| T-2 | Swift | `SourceTypesModelTests` `addingADuplicateUserKeySurfacesTheErrorUnderTheLabel`, `SourceTypeCopyModelTests` `duplicateKeyShowsUnderLabel` (edited) | Duplicate key → `labelCheck.error` is the duplicate-key message; no `announces` assertion | D-4 |

AC-2.1 is the `PVErrorText` default (code review) and manual step 2; AC-1.4, AC-2.2, AC-2.3 and AC-2.4 are the manual check. Must stay green: everything `scripts/check-pr.sh` runs; most at risk, `SourceTypesModelTests` and `SourceTypeCopyModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No file under macos/App/Features/CitationComposer changed (git diff --stat main)
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: `announcesError`, `labelCheck.announces`, `PVCallout(announces:)` and "passes `announces: true`" rg'd across `.agents/`, `.cursor/rules/`, `docs/*.md`, `macos/App/DesignSystem/README.md` and `L10n.swift` with no stale hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together), STEP-3
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: none; the kit README and add-ui-component per STEP-3
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

With VoiceOver on (⌘F5), on any project:

1. Properties → Create Property, label three spaces, Create: the label-required message is spoken (AC-1.4).
2. Sources → Add Source, Published date: Bounded, earliest Year `1880`, latest blank: "Add the latest bound, or choose Single." is spoken; fill the latest Year: it clears; empty it again: it speaks again (AC-2.2).
3. Source types → Add type, type `x`, delete it: the Label's error is spoken (AC-2.3).
4. Open a Source type whose citation format has a warning (type `{` in its format): the warning is not spoken on its own; VO-→ reaches it as a button (AC-2.4).
5. Promote with a stale proposal and Source type delete failure still speak once, as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A danger callout is a static explanation and now speaks on every open | The survey found none; manual check walks the main pages |
| Typing errors chatter | `pvAnnounce` skips repeated text; D-4 accepts the rest |

**Stop and report if:**

- A `PVCallout(tone: .danger …)` outside the composer is a static explanation present on load (not a failure): name it; it needs `announces: false` and a line in D-5.
- Removing an opt-in in **Deletes** changes when a site speaks (it relied on something other than mount or text change).
- A Swift test other than T-2 asserts on `announces` or `announcesError`.
- `PVRetryCallout` stops speaking a second failure after STEP-1.

## 12. Open questions

None.

## 13. PR

**Title:** S18-34 — Errors are spoken by default
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-34-errors-spoken-by-default.md`.
