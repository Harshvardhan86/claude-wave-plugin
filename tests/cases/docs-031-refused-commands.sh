#!/usr/bin/env bash
# tests/cases/docs-031-refused-commands.sh -- no 0.3.1 contract tells the
# orchestrator to run a command that rule W-BASH refuses.
#
# Every command found in the contracts (each backtick span and each fenced-block
# line, taken both from the table's own sentences and from the sections of the
# real tree) is driven through scripts/hooks/pre-bash.sh as a main-session call
# in an active wave. The check is proven able to fire and able to stay quiet:
# one planted `npm test` must be refused, and one prose line that merely starts
# with "make sure" (which the runner filter would match as the command `make`)
# must never be extracted as a command at all.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

lib="$WV_REPO_ROOT/tests/lib/contracts031.py"
command -v python3 >/dev/null 2>&1 || { fail "python3 is not on PATH"; exit 1; }

WV_PROJECT="$(mkproj)"
seed_state state/valid-full.json
mkdir -p "$WV_PROJECT/.wave"

drive() {
  local cmd="$1" stdin errf
  stdin="$(jq -nc --arg c "$cmd" '{hook_event_name:"PreToolUse", tool_name:"Bash", tool_input:{command:$c}}')"
  errf="$(mktemp "$WV_RUN_TMP/$name.stderr.XXXXXX")"
  WV_LAST_STDOUT="$(cd "$WV_PROJECT" && printf '%s' "$stdin" | bash "$WV_REPO_ROOT/scripts/hooks/pre-bash.sh" 2>"$errf")"
  WV_LAST_EXIT=$?
  WV_LAST_STDERR="$(cat "$errf")"
  rm -f "$errf"
}
refused() {
  case "$WV_LAST_STDOUT" in *'"permissionDecision":"deny"'*'W-BASH'*) return 0 ;; esac
  return 1
}

# Prove the check can fire and can stay quiet. A planted text holds one command
# that W-BASH refuses and one prose line that merely starts with "make sure":
# the extraction must hand over the command and never the prose, and the hook
# must refuse the command.
planted="$(python3 -I "$lib" plant "$WV_REPO_ROOT")"
case "$planted" in
  *'"cmd": "npm test"'*) : ;;
  *) fail "planted text: the extraction did not return the planted command (got: $planted)" ;;
esac
case "$planted" in
  *'make sure'*) fail "planted text: the extraction returned a prose line as a command (got: $planted)" ;;
esac
# Text added to a real file must be found by the real-tree path too. The
# reference is the unmodified working files, so no git history is needed.
planted_real="$(python3 -I "$lib" plantreal "$WV_REPO_ROOT")"
case "$planted_real" in
  *'"src": "text:deferral-check.orchestrator", "cmd": "npm test"'*) : ;;
  *) fail "planted text appended to a real file was not found by the real-tree extraction (got: $(printf '%s' "$planted_real" | command grep -c 'npm test') hits)" ;;
esac
drive 'npm test'
refused || fail "planted refusal: 'npm test' was not refused by pre-bash.sh (stdout: $WV_LAST_STDOUT)"
drive 'ls -la'
[ -z "$WV_LAST_STDOUT" ] || fail "planted pass: 'ls -la' was not silent (stdout: $WV_LAST_STDOUT)"

n=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  cmd="$(printf '%s' "$line" | jq -r '.cmd')"
  src="$(printf '%s' "$line" | jq -r '.src')"
  drive "$cmd"
  n=$((n + 1))
  if refused; then
    fail "contract text ($src) tells the orchestrator to run a refused command: $cmd"
  fi
done < <(python3 -I "$lib" spans "$WV_REPO_ROOT")

# Without this count, a table that yields no commands would let the loop pass empty.
[ "$n" -ge 5 ] || fail "only $n command spans were found in the contracts; the extraction is broken"

printf 'RAN pre-bash.sh %s decision=multi spans=%s\n' "$name" "$n" >> "$log"
exit $rc
