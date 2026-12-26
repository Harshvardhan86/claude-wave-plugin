#!/usr/bin/env bash
# tests/cases/scorecard-001-no-ledger.sh
#
# No .wave/ledger.jsonl at all (and, separately, a 0-byte one): the
# scorecard prints a clear "nothing to score" message and exits 0 --
# deliverable (c)'s "exits 0 with a clear message when no ledger exists".
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"

rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

WV_PROJECT="$(mkproj)"
seed_state state/valid-full.json

run_cli scripts/wave-scorecard.sh
[ "$CLI_EXIT" = "0" ] || fail "exit: want 0, got $CLI_EXIT (stderr: $CLI_STDERR)"
case "$CLI_STDOUT" in
  *"no ledger"*) : ;;
  *) fail "stdout does not name the absent ledger: '$CLI_STDOUT'" ;;
esac
[ ! -f "$WV_PROJECT/.wave/scorecard.md" ] || fail "scorecard.md was written even though there is nothing to score"

# The 0-byte-ledger variant of the same claim.
: > "$WV_PROJECT/.wave/ledger.jsonl"
run_cli scripts/wave-scorecard.sh
[ "$CLI_EXIT" = "0" ] || fail "0-byte ledger exit: want 0, got $CLI_EXIT (stderr: $CLI_STDERR)"
case "$CLI_STDOUT" in
  *"no ledger"*) : ;;
  *) fail "0-byte ledger stdout does not name the absent ledger: '$CLI_STDOUT'" ;;
esac

# Rows are done and there is still no ledger (absent, then 0 bytes): agents did
# run, so "nothing has been dispatched" would be false. The message says what is
# missing and what follows from it.
jq '.phases.AC = {status: "done"} | .phases.DR = {status: "done"}' "$WV_PROJECT/.wave/state.json" > "$WV_PROJECT/state.new" \
  && cp "$WV_PROJECT/state.new" "$WV_PROJECT/.wave/state.json" || fail "not planted: the done rows"
[ "$(jq -r '.phases.AC.status' "$WV_PROJECT/.wave/state.json")" = done ] || fail "not planted: row AC is not done"
for kind in absent empty; do
  case "$kind" in
    absent) rm -f "$WV_PROJECT/.wave/ledger.jsonl" ;;
    empty) : > "$WV_PROJECT/.wave/ledger.jsonl" ;;
  esac
  run_cli scripts/wave-scorecard.sh
  [ "$CLI_EXIT" = "0" ] || fail "done rows, $kind ledger: exit: want 0, got $CLI_EXIT (stderr: $CLI_STDERR)"
  case "$CLI_STDOUT" in
    *"nothing has been dispatched"*) fail "done rows, $kind ledger: the message says nothing was dispatched: '$CLI_STDOUT'" ;;
  esac
  case "$CLI_STDOUT" in
    *"no ledger at "*"/.wave/ledger.jsonl"*"no spend is recorded"*) : ;;
    *) fail "done rows, $kind ledger: the message does not name the ledger and say that no spend is recorded: '$CLI_STDOUT'" ;;
  esac
done

exit $rc
