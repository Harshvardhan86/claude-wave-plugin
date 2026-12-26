#!/usr/bin/env bash
# tests/cases/init-lessons-archive.sh -- the saved blocks of the last wave are
# joined into one archive file when the next wave starts.
#
#   A start joins .wave/reports/*-lessons.md into ONE file
#   .wave/archive/<previous start>-lessons.md, each block under a line
#   "## <file name>", removes them from reports/ and moves nothing else there
#   (unknown-<time>-lessons.md without an earlier start). A refused start moves
#   nothing. Three waves in a row leave the copy, the archive and the project
#   lessons file right each time.
#
# The real scripts run from a small stand-in plugin tree. Every planted fault
# is a wrapper with the same command line that calls the real script and then
# spoils one thing; it must change the outcome and must be caught.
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
S2="2001-02-04T04:05:06Z"
S3="2001-02-05T04:05:06Z"

WV_FAULT_TMP="$work/faults"
mkdir -p "$WV_FAULT_TMP"
export WV_FAULT_TMP

# ---- the stand-in plugin ------------------------------------------------
stand="$work/plugin"
mkdir -p "$stand/scripts" "$stand/hooks" "$stand/.claude-plugin" "$stand/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts/." "$stand/scripts/" || fail "could not copy scripts/"
cp -R "$WV_REPO_ROOT/hooks/." "$stand/hooks/" || fail "could not copy hooks/"
cp "$WV_REPO_ROOT/.claude-plugin/plugin.json" "$stand/.claude-plugin/" || fail "could not copy the manifest"
cat="$stand/framework/lessons"
printf '# shell\n\n### L-0001 Quote every expansion\n' > "$cat/topics/shell.md"
printf '# review\n\n### L-0002 Read the whole change\n' > "$cat/topics/review.md"
printf 'shell\tDoes the task edit a script?\nreview\tDoes the task review a change?\n' > "$cat/topics.tsv"
printf 'L-0003\tmerged into L-0001\n' > "$cat/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$cat/project-lessons-template.md"

# The same plugin without the lessons step: what a start prints without it.
nostep="$work/nostep"
cp -R "$stand" "$nostep" || fail "could not copy the stand-in plugin"
lessons_plant "$nostep/scripts/wave-init.sh" <<'PY' || fail "the plugin without the lessons step was not made"
import sys
path = sys.argv[1]
with open(path, "rb") as handle:
    lines = handle.read().split(b"\n")
