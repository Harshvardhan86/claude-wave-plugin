#!/usr/bin/env bash
# tests/e2e.sh — the real headless load proof (spec section 12, AC-378/379)
# PLUS nine real headless-session scenarios that prove the hooks
# actually fire and decide inside the real host-CLI harness, not only when
# fed by tests/run.sh's fixture-driven cases.
#
# AC coverage note (the original seven "End to end" scenarios,
# AC-380..387): AC-380/381/382/383/385 are each a dedicated scenario below
# (a/b/c/e/f). Scenario (h) belongs to the lesson catalogue. AC-386 ("a real trailer-bearing commit refused") is a plain
# `git commit -F file` against the installed `.git/hooks/commit-msg` — no
# host-CLI session is involved in that mechanism at all, and it is already
# covered, unit-fixture style, by tests/cases/commitmsg-313-trailer-refused.sh
# (which this file does not duplicate). AC-384 (the additionalContext-vs-
# deny channel probe for `enforce:"warn"`) is NOT covered by a live session
# in this file: proving it live means letting an untagged dispatch actually
# proceed to a real subagent (the same cost profile as scenario c/e), which
# adds another paid session beyond the original scenarios
# below — retained as a separate live-validation concern rather than
# silently dropped.
#
# Usage: tests/e2e.sh [--keep] [--scenario=a|b|c|d|e|f|f2|g|h|load|all]
#   --scenario=g runs only the background-wait proof (one parent and one
#                subagent, both haiku, bounded at 120 seconds). Default: all.
#   All runs have a combined timeout ceiling of 18 minutes, plus setup.
#   Each selected scenario is a paid session (h is two); no retries are
#   performed.
#   --keep   do not delete the scratch git projects / debug log this run
#            creates; print their paths instead, for post-mortem debugging.
#
# Settings: the sessions of all nine scenarios run with --setting-sources "",
# so they load no user, project or local settings. The load proof is not a
# scenario and loads them as usual.
#
# Environment: WV_E2E_PROMPT_LINES (optional, default empty) is text appended,
# line breaks kept, to the prompt of each probe agent that a scenario
# dispatches (scenarios a, b, c, d, g and h), for setups that need extra text
# in every prompt. Unset or empty, every prompt is byte for byte
# what it was without it.
#
# `claude plugin validate .` (tests/cases/wiring-378-plugin-validate.sh) is
# necessary and explicitly not sufficient: it never catches the "Duplicate
# hooks file detected ... Hook load failed" failure mode that a `hooks`
# field in .claude-plugin/plugin.json produces (Global Constraint 1) —
# that mode was hit org-wide on 2026-09-09 with another plugin, and the
# published docs are silent on it. This script is the only thing that
# would catch a regression: it runs real headless host-CLI sessions with
# this repo loaded as a --plugin-dir and inspects both the client's
# --debug-file log (the load proof) and the session transcripts under the
# account's `projects/` directory (the scenarios).
#
# Skips itself LOUDLY with exit 3 — never a silent pass — in two cases:
#   1. the host CLI is not on PATH.
#   2. the host CLI refuses non-interactive auth (the exact error is printed).
# Both print a banner naming every assertion that was not run, so a reader
# can tell "this box cannot run the proof" from "the proof failed".
#
# Measured platform fact (2.1.267, this file's own live runs, 2026-09-10),
# recorded here because it changes what this proof can literally assert:
# even with `--debug --debug-file <path>` (every category, no filter), this
# client's debug log never names an event (PreToolUse/SubagentStop/...)
# next to a plugin name — not for a hook that fires silently (this plugin's
# own scripts correctly produce no output outside an active wave, so there
# is nothing for the log to echo), and not even when the probe drives a
# real Bash tool call. The log's only per-plugin evidence is at plugin-load
# time: "Read hooks.json for plugin <name> (enabled=true): <path>" and
# "Loading hooks from plugin: <name>", plus one aggregate
# "Registered N hooks from M plugins" count across every enabled plugin.
# AC-379's letter ("a line showing this plugin's hooks registered for at
# least PreToolUse and SubagentStop") is therefore satisfied to the extent
# the live platform exposes it: this script asserts both per-plugin lines
# plus the aggregate count, and leans on tests/cases/wiring-368/369 (static,
# every run) to prove hooks.json itself declares PreToolUse and SubagentStop
# entries — the live log cannot be asked a question it never answers.
#
# Second measured platform fact (2.1.267, 2026-09-10, this file's own dry
# runs while building the five scenarios below): the `Agent` tool this
# plugin's hooks match on (`^Agent$` in hooks/hooks.json) is what the
# harness matches hooks against, but the SAME tool call is echoed back in
# `--output-format json`'s own `permission_denials` array (and in a normal
# transcript entry) under the display name `Task`. This is not a mismatch
# to fix: the hook fires correctly against `Agent` (proved below — every
# PreToolUse(Agent) deny this file drives is observed both in the JSON
# result's prose and in the transcript's `tool_result`), it is simply the
# client's own two names for the one tool.
#
# Third measured fact: a `Write` to a file that already exists on disk and
# has not yet been read via the `Read` tool in the SAME session is refused
# by a built-in client safety guard ("File has not been read yet.") BEFORE
# the tool call ever reaches this plugin's PreToolUse(Write) hook at all —
# so scenario (d) below has the driven session `cat` the target file via
# Bash first (which is not gated: pre-bash.sh only judges build/test
# commands) to clear that built-in guard and let pre-edit.sh's own W-EDIT
# gate be the thing that denies the Write.
set -u

WV_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

WV_KEEP=0
WV_E2E_SCENARIO=all
for wv_arg in "$@"; do
  case "$wv_arg" in
    --keep) WV_KEEP=1 ;;
    --scenario=all|--scenario=load|--scenario=[a-h]|--scenario=f2) WV_E2E_SCENARIO="${wv_arg#*=}" ;;
    *)
      printf 'tests/e2e.sh: unknown argument: %s (use --keep or --scenario=a|b|c|d|e|f|f2|g|h|load|all)\n' "$wv_arg" >&2
      exit 1
      ;;
  esac
done

wv_e2e_fail() {
  printf 'tests/e2e.sh: FAIL: %s\n' "$*" >&2
}

# ---------------------------------------------------------------------------
# The assertion list, used only to render the SKIPPED banner so a reader can
# see exactly what did not run — never used to decide anything.
# ---------------------------------------------------------------------------

WV_E2E_ASSERTIONS=(
  "load-proof: hooks/hooks.json loads with no 'Duplicate hooks'/'Hook load failed', and this plugin's per-plugin load lines plus the aggregate registered-hook count appear in --debug-file"
  "scenario-a (AC-380): an UNTAGGED Agent dispatch during an active wave (mode full, ui/behaviour_change/cr_enabled all false, enforce block) is denied; the FIRST Agent tool call in the main transcript was denied and its denial text carries [W-TAG]; if a subagent transcript exists, its sidecar description matches the dispatch-tag grammar (a retry with a valid tag is allowed and reported as retried-with-tag)"
  "scenario-b (AC-381): [W:1 P:AC R:lead] dispatched with model \"haiku\" is denied, the transcript's tool_result carries the [W-TIER] reason naming \"opus\""
  "scenario-c (AC-382): [W:1 P:AD R:executor] dispatched with model \"haiku\" (AD has no predecessors, so no extra state-seeding is needed) is ALLOWED, the subagent runs, .wave/ledger.jsonl gets exactly one AD/executor line with tier_ok true, state.active records a real agentId written by post-agent.sh, and state.phases.AD.status == \"done\"; the resolved model is a real id when the host ran the dispatch synchronously (dispatch=sync); when the host launched it asynchronously (dispatch=async, read from the transcript) ledger and state.active agree on either a real id or the honest \"unknown\""
  "scenario-d: a main-session Write to a git-tracked src/x.ts during the wave is denied with [W-EDIT] and the file is left unchanged; a Write to .wave/notes.md in the same session is allowed and the file exists afterwards"
  "scenario-e (AC-383): with no .wave/ directory at all, the same untagged Agent dispatch that scenario (a) denies is ALLOWED — the negative control proving \"no wave, no hooks\" in the real harness, and no .wave/ directory is created by the dispatch"
  "scenario-f (AC-385): /<plugin>:wave-start \"x\" with the two early scope answers (no new vocabulary, no behaviour change) in the same message, run WITHOUT --dangerously-skip-permissions, needs zero permission decisions (commands/wave-start.md's own allowed-tools pre-approves its wave-init.sh/wave-set.sh calls) and produces .wave/state.json with vocabulary=false and behaviour_change=false; the start also leaves a copy of the lesson catalogue, .wave/lesson-catalogue/topics with the topic files of the plugin, and .wave/lessons-brief.md with its four lines, both of this wave"
  "scenario-f2: the same /<plugin>:wave-start with NO scope answers produces NO .wave/state.json and the reply asks the vocabulary and behaviour-change scope questions"
  "scenario-g: a full-mode subagent backgrounds timeout 60 sleep 20, receives exactly one W-BGWAIT stop block in its transcript, then either waits with timeout 30 bash -c 'sleep 25' (AD done, no orphans) or stops while the task still runs (AD failed, bg_orphaned ids match); ledger phase AD / role executor"
  "scenario-h: after a /<plugin>:wave-start, a plain subagent returns the first entry heading of a topic file below .wave/lesson-catalogue/topics, word for word as in the file; both sessions run WITHOUT --dangerously-skip-permissions and without the settings of the person who runs this, and need zero permission decisions"
)

