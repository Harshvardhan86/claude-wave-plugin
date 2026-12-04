#!/usr/bin/env bash
# tests/cases/docs-031-contracts.sh -- the 0.3.1 wording contracts, one table.
#
# The table lives in tests/lib/contracts031.py: one row per contract and target
# file, each naming the section the text must sit in, the contract's title and
# its operative sentences, and any replaced sentence that must be gone. The
# reader folds line breaks, the pipeline tree's margin and bold markers into
# single spaces, reads only the named section, and names the failing row.
#
# Two parts:
#   1. self-proof: on an in-memory tree built from the table itself, the reader
#      passes whole, fails (naming the row and the sentence) when any single
#      sentence is removed, fails when a row's text sits in another section,
#      and fails when a replaced sentence is put back. A reader that cannot
#      fail would make part 2 meaningless.
#   2. the real tree: every row holds.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

lib="$WV_REPO_ROOT/tests/lib/contracts031.py"
command -v python3 >/dev/null 2>&1 || { fail "python3 is not on PATH"; printf 'RAN docs-031 %s decision=deny\n' "$name" >> "$log"; exit 1; }
[ -f "$lib" ] || { fail "$lib does not exist"; printf 'RAN docs-031 %s decision=deny\n' "$name" >> "$log"; exit 1; }

proof="$(python3 -I "$lib" selfproof "$WV_REPO_ROOT" 2>&1)"
prc=$?
if [ "$prc" -ne 0 ]; then
  fail "the contract reader is vacuous or broken (self-proof): $proof"
fi

out="$(python3 -I "$lib" check "$WV_REPO_ROOT" 2>&1)"
crc=$?
if [ "$crc" -ne 0 ]; then
  while IFS= read -r line; do
    case "$line" in
      ROW\ *) fail "$line" ;;
    esac
  done <<< "$out"
  fail "$(printf '%s' "$out" | tail -1)"
fi

printf 'RAN docs-031 %s decision=%s\n' "$name" "$([ "$rc" = 0 ] && echo allow || echo deny)" >> "$log"
exit $rc
