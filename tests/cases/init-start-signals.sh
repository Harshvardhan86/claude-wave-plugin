#!/usr/bin/env bash
# tests/cases/init-start-signals.sh -- a signal does not stop a start part way.
#
#   From the moment a start holds the wave lock to its end it ignores TERM, INT
#   and HUP. Whatever command such a signal arrives at, one of them or several,
#   the start ends 0: the state file is that of the new wave, the earlier wave
#   is in the archive as a whole, no temporary file stays, the lock is free and
#   the closing line is printed once. A signal before the lock ends the start as
#   before, with nothing changed.
#
# The real scripts and the real dispatch hook run from a stand-in plugin tree.
# Stand-ins for the programs a start calls stand on PATH; each sends a signal to
# the start at a chosen call and then does the real work. A start runs in a
# process group of its own, so that a signal to the group (what an interrupt key
# does) reaches the start and its programs and nothing else. Every wait has a
# ceiling. Planted faults are copies of the tree with one thing spoiled.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

work="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")" || { fail "no scratch folder"; exit 1; }
wv_on_exit 'chmod -R u+rwX "$work" 2>/dev/null; [ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$work"'

# No git setting and no variable of the user or of the machine reaches a start.
GIT_CONFIG_GLOBAL="$work/gitconfig"
: > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

S1="2001-02-03T04:05:06Z"
SPEND='{"agent":"agent-earlier-1","phase":"TDE-GREEN","role":"executor","output":999999}'
LATE='{"agent":"agent-earlier-2","phase":"TDE-GREEN","role":"executor","output":888888}'
FLAGS=(--mode full --no-ui --no-cr --no-vocabulary --no-behaviour-change --feature sample)

# ---- the stand-in plugin ------------------------------------------------
stand="$work/plugin"
mkdir -p "$stand/scripts" "$stand/hooks" "$stand/.claude-plugin" "$stand/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts/." "$stand/scripts/" || fail "could not copy scripts/"
cp -R "$WV_REPO_ROOT/hooks/." "$stand/hooks/" || fail "could not copy hooks/"
cp "$WV_REPO_ROOT/.claude-plugin/plugin.json" "$stand/.claude-plugin/" || fail "could not copy the manifest"
catalogue="$stand/framework/lessons"
printf '# shell\n\n### L-0001 Quote every expansion\n' > "$catalogue/topics/shell.md"
printf 'shell\tDoes the task edit a script?\n' > "$catalogue/topics.tsv"
printf 'L-0003\tmerged into L-0001\n' > "$catalogue/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$catalogue/project-lessons-template.md"

# ---- the stand-ins that send a signal -------------------------------------
# WV_SIG_AT is "<command> <pattern of one argument>": at that call the signal
# WV_SIG goes to the start before the real command runs, or with WV_SIG_AFTER=1
# after it ran; with WV_SIG_GROUP=1 to the whole group of the start. WV_SIG_WHEN
# is a file that must exist before the call counts. WV_SIG_FAIL names a call, in
# the same form, that is made to fail. With WV_SIG_ALL=1 every call made under
# the lock sends a signal, to the group, TERM, INT and HUP in turn. Every call is
# noted in WV_CALLS: before or after the lock, and which of the three signals the
# start and the stand-in ignore. "Under the lock" begins when flock returned 0.
# Nothing is signalled but a process whose second word is the path of the start.
mkdir -p "$work/bin-sig" "$work/real"
cat > "$work/bin-sig/.stand" <<EOF
#!$(command -v bash)
real_sleep="$(command -v sleep)"
EOF
cat >> "$work/bin-sig/.stand" <<'EOF'
cmd="${0##*/}"
real="$WV_REAL/$cmd"
p=$PPID top=""
while [ "$p" -gt 1 ]; do
  argv=()
  mapfile -d '' -t argv < "/proc/$p/cmdline"
  [ "${argv[1]:-}" = "$WV_SIG_SCRIPT" ] || break
  top=$p
  while read -r key value rest; do [ "$key" != "PPid:" ] || p=$value; done < "/proc/$p/status"
done
[ -n "$top" ] || exec "$real" "$@"

