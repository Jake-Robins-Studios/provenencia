#!/usr/bin/env bash
# The static checks: seconds, no test run, safe to run any time and beside
# anything else. The implementer runs it before it reports; gate.sh runs it
# first. Every check answers yes or no.
#
#   scripts/lint.sh [--base <ref>]   every check below
#   scripts/lint.sh vet              go vet alone, as CI runs it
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
#   region-entries  scripts/check-region-entries.py: every workspace destination
#                   marks its keyboard-region entry stops (pvRegionEntry) and
#                   every kit focus point applies pvRegionEntryPoint
#   review-routes   scripts/route-reviewers.py --check-folders: every folder
#                   with Go code under core/ and api/ is routed to a reviewer
#                   or listed as exempt
#
# Exit 0 only when every check passes; the last line is "lint: PASS".
set -uo pipefail
CHECKS_NAME=lint
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"

go_vet() { env "${go_env[@]}" go vet "${go_tags[@]}" ./api/... ./core/...; }

if [[ "${1-}" == vet ]]; then
  [[ $# -gt 1 ]] && { echo "lint: vet takes no arguments" >&2; exit 2; }
  go_vet; exit $?
fi
checks_args "$@"
checks_no_args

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
run go-vet         go_vet
run localizable    python3 scripts/check-localizable-xcstrings.py
run guidance-names python3 scripts/check-guidance-names.py
run plan-docs      plan_docs_changed
run patterns       python3 scripts/check-patterns.py --base "$base"
run region-entries python3 scripts/check-region-entries.py
run review-routes  python3 scripts/route-reviewers.py --check-folders
checks_finish
