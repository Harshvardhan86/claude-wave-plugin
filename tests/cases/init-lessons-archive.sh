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

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

work="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")" || { fail "no scratch folder"; exit 1; }
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$work"'

S1="2001-02-03T04:05:06Z"
S2="2001-02-04T04:05:06Z"
S3="2001-02-05T04:05:06Z"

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
  P="$(mktemp -d "$work/proj.XXXXXX")"
  git -C "$P" init -q
  git -C "$P" config user.email "wave-test@example.invalid"
  git -C "$P" config user.name "Wave Test Harness"
  : > "$P/README.md"
  git -C "$P" add README.md
  git -C "$P" commit -q -m init
}

start() {
  # start <wave id> <extra arguments...> in $P with the scripts of $TREE.
  local id="$1"; shift
  local errf="$work/start.err"
  ( cd "$P" && env -u CLAUDE_PROJECT_DIR bash "$TREE/scripts/wave-init.sh" --wave "$id" --feature sample "$@" \
      > /dev/null 2> "$errf" )
  START_RC=$?
  START_ERR="$(cat "$errf")"
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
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

section() {
  # section <archive file> <block name> -- the text under "## <name>".
  awk -v h="## $2" '$0 == h { f = 1; next } f && /^## / { f = 0 } f' "$1" | sed '/./,$!d'
}

check_block() {
  # check_block <tag> <archive file> <name> <original>
  if ! command grep -qxF -- "## $3" "$2"; then
    bad "$1" "$(basename "$2") has no line '## $3'"
  elif [ "$(section "$2" "$3")" != "$(cat "$4")" ]; then
    bad "$1" "the text under '## $3' is not the saved block byte for byte"
  fi
}

lessons_files() { find "$P/.wave/archive" -maxdepth 1 -name '*-lessons.md' 2>/dev/null | LC_ALL=C sort; }

# ---- scenarios -------------------------------------------------------------

sc_none() {
  closed_wave
  printf 'note\n' > "$P/.wave/reports/AC-lead-x.md"
  start 2 --mode full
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
    printf 'LESSONS: wave=1 applied=L-0001\nL-0001: first block\n' > "$P/.wave/reports/AC-lessons.md"
    printf 'LESSONS: wave=1 applied=L-0002\nL-0002: no final newline' > "$P/.wave/reports/BC-lessons.md"
    printf 'LESSONS: wave=1 applied=none\n\nlonger reasons, third block\n' > "$P/.wave/reports/TEET-lessons.md"
  fi
  printf 'report beside the blocks\n' > "$P/.wave/reports/AC-lead-x.md"
  printf 'notes\n' > "$P/.wave/reports/lessons-notes.txt"
  rm -rf "$work/blocks"; mkdir -p "$work/blocks"
  for f in "${names[@]}"; do cp "$P/.wave/reports/$f" "$work/blocks/$f"; done
  before="$(cd "$P/.wave/reports" && sha256sum AC-lead-x.md lessons-notes.txt)"

  start 2 --mode full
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
  two_blocks 1
  jq --slurpfile f "$fixture" '.phases = $f[0].phases | .ui = $f[0].ui | .behaviour_change = $f[0].behaviour_change | .cr_enabled = $f[0].cr_enabled | .vocabulary = $f[0].vocabulary' \
    "$P/.wave/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$P/.wave/state.json"
  edit_state ".started = \"$S1\""
  close_wave --if-complete
  [ "$(jq -r .status "$P/.wave/state.json")" = "closed" ] || bad SETUP "three: wave 1 did not close by its last phase"

  start 2 --mode demo
  [ "$START_RC" = "0" ] || bad SETUP "three: start 2 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 2"
  two_blocks 2
  edit_state ".started = \"$S2\""
  close_wave
  printf '### L-0004 Added between two waves\n' >> "$own/framework/lessons/topics/shell.md"

  start 3 --solo
  [ "$START_RC" = "0" ] || bad SETUP "three: start 3 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 3 (solo)"
  two_blocks 3
  edit_state ".started = \"$S3\""

  start 4 --mode full --force
  [ "$START_RC" = "0" ] || bad SETUP "three: start 4 ended $START_RC: $START_ERR"
  copy_is_catalogue "wave 4 (forced)"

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
for sc in sc_none sc_blocks sc_unknown sc_unwritable sc_refused sc_same sc_three; do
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
  mv "$d/scripts/wave-init.sh" "$d/scripts/wave-init.real.sh" || return 1
  { printf '#!/usr/bin/env bash\nset -u\nreal="$(dirname "$0")/wave-init.real.sh"\n'; cat; } > "$d/scripts/wave-init.sh"
  bash -n "$d/scripts/wave-init.sh" || { fail "plant $1: the wrapper does not parse"; return 1; }
}

judge() {
  # judge <id> <scenario> <tag> -- the plant must change the outcome and be caught.
  local id="$1" sc="$2" tag="$3"
  [ -s "$work/real-$sc.out" ] || { fail "plant $id: no outcome of the real scripts for $sc"; return 1; }
  : > "$PROB"; : > "$OUT"; TREE="$work/plant-$id"; "$sc"
  TREE="$stand"
  if cmp -s "$work/real-$sc.out" "$OUT"; then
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
keep="$(mktemp -d)"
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
keep="$(mktemp -d)"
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

printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$rc" >> "$log"
exit $rc