ignored() {
  # ignored <pid> -- "all" when TERM, INT and HUP are all ignored, else "not".
  local key value rest
  while read -r key value rest; do
    [ "$key" != "SigIgn:" ] || { (((16#$value & 0x4003) == 0x4003)) && echo all || echo not; }
  done < "/proc/$1/status"
}

matches() {
  # matches "<command> <pattern>" <arguments...>
  local at="$1" a; shift
  [ -n "$at" ] && [ "$cmd" = "${at%% *}" ] || return 1
  for a in "$@"; do
    # shellcheck disable=SC2254
    case "$a" in ${at#* }) return 0 ;; esac
  done
  return 1
}

send() {
  # send <signal> <1: to the group>
  local stat
  if [ -n "$2" ]; then
    read -r -a stat < "/proc/$top/stat"
    [ "${stat[4]}" = "$top" ] || { printf 'no-group\n' >> "$WV_CALLS"; return; }
    printf '%s %s\n' "$1" "$cmd" >> "$WV_SIG_MARK"
    kill -s "$1" -- "-$top"
  else
    printf '%s %s\n' "$1" "$cmd" >> "$WV_SIG_MARK"
    kill -s "$1" "$top"
  fi
  "$real_sleep" 0.1
}

held=before
[ ! -e "$WV_CALLS.locked" ] || held=under
printf '%s %s start=%s child=%s\n' "$held" "$cmd" "$(ignored "$top")" "$(ignored $$)" >> "$WV_CALLS"
printf '%s\n' "$$" >> "$WV_SIG_PIDS"

if matches "${WV_SIG_FAIL:-}" "$@"; then
  : > "$WV_SIG_FAILED"
  printf '%s: broken for this test\n' "$cmd" >&2
  exit 5
fi

sig="" group="${WV_SIG_GROUP:-}"
if [ -n "${WV_SIG_ALL:-}" ]; then
  if [ "$held" = "under" ]; then
    n=0
    [ ! -f "$WV_SIG_MARK" ] || while read -r _; do n=$((n + 1)); done < "$WV_SIG_MARK"
    all=(TERM INT HUP)
    sig="${all[n % 3]}" group=1
  fi
elif [ ! -s "$WV_SIG_MARK" ] && { [ -z "${WV_SIG_WHEN:-}" ] || [ -e "$WV_SIG_WHEN" ]; } && matches "${WV_SIG_AT:-}" "$@"; then
  sig="$WV_SIG"
fi

if [ "$cmd" = "flock" ]; then
  [ -z "$sig" ] || send "$sig" "$group"
  "$real" "$@"; code=$?
  [ "$code" != "0" ] || : > "$WV_CALLS.locked"
  exit "$code"
fi
[ -n "$sig" ] || exec "$real" "$@"
if [ -n "${WV_SIG_AFTER:-}" ]; then
  "$real" "$@"; code=$?
  send "$sig" "$group"
  exit "$code"
fi
send "$sig" "$group"
exec "$real" "$@"
EOF
chmod +x "$work/bin-sig/.stand"
for c in cat chmod cmp cp date dirname flock git grep jq mkdir mktemp mv realpath rm rmdir sed tail; do
  ln -s "$(command -v "$c")" "$work/real/$c" || fail "no program $c"
  ln -s .stand "$work/bin-sig/$c"
done

# ---- helpers --------------------------------------------------------------
TREE="$stand"
PROB="$work/problems"
P=""
START_RC=0
HAD=0
AT="" SIG=TERM AFTER="" GROUP="" WHEN="" FAILS="" ALL=""

bad() { printf '%s %s\n' "$1" "$2" >> "$PROB"; }

newproj() {
  P="$(realpath "$(mktemp -d "$work/proj.XXXXXX")")"
  git -C "$P" init -q
  git -C "$P" config user.email "wave-test@example.invalid"
  git -C "$P" config user.name "Wave Test Harness"
  : > "$P/README.md"
  git -C "$P" add README.md
  git -C "$P" commit -q -m init || bad SETUP "could not make the first commit of a new project"
}

plain_start() {
  # plain_start <wave id> <extra arguments...> -- no stand-in and no signal.
  local id="$1"; shift
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR timeout 60 bash "$TREE/scripts/wave-init.sh" \
      --wave "$id" "${FLAGS[@]}" "$@" > "$work/start.out" 2> "$work/start.err" )
  START_RC=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

holds() { ls -A "$1" 2>/dev/null | LC_ALL=C sort | tr '\n' ' '; }

lock_free() {
  # lock_free <label> -- asked at once, without waiting.
  flock -n "$P/.wave/lock" true || bad LOCK "$1: the wave lock cannot be taken right after the start ended"
}

wait_stand_ins() {
  local pid i
  while IFS= read -r pid; do
    for ((i = 0; i < 200; i++)); do kill -0 "$pid" 2>/dev/null || break; sleep 0.05; done
    ! kill -0 "$pid" 2>/dev/null || bad SETUP "$1: the stand-in $pid did not end"
  done < "$work/sig.pids"
}

sig_start() {
  # sig_start <label> <wave id> <extra arguments...> -- a start in $P with the
  # stand-ins, told by AT, SIG, AFTER, GROUP, WHEN, FAILS and ALL.
  local label="$1" id="$2"; shift 2
  rm -f "$work/sig.mark" "$work/sig.pids" "$work/calls" "$work/calls.locked" "$work/sig.failed"
  : > "$work/sig.pids"; : > "$work/sig.mark"; : > "$work/calls"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR PATH="$work/bin-sig:$PATH" WV_REAL="$work/real" \
      WV_SIG="$SIG" WV_SIG_AT="$AT" WV_SIG_AFTER="$AFTER" WV_SIG_GROUP="$GROUP" WV_SIG_WHEN="$WHEN" \
      WV_SIG_FAIL="$FAILS" WV_SIG_FAILED="$work/sig.failed" WV_SIG_ALL="$ALL" WV_SIG_MARK="$work/sig.mark" \
      WV_SIG_PIDS="$work/sig.pids" WV_CALLS="$work/calls" WV_SIG_SCRIPT="$TREE/scripts/wave-init.sh" \
      timeout 60 setsid -w env --default-signal=PIPE,INT,TERM,HUP \
      bash "$TREE/scripts/wave-init.sh" --wave "$id" "${FLAGS[@]}" "$@" \
      > "$work/start.out" 2> "$work/start.err" )
  START_RC=$?
  lock_free "$label"
  wait_stand_ins "$label"
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
  [ "$START_RC" != "124" ] || bad SETUP "$label: the start did not end within 60 seconds"
  ! command grep -qx no-group "$work/calls" || bad SETUP "$label: the start has no process group of its own"
  [ -z "$AT$ALL" ] || [ -s "$work/sig.mark" ] || bad SETUP "$label: no signal was sent; the start never ran that step"
}

DENIED=""
dispatch() {
  # dispatch <wave> -- the real pre-agent.sh for TDE-GREEN on the current state.
  local wave="$1" out code
  cp "$P/.wave/state.json" "$work/state.keep"
  jq --slurpfile f "$WV_TESTS_DIR/fixtures/state/p2-red.json" '.phases = $f[0].phases' \
    "$work/state.keep" > "$P/.wave/state.json" || bad SETUP "could not seed the phase map"
  out="$(cd "$P" && jq -cn --arg d "[W:$wave P:TDE-GREEN R:executor] make the tests pass" '{
      session_id: "s", transcript_path: "transcript.jsonl", cwd: ".",
      hook_event_name: "PreToolUse", tool_name: "Agent", tool_use_id: "t",
      permission_mode: "default",
      tool_input: {description: $d, prompt: "Do the thing.", subagent_type: "general-purpose", model: "sonnet"}
    }' | env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/hooks/pre-agent.sh" 2> "$work/hook.err")"
  code=$?
  printf 'RAN scripts/hooks/pre-agent.sh %s exit=%s\n' "$name" "$code" >> "$log"
  cp "$work/state.keep" "$P/.wave/state.json"
  [ "$code" = "0" ] || bad SETUP "the dispatch hook ended $code: $(cat "$work/hook.err")"
  DENIED="$(printf '%s' "$out" | jq -r 'select(.hookSpecificOutput.permissionDecision == "deny") | .hookSpecificOutput.permissionDecisionReason' 2>/dev/null \
    | command grep -oE '^\[W-[A-Z0-9-]+\]' | tr -d '[]')"
  [ -n "$DENIED" ] || DENIED=none
}

prepared() {
  # An ACTIVE wave 1 with two approvals and a ledger, and what a lessons step
  # left. Copies are kept to compare with the archive.
  newproj
  plain_start 1
  [ "$START_RC" = "0" ] || bad SETUP "the first start ended $START_RC: $(cat "$work/start.err")"
  printf 'approved: fix the findings\n' > "$P/.wave/approvals/bf-BC.md"
  printf 'RESOLVED: the open question\n' > "$P/.wave/approvals/dr-open.md"
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  jq ".started = \"$S1\"" "$P/.wave/state.json" > "$work/state.tmp" && cat "$work/state.tmp" > "$P/.wave/state.json" \
    || bad SETUP "could not edit the state file"
  rm -rf "$work/kept"
  mkdir -p "$work/kept"
  cp "$P/.wave/approvals/bf-BC.md" "$P/.wave/approvals/dr-open.md" "$P/.wave/ledger.jsonl" "$P/.wave/state.json" "$work/kept/" \
    || bad SETUP "could not copy what the earlier wave left"
  HAD="$(wc -l < "$P/.wave/approvals/scope.md")"
}

wave_tree() {
  # What a refused start must leave alone.
  (
    cd "$P/.wave" || exit 1
    local -a at=()
    local f
    for f in state.json approvals ledger.jsonl ledger.pending archive lessons-brief.md; do
      [ ! -e "$f" ] || at+=("$f")
    done
    find "${at[@]}" -printf '%y %p %l\n' | LC_ALL=C sort
    find "${at[@]}" -type f -exec sha256sum {} + | LC_ALL=C sort
  )
}

no_leftovers() {
  # no_leftovers <label> -- no temporary file or folder of a start stays.
  local got
  got="$(cd "$P" && ls -d .wave/.state-init.* .wave/.lesson-catalogue.* .wave/.commit-msg-* .wave/hooks/.commit-msg.* .git/hooks/.commit-msg.* 2>/dev/null | sed -E 's/\.[A-Za-z0-9]{6}$/.<x>/' | tr '\n' ' ')"
  [ -z "$got" ] || bad LEFT "$1: temporary files stay: [$got]"
}

finished() {
  # finished <label> <wave id> -- the start ran to its end and that wave is whole.
  local label="$1" id="$2" got
  [ "$START_RC" = "0" ] || bad STOPPED "$label: the start ended $START_RC, want 0"
  got="$(jq -r 'if type == "object" then .wave + " " + .status else type end' "$P/.wave/state.json" 2>/dev/null)"
  [ -s "$P/.wave/state.json" ] && [ "$got" = "$id active" ] \
    || bad STATE "$label: want the state of wave $id, active, got [${got:-$([ -e "$P/.wave/state.json" ] && echo 'an empty state file' || echo 'no state file')}]"
  got="$(command grep -cxF "wave-init.sh: wave $id started in full mode at $P/.wave/state.json" "$work/start.out")"
  [ "$got" = "1" ] || bad CLOSING "$label: want the closing line once, got $got"
  got="$(command grep -E 'interrupted|stopped early|unbound variable|syntax error|unexpected EOF' "$work/start.err" | tr '\n' ' ')"
  [ -z "$got" ] || bad SAID "$label: standard error says [$got]"
  got="$(head -n 1 "$P/.wave/lessons-brief.md" 2>/dev/null)"
  [ "$got" = "wave: $id" ] || bad BRIEF "$label: the lessons brief file is not the one of wave $id: [$got]"
  no_leftovers "$label"
}

new_wave_whole() {
  # new_wave_whole <label> -- wave 2 is whole and wave 1 is in the archive.
  local label="$1" f at got started
  finished "$label" 2
  for f in bf-BC.md dr-open.md ledger.jsonl state.json; do
    case "$f" in
      *.md) at="$P/.wave/archive/${S1}-approvals/$f" ;;
      *) at="$P/.wave/archive/${S1}-$f" ;;
    esac
    cmp -s "$work/kept/$f" "$at" || bad ARCHIVE "$label: the earlier $f is not whole in the archive"
  done
  got="$(holds "$P/.wave/approvals")"
  [ "$got" = "scope.md " ] || bad ARCHIVE "$label: want only scope.md in .wave/approvals/, got [$got]"
  started="$(jq -r .started "$P/.wave/state.json" 2>/dev/null)"
  got="$(tail -n +"$((HAD + 1))" "$P/.wave/approvals/scope.md" | command grep -c "^$started ")"
  [ "$got" = "4" ] || bad SCOPE "$label: want the four scope answers of wave 2 logged, got ${got:-0}"
  if [ -s "$P/.wave/state.json" ]; then
    dispatch 2
    [ "$DENIED" = "none" ] || bad HOOK "$label: the first dispatch of wave 2: want none, got $DENIED"
  else
    bad HOOK "$label: no state file is left, so the dispatch hook sees no wave"
  fi
}

aim() {
  # aim <signal> <command and pattern> [after] [group] -- where sig_start signals.
  SIG="$1" AT="$2" AFTER="" GROUP="" WHEN="" FAILS="" ALL=""
  local w
  for w in "${@:3}"; do
    case "$w" in after) AFTER=1 ;; group) GROUP=1 ;; esac
  done
}

