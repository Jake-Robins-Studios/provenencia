# Review — S15-39 Metadata boards flag needed fields

Plan: [`S15-39-boards-flag-needed-fields.md`](S15-39-boards-flag-needed-fields.md) · Brief: [S15-D20](../design/archive/S15-D20-boards-flag-needed-fields.md)

## Planning answers (user, 2026-11-28)

- A needed field met elsewhere (inherited from the Source, or answered by a later option of its chain) draws the used mark with no dismiss.
- The flag shows on every board the engine emits it on, below the Source too.
- The agreed board reaches the implementer as Claude Design links.

## Round 1 — executability (verdict: Ready with changes)

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | Swift checks cannot run in a Linux container | Declined: `scripts/check-pr.sh` runs `xcode-test` on macOS only and fails it elsewhere ("needs macOS"); the implementer runs on a Mac, as for every Swift plan in this spike |
| X-2 | major | Needed + inherited + not met undefined | Fixed: D-3 reads an inherited value as met; Edges says why the engine sets `metElsewhere` then; T-2 row |
| X-3 | major | Mark case, hint argument and Platform importing a Feature type | Fixed: D-3 case label, D-5 `metadataNeededAlternatives(_ names: String)`, D-6 signatures, D-7 takes `CitationNeed?`; T-2, T-5 |
| X-4 | major | Unknown-level options, empty names, repeated names | Fixed: D-2 drops unknown-level options; D-6 `optionNames` skips empty and repeated names, the hint is drawn only when non-empty; T-5 row |
| X-5 | minor | Row layout left to the board | Fixed in part: § 6 macOS Label row (VStack, `mark:` default nil, inherited label stays hidden, Badge at rest and in edit); spacing waits for the board |
| X-6 | minor | Parity file edit only partly given | Fixed: D-8 names the exact clause and the decoded field |
| X-7 | nit | Fixture flags for T-3 | Fixed: T-3 builds with `suggested: true` |

## Round 1 — maintainability (verdict: Fits with changes)

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | D-3's alternative check copies the engine's met-elsewhere rule lossily (one head can head several chains; the wire flattens alternatives) | To user → the engine re-annotates drafts (user, 2026-11-28). New preparatory PR S15-74 in the map; D-3 now reads only `requirement` and `hasValue`; D-10 re-reads a draft board's requirements after each change; T-6, T-7 |
| M-2 | blocker | The rule on `MetadataBoardModel` makes S15-40 and S15-42 copy it | Fixed: D-3 is `CatalogCitationRequirement.mark(hasValue:)` in Platform, `CatalogMetadataEntry.citationMark` calls it; T-2 is a pure table |
| M-3 | minor | `CitationNeed` belongs in `CitationFormatVocabulary.swift` | Fixed: Codebase fit, STEP-1 |
| M-4 | minor | The mark's associated alternatives duplicate `requirement.alternatives` | Fixed: `CitationMark` is `.needed` / `.used`; the hint reads `entry.requirement?.alternatives` |
| M-5 | minor | The dismiss check sits in three places | Fixed: D-4 `CatalogMetadataEntry.isDismissible`; the rows take an optional `onDismiss` |
| M-6 | minor | `missingJoin`'s comments go false | Fixed: D-6 widens both comments |
| M-7 | minor | Decisions repeat the Design tables | Fixed: D-1, D-2, D-5, D-8 trimmed to the choice and point at Codebase fit, § 6 macOS and Deletes |
| M-8 | nit | Next adds leaves out S15-42 | Fixed: Next adds and the Out row name it |

**Brief.** NF-5's sheet clause stands: S15-74 makes it the engine's answer. The brief's **Depends on** names S15-74.

## Refresh (2026-11-29)