assert lines.count(b"wv_prepare_lessons") == 1
lines.remove(b"wv_prepare_lessons")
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
  # reports/ and archive/ (state files left out) plus the last exit code.
  local f
  {
    printf 'exit %s\n' "$START_RC"
    while IFS= read -r f; do
      printf 'file %s %s\n' "$(printf '%s' "${f#"$P"/}" | norm)" "$(norm < "$f" | sha256sum | cut -c1-16)"
    done < <(find "$P/.wave/reports" "$P/.wave/archive" -type f ! -name '*-state.json' 2>/dev/null | LC_ALL=C sort)
    if [ -d "$P/.wave/lesson-catalogue" ]; then
      while IFS= read -r f; do
        printf 'copy %s %s\n' "${f#"$P"/}" "$(sha256sum < "$f" | cut -c1-16)"
      done < <(find "$P/.wave/lesson-catalogue" -type f | LC_ALL=C sort)
    fi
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
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-init.sh" --wave "$id" --feature sample "$@" \
      > "$work/start.out" 2> "$errf" )
  START_RC=$?
  START_ERR="$(cat "$errf")"
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

printed() {
  # printed -- what the last start in $P wrote, without paths and times.
  { printf 'stdout:\n'; cat "$work/start.out"; printf 'stderr:\n'; cat "$work/start.err"; } \
    | sed "s|$P|<p>|g" | norm
}

quiet_start() {
  # quiet_start <label> <wave id> <arguments...> -- the start prints what the
  # same start of the plugin without the lessons step prints, and no line more.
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
    bad NOISE "$label: the start printed something else than without the lessons step: [$got]"
    printf 'printed something else\n' >> "$OUT"
  fi
}

close_wave() {
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-close.sh" "$@" > /dev/null 2>&1 )
}

edit_state() {
  # edit_state <jq filter>
  jq "$1" "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json" \
    || bad SETUP "could not edit the state file"
}

closed_wave() {
  # a project whose wave 1 is closed and started at S1.
  newproj
  start 1 --mode full
  [ "$START_RC" = "0" ] || bad SETUP "first start ended $START_RC: $START_ERR"
  edit_state ".status = \"closed\" | .started = \"$S1\""
}

check_block() {
  # check_block <tag> <archive file> <name> <original>
  # The bytes under "## <name>", up to the next "## " line, are the saved block;
  # a block without a final newline is followed by one.
  if ! command grep -qxF -- "## $3" "$2"; then
    bad "$1" "$(basename "$2") has no line '## $3'"
  elif ! python3 -I - "$2" "$3" "$4" <<'PY'
import sys
with open(sys.argv[1], "rb") as handle:
    lines = handle.read().splitlines(True)
with open(sys.argv[3], "rb") as handle:
    block = handle.read()
at = lines.index(b"## " + sys.argv[2].encode() + b"\n") + 1
end = at
while end < len(lines) and not lines[end].startswith(b"## "):
    end += 1
text = b"".join(lines[at:end])
same = text == block or (not block.endswith(b"\n") and text == block + b"\n")
sys.exit(0 if same else 1)
PY
  then
    bad "$1" "the text under '## $3' is not the saved block byte for byte"
  fi
}

lessons_files() { find "$P/.wave/archive" -maxdepth 1 -name '*-lessons.md' 2>/dev/null | LC_ALL=C sort; }

# ---- scenarios -------------------------------------------------------------

sc_none() {
  closed_wave
  printf 'note\n' > "$P/.wave/reports/AC-lead-x.md"
  quiet_start "no saved block" 2 --mode full
  [ "$START_RC" = "0" ] || bad NONE "no saved block: the start ended $START_RC"
  [ -z "$(lessons_files)" ] || bad NONE "no saved block, yet an archive lessons file was made: $(lessons_files)"
  case "$START_ERR" in *-lessons.md*|*'saved block'*) bad NONE "no saved block, yet something was printed about it: $START_ERR" ;; esac
  outcome
}

blocks_run() {
  # blocks_run <one|many> -- the archive holds every saved block in one file.
  local kind="$1" f a before after
  local -a names=()
  closed_wave
  if [ "$kind" = "one" ]; then
    names=(BC-lessons.md)
    printf 'LESSONS: wave=1 applied=L-0001\nL-0001: quoted it\n' > "$P/.wave/reports/BC-lessons.md"
  else
    names=(AC-lessons.md BC-lessons.md TEET-lessons.md)
    printf '\nLESSONS: wave=1 applied=L-0001\nL-0001: first block\n\n\n' > "$P/.wave/reports/AC-lessons.md"
    printf 'LESSONS: wave=1 applied=L-0002\nL-0002: no final newline' > "$P/.wave/reports/BC-lessons.md"
    printf 'LESSONS: wave=1 applied=none\n\nlonger reasons, third block\n' > "$P/.wave/reports/TEET-lessons.md"
  fi
  printf 'report beside the blocks\n' > "$P/.wave/reports/AC-lead-x.md"
  printf 'notes\n' > "$P/.wave/reports/lessons-notes.txt"
  rm -rf "$work/blocks"; mkdir -p "$work/blocks"
  for f in "${names[@]}"; do cp "$P/.wave/reports/$f" "$work/blocks/$f"; done
  before="$(cd "$P/.wave/reports" && sha256sum AC-lead-x.md lessons-notes.txt)"

  quiet_start "$kind saved block(s)" 2 --mode full
  [ "$START_RC" = "0" ] || bad BLOCKS-EXIT "$kind: the start ended $START_RC: $START_ERR"
  a="$P/.wave/archive/${S1}-lessons.md"
  if [ ! -f "$a" ]; then
    bad BLOCKS-FILE "$kind: missing .wave/archive/${S1}-lessons.md (the saved blocks were not archived)"
  else
    for f in "${names[@]}"; do check_block BLOCKS-BYTES "$a" "$f" "$work/blocks/$f"; done
  fi
  [ "$(lessons_files | command grep -c .)" = "1" ] \
    || bad BLOCKS-ONEFILE "$kind: want exactly one archive lessons file, got [$(lessons_files | tr '\n' ' ')]"
  for f in "${names[@]}"; do
    [ ! -e "$P/.wave/reports/$f" ] || bad BLOCKS-LEFT "$kind: .wave/reports/$f is still there after the start"
  done
  after="$(cd "$P/.wave/reports" 2>/dev/null && sha256sum AC-lead-x.md lessons-notes.txt 2>/dev/null)"
  [ "$before" = "$after" ] || bad BLOCKS-OTHERS "$kind: a file of reports/ that is no saved block was moved or changed"
  outcome
}

sc_blocks() { blocks_run one; blocks_run many; }

sc_unknown() {
  local kind a
  for kind in no-state no-start; do
    if [ "$kind" = "no-state" ]; then
      newproj
      mkdir -p "$P/.wave/reports"
    else
      closed_wave
      edit_state 'del(.started)'
    fi
    printf 'LESSONS: wave=1 applied=L-0001\n' > "$P/.wave/reports/BC-lessons.md"
    cp "$P/.wave/reports/BC-lessons.md" "$work/unknown-block"
    start 2 --mode full
    [ "$START_RC" = "0" ] || bad UNKNOWN-EXIT "$kind: the start ended $START_RC: $START_ERR"
    [ "$(jq -r '.wave + " " + .status' "$P/.wave/state.json" 2>/dev/null)" = "2 active" ] \
      || bad UNKNOWN-EXIT "$kind: wave 2 is not active after the start"
    a="$(find "$P/.wave/archive" -maxdepth 1 -name 'unknown-*-lessons.md' 2>/dev/null)"
    if [ -z "$a" ] || [ ! -f "$a" ]; then
      bad UNKNOWN-FILE "$kind: missing .wave/archive/unknown-<time>-lessons.md"
    else
      check_block UNKNOWN-FILE "$a" BC-lessons.md "$work/unknown-block"
    fi
    outcome
  done
}

sc_unwritable() {
  # A folder stands where the archive file has to go, so it cannot be written.
  closed_wave
  mkdir -p "$P/.wave/archive/${S1}-lessons.md"
  printf 'LESSONS: wave=1 applied=L-0001\n' > "$P/.wave/reports/BC-lessons.md"
  cp "$P/.wave/reports/BC-lessons.md" "$work/unwritable-block"
  start 2 --mode full
  [ "$START_RC" = "0" ] || bad UNWRITABLE "the start ended $START_RC: $START_ERR"
  [ "$(jq -r '.wave + " " + .status' "$P/.wave/state.json" 2>/dev/null)" = "2 active" ] \
    || bad UNWRITABLE "wave 2 is not active"
  cmp -s "$work/unwritable-block" "$P/.wave/reports/BC-lessons.md" \
    || bad UNWRITABLE "the archive file cannot be written, and the saved block did not stay in reports/"
  outcome
}

sc_unreadable() {
  # One saved block that cannot be read does not hold the others back.
  closed_wave
  local f a
  mkdir -p "$work/some"
  for a in AC BC TEET; do
    printf 'LESSONS: wave=1 block of %s\n' "$a" > "$P/.wave/reports/$a-lessons.md"
    cp "$P/.wave/reports/$a-lessons.md" "$work/some/$a-lessons.md"
  done
  chmod 000 "$P/.wave/reports/BC-lessons.md"
  if [ -r "$P/.wave/reports/BC-lessons.md" ]; then
    bad SETUP "unreadable block: not judged, run the suite as an ordinary user"
    return
  fi
  start 2 --mode full
  chmod 644 "$P/.wave/reports/BC-lessons.md" 2>/dev/null
  [ "$START_RC" = "0" ] || bad UNREADABLE "the start ended $START_RC: $START_ERR"
  f="$P/.wave/archive/${S1}-lessons.md"
  for a in AC TEET; do
    if [ ! -f "$f" ]; then
      bad UNREADABLE "the block of $a, which can be read, was not archived"
    else
      check_block UNREADABLE "$f" "$a-lessons.md" "$work/some/$a-lessons.md"
    fi
    [ ! -e "$P/.wave/reports/$a-lessons.md" ] || bad UNREADABLE "the block of $a is still in reports/"
  done
  cmp -s "$work/some/BC-lessons.md" "$P/.wave/reports/BC-lessons.md" \
    || bad UNREADABLE "the block that cannot be read did not stay in reports/ as it was"
  case "$START_ERR" in
    *"$P/.wave/reports/BC-lessons.md cannot be read"*) : ;;
    *) bad UNREADABLE "no line names the block that cannot be read: $START_ERR" ;;
  esac
  outcome
}