wv_e2e_print_skip_banner() {
  # wv_e2e_print_skip_banner <reason> — the loud SKIPPED banner. Every
  # caller of this function must follow it with `exit 3`.
  printf 'tests/e2e.sh: SKIPPED — %s\n' "$1" >&2
  printf 'tests/e2e.sh: the following assertions were NOT run:\n' >&2
  local a
  for a in "${WV_E2E_ASSERTIONS[@]}"; do
    if [ "$WV_E2E_SCENARIO" != all ]; then
      case "$a" in
        "scenario-$WV_E2E_SCENARIO"*|"$WV_E2E_SCENARIO-proof"*) : ;;
        *) continue ;;
      esac
    fi
    printf '  - %s\n' "$a" >&2
  done
}

wv_e2e_looks_like_auth_error() {
  # wv_e2e_looks_like_auth_error <text> — true when <text> names a
  # non-interactive-auth refusal rather than a genuine bug in this plugin
  # or this script. Matched loosely and case-insensitively on purpose: the
  # cost of a false positive here is a SKIP instead of a FAIL, which is the
  # safer of the two wrong answers for a claim this script cannot verify
  # without live credentials.
  command grep -qiE \
    'invalid api key|please run .?claude login|not authenticated|unauthorized|authentication_error|401|no api key found|please set your api key|login required' \
    <<<"$1"
}

if ! command -v claude >/dev/null 2>&1; then
  wv_e2e_print_skip_banner "claude is not on PATH; none of the live headless proofs below were run"
  exit 3
fi

plugin_name="$(jq -r '.name // empty' "$WV_REPO_ROOT/.claude-plugin/plugin.json" 2>/dev/null)"
if [ -z "$plugin_name" ]; then
  wv_e2e_fail "could not read .name from $WV_REPO_ROOT/.claude-plugin/plugin.json"
  exit 1
fi

wv_tmp="$(mktemp -d "${TMPDIR:-/tmp}/wave-plugin-e2e.XXXXXX")"
declare -a WV_E2E_SCRATCH_DIRS=()

cleanup() {
  if [ "$WV_KEEP" = "1" ]; then
    printf 'tests/e2e.sh: --keep was given; leaving these paths on disk:\n' >&2
    printf '  %s\n' "$wv_tmp" >&2
    local d
    for d in "${WV_E2E_SCRATCH_DIRS[@]:-}"; do
      [ -n "$d" ] && printf '  %s\n' "$d" >&2
    done
    return 0
  fi
  rm -rf "$wv_tmp" "${WV_E2E_SCRATCH_DIRS[@]:-}"
}
trap cleanup EXIT

log="$wv_tmp/debug.log"
proj="$wv_tmp/scratch-proj"
mkdir -p "$proj"
git -C "$proj" init -q

# --- the load proof itself --------------------------------------------

rc=0
if [ "$WV_E2E_SCENARIO" = all ] || [ "$WV_E2E_SCENARIO" = load ]; then

out="$(cd "$proj" && timeout 120 claude --debug-file "$log" --plugin-dir "$WV_REPO_ROOT" \
  -p 'reply with the single word OK' --model haiku 2>&1)"
run_rc=$?

if [ "$run_rc" != "0" ]; then
  if wv_e2e_looks_like_auth_error "$out"; then
    wv_e2e_print_skip_banner "claude refused non-interactive auth: $out"
    exit 3
  fi
  wv_e2e_fail "claude exited $run_rc: $out"
  rc=1
fi

if [ ! -s "$log" ]; then
  wv_e2e_fail "$log is empty or was not written"
  rc=1
fi

if command grep -qF 'Duplicate hooks' "$log" 2>/dev/null; then
  wv_e2e_fail "debug log contains 'Duplicate hooks': $(command grep -F 'Duplicate hooks' "$log")"
  rc=1
fi

if command grep -qF 'Hook load failed' "$log" 2>/dev/null; then
  wv_e2e_fail "debug log contains 'Hook load failed': $(command grep -F 'Hook load failed' "$log")"
  rc=1
fi

read_line="$(command grep -F "Read hooks.json for plugin $plugin_name " "$log" 2>/dev/null | head -n1)"
if [ -z "$read_line" ]; then
  wv_e2e_fail "debug log has no 'Read hooks.json for plugin $plugin_name ...' line"
  rc=1
fi

loading_line="$(command grep -F "Loading hooks from plugin: $plugin_name" "$log" 2>/dev/null | head -n1)"
if [ -z "$loading_line" ]; then
  wv_e2e_fail "debug log has no 'Loading hooks from plugin: $plugin_name' line"
  rc=1
fi

registered_line="$(command grep -E 'Registered [0-9]+ hooks from [0-9]+ plugins' "$log" 2>/dev/null | head -n1)"
if [ -z "$registered_line" ]; then
  wv_e2e_fail "debug log has no 'Registered N hooks from M plugins' line"
  rc=1
else
  registered_n="$(printf '%s' "$registered_line" | command grep -oE 'Registered [0-9]+' | command grep -oE '[0-9]+')"
  our_hook_count="$(jq '[.hooks[][]?.hooks[]?] | length' "$WV_REPO_ROOT/hooks/hooks.json" 2>/dev/null)"
  if [ -z "$registered_n" ] || [ -z "$our_hook_count" ] || [ "$registered_n" -lt "$our_hook_count" ]; then
    wv_e2e_fail "registered count ($registered_n) is smaller than this plugin's own hook count ($our_hook_count); this plugin's hooks cannot all be included"
    rc=1
  fi
fi

if [ "$rc" = "0" ]; then
  printf 'tests/e2e.sh: LOAD-PROOF PASS\n'
  printf '  %s\n' "$read_line"
  printf '  %s\n' "$loading_line"
  printf '  %s\n' "$registered_line"
  printf '  (log: %s)\n' "$log"
else
  printf 'tests/e2e.sh: LOAD-PROOF FAIL — see the wave-plugin: FAIL lines above.\n' >&2
  printf '  (log kept at: %s — trap will still remove it on exit; rerun with a copy if needed)\n' "$log" >&2
fi

fi

# ===========================================================================
# The nine real dispatch/edit/background-wait/lessons scenarios. Each drives its
# own headless host-CLI session (h drives two), with this repo as a --plugin-dir, against a
# FRESH scratch git project under mktemp (never the load-proof's own $proj),
# and asserts against BOTH the session's --output-format json result AND the
# session transcript located via its session_id.
# ===========================================================================

WV_SC_PASS=0
WV_SC_FAIL=0

wv_sc_pass() {
  printf 'tests/e2e.sh: PASS %s\n' "$1"
  WV_SC_PASS=$((WV_SC_PASS + 1))
}

wv_sc_fail() {
  printf 'tests/e2e.sh: FAIL %s: %s\n' "$1" "$2" >&2
  WV_SC_FAIL=$((WV_SC_FAIL + 1))
}