# ---- scenarios -------------------------------------------------------------
sc_before_lock() {
  # control: before the lock a signal ends the start and nothing changes.
  local label="TERM before the lock is taken" before
  prepared
  before="$(wave_tree)"
  aim TERM 'flock -w'
  sig_start "$label" 2 --force
  [ "$START_RC" != "0" ] || bad EARLY "$label: the start ended 0"
  [ "$before" = "$(wave_tree)" ] || bad EARLY "$label: the wave folder changed"
  lock_free "$label, after its stand-in ended"
}

sc_ignored() {
  # At every program a start runs under the lock, the start and the program
  # ignore the three signals. A handler is not enough: the shell can lose a
  # trapped signal together with the command it is in.
  local label="signals ignored under the lock" got under
  prepared
  rm -f "$P/.git/hooks/commit-msg"
  aim TERM ''
  sig_start "$label" 2 --force
  [ "$START_RC" = "0" ] || bad SETUP "$label: the start ended $START_RC"
  under="$(command grep -c '^under ' "$work/calls")"
  [ "$under" -ge 10 ] || bad SETUP "$label: only $under calls were seen under the lock"
  got="$(command grep '^under ' "$work/calls" | command grep -c 'start=not')"
  [ "$got" = "0" ] || bad IGNORE "$label: at $got of $under calls the start does not ignore TERM, INT and HUP, first at [$(command grep -m1 '^under .*start=not' "$work/calls")]"
  got="$(command grep '^under ' "$work/calls" | command grep -c 'child=not')"
  [ "$got" = "0" ] || bad IGNORE "$label: $got of $under programs started under the lock do not ignore them"
  got="$(command grep '^before ' "$work/calls" | command grep -c 'start=all')"
  [ "$got" = "0" ] || bad EARLY "$label: the signals are ignored before the lock is held"
}

