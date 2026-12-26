#!/usr/bin/env bash
# tests/cases/init-earlier-wave-archived.sh -- a new wave starts clean.
#
#   A start that replaces an earlier wave first moves what belonged to it to
#   .wave/archive/: every file of .wave/approvals/ except scope.md to
#   <previous start>-approvals/, the token ledger (pending lines drained into
#   it) to <previous start>-ledger.jsonl, the state to
#   <previous start>-state.json (unknown-<time>-... without an earlier state).
#   Nothing is made for a part that has nothing to move. When that cannot be
#   done as a whole, the start is refused: exit code not 0, nothing changed, no
#   line says "archived", and one line names the path and ends the advice with
#   "then start again". The call is a line that is exactly
#   wv_archive_earlier_wave.
#
#   Every way out leaves one of two states. A step after the archive that fails
#   (mktemp, jq, the last mv) puts the earlier wave back and refuses. An
#   approvals folder entry that may not be written, and a ledger, state or
#   waiting ledger file that is a link, refuse before anything is moved. A move that failed half way
#   names the copy; the put-back replaces nothing. A forced start over running
#   agents says on one line that their reports count in the new wave.
#
#   A reader of a start's output that goes away never stops it: the new wave
#   is whole. A refused first start names no earlier wave.
#
# The real scripts and the real dispatch hook run from a small stand-in plugin
# tree. A move is made to fail with a stand-in for mv on PATH that fails for
# one named file. Planted faults are wrappers that call the real script and
# spoil one thing; a plant is judged only when the real script passes its leg.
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
note() { printf 'NOTE: %s\n' "$*" >&2; }

work="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")" || { fail "no scratch folder"; exit 1; }
wv_on_exit 'chmod -R u+rwX "$work" 2>/dev/null; [ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$work"'

# No git setting and no variable of the user or of the machine reaches a start.
GIT_CONFIG_GLOBAL="$work/gitconfig"
: > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

S1="2001-02-03T04:05:06Z"
# One ledger line far above twice the budget of TDE-GREEN, and a second one.
SPEND='{"agent":"agent-earlier-1","phase":"TDE-GREEN","role":"executor","output":999999}'
LATE='{"agent":"agent-earlier-2","phase":"TDE-GREEN","role":"executor","output":888888}'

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

# The stand-in for mv. Every call is noted in WV_MV_LOG. It fails when one of
# its arguments matches WV_MV_FAIL; before that it writes a new file at
# WV_MV_REWRITE, as a user would in the meantime. An argument that matches
# WV_MV_HALF is moved half: the target is made, a.md leaves the source, it fails.
real_mv="$(command -v mv)"
mkdir -p "$work/bin"
cat > "$work/bin/mv" <<EOF
#!/usr/bin/env bash
[ -z "\${WV_MV_LOG:-}" ] || printf '%s\n' "\$*" >> "\$WV_MV_LOG"
src="" last=""
for a in "\$@"; do
  if [ -n "\${WV_MV_HALF:-}" ]; then
    # shellcheck disable=SC2254
    case "\$a" in \$WV_MV_HALF) src="\$a" ;; esac
  fi
  last="\$a"
done
if [ -n "\$src" ] && [ "\$src" != "\$last" ]; then
  printf 'hit\n' >> "\$WV_MV_MARK"
  cp -a -- "\$src" "\$last"
  rm -f -- "\$src/a.md"
  printf 'mv: cannot move: Permission denied\n' >&2
  exit 1
fi
if [ -n "\${WV_MV_SHORT:-}" ]; then
  src="" last=""
  for a in "\$@"; do
    # shellcheck disable=SC2254
    case "\$a" in \$WV_MV_SHORT) last="\$a" ;; *) src="\$a" ;; esac
  done
  if [ -n "\$last" ] && [ -f "\$src" ]; then
    printf 'hit\n' >> "\$WV_MV_MARK"
    head -c 20 -- "\$src" > "\$last"
    printf "mv: error writing '%s': File too large\n" "\$last" >&2
    exit 1
  fi
fi
if [ -n "\${WV_MV_FAILBACK:-}" ] && [ "\$1" = "--" ]; then
  case "\$2" in */.wave/archive/*) printf 'mv: cannot move: Permission denied\n' >&2; exit 1 ;; esac
fi
for a in "\$@"; do
  # shellcheck disable=SC2254
  case "\$a" in
    \$WV_MV_FAIL)
      printf 'hit\n' >> "\$WV_MV_MARK"
      [ -z "\${WV_MV_REWRITE:-}" ] || printf 'written again by the user\n' > "\$WV_MV_REWRITE"
      printf 'mv: cannot move: Permission denied\n' >&2
      exit 1 ;;
  esac
done
exec "$real_mv" "\$@"
EOF
chmod +x "$work/bin/mv"

# Stand-ins for mktemp and jq, each in a folder of its own so that only its leg
# meets it. mktemp fails only for the temporary state file, jq only for the call
# that builds the state (the one that is given the name base_sha).
real_mktemp="$(command -v mktemp)"
real_jq="$(command -v jq)"
mkdir -p "$work/bin-mktemp" "$work/bin-jq"
cat > "$work/bin-mktemp/mktemp" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in
    */.state-init.*)
      printf 'hit\n' >> "\$WV_MV_MARK"
      printf 'mktemp: failed to create file: Permission denied\n' >&2
      exit 1 ;;
  esac
done
exec "$real_mktemp" "\$@"
EOF
cat > "$work/bin-jq/jq" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  if [ "\$a" = "base_sha" ]; then
    printf 'hit\n' >> "\$WV_MV_MARK"
    printf 'jq: error: broken for this test\n' >&2
    exit 5
  fi
done
exec "$real_jq" "\$@"
EOF
chmod +x "$work/bin-mktemp/mktemp" "$work/bin-jq/jq"

# ---- helpers --------------------------------------------------------------
TREE="$stand"
PROB="$work/problems"
P=""
START_RC=0
MV_FAIL=""
MV_HALF=""
MV_REWRITE=""
MV_LOG=""
STUB=""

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

start() {
  # start <wave id> <extra arguments...> in $P with the scripts of $TREE.
  local id="$1" path="$PATH"; shift
  [ -z "$MV_FAIL$MV_HALF$MV_LOG" ] || path="$work/bin:$PATH"
  [ -z "$STUB" ] || path="$STUB:$path"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR PATH="$path" WV_MV_FAIL="$MV_FAIL" WV_MV_MARK="$work/mv.hit" \
      WV_MV_HALF="$MV_HALF" WV_MV_REWRITE="$MV_REWRITE" WV_MV_LOG="$MV_LOG" \
      bash "$TREE/scripts/wave-init.sh" --wave "$id" --mode full \
      --no-ui --no-cr --no-vocabulary --no-behaviour-change --feature sample "$@" \
      > "$work/start.out" 2> "$work/start.err" )
  START_RC=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

said() { cat "$work/start.out" "$work/start.err"; }

# The scratch folder carries the name of this case, which holds the word the
# checks look for, so it is written <w> before a line is searched.
plain() { sed "s|$work|<w>|g"; }

said_archived() { said | plain | command grep 'archived'; }

must_start() {
  # must_start <label> <wave id> <arguments...>
  local label="$1"; shift
  start "$@"
  [ "$START_RC" = "0" ] || bad SETUP "$label: the start ended $START_RC: $(cat "$work/start.err")"
}

edit_state() {
  jq "$1" "$P/.wave/state.json" > "$work/state.tmp" && cat "$work/state.tmp" > "$P/.wave/state.json" \
    || bad SETUP "could not edit the state file"
}

DENIED=""

