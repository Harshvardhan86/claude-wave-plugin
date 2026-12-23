#!/usr/bin/env bash
# tests/cases/init-approvals-archived.sh -- an approval belongs to the wave it
# was given in.
#
#   A start moves every file of .wave/approvals/ except scope.md to
#   .wave/archive/<previous start>-approvals/ (unknown-<time>-approvals/
#   without an earlier state), byte for byte, and then records the scope answers
#   in scope.md as before. A refused start moves nothing, and no empty archive
#   folder is made. The real dispatch hook, run on the new wave, refuses what
#   an approval of the earlier wave had allowed. The call is a line that is
#   exactly wv_archive_earlier_wave; it also moves the ledger and the state,
#   and init-earlier-wave-archived judges those and the refusals.
#
# The real scripts and the real hook run from a small stand-in plugin tree.
# Every planted fault is a wrapper with the same command line that calls the
# real script and then spoils one thing; it must change the outcome and must be
# caught.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

work="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")" || { fail "no scratch folder"; exit 1; }
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$work"'

# No git setting and no variable of the user or of the machine reaches a start.
GIT_CONFIG_GLOBAL="$work/gitconfig"
: > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

S1="2001-02-03T04:05:06Z"
# The five kinds of approval, a second bug-fix approval of another phase and a
# file whose name fits no kind: "every file except scope.md". In the order ls
# gives them in the C locale.
GIVEN="bf-BC.md bf-SEA.md budget-TDE-GREEN.md dr-open.md green-visual.md note.txt rerun-AC-executor.md"

# ---- the stand-in plugin ------------------------------------------------
stand="$work/plugin"
mkdir -p "$stand/scripts" "$stand/hooks" "$stand/.claude-plugin" "$stand/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts/." "$stand/scripts/" || fail "could not copy scripts/"
cp -R "$WV_REPO_ROOT/hooks/." "$stand/hooks/" || fail "could not copy hooks/"
cp "$WV_REPO_ROOT/.claude-plugin/plugin.json" "$stand/.claude-plugin/" || fail "could not copy the manifest"
cat="$stand/framework/lessons"
printf '# shell\n\n### L-0001 Quote every expansion\n' > "$cat/topics/shell.md"
printf 'shell\tDoes the task edit a script?\n' > "$cat/topics.tsv"
printf 'L-0003\tmerged into L-0001\n' > "$cat/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$cat/project-lessons-template.md"

# The same plugin without the archive step: what a start prints without it.
nostep="$work/nostep"
cp -R "$stand" "$nostep" || fail "could not copy the stand-in plugin"
lessons_plant "$nostep/scripts/wave-init.sh" <<'PY' || fail "the plugin without the archive step was not made"
import sys
path = sys.argv[1]
with open(path, "rb") as handle:
    lines = handle.read().split(b"\n")
assert lines.count(b"wv_archive_earlier_wave") == 1
lines.remove(b"wv_archive_earlier_wave")
with open(path, "wb") as handle:
    handle.write(b"\n".join(lines))
PY

# ---- helpers --------------------------------------------------------------
TREE="$stand"
PROB="$work/problems"
OUT="$work/outcome"
P=""
START_RC=0
START_ERR=""

bad() { printf '%s %s\n' "$1" "$2" >> "$PROB"; }