sc_first_build() {
  # sc_first_build <signal> -- a first start, signalled while the state is built.
  local label="first start, $1 while the state is built"
  newproj
  aim "$1" 'jq base_sha'
  sig_start "$label" 1
  finished "$label" 1
}
sc_first_term() { sc_first_build TERM; }
sc_first_hup() { sc_first_build HUP; }

forced() {
  # forced <label> <aim arguments...> -- a signalled forced start over wave 1.
  local label="$1"; shift
  prepared
  aim "$@"
  sig_start "$label" 2 --force
  new_wave_whole "$label"
}

sc_reading() { forced "TERM while the earlier state is read" TERM 'jq .status // empty'; }
sc_moving() { forced "TERM just after the first approval was moved" TERM 'mv */.wave/approvals/*' after; }
sc_moving_group() { forced "INT to the group during the move of the ledger" INT 'mv */.wave/archive/*-ledger.jsonl' after group; }
sc_building() { forced "TERM while the new state is built" TERM 'jq base_sha'; }
sc_building_group() { forced "INT to the group while the new state is built" INT 'jq base_sha' group; }
sc_installed() { forced "HUP just after the new state is installed" HUP 'mv */.wave/.state-init.*' after; }
sc_lessons() { forced "TERM during the copy of the lessons" TERM 'cp */topics/*'; }

