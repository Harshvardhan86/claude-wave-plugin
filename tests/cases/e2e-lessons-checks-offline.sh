#!/usr/bin/env bash
# tests/cases/e2e-lessons-checks-offline.sh
#
# The lesson scenarios of tests/e2e.sh are paid live sessions, so no gate runs
# them. What they accept is decided by a few shell functions of that file. This
# case cuts those functions out of it by name and runs them offline, against
# folders, transcripts and results made by hand: a good state that must give no
# fault, then one planted fault at a time, each of which must be reported in its
# own words. No session is started: each function that would start one is run
# with 'timeout' and the host CLI replaced by a recorder of their words.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

e2e="$WV_REPO_ROOT/tests/e2e.sh"
work="$(mktemp -d "$WV_RUN_TMP/e2e-offline.XXXXXX")" || exit 1
wv_on_exit "rm -rf $(printf '%q' "$work")"
printf 'RAN tests/e2e.sh %s exit=0\n' "$name" >> "$log"

# ---- cutting the functions out ---------------------------------------------

cut_fn() {
  # cut_fn <file> <function name> — prints the function, from the line
  # 'name() {' to the next line that is only '}'. 1 unless there is exactly one.
  awk -v head="$2() {" '
    $0 == head { seen++; on = 1 }
    on { print }
    on && $0 == "}" { on = 0; closed++ }
    END { if (seen != 1 || closed != 1) exit 1 }' "$1"
}

: > "$work/readers.sh"
for fn in wv_e2e_denials_fault wv_e2e_copy_fault wv_e2e_brief_fault wv_e2e_heading_fault; do
  cut_fn "$e2e" "$fn" >> "$work/readers.sh" \
    || { fail "tests/e2e.sh has no function $fn (renamed, missing or defined twice)"; exit 1; }
done
bash -n "$work/readers.sh" || { fail "the functions cut out of tests/e2e.sh are not whole"; exit 1; }
# shellcheck disable=SC1090,SC1091
source "$work/readers.sh"

sed 's/^wv_e2e_denials_fault() {$/wv_e2e_denials_renamed() {/' "$e2e" > "$work/renamed.sh"
cut_fn "$work/renamed.sh" wv_e2e_denials_fault > /dev/null \
  && fail "a renamed function is still found, so a missing check would go unseen"

expect() {
  # expect <state> <words of the fault, empty for none> <what the check printed>
  if [ -z "$2" ]; then
    [ -z "$3" ] || fail "good state '$1' is reported: $3"
  else
    case "$3" in
      *"$2"*) : ;;
      *) fail "planted state '$1' is not reported as '$2'; the check printed: ${3:-nothing}" ;;
    esac
  fi
}

# ---- the copy and the brief file -------------------------------------------

plug="$work/plugin"
mkdir -p "$plug/framework/lessons/topics"
printf 'alpha\n\n### L-0001 must A sample heading\n- Check: a sample check\n' > "$plug/framework/lessons/topics/alpha.md"
printf 'alpha\tsample\tsample\tIs it a sample?\n' > "$plug/framework/lessons/topics.tsv"
printf 'L-0002\tmerged\n' > "$plug/framework/lessons/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$plug/framework/lessons/project-lessons-template.md"

good="$work/good"
copy_of() { printf '%s/.wave/lesson-catalogue' "$1"; }
brief_of() { printf '%s/.wave/lessons-brief.md' "$1"; }
write_brief() {
  # write_brief <project> <wave line> <topics line> <project lessons line> <template line>
  printf '%s\n' "$2" "$3" "$4" "$5" > "$(brief_of "$1")"
}
new_project() {
  # new_project <folder> — a project as a good start of wave 7 leaves it
  local copy
  copy="$(copy_of "$1")"
  mkdir -p "$copy"
  cp -R "$plug/framework/lessons/." "$copy/"
  printf 'Copied from the plugin.\n' > "$copy/COPY"
  write_brief "$1" 'wave: 7' "topics: $copy/topics/" "project lessons: $1/.wave/lessons.md" \
    "template: $copy/project-lessons-template.md"
}
new_project "$good"
copy_fault() { WV_REPO_ROOT="$plug" wv_e2e_copy_fault "$1"; }