dispatch() {
  # dispatch <wave> -- runs the real pre-agent.sh for TDE-GREEN on the current
  # state, its phases taken from the fixture of the budget cases. DENIED is the
  # rule id of a refusal, "none" when the dispatch passed.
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

expect_dispatch() {
  # expect_dispatch <tag> <label> <wave> <rule or none>
  dispatch "$3"
  [ "$DENIED" = "$4" ] || bad "$1" "$2: dispatch of TDE-GREEN: want $4, got $DENIED"
}

earlier_wave() {
  # wave 1, started at S1. The callers add what it leaves behind.
  newproj
  must_start "first wave" 1
}

close_wave() { edit_state ".status = \"closed\" | .started = \"$S1\""; }

leave_all() {
  # two approvals beside scope.md, and a ledger.
  printf 'approved: fix the findings\n' > "$P/.wave/approvals/bf-BC.md"
  printf 'RESOLVED: the open question\n' > "$P/.wave/approvals/dr-open.md"
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
}

holds() { ls -A "$1" 2>/dev/null | LC_ALL=C sort | tr '\n' ' '; }

same_file() {
  # same_file <tag> <label> <copy taken before> <file in the archive>
  if [ ! -f "$4" ]; then
    bad "$1" "$2: missing ${4#"$P"/} (the earlier wave's $1 was not archived)"
  elif ! cmp -s "$3" "$4"; then
    bad "$1" "$2: ${4#"$P"/} differs from what the earlier wave left"
  fi
}

check_lines() {
  # check_lines <label> -- a line that says "archived" names, by its full
  # path, an entry of .wave/archive/ that exists, and no two name the same one.
  local line e n t seen=" "
  while IFS= read -r line; do
    n=""
    for e in "$P"/.wave/archive/*; do
      [ -e "$e" ] || continue
      t="<w>${e#"$work"}"
      case "$line " in *"$t "* | *"$t/ "*) n="$t" ;; esac
    done
    if [ -z "$n" ]; then
      bad SAID "$1: a line says archived and names no existing entry of .wave/archive/: [$line]"
    else
      case "$seen" in *" $n "*) bad SAID "$1: two lines say that $n was archived" ;; esac
      seen="$seen$n "
    fi
  done < <(said_archived)
}

# ---- what a refused start must leave alone ---------------------------------
snap() {
  (
    cd "$P/.wave" || exit 1
    local -a at=()
    local f
    for f in state.json approvals ledger.jsonl ledger.pending archive lessons-brief.md .scorecard-printed; do
      if [ -e "$f" ] || [ -L "$f" ]; then at+=("$f"); fi
    done
    find "${at[@]}" -printf '%y %p %l\n' | LC_ALL=C sort
    find "${at[@]}" -type f -exec sha256sum {} + | LC_ALL=C sort
  )
}

check_refused() {
  # check_refused <label> <snapshot before> <path the line must hold> <word>
  local label="$1" before="$2" path="$3" word="$4" after
  [ "$START_RC" != "0" ] || bad REFUSED "$label: the start was not refused (exit 0)"
  after="$(snap)"
  [ "$before" = "$after" ] \
    || bad REFUSED "$label: something of the earlier wave changed: $(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | command grep '^[<>]' | head -n 4 | tr '\n' ' ')"
  if said_archived >/dev/null; then
    bad SAID "$label: a refused start says archived: [$(said_archived | head -n 1)]"
  fi
  command grep -F -- "$path" "$work/start.err" | command grep -F 'then start again' | command grep -qF -- "$word" \
    || bad REMEDY "$label: no line on standard error holds '$path', '$word' and 'then start again': [$(tr '\n' ' ' < "$work/start.err")]"
}

prepared() {
  # a closed earlier wave that left approvals and a ledger, and a marker.
  earlier_wave
  leave_all
  : > "$P/.wave/.scorecard-printed"
  close_wave
}

# ---- scenarios -------------------------------------------------------------

sc_budget() {
  # sc_budget [forced] -- the ledger and the state go to the archive, and the
  # new wave is not refused for the tokens of the earlier one.
  local label="closed wave" a="" forced="${1:-}"
  [ -z "$forced" ] || { label="active wave replaced with --force"; a="--force"; }
  earlier_wave
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  expect_dispatch SETUP "$label, earlier wave" 1 W-BUDGET
  if [ -z "$forced" ]; then close_wave; else edit_state ".started = \"$S1\""; fi
  cp "$P/.wave/ledger.jsonl" "$work/ledger.old"
  cp "$P/.wave/state.json" "$work/state.old"
  # shellcheck disable=SC2086
  must_start "$label" 2 $a
  [ ! -e "$P/.wave/ledger.jsonl" ] || bad LEDGER "$label: the new wave still has .wave/ledger.jsonl of the earlier one"
  same_file LEDGER "$label" "$work/ledger.old" "$P/.wave/archive/${S1}-ledger.jsonl"
  same_file STATE "$label" "$work/state.old" "$P/.wave/archive/${S1}-state.json"
  [ "$(jq -r .wave "$P/.wave/state.json")" = "2" ] || bad SETUP "$label: the state is not the one of wave 2"
  check_lines "$label"
  expect_dispatch HOOK "$label, first dispatch of the new wave" 2 none
  # control: the budget gate still counts what the new wave spends
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  expect_dispatch SETUP "$label, new wave with a spend of its own" 2 W-BUDGET
}

sc_forced() { sc_budget forced; }

sc_pending() {
  # pending ledger lines are drained before the ledger is archived.
  local kind label
  for kind in both pending-only; do
    label="pending lines ($kind)"
    earlier_wave
    : > "$work/want"
    if [ "$kind" = "both" ]; then
      printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
      printf '%s\n' "$SPEND" >> "$work/want"
    fi
    mkdir -p "$P/.wave/ledger.pending"
    printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
    printf '%s\n' "$LATE" >> "$work/want"
    close_wave
    must_start "$label" 2
    same_file LEDGER "$label" "$work/want" "$P/.wave/archive/${S1}-ledger.jsonl"
    [ -z "$(holds "$P/.wave/ledger.pending")" ] \
      || bad PENDING "$label: a pending line of the earlier wave is still in .wave/ledger.pending/"
    expect_dispatch HOOK "$label, first dispatch of the new wave" 2 none
  done
}

pending_wave() {
  # a closed earlier wave that left one approval and one pending ledger line.
  earlier_wave
  printf 'approved: fix the findings\n' > "$P/.wave/approvals/bf-BC.md"
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  close_wave
}

sc_pending_refused() {
  # a move fails after the pending lines: the ledger and the pending lines are
  # as they were, and the next start counts each line once.
  local label="a refused start with a pending line" before
  pending_wave
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  printf '%s\n%s\n' "$SPEND" "$LATE" > "$work/want"
  before="$(snap)"
  rm -f "$work/mv.hit"
  MV_FAIL='*/.wave/archive/*-state.json'
  start 2
  MV_FAIL=""
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never moved the state with mv"
  check_refused "$label" "$before" "$P/.wave/" ""
  must_start "$label, then a good start" 2
  same_file LEDGER "$label, then a good start" "$work/want" "$P/.wave/archive/${S1}-ledger.jsonl"
}

sc_drain_short() {
  # a file size limit cuts the adding of the pending lines: nothing is changed,
  # and the next start neither doubles nor cuts a line. Without the limit this
  # start runs (sc_pending).
  local label="adding the pending lines is cut short" before pad code
  pending_wave
  pad="$(printf '%0880d' 0)"
  printf '{"agent":"agent-earlier-1","phase":"AC","output":1,"n":"%s"}\n' "$pad" > "$P/.wave/ledger.jsonl"
  printf '{"agent":"agent-earlier-2","phase":"AC","output":2,"n":"%0300d"}\n' 0 > "$P/.wave/ledger.pending/agent-earlier-2.json"
  cat "$P/.wave/ledger.jsonl" "$P/.wave/ledger.pending/agent-earlier-2.json" > "$work/want"
  before="$(snap)"
  ( cd "$P" || exit 97
    trap '' XFSZ
    ulimit -f 1 || exit 97
    env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-init.sh" --wave 2 "${FLAGS[@]}" \
      > "$work/start.out" 2> "$work/start.err" )
  code=$?
  START_RC=$code
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$code" >> "$log"
  [ "$code" != "97" ] || bad SETUP "$label: the limit could not be set"
  check_refused "$label" "$before" "$P/.wave/" ""
  must_start "$label, then without the limit" 2
  same_file LEDGER "$label, then without the limit" "$work/want" "$P/.wave/archive/${S1}-ledger.jsonl"
  [ -z "$(holds "$P/.wave/ledger.pending")" ] || bad LEDGER "$label: a pending line is still there after the good start"
}

sc_pending_wave_locked() {
  # no ledger yet and .wave/ cannot be written: the line names .wave/ as the
  # folder to repair, not a ledger that does not exist.
  local label="a pending line, no ledger, .wave not writable" before
  pending_wave
  chmod a-w "$P/.wave"
  if may_write "$P/.wave"; then
    note "leg skipped ($label): this user may write everywhere"
    chmod u+w "$P/.wave"; return
  fi
  before="$(snap)"
  start 2
  chmod u+w "$P/.wave"
  [ "$START_RC" != "0" ] || bad REFUSED "$label: the start was not refused (exit 0)"
  [ "$before" = "$(snap)" ] || bad REFUSED "$label: something of the earlier wave changed"
  command grep -F 'then start again' "$work/start.err" \
    | command grep -qE -- "make [^ ]*/\.wave (writable|and [^ ]*/\.wave/archive writable)" \
    || bad WHERE "$label: no line says to make $P/.wave writable: [$(tr '\n' ' ' < "$work/start.err")]"
  if command grep -qE 'lib\.sh: line [0-9]+' "$work/start.err"; then
    bad WHERE "$label: an error of the shell is printed before the refusal"
  fi
  must_start "$label, made writable" 2
}

sc_gates() {
  # an approval of the earlier wave no longer opens its gate.
  earlier_wave
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  printf 'approved: one more budget\n' > "$P/.wave/approvals/budget-TDE-GREEN.md"
  cp "$P/.wave/approvals/budget-TDE-GREEN.md" "$work/approval.old"
  cp "$P/.wave/approvals/scope.md" "$work/scope.old" || bad SETUP "the first start wrote no scope.md"
  expect_dispatch SETUP "earlier wave, approved" 1 none
  close_wave
  must_start "approvals" 2
  [ "$(holds "$P/.wave/approvals")" = "scope.md " ] \
    || bad ARCHIVE "approvals: want only scope.md in .wave/approvals/, got [$(holds "$P/.wave/approvals")]"
  same_file ARCHIVE "approvals" "$work/approval.old" "$P/.wave/archive/${S1}-approvals/budget-TDE-GREEN.md"
  [ "$(holds "$P/.wave/archive/${S1}-approvals")" = "budget-TDE-GREEN.md " ] \
    || bad ARCHIVE "approvals: the archive folder holds [$(holds "$P/.wave/archive/${S1}-approvals")], want the one approval and no scope.md"
  head -c "$(wc -c < "$work/scope.old")" "$P/.wave/approvals/scope.md" | cmp -s - "$work/scope.old" \
    || bad ARCHIVE "approvals: scope.md lost or changed its old lines"
  check_lines "approvals"
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  expect_dispatch HOOK "new wave, the earlier approval" 2 W-BUDGET
  printf 'approved in wave 2\n' > "$P/.wave/approvals/budget-TDE-GREEN.md"
  expect_dispatch HOOK "new wave, approved anew" 2 none
}

sc_no_state() {
  # leftovers without an earlier state are archived under unknown-<time>.
  local label="no earlier state" got
  newproj
  mkdir -p "$P/.wave/approvals"
  printf 'approved: fix the findings\n' > "$P/.wave/approvals/bf-BC.md"
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  cp "$P/.wave/ledger.jsonl" "$work/ledger.old"
  must_start "$label" 1
  got="$(holds "$P/.wave/archive" | sed -E 's/[0-9]{8}T[0-9]{6}Z/<t>/g')"
  [ "$got" = "unknown-<t>-approvals unknown-<t>-ledger.jsonl " ] \
    || bad LEDGER "$label: want unknown-<time>-approvals and unknown-<time>-ledger.jsonl in .wave/archive/, got [$got]"
  [ ! -e "$P/.wave/ledger.jsonl" ] || bad LEDGER "$label: the ledger left behind is still the new wave's ledger"
  check_lines "$label"
}

sc_nothing() {
  # nothing is made for a part that has nothing to move.
  local label
  label="nothing at all"
  newproj
  must_start "$label" 1
  [ -z "$(holds "$P/.wave/archive")" ] \
    || bad EMPTY "$label: .wave/archive/ holds [$(holds "$P/.wave/archive")]"
  label="only scope.md beside the state"
  close_wave
  must_start "$label" 2
  [ "$(holds "$P/.wave/archive")" = "${S1}-state.json " ] \
    || bad EMPTY "$label: want only ${S1}-state.json in .wave/archive/, got [$(holds "$P/.wave/archive")]"
  check_lines "$label"
  label="a ledger and no approval"
  printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
  edit_state '.status = "closed" | .started = "2002-02-03T04:05:06Z"'
  must_start "$label" 3
  [ "$(holds "$P/.wave/archive")" = "${S1}-state.json 2002-02-03T04:05:06Z-ledger.jsonl 2002-02-03T04:05:06Z-state.json " ] \
    || bad EMPTY "$label: want the ledger and the state of that wave added and no approvals folder, got [$(holds "$P/.wave/archive")]"
}

sc_same() {
  # two earlier waves with the same start time: both records survive.
  local t
  earlier_wave
  printf '{"agent":"first","phase":"AC","output":1}\n' > "$P/.wave/ledger.jsonl"
  close_wave
  must_start "same start time, second" 2
  printf '{"agent":"second","phase":"AC","output":1}\n' > "$P/.wave/ledger.jsonl"
  close_wave
  must_start "same start time, third" 3
  for t in first second; do
    command grep -rqF -- "\"agent\":\"$t\"" "$P/.wave/archive" 2>/dev/null \
      || bad SAME "the ledger of the $t of two waves is in no file of .wave/archive/"
  done
  for t in 1 2; do
    command grep -rqE "\"wave\": *\"$t\"" "$P/.wave/archive" 2>/dev/null \
      || bad SAME "the state of wave $t is in no file of .wave/archive/"
  done
}

sc_long_start() {
  # a start time too long for a file name is as unusable as none; one of 64
  # characters still names the archive.
  local label="a start time of 260 digits" long got
  prepared
  long="$(printf '%0260d' 0)"
  edit_state ".started = \"$long\""
  start 2
  [ "$START_RC" = "0" ] || bad LONG "$label: the start ended $START_RC: [$(head -c 300 "$work/start.err")]"
  got="$(holds "$P/.wave/archive" | sed -E 's/[0-9]{8}T[0-9]{6}Z/<t>/g')"
  [ "$got" = "unknown-<t>-approvals unknown-<t>-ledger.jsonl unknown-<t>-state.json " ] \
    || bad LONG "$label: want the three parts under unknown-<time>, got [$(printf '%s' "$got" | head -c 300)]"
  long="$(printf '%064d' 0)"
  prepared
  edit_state ".started = \"$long\""
  must_start "a start time of 64 characters" 2
  [ -f "$P/.wave/archive/${long}-state.json" ] || bad LONG "a start time of 64 characters no longer names the archive"
}

# may_write <folder> -- true when this user can still write there.
may_write() { if ( : > "$1/.probe" ) 2>/dev/null; then rm -f "$1/.probe"; return 0; fi; return 1; }

sc_arch_locked() {
  local before
  prepared
  chmod a-w "$P/.wave/archive"
  if may_write "$P/.wave/archive"; then
    note "leg skipped (archive folder not writable): this user may write everywhere"
    chmod u+w "$P/.wave/archive"; return
  fi
  before="$(snap)"
  start 2
  check_refused "archive folder not writable" "$before" "$P/.wave/archive" writable
  # the lock was released and the advice works
  chmod u+w "$P/.wave/archive"
  must_start "archive folder writable again" 2
  [ -f "$P/.wave/archive/${S1}-ledger.jsonl" ] \
    || bad LEDGER "archive folder writable again: the ledger was not archived"
}

sc_arch_file() {
  local before
  prepared
  rm -rf "$P/.wave/archive"
  printf 'a file the user left\n' > "$P/.wave/archive"
  before="$(snap)"
  start 2
  check_refused "archive is a file" "$before" "$P/.wave/archive" ""
}

sc_appr_mode() {
  # sc_appr_mode <chmod mode> <label> <word of the line>
  local mode="$1" label="$2" word="$3" before
  prepared
  before="$(snap)"
  chmod "$mode" "$P/.wave/approvals"
  if { [ "$mode" = "u-r" ] && ls "$P/.wave/approvals" >/dev/null 2>&1; } \
    || { [ "$mode" = "u-w" ] && may_write "$P/.wave/approvals"; }; then
    note "leg skipped ($label): this user may do everything"
    chmod u+rwx "$P/.wave/approvals"; return
  fi
  start 2
  chmod u+rwx "$P/.wave/approvals"
  check_refused "$label" "$before" "$P/.wave/approvals" "$word"
}

sc_appr_unlisted() { sc_appr_mode u-r "approvals folder cannot be listed" ""; }
sc_appr_locked() { sc_appr_mode u-w "approvals folder cannot be written" writable; }

sc_appr_link() {
  local before target there
  prepared
  target="$(mktemp -d "$work/elsewhere.XXXXXX")"
  cp -a "$P/.wave/approvals/." "$target/"
  rm -rf "$P/.wave/approvals"
  ln -s "$target" "$P/.wave/approvals"
  there="$(cd "$target" && sha256sum ./*)"
  before="$(snap)"
  start 2
  check_refused "approvals folder is a link" "$before" "$P/.wave/approvals" ""
  [ "$there" = "$(cd "$target" && sha256sum ./*)" ] \
    || bad REFUSED "approvals folder is a link: a file behind the link changed"
}

sc_appr_file() {
  local before
  prepared
  rm -rf "$P/.wave/approvals"
  printf 'a file the user left\n' > "$P/.wave/approvals"
  before="$(snap)"
  start 2
  check_refused "approvals is a file" "$before" "$P/.wave/approvals" ""
}

sc_dotglob() {
  # BASHOPTS=dotglob in the environment: a hidden file is moved once.
  local label="BASHOPTS=dotglob and a hidden file" code
  prepared
  printf 'left by an editor\n' > "$P/.wave/approvals/.x.swp"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR BASHOPTS=dotglob bash "$TREE/scripts/wave-init.sh" --wave 2 "${FLAGS[@]}" \
      > "$work/start.out" 2> "$work/start.err" )
  code=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$code" >> "$log"
  [ "$code" = "0" ] || bad DOTGLOB "$label: the start ended $code: [$(tr '\n' ' ' < "$work/start.err")]"
  [ -f "$P/.wave/archive/${S1}-approvals/.x.swp" ] || bad DOTGLOB "$label: the hidden file is not in the archive"
  [ "$(holds "$P/.wave/approvals")" = "scope.md " ] \
    || bad DOTGLOB "$label: .wave/approvals/ holds [$(holds "$P/.wave/approvals")]"
}