sc_leftover() {
  # a folder a stopped earlier start left is removed; the signal arrives there.
  local label="TERM while an old temporary folder is removed"
  prepared
  mkdir -p "$P/.wave/.lesson-catalogue.old123/new"
  printf 'temporary folder of wave-init.sh\n' > "$P/.wave/.lesson-catalogue.old123/WAVE-INIT-SCRATCH"
  aim TERM 'rm */.lesson-catalogue.old123/new'
  sig_start "$label" 2 --force
  new_wave_whole "$label"
}

sc_hook_file() {
  # the commit guard is written by way of a temporary file in .git/hooks.
  local label="INT to the group just after the temporary file of the commit guard is made"
  prepared
  rm -f "$P/.git/hooks/commit-msg"
  aim INT 'mktemp */.git/hooks/.commit-msg.*' after group
  sig_start "$label" 2 --force
  new_wave_whole "$label"
  [ -x "$P/.git/hooks/commit-msg" ] || bad HOOKFILE "$label: the commit guard was not installed"
}

sc_drain() {
  # a ledger line that waits is joined to the archived ledger once, whenever a
  # signal arrives.
  local label="TERM to the group while a waiting ledger line is joined to the archived ledger" got
  prepared
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  printf '%s\n' "$LATE" >> "$work/kept/ledger.jsonl"
  aim TERM 'cat *-ledger.pending/*.json' after group
  sig_start "$label" 2 --force
  new_wave_whole "$label"
  [ -z "$(holds "$P/.wave/ledger.pending")" ] || bad PENDING "$label: the line that was added is still waiting"
  # the next start archives what is there; the line must be in the archive once.
  plain_start 3 --force
  got="$(cat "$P"/.wave/archive/*ledger.jsonl "$P/.wave/ledger.jsonl" 2>/dev/null | command grep -cxF "$LATE")"
  [ "$got" = "1" ] || bad PENDING "$label: after the next start the waiting line is $got times in the ledgers, want once"
}