snapshot() {
  # names, bytes and times of everything below .wave/ (the lock left out) and docs/.
  local f
  ( cd "$P" || exit 1
    find .wave docs -mindepth 1 ! -path .wave/lock -printf '%y %p\n' 2>/dev/null | LC_ALL=C sort
    while IFS= read -r f; do
      printf '%s %s %s\n' "$(sha256sum < "$f" | cut -c1-16)" "$(stat -c %Y.%y "$f")" "$f"
    done < <(find .wave docs -type f ! -path .wave/lock 2>/dev/null | LC_ALL=C sort) )
}

refusal() {
  # refusal <label> <wave id> <extra arguments...>
  local label="$1" id="$2" before; shift 2
  before="$(snapshot)"
  start "$id" "$@"
  [ "$START_RC" != "0" ] || bad SETUP "refusal ($label): the start was not refused"
  [ "$before" = "$(snapshot)" ] || bad REFUSED "$label: a refused start changed the blocks, the archive or another file"
  outcome
}

sc_link_reports() {
  # A reports folder that is a link: nothing is taken out of the folder it
  # names, the start says so and runs. A real folder is emptied (sc_blocks).
  local out before
  closed_wave
  out="$(realpath "$(mktemp -d "$work/elsewhere.XXXXXX")")"
  printf 'LESSONS: wave=9 applied=L-0001\n' > "$out/BC-lessons.md"
  printf 'a report of another work tree\n' > "$out/AC-lead-x.md"
  rm -rf "$P/.wave/reports"
  ln -s "$out" "$P/.wave/reports"
  before="$(cd "$out" && sha256sum ./*)"
  start 2 --mode full
  [ "$START_RC" = "0" ] || bad REPORTS-LINK "the start ended $START_RC: $START_ERR"
  [ "$before" = "$(cd "$out" && sha256sum ./* 2>/dev/null)" ] \
    || bad REPORTS-LINK "a file was taken out of the folder behind the link; it holds [$(ls -A "$out" | tr '\n' ' ')]"
  [ -z "$(lessons_files)" ] || bad REPORTS-LINK "blocks from behind the link were archived"
  command grep -F -- "$P/.wave/reports" "$work/start.err" | command grep -qF 'link' \
    || bad REPORTS-LINK "no line says that $P/.wave/reports is a link: [$START_ERR]"
  outcome
}