norm() { sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z/<t>/g; s/[0-9]{8}T[0-9]{6}Z/<t>/g'; }

outcome() {
  # approvals/ and archive/ (state files left out) plus the last exit code.
  local f
  {
    printf 'exit %s\n' "$START_RC"
    while IFS= read -r f; do
      if [ -d "$f" ]; then
        printf 'dir %s\n' "$(printf '%s' "${f#"$P"/}" | norm)"
      else
        printf 'file %s %s\n' "$(printf '%s' "${f#"$P"/}" | norm)" "$(norm < "$f" | sha256sum | cut -c1-16)"
      fi
    done < <(find "$P/.wave/approvals" "$P/.wave/archive" ! -name '*-state.json' 2>/dev/null | LC_ALL=C sort)
  } >> "$OUT"
}

newproj() {
  P="$(realpath "$(mktemp -d "$work/proj.XXXXXX")")"
  git -C "$P" init -q
  git -C "$P" config user.email "wave-test@example.invalid"
  git -C "$P" config user.name "Wave Test Harness"
  : > "$P/README.md"
  git -C "$P" add README.md
  git -C "$P" commit -q -m init || bad SETUP "could not make the first commit of a new project"
}

start() {
  # start <wave id> <extra arguments...> in $P with the scripts of $TREE.
  local id="$1"; shift
  local errf="$work/start.err"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-init.sh" --wave "$id" --mode full \
      --ui --no-cr --no-vocabulary --no-behaviour-change --feature sample "$@" > "$work/start.out" 2> "$errf" )
  START_RC=$?
  START_ERR="$(cat "$errf")"
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

printed() {
  # printed -- what the last start in $P wrote, without paths and times, and
  # without the lines that name what was moved to the archive.
  { printf 'stdout:\n'; cat "$work/start.out"; printf 'stderr:\n'; cat "$work/start.err"; } \
    | sed "s|$P|<p>|g" | sed '\|^wave-init\.sh: archived .*<p>/\.wave/archive/|d' | norm
}

quiet_start() {
  # quiet_start <label> <wave id> <arguments...> -- the start prints what the
  # same start of the plugin without the archive step prints, and no line more
  # than the ones that name what was moved to the archive.
  local label="$1" keep_p="$P" keep_tree="$TREE" want got; shift
  rm -rf "$work/twin"; cp -a "$keep_p" "$work/twin"
  P="$(realpath "$work/twin")"; TREE="$nostep"
  start "$@"
  want="$(printed)"
  P="$keep_p"; TREE="$keep_tree"
  start "$@"
  got="$(printed)"
  if [ "$want" = "$got" ]; then
    printf 'printed as without the step\n' >> "$OUT"
  else
    bad NOISE "$label: the start printed something else than without the archive step: [$got]"
    printf 'printed something else\n' >> "$OUT"
  fi
}

edit_state() {
  jq "$1" "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json" \
    || bad SETUP "could not edit the state file"
}

give_all() {
  # the files of $GIVEN, each with its own bytes.
  mkdir -p "$P/.wave/approvals"
  printf 'approved: fix the findings\n' > "$P/.wave/approvals/bf-BC.md"
  printf 'approved: one more budget, no final newline' > "$P/.wave/approvals/budget-TDE-GREEN.md"
  printf 'RESOLVED: the open question\n' > "$P/.wave/approvals/dr-open.md"
  printf 'approved: the screens were looked at\n' > "$P/.wave/approvals/green-visual.md"
  printf 'approved: one more round\n\n' > "$P/.wave/approvals/rerun-AC-executor.md"
  printf 'approved: fix the findings of the silent-error scan\n' > "$P/.wave/approvals/bf-SEA.md"
  printf 'a note the user left beside the approvals\n' > "$P/.wave/approvals/note.txt"
}

keep_given() {
  rm -rf "$work/given"; mkdir -p "$work/given"
  local f
  for f in $GIVEN; do cp "$P/.wave/approvals/$f" "$work/given/$f"; done
}

archives() { find "$P/.wave/archive" -maxdepth 1 -name '*-approvals' 2>/dev/null | LC_ALL=C sort; }

check_archived() {
  # check_archived <label> <pattern of the folder name>
  local label="$1" pattern="$2" dirs d f have
  have="$(ls -A "$P/.wave/approvals" 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')"
  [ "$have" = "scope.md " ] || bad LEFT "$label: want only scope.md in .wave/approvals/, got [$have]"
  dirs="$(archives)"
  d="$(printf '%s\n' "$dirs" | head -n 1)"
  if [ -z "$d" ] || [ "$(printf '%s\n' "$dirs" | command grep -c .)" != "1" ]; then
    bad ARCHIVE "$label: want one folder .wave/archive/$pattern, got [$dirs] (the approvals of the earlier wave were not archived)"
    return
  fi
  # shellcheck disable=SC2254
  case "$(basename "$d")" in
    $pattern) : ;;
    *) bad ARCHIVE "$label: the archive folder is $(basename "$d"), want $pattern" ;;
  esac
  for f in $GIVEN; do
    cmp -s "$work/given/$f" "$d/$f" || bad BYTES "$label: $f is missing from the archive folder or differs from the file that was given"
  done
  have="$(ls -A "$d" | LC_ALL=C sort | tr '\n' ' ')"
  [ "$have" = "$(printf '%s ' $GIVEN)" ] || bad SCOPE "$label: the archive folder holds [$have], want [$GIVEN] only"
}

check_scope() {
  # check_scope <label> <old scope.md> <new start time>
  local f="$P/.wave/approvals/scope.md" n
  if [ ! -f "$f" ]; then bad SCOPE "$1: missing .wave/approvals/scope.md"; return; fi
  n="$(wc -c < "$2")"
  head -c "$n" "$f" | cmp -s - "$2" || bad SCOPE "$1: scope.md lost or changed its old lines"
  command grep -qxF "$3 ui=true" "$f" || bad SCOPE "$1: scope.md did not gain the answers of the new wave"
}

# ---- the dispatch hook ------------------------------------------------------
DENIED=""

dispatch() {
  # dispatch <phase> <wave> -- runs the real pre-agent.sh on the current state.
  # DENIED is the rule id of a refusal, "none" when the dispatch passed.
  local phase="$1" wave="$2" out code
  cp "$P/.wave/state.json" "$work/state.keep"
  out="$(cd "$P" && jq -cn --arg d "[W:$wave P:$phase R:executor] do the work" '{
      session_id: "s", transcript_path: "transcript.jsonl", cwd: ".",
      hook_event_name: "PreToolUse", tool_name: "Agent", tool_use_id: "t",
      permission_mode: "default",
      tool_input: {description: $d, prompt: "Do the thing.", subagent_type: "general-purpose", model: "sonnet"}
    }' | env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/hooks/pre-agent.sh" 2> "$work/hook.err")"
  code=$?
  printf 'RAN scripts/hooks/pre-agent.sh %s exit=%s\n' "$name" "$code" >> "$log"
  cp "$work/state.keep" "$P/.wave/state.json"
  [ "$code" = "0" ] || bad SETUP "the dispatch hook ended $code for $phase: $(cat "$work/hook.err")"
  DENIED="$(printf '%s' "$out" | jq -r 'select(.hookSpecificOutput.permissionDecision == "deny") | .hookSpecificOutput.permissionDecisionReason' 2>/dev/null \
    | command grep -oE '^\[W-[A-Z0-9-]+\]' | tr -d '[]')"
  [ -n "$DENIED" ] || DENIED=none
}

expect_dispatch() {
  # expect_dispatch <tag> <label> <phase> <wave> <rule or none>
  dispatch "$3" "$4"
  [ "$DENIED" = "$5" ] || bad "$1" "$2: dispatch of $3: want $5, got $DENIED"
  printf 'dispatch %s %s %s\n' "$2" "$3" "$DENIED" >> "$OUT"
}

reach_bug_fix() {
  # The same position in any wave: everything up to the bug scan is done, one
  # role has used its two rounds, one phase is far over its budget, the design
  # review left one item open and the bug scan has findings.
  local f="$WV_TESTS_DIR/fixtures/state/p2-bc.json"
  jq --slurpfile f "$f" '.phases = $f[0].phases | .rounds = {"AC/executor": 2} | .behaviour_change = false' \
    "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json" \
    || bad SETUP "could not seed the phase map"
  mkdir -p "$P/.wave/findings"
  printf 'FINDINGS: 3\n' > "$P/.wave/findings/BC.md"
  printf 'OPEN: one question\n' > "$P/.wave/dr.md"
  printf '{"phase":"TDE-GREEN","output":999999}\n' > "$P/.wave/ledger.jsonl"
}

# ---- scenarios -------------------------------------------------------------

earlier_wave() {
  # wave 1 with the five approvals, closed, its start time S1.
  newproj
  start 1
  [ "$START_RC" = "0" ] || bad SETUP "first start ended $START_RC: $START_ERR"
  give_all
  keep_given
  cp "$P/.wave/approvals/scope.md" "$work/scope.old" 2>/dev/null || bad SETUP "the first start wrote no scope.md"
}

sc_closed() {
  earlier_wave
  reach_bug_fix
  # control: without the approvals the hook refuses each of the five dispatches
  local f
  mkdir -p "$work/aside"
  for f in $GIVEN; do mv "$P/.wave/approvals/$f" "$work/aside/$f"; done
  expect_dispatch SETUP "no approval" BC 1 W-VISUAL
  expect_dispatch SETUP "no approval" AC 1 W-ROUND
  expect_dispatch SETUP "no approval" TDE-GREEN 1 W-BUDGET
  expect_dispatch SETUP "no approval" TDE-RED 1 W-DR-OPEN
  cp "$work/aside/green-visual.md" "$P/.wave/approvals/"
  expect_dispatch SETUP "no bug-fix approval" BF-BC 1 W-BF-APPROVAL
  for f in $GIVEN; do [ -f "$work/aside/$f" ] && mv "$work/aside/$f" "$P/.wave/approvals/$f"; done
  expect_dispatch SETUP "earlier wave" BF-BC 1 none
  expect_dispatch SETUP "earlier wave" BC 1 none
  expect_dispatch SETUP "earlier wave" AC 1 none
  expect_dispatch SETUP "earlier wave" TDE-GREEN 1 none
  expect_dispatch SETUP "earlier wave" TDE-RED 1 none
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-close.sh" > /dev/null 2>&1 )
  edit_state ".started = \"$S1\""

  quiet_start "closed wave" 2
  [ "$START_RC" = "0" ] || bad SETUP "second start ended $START_RC: $START_ERR"
  check_archived "closed wave" "${S1}-approvals"
  check_scope "closed wave" "$work/scope.old" "$(jq -r .started "$P/.wave/state.json")"
  outcome

  reach_bug_fix
  expect_dispatch HOOK "new wave" BC 2 W-VISUAL
  # the visual gate stands before the bug-fix gate, so BF-BC names it first
  expect_dispatch HOOK "new wave" BF-BC 2 W-VISUAL
  expect_dispatch HOOK "new wave" AC 2 W-ROUND
  expect_dispatch HOOK "new wave" TDE-GREEN 2 W-BUDGET
  expect_dispatch HOOK "new wave" TDE-RED 2 W-DR-OPEN

  # an approval given in the new wave opens its gate as before
  printf 'approved in wave 2\n' > "$P/.wave/approvals/green-visual.md"
  expect_dispatch HOOK "new wave, visual approved" BC 2 none
  expect_dispatch HOOK "new wave, visual approved" BF-BC 2 W-BF-APPROVAL
  printf 'approved in wave 2\n' > "$P/.wave/approvals/bf-BC.md"
  expect_dispatch HOOK "new wave, both approved" BF-BC 2 none
}

sc_forced() {
  earlier_wave
  edit_state ".started = \"$S1\""
  quiet_start "active wave replaced with --force" 2 --force
  [ "$START_RC" = "0" ] || bad SETUP "forced start ended $START_RC: $START_ERR"
  check_archived "active wave replaced with --force" "${S1}-approvals"
  check_scope "active wave replaced with --force" "$work/scope.old" "$(jq -r .started "$P/.wave/state.json")"
  outcome
}

sc_no_state() {
  newproj
  give_all
  keep_given
  printf 'old answer line\n' > "$P/.wave/approvals/scope.md"
  cp "$P/.wave/approvals/scope.md" "$work/scope.old"
  quiet_start "no earlier state" 1
  [ "$START_RC" = "0" ] || bad SETUP "start without an earlier state ended $START_RC: $START_ERR"
  check_archived "no earlier state" "unknown-*-approvals"
  check_scope "no earlier state" "$work/scope.old" "$(jq -r .started "$P/.wave/state.json")"
  outcome
}

sc_refused() {
  local label before
  earlier_wave
  for label in active argument; do
    before="$(cd "$P/.wave" && find approvals archive | LC_ALL=C sort; cd "$P/.wave/approvals" && sha256sum ./*)"
    case "$label" in
      active) start 2 ;;
      argument) start 2 --no-such-flag ;;
    esac
    [ "$START_RC" != "0" ] || bad SETUP "refusal ($label): the start was not refused"
    [ "$before" = "$(cd "$P/.wave" && find approvals archive | LC_ALL=C sort; cd "$P/.wave/approvals" && sha256sum ./*)" ] \
      || bad REFUSED "$label: a refused start moved or changed an approval or the archive"
    outcome
  done
}