sc_ledger_folder() {
  local before
  prepared
  rm -f "$P/.wave/ledger.jsonl"
  mkdir "$P/.wave/ledger.jsonl"
  before="$(snap)"
  start 2
  check_refused "ledger is not a regular file" "$before" "$P/.wave/ledger.jsonl" ""
}

sc_mv() {
  # sc_mv <label> <pattern of the file whose move fails>
  local label="$1" before
  prepared
  before="$(snap)"
  rm -f "$work/mv.hit"
  MV_FAIL="$2"
  start 2
  MV_FAIL=""
  [ -s "$work/mv.hit" ] || bad MOVE "$label: the start never moved that file into the archive with mv"
  check_refused "$label" "$before" "$P/.wave/" ""
}

sc_mv_state() { sc_mv "the last move fails (state)" '*/.wave/archive/*-state.json'; }
sc_mv_ledger() { sc_mv "the second move fails (ledger)" '*/.wave/archive/*-ledger.jsonl'; }
sc_mv_approval() { sc_mv "the move of the second approval fails" '*/.wave/approvals/dr-open.md'; }

sc_refused() {
  # the refusals the script already has come first: nothing is moved.
  local label before
  earlier_wave
  leave_all
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  for label in "active wave without --force" "broken state file"; do
    [ "$label" != "broken state file" ] || printf '{"wave": "1", ' > "$P/.wave/state.json"
    before="$(snap)"
    start 2
    [ "$START_RC" != "0" ] || bad REFUSED "$label: the start was not refused"
    [ "$before" = "$(snap)" ] || bad REFUSED "$label: a refused start moved or changed something"
  done
}