sc_refused() {
  closed_wave
  edit_state '.status = "active"'
  mkdir -p "$P/docs"
  printf 'LESSONS: wave=1 applied=L-0001\n' > "$P/.wave/reports/BC-lessons.md"
  printf 'earlier text\n' > "$P/.wave/archive/earlier-lessons.md"
  printf '# Project lessons\nNext id: P-0001\n' > "$P/.wave/lessons.md"
  refusal "a wave is active" 2 --mode full
  refusal "a wrong argument" 2 --mode full --no-such-flag
  refusal "an id that is too long" abcdefghijklmnopqrstuvwxy --mode full --force
  : > "$P/.wave/lock"
  if exec 8>> "$P/.wave/lock" && flock -n 8; then
    local before
    before="$(snapshot)"
    ( exec 8>&-; export WV_LOCK_TIMEOUT_OVERRIDE=1; start 2 --mode full --force; exit "$START_RC" )
    START_RC=$?
    [ "$START_RC" != "0" ] || bad SETUP "refusal (lock held): the start was not refused"
    [ "$before" = "$(snapshot)" ] || bad REFUSED "lock held: a refused start changed a file"
    exec 8>&-
    outcome
  else
    bad SETUP "could not take the lock for the held-lock state"
  fi
  printf 'no json\n' > "$P/.wave/state.json"
  refusal "a state file that is no JSON" 2 --mode full --force
}

