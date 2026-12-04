#!/usr/bin/env bash
# tests/cases/docs-031-dispatch-tag.sh -- the "reproduce before you answer"
# guidance must name the dispatch tag its investigation uses in a full wave and
# in a demo wave, and a real pre-agent.sh / post-agent.sh / subagent-stop.sh run
# with each tag must leave that wave alone.
#
# The reproduction is dispatched, so during an active wave it needs a tag
# (an untagged dispatch is denied). Whatever tag the guidance names, its stop
# must not mark a phase done, must not be blocked for a missing artifact, and
# must not close the wave: the only phase that may change is an `anytime` row,
# which never counts toward closing.
#
# Steps: 1. read both tags from the paragraph that starts with the contract's
# title in skills/wave-orchestrator/SKILL.md (the one after "In a full wave", the
# one after "In a demo wave"); 2. the dispatch is allowed by
# pre-agent.sh in a wave whose earlier phases are done; 3. post-agent.sh records
# it; 4. subagent-stop.sh for it does not block, closes nothing and changes no
# other phase.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/stop.sh
source "$(dirname "$0")/../lib/stop.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }
printf 'RAN docs-031 %s decision=multi\n' "$name" >> "$log"

skill="${WV_031_ORCH_SKILL:-$WV_REPO_ROOT/skills/wave-orchestrator/SKILL.md}"
para="$(awk '/Reproduce before you answer/ {p=1} p && /^[[:space:]]*$/ {exit} p {print}' "$skill")"
if [ -z "$para" ]; then
  fail "skills/wave-orchestrator/SKILL.md has no paragraph titled 'Reproduce before you answer'"
  exit 1
fi
tagre='P:([A-Z][A-Z-]*) R:(lead|executor|reviewer|scanner|writer)'
# the sentence for each mode, cut from the paragraph
full_sentence="$(printf '%s\n' "$para" | tr '\n' ' ' | sed -n 's/.*\(In a full wave[^.]*\.\).*/\1/p')"
demo_sentence="$(printf '%s\n' "$para" | tr '\n' ' ' | sed -n 's/.*\(In a demo wave[^.]*\.\).*/\1/p')"
tag_of() { # tag_of <sentence> -> "PHASE ROLE", or nothing
  if [[ "$1" =~ $tagre ]]; then printf '%s %s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"; fi
}
full_tag="$(tag_of "$full_sentence")"
demo_tag="$(tag_of "$demo_sentence")"
[ -n "$full_tag" ] || { fail "the 'Reproduce before you answer' paragraph names no dispatch tag of the form P:<PHASE> R:<role> for a full wave; an untagged dispatch is denied in an active wave, so the guidance must say which tag the investigation uses"; exit 1; }
[ -n "$demo_tag" ] || { fail "the 'Reproduce before you answer' paragraph names no dispatch tag of the form P:<PHASE> R:<role> for a demo wave"; exit 1; }

WV_PROJECT="$(mkproj)"

# run_wave <label> <phase> <role> <state fixture> <jq list of phases to keep>
run_wave() {
  local label="$1" phase="$2" role="$3" fixture="$4" keep="$5"
  local st="$WV_RUN_TMP/$name-$label-state.json"
  jq --argjson k "$keep" '.phases |= with_entries(select(.key as $x | $k | index($x)))' \
    "$WV_REPO_ROOT/tests/fixtures/state/$fixture" > "$st" || { fail "$label: could not derive the mid-wave state"; return 1; }
  local before
  before="$(jq -c '.phases | map_values(.status)' "$st")"

  local pre="$WV_RUN_TMP/$name-$label-pre.json"
  jq -n --arg d "[W:1 P:$phase R:$role] find the code and reproduce the reported defect" --arg st "$st" \
    '{script:"pre-agent.sh", seed:{state:$st},
      stdin:{session_id:"00000000-1111-4222-8333-444444444444", transcript_path:"/tmp/wave-plugin-tests/transcript.jsonl", cwd:".",
             hook_event_name:"PreToolUse", tool_name:"Agent", tool_use_id:"toolu_0123456789abcdefABCDEFgh",
             tool_input:{description:$d, prompt:"Do the thing.", subagent_type:"general-purpose", model:"sonnet"}},
      expect:{}}' > "$pre"
  run_hook pre-agent.sh "$pre" || { fail "$label: run_hook pre-agent.sh: $WV_LAST_STDERR"; return 1; }
  case "$WV_LAST_STDOUT" in
    *'"permissionDecision":"deny"'*) fail "$label: pre-agent.sh denies the investigation dispatch tagged P:$phase R:$role: $WV_LAST_STDOUT" ;;
  esac

  local post="$WV_RUN_TMP/$name-$label-post.json"
  jq '.stdin.hook_event_name="PostToolUse"
      | .stdin.tool_response={isAsync:false,status:"completed",agentId:"a9",resolvedModel:"claude-sonnet-5"}
      | .script="post-agent.sh" | del(.seed)' "$pre" > "$post"
  run_hook post-agent.sh "$post" || { fail "$label: run_hook post-agent.sh: $WV_LAST_STDERR"; return 1; }

  local stp="$WV_RUN_TMP/$name-$label-stop.json"
  stop_case "$stp" '.stdin.agent_id="a9" | .stdin.last_assistant_message="src/example.ts:10" | .stdin.background_tasks=[] | .seed={}' || return 1
  run_hook subagent-stop.sh "$stp" || { fail "$label: run_hook subagent-stop.sh: $WV_LAST_STDERR"; return 1; }
  case "$WV_LAST_STDOUT" in
    *'"decision":"block"'*) fail "$label: the stop of the investigation dispatch (P:$phase R:$role) is blocked: $WV_LAST_STDOUT" ;;
  esac

  local after changed anytime bad
  after="$(jq -c '.phases | map_values(.status)' "$WV_PROJECT/.wave/state.json")"
  changed="$(jq -nc --argjson b "$before" --argjson a "$after" '[ $a | to_entries[] | select(($b[.key] // null) != .value) | .key ]')"
  anytime="$(awk -F'\t' 'NR>1 && $3=="anytime" {print $1}' "$WV_REPO_ROOT/hooks/phases.tsv" | jq -R . | jq -sc .)"
  bad="$(jq -nc --argjson c "$changed" --argjson a "$anytime" '$c - $a')"
  [ "$bad" = "[]" ] || fail "$label: the stop of the investigation dispatch (P:$phase R:$role) changed phases $bad: before=$before after=$after"
  [ "$(jq -r '.status' "$WV_PROJECT/.wave/state.json")" = "active" ] || fail "$label: the stop of the investigation dispatch (P:$phase R:$role) closed the wave"
}

# a full wave in the middle of its pipeline
full_keep='["UIA","BEN","AC","ACB","DR","TDE-RED","TDE-GREEN","BC","ES","SEA","DS","BSEA","OA","TEET-TC"]'
# a demo wave that has finished every phase before TEET
demo_keep='["AC","DR","TDE-RED","TDE-GREEN"]'
# shellcheck disable=SC2086
run_wave full $full_tag full-all-done.json "$full_keep"
# a fresh project for the second wave: the first run left its state in the first one
WV_PROJECT="$(mkproj)"
# shellcheck disable=SC2086
run_wave demo $demo_tag demo-through-green.json "$demo_keep"

exit $rc
