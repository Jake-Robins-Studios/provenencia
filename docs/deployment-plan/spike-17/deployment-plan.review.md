# Review — Spike 17 PR map

**Verdict:** Fits with changes, answered.
**Rounds:** 1. **Reviewers:** maintainability (pr-reviewer, map review).

## To user

- **Two preparatory PRs added: S17-16 and S17-17.** The writer recommends them; the reviewer found the registry and title work too big for S17-01 and S17-02 alone. They are behavior-preserving and follow the user's standing preference for rules over per-kind branches.

## Writer's own calls

- `organization_membership` and `organization_participation` as type keys, because "membership" already names Identity Claim membership.
- `membership_role` as its own term property.
- Bridge colors: membership borrows the organization's, organization participation the event's.
- Organizations match on name and type only.
- Affiliations draws from the person detail read, with no query key of its own (K-10, option one).
- Scale: 2,000 organizations in a catalog (K-8).

## Round 1

### K-1 · blocker · About 20 Swift switches on `EvidencePrimaryKind` are left out of S17-02

The switches are the Promote, open-handle and Unpromote strings in `L10n`, `EvidenceGraphModel`'s titles, tools, hints and labels, search hit presentation, `CatalogSearchKind`, `GoStore`'s summary mapping, and `PromoteView`'s hand-listed sections. Organization PRs would each add a fourth case.

**Answer:** Fixed. There is a new preparatory PR, S17-17 (App kind descriptors): one Swift descriptor per kind holding its copy, mark, Promote section and search presentation, and Promote's sections iterate them in `PaletteSort` order. S17-02 keeps colors only. S17-04 depends on S17-17 and adds one organization entry.

### K-2 · blocker · There is no single title rule for S17-15 to read

"Name, else label, else ref" is written once per kind in Swift and Go, and Promote has an ad-hoc copy without the label. `macos-client-patterns.md` gives the choice of rule to Go.

**Answer:** Fixed. New preparatory PR S17-16 (Engine-owned title rule). The kind registry declares each kind's title Property. The engine sends a summary's title source and Promote's "titled by its ref" flag, and the Swift displays and Go copies read the one rule. S17-08 registers organization instead of adding a title display. S17-15 reads the flag. New working rule "The engine owns the title rule".

### K-3 · blocker · "PrimaryKinds read RoleRoot" would create an import cycle

**Answer:** Fixed. `PrimaryKinds` stays the declared list in `vocabkey`, guarded by the existing parity tests, and `IsPrimaryKind` reads it. S17-04 adds `Organization` as one line. `attachSummary` joins S17-01's scope.

### K-4 · major · Color tokens cross the boundary with no parity test; `macos-client.mdc` teaches the closed enum

**Answer:** Fixed. S17-02 adds a subject color tokens row to `swift_vocabulary_test.go` and updates `.cursor/rules/macos-client.mdc`. S17-17 updates it for the enum.

### K-5 · major · The membership window needs one owner that reuses the existing life dating

**Answer:** Fixed. The working rule and S17-12 name one window function in `persondetail`: `DatingOf`, with sides closed from `conclusionsummaries.lifeDating`, tested with `Window.Overlaps`. S17-13 calls it.

### K-6 · major · Working labels should use the existing `CreateInput.Label` slot and one normalization

**Answer:** Fixed. `SetLabel` is shaped like `SetPreferredLikeness` and shares `InsertTx`'s trim. Promote uses `CreateInput.Label` for a new handle and `SetLabel` for an existing one. `working-labels.md` is corrected.

### K-7 · minor · S17-06 sweep: seed copy that names census

**Answer:** Fixed. S17-06 names the `event_type` and `start_date` descriptions and drops the claim about an `L10n` entry.

### K-8 · minor · The Scale line omits the organization count

**Answer:** Fixed. Scale adds 2,000 organizations. S17-09 and S17-10 state their size at it.

### K-9 · minor · S17-04 adds hops nothing reads, with names off the pattern

**Answer:** Fixed. `OrganizationsOfMember` moves to S17-11. `EventsOfOrganization` moves to S17-12 and `MembersOfOrganization` to S17-13.

### K-10 · minor · S17-11 leaves the read shape undecided

**Answer:** Fixed. Affiliations is a new `ConclusionPageSection` case drawn from the person detail read, with no query key of its own. This is written as a working rule.

## Map review: S17-21 (2026-12-06)

Fresh maintainability reviewer on the edit that adds S17-21 (Affiliations by organization; Households block).

### K-11 · major · The unknown-block fallback hides a key mismatch

**Answer:** Fixed. The block is a proto enum, `AffiliationBlock`, mapped exhaustively in Swift; UNSPECIFIED fails a parity test. No fallback block.

### K-12 · minor · Where grouping and block assignment live

**Answer:** Fixed. A `persondetail` function beside the registry groups and assigns blocks; the handler only maps.

### K-13 · minor · Co-members have no level once rows group

**Answer:** Fixed. S17-21 fixes the wire shape (row with repeated memberships); co-members attach to the organization row, over any of the person's windows in it.

### K-14 · minor · "S17-11: the row has the slot" was false

**Answer:** Fixed. S17-13 adds the optional co-members field.

### K-15 · minor · Docs and skill S17-21 makes false

**Answer:** Fixed. S17-21 names `macos-client-patterns.md`, `add-workspace-location` and `organizations.md`; `organizations.md` is updated now.

### K-16 · minor · S17-12's plan put the type registry in S17-13

**Answer:** Fixed in its Not-this-PR table. Nothing else in S17-12 goes stale: it reads the Go `Affiliations` walk, which S17-21 leaves per membership.

## Cost

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | pr-reviewer | 131k |
| Map review S17-21 | maintainability | pr-reviewer | 55k |