sc_same() {
  # Two earlier waves with the same start time: the first text must survive.
  closed_wave
  printf 'LESSONS: first of two waves\n' > "$P/.wave/reports/BC-lessons.md"
  start 2 --mode full
  [ "$START_RC" = "0" ] || bad SAME "second start ended $START_RC"
  edit_state ".started = \"$S1\""
  printf 'LESSONS: second of two waves\n' > "$P/.wave/reports/BC-lessons.md"
  start 3 --mode full --force
  [ "$START_RC" = "0" ] || bad SAME "third start ended $START_RC"
  local t
  for t in 'LESSONS: first of two waves' 'LESSONS: second of two waves'; do
    command grep -rqxF -- "$t" "$P/.wave/archive" 2>/dev/null \
      || bad SAME "'$t' is in no file of .wave/archive/ after two starts with the same start time"
  done
  outcome
}

two_blocks() {
  # two_blocks <wave> -- two saved blocks and one project lessons entry.
  mkdir -p "$work/three"
  printf 'LESSONS: wave=%s block one\n' "$1" > "$work/three/$1-AC-lessons.md"
  printf 'LESSONS: wave=%s block two\n' "$1" > "$work/three/$1-BC-lessons.md"
  cp "$work/three/$1-AC-lessons.md" "$P/.wave/reports/AC-lessons.md"
  cp "$work/three/$1-BC-lessons.md" "$P/.wave/reports/BC-lessons.md"
  printf '### P-000%s Entry of wave %s\n' "$1" "$1" >> "$P/.wave/lessons.md"
}

copy_is_catalogue() {
  local c="$P/.wave/lesson-catalogue" src="$TREE/framework/lessons" f
  if [ ! -d "$c" ]; then
    bad THREE-COPY "$1: missing folder .wave/lesson-catalogue/"
    return
  fi
  diff -r "$src/topics" "$c/topics" > /dev/null 2>&1 || bad THREE-COPY "$1: topics/ of the copy differs from the catalogue"
  for f in topics.tsv retired.tsv project-lessons-template.md; do
    cmp -s "$src/$f" "$c/$f" || bad THREE-COPY "$1: .wave/lesson-catalogue/$f is missing or differs"
  done
}

