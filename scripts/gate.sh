#!/usr/bin/env bash
# The gate a PR is handed over on: lint.sh, then perf.sh when the branch could
# move a time budget, then test.sh. Every check answers yes or no. perf.sh runs
# before the test suites so it starts on an idle Mac: right after the Xcode
# suite, its winding-down processes kept CPU use over perf.sh's limit.
#
#   scripts/gate.sh [--base <ref>] [--no-perf]
#
# --base     what the branch is compared against (default: merge-base with
#            origin/main)
# --no-perf  skip perf.sh. The ship-pr orchestrator runs this inside the loop,
#            beside the reviewers; it prints "gate: PASS (no perf)", which does
#            not stand in for the full run before hand-off.
#
# Who runs what (.agents/skills/ship-pr, quick-pr, implement-pr):
#   implementer   lint.sh, and test.sh for targeted and per-package runs
#   reviewer      test.sh go, targeted only
#   orchestrator  gate.sh --no-perf in the loop; gate.sh once before hand-off
#   CI            lint.sh vet and test.sh go, on non-draft PRs; no Xcode, no perf
# The Xcode tests and the time budgets run only on the user's Mac, so a full
# gate.sh must print "gate: PASS" there before merge.
#
# perf.sh decides which of its steps the branch could move, and prints a SKIP
# line for each it leaves out (see perf.sh --help).
# Every script's logs land in one directory, named on the last line.
set -uo pipefail
CHECKS_NAME=gate
# shellcheck source=lib/checks.sh
source "$(dirname "$0")/lib/checks.sh"
checks_args "$@"
no_perf=0
for arg in ${rest[@]+"${rest[@]}"}; do
  case "$arg" in
    --no-perf) no_perf=1 ;;
    --quick) echo "gate: --quick is now --no-perf (see $0 --help)" >&2; exit 2 ;;
    *) echo "gate: unknown argument $arg (--base <ref>, --no-perf; see $0 --help)" >&2; exit 2 ;;
  esac
done
export CHECKS_LOGS="$logs"

echo "gate: against $(git rev-parse --short "$base")"
scripts/lint.sh --base "$base" || failed+=(lint)
if [[ $no_perf -eq 1 ]]; then
  skip perf "--no-perf"
else
  scripts/perf.sh --base "$base" || failed+=(perf)
fi
scripts/test.sh --base "$base" || failed+=(test)
if [[ $no_perf -eq 1 ]]; then checks_finish "no perf"; else checks_finish; fi