sc_nothing() {
  # nothing to archive: only scope.md there, then an empty folder.
  newproj
  start 1
  [ "$START_RC" = "0" ] || bad SETUP "first start ended $START_RC: $START_ERR"
  edit_state '.status = "closed"'
  start 2
  [ "$START_RC" = "0" ] || bad SETUP "start over scope.md only ended $START_RC: $START_ERR"
  [ -z "$(archives)" ] || bad EMPTY "only scope.md in approvals/, yet an approvals archive folder was made"
  outcome
  edit_state '.status = "closed"'
  rm -f "$P/.wave/approvals/scope.md"
  start 3
  [ "$START_RC" = "0" ] || bad SETUP "start over an empty approvals folder ended $START_RC: $START_ERR"
  [ -z "$(archives)" ] || bad EMPTY "an empty approvals folder, yet an approvals archive folder was made"
  outcome
  # a second start after one that archived: the folder count stays at one
  give_all
  edit_state '.status = "closed"'
  start 4
  edit_state '.status = "closed"'
  start 5
  [ "$(archives | command grep -c .)" = "1" ] \
    || bad SECOND "want one approvals archive folder after a start that archived and one with nothing to archive, got $(archives | command grep -c .)"
  outcome
}

sc_same() {
  # Two earlier waves with the same start time: both approvals must survive.
  newproj
  start 1
  [ "$START_RC" = "0" ] || bad SETUP "first start ended $START_RC: $START_ERR"
  printf 'approved: in the first of two waves\n' > "$P/.wave/approvals/bf-BC.md"
  edit_state ".status = \"closed\" | .started = \"$S1\""
  start 2
  [ "$START_RC" = "0" ] || bad SETUP "second start ended $START_RC: $START_ERR"
  printf 'approved: in the second of two waves\n' > "$P/.wave/approvals/bf-BC.md"
  edit_state ".status = \"closed\" | .started = \"$S1\""
  start 3
  [ "$START_RC" = "0" ] || bad SETUP "third start ended $START_RC: $START_ERR"
  local t
  for t in 'approved: in the first of two waves' 'approved: in the second of two waves'; do
    command grep -rqxF -- "$t" "$P/.wave/archive" 2>/dev/null \
      || bad SAME "'$t' is in no file of .wave/archive/ after two starts with the same start time"
  done
  outcome
}