expect 'a good copy' '' "$(copy_fault "$good")"
expect 'a good brief file' '' "$(wv_e2e_brief_fault "$good" 7)"

n=0
spoiled_copy() {
  # spoiled_copy <state> <words> <command, run inside the copy folder>
  local p
  n=$((n + 1))
  p="$work/copy-$n"
  new_project "$p"
  ( cd "$(copy_of "$p")" && eval "$3" ) || { fail "state '$1' could not be planted"; return; }
  expect "$1" "$2" "$(copy_fault "$p")"
}
spoiled_copy 'no copy' 'lesson-catalogue/topics is not a folder' 'rm -rf ../lesson-catalogue'
spoiled_copy 'no COPY file' 'COPY is missing' 'rm COPY'
spoiled_copy 'a changed topic file' 'differs from the topic files' 'printf "more\n" >> topics/alpha.md'
spoiled_copy 'a copy without the map' 'topics.tsv of the plugin' 'rm topics.tsv'
spoiled_copy 'a copy without retired.tsv' 'retired.tsv of the plugin' 'rm retired.tsv'
spoiled_copy 'a copy without the template' 'project-lessons-template.md of the plugin' 'rm project-lessons-template.md'
spoiled_copy 'a changed map' 'topics.tsv of the plugin' 'printf "more\n" >> topics.tsv'

spoiled_brief() {
  # spoiled_brief <state> <words> <line number> <what the line says instead>
  local p
  n=$((n + 1))
  p="$work/brief-$n"
  new_project "$p"
  awk -v at="$3" -v new="$4" 'NR == at { print new; next } { print }' "$(brief_of "$p")" > "$p/brief.new"
  mv "$p/brief.new" "$(brief_of "$p")"
  expect "$1" "$2" "$(wv_e2e_brief_fault "$p" 7)"
}
p="$work/no-brief"
new_project "$p"
rm "$(brief_of "$p")"
expect 'no brief file' 'was not produced' "$(wv_e2e_brief_fault "$p" 7)"
p="$work/short-brief"
new_project "$p"
printf 'wave: 7\n' > "$(brief_of "$p")"
expect 'a brief file of one line' 'has 1 line(s)' "$(wv_e2e_brief_fault "$p" 7)"
spoiled_brief 'a brief file of another wave' 'names wave 70' 1 'wave: 70'
spoiled_brief 'a brief file with another topics folder' 'does not name the copied topics folder' 2 "topics: $plug/framework/lessons/topics/"
spoiled_brief 'a brief file with a relative project lessons path' 'names no absolute path' 3 'project lessons: .wave/lessons.md'
spoiled_brief 'a brief file with another template' 'does not name the copied template' 4 "template: $plug/framework/lessons/project-lessons-template.md"
spoiled_brief 'a brief file with a wrong key' 'line 3 of' 3 'lessons: /tmp/sample.md'

# ---- the returned heading --------------------------------------------------

topic="$(copy_of "$good")/topics/alpha.md"
heading='### L-0001 must A sample heading'