sc_putback() {
  # an ordinary failure puts the earlier wave back; a signal to the group does
  # not cut that short.
  local label="INT to the group during the put-back of the state" before
  prepared
  before="$(wave_tree)"
  aim INT 'mv */.wave/state.json' group
  WHEN="$work/sig.failed" FAILS='jq base_sha'
  sig_start "$label" 2 --force
  [ "$START_RC" = "1" ] || bad PUTBACK "$label: the start ended $START_RC, want 1"
  [ -f "$P/.wave/state.json" ] || bad PUTBACK "$label: no state file is left, so no wave is active"
  [ "$before" = "$(wave_tree)" ] \
    || bad PUTBACK "$label: the wave folder changed: $(diff <(printf '%s\n' "$before") <(wave_tree) | command grep '^[<>]' | head -n 4 | tr '\n' ' ')"
  command grep -qxF "wave-init.sh: could not build $P/.wave/state.json (jq failed); the files of the earlier wave are where they were: remove the cause, then start again" "$work/start.err" \
    || bad PUTBACK "$label: the line of the refusal is missing: [$(tr '\n' ' ' < "$work/start.err")]"
  no_leftovers "$label"
}

sc_burst() {
  # a signal at every program the start runs under the lock, all three in turn.
  local label="a signal at every call under the lock" got
  prepared
  rm -f "$P/.git/hooks/commit-msg"
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  printf '%s\n' "$LATE" >> "$work/kept/ledger.jsonl"
  aim TERM ''
  ALL=1
  sig_start "$label" 2 --force
  new_wave_whole "$label"
  got="$(wc -l < "$work/sig.mark")"
  [ "$got" -ge 10 ] || bad BURST "$label: only $got signals were sent before the start ended"
}