# ---- a step after the archive fails ------------------------------------------
err_line() {
  # err_line <tag> <label> <line> -- standard error holds exactly this line.
  command grep -qxF -- "$3" "$work/start.err" \
    || bad "$1" "$2: want the line [$3], got [$(tr '\n' ' ' < "$work/start.err")]"
}

active_prepared() {
  # an ACTIVE earlier wave with approvals, a ledger and a marker, which refuses
  # a dispatch of TDE-GREEN for its spend.
  earlier_wave
  leave_all
  : > "$P/.wave/.scorecard-printed"
  edit_state ".started = \"$S1\""
}

sc_late() {
  # sc_late <label> <command> <verb of the line>  -- STUB or MV_FAIL is set.
  local label="$1" cmd="$2" verb="$3" stub="$STUB" mvfail="$MV_FAIL" before after
  STUB="" MV_FAIL=""
  active_prepared
  expect_dispatch SETUP "$label, earlier wave" 1 W-BUDGET
  before="$(snap)"
  rm -f "$work/mv.hit"
  STUB="$stub" MV_FAIL="$mvfail"
  start 2 --force
  STUB="" MV_FAIL=""
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never ran the step that was made to fail"
  [ "$START_RC" != "0" ] || bad LATE "$label: the start was not refused (exit 0): [$(tr '\n' ' ' < "$work/start.out")]"
  after="$(snap)"
  [ "$before" = "$after" ] \
    || bad LATE "$label: the wave folder changed: $(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | command grep '^[<>]' | head -n 4 | tr '\n' ' ')"
  if said_archived >/dev/null; then
    bad LATESAID "$label: a refused start says archived: [$(said_archived | head -n 1)]"
  fi
  if [ "$cmd" != "jq" ] && command grep -qF 'jq failed' "$work/start.err"; then
    bad LATESAID "$label: it says jq failed, but the command that failed is $cmd"
  fi
  err_line LATELINE "$label" "wave-init.sh: could not $verb $P/.wave/state.json ($cmd failed); the files of the earlier wave are where they were: remove the cause, then start again"
  if [ -f "$P/.wave/state.json" ]; then
    expect_dispatch LATEHOOK "$label, after the refused start" 1 W-BUDGET
  else
    bad LATEHOOK "$label: no state file is left, so the dispatch hook sees no wave and no longer refuses with W-BUDGET"
  fi
}

sc_late_mktemp() { STUB="$work/bin-mktemp"; sc_late "the temporary state file cannot be made" mktemp build; }
sc_late_jq() { STUB="$work/bin-jq"; sc_late "the state cannot be built" jq build; }
sc_late_mv() { MV_FAIL='*/.wave/.state-init.*'; sc_late "the last move into place fails" mv install; }

# ---- an entry that cannot be moved -------------------------------------------
sc_entry_locked() {
  local label="approvals subfolder not writable" before sub
  prepared
  sub="$P/.wave/approvals/evidence"
  mkdir "$sub"
  printf 'a note\n' > "$sub/a.md"
  chmod a-w "$sub"
  if may_write "$sub"; then
    note "leg skipped ($label): this user may write everywhere"
    chmod u+w "$sub"; return
  fi
  before="$(snap)"
  rm -f "$work/mv.log"
  MV_LOG="$work/mv.log"
  start 2
  MV_LOG=""
  check_refused "$label" "$before" "$sub" writable
  err_line ENTRY "$label" "wave-init.sh: cannot move $sub: make it writable, or move it away, then start again"
  if command grep -qF -- "$P/.wave/" "$work/mv.log" 2>/dev/null; then
    bad ENTRY "$label: files were moved before the refusal: [$(command grep -F -- "$P/.wave/" "$work/mv.log" | head -n 1 | plain)]"
  fi
  [ -z "$(holds "$P/.wave/archive")" ] || bad ENTRY "$label: something was made in the archive: [$(holds "$P/.wave/archive")]"
  chmod u+w "$sub"
  must_start "$label, made writable" 2
}