check_brief() {
  # check_brief <label> <wave> -- the brief file is the one of this wave.
  local f="$P/.wave/lessons-brief.md" want got
  want="$(printf 'wave: %s\ntopics: %s/.wave/lesson-catalogue/topics/\nproject lessons: %s/.wave/lessons.md\ntemplate: %s/.wave/lesson-catalogue/project-lessons-template.md' "$2" "$P" "$P" "$P")"
  if [ ! -f "$f" ]; then
    bad THREE-BRIEF "$1: missing file .wave/lessons-brief.md"
    printf 'brief %s absent\n' "$2" >> "$OUT"
    return
  fi
  got="$(cat "$f")"
  [ "$(head -n 1 "$f")" = "wave: $2" ] || bad THREE-BRIEF "$1: the first line of the brief file is not 'wave: $2'"
  [ "$got" = "$want" ] || bad THREE-BRIEF "$1: the brief file is not the one of this wave: [$got]"
  printf 'brief %s %s\n' "$2" "$(sed "s|$P|<p>|g" "$f" | sha256sum | cut -c1-16)" >> "$OUT"
}

sc_three() {
  local own="$work/three-plugin" keep="$TREE" w s a fixture="$WV_TESTS_DIR/fixtures/state/full-all-done.json"
  rm -rf "$own"; cp -R "$keep" "$own"
  TREE="$own"
  newproj
  printf '# Project lessons\nNext id: P-0001\n' > "$work/three-head"

  start 1 --mode full
  [ "$START_RC" = "0" ] || bad SETUP "three: start 1 ended $START_RC: $START_ERR"
  cp "$work/three-head" "$P/.wave/lessons.md"
  copy_is_catalogue "wave 1"
  check_brief "wave 1 (full)" 1
  two_blocks 1
  jq --slurpfile f "$fixture" '.phases = $f[0].phases | .ui = $f[0].ui | .behaviour_change = $f[0].behaviour_change | .cr_enabled = $f[0].cr_enabled | .vocabulary = $f[0].vocabulary' \
    "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json"
  edit_state ".started = \"$S1\""
  close_wave --if-complete
  [ "$(jq -r .status "$P/.wave/state.json")" = "closed" ] || bad SETUP "three: wave 1 did not close by its last phase"

  start 2 --mode demo
  [ "$START_RC" = "0" ] || bad SETUP "three: start 2 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 2"
  check_brief "wave 2 (demo)" 2
  two_blocks 2
  edit_state ".started = \"$S2\""
  close_wave
  printf '### L-0004 Added between two waves\n' >> "$own/framework/lessons/topics/shell.md"

  start 3 --solo
  [ "$START_RC" = "0" ] || bad SETUP "three: start 3 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 3 (solo)"
  check_brief "wave 3 (solo)" 3
  two_blocks 3
  edit_state ".started = \"$S3\""

  start 4 --mode full --force
  [ "$START_RC" = "0" ] || bad SETUP "three: start 4 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 4 (forced)"
  check_brief "wave 4 (forced)" 4

  for w in 1 2 3; do
    case "$w" in 1) s="$S1" ;; 2) s="$S2" ;; *) s="$S3" ;; esac
    a="$P/.wave/archive/${s}-lessons.md"
    if [ ! -f "$a" ]; then
      bad THREE-FILE "missing .wave/archive/${s}-lessons.md for wave $w"
    else
      command grep -qxF "LESSONS: wave=$w block one" "$a" || bad THREE-FILE "wave $w: block one is not in its archive file"
      command grep -qxF "LESSONS: wave=$w block two" "$a" || bad THREE-FILE "wave $w: block two is not in its archive file"
    fi
    command grep -qxF "### P-000$w Entry of wave $w" "$P/.wave/lessons.md" 2>/dev/null \
      || bad THREE-ENTRY "the project lessons entry of wave $w is gone"
  done
  [ "$(lessons_files | command grep -c .)" = "3" ] \
    || bad THREE-FILE "want three archive lessons files, got $(lessons_files | command grep -c .)"
  outcome
  TREE="$keep"
}