# ---- the call in the script --------------------------------------------------
init="$WV_REPO_ROOT/scripts/wave-init.sh"
calls="$(command grep -cx 'wv_archive_earlier_wave' "$init")"
old="$(command grep -cx 'wv_archive_approvals' "$init")"
[ "$old" = "0" ] || fail "scripts/wave-init.sh: the line 'wv_archive_approvals' must be gone, found $old"
if [ "$calls" != "1" ]; then
  fail "scripts/wave-init.sh: missing call: want exactly one line that is 'wv_archive_earlier_wave', found ${calls:-none}"
else
  at_call="$(command grep -nx 'wv_archive_earlier_wave' "$init" | cut -d: -f1)"
  at_refusal="$(command grep -n 'an active wave already exists' "$init" | head -n 1 | cut -d: -f1)"
  at_build="$(command grep -n '^state_tmp="\$(mktemp ' "$init" | cut -d: -f1)"
  if [ -z "$at_refusal" ] || [ -z "$at_build" ]; then
    fail "scripts/wave-init.sh: missing anchor: the refusal of an active wave, or the line that begins the new state (state_tmp=)"
  elif [ "$at_call" -le "$at_refusal" ] || [ "$at_call" -ge "$at_build" ]; then
    fail "scripts/wave-init.sh: wv_archive_earlier_wave (line $at_call) must stand after line $at_refusal and before line $at_build"
  fi
fi

# ---- the real scripts ------------------------------------------------------
for sc in sc_closed sc_forced sc_no_state sc_refused sc_nothing sc_same; do
  : > "$PROB"; : > "$OUT"
  "$sc"
  cp "$OUT" "$work/real-$sc.out"
  while IFS= read -r line; do
    fail "real scripts: $line"
  done < "$PROB"
done

# ---- planted faults --------------------------------------------------------
plant_tree() {
  # plant_tree <id> ; the wrapper body on standard input. $real is the script.
  local d="$work/plant-$1"
  rm -rf "$d"; cp -R "$stand" "$d" || return 1
  cp "$d/scripts/wave-init.sh" "$d/scripts/wave-init.real.sh" || return 1
  BODY="$(cat)" REAL="wave-init" lessons_plant "$d/scripts/wave-init.sh" <<'PY' || { fail "plant $1: not planted"; return 1; }
import os
import sys
head = '#!/usr/bin/env bash\nset -u\nreal="$(dirname "$0")/%s.real.sh"\n' % os.environ["REAL"]
with open(sys.argv[1], "w") as handle:
    handle.write(head + os.environ["BODY"] + "\n")
PY
  bash -n "$d/scripts/wave-init.sh" || { fail "plant $1: the wrapper does not parse"; return 1; }
}

judge() {
  # judge <id> <scenario> <tag>...  -- the plant must start its waves as the
  # real script does, and every tag must turn red.
  local id="$1" sc="$2" tag; shift 2
  : > "$PROB"; : > "$OUT"; TREE="$work/plant-$id"; "$sc"
  TREE="$stand"
  if command grep -q '^SETUP ' "$PROB"; then
    fail "plant $id: the changed copy did not start a wave: $(command grep -m1 '^SETUP ' "$PROB")"
    return
  elif [ "$(command grep '^exit ' "$work/real-$sc.out")" != "$(command grep '^exit ' "$OUT")" ]; then
    fail "plant $id: a start of the changed copy ends otherwise than with the real script"
    return
  elif cmp -s "$work/real-$sc.out" "$OUT"; then
    fail "plant $id: not planted -- the changed copy behaves like the real script (the behaviour it spoils does not exist)"
    return
  fi
  for tag in "$@"; do
    command grep -q "^$tag " "$PROB" || fail "plant $id: not caught by the $tag check"
  done
}

# K45: no archive step -- whatever was archived is put back.
plant_tree K45 <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  for d in .wave/archive/*-approvals; do
    [ -d "$d" ] || continue
    mv "$d"/* .wave/approvals/ && rmdir "$d"
  done
fi
exit $rc
EOF
judge K45 sc_closed ARCHIVE HOOK

# K46: scope.md moved as well (its old lines leave the folder).
plant_tree K46 <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  for d in .wave/archive/*-approvals; do
    [ -d "$d" ] && [ -f .wave/approvals/scope.md ] && mv .wave/approvals/scope.md "$d/"
  done
fi
exit $rc
EOF
judge K46 sc_closed SCOPE

# K47: the files deleted instead of moved.
plant_tree K47 <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] && rm -rf .wave/archive/*-approvals
exit $rc
EOF
judge K47 sc_closed ARCHIVE

# K48: the step runs before the refusal.
plant_tree K48 <<'EOF'
started="$(jq -r '.started // empty' .wave/state.json 2>/dev/null)"
d=".wave/archive/${started:-unknown-early}-approvals"
for f in .wave/approvals/*; do
  [ -f "$f" ] || continue
  [ "${f##*/}" = "scope.md" ] && continue
  mkdir -p "$d" && mv "$f" "$d/"
