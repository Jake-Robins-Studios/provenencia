# Backup and sync foundations

Idea only, not roadmapped (user, 2026-12-14). It covers three possible features:

- **backup:** a copy of a project on another drive, a NAS or in the cloud
- **collaboration:** two researchers working on one project, each with a local copy kept in step through a server
- **a paid plan:** collaboration and cloud backup sold together

All three rest on the same foundations. [`multiple-windows-and-sync.md`](multiple-windows-and-sync.md) lists the sync problems that sit on the catalog side: conflicts, ref collisions, derived caches and format skew. This file covers storage, encryption and the server.

## Decisions so far (user, 2026-12-14)

- **Incremental backup is required.** Most of a project's bytes are files, and they rarely change.
- **No web version, on purpose.** Every merge, check and index runs on a desktop client. This contradicts [`application-stack.md`](../application-stack.md) §23 and the browser idea after it, and §20's "PostgreSQL" server. Fix those when this idea is pulled into a spike.
- **The server stores as little as possible and is completely end-to-end encrypted.** It never reads project data: no server-side merge, validation, search or hosted views.
- **Collaboration is a paid feature, and the paid plan probably includes cloud backup.** The two are one feature: a solo backup is a shared project with one member.

## Two foundations

Both features are built from the same two things:

1. **A complete change log that can be replayed.** Sealed change batches from the audit log (`audit_transactions`, `audit_changes`), plus a deterministic Go "apply this change set" function.
2. **A sealed object format** for anything that leaves the machine. It is written once to a remote where files are only ever added.

Backup ships the log and the objects to a remote. Collaboration does the same, adds a server that puts everyone's change batches in one order, and replays other members' batches.

## Storage format

**The live project stays plaintext**, as [`application-stack.md`](../application-stack.md) §12 already says. Encrypting the live database (SQLCipher) costs build complexity, key handling on every open, inspectability and the schema-hash check, only to protect a stolen disk without FileVault. Encrypt at the edge instead: anything written to a backup target or a server is sealed.

**Sealed objects** follow the restic/Borg/Kopia pattern:

```
plaintext object or catalog snapshot
  → zstd (skipped for media that is already compressed; the ingest allowlist knows the type)
  → AEAD encrypt (XChaCha20-Poly1305 or AES-256-GCM, random nonce, versioned header)
  → stored under HMAC-SHA256(project_key, plaintext_hash)
```

- **Compress before encrypting.** Encrypted bytes don't compress. The catalog is mostly text (about 3–5× smaller); scans barely shrink.
- **Use a keyed name, not the plain SHA-256.** The hash of a well-known record image would show that you hold it. The keyed name keeps deduplication within a project and leaks nothing. Deduplication across users is impossible under E2EE, and that is accepted.
- **Files are written once and never overwritten or locked.** That makes iCloud, Dropbox, SMB and S3 safe as *backup targets*, while §12 still refuses them as the live copy.
- **Consistent catalog snapshot:** `VACUUM INTO` or the SQLite backup API inside `catalogsession`, so a backup does not need the project closed.
- **Derived data is never sealed:** `derivatives/`, the FTS index, the graph cache and the match index are rebuilt on the receiving side.

**Keys use envelope encryption.** Each project has one random data key, wrapped separately for each way of unlocking it:

- a passphrase (Argon2id)
- the macOS Keychain, for automatic backups
- a printed recovery key
- each collaborator's public key (X25519, as in `age`)

Changing a passphrase or adding a member re-wraps 32 bytes instead of re-encrypting gigabytes. Go libraries that fit: `golang.org/x/crypto` (chacha20poly1305, argon2), `filippo.io/age`, `klauspost/compress/zstd`.

**Losing the key means losing decades of research.** There is no key escrow, because escrow breaks the E2EE promise. The safeguards are:

- a recovery key shown at setup, which the user must confirm they saved
- device approval: any of the user's devices, or a collaborator, re-wraps the key for a new Mac
- plain wording that losing every device and the recovery key loses the cloud copy

## Incremental backup