# ---- a move that fails half way ----------------------------------------------
sc_half() {
  local label="a move fails half way" src copy
  prepared
  src="$P/.wave/approvals/evidence"
  copy="$P/.wave/archive/${S1}-approvals/evidence"
  mkdir "$src"
  printf 'first note\n' > "$src/a.md"
  printf 'second note\n' > "$src/b.md"
  rm -f "$work/mv.hit"
  MV_HALF='*/.wave/approvals/evidence'
  start 2
  MV_HALF=""
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never moved that entry with mv"
  [ "$START_RC" != "0" ] || bad HALF "$label: the start was not refused (exit 0)"
  [ ! -e "$src/a.md" ] && [ "$(cat "$copy/a.md" 2>/dev/null)" = "first note" ] \
    || bad SETUP "$label: the stand-in did not leave a.md in the copy alone"
  [ -f "$P/.wave/approvals/bf-BC.md" ] && [ -f "$P/.wave/approvals/dr-open.md" ] \
    || bad HALF "$label: an approval moved before was not put back"
  if command grep -qF 'are where they were' "$work/start.err"; then
    bad HALF "$label: it says the files are where they were, but $src is no longer whole"
  fi
  err_line HALF "$label" "wave-init.sh: could not move $src to $copy: mv: cannot move: Permission denied; a copy is at $copy: make $P/.wave/approvals and $P/.wave/archive writable, then start again"
}

# ---- a copy that is cut short -------------------------------------------------
sc_short_copy() {
  local label="the copy of the ledger is cut short" before copy
  prepared
  copy="$P/.wave/archive/${S1}-ledger.jsonl"
  before="$(cat "$P/.wave/ledger.jsonl")"
  rm -f "$work/mv.hit"
  STUB="$work/bin"
  export WV_MV_SHORT='*/.wave/archive/*-ledger.jsonl'
  start 2
  STUB=""
  unset WV_MV_SHORT
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never moved the ledger with mv"
  [ "$START_RC" != "0" ] || bad SHORT "$label: the start was not refused (exit 0)"
  [ "$(cat "$P/.wave/ledger.jsonl" 2>/dev/null)" = "$before" ] || bad SHORT "$label: the ledger is not as it was"
  command grep -F 'File too large' "$work/start.err" | command grep -F 'then start again' | command grep -qF 'remove the cause' \
    || bad SHORT "$label: the advice does not fit the error: [$(tr '\n' ' ' < "$work/start.err")]"
  if command grep -qF 'writable' "$work/start.err"; then
    bad SHORT "$label: it asks to make something writable, but the error is File too large"
  fi
  if [ -e "$copy" ]; then
    command grep -qF -- "a copy is at $copy" "$work/start.err" || bad SHORT "$label: the cut copy stays and is not named"
  fi
}

# ---- a cut copy of a refused start is not taken for a part ---------------------
cut_start() {
  # cut_start <label> <pattern of the file whose copy is cut>
  # A forced start over the active wave is refused: the copy is cut short and
  # the file stays at its place.
  rm -f "$work/mv.hit"
  STUB="$work/bin"
  export WV_MV_SHORT="$2"
  start 2 --force
  STUB=""
  unset WV_MV_SHORT
  [ -s "$work/mv.hit" ] || bad SETUP "$1: the start never moved that file with mv"
  [ "$START_RC" != "0" ] || bad CUT "$1: the start was not refused (exit 0)"
}

sc_cut_line() {
  # The wave goes on: a hook adds the waiting line to the ledger. The next
  # forced start archives each line once, whole.
  local label="a waiting line was copied in part"
  active_prepared
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  printf '%s\n%s\n' "$SPEND" "$LATE" > "$work/want"
  cut_start "$label" '*/.wave/archive/*-ledger.pending/agent-earlier-2.json'
  # shellcheck disable=SC2016
  ( cd "$P" && bash -c 'source "$1"; WV_ROOT="$PWD"; wv_state_read && wv_ledger_drain' _ "$TREE/scripts/hooks/lib.sh" ) \
    || bad SETUP "$label: the hook library did not add the waiting line"
  [ -z "$(holds "$P/.wave/ledger.pending")" ] || bad SETUP "$label: the line is still waiting"
  must_start "$label, then a forced start" 3 --force
  same_file CUT "$label, then a forced start" "$work/want" "$P/.wave/archive/${S1}-ledger.jsonl"
}

