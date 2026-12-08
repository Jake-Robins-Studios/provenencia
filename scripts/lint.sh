#!/usr/bin/env bash
# The static checks: seconds, no test run, safe to run any time and beside
# anything else. The implementer runs it before it reports; gate.sh runs it
# first. Every check answers yes or no.
#
#   scripts/lint.sh [--base <ref>]
#
# --base  what the branch is compared against for "changed files"
#         (default: merge-base with origin/main)
#
# Checks, in order:
#   diff-check      git diff --check: whitespace errors and conflict markers
#   gofmt           gofmt -l on the Go files this branch changes
#   go-vet          go vet -tags fts5 ./api/... ./core/...: compiles every Go
#                   package and its tests
#   localizable     scripts/check-localizable-xcstrings.py
#   guidance-names  scripts/check-guidance-names.py: every code name and repo
#                   path a skill, Cursor rule or client doc cites still exists,
#                   every kit Components or Recipes folder has a DesignSystem
#                   README row, and every non-Swift file in a synchronized Xcode
#                   folder is a membership exception
#   plan-docs       scripts/check-plan-docs.py on the plans and open briefs this
#                   branch changes
#   patterns        scripts/check-patterns.py: no line this branch adds has the
#                   shape of a known review trap (SQL built from a value, a bare
#                   Text("…"), a hand-built IN list, …)
#
# Exit 0 only when every check passes; the last line is "lint: PASS".
set -uo pipefail
CHECKS_NAME=lint
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"
checks_args "$@"
if [[ ${#rest[@]} -gt 0 ]]; then
  [[ "${rest[0]}" == -h || "${rest[0]}" == --help ]] && { awk 'NR > 1 && /^set -uo pipefail/ { exit } NR > 1' "$0"; exit 0; }
  echo "lint: unknown argument ${rest[0]}" >&2; exit 2
fi

gofmt_changed() {
  local files bad
  files="$(changed '*.go')"
  [[ -z "$files" ]] && return 0
  # shellcheck disable=SC2086
  bad="$(gofmt -l $files)"
  [[ -z "$bad" ]] && return 0
  echo "gofmt would rewrite:"; echo "$bad"; return 1
}

plan_docs_changed() {
  local docs
  docs="$(changed 'docs/deployment-plan/*/prs/*.md' 'docs/deployment-plan/*/design/*.md' \
    | grep -v '/design/archive/' \
    | grep -E '/(S[0-9]+-[0-9]+|S[0-9]+-D[0-9]+)-[a-z0-9-]+\.md$' || true)"
  [[ -z "$docs" ]] && { echo "no plans or briefs changed"; return 0; }
  # shellcheck disable=SC2086
  python3 scripts/check-plan-docs.py $docs
}

run diff-check     git diff --check "$base"
run gofmt          gofmt_changed
run go-vet         env CGO_ENABLED=1 go vet -tags fts5 ./api/... ./core/...
run localizable    python3 scripts/check-localizable-xcstrings.py
run guidance-names python3 scripts/check-guidance-names.py
run plan-docs      plan_docs_changed
run patterns       python3 scripts/check-patterns.py --base "$base"
checks_finish