# ---- the real scripts ------------------------------------------------------
link_red=""
for sc in sc_none sc_blocks sc_unknown sc_unwritable sc_unreadable sc_link_reports sc_refused sc_same sc_three; do
  : > "$PROB"; : > "$OUT"
  "$sc"
  cp "$OUT" "$work/real-$sc.out"
  while IFS= read -r line; do
    fail "real scripts: $line"
    [ "$sc" != "sc_link_reports" ] || link_red=1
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
  # judge <id> <scenario> <tag> -- the plant must start its waves as the real
  # script does, change the outcome and be caught. K44 is the one fault that
  # changes how a start ends: it must end with 1.
  local id="$1" sc="$2" tag="$3"
  [ -s "$work/real-$sc.out" ] || { fail "plant $id: no outcome of the real scripts for $sc"; return 1; }
  : > "$PROB"; : > "$OUT"; TREE="$work/plant-$id"; "$sc"
  TREE="$stand"
  if command grep -q '^SETUP ' "$PROB"; then
    fail "plant $id: the changed copy did not start a wave: $(command grep -m1 '^SETUP ' "$PROB")"
  elif [ "$id" != "K44" ] && [ "$(command grep '^exit ' "$work/real-$sc.out")" != "$(command grep '^exit ' "$OUT")" ]; then
    fail "plant $id: a start of the changed copy ends otherwise than with the real script"
  elif [ "$id" = "K44" ] && ! command grep -qx 'exit 1' "$OUT"; then
    fail "plant $id: no start of the changed copy ended with 1"
  elif cmp -s "$work/real-$sc.out" "$OUT"; then
    fail "plant $id: not planted -- the changed copy behaves like the real script (the behaviour it spoils does not exist)"
  elif ! command grep -q "^$tag " "$PROB"; then
    fail "plant $id: not caught by the $tag check"
  fi
}