sc_closing() {
  # The last thing a start does is to print its closing line. Its standard output
  # is a pipe that is already full, so the start stays at that line until the
  # pipe is read; the signal arrives after the lock was released.
  local label="TERM while the closing line is printed" fifo="$work/closing" w r job pid="" i got=""
  prepared
  rm -f "$fifo"
  mkfifo "$fifo" || { bad SETUP "$label: no pipe"; return; }
  exec {w}<> "$fifo"
  dd if=/dev/zero of="$fifo" bs=4096 oflag=nonblock 2>/dev/null
  dd if=/dev/zero of="$fifo" bs=1 oflag=nonblock 2>/dev/null
  ( cd "$P" && exec env -u CLAUDE_PROJECT_DIR timeout 60 env --default-signal=PIPE,INT,TERM,HUP \
      bash "$TREE/scripts/wave-init.sh" --wave 2 "${FLAGS[@]}" --force > "$fifo" 2> "$work/start.err" \
      < /dev/null {w}>&- ) &
  job=$!
  for ((i = 0; i < 600; i++)); do
    if [ "$(jq -r .wave "$P/.wave/state.json" 2>/dev/null)" = "2" ] && [ -f "$P/.wave/lessons-brief.md" ] \
      && command grep -qx 'wave: 2' "$P/.wave/lessons-brief.md" && flock -n "$P/.wave/lock" true; then
      break
    fi
    sleep 0.05
  done
  read -r pid _ < "/proc/$job/task/$job/children"
  if [ "$i" = "600" ] || [ -z "$pid" ]; then
    bad SETUP "$label: the start never came to its closing line"
  else
    kill -s TERM "$pid"
  fi
  exec {r}< "$fifo"
  exec {w}>&-
  timeout 60 tr -d '\0' <&"$r" > "$work/start.out"
  exec {r}<&-
  wait "$job"
  START_RC=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
  lock_free "$label"
  new_wave_whole "$label"
}

# ---- the real scripts ------------------------------------------------------
declare -A real_red=()
for sc in sc_before_lock sc_ignored sc_first_term sc_first_hup sc_reading sc_moving sc_moving_group \
  sc_building sc_building_group sc_installed sc_lessons sc_leftover sc_hook_file sc_drain sc_putback \
  sc_burst sc_closing; do
  : > "$PROB"
  "$sc"
  while IFS= read -r line; do
    fail "$sc: $line"
    real_red[$sc]=1
  done < "$PROB"
done

# ---- planted faults --------------------------------------------------------
judge() {
  # judge <id> <sed expression on the start script> <scenario> <tag>...
  local id="$1" expr="$2" sc="$3" tag d="$work/plant-$1"; shift 3
  if [ -n "${real_red[$sc]:-}" ]; then
    printf 'NOTE: plant %s not judged: the real script already fails %s\n' "$id" "$sc" >&2
    return
  fi
  rm -rf "$d"; cp -R "$stand" "$d" || { fail "plant $id: not planted"; return; }
  sed -i "$expr" "$d/scripts/wave-init.sh"
  ! cmp -s "$stand/scripts/wave-init.sh" "$d/scripts/wave-init.sh" || { fail "plant $id: the line to spoil is not there"; return; }
  : > "$PROB"; TREE="$d"; "$sc"; TREE="$stand"
  for tag in "$@"; do
    command grep -q "^$tag " "$PROB" || fail "plant $id: not caught by the $tag check"
  done
}

# a handler that does nothing is not the same as an ignored signal
judge handler-only "s/^trap '' TERM INT HUP\$/trap ':' TERM INT HUP/" sc_ignored IGNORE
# the signals get their default back before the closing line
judge restored-early "s/^wv_lock_release\$/trap - TERM INT HUP\\nwv_lock_release/" sc_closing STOPPED
# ignored from before the lock: a start that waits for the lock cannot be ended
judge ignored-too-early "s/^set -u\$/set -u\\ntrap '' TERM INT HUP/" sc_before_lock EARLY

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