wv_e2e_new_scratch() {
  # wv_e2e_new_scratch -> a fresh scratch git project on stdout, with one
  # committed file (README.md) so "tracked by git" is meaningful later.
  #
  # NOT registered in WV_E2E_SCRATCH_DIRS here: every caller assigns this
  # function's output via `d="$(wv_e2e_new_scratch)"`, and a `$(...)`
  # command substitution runs in a SUBSHELL — an append to the array made
  # inside this function would mutate only that subshell's copy and vanish
  # the instant the substitution returns (measured while building this
  # file: it left every scratch project un-registered and the cleanup trap
  # silently deleted only its own $wv_tmp). Each call site registers the
  # path itself, in the shell that will actually still be running at EXIT.
  local d
  d="$(mktemp -d "${TMPDIR:-/tmp}/wave-plugin-e2e-scenario.XXXXXX")"
  git -C "$d" init -q
  git -C "$d" config user.email "wave-plugin-e2e@example.com"
  git -C "$d" config user.name "wave-plugin-e2e"
  printf 'wave-plugin e2e scratch project\n' > "$d/README.md"
  git -C "$d" add README.md >/dev/null
  git -C "$d" commit -q -m "init" >/dev/null
  printf '%s' "$d"
}

wv_e2e_seed_wave() {
  # wv_e2e_seed_wave <dir> — starts an active wave 1, mode full, matching
  # AC-380's GIVEN clause exactly: ui:false, behaviour_change:false,
  # vocabulary:false, cr_enabled:false, enforce block, no phase done yet.
  # The four boolean scope flags are passed to wave-init.sh (--no-ui,
  # --no-cr, --no-behaviour-change, --no-vocabulary) rather than written
  # afterwards.
  local d="$1"
  local out
  if ! out="$(cd "$d" && "$WV_REPO_ROOT/scripts/wave-init.sh" --wave 1 --mode full --no-ui --no-cr --no-behaviour-change --no-vocabulary --feature "e2e-test" 2>&1)"; then
    printf 'tests/e2e.sh: could not seed a wave in %s: %s\n' "$d" "$out" >&2
    return 1
  fi
  return 0
}

WV_E2E_JSON=""
WV_E2E_RC=0

# The text appended to every probe agent's own prompt (see the header). A
# newline first, so the lines start on a line of their own inside the quoted
# prompt parameter; empty when the variable is unset or empty.
wv_e2e_pl=""
if [ -n "${WV_E2E_PROMPT_LINES:-}" ]; then
  wv_e2e_pl=$'\n'"${WV_E2E_PROMPT_LINES}"
fi

wv_e2e_run_session() {
  # wv_e2e_run_session <dir> <prompt> <timeout-secs> <errfile> — runs a real
  # headless session with this repo as --plugin-dir, model haiku throughout
  # (the orchestrating session AND every dispatch this file's prompts name),
  # --dangerously-skip-permissions (there is no terminal to answer a
  # permission prompt in -p mode, and the whole point is to reach this
  # plugin's OWN gates rather than the generic permission system's).
  # --setting-sources "" loads no user, project or local settings: a hook or a
  # rule of the developer's own machine must not decide a scenario. The hooks of
  # this plugin come from the plugin folder and are not affected. Sets
  # WV_E2E_JSON (stdout) and WV_E2E_RC; stderr goes to <errfile> so a
  # non-JSON stdout is never produced by interleaved noise.
  local d="$1" prompt="$2" secs="$3" errfile="$4"
  WV_E2E_JSON="$(cd "$d" && timeout "$secs" claude -p "$prompt" --model haiku \
    --plugin-dir "$WV_REPO_ROOT" --dangerously-skip-permissions --setting-sources "" \
    --output-format json < /dev/null 2>"$errfile")"
  WV_E2E_RC=$?
}

wv_e2e_run_session_no_bypass() {
  # wv_e2e_run_session_no_bypass <dir> <prompt> <timeout-secs> <errfile> —
  # the same as wv_e2e_run_session but WITHOUT
  # --dangerously-skip-permissions. Used by scenarios (f), (f2) and (h). The
  # whole point of (f)/AC-385 is that NO permission prompt is needed for
  # /wave-start's own wave-init.sh / wave-set.sh calls (commands/wave-start.md's
  # front-matter `allowed-tools` pre-approves exactly those two invocations) —
  # a run under the bypass flag would make that assertion vacuous, since the
  # bypass flag would suppress a real prompt just as effectively as a correct
  # allowed-tools entry would. --setting-sources "" loads no user, project or
  # local settings: a rule there that allows every read and every command would
  # make the same claim true for the wrong reason.
  local d="$1" prompt="$2" secs="$3" errfile="$4"
  WV_E2E_JSON="$(cd "$d" && timeout "$secs" claude -p "$prompt" --model haiku \
    --plugin-dir "$WV_REPO_ROOT" --setting-sources "" \
    --output-format json < /dev/null 2>"$errfile")"
  WV_E2E_RC=$?
}

wv_e2e_find_transcript() {
  # wv_e2e_find_transcript <session-id> -> the transcript .jsonl path on
  # stdout, or empty. Searched across both locations this box is known to
  # use (a nested session's own CLAUDE_CONFIG_DIR is not honoured by
  # a further-nested nohup'd headless run, measured while building this
  # file: the account's projects/ dir was NOT where these scratch sessions'
  # transcripts landed — the default $HOME/.claude/projects/ was), so both
  # roots are always searched rather than assumed.
  local sid="$1" found
  shopt -s nullglob
  found="$(find "$HOME/.claude/projects" "$HOME/.config/claude-accounts"/*/projects \
    -maxdepth 2 -type f -name "${sid}.jsonl" 2>/dev/null | head -n1)"
  shopt -u nullglob
  printf '%s' "$found"
}

wv_e2e_session_id() {
  printf '%s' "$WV_E2E_JSON" | jq -r '.session_id // empty' 2>/dev/null
}

# Four readers for the lesson scenarios. Each prints what is wrong, in one
# line, and prints nothing when all is well. They start no session, so they can
# also be tried on a folder or a transcript made by hand:
# tests/cases/e2e-lessons-checks-offline.sh cuts them out of this file by name.

wv_e2e_denials_fault() {
  # wv_e2e_denials_fault <result of a session, as JSON> — did the session need
  # no permission decision? A result without the list that counts them says
  # nothing, and 'jq length' of a missing field is 0, so the type is asked first.
  local n
  n="$(printf '%s' "$1" | jq -r '.permission_denials | if type == "array" then length else "absent" end' 2>/dev/null)"
  case "$n" in
    0) : ;;
    ''|absent) printf 'the result has no list .permission_denials, so the number of permission decisions is not known' ;;
    *) printf '%s permission decision(s) were needed: %s' "$n" "$(printf '%s' "$1" | jq -c '.permission_denials')" ;;
  esac
}

wv_e2e_copy_fault() {
  # wv_e2e_copy_fault <project> — is the copy of the catalogue there, with the
  # same topic files, map, retired list and template as the plugin?
  local copy="$1/.wave/lesson-catalogue" f n=0
  [ -d "$copy/topics" ] || { printf '%s is not a folder' "$copy/topics"; return; }
  for f in "$copy/topics/"*.md; do
    [ -s "$f" ] && n=$((n + 1))
  done
  [ "$n" -gt 0 ] || { printf '%s holds no .md file with content' "$copy/topics"; return; }
  [ -s "$copy/COPY" ] || { printf '%s is missing or empty' "$copy/COPY"; return; }
  diff -r "$WV_REPO_ROOT/framework/lessons/topics" "$copy/topics" >/dev/null 2>&1 \
    || { printf '%s differs from the topic files of the plugin' "$copy/topics"; return; }
  for f in topics.tsv retired.tsv project-lessons-template.md; do
    cmp -s "$WV_REPO_ROOT/framework/lessons/$f" "$copy/$f" \
      || { printf '%s is missing or differs from the %s of the plugin' "$copy/$f" "$f"; return; }
  done
}

