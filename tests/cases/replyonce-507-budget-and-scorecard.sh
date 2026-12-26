#!/usr/bin/env bash
# tests/cases/replyonce-507-budget-and-scorecard.sh
#
# From the transcript to the budget decision, through the two real hooks: the
# stop hook ledgers an agent whose replies are carried on several lines each,
# then a dispatch of the same phase reads that ledger. TDE-GREEN's budget is
# 3000 output tokens. Counted once per reply the agent spent 2600, so the
# dispatch is neither warned nor denied; counted once per line it spent 7800
# (three lines a reply: a deny) or 5200 (two lines a reply: a warning). The
# scorecard shows the same 2600.
set -u
source "$(dirname "$0")/../lib/assert.sh"
source "$(dirname "$0")/../lib/stop.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }
printf 'RAN subagent-stop.sh %s decision=multi\n' "$name" >> "$log"

drive() {
  # drive <label> <transcript fixture>
  local label="$1" fx="$2"
  local st="$WV_RUN_TMP/$name-$label-state.json"
  local stp="$WV_RUN_TMP/$name-$label-stop.json" pre="$WV_RUN_TMP/$name-$label-pre.json"
  WV_PROJECT=""
  jq --argjson a "$(stop_active TDE-GREEN executor sonnet)" '.active = {a1: $a}' \
    "$WV_TESTS_DIR/fixtures/state/p2-red.json" > "$st" || { fail "$label: state"; return 1; }
  stop_case "$stp" "$(printf '.seed.state = "%s" | .seed.transcripts = {".wave/tr/a1.jsonl": "transcripts/%s"} | .stdin.agent_transcript_path = ".wave/tr/a1.jsonl"' "$st" "$fx")" || return 1
  run_hook subagent-stop.sh "$stp" || { fail "$label: stop: $WV_LAST_STDERR"; return 1; }
  local line
  line="$(tail -n 1 "$WV_PROJECT/.wave/ledger.jsonl" 2>/dev/null)"
  printf '%s' "$line" | jq -e '.phase == "TDE-GREEN" and .output == 2600 and .turns == 2' >/dev/null 2>&1 || \
    fail "$label: the ledger line must read output 2600, turns 2; got $line"

  jq -n '{script: "pre-agent.sh", seed: {}, expect: {}, stdin: {
      session_id: "1a2b0599-4617-4e73-a9c0-2bef462b2626",
      transcript_path: "/tmp/wave-plugin-tests/transcript.jsonl", cwd: ".",
      prompt_id: "c1f033ea-e4ee-4474-88ec-3913700ae39d",
      permission_mode: "bypassPermissions", hook_event_name: "PreToolUse",
      tool_name: "Agent", tool_use_id: "toolu_01RXAwe6jcU5LBKHd9geD6sE",
      tool_input: {description: "[W:1 P:TDE-GREEN R:executor] make the tests pass",
        prompt: "Do the thing.", subagent_type: "general-purpose", model: "sonnet"}}}' > "$pre"
  run_hook pre-agent.sh "$pre" || { fail "$label: dispatch: $WV_LAST_STDERR"; return 1; }
  case "$WV_LAST_STDOUT" in
    *W-BUDGET*) fail "$label: a phase within budget must not be warned or denied; got $WV_LAST_STDOUT" ;;
  esac

  run_cli scripts/wave-scorecard.sh
  [ "$CLI_EXIT" = "0" ] || fail "$label: scorecard exit $CLI_EXIT (stderr: $CLI_STDERR)"
  printf '%s\n' "$CLI_STDOUT" | command grep -qE '^\| TDE-GREEN \| executor \| [^|]* \| 2600 \| 3000 \|' || \
    fail "$label: the scorecard row must show 2600 of 3000; got $(printf '%s\n' "$CLI_STDOUT" | command grep -F '| TDE-GREEN |')"
  return 0
}

drive three-lines-a-reply multi-line-budget-x3.jsonl
drive two-lines-a-reply multi-line-budget-x2.jsonl

exit $rc