transcript() {
  # transcript <file> <prompt> <path read> <did the read fail: true|false> <reply>
  {
    jq -n -c --arg t "$2" '{type:"user",message:{content:$t}}'
    jq -n -c --arg p "$3" '{type:"assistant",message:{content:[{type:"tool_use",id:"call-1",name:"Read",input:{file_path:$p}}]}}'
    jq -n -c --argjson e "$4" '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"call-1",is_error:$e,content:"sample"}]}}'
    jq -n -c --arg t "$5" '{type:"assistant",message:{content:[{type:"text",text:$t}]}}'
  } > "$1"
}
child="$work/child.jsonl"
heading_state() {
  # heading_state <state> <words> <prompt> <path read> <read failed> <reply>
  transcript "$child" "$3" "$4" "$5" "$6"
  expect "$1" "$2" "$(wv_e2e_heading_fault "$child" "$topic")"
}
heading_state 'a good transcript' '' 'Read the file.' "$topic" false "$heading"
heading_state 'a failed call for another file' '' 'Read the file.' "$topic" false "$heading"
jq -n -c '{type:"assistant",message:{content:[{type:"tool_use",id:"call-2",name:"Read",input:{file_path:"/tmp/other.md"}}]}}' >> "$child"
jq -n -c '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"call-2",is_error:true,content:"sample"}]}}' >> "$child"
expect 'a failed call for another file' '' "$(wv_e2e_heading_fault "$child" "$topic")"
heading_state 'one refused read, heading in the reply' 'was refused or failed' 'Read the file.' "$topic" true "$heading"
heading_state 'a reply without a heading' 'did not return the first entry heading' 'Read the file.' "$topic" false 'DONE'
heading_state 'the heading in the prompt' 'already in the prompt' "Return $heading" "$topic" false "$heading"
heading_state 'the file never opened' 'never opened' 'Read the file.' /tmp/other.md false "$heading"
expect 'no transcript' 'has no transcript' "$(wv_e2e_heading_fault "$work/absent.jsonl" "$topic")"

# ---- the permission decisions ----------------------------------------------

expect 'a result with no permission decision' '' "$(wv_e2e_denials_fault '{"result":"x","permission_denials":[]}')"
expect 'a result with one permission decision' '1 permission decision(s)' \
  "$(wv_e2e_denials_fault '{"result":"x","permission_denials":[{"tool_name":"Read"}]}')"
expect 'a result without the field' 'has no list .permission_denials' "$(wv_e2e_denials_fault '{"result":"x"}')"
expect 'a result whose field is no list' 'has no list .permission_denials' "$(wv_e2e_denials_fault '{"permission_denials":null}')"
expect 'a result that is no JSON' 'has no list .permission_denials' "$(wv_e2e_denials_fault 'sample text')"

# ---- the two session functions ---------------------------------------------

stubs="$work/stubs"
mkdir -p "$stubs"
# A last guard: should a changed function reach the host CLI by a way that the
# shell functions below do not cover, it finds this file first and starts nothing.
printf '#!/usr/bin/env bash\nprintf "%%s\\0" claude "$@" > "$WV_SAID"\n' > "$stubs/claude"
chmod +x "$stubs/claude"

flags_fault() {
  # flags_fault <copy of tests/e2e.sh> [session function] [bypass: no|yes] —
  # runs the session function with a recorder in place of the programs, and
  # prints what its words lack. Default: the function without the bypass flag.
  local fn="${2:-wv_e2e_run_session_no_bypass}" bypass="${3:-no}"
  local body said="$work/said" i sources=0 passed=no
  local -a words=()
  body="$(cut_fn "$1" "$fn")" || { printf 'no function %s' "$fn"; return; }
  rm -f "$said"
  (
    export WV_SAID="$said" PATH="$stubs:$PATH"
    timeout() { printf '%s\0' "$@" > "$WV_SAID"; }
    claude() { printf '%s\0' claude "$@" > "$WV_SAID"; }
    eval "$body"
    "$fn" "$work" 'sample prompt' 5 "$work/session.err"
  )
  [ -s "$said" ] || { printf 'the function ran no session that could be recorded'; return; }
  mapfile -d '' -t words < "$said"
  for i in "${!words[@]}"; do
    case "${words[$i]}" in
      --dangerously-skip-permissions)
        [ "$bypass" = yes ] || { printf 'the session passes the bypass flag'; return; }
        passed=yes ;;
      --setting-sources=) sources=1 ;;
      --setting-sources=*) printf 'the session loads settings'; return ;;
      --setting-sources)
        [ -z "${words[$((i + 1))]-unset}" ] || { printf 'the session loads settings'; return; }
        sources=1 ;;
    esac
  done
  [ "$sources" = 1 ] || { printf 'the session does not pass --setting-sources ""'; return; }
  [ "$passed" = "$bypass" ] || printf 'the session does not pass the bypass flag'
}