- **Files:** list the project's hashes, read the remote's encrypted index, and seal and upload only what is missing. A run with no new files costs one small index read.
- **Catalog:** a sealed full snapshot now and then, plus sealed change batches in between. Restoring replays the batches onto the latest snapshot, which also gives restore to any revision. The batches are the same format sync uses. Until the log is complete, a whole-catalog snapshot on each run is an acceptable start.
- **Pruning:** a retention rule for old snapshots, and for files no row references any more.
- **Verification:** each run decrypts and checks a random sample of the remote, so a broken backup shows before it is needed.

## Remotes

One `Remote` interface with three operations: put-if-absent, list and get. Implementations, in rough order:

| Remote | Plan |
|---|---|
| Local drive or NAS folder | free |
| The user's own S3 / B2 / R2 bucket | free |
| Hosted remote (sealed files, snapshots, change batches) | paid |
| Hosted sequencer (orders change batches between members) | paid, collaboration |

The free tiers run the same engine paying users rely on, so they test it.

## The server

**It stores only:**

- sealed files, snapshots, and the change batches since the last snapshot
- members' public keys and wrapped project keys
- billing: an account linked to a subscription and to random project ids. The email stays with the payment provider where possible, and nothing on the server names a project or a person in it.

**It still sees metadata:** who is in a project, when they sync and how large the batches are. Random member ids and padded batch sizes reduce this but cannot remove it.

**Authentication** is a signature from the device key: no passwords. An invite is a link the user sends themselves, with the key material in the URL fragment, so the server never sees it.

**Ordering.** The server assigns each sealed change batch a sequence number. Each client replays its pending local batches on top of that order (the Replicache/Linear model). Simple field edits are last-writer-wins. Structural clashes (a delete against a new link, `deleteimpact` refusals, `UNIQUE` refs) become visible research conflicts, as conflicting Interpretations already are.

- **Generic CRDTs (Automerge, Yjs, cr-sqlite) were considered and set aside.** The catalog's invariants mean two valid histories can merge into an invalid state.
- **Serverless per-device logs merged by clock order were considered and set aside.** A collaborator offline for a week would insert changes into the past, forcing every client to rewind and replay, with conflicts showing up in old history.

## Paid-plan questions

- **Who pays:** most likely the project owner pays (their storage quota) and invited collaborators join free. That decides whether quota is per account or per project.
- **Pricing:** storage drives cost, so quotas or tiers.
- **A lapsed subscription:** every member's Mac still holds the full project. A read-only window allows restore and download, then the server copy is deleted. Collaboration falls back to working solo.
- **The App Store:** a Mac App Store build must sell subscriptions through Apple's in-app purchase; a Developer ID build can use Stripe or similar. Decide before building the account flow.

## Groundwork, in order

1. **Every write goes through the audit log**, including seeding and open-time repairs, plus an "apply this change set" function. `rowchange`'s verify mode already checks recorded changes against the rows a write touched.
2. **Device id and a hybrid logical clock (HLC) on `audit_transactions`.** `revision` becomes local display order.
3. **The sealed-object codec and key hierarchy.**
4. **The `Remote` interface and local-folder backup.** This ships alone, as a free feature.
5. **The S3/B2 remote.**
6. **The hosted remote, accounts and billing** (paid backup).
7. **The sequencer and merge** (paid collaboration).

Steps 4–5 deliver value early and test the format and keys before any server exists.

## Retrofit notes (2026-12-14)

None of the audit-log changes are urgent. Sync and backup start each project from a snapshot taken when the feature is switched on. History before that point needs only to stay readable for the History view, never replayed.

- **Device id and clock:** free to backfill. Existing history came from one device, and `revision` order is the causal order.
- **Writes missing from the log:** the starting snapshot covers them.
- **A `format_version` column on `audit_transactions`** (from `user_version`, filled by `audit.Record`): the one value that cannot be backfilled exactly. It is optional, because migrations already rewrite old history into current names (as `000035` did), and peers on different versions are refused or translated at sync time.
- **A pre-migration copy** (`VACUUM INTO provenencia.pre-<version>.sqlite` before `migrate` applies a step, keeping the last few) would protect real users from a bad migration. It is also the first piece of the snapshot primitive. The user backs up the dogfood project by hand for now.