sc_cut_approval() {
  # The user removes the approval after the refusal: the cut copy of it must
  # not be kept as the record.
  local label="an approval was copied in part" kept
  active_prepared
  cut_start "$label" '*/.wave/archive/*-approvals/bf-BC.md'
  rm -f "$P/.wave/approvals/bf-BC.md"
  must_start "$label, removed, then a forced start" 3 --force
  for kept in "$P"/.wave/archive/*-approvals/bf-BC.md; do
    [ ! -e "$kept" ] || bad CUT "$label: ${kept#"$P"/} holds [$(cat "$kept")], of an approval that was removed"
  done
}

# ---- the put-back replaces nothing -------------------------------------------
sc_putback() {
  local label="a file written again before the put-back" file kept got
  prepared
  file="$P/.wave/approvals/bf-BC.md"
  kept="$P/.wave/archive/${S1}-approvals/bf-BC.md"
  rm -f "$work/mv.hit"
  MV_FAIL='*/.wave/archive/*-ledger.jsonl'
  MV_REWRITE="$file"
  start 2
  MV_FAIL="" MV_REWRITE=""
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never moved the ledger with mv"
  [ "$START_RC" != "0" ] || bad PUTBACK "$label: the start was not refused (exit 0)"
  got="$(cat "$file" 2>/dev/null)"
  [ "$got" = "written again by the user" ] \
    || bad PUTBACK "$label: the put-back replaced the new file; approvals/bf-BC.md holds [$got]"
  [ "$(cat "$kept" 2>/dev/null)" = "approved: fix the findings" ] \
    || bad PUTBACK "$label: the earlier approval is not at its place in the archive"
  [ -f "$P/.wave/approvals/dr-open.md" ] || bad PUTBACK "$label: the other approval was not put back"
  err_line PUTBACK "$label" "wave-init.sh: could not move $P/.wave/ledger.jsonl to $P/.wave/archive/${S1}-ledger.jsonl: mv: cannot move: Permission denied; not put back, because there is a file again: $file (the earlier one is at $kept): compare the two, then start again"
}

# ---- a put-back that fails ----------------------------------------------------
sc_left_pairs() {
  local label="nothing can be put back" a f
  prepared
  printf 'a name with a blank\n' > "$P/.wave/approvals/bf b.md"
  rm -f "$work/mv.hit"
  MV_FAIL='*/.wave/archive/*-state.json'
  export WV_MV_FAILBACK=1
  start 2
  MV_FAIL=""
  unset WV_MV_FAILBACK
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never moved the state with mv"
  [ "$START_RC" != "0" ] || bad PAIRS "$label: the start was not refused (exit 0)"
  a="$P/.wave/archive/${S1}"
  [ -f "$a-ledger.jsonl" ] && [ -f "$a-approvals/bf b.md" ] || bad SETUP "$label: the files did not stay in the archive"
  for f in "$a-ledger.jsonl to $P/.wave/ledger.jsonl" \
    "$a-approvals/bf-BC.md to $P/.wave/approvals/bf-BC.md" \
    "$a-approvals/bf b.md to $P/.wave/approvals/bf b.md" \
    "$a-approvals/dr-open.md to $P/.wave/approvals/dr-open.md"; do
    command grep -qF -- "$f" "$work/start.err" \
      || bad PAIRS "$label: the line does not say '${f//"$P"/<p>}': [$(sed "s|$P|<p>|g" "$work/start.err" | tr '\n' ' ')]"
  done
}

# ---- links -------------------------------------------------------------------
check_three_lines() {
  # check_three_lines <label> -- the good start says exactly what it moved.
  local got want
  got="$(command grep 'archived the ' "$work/start.err" | LC_ALL=C sort)"
  want="$(printf '%s\n' \
    "wave-init.sh: archived the earlier approvals to $P/.wave/archive/${S1}-approvals/" \
    "wave-init.sh: archived the earlier token ledger to $P/.wave/archive/${S1}-ledger.jsonl" \
    "wave-init.sh: archived the prior closed state to $P/.wave/archive/${S1}-state.json" | LC_ALL=C sort)"
  [ "$got" = "$want" ] || bad LINK "$1: the archived lines are [$(printf '%s' "$got" | tr '\n' ' ')]"
  [ "$(holds "$P/.wave/archive")" = "${S1}-approvals ${S1}-ledger.jsonl ${S1}-state.json " ] \
    || bad LINK "$1: the archive holds [$(holds "$P/.wave/archive")]"
}

sc_link() {
  # sc_link <file name below .wave/>
  local file="$1" label="$1 is a link to a file" path before target sum
  prepared
  path="$P/.wave/$file"
  target="$(mktemp "$work/elsewhere.XXXXXX")"
  cat "$path" > "$target"
  rm -f "$path"
  ln -s "$target" "$path"
  sum="$(sha256sum < "$target")"
  before="$(snap)"
  start 2
  check_refused "$label" "$before" "$path" ""
  err_line LINK "$label" "wave-init.sh: $path is a link: put a real file there or move it away, then start again"
  [ "$sum" = "$(sha256sum < "$target")" ] || bad LINK "$label: the file behind the link changed"
  # a real file again: the start runs and names exactly what it moved
  if [ -L "$path" ]; then
    rm -f "$path"; cat "$target" > "$path"
    must_start "$label, replaced by a real file" 2
    check_three_lines "$label, replaced by a real file"
  fi
}

sc_link_ledger() { sc_link ledger.jsonl; }
sc_link_state() { sc_link state.json; }

sc_link_waiting() {
  # sc_link_waiting <kind> -- a waiting ledger file that is a link, at a forced
  # start over an active wave.
  local kind="$1" label="a waiting file is a link ($1)" path before target to sum
  active_prepared
  mkdir -p "$P/.wave/ledger.pending"
  path="$P/.wave/ledger.pending/agent-earlier-2.json"
  case "$kind" in
    relative-outside) to="../waiting-line"; target="$P/.wave/waiting-line" ;;
    relative-inside) to="waiting-line"; target="$P/.wave/ledger.pending/waiting-line" ;;
    absolute) target="$(mktemp "$work/elsewhere.XXXXXX")"; to="$target" ;;
  esac
  printf '%s\n' "$LATE" > "$target"
  ln -s "$to" "$path"
  sum="$(sha256sum < "$target")"
  before="$(snap)"
  start 2 --force
  check_refused "$label" "$before" "$path" ""
  err_line LINK "$label" "wave-init.sh: $path is a link: put a real file there or move it away, then start again"
  [ "$sum" = "$(sha256sum < "$target")" ] || bad LINK "$label: the file behind the link changed"
  [ "$(jq -r '.status + " " + .wave' "$P/.wave/state.json")" = "active 1" ] \
    || bad LINK "$label: the earlier wave is no longer the active one"
}

sc_link_waiting_out() { sc_link_waiting relative-outside; }
sc_link_waiting_in() { sc_link_waiting relative-inside; }
sc_link_waiting_abs() { sc_link_waiting absolute; }

sc_plain_waiting() {
  # control: a plain waiting file is archived, its line once.
  local label="a waiting file that is a plain file"
  active_prepared
  mkdir -p "$P/.wave/ledger.pending"
  printf '%s\n' "$LATE" > "$P/.wave/ledger.pending/agent-earlier-2.json"
  printf '%s\n%s\n' "$SPEND" "$LATE" > "$work/want"
  must_start "$label" 2 --force
  same_file LINK "$label" "$work/want" "$P/.wave/archive/${S1}-ledger.jsonl"
}

# ---- agents still running ----------------------------------------------------
RUN_TAIL="what they report after this start is counted in the new wave"

agents_wave() {
  # agents_wave <jq object for .active> -- an active earlier wave listing these.
  earlier_wave
  edit_state ".started = \"$S1\" | .active = $1"
}

agent() {
  # agent <id> <status> -- one entry of .active
  printf '"%s": {phase: "TDE-GREEN", role: "executor", status: "%s"}' "$1" "$2"
}

sc_running() {
  local label ids active got
  for label in "one running agent" "two running agents"; do
    ids="agent-run-1"
    active="{$(agent agent-done-1 stopped), $(agent agent-run-1 launched)}"
    if [ "$label" = "two running agents" ]; then
      ids="agent-run-1, agent-run-2"
      active="{$(agent agent-done-1 stopped), $(agent agent-run-1 launched), $(agent agent-run-2 downgraded)}"
    fi
    agents_wave "$active"
    must_start "$label" 2 --force
    err_line RUNNING "$label" "wave-init.sh: agents of the earlier wave with no stop recorded (still running, stopped by hand, or died): $ids; $RUN_TAIL"
    got="$(command grep -c 'still running' "$work/start.err")"
    [ "$got" = "1" ] || bad RUNNING "$label: want exactly one line about running agents, got $got"
    if command grep -qF 'agent-done-1' "$work/start.err"; then
      bad RUNNING "$label: a stopped agent is named"
    fi
  done
}

sc_not_running() {
  # controls: no line without a running agent, or when the wave was closed.
  agents_wave "{$(agent agent-done-1 stopped)}"
  must_start "active wave, only a stopped agent" 2 --force
  command grep -qF 'counted in the new wave' "$work/start.err" \
    && bad RUNNING "active wave without running agents: a line about running agents"
  agents_wave "{}"
  must_start "active wave, no agent" 2 --force
  command grep -qF 'counted in the new wave' "$work/start.err" \
    && bad RUNNING "active wave without agents: a line about running agents"
  agents_wave "{$(agent agent-run-1 launched)}"
  edit_state '.status = "closed"'
  must_start "closed wave" 2
  command grep -qF 'counted in the new wave' "$work/start.err" \
    && bad RUNNING "closed wave: a line about running agents"
}

# ---- a start whose reader goes away, or that is stopped -------------------------
# Every order of events is forced. A reader says in a file that its end of the
# pipe is closed, and the start or a stand-in waits for that file. A signal is
# sent by a stand-in, from inside a step of the start, to the process id of the
# start itself. Every wait has a ceiling.
FLAGS=(--mode full --no-ui --no-cr --no-vocabulary --no-behaviour-change --feature sample)
real_sleep="$(command -v sleep)"

# The stand-ins for jq, mktemp and mv that send a signal. WV_SIG_AT is "<command>
# <pattern of one argument>": the signal WV_SIG goes to the start before the real
# command runs, or with WV_SIG_AFTER=1 after it ran. WV_SIG_AGAIN names a second
# place, which counts only after the first signal was sent. Nothing is signalled
# but a process whose second word is the path of the start script.
mkdir -p "$work/bin-sig" "$work/bin-gone"
cat > "$work/bin-sig/jq" <<EOF
#!/usr/bin/env bash
cmd="\${0##*/}"
case "\$cmd" in jq) real="$real_jq" ;; mktemp) real="$real_mktemp" ;; mv) real="$real_mv" ;; esac
at=""
for a in "\$@"; do
  # shellcheck disable=SC2254
  if [ "\$cmd" = "\${WV_SIG_AT%% *}" ] && [ ! -s "\$WV_SIG_MARK" ]; then
    case "\$a" in \${WV_SIG_AT#* }) at=first ;; esac
  elif [ -n "\${WV_SIG_AGAIN:-}" ] && [ "\$cmd" = "\${WV_SIG_AGAIN%% *}" ] && [ -s "\$WV_SIG_MARK" ] && [ ! -e "\$WV_SIG_MARK.again" ]; then
    case "\$a" in \${WV_SIG_AGAIN#* }) at=again ;; esac
  fi
done
[ -n "\$at" ] || exec "\$real" "\$@"
printf '%s\n' "\$\$" >> "\$WV_SIG_PIDS"
p=\$PPID top=""
while [ "\$p" -gt 1 ]; do
  argv=()
  mapfile -d '' -t argv < "/proc/\$p/cmdline"
  [ "\${argv[1]:-}" = "\$WV_SIG_SCRIPT" ] || break
  top=\$p
  p="\$(command grep '^PPid:' "/proc/\$p/status")"
  p="\${p##*[!0-9]}"
done
rc=0
[ -z "\${WV_SIG_AFTER:-}" ] || { "\$real" "\$@"; rc=\$?; }
if [ -n "\$top" ]; then
  if [ "\$at" = "first" ]; then printf '%s\n' "\$top" >> "\$WV_SIG_MARK"; else : > "\$WV_SIG_MARK.again"; fi
  kill -s "\$WV_SIG" "\$top"
  "$real_sleep" 0.3
fi
[ -z "\${WV_SIG_AFTER:-}" ] || exit "\$rc"
exec "\$real" "\$@"
EOF
cp "$work/bin-sig/jq" "$work/bin-sig/mktemp"
cp "$work/bin-sig/jq" "$work/bin-sig/mv"
chmod +x "$work/bin-sig/jq" "$work/bin-sig/mktemp" "$work/bin-sig/mv"

# A git that holds the start between its first printed line and the next one,
# until the reader of the output has said that it is gone.
real_git="$(command -v git)"
cat > "$work/bin-gone/git" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  if [ "\$a" = "core.hooksPath" ]; then
    printf 'hit\n' >> "\$WV_GONE.hit"
    for ((i = 0; i < 200; i++)); do
      [ ! -e "\$WV_GONE" ] || break
      "$real_sleep" 0.05
    done
  fi
done
exec "$real_git" "\$@"
EOF
chmod +x "$work/bin-gone/git"

lock_free() {
  # lock_free <label> -- asked at once, without waiting.
  flock -n "$P/.wave/lock" true || bad LOCK "$1: the wave lock cannot be taken right after the start ended"
}

kept_earlier() {
  # copies of what the earlier wave left, to compare with the archive.
  rm -rf "$work/kept"
  mkdir -p "$work/kept"
  cp "$P/.wave/approvals/bf-BC.md" "$P/.wave/approvals/dr-open.md" "$P/.wave/ledger.jsonl" "$P/.wave/state.json" "$work/kept/" \
    || bad SETUP "could not copy what the earlier wave left"
}

new_wave_whole() {
  # new_wave_whole <label> <lines of scope.md before> -- wave 2 is active, wave 1
  # is in the archive, and the scope answers are logged.
  local label="$1" had="$2" f started got pair
  got="$(jq -r '.wave + " " + .status' "$P/.wave/state.json" 2>/dev/null)"
  [ "$got" = "2 active" ] || bad GONE "$label: want the state of wave 2, active, got [${got:-no state file}]"
  for f in bf-BC.md dr-open.md; do
    same_file ARCHIVE "$label" "$work/kept/$f" "$P/.wave/archive/${S1}-approvals/$f"
  done
  same_file LEDGER "$label" "$work/kept/ledger.jsonl" "$P/.wave/archive/${S1}-ledger.jsonl"
  same_file STATE "$label" "$work/kept/state.json" "$P/.wave/archive/${S1}-state.json"
  [ "$(holds "$P/.wave/approvals")" = "scope.md " ] \
    || bad ARCHIVE "$label: want only scope.md in .wave/approvals/, got [$(holds "$P/.wave/approvals")]"
  started="$(jq -r .started "$P/.wave/state.json" 2>/dev/null)"
  got="$(tail -n +"$((had + 1))" "$P/.wave/approvals/scope.md" | tr '\n' '|')"
  pair="$started ui=false|$started cr=false|$started vocabulary=false|$started behaviour-change=false|"
  [ "$got" = "$pair" ] || bad SCOPE "$label: the scope answers of wave 2 are not logged; scope.md gained [$got]"
}

sc_reader() {
  # sc_reader <label> <reader: one-line or at-once> <first-run or plain>
  local label="$1" reader="$2" kind="$3" had rc_start got
  active_prepared
  if [ "$kind" = "first-run" ]; then
    # as before a first start: no exclude line and no commit guard.
    sed -i '/^\.wave\/$/d' "$P/.git/info/exclude"
    rm -f "$P/.git/hooks/commit-msg"
  else
    command grep -qxF '.wave/' "$P/.git/info/exclude" && [ -x "$P/.git/hooks/commit-msg" ] \
      || bad SETUP "$label: the first start left no exclude line or no commit guard"
  fi
  kept_earlier
  had="$(wc -l < "$P/.wave/approvals/scope.md")"
  rm -f "$work/gone" "$work/gone.hit" "$work/first-line"
  if [ "$reader" = "one-line" ]; then
    ( cd "$P" && env -u CLAUDE_PROJECT_DIR PATH="$work/bin-gone:$PATH" WV_GONE="$work/gone" \
        timeout 60 env --default-signal=PIPE bash "$TREE/scripts/wave-init.sh" --wave 2 "${FLAGS[@]}" --force ) 2>&1 \
      | bash -c 'IFS= read -r line; printf "%s\n" "$line" > "$2"; exec 0<&-; : > "$1"' reader "$work/gone" "$work/first-line"
    rc_start=${PIPESTATUS[0]}
    command grep -qF 'added .wave/ to' "$work/first-line" 2>/dev/null && [ -s "$work/gone.hit" ] \
      || bad SETUP "$label: the reader did not get the exclude line first, or the start was not held after it"
  else
    # the start is not begun before the reader has closed its end.
    ( cd "$P" || exit 1
      for ((i = 0; i < 200; i++)); do [ ! -e "$work/gone" ] || break; sleep 0.05; done
      [ -e "$work/gone" ] || exit 97
      env -u CLAUDE_PROJECT_DIR timeout 60 env --default-signal=PIPE bash "$TREE/scripts/wave-init.sh" --wave 2 "${FLAGS[@]}" --force ) 2>&1 \
      | bash -c 'exec 0<&-; : > "$1"' reader "$work/gone"
    rc_start=${PIPESTATUS[0]}
    [ "$rc_start" != "97" ] || bad SETUP "$label: the reader never closed its end"
  fi
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc_start" >> "$log"
  [ "$rc_start" = "0" ] || bad GONE "$label: the start ended $rc_start, want 0 (141 is death by a broken pipe)"
  lock_free "$label"
  new_wave_whole "$label" "$had"
  got="$(head -n 1 "$P/.wave/lessons-brief.md" 2>/dev/null)"
  [ "$got" = "wave: 2" ] || bad BRIEF "$label: the lessons brief file is not the one of wave 2: [$got]"
  if [ "$kind" = "first-run" ]; then
    [ -x "$P/.git/hooks/commit-msg" ] || bad GONE "$label: the commit guard was not installed"
  fi
  if [ -f "$P/.wave/state.json" ]; then
    expect_dispatch HOOK "$label, first dispatch of the new wave" 2 none
    printf '%s\n' "$SPEND" > "$P/.wave/ledger.jsonl"
    expect_dispatch HOOK "$label, new wave with a spend of its own" 2 W-BUDGET
  else
    bad HOOK "$label: no state file is left, so the dispatch hook sees no wave"
  fi
}

sc_reader_one() { sc_reader "reader reads one line and ends" one-line first-run; }
sc_reader_gone() { sc_reader "reader ends at once" at-once first-run; }
sc_reader_plain() { sc_reader "reader ends at once, no first-run line" at-once plain; }

killed_start() {
  # killed_start <label> <pattern of the move after which the start is killed>
  # A forced start over an active wave is ended by a hard kill.
  local label="$1" script="$TREE/scripts/wave-init.sh"
  [ ! -f "$TREE/scripts/wave-init.real.sh" ] || script="$TREE/scripts/wave-init.real.sh"
  rm -f "$work/sig.mark" "$work/sig.pids"
  STUB="$work/bin-sig"
  export WV_SIG=KILL WV_SIG_AFTER=1 WV_SIG_AT="mv $2" WV_SIG_MARK="$work/sig.mark" \
    WV_SIG_PIDS="$work/sig.pids" WV_SIG_SCRIPT="$script"
  start 2 --force 2>/dev/null
  STUB=""
  unset WV_SIG WV_SIG_AFTER WV_SIG_AT WV_SIG_MARK WV_SIG_PIDS WV_SIG_SCRIPT
  [ -s "$work/sig.mark" ] || bad SETUP "$label: no signal was sent"
  [ "$(jq -r '.wave + " " + .status' "$P/.wave/state.json" 2>/dev/null)" = "1 active" ] \
    || bad SETUP "$label: the earlier wave is not the active one after the kill"
}

says_already() {
  # a line that says a part of the wave is already in the archive, and where.
  command grep -F -- "$P/.wave/archive/${S1}" "$work/start.err" | command grep -qF 'already'
}

sc_killed_said() {
  # the next start, not forced, says that a part of this wave is in the archive.
  local label="killed after the ledger move, next start" before
  active_prepared
  killed_start "$label" '*/.wave/archive/*-ledger.jsonl'
  [ -f "$P/.wave/archive/${S1}-ledger.jsonl" ] || bad SETUP "$label: the ledger was not moved before the kill"
  before="$(snap)"
  start 3
  [ "$START_RC" != "0" ] || bad LEFT "$label: a start without --force was not refused"
  [ "$before" = "$(snap)" ] || bad LEFT "$label: the refused start changed something"
  says_already || bad LEFT "$label: nothing says that a part of the wave is in the archive: [$(sed "s|$P|<p>|g" "$work/start.err" | tr '\n' ' ')]"
}

sc_killed_one_name() {
  # a forced start finishes it: one name for the parts of one wave. A wave that
  # was archived as a whole is not taken for a part of this kind.
  local label="killed after the first approval move, forced start"
  active_prepared
  killed_start "$label" '*/.wave/archive/*-approvals/bf-BC.md'
  [ -f "$P/.wave/archive/${S1}-approvals/bf-BC.md" ] || bad SETUP "$label: the approval was not moved before the kill"
  must_start "$label" 3 --force
  [ "$(holds "$P/.wave/archive")" = "${S1}-approvals ${S1}-ledger.jsonl ${S1}-state.json " ] \
    || bad ONENAME "$label: the parts of one wave are under more than one name: [$(holds "$P/.wave/archive")]"
  [ "$(holds "$P/.wave/archive/${S1}-approvals")" = "bf-BC.md dr-open.md " ] \
    || bad ONENAME "$label: the approvals folder of the archive holds [$(holds "$P/.wave/archive/${S1}-approvals")]"
  says_already || bad ONENAME "$label: nothing says that a part of the wave was already in the archive"
  edit_state ".status = \"closed\" | .started = \"$S1\""
  must_start "a later wave with the same start time" 4
  [ -f "$P/.wave/archive/${S1}.2-state.json" ] \
    || bad ONENAME "a later wave with the same start time: want ${S1}.2-state.json, got [$(holds "$P/.wave/archive")]"
  if says_already; then
    bad ONENAME "a later wave with the same start time: a whole record is called a part"
  fi
}

sc_first_refused() {
  # a first start in a fresh project is refused: there is no earlier wave.
  local label="first start, the state cannot be built"
  newproj
  rm -f "$work/mv.hit"
  STUB="$work/bin-jq"
  start 1
  STUB=""
  [ -s "$work/mv.hit" ] || bad SETUP "$label: the start never ran the step that was made to fail"
  [ "$START_RC" != "0" ] || bad FIRST "$label: the start was not refused (exit 0)"
  [ ! -e "$P/.wave/state.json" ] || bad FIRST "$label: there is a state file"
  if command grep -qF 'earlier wave' "$work/start.err"; then
    bad FIRST "$label: there is no earlier wave, but it says [$(command grep -F 'earlier wave' "$work/start.err" | head -n 1)]"
  fi
  err_line FIRSTLINE "$label" "wave-init.sh: could not build $P/.wave/state.json (jq failed): remove the cause, then start again"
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
declare -A real_red=()
for sc in sc_budget sc_forced sc_pending sc_pending_refused sc_drain_short sc_pending_wave_locked sc_gates sc_no_state sc_nothing sc_same sc_long_start sc_arch_locked sc_arch_file \
  sc_appr_unlisted sc_appr_locked sc_appr_link sc_appr_file sc_dotglob sc_ledger_folder sc_mv_state sc_mv_ledger \
  sc_mv_approval sc_refused sc_late_mktemp sc_late_jq sc_late_mv sc_entry_locked sc_half sc_short_copy sc_cut_line sc_cut_approval sc_putback sc_left_pairs \
  sc_link_ledger sc_link_state sc_link_waiting_out sc_link_waiting_in sc_link_waiting_abs sc_plain_waiting sc_running sc_not_running sc_reader_one sc_reader_gone sc_reader_plain \
  sc_killed_said sc_killed_one_name sc_first_refused; do
  : > "$PROB"
  "$sc"
  while IFS= read -r line; do
    fail "$sc: $line"
    real_red[$sc]=1
  done < "$PROB"
done

# ---- planted faults --------------------------------------------------------
plant_tree() {
  # plant_tree <id> ; the wrapper body on standard input. $real is the script.
  local d="$work/plant-$1"
  rm -rf "$d"; cp -R "$stand" "$d" || return 1
  cp "$d/scripts/wave-init.sh" "$d/scripts/wave-init.real.sh" || return 1
  BODY="$(cat)" lessons_plant "$d/scripts/wave-init.sh" <<'PY' || { fail "plant $1: not planted"; return 1; }
import os
import sys
head = '#!/usr/bin/env bash\nset -u\nreal="$(dirname "$0")/wave-init.real.sh"\n'
with open(sys.argv[1], "w") as handle:
    handle.write(head + os.environ["BODY"] + "\n")
PY
  bash -n "$d/scripts/wave-init.sh" || { fail "plant $1: the wrapper does not parse"; return 1; }
}

judge() {
  # judge <id> <scenario> <tag>...  -- every tag must turn red.
  local id="$1" sc="$2" tag; shift 2
  if [ -n "${real_red[$sc]:-}" ]; then
    note "plant $id not judged: the real script already fails $sc"
    return
  fi
  : > "$PROB"; TREE="$work/plant-$id"; "$sc"; TREE="$stand"
  for tag in "$@"; do
    command grep -q "^$tag " "$PROB" || fail "plant $id: not caught by the $tag check"
  done
}

plant_tree ledger-back <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  for f in .wave/archive/*-ledger.jsonl; do [ -f "$f" ] && mv "$f" .wave/ledger.jsonl; done
fi
exit $rc
EOF
judge ledger-back sc_budget LEDGER HOOK

plant_tree state-gone <<'EOF'
bash "$real" "$@"; rc=$?
rm -f .wave/archive/*-state.json
exit $rc
EOF
judge state-gone sc_budget STATE

plant_tree approvals-back <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  for d in .wave/archive/*-approvals; do [ -d "$d" ] && mv "$d"/* .wave/approvals/ && rmdir "$d"; done
fi
exit $rc
EOF
judge approvals-back sc_gates ARCHIVE HOOK

plant_tree drained-early <<'EOF'
if [ -f .wave/ledger.pending/agent-earlier-2.json ]; then
  cat .wave/ledger.pending/agent-earlier-2.json >> .wave/ledger.jsonl
  rm -f .wave/ledger.pending/agent-earlier-2.json
fi
exec bash "$real" "$@"
EOF
judge drained-early sc_pending_refused REFUSED

plant_tree said-on-refusal <<'EOF'
printf 'wave-init.sh: archived the prior closed state to nowhere\n' >&2
exec bash "$real" "$@"
EOF
judge said-on-refusal sc_arch_file SAID

plant_tree moved-early <<'EOF'
[ -f .wave/ledger.jsonl ] && mkdir -p .wave/archive && mv .wave/ledger.jsonl .wave/archive/early-ledger.jsonl
exec bash "$real" "$@"
EOF
judge moved-early sc_refused REFUSED

plant_tree not-put-back <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] || mv .wave/ledger.jsonl .wave/archive/kept-ledger.jsonl
exit $rc
EOF
judge not-put-back sc_mv_state REFUSED

plant_tree advice-writable <<'EOF'
bash "$real" "$@" 2> .git/plant.err; rc=$?
sed 's|remove the cause|make .wave writable|' .git/plant.err >&2
exit $rc
EOF
judge advice-writable sc_short_copy SHORT

plant_tree names-only <<'EOF'
bash "$real" "$@" 2> .git/plant.err; rc=$?
sed -E "s#( to )$PWD/\.wave/(ledger|approvals)#\1\2#g" .git/plant.err >&2
exit $rc
EOF
judge names-only sc_left_pairs PAIRS

plant_tree part-unsaid <<'EOF'
bash "$real" "$@" 2> .git/plant.err; rc=$?
command grep -v 'archive/.*already\|already.*archive/' .git/plant.err >&2
exit $rc
EOF
judge part-unsaid sc_killed_said LEFT

plant_tree two-names <<'EOF'
for a in .wave/archive/*-approvals; do
  [ -d "$a" ] && [ ! -e "${a%-approvals}-state.json" ] && mv "$a" "${a%-approvals}.0-approvals"
done
exec bash "$real" "$@"
EOF
judge two-names sc_killed_one_name ONENAME

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