spoiled_e2e() {
  # spoiled_e2e <out file> <sed program> — a changed copy of tests/e2e.sh;
  # fails loudly when the program changes nothing.
  sed "$2" "$e2e" > "$1"
  ! cmp -s "$e2e" "$1" || { fail "the changed copy '$2' equals tests/e2e.sh: its anchor is gone"; return 1; }
}

anchor='--plugin-dir "\$WV_REPO_ROOT" --setting-sources ""'
expect 'the session function of tests/e2e.sh' '' "$(flags_fault "$e2e")"
spoiled_e2e "$work/n87.sh" "s/$anchor/--plugin-dir \"\$WV_REPO_ROOT\"/" \
  && expect 'no --setting-sources' 'does not pass --setting-sources' "$(flags_fault "$work/n87.sh")"
spoiled_e2e "$work/user.sh" "s/$anchor/--plugin-dir \"\$WV_REPO_ROOT\" --setting-sources user/" \
  && expect 'the settings of the user' 'the session loads settings' "$(flags_fault "$work/user.sh")"
spoiled_e2e "$work/bypass.sh" "s/$anchor/& --dangerously-skip-permissions/" \
  && expect 'the bypass flag added' 'passes the bypass flag' "$(flags_fault "$work/bypass.sh")"

# The function with the bypass flag, of scenarios a, b, c, d, e and g: the flag
# answers the permission prompts, it does not keep the hooks and rules of the
# developer's own settings out of the session.
with=wv_e2e_run_session
anchor_with='--dangerously-skip-permissions --setting-sources ""'
expect 'the session function with the bypass flag' '' "$(flags_fault "$e2e" "$with" yes)"
spoiled_e2e "$work/with-none.sh" "s/$anchor_with/--dangerously-skip-permissions/" \
  && expect 'no --setting-sources beside the bypass flag' 'does not pass --setting-sources' \
    "$(flags_fault "$work/with-none.sh" "$with" yes)"
spoiled_e2e "$work/with-user.sh" "s/$anchor_with/--dangerously-skip-permissions --setting-sources user/" \
  && expect 'the settings of the user beside the bypass flag' 'the session loads settings' \
    "$(flags_fault "$work/with-user.sh" "$with" yes)"

# ---- the scenarios use these checks ----------------------------------------
# A check that no scenario calls proves nothing about a live run.

uses_fault() {
  # uses_fault <copy of tests/e2e.sh> <scenario function> <function it calls...>
  local file="$1" scenario="$2" body fn
  shift 2
  body="$(cut_fn "$file" "$scenario" | command grep -v '^[[:space:]]*#')"
  [ -n "$body" ] || { printf 'no function %s' "$scenario"; return; }
  for fn in "$@"; do
    command grep -qE "(^|[^A-Za-z0-9_])$fn([^A-Za-z0-9_]|\$)" <<<"$body" \
      || { printf '%s does not call %s' "$scenario" "$fn"; return; }
  done
  command grep -qE '(^|[^A-Za-z0-9_])wv_e2e_run_session([^A-Za-z0-9_]|$)' <<<"$body" \
    && printf '%s runs a session with the bypass flag' "$scenario"
}

f_calls='wv_e2e_run_session_no_bypass wv_e2e_denials_fault wv_e2e_copy_fault wv_e2e_brief_fault'
h_calls='wv_e2e_run_session_no_bypass wv_e2e_denials_fault wv_e2e_copy_fault wv_e2e_heading_fault'
# shellcheck disable=SC2086
expect 'the calls of scenario f' '' "$(uses_fault "$e2e" wv_e2e_scenario_f $f_calls)"
# shellcheck disable=SC2086
expect 'the calls of scenario h' '' "$(uses_fault "$e2e" wv_e2e_scenario_h $h_calls)"
# shellcheck disable=SC2086
spoiled_e2e "$work/old-count.sh" 's/denied="\$(wv_e2e_denials_fault "\$WV_E2E_JSON")"/denied=""/' \
  && { expect 'scenario f without the count' 'does not call wv_e2e_denials_fault' "$(uses_fault "$work/old-count.sh" wv_e2e_scenario_f $f_calls)"
       expect 'scenario h without the count' 'does not call wv_e2e_denials_fault' "$(uses_fault "$work/old-count.sh" wv_e2e_scenario_h $h_calls)"; }