S15-74 landed (#1031) with `getDraftMetadataBoard(projectDir:parents:level:owner:metadata:)`. Current state, D-10, Reach, Scale and T-7 redone against it; planning base `0678ce7`; version 0.54.1 → 0.55.0. The refused-draft question S15-74's ship log (UX-1) left in Edges went to the user: show the refusal on its row at once (user, 2026-11-29) → D-12, AC-1.7.

## Round 2 — executability (verdict: Not ready → answered)

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | Edit mode sent parents with the owner, which `ListDraftWorkspace` refuses; `FakeStore.draftBoardKey` hides it | Fixed: `draftBoardAnnotator` sends parents only with no owner (Codebase fit); STEP-5 names each sheet's arguments; T-7 asserts `parents == []` in edit mode. FakeStore does not mirror the refusal (`.cursor/rules/swift-tests.mdc`) |
| X-2 | blocker | Where the model's re-read runs against `applySet`, `editingFieldID` and `savingFieldID` | Fixed by M-9's shape: the re-read is inside the host's writes, so `MetadataBoardModel` does not change |
| X-3 | blocker | T-8 cannot drive `PVHelpIcon`'s `@FocusState` | Fixed: T-8 dropped; AC-3.4 is manual check 7; the dot init shares the icon init's unchanged keyboard and card code (D-11) |
| X-4 | major | `help` is a resource; the tips are built strings | Fixed: D-11, `help: String` stored, the icon init resolves its resource; § 6 gives AC-1.2's assembled string |
| X-5 | major | Dot colour, frame, gutter against the 20pt inset, hidden inherited label, Xcode project step | Fixed: `PVStatusDot.Style` takes a token `Color`; D-11 a 20pt dot frame; § 6 Label column puts the dot in the existing `PVReorderHandle.width` inset and adds `nameHidden`; STEP-7 drops the project step (synchronized groups) |
| X-6 | major | Reply entries without a requirement, host entries absent from the reply, an Artifact create after its first Save | Fixed: D-10 (nil sets nil; absent keeps); Reach rows for Add field and `created`; the Artifact sheet's owner closure reads `created` |
| X-7 | minor | The board frames cannot be opened (Claude Design connector down) | Declined: the implementer runs on the user's Mac with the links (header **Board**); § 6 macOS carries the geometry the frames add |
| X-8 | minor | Map row still Blocked | Fixed: the map row reads Planned |
| X-9 | minor | T-7's Citation sheet, Strings types, STEP-4 size | Fixed: T-7 opens it through `requestEditMetadata()`; Strings says which are functions; STEP-4 split into STEP-4 (host) and STEP-5 (sheets) |

## Round 2 — maintainability (verdict: Fits with changes)

Round-1 answers checked and holding.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-9 | blocker | `refreshRequirements` is a second post-write hook with one real conformer, and D-12 a second path for a refused row value | Fixed (writer's call, see below): D-10 puts the re-read in `MetadataDraftHost`'s own `set`, `clear` and `dismissSuggestion`; D-12 undoes and rethrows a `set` refused for its own field, so `classifySetFailure` places it as on a live board. The user's outcome (the refusal shows on its row at once) holds, the Add row included |
| M-10 | blocker | The re-read closure built per context; S16-75 would add a third | Fixed: one `GenealogyStore.draftBoardAnnotator(projectDir:level:owner:parents:)`; `citationParents` dropped (the Citation sheet is edit only and sends no parents); Next adds names S16-75's one call |

## Writer's own calls

- M-9's shape: a refused value never enters a sheet's draft, as on the Source page; the user answered "show it on the row now", and this is that outcome by the host's existing path. Veto if the value should stay in the draft.
- The dot sits in the 20pt reorder-handle inset rather than the board's 24pt gutter, so no column moves (§ 6 macOS Label column).
- T-8 became a manual check line (AC-3.4) rather than an extracted test seam in `PVHelpIcon`.

## Verdict

Fits with changes — Ready with changes. Two rounds; every blocker Fixed; nothing open.

## Cost
Plan: 7,304 words at refresh, 7,693 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 2 | maintainability | opus | 126k |
| 2 | executability | sonnet | 147k |

## Board (agreed 2026-11-28)

The board replaced the brief's Badge and caption with status dots in the label gutter. Writer's check against the brief, answered by the user (2026-11-28):

| Point | User's answer | Where |
| --- | --- | --- |
| The dots explain themselves only on hover; the chain hint moved into the tooltip | Hidden from view is fine, but every tooltip must open from the keyboard: focusable, Space opens it | D-5, D-11 (`PVHelpIcon(dot:…)`), AC-3.4, T-8; new working rule "Board tooltips open from the keyboard", which also changes S15-73's ⓘ |
| Two needed looks (solid red, yellow ring) | Accepted | D-5 |
| The faded dot is about 2:1 | Use `textMuted` at full opacity; check at implementation | § 6 macOS, Risks |
| The tooltips say "required", VoiceOver "needed" | Use the recommended copy | § 6 Strings |
| The dots are drawn inline in the board | Put them in the kit | `PVStatusDot`, STEP-6 |