plant_tree K21 <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] && rm -f .wave/archive/*-lessons.md 2>/dev/null
exit $rc
EOF
judge K21 sc_blocks BLOCKS-FILE

plant_tree K22 <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ]; then
  mkdir -p .wave/archive/moved-reports
  for f in .wave/reports/*; do [ -e "$f" ] && mv "$f" .wave/archive/moved-reports/; done
fi
exit $rc
EOF
judge K22 sc_blocks BLOCKS-OTHERS

plant_tree K23 <<'EOF'
keep="$(mktemp -d "$WV_FAULT_TMP/k.XXXXXX")"
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && cp "$f" "$keep/"; done
bash "$real" "$@"; rc=$?
for f in "$keep"/*; do [ -f "$f" ] && cp "$f" .wave/reports/; done
rm -rf "$keep"
exit $rc
EOF
judge K23 sc_blocks BLOCKS-LEFT

plant_tree K43 <<'EOF'
bash "$real" "$@"; rc=$?
for a in .wave/archive/*-lessons.md; do
  [ -f "$a" ] || continue
  if [ "$(command grep -c '^## ' "$a")" -gt 1 ]; then
    awk -v base="${a%-lessons.md}" '/^## / { n++; out = base "-" n "-lessons.md" } n { print > out }' "$a"
    rm -f "$a"
  fi
done
exit $rc
EOF
judge K43 sc_blocks BLOCKS-ONEFILE

plant_tree K44 <<'EOF'
had_state=0
[ -f .wave/state.json ] && had_state=1
blocks=0
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && blocks=1; done
bash "$real" "$@"; rc=$?
[ "$had_state$blocks" = "01" ] && exit 1
exit $rc
EOF
judge K44 sc_unknown UNKNOWN-EXIT

plant_tree K24 <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" != "0" ]; then
  for f in .wave/reports/*-lessons.md; do
    [ -f "$f" ] && mv "$f" ".wave/archive/early-lessons.md"
  done
fi
exit $rc
EOF
judge K24 sc_refused REFUSED

plant_tree K29 <<'EOF'
if [ ! -d .wave/lesson-catalogue ]; then
  bash "$real" "$@"; exit $?
fi
keep="$(mktemp -d "$WV_FAULT_TMP/k.XXXXXX")"
cp -R .wave/lesson-catalogue "$keep/copy"
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && mv "$f" "$keep/"; done
bash "$real" "$@"; rc=$?
rm -rf .wave/lesson-catalogue
cp -R "$keep/copy" .wave/lesson-catalogue
for f in "$keep"/*-lessons.md; do [ -f "$f" ] && mv "$f" .wave/reports/; done
rm -rf "$keep"
exit $rc
EOF
judge K29 sc_three THREE-COPY

plant_tree empty-file <<'EOF'
blocks=0
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && blocks=1; done
bash "$real" "$@"; rc=$?
[ "$rc$blocks" = "00" ] && [ -d .wave/archive ] && : > .wave/archive/nothing-lessons.md
exit $rc
EOF
judge empty-file sc_none NONE

plant_tree lost-unwritable <<'EOF'
bash "$real" "$@"; rc=$?
for a in .wave/archive/*-lessons.md; do
  [ -d "$a" ] && rm -f .wave/reports/*-lessons.md
done
exit $rc
EOF
judge lost-unwritable sc_unwritable UNWRITABLE

plant_tree lost-unreadable <<'EOF'
bash "$real" "$@"; rc=$?
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && rm -f -- "${f:?}"; done
exit $rc
EOF
judge lost-unreadable sc_unreadable UNREADABLE

plant_tree overwritten <<'EOF'
earlier=0
for f in .wave/archive/*-lessons.md; do [ -f "$f" ] && earlier=1; done
bash "$real" "$@"; rc=$?
# the older text is lost when a later start writes: drop it from every file
if [ "$earlier" = "1" ]; then
  for f in .wave/archive/*-lessons.md; do
    [ -f "$f" ] || continue
    command grep -vxF 'LESSONS: first of two waves' "$f" > "$f.new"
    mv "$f.new" "$f"
  done
fi
exit $rc
EOF
judge overwritten sc_same SAME

# the link is followed: a block behind it is taken out. Judged only when the
# real script leaves it, for else the two behave alike.
plant_tree link-followed <<'EOF'
bash "$real" "$@"; rc=$?
if [ "$rc" = "0" ] && [ -L .wave/reports ]; then
  for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && mv "$f" .wave/archive/followed-lessons.md; done
fi
exit $rc
EOF
[ -n "$link_red" ] || judge link-followed sc_link_reports REPORTS-LINK

# blank lines at the end of a block are dropped
plant_tree blank-ends <<'EOF'
bash "$real" "$@"; rc=$?
for a in .wave/archive/*-lessons.md; do
  [ -f "$a" ] || continue
  awk '/^$/ { held++; next } /^## / { held = 0 } { while (held > 0) { print ""; held-- } print }' "$a" > "$a.new"
  mv "$a.new" "$a"
done
exit $rc
EOF
judge blank-ends sc_blocks BLOCKS-BYTES

plant_tree noise-always <<'EOF'
bash "$real" "$@"; rc=$?
[ "$rc" = "0" ] && printf 'wave-init.sh: lessons prepared\n' >&2
exit $rc
EOF
judge noise-always sc_none NOISE

plant_tree noise-archive <<'EOF'
blocks=0
for f in .wave/reports/*-lessons.md; do [ -f "$f" ] && blocks=1; done
bash "$real" "$@"; rc=$?
[ "$rc$blocks" = "01" ] && printf 'wave-init.sh: archived the saved blocks\n' >&2
exit $rc
EOF
judge noise-archive sc_blocks NOISE

for mode in solo demo; do
  flag='--solo'
  [ "$mode" = "demo" ] && flag='--mode demo'
  plant_tree "no-brief-$mode" <<EOF
bash "\$real" "\$@"; rc=\$?
case " \$* " in *' $flag '*) [ "\$rc" = "0" ] && rm -f .wave/lessons-brief.md ;; esac
exit \$rc
EOF
  judge "no-brief-$mode" sc_three THREE-BRIEF
done

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