# shellcheck disable=SC2086
spoiled_e2e "$work/no-heading.sh" 's/fault="\$(wv_e2e_heading_fault "\$child" "\$topic")"/fault=""/' \
  && expect 'scenario h without the heading check' 'does not call wv_e2e_heading_fault' "$(uses_fault "$work/no-heading.sh" wv_e2e_scenario_h $h_calls)"

# ---- scenarios c and e judge refused calls by the shared check -------------
# Each is run as it stands, with every step around its judgement replaced, so
# that what it does with a result is seen and not only which names it holds.

judge() {
  # judge <copy of tests/e2e.sh> <wv_e2e_scenario_c_attempt|wv_e2e_scenario_e>
  # <result of the session> — prints the verdict of the scenario. Scenario c, let
  # past the refused calls, stops at the next step: it cannot tell the mode.
  local body
  body="$(cut_fn "$1" "$2")" || { printf 'no function %s' "$2"; return; }
  # The names set here are read by the body that eval brings in.
  # shellcheck disable=SC2034
  (
    result="$3"
    wv_tmp="$work" wv_e2e_pl="" WV_E2E_SCRATCH_DIRS=() WV_SC_C_MSG=""
    wv_e2e_new_scratch() { printf '%s' "$work/no-project"; }
    wv_e2e_seed_wave() { :; }
    wv_e2e_run_session() { WV_E2E_JSON="$result"; WV_E2E_RC=0; }
    wv_e2e_session_id() { printf 'sample'; }
    wv_e2e_find_transcript() { printf '%s' "$work/absent.jsonl"; }
    wv_e2e_dispatch_mode() { printf 'undetermined'; }
    wv_sc_pass() { printf 'PASS'; }
    wv_sc_fail() { printf 'FAIL %s' "$2"; }
    eval "$body"
    "$2"
    printf '%s' "$WV_SC_C_MSG"
  )
}

none='{"result":"x","permission_denials":[]}'
one='{"result":"x","permission_denials":[{"tool_name":"Task"}]}'
unlisted='{"result":"x"}'
for pair in 'c wv_e2e_scenario_c_attempt could not tell whether' 'e wv_e2e_scenario_e PASS'; do
  read -r letter scenario clean <<<"$pair"
  expect "scenario $letter goes on when nothing was refused" "$clean" "$(judge "$e2e" "$scenario" "$none")"
  expect "scenario $letter with one refused call" '1 permission decision(s)' "$(judge "$e2e" "$scenario" "$one")"
  expect "scenario $letter with a result without the list" 'is not known' "$(judge "$e2e" "$scenario" "$unlisted")"
  [ -s "$work/old-count.sh" ] \
    && expect "scenario $letter without the count lets a refused call by" "$clean" \
      "$(judge "$work/old-count.sh" "$scenario" "$one")"
done

own_count_fault() {
  # own_count_fault <copy of tests/e2e.sh> — the lines outside the shared check
  # that read the list of refused calls themselves.
  awk '$0 == "wv_e2e_denials_fault() {" { inside = 1 }
    inside { if ($0 == "}") inside = 0; next }
    !/^[[:space:]]*#/ && /jq[^#]*\.permission_denials/ { printf "line %d counts refused calls itself; ", NR }' "$1"
}
expect 'no scenario counts refused calls itself' '' "$(own_count_fault "$e2e")"
{ cat "$e2e"; printf '%s\n' "n=\"\$(printf '%s' \"\$WV_E2E_JSON\" | jq '.permission_denials | length')\""; } > "$work/own.sh"
expect 'a count of its own added' 'counts refused calls itself' "$(own_count_fault "$work/own.sh")"

exit $rc
