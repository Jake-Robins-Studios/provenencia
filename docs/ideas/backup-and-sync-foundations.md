# Backup and sync foundations

Idea only, not roadmapped (user, 2026-12-14). It covers three possible features:

- **backup:** a copy of a project on another drive, a NAS or in the cloud
- **collaboration:** two researchers working on one project, each with a local copy kept in step through a server
- **a paid plan:** collaboration and cloud backup sold together

All three rest on the same foundations. This file also holds what `application-stack.md` used to say about cloud accounts, authorization, the sync server, cloud media, lazy file sync and the web; that doc's §17 now keeps only the rules that constrain today's code. [`multiple-windows-and-sync.md`](multiple-windows-and-sync.md) lists the sync problems on the catalog side: conflicts, ref collisions, derived caches and format skew.

## Decisions so far (user, 2026-12-14)

- **Incremental backup is required.** Most of a project's bytes are files, and they rarely change.
- **No web version, on purpose.** Every client is a native desktop app with the Go core. Every merge, check and index runs on a client. (The old stack doc's "Web Application Path" and "Local-First Web" sections are dropped.)
- **The server stores as little as possible and is completely end-to-end encrypted.** It never reads project data: no server-side merge, validation, search or hosted views.
- **Collaboration is a paid feature, and the paid plan probably includes cloud backup.** The two are one feature: a solo backup is a shared project with one member.
- **The server's own database is for the business, not the research:** user accounts, payments and the entitlements they drive (the old stack doc's "PostgreSQL" meant this).

## Principles carried over

- **Local data stays canonical.** Each client keeps a complete local project and works offline. The cloud coordinates replication; it is never the only or the authoritative copy, and research survives the service shutting down.
- **Accounts extend the local User.** An account answers "who is making this network request"; the User UUID answers "who authored this research" ([`user-identity-model.md`](../user-identity-model.md)). An account maps onto an existing `users.id` and never replaces it, so audit attribution means the same with or without the cloud.
- **The catalog stores logical references only.** File ids and checksums, never provider URLs or object keys. The sync layer maps a File to its sealed object's name.
- **The server is written in Go** and shares packages with the client for the sync protocol, the sealed-object format and signature checks. It shares no domain logic, because it never sees domain data.

## Two foundations

Both features are built from the same two things:

1. **A complete change log that can be replayed.** Sealed change batches from the audit log (`audit_transactions`, `audit_changes`), plus a deterministic Go "apply this change set" function.
2. **A sealed object format** for anything that leaves the machine. It is written once to a remote where files are only ever added.

Backup ships the log and the objects to a remote. Collaboration does the same, adds a server that puts everyone's change batches in one order, and replays other members' batches.

## Storage format

**The live project stays plaintext**, as [`application-stack.md`](../application-stack.md) §12 says. Encrypting the live database (SQLCipher, or the "locked projects" idea that doc once parked) costs build complexity, key handling on every open, inspectability and the schema-hash check, only to protect a stolen disk without FileVault. Encrypt at the edge instead: anything written to a backup target or a server is sealed.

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
- **Derived data:** search, graph and match indexes are never sealed; the receiving side rebuilds them. Thumbnails are left out of backups, but collaboration may seal and send them so a member can browse before fetching originals (see lazy files, below).

**Keys use envelope encryption.** Each project has one random data key, wrapped separately for each way of unlocking it:

- a passphrase (Argon2id)
- the macOS Keychain, for automatic backups
- a printed recovery key
- each collaborator's public key (X25519, as in `age`)

Changing a passphrase or adding a member re-wraps 32 bytes instead of re-encrypting gigabytes. Go libraries that fit: `golang.org/x/crypto` (chacha20poly1305, argon2), `filippo.io/age`, `klauspost/compress/zstd`. Private keys live in the install's Keychain, never in the project directory ([`user-identity-model.md`](../user-identity-model.md) already rules that out).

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

## Lazy files in collaboration

A shared project can hold many gigabytes of scans, and a new member should not have to download them all first.

- Catalog changes (Artifact and File rows, names, checksums, media types) arrive first, with sealed thumbnails where they exist.
- A full-size File is fetched and decrypted when it is opened, then kept in the local `objects/`.
- A row can therefore arrive before its file. The app shows the File as "not downloaded yet", not as damaged.

## The server

**It stores only:**

- **research data, all sealed:** files, snapshots, the change batches since the last snapshot
- **keys:** members' public keys and wrapped project keys
- **business data:** accounts, payments and entitlements, in an ordinary relational database (likely PostgreSQL). An account links to a subscription and to random project ids. The email stays with the payment provider where possible, and nothing on the server names a project or a person in it.

**It still sees metadata:** who is in a project, when they sync and how large the batches are. Random member ids and padded batch sizes reduce this but cannot remove it.

**Authentication** is a signature from the device key: no passwords. An invite is a link the user sends themselves, with the key material in the URL fragment, so the server never sees it.

**Entitlements.** The account database decides what an account may do: hosted backup, collaboration, storage quota. The server enforces them at the transport level, by refusing an upload over quota or an append from an account without a collaboration plan. The client shows the plan's state; it never needs the server to read project data to do so.

**Roles.** Membership is `project_id`, `account_id`, `user_id` and a role (owner, editor, viewer). The server enforces who may read the project's blobs and who may append batches. A viewer holds the key, so the server cannot stop them editing their local copy, only from sending it. Each batch is signed by its author's device key, and clients reject a batch whose author is not an editor in the owner-signed member list, so a server bug or breach cannot slip in edits either.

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
6. **The hosted remote, accounts, payments and entitlements** (paid backup).
7. **The sequencer, roles and merge** (paid collaboration).

Steps 4–5 deliver value early and test the format and keys before any server exists.

## Retrofit notes (2026-12-14)

None of the audit-log changes are urgent. Sync and backup start each project from a snapshot taken when the feature is switched on. History before that point needs only to stay readable for the History view, never replayed.

- **Device id and clock:** free to backfill. Existing history came from one device, and `revision` order is the causal order.
- **Writes missing from the log:** the starting snapshot covers them.
- **A `format_version` column on `audit_transactions`** (from `user_version`, filled by `audit.Record`): the one value that cannot be backfilled exactly. It is optional, because migrations already rewrite old history into current names (as `000035` did), and peers on different versions are refused or translated at sync time.
- **A pre-migration copy** (`VACUUM INTO provenencia.pre-<version>.sqlite` before `migrate` applies a step, keeping the last few) would protect real users from a bad migration. It is also the first piece of the snapshot primitive. The user backs up the dogfood project by hand for now.