done
exec bash "$real" "$@"
EOF
judge K48 sc_refused REFUSED

# An empty archive folder where there is nothing to archive.
plant_tree empty-folder <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  found=0
  for d in .wave/archive/*-approvals; do [ -d "$d" ] && found=1; done
  [ "$found" = "0" ] && mkdir -p .wave/archive/nothing-approvals
fi
exit $rc
EOF
judge empty-folder sc_nothing EMPTY

# only the five known file names are moved
plant_tree known-names <<'EOF'
bash "$real" "$@"; rc=$?
for d in .wave/archive/*-approvals; do
  for f in bf-SEA.md note.txt; do [ -f "$d/$f" ] && mv "$d/$f" .wave/approvals/; done
done
exit $rc
EOF
judge known-names sc_closed LEFT BYTES

# only the five name patterns are moved
plant_tree known-patterns <<'EOF'
bash "$real" "$@"; rc=$?
for d in .wave/archive/*-approvals; do
  [ -f "$d/note.txt" ] && mv "$d/note.txt" .wave/approvals/
done
exit $rc
EOF
judge known-patterns sc_closed LEFT BYTES

# a second set of approvals lands on the folder of the first
plant_tree reused-folder <<'EOF'
bash "$real" "$@"; rc=$?
for d in .wave/archive/*.[0-9]-approvals; do
  [ -d "$d" ] || continue
  mv -f "$d"/* "${d%.[0-9]-approvals}-approvals/" && rmdir "$d"
done
exit $rc
EOF
judge reused-folder sc_same SAME

# a line for each approval on one of the two streams
for stream in 1 2; do
  plant_tree "noise-$stream" <<EOF
for f in .wave/approvals/*; do
  [ -f "\$f" ] && [ "\${f##*/}" != "scope.md" ] && printf 'moved %s\n' "\${f##*/}" >&$stream
done
exec bash "\$real" "\$@"
EOF
  judge "noise-$stream" sc_closed NOISE
done

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
