# Shared by scripts/lint.sh, test.sh, perf.sh and gate.sh: the --base argument,
# the logs directory, and the PASS/FAIL/SKIP lines. Sourced, not run.
#
# A script that sources this sets CHECKS_NAME (the word its last line starts
# with) and calls checks_args "$@" before any check.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

base=""
failed=()

# checks_args reads --base <ref> and leaves every other argument in rest.
checks_args() {
  rest=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --base) base="$2"; shift 2 ;;
      *) rest+=("$1"); shift ;;
    esac
  done
  if [[ -z "$base" ]]; then
    base="$(git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main 2>/dev/null || true)"
  fi
  # gate.sh hands its logs directory to the scripts it runs, so one run keeps one.
  logs="${CHECKS_LOGS:-$(mktemp -d "${TMPDIR:-/tmp}/checks.XXXXXX")}"
}

# Files changed against base, committed or not, that still exist.
changed() { git diff --name-only --diff-filter=ACMR "$base" -- "$@"; }

run() {
  local name="$1"; shift
  local start=$SECONDS
  if "$@" >"$logs/$name.log" 2>&1; then
    printf 'PASS  %-17s %4ss\n' "$name" $((SECONDS - start))
  else
    printf 'FAIL  %-17s %4ss\n' "$name" $((SECONDS - start))
    tail -n 40 "$logs/$name.log" | sed 's/^/      /'
    failed+=("$name")
  fi
}

skip() { printf 'SKIP  %-17s       %s\n' "$1" "$2"; }

on_mac() { [[ "$(uname -s)" == "Darwin" ]]; }

# checks_finish prints the last line and exits: "<name>: PASS" or
# "<name>: FAIL <checks>", with the logs directory.
checks_finish() {
  if [[ ${#failed[@]} -eq 0 ]]; then
    echo "$CHECKS_NAME: PASS${1:+ ($1)}  (logs: $logs)"
    exit 0
  fi
  echo "$CHECKS_NAME: FAIL  ${failed[*]}  (logs: $logs)"
  exit 1
}
