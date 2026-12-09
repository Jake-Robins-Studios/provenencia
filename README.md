# Provenencia

Local-first genealogy software. Native macOS client over a shared Go core. Domain and stack notes live in [`docs/`](docs/). Mac UI patterns: [`docs/macos-client-patterns.md`](docs/macos-client-patterns.md). Product versioning: [`docs/versioning.md`](docs/versioning.md). Implementation milestones: [`docs/deployment-plan/`](docs/deployment-plan/). FFI protobuf: [`api/proto/README.md`](api/proto/README.md).

Agent skills live in [`.agents/skills/`](.agents/skills/), one folder per skill with a `SKILL.md`. Cursor reads that folder directly. `.claude/skills` is a symlink to it for Claude Code. Add new skills under `.agents/skills/` only. Claude Code subagents for the PR loop ([`ship-pr`](.agents/skills/ship-pr/SKILL.md), and its light version for small fixes, [`quick-pr`](.agents/skills/quick-pr/SKILL.md)) are in [`.claude/agents/`](.claude/agents/). Cursor rules stay in [`.cursor/rules/`](.cursor/rules/).

Before a PR leaves draft, `scripts/gate.sh` must print `gate: PASS`. It runs gofmt on changed Go files, go vet, go test, the Xcode unit tests with no Swift compiler warning (macOS only), the same suite in verify mode (`PROVENENCIA_GRAPH_VERIFY=1`, where a cache that differs from the catalog fails the write, and so does a write that adds or removes an audited row it does not record), the catalog and plan-doc checks, and a check that every code name a skill or Cursor rule cites still exists.

**Requires macOS 14 (Sonoma) or later** and **Go 1.27** or later (the Xcode project builds `libprovenencia.dylib` on compile).

## Run the Mac app

1. Install Xcode 16 or later (this repo was last built with Xcode 26) and Go 1.27+.
2. Open **[`macos/Provenencia.xcodeproj`](macos/Provenencia.xcodeproj)** (the file that ends in `.xcodeproj`). Do not open the `macos/App` folder; that is source, not the Xcode project. From Terminal: `open macos/Provenencia.xcodeproj`
3. Select the **Provenencia** scheme and **My Mac**.
4. Run (⌘R). The **Build Go core** phase runs [`scripts/build-macos-core.sh`](scripts/build-macos-core.sh) (it runs on every build and skips the Go build when the dylib is newer than `go.mod`, `go.sum`, the script, and every file under `api/` and `core/`). First launch asks whether you already have a project. Creating one writes `identity.json`, `active-project.json`, and `{Name}.provenencia` under Documents. Opening an existing folder lists contributors so you can keep the same ID (new Mac) or add a new one. A later launch skips the picker if that active project is still on disk.

From the command line:

```sh
xcodebuild -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' build
scripts/test.sh swift
```

The first `xcodebuild` resolves the SwiftProtobuf package from GitHub. `macos/Core/libprovenencia.dylib` is a local build artifact; do not commit it. You can still run `./scripts/build-macos-core.sh` from a terminal.

## Go core

The Go module is `github.com/Jake-Robins-Studios/provenencia`. It requires **Go 1.27** or later.

```sh
scripts/test.sh go
```

`scripts/test.sh go` runs `go test` with the tags and environment the suite needs; pass packages and flags after it (`scripts/test.sh go ./core/search -run TestMatchFields`). `scripts/test.sh swift` does the same for `xcodebuild test`.

Verify mode (`scripts/test.sh go --verify`) runs the same suite with `PROVENENCIA_GRAPH_VERIFY=1` added: every commit compares each loaded cache with the catalog and a mismatch fails the write; a write that adds or removes an audited row it did not return a change for fails too (budgets skip in it). `scripts/gate.sh` and CI run both.

`scripts/test.sh` sets `PROVENENCIA_NO_SYNC=1`, which stops fixture commits from waiting on the drive; without it the suite runs several times slower and some packages hit the 10-minute timeout. Never set it for the app.

PRs to `main` that are **not drafts** run this in GitHub Actions (`.github/workflows/go-test.yml`). They also lint `Localizable.xcstrings` (`.github/workflows/localizable.yml`). CI does not run the Swift tests: `scripts/gate.sh` (through `scripts/test.sh`) runs them on your Mac, and it must pass there before a PR merges.

Regenerate protobuf (needs `protoc`, `protoc-gen-go`, `protoc-gen-swift`):

```sh
./scripts/generate-proto.sh
```