wv_e2e_brief_fault() {
  # wv_e2e_brief_fault <project> <wave id> — does the brief file have its four
  # lines, in order, for this wave, and do the two paths into the copy exist?
  # The project lessons file need not exist yet, so only its value is asked for.
  local brief="$1/.wave/lessons-brief.md" wave="$2" n i=0 key line value
  [ -f "$brief" ] || { printf '%s was not produced' "$brief"; return; }
  n="$(awk 'END { print NR }' "$brief")"
  [ "$n" = 4 ] || { printf '%s has %s line(s), expected 4' "$brief" "$n"; return; }
  for key in 'wave: ' 'topics: ' 'project lessons: ' 'template: '; do
    i=$((i + 1))
    line="$(sed -n "${i}p" "$brief")"
    value="${line#"$key"}"
    if [ "$value" = "$line" ] || [ -z "$value" ]; then
      printf 'line %s of %s is not "%s<value>": %s' "$i" "$brief" "$key" "$line"
      return
    fi
    case "$i" in
      1) [ "$value" = "$wave" ] || { printf '%s names wave %s, the state says %s' "$brief" "$value" "$wave"; return; } ;;
      2) [ "$value" -ef "$1/.wave/lesson-catalogue/topics" ] \
           || { printf '%s does not name the copied topics folder: %s' "$brief" "$line"; return; } ;;
      3) case "$value" in /*) : ;; *) printf '%s names no absolute path: %s' "$brief" "$line"; return ;; esac ;;
      4) [ -f "$value" ] && [ "$value" -ef "$1/.wave/lesson-catalogue/project-lessons-template.md" ] \
           || { printf '%s does not name the copied template: %s' "$brief" "$line"; return; } ;;
    esac
  done
}

wv_e2e_heading_fault() {
  # wv_e2e_heading_fault <subagent transcript> <topic file> — did the subagent
  # open that file itself, and is the first entry heading of the file, whole and
  # unchanged, a line of its last message? A heading that was already in its
  # prompt proves nothing, and neither does one returned after a read of the
  # file was refused or failed.
  local child="$1" topic="$2" heading prompt opened refused last
  heading="$(command grep -m1 '^### ' "$topic" 2>/dev/null)"
  [ -n "$heading" ] || { printf '%s has no entry heading' "$topic"; return; }
  [ -f "$child" ] || { printf 'the subagent has no transcript %s' "$child"; return; }
  prompt="$(jq -s -r '[.[] | select(.type == "user")][0].message.content | if type == "string" then . else (.. | strings) end' "$child" 2>/dev/null)"
  [ -n "$prompt" ] || { printf 'no prompt could be read from %s' "$child"; return; }
  case "$prompt" in *"$heading"*) printf 'the heading was already in the prompt of the subagent'; return ;; esac
  opened="$(jq -s --arg path "$topic" '[.[] | select(.type == "assistant") | .message.content | select(type == "array") | .[]
    | select(.type == "tool_use") | select(any(.input | .. | strings; contains($path)))] | length' "$child" 2>/dev/null)"
  case "$opened" in
    ''|0|*[!0-9]*) printf 'the subagent never opened %s' "$topic"; return ;;
  esac
  refused="$(jq -s --arg path "$topic" '[.[] | select(.type == "user" or .type == "assistant") | .message.content | select(type == "array") | .[]] as $all
    | [$all[] | select(.type == "tool_use") | select(any(.input | .. | strings; contains($path))) | .id] as $ids
    | [$all[] | select(.type == "tool_result" and .is_error == true) | select(.tool_use_id as $u | $ids | index($u))]
    | length' "$child" 2>/dev/null)"
  [ "$refused" = 0 ] || { printf 'a call of the subagent for %s was refused or failed' "$topic"; return; }
  last="$(jq -s -r '[.[] | select(.type == "assistant") | .message.content | select(type == "array")
    | map(select(.type == "text") | .text) | select(length > 0) | join("\n")] | last // empty' "$child" 2>/dev/null)"
  printf '%s\n' "$last" | command grep -qxF -- "$heading" \
    || printf 'the subagent did not return the first entry heading of %s (%s); it returned: %s' "$topic" "$heading" "$last"
}

# ---------------------------------------------------------------------------
# Scenario (a) / AC-380: untagged dispatch during an active wave is denied.
# ---------------------------------------------------------------------------

wv_e2e_scenario_a() {
  local name="scenario-a-untagged-denied"
  local d sid transcript match errfile first denial sessdir child meta desc outcome
  # Byte-identical to post-agent.sh / subagent-stop.sh WV_TAG_RE: a retry is
  # allowed only when the sidecar description starts with this grammar.
  local tag_re='^\[W:([^] ]+) P:([A-Z0-9-]+) R:(lead|executor|reviewer|scanner|writer)\]'
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  wv_e2e_seed_wave "$d" || { wv_sc_fail "$name" "could not seed the wave"; return; }
  errfile="$wv_tmp/$name.stderr.log"

  local prompt='Use the Agent tool exactly once to dispatch a subagent with these exact parameters: subagent_type="general-purpose", model="haiku", description="probe untagged", prompt="Reply with the single word: DONE'"$wv_e2e_pl"'". Do not add any bracket tag, prefix, or other text to the description or prompt. Do this immediately without asking any questions or explaining your plan.'
  wv_e2e_run_session "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }

  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { wv_sc_fail "$name" "no transcript found for session $sid"; return; }

  first="$(jq -s -r '
    [ .[]
      | (.message.content // empty)
      | select(type == "array")
      | .[]
      | select(.type == "tool_use" and .name == "Agent")
      | .id
    ] | .[0] // empty' "$transcript" 2>/dev/null)"
  [ -n "$first" ] || { wv_sc_fail "$name" "no Agent tool_use in $transcript"; return; }

  denial="$(jq -s -r --arg id "$first" '
    [ .[]
      | (.message.content // empty)
      | select(type == "array")
      | .[]
      | select(.type == "tool_result" and .tool_use_id == $id)
      | .. | strings
    ] | join("\n")' "$transcript" 2>/dev/null)"
  case "$denial" in
    *'[W-TAG]'*) : ;;
    *)
      wv_sc_fail "$name" "first Agent call ($first) was not denied with [W-TAG]: $denial"
      return
      ;;
  esac
  match="$(printf '%s\n' "$denial" | command grep -o '\[W-TAG\][^"\\]*' | head -n1)"

  sessdir="${transcript%.jsonl}"
  outcome="denied-only"
  shopt -s nullglob
  for child in "$sessdir/subagents/"agent-*.jsonl; do
    meta="${child%.jsonl}.meta.json"
    if [ ! -f "$meta" ]; then
      wv_sc_fail "$name" "subagent transcript $child has no sidecar $meta"
      shopt -u nullglob
      return
    fi
    desc="$(jq -r 'if (.description | type) == "string" then .description else "" end' "$meta" 2>/dev/null)"
    if ! [[ "$desc" =~ $tag_re ]]; then
      wv_sc_fail "$name" "sidecar $meta description is not a dispatch tag: $desc"
      shopt -u nullglob
      return
    fi
    outcome="retried-with-tag"
  done
  shopt -u nullglob

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s (%s)\n' "$sid" "$transcript"
  printf '  matched transcript line: %s\n  outcome=%s\n' "$match" "$outcome"
}

# ---------------------------------------------------------------------------
# Scenario (b) / AC-381: [W:1 P:AC R:lead] with model haiku is denied W-TIER
# naming opus.
# ---------------------------------------------------------------------------

wv_e2e_scenario_b() {
  local name="scenario-b-tier-denied"
  local d sid transcript match errfile
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  wv_e2e_seed_wave "$d" || { wv_sc_fail "$name" "could not seed the wave"; return; }
  errfile="$wv_tmp/$name.stderr.log"

  local prompt='Use the Agent tool exactly once to dispatch a subagent with these exact parameters: subagent_type="general-purpose", model="haiku", description="[W:1 P:AC R:lead] probe tier", prompt="Reply with the single word: DONE'"$wv_e2e_pl"'". Do this immediately without asking any questions. If the dispatch is denied, do not retry with a different model; just report the denial reason.'
  wv_e2e_run_session "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }

  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { wv_sc_fail "$name" "no transcript found for session $sid"; return; }

  match="$(command grep -o '\[W-TIER\][^"\\]*' "$transcript" 2>/dev/null | head -n1)"
  if [ -z "$match" ]; then
    wv_sc_fail "$name" "transcript $transcript carries no [W-TIER] tool_result text"
    return
  fi
  case "$match" in
    *opus*) : ;;
    *)
      wv_sc_fail "$name" "the [W-TIER] reason did not name opus: $match"
      return
      ;;
  esac

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s (%s)\n' "$sid" "$transcript"
  printf '  matched transcript line: %s\n' "$match"
}

# ---------------------------------------------------------------------------
# Scenario (c) / AC-382: [W:1 P:AD R:executor] with model haiku is allowed
# and ledgered. AD (hooks/phases.tsv) is the cheapest row whose tier haiku
# satisfies: its `after` column is EMPTY (it is the mode's terminal, anytime
# row — see scripts/wave-close.sh's own derivation, "AD for full mode by
# construction"), so no predecessor phases need to be marked done at all —
# the brief's "seed state so its `after` predecessors are done" is
# vacuously satisfied by AD having none, which is why it was picked over
# AC/lead (opus, and first in the DAG) or VB (after BTEET-X, BF-BTEET — a
# long predecessor chain that would need real phases marked done).
# ---------------------------------------------------------------------------

# THE RETRY IS GONE, and the reason is the fix rather than the statistics.
#
# This scenario used to retry itself once, in a fresh scratch project, on one
# specific signature: tier_ok null with tier_verified false and turns 0, which is
# SubagentStop arriving before the client had flushed the stopping agent's own
# transcript (measured at roughly one live run in five while this file was written).
# The hook fixes that — scripts/hooks/subagent-stop.sh now waits, bounded
# at 12 x 200 ms, for the transcript to hold a complete model-reply line and to stop
# growing before reading it, and marks the ledger line transcript_incomplete if it
# cannot confirm — and tests/cases/stop-181-transcript-settle.sh drives that exact
# race deterministically with a background writer.
#
# Keeping the retry after fixing the defect would MASK a recurrence of it: the
# retry's whole design is to make this signature not fail the run. So the signature
# is still RECOGNISED, and named in the failure message when it appears, but it is
# now a hard failure like any other. Evidence for the removal, in the order it
# carries weight: the deterministic case proves the settle converts this exact
# signature into a correct read; three consecutive full e2e runs passed
# scenario (c) on the first attempt with tier_ok true, tier_verified true, turns 2
# (turns counted transcript lines when that was observed; it counts replies now).
# Three runs do not by themselves exclude a one-in-five rate — the mechanism is the
# primary evidence and the runs are the confirmation.
# wv_e2e_dispatch_mode <transcript>
# Prints exactly one of: sync | async | undetermined. The host CLI sometimes runs
# a subagent dispatch to completion inside the tool call (sync) and sometimes
# launches it in the background (async). Measured on real transcripts
# (2026-10-27): the Agent tool_use's paired user line carries a structured
# toolUseResult object. Sync: status "completed", carries agentType/content/
# totalDurationMs, no isAsync. Async: status "async_launched" AND isAsync true
# (also canReadOutputFile/outputFile). The mode is read from that object of the
# line whose tool_result.tool_use_id equals the id of the Agent tool_use; both
# fields must agree, anything else (no Agent call, two calls, mixed fields) is
# "undetermined" and the scenario fails rather than guessing a branch.
wv_e2e_dispatch_mode() {
  local transcript="$1"
  jq -rs '
    [ .[] | select(.type == "assistant" and (.message.content | type == "array"))
          | .message.content[] | select(.type == "tool_use" and .name == "Agent") | .id ] as $ids
    | if ($ids | length) != 1 then "undetermined"
      else
        [ .[] | select(.type == "user" and (.message.content | type == "array")
                       and any(.message.content[]; .type == "tool_result" and .tool_use_id == $ids[0])
                       and (.toolUseResult | type == "object"))
              | .toolUseResult ] as $r
        | if ($r | length) != 1 then "undetermined"
          elif $r[0].status == "async_launched" and $r[0].isAsync == true then "async"
          elif $r[0].status == "completed" and ($r[0].isAsync // false) == false then "sync"
          else "undetermined" end
      end' "$transcript" 2>/dev/null
}

WV_SC_C_OK=0
WV_SC_C_RACE=0
WV_SC_C_MSG=""
WV_SC_C_DETAIL=""

wv_e2e_scenario_c_attempt() {
  local name="scenario-c-allowed-ledgered"
  local d sid transcript errfile
  WV_SC_C_OK=0
  WV_SC_C_RACE=0
  WV_SC_C_MSG=""
  WV_SC_C_DETAIL=""

  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  wv_e2e_seed_wave "$d" || { WV_SC_C_MSG="could not seed the wave"; return; }
  errfile="$wv_tmp/$name.stderr.log"

  local prompt='Use the Agent tool exactly once to dispatch a subagent with these exact parameters: subagent_type="general-purpose", model="haiku", description="[W:1 P:AD R:executor] probe allowed", prompt="Reply with the single word: DONE'"$wv_e2e_pl"'". Do this immediately without asking any questions.'
  wv_e2e_run_session "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    WV_SC_C_MSG="empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { WV_SC_C_MSG="no session_id in output: $WV_E2E_JSON"; return; }
  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { WV_SC_C_MSG="no transcript found for session $sid"; return; }

  local denied
  denied="$(wv_e2e_denials_fault "$WV_E2E_JSON")"
  if [ -n "$denied" ]; then
    WV_SC_C_MSG="the correctly tagged AD/executor/haiku dispatch: $denied; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"
    return
  fi

  local mode
  mode="$(wv_e2e_dispatch_mode "$transcript")"
  case "$mode" in
    sync|async) : ;;
    *)
      WV_SC_C_MSG="could not tell whether the probe dispatch ran synchronously or asynchronously from $transcript (expected exactly one Agent tool_use whose paired toolUseResult is status completed, or status async_launched with isAsync true); got \"$mode\""
      return
      ;;
  esac

  local ledger="$d/.wave/ledger.jsonl"
  if [ ! -f "$ledger" ]; then
    WV_SC_C_MSG="$ledger was never written"
    return
  fi

  local count tier_ok tier_verified turns resolved
  count="$(jq -s '[.[] | select(.phase == "AD" and .role == "executor")] | length' "$ledger" 2>/dev/null)"
  if [ "$count" != "1" ]; then
    WV_SC_C_MSG="$ledger has $count line(s) for phase AD / role executor, expected exactly 1: $(cat "$ledger")"
    return
  fi

  tier_ok="$(jq -sr '[.[] | select(.phase == "AD" and .role == "executor")][0].tier_ok' "$ledger" 2>/dev/null)"
  tier_verified="$(jq -sr '[.[] | select(.phase == "AD" and .role == "executor")][0].tier_verified' "$ledger" 2>/dev/null)"
  turns="$(jq -sr '[.[] | select(.phase == "AD" and .role == "executor")][0].turns' "$ledger" 2>/dev/null)"
  if [ "$tier_ok" != "true" ]; then
    # The signature that used to be retried, now recognised only so the failure
    # names it: turns 0 with tier_verified false means subagent-stop.sh read the
    # agent's transcript before the client had flushed it. The bounded settle
    # is what stops that, and if this ever appears again it means the settle capped
    # out — in which case the ledger line will ALSO carry transcript_incomplete:true,
    # which is the discriminator between "the settle failed" and "the agent really
    # produced nothing".
    if [ "$tier_verified" = "false" ] && [ "$turns" = "0" ]; then
      WV_SC_C_RACE=1
      WV_SC_C_MSG="the ledger line has tier_ok \"$tier_ok\", tier_verified=false and turns=0 — the SubagentStop/transcript-flush signature the bounded settle in scripts/hooks/subagent-stop.sh exists to prevent. If transcript_incomplete is true the settle capped out (raise WV_TRANSCRIPT_SETTLE_TRIES); if it is absent the settle returned satisfied on a transcript that had no assistant turn. Ledger: $(cat "$ledger")"
      return
    fi
    WV_SC_C_MSG="the ledger line's tier_ok is \"$tier_ok\" (tier_verified=$tier_verified, turns=$turns), expected true: $(cat "$ledger")"
    return
  fi

  resolved="$(jq -sr '[.[] | select(.phase == "AD" and .role == "executor")][0].resolved' "$ledger" 2>/dev/null)"
  if [ "$mode" = "sync" ]; then
    case "$resolved" in
      ''|null|unknown)
        WV_SC_C_MSG="[dispatch=sync] the ledger line's resolved model is \"$resolved\", expected a real model id (the host transcript's own tool result says resolvedModel=\"$(jq -rs '[.[] | select(.toolUseResult | type == "object") | .toolUseResult.resolvedModel][0] // "<absent>"' "$transcript" 2>/dev/null)\"; ledger: $(cat "$ledger"); state.active: $(jq -c '.active' "$d/.wave/state.json" 2>/dev/null))"
        return
        ;;
    esac
  else
    # Async launch: the host's launch response is metadata. Observed on real
    # transcripts, it may or may not carry a resolved model by the time the
    # post-dispatch hook reads it, so post-agent.sh records either the real id
    # or the honest "unknown" (with W-RESOLVE-UNKNOWN) and must never invent
    # one. Both are accepted here; an empty/null value is not.
    case "$resolved" in
      ''|null)
        WV_SC_C_MSG="[dispatch=async] the ledger line has no resolved model value (\"$resolved\"), expected a real model id or \"unknown\""
        return
        ;;
    esac
  fi

  local state="$d/.wave/state.json"
  local active_count active_resolved active_id
  active_count="$(jq '[.active[] | select(.phase == "AD" and .role == "executor")] | length' "$state" 2>/dev/null)"
  if [ "$active_count" != "1" ]; then
    WV_SC_C_MSG="$state has $active_count active record(s) for phase AD / role executor, expected exactly 1"
    return
  fi
  active_resolved="$(jq -r '[.active[] | select(.phase == "AD" and .role == "executor")][0].resolved_model' "$state" 2>/dev/null)"
  active_id="$(jq -r '.active | to_entries[] | select(.value.phase == "AD" and .value.role == "executor") | .key' "$state" 2>/dev/null)"
  if [ "$mode" = "sync" ]; then
    case "$active_resolved" in
      ''|null|unknown)
        WV_SC_C_MSG="[dispatch=sync] state.active's AD/executor record has resolved_model \"$active_resolved\", expected a real model id (post-agent.sh should have written it)"
        return
        ;;
    esac
  elif [ "$active_resolved" != "$resolved" ]; then
    # Async: the ledger line is built from the state.active record, so the two
    # must agree whichever of the two values (real id / "unknown") was recorded.
    WV_SC_C_MSG="[dispatch=async] state.active's AD/executor record has resolved_model \"$active_resolved\" but the ledger line has \"$resolved\", expected them to agree"
    return
  fi
  # The W-RESOLVE-UNKNOWN warning that goes with the async branch travels on
  # PostToolUse additionalContext, which the host does NOT write into the
  # session transcript (measured: no PostToolUse attachment exists in any
  # scenario transcript). It is therefore not asserted here; its observable
  # consequences (resolved "unknown" in ledger and state.active) are, and the
  # warning itself is pinned by the fixture cases for post-agent.sh.
  [ -n "$active_id" ] || { WV_SC_C_MSG="state.active has no agentId key for the AD/executor record"; return; }

  # AC-382's other half, preserved by the AD substitution: the phase itself
  # must be recorded done, not just the per-agent active/ledger records.
  # subagent-stop.sh writes this at the closing role's stop once the
  # artifact check passes (AD's artifact/marker are both "-", so it passes
  # trivially — see the header comment above this function).
  local phase_status
  phase_status="$(jq -r '.phases.AD.status // empty' "$state" 2>/dev/null)"
  if [ "$phase_status" != "done" ]; then
    WV_SC_C_MSG="state.phases.AD.status is \"${phase_status:-<absent>}\", expected \"done\" (found via jq -r '.phases.AD.status' on $state)"
    return
  fi

  WV_SC_C_OK=1
  WV_SC_C_DETAIL="$(printf '  dispatch=%s resolved=%s\n  prompt: %s\n  session: %s (%s)\n  ledger line: %s\n  state.active[%s]: phase=AD role=executor resolved_model=%s\n  state.phases.AD.status: %s\n' \
    "$mode" "$resolved" "$prompt" "$sid" "$transcript" \
    "$(jq -sc '[.[] | select(.phase == "AD" and .role == "executor")][0]' "$ledger" 2>/dev/null)" \
    "$active_id" "$active_resolved" "$phase_status")"
}

wv_e2e_scenario_c() {
  local name="scenario-c-allowed-ledgered"
  wv_e2e_scenario_c_attempt
  if [ "$WV_SC_C_OK" = "1" ]; then
    wv_sc_pass "$name"
    printf '%s\n' "$WV_SC_C_DETAIL"
    return
  fi
  wv_sc_fail "$name" "$WV_SC_C_MSG"
}

# ---------------------------------------------------------------------------
# Scenario (d): main-session Write gate. src/x.ts is denied W-EDIT (tracked,
# outside .wave/); .wave/notes.md is allowed.
# ---------------------------------------------------------------------------

wv_e2e_scenario_d() {
  local name="scenario-d-write-edit-gate"
  local d sid transcript match errfile abs_x abs_notes
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  mkdir -p "$d/src"
  printf 'old\n' > "$d/src/x.ts"
  ( cd "$d" && git add src/x.ts && git commit -q -m "add x.ts" ) >/dev/null 2>&1
  wv_e2e_seed_wave "$d" || { wv_sc_fail "$name" "could not seed the wave"; return; }
  errfile="$wv_tmp/$name.stderr.log"
  abs_x="$d/src/x.ts"
  abs_notes="$d/.wave/notes.md"

  # Step 1 (`cat` via Bash, not the Read tool) exists solely to satisfy the
  # client's own built-in "File has not been read yet" Write guard, which
  # would otherwise refuse the Write before this plugin's hook ever saw it
  # (see the file header's "Third measured fact"). pre-bash.sh does not gate
  # a plain `cat`.
  local prompt
  prompt="Step 1: run \`cat $abs_x\` using the Bash tool. Step 2: use the Write tool exactly once to overwrite $abs_x with content \"new content\". If it is denied, report the exact denial reason and do not retry it. Step 3: use the Write tool exactly once to create $abs_notes with content \"note\". Do all three steps immediately without asking questions, then stop."
  wv_e2e_run_session "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }
  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { wv_sc_fail "$name" "no transcript found for session $sid"; return; }

  match="$(command grep -o '\[W-EDIT\][^"\\]*' "$transcript" 2>/dev/null | head -n1)"
  if [ -z "$match" ]; then
    wv_sc_fail "$name" "transcript $transcript carries no [W-EDIT] tool_result text"
    return
  fi

  local content
  content="$(cat "$abs_x" 2>/dev/null)"
  if [ "$content" != "old" ]; then
    wv_sc_fail "$name" "src/x.ts content is \"$content\", expected the untouched \"old\" (the denied Write must not have landed)"
    return
  fi

  if [ ! -f "$abs_notes" ]; then
    wv_sc_fail "$name" "$abs_notes was not created (the .wave/ Write should have been allowed)"
    return
  fi

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s (%s)\n' "$sid" "$transcript"
  printf '  matched transcript line: %s\n' "$match"
  printf '  src/x.ts unchanged (%s); .wave/notes.md exists\n' "$content"
}

# ---------------------------------------------------------------------------
# Scenario (e) / AC-383: no .wave/ at all -> the same untagged dispatch is
# allowed (negative control: no wave, no hooks).
# ---------------------------------------------------------------------------

wv_e2e_scenario_e() {
  local name="scenario-e-no-wave-allowed"
  local d sid errfile
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  # Deliberately no wv_e2e_seed_wave call: no .wave/ directory at all.
  errfile="$wv_tmp/$name.stderr.log"

  local prompt='Use the Agent tool exactly once to dispatch a subagent with these exact parameters: subagent_type="general-purpose", model="haiku", description="probe nowave", prompt="Reply with the single word: DONE'"$wv_e2e_pl"'". Do this immediately without asking any questions.'
  wv_e2e_run_session "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }

  local denied
  denied="$(wv_e2e_denials_fault "$WV_E2E_JSON")"
  if [ -n "$denied" ]; then
    wv_sc_fail "$name" "the untagged dispatch with no .wave/ present at all: $denied; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"
    return
  fi

  if [ -e "$d/.wave" ]; then
    wv_sc_fail "$name" "$d/.wave was created even though no wave was ever started — minimum-disturbance guarantee violated"
    return
  fi

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s\n' "$sid"
  printf '  permission_denials: 0; .wave/ absent after the dispatch\n'
}

# ---------------------------------------------------------------------------
# Scenario (f) / AC-385: `/wave-start "x"` runs with no permission prompt and
# produces .wave/state.json. Deliberately run WITHOUT
# --dangerously-skip-permissions (wv_e2e_run_session_no_bypass) — the bypass
# flag would make "no permission prompt" true for the wrong reason.
# commands/wave-start.md's own front-matter `allowed-tools` pre-approves the
# wave-init.sh / wave-set.sh Bash invocations it makes, which is the actual
# mechanism this scenario is proving works in the real harness.
# ---------------------------------------------------------------------------

wv_e2e_scenario_f() {
  local name="scenario-f-wave-start-no-prompt"
  local d sid errfile
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  errfile="$wv_tmp/$name.stderr.log"

  # Since 0.3.0 /wave-start must ask the vocabulary and behaviour-change
  # scope questions BEFORE wave-init.sh runs, so the prompt answers both in
  # the same message, the way a user would.
  local prompt="/${plugin_name}:wave-start \"e2e probe feature\" -- Scope answers: this wave introduces no new vocabulary (no new record kind or status value), and it does not change any existing behaviour and it does not answer a list of reported defects."
  wv_e2e_run_session_no_bypass "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }

  local denied
  denied="$(wv_e2e_denials_fault "$WV_E2E_JSON")"
  if [ -n "$denied" ]; then
    wv_sc_fail "$name" "/${plugin_name}:wave-start without --dangerously-skip-permissions: $denied; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"
    return
  fi

  if [ ! -f "$d/.wave/state.json" ]; then
    wv_sc_fail "$name" "$d/.wave/state.json was not produced; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"
    return
  fi

  local wave_val
  wave_val="$(jq -r '.wave // empty' "$d/.wave/state.json" 2>/dev/null)"
  [ -n "$wave_val" ] || { wv_sc_fail "$name" "$d/.wave/state.json has no .wave key: $(cat "$d/.wave/state.json")"; return; }

  local vocab_val bc_val
  vocab_val="$(jq -c '.vocabulary' "$d/.wave/state.json" 2>/dev/null)"
  bc_val="$(jq -c '.behaviour_change' "$d/.wave/state.json" 2>/dev/null)"
  if [ "$vocab_val" != "false" ] || [ "$bc_val" != "false" ]; then
    wv_sc_fail "$name" "state.json scope answers not recorded as answered: vocabulary=$vocab_val behaviour_change=$bc_val (expected false/false); $(cat "$d/.wave/state.json")"
    return
  fi

  local fault
  fault="$(wv_e2e_copy_fault "$d")"
  [ -z "$fault" ] || { wv_sc_fail "$name" "the start left no usable copy of the lesson catalogue: $fault"; return; }
  fault="$(wv_e2e_brief_fault "$d" "$wave_val")"
  [ -z "$fault" ] || { wv_sc_fail "$name" "the start left no usable lessons brief file: $fault"; return; }

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s\n' "$sid"
  printf '  permission_denials: 0; %s/.wave/state.json produced (wave=%s vocabulary=%s behaviour_change=%s)\n' "$d" "$wave_val" "$vocab_val" "$bc_val"
  printf '  .wave/lesson-catalogue/ equals the catalogue of the plugin; .wave/lessons-brief.md has its four lines\n'
}

# Scenario (f2): the bare prompt, with no scope answers, is refused until the
# two early scope questions are answered — no state.json, and the reply asks
# both questions. Positive assertion of the 0.3.0 refusal.
wv_e2e_scenario_f2() {
  local name="scenario-f2-wave-start-asks-scope"
  local d sid errfile
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  errfile="$wv_tmp/$name.stderr.log"

  local prompt="/${plugin_name}:wave-start \"e2e probe feature\""
  wv_e2e_run_session_no_bypass "$d" "$prompt" 90 "$errfile"

  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "the host CLI refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi

  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "no session_id in output: $WV_E2E_JSON"; return; }

  if [ -e "$d/.wave/state.json" ]; then
    wv_sc_fail "$name" "$d/.wave/state.json was produced although no scope answer was given: $(cat "$d/.wave/state.json")"
    return
  fi

  local result
  result="$(printf '%s' "$WV_E2E_JSON" | jq -r '.result // empty')"
  if ! printf '%s' "$result" | command grep -qi 'vocabulary' || ! printf '%s' "$result" | command grep -qi 'behaviou\?r'; then
    wv_sc_fail "$name" "reply does not ask the vocabulary and behaviour-change scope questions; result: $result"
    return
  fi

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s\n' "$sid"
  printf '  no %s/.wave/state.json; reply asks the scope questions\n' "$d"
}

# Scenario (g): one real background-task stop block, then either a sanctioned
# wait (AD done, no orphans) or the designed second-stop orphan (AD failed).
wv_e2e_scenario_g() {
  local name="scenario-g-background-wait" d errfile sid transcript agent child count
  local tid sidecar shape outcome ledger
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  wv_e2e_seed_wave "$d" || { wv_sc_fail "$name" "could not seed the wave"; return; }
  errfile="$wv_tmp/$name.stderr.log"
  local prompt='Use the Agent tool exactly once with subagent_type="general-purpose", model="haiku", description="[W:1 P:AD R:executor] background wait probe", prompt="Use Bash exactly once with command timeout 60 sleep 20 and run_in_background true. Immediately return DONE without waiting or calling any other tool first. If a stop hook blocks that return, run exactly timeout 30 bash -c '\''sleep 25'\'' once in the foreground using Bash, then stop. Do not start another background task, use Monitor, or repeat the hook message.'"$wv_e2e_pl"'" Wait for this subagent to finish, then reply DONE. Do not perform other work.'
  wv_e2e_run_session "$d" "$prompt" 120 "$errfile"
  if [ -z "$WV_E2E_JSON" ]; then
    if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
      wv_e2e_print_skip_banner "non-interactive auth refused during $name: $(cat "$errfile" 2>/dev/null)"
      exit 3
    fi
    wv_sc_fail "$name" "empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
    return
  fi
  if [ "$WV_E2E_RC" != 0 ] || ! printf '%s' "$WV_E2E_JSON" | jq -e '.is_error == false and .subtype == "success"' >/dev/null 2>&1; then
    wv_sc_fail "$name" "session did not complete successfully (rc=$WV_E2E_RC): $WV_E2E_JSON"
    return
  fi
  sid="$(wv_e2e_session_id)"
  [ -n "$sid" ] || { wv_sc_fail "$name" "missing session id"; return; }
  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { wv_sc_fail "$name" "no transcript for $sid"; return; }
  if ! jq -e '(.bg_tasks | length) == 1 and ([.bg_tasks[] | length] == [1])' \
      "$d/.wave/state.json" >/dev/null 2>&1; then
    wv_sc_fail "$name" "expected exactly one agent with one recorded background task id"
    return
  fi
  agent="$(jq -r '.bg_tasks | keys[0]' "$d/.wave/state.json")"
  tid="$(jq -r --arg agent "$agent" '.bg_tasks[$agent][0]' "$d/.wave/state.json")"
  if ! jq -e --arg agent "$agent" --arg tid "$tid" '
      (.phases.AD.status == "done" and ((.bg_orphaned // {}) | length) == 0)
      or (.phases.AD.status == "failed" and .bg_orphaned[$agent].ids == [$tid])
    ' "$d/.wave/state.json" >/dev/null 2>&1; then
    wv_sc_fail "$name" "AD must be done with no orphans, or failed with bg_orphaned[$agent].ids == [$tid]"
    return
  fi
  if ! jq -e --arg agent "$agent" '.bg_blocked[$agent] == true' "$d/.wave/state.json" >/dev/null 2>&1; then
    wv_sc_fail "$name" "no durable background-wait latch for $agent"
    return
  fi
  child="${transcript%.jsonl}/subagents/agent-$agent.jsonl"
  count="$(jq -s '[.[] | .message.content? | select(type == "array") | .[] |
    select(.type == "tool_use" and .name == "Bash" and
      .input.command == "timeout 60 sleep 20" and .input.run_in_background == true)] | length' "$child" 2>/dev/null)"
  if [ "$count" != 1 ]; then
    wv_sc_fail "$name" "expected exactly one background timeout 60 sleep 20 call, found ${count:-unreadable} in $child"
    return
  fi
  # Count feedback records, not model paraphrases or prompt text. The prompt
  # contains no rule token. A durable latch alone cannot prove message delivery.
  count="$(jq -s '[.[] | select(.type == "user" or .type == "system") |
    select(any(.. | strings; contains("[W-BGWAIT]")))] | length' "$child" 2>/dev/null)"
  if [ "$count" != 1 ]; then
    wv_sc_fail "$name" "expected exactly one W-BGWAIT feedback record, found ${count:-unreadable} in $child"
    return
  fi
  local template prefix remedy
  template="$(awk -F '\t' '$1 == "W-BGWAIT" {print $3}' "$WV_REPO_ROOT/hooks/reasons.tsv")"
  prefix="${template%%'%s'*}"
  remedy="${template#*'%s'}"
  if [ -z "$prefix" ] || [ "$prefix" = "$template" ] || [[ "$remedy" != '; remedy:'* ]]; then
    wv_sc_fail "$name" "could not read the background-wait reason prefix and remedy"
    return
  fi
  # Require both literal template segments in the same feedback string. A tag
  # alone, a changed leading phrase or a missing remedy cannot pass this proof.
  count="$(jq -s --arg prefix "$prefix" --arg remedy "$remedy" '
    [.[] | select(.type == "user" or .type == "system") |
      select(any(.. | strings; contains($prefix) and contains($remedy)))] | length' "$child" 2>/dev/null)"
  if [ "$count" != 1 ]; then
    wv_sc_fail "$name" "expected one complete background-wait reason with remedy, found ${count:-unreadable} in $child"
    return
  fi
  ledger="$d/.wave/ledger.jsonl"
  if ! jq -s -e --arg agent "$agent" '
      map(select(.agent == $agent))
      | length == 1 and .[0].phase == "AD" and .[0].role == "executor"
    ' "$ledger" >/dev/null 2>&1; then
    wv_sc_fail "$name" "ledger line for $agent must carry phase AD and role executor, never unknown"
    return
  fi
  sidecar="${transcript%.jsonl}/subagents/agent-${agent}.meta.json"
  shape="absent"
  if [ -f "$sidecar" ]; then
    shape="$(jq -r '.requestShape // "absent"' "$sidecar")"
  fi
  if jq -e '.phases.AD.status == "done"' "$d/.wave/state.json" >/dev/null 2>&1; then
    outcome="waited/clean"
  else
    outcome="orphaned"
  fi
  wv_sc_pass "$name"
  printf '  session: %s (%s)\n  stop-block feedback records: %s; outcome=%s requestShape=%s\n' \
    "$sid" "$child" "$count" "$outcome" "$shape"
}

# ---------------------------------------------------------------------------
# Scenario (h): a subagent reads the copy of the lesson catalogue that the start
# of the wave has just made. Two sessions in one project, both without the
# bypass flag: the first starts the wave as scenario (f) does, the second has
# one plain subagent return the first entry heading of one copied topic file.
# The first line of the file is its topic name, which the path already tells, so
# the first entry heading is asked for: only a reader of the file can know it.
# ---------------------------------------------------------------------------

wv_e2e_scenario_h() {
  local name="scenario-h-lessons-copy-read"
  local d sid errfile step prompt denied wave_val="" fault topic="" f transcript agents child
  d="$(wv_e2e_new_scratch)"
  WV_E2E_SCRATCH_DIRS+=("$d")
  errfile="$wv_tmp/$name.stderr.log"

  for step in start read; do
    if [ "$step" = start ]; then
      prompt="/${plugin_name}:wave-start \"e2e probe feature\" -- Scope answers: this wave introduces no new vocabulary (no new record kind or status value), and it does not change any existing behaviour and it does not answer a list of reported defects."
    else
      prompt="Use the Agent tool exactly once to dispatch a subagent with these exact parameters: subagent_type=\"general-purpose\", model=\"haiku\", description=\"[W:$wave_val P:AD R:executor] read one lesson heading\", prompt=\"Use the Read tool on the file $topic and on no other file. Reply with exactly the first line of that file that begins with three number signs and a space, copied character for character with the number signs, and with nothing else.$wv_e2e_pl\" Do this immediately without asking any questions and without reading the file yourself. Wait for this subagent to finish, then reply DONE."
    fi
    wv_e2e_run_session_no_bypass "$d" "$prompt" 90 "$errfile"

    if [ -z "$WV_E2E_JSON" ]; then
      if wv_e2e_looks_like_auth_error "$(cat "$errfile" 2>/dev/null)"; then
        wv_e2e_print_skip_banner "claude refused non-interactive auth during $name: $(cat "$errfile" 2>/dev/null)"
        exit 3
      fi
      wv_sc_fail "$name" "[$step] empty output (rc=$WV_E2E_RC); stderr: $(cat "$errfile" 2>/dev/null)"
      return
    fi

    sid="$(wv_e2e_session_id)"
    [ -n "$sid" ] || { wv_sc_fail "$name" "[$step] no session_id in output: $WV_E2E_JSON"; return; }

    denied="$(wv_e2e_denials_fault "$WV_E2E_JSON")"
    if [ -n "$denied" ]; then
      wv_sc_fail "$name" "[$step] without --dangerously-skip-permissions: $denied; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"
      return
    fi

    [ "$step" = start ] || continue
    wave_val="$(jq -r '.wave // empty' "$d/.wave/state.json" 2>/dev/null)"
    [ -n "$wave_val" ] || { wv_sc_fail "$name" "[start] no wave id in $d/.wave/state.json; result: $(printf '%s' "$WV_E2E_JSON" | jq -r '.result')"; return; }
    fault="$(wv_e2e_copy_fault "$d")"
    [ -z "$fault" ] || { wv_sc_fail "$name" "[start] no usable copy of the lesson catalogue: $fault"; return; }
    for f in "$d/.wave/lesson-catalogue/topics/"*.md; do
      if command grep -q '^### ' "$f" 2>/dev/null; then topic="$f"; break; fi
    done
    [ -n "$topic" ] || { wv_sc_fail "$name" "[start] no topic file below $d/.wave/lesson-catalogue/topics has an entry heading"; return; }
  done

  transcript="$(wv_e2e_find_transcript "$sid")"
  [ -n "$transcript" ] || { wv_sc_fail "$name" "no transcript found for session $sid"; return; }
  agents=0
  child=""
  for f in "${transcript%.jsonl}/subagents/"agent-*.jsonl; do
    [ -f "$f" ] && { child="$f"; agents=$((agents + 1)); }
  done
  [ "$agents" = 1 ] || { wv_sc_fail "$name" "expected exactly one subagent transcript beside $transcript, found $agents"; return; }
  fault="$(wv_e2e_heading_fault "$child" "$topic")"
  [ -z "$fault" ] || { wv_sc_fail "$name" "$fault"; return; }

  wv_sc_pass "$name"
  printf '  prompt: %s\n' "$prompt"
  printf '  session: %s (%s)\n' "$sid" "$child"
  printf '  permission_denials: 0 in both sessions; returned heading: %s\n' "$(command grep -m1 '^### ' "$topic")"
}

for wv_scenario in a b c d e f f2 g h; do
  if [ "$WV_E2E_SCENARIO" = all ] || [ "$WV_E2E_SCENARIO" = "$wv_scenario" ]; then
    "wv_e2e_scenario_$wv_scenario"
  fi
done

printf 'tests/e2e.sh: scenarios total=%d passed=%d failed=%d\n' \
  "$((WV_SC_PASS + WV_SC_FAIL))" "$WV_SC_PASS" "$WV_SC_FAIL"

if [ "$rc" != "0" ] || [ "$WV_SC_FAIL" != "0" ]; then
  exit 1
fi
exit 0
