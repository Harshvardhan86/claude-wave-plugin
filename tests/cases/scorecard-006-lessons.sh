#!/usr/bin/env bash
# tests/cases/scorecard-006-lessons.sh -- the section "## Lessons" of
# scripts/wave-scorecard.sh.
#
# Every property starts from a fresh project in which every line of the section
# is the good one, shows that, plants ONE fault and wants exactly the change that
# fault must cause. Some properties are also run against a changed copy of the
# script (a wrapper with the same command line), which the property must reject.
#
# The whole section is compared, as a sorted list: a line that is missing, added,
# doubled or worded otherwise fails. The line on the project lessons file must be
# the last one; the order of the other lines is not pinned.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }
printf 'RAN scripts/wave-scorecard.sh %s exit=0\n' "$name" >> "$log"

# The case must see only the project it builds and the plugin folder of the
# script it runs.
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT

SC="$WV_REPO_ROOT/scripts/wave-scorecard.sh"
CHECKER="$WV_REPO_ROOT/framework/lessons/check.py"
[ -f "$SC" ] || { fail "scripts/wave-scorecard.sh is missing"; exit 1; }

WORK="$(mktemp -d "$WV_RUN_TMP/$name.XXXXXX")"
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$WORK"'

STARTED='2026-09-09T12:00:00Z'
START_S="$(date -u -d "$STARTED" +%s)"

# ---- the fixture ----------------------------------------------------------

stamp() { # stamp <file> [seconds after the start; default one hour]
  touch -d "@$((START_S + ${2:-3600}))" "$1" || fail "could not set the time of $1"
}

block() { printf 'LESSONS: wave=%s topics=sample applied=none set-aside=none unread=0\n' "$1"; }

map_row() { printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4"; }

write_map() { # write_map <file>
  {
    map_row topic kind phases question
    map_row benefit phase UIA,BEN,BEN-CLOSE -
    map_row criteria phase AC,ACB -
    map_row design phase DR -
    map_row red-tests phase TDE-RED -
    map_row implementation phase TDE-GREEN -
    map_row bug-scan phase BC -
    map_row silent-scan phase ES,SEA,BSEA -
    map_row dependency-scan phase DS -
    map_row fix-rounds phase BF-BC,BF-ES,BF-SEA,BF-DS,BF-BSEA,BF-TEET,BF-BTEET -
    map_row alignment phase OA -
    map_row e2e-design phase TEET-TC,BTEET -
    map_row e2e-run phase TEET,BTEET-X -
    map_row version-commit phase VB,COMMIT -
    map_row cleanup phase CL -
    map_row checkpoint phase CCP -
    map_row sample subject - 'Does the wave draw a sample shape?'
    map_row - exempt CR,AD -
  } > "$1"
}

# The template project: built once, copied for every state.
TEMPLATE="$WORK/template"
build_template() {
  local w f
  WV_PROJECT="$(mkproj)"
  mv "$WV_PROJECT" "$TEMPLATE" || return 1
  WV_PROJECT="$TEMPLATE"
  seed_state state/valid-full.json || return 1
  w="$TEMPLATE/.wave"
  jq --arg s "$STARTED" '
    .started = $s
    | .phases = (reduce ("AC","TDE-RED","TDE-GREEN","CR","BC","BF-BC","SEA","OA","VB","COMMIT","CL","CCP","AD") as $c
        ({}; .[$c] = {status: "done"}))
    | .phases.BC.findings = 3 | .phases.SEA.findings = 1
    | .phases.ES = {status: "skipped"} | .phases.DR = {status: "running"}
  ' "$w/state.json" > "$w/state.new" && mv "$w/state.new" "$w/state.json" || return 1
  printf '{"agent":"a1","phase":"AC","role":"lead","output":1}\n' > "$w/ledger.jsonl"

  mkdir -p "$w/findings" "$w/checkpoints" "$w/lesson-catalogue/topics"
  { printf 'AC-1 the shape is drawn.\n'; block 1; } > "$w/ac.md"
  { printf 'RED-VERIFIED failing=1\n'; block 1; } > "$w/red.md"
  { printf 'GREEN-VERIFIED passing=2 failing=0\n'; block 1; } > "$w/green.md"
  { block 1; printf 'CR-VERIFIED\n'; } > "$w/cr.md"
  { block 1; printf 'FINDINGS: 3\n'; } > "$w/findings/BC.md"
  { block 1; printf 'FINDINGS: 1\n'; } > "$w/findings/SEA.md"
  { block 1; printf 'MISSES: total=3 new=1 known=1 covered=1 single=0\n'; printf 'BF-VERIFIED\n'; } > "$w/bf-BC.md"
  { block 1; printf 'ALIGNMENT: 90%%\n'; } > "$w/oa.md"
  { printf '# checkpoint\n'; block 1; } > "$w/checkpoints/one-ccp.md"
  { printf 'CLEANUP wave=1\n'; block 1; printf 'MISSES: total=1 new=0 known=0 covered=0 single=1\n'; } > "$w/cl.md"

  write_map "$w/lesson-catalogue/topics.tsv"
  printf '# sample\nQuestion: Does the wave draw a sample shape?\n\nNo entries yet.\n' > "$w/lesson-catalogue/topics/sample.md"
  : > "$w/lesson-catalogue/retired.tsv"
  printf '# Project lessons\nNext id: P-0001\n' > "$w/lesson-catalogue/project-lessons-template.md"
  printf 'Copied from the plugin by wave-init.sh. This folder is replaced at every wave start. Write your own lessons to the project lessons file, never here.\n' > "$w/lesson-catalogue/COPY"
  printf '# Project lessons\nNext id: P-0001\n' > "$w/lessons.md"
  while IFS= read -r f; do stamp "$f"; done < <(find "$w" -type f)
}
build_template || { fail "the fixture project could not be built"; exit 1; }

P=""
WAVE_ID=1
brief() { # brief <wave id> [topics value] [project lessons path]
  {
    printf 'wave: %s\n' "$1"
    printf 'topics: %s\n' "${2:-$P/.wave/lesson-catalogue/topics/}"
    printf 'project lessons: %s\n' "${3:-$P/.wave/lessons.md}"
    printf 'template: %s\n' "$P/.wave/lesson-catalogue/project-lessons-template.md"
  } > "$P/.wave/lessons-brief.md"
  stamp "$P/.wave/lessons-brief.md"
}

fix() { # fix [wave id] -> a fresh project in P, every line of the section good
  local id="${1:-1}" f
  WAVE_ID="$id"
  P="$(mktemp -d "$WORK/p.XXXXXX")"
  cp -a "$TEMPLATE/." "$P/" || fail "could not copy the fixture project"
  brief "$id"
  [ "$id" = 1 ] && return 0
  state_edit ".wave = \"$id\""
  while IFS= read -r f; do
    sed -i "s/^LESSONS: wave=1 /LESSONS: wave=$id /; s/^CLEANUP wave=1\$/CLEANUP wave=$id/" "$f"
    stamp "$f"
  done < <(command grep -rlE '^(LESSONS: wave=1 |CLEANUP wave=1$)' "$P/.wave")
}

# ---- planting: a plant that changes nothing is a failure of the case -------

plant_edit() { # plant_edit <path below the project> <sed script>
  local f="$P/$1"
  [ -f "$f" ] || { fail "not planted: $1 is not in the fixture"; return 0; }
  cp "$f" "$WORK/before"
  sed -i "$2" "$f"
  cmp -s "$WORK/before" "$f" && fail "not planted: '$2' changes nothing in $1"
  stamp "$f"
}
plant_write() { # plant_write <path below the project> <content>
  local f="$P/$1"
  [ -f "$f" ] && [ "$(cat "$f")" = "$2" ] && fail "not planted: $1 already holds that text"
  mkdir -p "$(dirname "$f")"
  printf '%s\n' "$2" > "$f"
  stamp "$f"
}
plant_remove() { # plant_remove <path below the project>
  [ -e "$P/$1" ] || fail "not planted: $1 is not in the fixture"
  rm -rf "${P:?}/$1"
}
state_edit() { # state_edit <jq filter>
  local f="$P/.wave/state.json"
  jq "$1" "$f" > "$WORK/state.new" || { fail "not planted: jq refused $1"; return 0; }
  [ "$(jq -cS . "$f")" = "$(jq -cS . "$WORK/state.new")" ] && fail "not planted: '$1' changes nothing in the state"
  cp "$WORK/state.new" "$f"
}

# ---- running and reading ---------------------------------------------------

OUT=""; RC=0; ERR=""; SECTION=""; WHY=""
declare -a ENVX=()

run_sc() { # run_sc <script> [args]
  local script="$1"; shift
  OUT="$(cd "$P" && env "${ENVX[@]}" bash "$script" "$@" 2>"$WORK/err")"
  RC=$?
  ERR="$(<"$WORK/err")"
}

why() { [ -n "$WHY" ] || WHY="$*"; return 1; }

read_section() { # exit code, one heading, after the old sections, nothing after it
  SECTION=""
  [ "$RC" = 0 ] || { why "the script ended with $RC: $ERR"; return 1; }
  local n
  n="$(printf '%s\n' "$OUT" | command grep -cx '## Lessons')"
  [ "$n" = 1 ] || { why "the scorecard has $n lines '## Lessons', want exactly one"; return 1; }
  printf '%s\n' "$OUT" | awk '
    $0 == "## TDE-GREEN" {g=NR} $0 == "## Passing tests" {t=NR} $0 == "## Lessons" {l=NR}
    END { exit !(g && t && l > t && t > g) }' \
    || { why "'## Lessons' does not stand below the sections '## TDE-GREEN' and '## Passing tests'"; return 1; }
  SECTION="$(printf '%s\n' "$OUT" | awk 'on && NF {print} $0 == "## Lessons" {on=1}')"
  [ -n "$SECTION" ] || { why "the section '## Lessons' has no line"; return 1; }
  if printf '%s\n' "$SECTION" | command grep -qv '^- '; then
    why "a line after '## Lessons' is not a list line of the section: $SECTION"; return 1
  fi
  return 0
}

sorted() { printf '%s\n' "$1" | LC_ALL=C sort; }

same() { # same <got> <want>
  [ "$(sorted "$1")" = "$(sorted "$2")" ] && return 0
  why "section differs; want [$(sorted "$2" | tr '\n' ';')] got [$(sorted "$1" | tr '\n' ';')]"
}

body() { # the section without its last line, which must be the one project line
  local n last
  n="$(printf '%s\n' "$SECTION" | command grep -c '^- project lessons: ')"
  [ "$n" = 1 ] || { why "section differs: $n lines '- project lessons: ', want exactly one"; return 1; }
  last="$(printf '%s\n' "$SECTION" | tail -n 1)"
  case "$last" in '- project lessons: '*) : ;; *) why "section differs: the line on the project lessons file is not the last one"; return 1 ;; esac
  BODY="$(printf '%s\n' "$SECTION" | sed '$d')"
}
BODY=""

expect_body() { # expect_body <script> <want>
  run_sc "$1"
  read_section || return 1
  body || return 1
  same "$BODY" "$2"
}

expect_only() { # expect_only <script> <the one line>
  run_sc "$1"
  read_section || return 1
  same "$SECTION" "$2"
}

BASE="- AC: block
- TDE-RED: block
- TDE-GREEN: block
- BC: block
- BF-BC: block
- SEA: block
- OA: block
- CCP: block
- CL: block
- misses: total=4 new=1 known=1 covered=1 single=1"

want=""
w() { # w <old line> <new line or nothing>: change one line of want
  case $'\n'"$want"$'\n' in
    *$'\n'"$1"$'\n'*) : ;;
    *) fail "test error: '$1' is not a line of the expected list"; return 0 ;;
  esac
  want="$(printf '%s\n' "$want" | awk -v o="$1" -v n="${2:-}" '$0 == o { if (n != "") print n; next } {print}')"
}
MB='- misses: total=4 new=1 known=1 covered=1 single=1'
M_CL_ONLY='- misses: total=1 new=0 known=0 covered=0 single=1'
M_BF_ONLY='- misses: total=3 new=1 known=1 covered=1 single=0'

# The control of a property: the untouched fixture is shown clean. Every fixture
# of one wave id is the same, so one passing run for each script, wave id and
# environment is enough. Call it only directly after fix, and do not read OUT
# after it.
declare -A CLEANED=()
clean() {
  local key="$1|$WAVE_ID|${ENVX[*]-}"
  [ -z "${CLEANED[$key]:-}" ] || return 0
  expect_body "$1" "$BASE" || { why "the untouched fixture is not shown clean"; return 1; }
  CLEANED["$key"]=1
}

# ---- the properties --------------------------------------------------------

# AC-L106: one section, last, in the file as on the screen; full, demo, solo.
p_place() {
  local s="$1" ok=0
  fix; expect_body "$s" "$BASE" || { why "the untouched fixture is not shown clean"; ok=1; }
  [ -f "$P/.wave/scorecard.md" ] && [ "$(cat "$P/.wave/scorecard.md")" = "$OUT" ] \
    || { why "the scorecard file does not hold what was printed"; ok=1; }

  # With the two things that are appended today, the section still comes last.
  fix
  plant_write .wave/checkpoints/old-precompact.md '## Leftovers
- one leftover process'
  plant_write .wave/ledger.jsonl '{"agent":"a1","phase":"AC","role":"lead","output":1,"bg_orphaned":["task-one"]}'
  expect_body "$s" "$BASE" || { why "with leftovers and an orphaned task the section is not the last"; ok=1; }
  { command grep -qx '## Leftovers' <<<"$OUT" && command grep -q 'Orphaned background tasks' <<<"$OUT"; } \
    || { why "the leftovers or the orphaned task are no longer printed"; ok=1; }

  fix
  state_edit '.mode = "demo" |.phases = (reduce ("AC","DR","TDE-RED","TDE-GREEN","TEET") as $c ({}; .[$c] = {status: "done"}))'
  plant_write .wave/dr.md "$(block 1; printf 'DR-VERIFIED')"
  plant_write .wave/teet.md "$(block 1; printf 'MISSES: total=2 new=2 known=0 covered=0 single=0\nTEET-VERIFIED')"
  plant_remove .wave/bf-BC.md; plant_remove .wave/cl.md
  expect_body "$s" "- AC: block
- DR: block
- TDE-RED: block
- TDE-GREEN: block
- TEET: block
- misses: total=2 new=2 known=0 covered=0 single=0" || { why "demo wave"; ok=1; }

  fix; state_edit '.mode = "solo" | .phases = {}'
  run_sc "$s"
  if read_section; then
    if printf '%s\n' "$SECTION" | command grep -qE '^- [A-Z][A-Z0-9-]*: '; then why "solo wave: the section shows a row: $SECTION"; ok=1; fi
  else ok=1; fi

  fix; plant_remove .wave/ledger.jsonl
  run_sc "$s"
  if [ "$RC" != 0 ] || printf '%s\n' "$OUT" | command grep -qx '## Lessons'; then why "no ledger: want the early stop as today, exit 0 and no section"; ok=1; fi
  return $ok
}

# AC-L107, S1.
p_no_block() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/red.md '/^LESSONS: /d'
  want="$BASE"; w '- TDE-RED: block' '- TDE-RED: no block'
  expect_body "$1" "$want" || ok=1
  return $ok
}

# AC-L107, S9.
p_no_file() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_remove .wave/green.md
  want="$BASE"; w '- TDE-GREEN: block' '- TDE-GREEN: no file'
  expect_body "$1" "$want" || ok=1
  return $ok
}

# AC-L108, S6: a skipped row with a complete artifact.
p_skipped_row() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_write .wave/findings/ES.md "$(block 1; printf 'MISSES: total=9 new=9 known=0 covered=0 single=0\nFINDINGS: 0')"
  expect_body "$1" "$BASE" || ok=1
  return $ok
}

# AC-L108: a running row with a complete artifact.
p_running_row() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_write .wave/dr.md "$(block 1; printf 'MISSES: total=9 new=9 known=0 covered=0 single=0\nDR-VERIFIED')"
  expect_body "$1" "$BASE" || ok=1
  return $ok
}

# AC-L109, S4: a block of an earlier wave. Changed copy N19.
p_earlier_block() {
  local ok=0
  fix 2; clean "$1" || ok=1
  plant_edit .wave/ac.md 's/^LESSONS: wave=2 /LESSONS: wave=1 /'
  want="$BASE"; w '- AC: block' '- AC: no block'
  expect_body "$1" "$want" || ok=1
  return $ok
}

# AC-L109, N18: the whole id, as text.
p_whole_id() {
  local ok=0 other
  for other in 10 1-b 1.1 01; do
    fix; clean "$1" || ok=1
    plant_edit .wave/ac.md "s/^LESSONS: wave=1 /LESSONS: wave=$other /"
    want="$BASE"; w '- AC: block' '- AC: no block'
    expect_body "$1" "$want" || { why "block of wave $other in wave 1"; ok=1; }
  done
  return $ok
}

# AC-L109, N73: the id is not a pattern.
p_id_is_text() {
  local ok=0
  fix 1.2; clean "$1" || ok=1
  plant_edit .wave/ac.md 's/^LESSONS: wave=1\.2 /LESSONS: wave=1x2 /'
  want="$BASE"; w '- AC: block' '- AC: no block'
  expect_body "$1" "$want" || ok=1
  return $ok
}

# A cl.md without the first line of this wave: the line says what it lacks, and
# only bf-BC.md is counted.
cl_no_first_line() { printf -- '- CL: no CLEANUP wave=%s first line' "$WAVE_ID"; }
expect_cl_not_counted() { # expect_cl_not_counted <script>
  want="$BASE"; w '- CL: block' "$(cl_no_first_line)"; w "$MB" "$M_BF_ONLY"
  expect_body "$1" "$want"
}

# AC-L111: the id in the CLEANUP line is not a pattern either.
p_id_text_cleanup() {
  local ok=0
  fix 1.2; clean "$1" || ok=1
  plant_edit .wave/cl.md '1s/^CLEANUP wave=1\.2$/CLEANUP wave=1x2/'
  expect_cl_not_counted "$1" || ok=1
  return $ok
}

# AC-L214: nor is the id in the wave line of the brief file.
p_id_text_brief() {
  local ok=0
  fix 1.2; clean "$1" || ok=1
  plant_edit .wave/lessons-brief.md 's/^wave: 1\.2$/wave: 1x2/'
  expect_only "$1" "$(np_line other)" || ok=1
  return $ok
}

# AC-L109: lines that are no block, and a block with a Windows line end.
p_not_a_block() {
  local ok=0 kind
  for kind in template sentence indented; do
    fix; clean "$1" || ok=1
    case "$kind" in
      template) plant_write .wave/ac.md 'LESSONS: wave=<id> topics=<names> applied=<ids> set-aside=<ids> unread=<n>' ;;
      sentence) plant_write .wave/ac.md 'Before the close, search for LESSONS: wave=1 in this file.' ;;
      indented) plant_edit .wave/ac.md 's/^LESSONS: /  LESSONS: /' ;;
    esac
    want="$BASE"; w '- AC: block' '- AC: no block'
    expect_body "$1" "$want" || { why "$kind line counted as a block"; ok=1; }
  done
  fix
  plant_edit .wave/ac.md 's/^\(LESSONS: .*\)$/\1\r/'
  expect_body "$1" "$BASE" || { why "a block line with a Windows line end"; ok=1; }
  return $ok
}

# AC-L112, N20: several blocks in one file.
p_many_blocks() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_write .wave/ac.md "$(block 1; block 1; block 1)"
  expect_body "$1" "$BASE" || { why "three blocks of this wave"; ok=1; }
  fix
  plant_write .wave/ac.md "$(block 0; block 1)"
  expect_body "$1" "$BASE" || { why "a block of this wave after one of an earlier wave"; ok=1; }
  fix
  plant_write .wave/ac.md "$(block 0; block 0)"
  want="$BASE"; w '- AC: block' '- AC: no block'
  expect_body "$1" "$want" || { why "two blocks of an earlier wave"; ok=1; }
  return $ok
}

# AC-L110, S5: every checkpoint of the wave is read, each block by its wave.
p_checkpoints() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/checkpoints/one-ccp.md 's/^LESSONS: wave=1 /LESSONS: wave=0 /'
  plant_write .wave/checkpoints/two-ccp.md '# checkpoint'
  want="$BASE"; w '- CCP: block' '- CCP: no block'
  expect_body "$1" "$want" || { why "a block of another wave in an old checkpoint"; ok=1; }

  fix
  plant_write .wave/checkpoints/zero-ccp.md '# checkpoint'
  plant_write .wave/checkpoints/two-ccp.md '# checkpoint'
  expect_body "$1" "$BASE" || { why "one of three checkpoints holds the block"; ok=1; }

  fix; plant_remove .wave/checkpoints/one-ccp.md
  want="$BASE"; w '- CCP: block' '- CCP: no file'
  expect_body "$1" "$want" || { why "no checkpoint"; ok=1; }
  return $ok
}

# AC-L111, S3: .wave/cl.md counts only with CLEANUP wave=<id> as its first line.
# Such a file is there, so it is never shown as "no file" (D-176).
p_cleanup_file() {
  local ok=0 kind
  for kind in earlier longer lower; do
    fix; clean "$1" || ok=1
    case "$kind" in
      earlier) plant_edit .wave/cl.md '1s/^CLEANUP wave=1$/CLEANUP wave=0/' ;;
      longer)  plant_edit .wave/cl.md '1s/^CLEANUP wave=1$/CLEANUP wave=10/' ;;
      lower)   plant_edit .wave/cl.md '1s/^/Cleanup report\n/' ;;
    esac
    expect_cl_not_counted "$1" || { why "cl.md, $kind"; ok=1; }
  done
  fix; plant_remove .wave/cl.md
  want="$BASE"; w '- CL: block' '- CL: no file'; w "$MB" "$M_BF_ONLY"
  expect_body "$1" "$want" || { why "no cl.md"; ok=1; }
  return $ok
}

# AC-L108: a CL row that is not done gets no line, and the MISSES line of a
# complete cl.md of this wave is not counted.
p_cleanup_not_done() {
  local ok=0 filter
  for filter in '.phases.CL = {status: "running"}' '.phases.CL = {status: "skipped"}' 'del(.phases.CL)'; do
    fix; clean "$1" || ok=1
    state_edit "$filter"
    want="$BASE"; w '- CL: block' ''; w "$MB" "$M_BF_ONLY"
    expect_body "$1" "$want" || { why "cl.md beside a CL row that is not done ($filter)"; ok=1; }
  done
  return $ok
}

# AC-L113: the lines are added up.
p_adds_up() {
  local ok=0
  fix; clean "$1" || ok=1
  state_edit '.phases["BF-SEA"] = {status: "done"}'
  plant_write .wave/bf-SEA.md "$(block 1; printf 'MISSES: total=2 new=2 known=0 covered=0 single=0\nBF-VERIFIED')"
  want="$BASE"; w '- SEA: block' '- SEA: block
- BF-SEA: block'
  w "$MB" '- misses: total=6 new=3 known=1 covered=1 single=1'
  expect_body "$1" "$want" || { why "two fix rounds and cl.md"; ok=1; }

  fix; plant_edit .wave/cl.md '/^MISSES: /d'
  plant_edit .wave/bf-BC.md 's/^MISSES: .*/MISSES: total=0 new=0 known=0 covered=0 single=0/'
  want="$BASE"; w "$MB" '- misses: total=0 new=0 known=0 covered=0 single=0'
  expect_body "$1" "$want" || { why "total=0 is a record"; ok=1; }

  fix; plant_edit .wave/cl.md '/^MISSES: /d'
  plant_edit .wave/bf-BC.md 's/^MISSES: .*/MISSES: total=08 new=08 known=0 covered=0 single=0/'
  want="$BASE"; w "$MB" '- misses: total=8 new=8 known=0 covered=0 single=0'
  expect_body "$1" "$want" || { why "total=08 is eight"; ok=1; }
  return $ok
}

# The body with the two report lines reduced to the file name; the form of the
# path before the name is not ruled.
reports() {
  printf '%s\n' "$BODY" | sed -E \
    -e 's#^- misses do not add up: (.*/)?([^/]+)$#- misses do not add up: \2#' \
    -e 's#^- misses not readable: (.*/)?([^/]+)$#- misses not readable: \2#'
}

# AC-L113, S2: parts that do not add up. The totals printed beside the report
# are not ruled and are left out of the comparison.
p_bad_sum() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/bf-BC.md 's/^MISSES: total=3 new=1 known=1 covered=1 single=0$/MISSES: total=3 new=1 known=1 covered=0 single=0/'
  want="$BASE"; w "$MB" '- misses do not add up: bf-BC.md'
  run_sc "$1"
  if read_section && body; then
    same "$(reports | sed '/^- misses: total=/d')" "$want" || ok=1
  else ok=1; fi
  return $ok
}

# AC-L113, S10: a line that cannot be read is reported, never taken for zero.
p_unreadable() {
  local ok=0 kind
  for kind in no-field word; do
    fix; clean "$1" || ok=1
    plant_edit .wave/cl.md '/^MISSES: /d'
    case "$kind" in
      no-field) plant_edit .wave/bf-BC.md 's/^\(MISSES: .*\) covered=1\(.*\)$/\1\2/' ;;
      word)     plant_edit .wave/bf-BC.md 's/^MISSES: total=3 /MISSES: total=two /' ;;
    esac
    want="$BASE"; w "$MB" '- misses not readable: bf-BC.md'
    run_sc "$1"
    if read_section && body; then
      if printf '%s\n' "$BODY" | command grep -q '^- misses: total='; then why "section differs: $kind: a total is printed for a line that cannot be read"; ok=1; fi
      same "$(reports | sed '/^- misses: not recorded /d')" "$want" || { why "unreadable line, $kind"; ok=1; }
    else ok=1; fi
  done
  return $ok
}

# AC-L113: the template line and a mention in a sentence are no records.
p_no_record() {
  local ok=0 kind
  for kind in template sentence indented; do
    fix; clean "$1" || ok=1
    case "$kind" in
      template) plant_edit .wave/bf-BC.md '$a MISSES: total=<n> new=<n> known=<n> covered=<n> single=<n>' ;;
      sentence) plant_edit .wave/bf-BC.md '$a Then write MISSES: total=5 new=5 known=0 covered=0 single=0 here.' ;;
      indented) plant_edit .wave/bf-BC.md '$a \  MISSES: total=5 new=5 known=0 covered=0 single=0' ;;
    esac
    expect_body "$1" "$BASE" || { why "$kind line counted or reported"; ok=1; }
  done
  return $ok
}

# A report may hold very long lines; a person waits for the scorecard. The bound
# is generous on purpose: the call takes well under a second when only the
# MISSES lines are worked on, and minutes when every line is.
p_long_blank_lines() {
  local ok=0 f blanks i t0 t1
  fix; clean "$1" || ok=1
  f="$P/.wave/bf-BC.md"
  blanks="$(printf '%2000s' '')"
  {
    block 1
    i=0
    while [ "$i" -lt 160 ]; do printf '%s\n' "$blanks"; i=$((i + 1)); done
    printf 'MISSES: total=3 new=1 known=1 covered=1 single=0\nBF-VERIFIED\n'
  } > "$f"
  stamp "$f"
  [ "$(command grep -cE '^ {2000}$' "$f")" = 160 ] || { fail "not planted: bf-BC.md does not hold 160 lines of 2,000 blanks"; return 1; }
  # A UTF-8 locale, where work on a line costs the most, whatever the runner has.
  # The ceiling only keeps a slow script from holding the whole case.
  ENVX=(LC_ALL=C.UTF-8 timeout 300)
  t0="$(date +%s%N)"
  run_sc "$1"
  t1="$(date +%s%N)"
  ENVX=()
  local ms=$(((t1 - t0) / 1000000))
  [ "$ms" -le 20000 ] || { why "the call returned after $ms ms (exit $RC), want within 20000 ms"; ok=1; }
  if [ "$RC" != 124 ]; then
    read_section && body && same "$BODY" "$BASE" || { why "other figures than with an ordinary report"; ok=1; }
  fi
  return $ok
}

# AC-L114, S7: no line of this wave is "not recorded", beside the findings.
p_not_recorded() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/bf-BC.md '/^MISSES: /d'; plant_edit .wave/cl.md '/^MISSES: /d'
  want="$BASE"; w "$MB" '- misses: not recorded (findings: 4)'
  expect_body "$1" "$want" || { why "no MISSES line and four findings"; ok=1; }

  state_edit '.phases.BC.findings = 0 | .phases.SEA.findings = 0'
  plant_edit .wave/findings/BC.md 's/^FINDINGS: 3$/FINDINGS: 0/'
  plant_edit .wave/findings/SEA.md 's/^FINDINGS: 1$/FINDINGS: 0/'
  want="$BASE"; w "$MB" '- misses: not recorded (findings: 0)'
  expect_body "$1" "$want" || { why "no MISSES line and no finding"; ok=1; }
  return $ok
}

# A solo wave has no rows, so no file of it is read for MISSES lines: "not
# recorded" would be said of a task that recorded its miss as told. The state is
# the one the real start script leaves.
p_solo_misses() { # p_solo_misses <script>
  local ok=0 d
  [ -d "$WORK/plug-solo" ] || mkrealplug solo >/dev/null
  d="$(mkproj)"
  P="$WORK/solo-${d##*/}"
  mv "$d" "$P" || { why "not planted: no scratch project"; return 1; }
  (cd "$P" && env CLAUDE_PROJECT_DIR="$P" bash "$WORK/plug-solo/scripts/wave-init.sh" --wave 1 --solo --feature sample) \
    > "$WORK/start.out" 2>&1 || { why "not planted: the solo start failed: $(tr '\n' ' ' < "$WORK/start.out")"; return 1; }
  [ "$(jq -r .mode "$P/.wave/state.json")" = solo ] || { why "not planted: the state is not solo"; return 1; }
  printf '{"agent":"a1","phase":"solo","role":"lead","output":1}\n' > "$P/.wave/ledger.jsonl"
  # The task records its miss in the project lessons file, as it is told.
  printf '# Project lessons\nNext id: P-0001\n\n## Covered by the catalogue\n- L-0001: a sample miss.\n' > "$P/.wave/lessons.md"
  run_sc "$1"
  read_section || return 1
  body || return 1
  same "$BODY" '- misses: not counted in solo mode' || ok=1
  return $ok
}

# AC-L198, S13.
p_block_decides_misses() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/bf-BC.md '/^LESSONS: /d'
  want="$BASE"; w '- BF-BC: block' '- BF-BC: no block'
  expect_body "$1" "$want" || { why "a MISSES line in a file without any block counts"; ok=1; }

  local other
  for other in 0 10; do
    fix
    plant_edit .wave/bf-BC.md "s/^LESSONS: wave=1 /LESSONS: wave=$other /"
    want="$BASE"; w '- BF-BC: block' '- BF-BC: no block'; w "$MB" "$M_CL_ONLY"
    expect_body "$1" "$want" || { why "a MISSES line beside a block of wave $other does not count in wave 1"; ok=1; }
  done
  return $ok
}

# AC-L115, S8 and S11.
p_no_map() {
  local ok=0 kind
  for kind in absent empty header; do
    fix; clean "$1" || ok=1
    case "$kind" in
      absent) plant_remove .wave/lesson-catalogue/topics.tsv ;;
      empty)  plant_edit .wave/lesson-catalogue/topics.tsv 'd' ;;
      header) plant_edit .wave/lesson-catalogue/topics.tsv '2,$d' ;;
    esac
    expect_only "$1" '- lessons: no topic map found' || { why "map $kind"; ok=1; }
    command grep -qx '## Passing tests' <<<"$OUT" || { why "map $kind: the other sections are gone"; ok=1; }
  done
  return $ok
}

# A map that is there and may not be read is not a map that is missing.
p_map_unreadable() {
  local ok=0 map
  fix; clean "$1" || ok=1
  map="$P/.wave/lesson-catalogue/topics.tsv"
  chmod 000 "$map"
  if [ -r "$map" ]; then why "not planted: the map can still be read"; return 1; fi
  expect_only "$1" "- lessons: the topic map cannot be read: $map" || ok=1
  chmod 600 "$map"
  return $ok
}

# No row line can be written when the rows of the state have a wrong shape, or
# the table of the rows in the plugin folder cannot be read. The section says so
# and names the file; it claims nothing about misses, whose files it did not
# read. The line on the project lessons file stays.
rows_said() { # rows_said <file to be named>
  local line="- lessons: rows not readable: $1"
  read_section || return 1
  body || return 1
  command grep -qxF -- "$line" <<<"$BODY" || { why "section differs: want the line '$line', got [$(printf '%s' "$BODY" | tr '\n' ';')]"; return 1; }
  if command grep -qE '^- [A-Z][A-Z0-9-]*: |^- misses: (total=|not recorded)' <<<"$BODY"; then
    why "section differs: a row or a misses figure beside rows that cannot be read: [$(printf '%s' "$BODY" | tr '\n' ';')]"; return 1
  fi
}
p_rows_state() { # p_rows_state <script>: a list of rows of a wrong shape in the state
  local ok=0 filter
  fix; clean "$1" || ok=1
  # The control: a list with no row is a good list.
  fix; state_edit '.phases = {}'
  run_sc "$1"
  if read_section; then
    if command grep -q '^- lessons: rows not readable' <<<"$SECTION"; then why "an empty list of rows is reported: $SECTION"; ok=1; fi
  else ok=1; fi
  for filter in '.phases = "done"' '.phases = ["AC","DR"]' '.phases = {AC: "done", DR: "done"}'; do
    fix; state_edit "$filter"
    run_sc "$1"
    rows_said "$P/.wave/state.json" || { why "state $filter"; ok=1; }
  done
  return $ok
}
p_rows_table() { # p_rows_table: the plugin folder's hooks/phases.tsv
  local ok=0 kind plug table
  for kind in absent unreadable empty; do
    plug="$WORK/plug-rows-$kind"
    [ -d "$plug" ] || mkrealplug "rows-$kind" >/dev/null
    table="$plug/hooks/phases.tsv"
    # The control: with the table this plugin folder gives the good section.
    fix; expect_body "$plug/scripts/wave-scorecard.sh" "$BASE" || { why "not planted: the copied plugin does not give the good section"; return 1; }
    cp "$table" "$WORK/phases.saved"
    case "$kind" in
      absent) rm -f "$table" ;;
      empty) : > "$table" ;;
      unreadable)
        chmod 000 "$table"
        if [ -r "$table" ]; then why "not planted: the table can still be read"; return 1; fi ;;
    esac
    run_sc "$plug/scripts/wave-scorecard.sh"
    rows_said "$table" || { why "table $kind"; ok=1; }
    rm -f "$table"; cp "$WORK/phases.saved" "$table"
  done
  return $ok
}

# AC-L214, S14, and D-176: each reason has its own line. After "none" and
# "failed" a start leaves no copy. "no-copy" is the control beside them: no copy
# and a brief file that gives no reason.
NOT_PREPARED='- lessons: not prepared for this wave'
MOVED="$WORK/moved/.wave/lesson-catalogue/topics/" # a folder that is never made
np_line() { # np_line <kind> -> the one line of the section
  local reason
  case "$1" in
    no-copy|old-start)         reason='there is no copy of the catalogue' ;;
    no-brief)                  reason='there is no brief file' ;;
    other|longer|earlier-copy) reason='the brief file is of another wave' ;;
    none)                      reason='no catalogue found' ;;
    failed)                    reason='the copy failed' ;;
    moved)                     reason="the brief file names a folder that does not exist: $MOVED" ;;
    *)                         reason="test error: no line for $1" ;;
  esac
  printf '%s (%s)' "$NOT_PREPARED" "$reason"
}
not_prepared_state() { # not_prepared_state <kind>: one reason, in a fresh project
  case "$1" in
    earlier-copy) fix; state_edit '.wave = "2"' ;;   # copy, brief and blocks of wave 1
    *) fix ;;
  esac
  case "$1" in
    no-copy)   plant_remove .wave/lesson-catalogue ;;
    no-brief)  plant_remove .wave/lessons-brief.md ;;
    other)     plant_edit .wave/lessons-brief.md 's/^wave: 1$/wave: 0/' ;;
    longer)    plant_edit .wave/lessons-brief.md 's/^wave: 1$/wave: 10/' ;;
    none)      plant_remove .wave/lesson-catalogue; plant_edit .wave/lessons-brief.md 's/^topics: .*/topics: none (no catalogue found)/' ;;
    failed)    plant_remove .wave/lesson-catalogue; plant_edit .wave/lessons-brief.md 's/^topics: .*/topics: none (the copy failed)/' ;;
    old-start) plant_remove .wave/lesson-catalogue; plant_remove .wave/lessons-brief.md ;;
    moved)     plant_edit .wave/lessons-brief.md "s|^topics: .*|topics: $MOVED|" ;;
  esac
}
p_not_prepared() {
  local ok=0 kind
  fix; clean "$1" || ok=1
  for kind in ${NP_KINDS}; do
    not_prepared_state "$kind"
    expect_only "$1" "$(np_line "$kind")" || { why "$kind"; ok=1; }
    { command grep -qx '## Passing tests' <<<"$OUT" && command grep -qx '## TDE-GREEN' <<<"$OUT"; } \
      || { why "$kind: the other sections are gone"; ok=1; }
  done
  return $ok
}
NP_KINDS=''

# T2: the state as the real start script leaves it after a preparation that
# failed, not a brief file written by hand. A plugin folder with the real
# scripts and the real catalogue; one of the two lacks a topic file.
mkrealplug() { # mkrealplug <name> -> the folder
  local d="$WORK/plug-$1"
  mkdir -p "$d/framework/lessons"
  cp -a "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$WV_REPO_ROOT/.claude-plugin" "$d/"
  cp -a "$WV_REPO_ROOT/framework/lessons/." "$d/framework/lessons/"
  rm -rf "$d/framework/lessons/__pycache__"
  printf '%s' "$d"
}
real_start() { # real_start <plugin folder>: a new project in P with a started wave 1
  local d
  d="$(mkproj)"
  P="$WORK/started-${d##*/}"
  mv "$d" "$P" || { why "not planted: no scratch project"; return 1; }
  (cd "$P" && env CLAUDE_PROJECT_DIR="$P" bash "$1/scripts/wave-init.sh" --wave 1 --mode full --feature sample) \
    > "$WORK/start.out" 2>&1 || { why "not planted: the start failed: $(tr '\n' ' ' < "$WORK/start.out")"; return 1; }
  # A scorecard needs one dispatch in the ledger.
  printf '{"agent":"a1","phase":"AC","role":"lead","output":1}\n' > "$P/.wave/ledger.jsonl"
}
p_real_start() { # p_real_start <script>
  local ok=0 whole gap got
  whole="$(mkrealplug whole)"
  gap="$(mkrealplug gap)"
  [ -s "$gap/framework/lessons/topics/shell.md" ] || { why "not planted: the catalogue has no topics/shell.md"; return 1; }
  rm -f "$gap/framework/lessons/topics/shell.md"

  # The control: after a start from the whole catalogue the lessons are prepared.
  real_start "$whole" || return 1
  [ -d "$P/.wave/lesson-catalogue" ] || { why "not planted: the start from the whole catalogue left no copy"; return 1; }
  run_sc "$1"
  read_section || return 1
  if command grep -q '^- lessons: not prepared' <<<"$SECTION"; then why "the control start is shown as not prepared: $SECTION"; ok=1; fi

  real_start "$gap" || return 1
  got="$(sed -n 's/^topics: //p' "$P/.wave/lessons-brief.md")"
  [ "$got" = 'none (the installed catalogue is incomplete)' ] \
    || { why "not planted: the topics: line of the brief file reads '$got'"; return 1; }
  [ ! -e "$P/.wave/lesson-catalogue" ] || { why "not planted: the failed start left a copy"; return 1; }
  expect_only "$1" "$NOT_PREPARED (the installed catalogue is incomplete)" || ok=1
  return $ok
}

# AC-L197, S12: a file older than the start of the wave does not count.
p_file_age() {
  local ok=0 zone
  fix; clean "$1" || ok=1
  stamp "$P/.wave/ac.md" -1
  want="$BASE"; w '- AC: block' '- AC: no block'
  expect_body "$1" "$want" || { why "a block in a file one second older than the start"; ok=1; }

  fix; stamp "$P/.wave/bf-BC.md" -1
  want="$BASE"; w '- BF-BC: block' '- BF-BC: no block'; w "$MB" "$M_CL_ONLY"
  expect_body "$1" "$want" || { why "a MISSES line in a file older than the start"; ok=1; }

  fix; stamp "$P/.wave/cl.md" -1
  want="$BASE"; w '- CL: block' '- CL: no block'; w "$MB" "$M_BF_ONLY"
  expect_body "$1" "$want" || { why "a cl.md older than the start"; ok=1; }

  fix; stamp "$P/.wave/checkpoints/one-ccp.md" -1
  want="$BASE"; w '- CCP: block' '- CCP: no block'
  expect_body "$1" "$want" || { why "a block in a checkpoint file older than the start"; ok=1; }

  for zone in UTC0 AAA-12 BBB+12; do
    ENVX=("TZ=$zone")
    fix; stamp "$P/.wave/ac.md" 0; stamp "$P/.wave/bf-BC.md" 1; stamp "$P/.wave/cl.md" 0
    expect_body "$1" "$BASE" || { why "files of the same second and one second younger count (TZ=$zone)"; ok=1; }
    fix; stamp "$P/.wave/ac.md" -1
    want="$BASE"; w '- AC: block' '- AC: no block'
    expect_body "$1" "$want" || { why "one second older does not count (TZ=$zone)"; ok=1; }
    ENVX=()
  done

  local filter
  for filter in '.started = "unreadable"' 'del(.started)'; do
    fix; state_edit "$filter"
    stamp "$P/.wave/ac.md" -86400
    expect_body "$1" "$BASE" || { why "without a readable start the id alone decides ($filter)"; ok=1; }
  done
  return $ok
}
# The state N74 spoils: a file one second older than the start, east of UTC.
p_file_age_east() {
  local ok=0
  ENVX=("TZ=AAA-12")
  fix; stamp "$P/.wave/ac.md" -1
  want="$BASE"; w '- AC: block' '- AC: no block'
  expect_body "$1" "$want" || ok=1
  ENVX=()
  return $ok
}

# AC-L199: two runs print the same bytes and write nothing but the scorecard.
snapshot() {
  (cd "$P" && find . -path ./.git -prune -o ! -name scorecard.md ! -name out.md -print | LC_ALL=C sort)
  (cd "$P" && find . -path ./.git -prune -o -type f ! -name scorecard.md ! -name out.md -print0 \
    | LC_ALL=C sort -z | xargs -0 stat -c '%n %s %y')
  (cd "$P" && find . -path ./.git -prune -o -type f ! -name scorecard.md ! -name out.md -print0 \
    | LC_ALL=C sort -z | xargs -0 md5sum)
}
p_repeatable() {
  local ok=0 status before first
  for status in active closed; do
    fix
    [ "$status" = closed ] && state_edit '.status = "closed"'
    before="$(snapshot)"
    run_sc "$1"; first="$OUT"
    read_section || ok=1
    # Looked at before the second run: a script that writes into what it reads
    # would otherwise be reported only for printing something else.
    [ "$(snapshot)" = "$before" ] || { why "$status wave: the script wrote something besides the scorecard"; ok=1; }
    run_sc "$1"
    [ "$OUT" = "$first" ] || { why "$status wave: two runs print different bytes"; ok=1; }
    run_sc "$1" --out "$P/out.md"
    [ "$OUT" = "$first" ] || { why "$status wave: --out prints different bytes"; ok=1; }
    [ -f "$P/out.md" ] && [ "$(cat "$P/out.md")" = "$first" ] || { why "$status wave: the --out file differs from the print"; ok=1; }
    [ "$(snapshot)" = "$before" ] || { why "$status wave: the script wrote something besides the scorecard"; ok=1; }
  done
  return $ok
}

# AC-L215: the line on the project lessons file.
project_line() { printf '%s\n' "$SECTION" | tail -n 1; }

checker_line() { # checker_line <file> -> the line the real checker gives for it
  python3 -I "$CHECKER" project "$1" 2>/dev/null | tail -n 1
}

# "- project lessons: <result>; to list them: <command>". The quoting of the
# command is not ruled: it is run as printed and must end with the same result.
faults_line() { # faults_line <result line>
  local line head cmd got
  line="$(project_line)"
  head="- project lessons: $1; to list them: "
  case "$line" in
    "$head"'python3 -I '*) : ;;
    *) why "section differs: want '${head}python3 -I <check.py> project <file>' as the last line, got '$line'"; return 1 ;;
  esac
  cmd="${line#"$head"}"
  got="$(cd "$WORK" && bash -c "$cmd" 2>/dev/null | tail -n 1)"
  [ "$got" = "$1" ] || why "section differs: the command '$cmd' does not end with '$1' but with '$got'"
}

p_project_real() { # p_project_real <script> <clean|fault>
  local ok=0 result faults=0
  fix
  if [ "$2" = fault ]; then
    faults=1
    plant_write .wave/lessons.md '# Project lessons
Next id: P-0002

### P-0001 must When a list gains a new state
- Check: Open every screen that filters on the state.
- Why: A record can be saved and shown nowhere.
- Seen: wave 1 SEA
- Guard: none'
  fi
  run_sc "$1"
  read_section || ok=1
  if [ ! -f "$CHECKER" ]; then why "framework/lessons/check.py is missing"; return 1; fi
  result="$(checker_line "$P/.wave/lessons.md")"
  case "$result" in
    "RESULT project faults=$faults "*) : ;;
    *) why "the checker does not give faults=$faults for the $2 fixture: '$result'"; return 1 ;;
  esac
  [ "$ok" = 0 ] || return 1
  if [ "$faults" != 0 ]; then faults_line "$result"; return; fi
  [ "$(project_line)" = "- project lessons: $result" ] || why "section differs: want '- project lessons: $result' as the last line, got '$(project_line)'"
}

not_checked() { # the last line says "not checked" with a reason, never a result
  local line
  read_section || return 1
  body || return 1
  line="$(project_line)"
  printf '%s\n' "$line" | command grep -qE '^- project lessons: not checked \([^)].*\)$' \
    || { why "section differs: want '- project lessons: not checked (<reason>)', got '$line'"; return 1; }
  case "$line" in *faults=0*) why "section differs: a line without a result holds faults=0: $line"; return 1 ;; esac
  same "$BODY" "$BASE"
}

p_no_project_file() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_remove .wave/lessons.md
  run_sc "$1"; not_checked || ok=1
  return $ok
}

# A PATH that holds every command of the system but Python.
NOPY="$WORK/nopy"
mkdir -p "$NOPY"
for d in /usr/local/bin /usr/bin /bin; do ln -s "$d"/* "$NOPY"/ 2>/dev/null; done
rm -f "$NOPY"/python*
( PATH="$NOPY"; command -v python3 >/dev/null 2>&1 ) && fail "not planted: python3 is still found on the reduced PATH"
( PATH="$NOPY"; command -v jq >/dev/null 2>&1 && command -v bash >/dev/null 2>&1 ) || fail "test error: jq or bash is missing on the reduced PATH"

p_no_python() {
  local ok=0
  fix; clean "$1" || ok=1
  ENVX=("PATH=$NOPY")
  run_sc "$1"; not_checked || ok=1
  ENVX=()
  return $ok
}

# A scratch plugin folder: the real scripts and hooks, with a map and a stand-in
# checker of its own.
mkplug() { # mkplug <name> -> the folder
  local d="$WORK/plug-$1"
  mkdir -p "$d/framework/lessons"
  cp -a "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$d/"
  write_map "$d/framework/lessons/topics.tsv"
  cat > "$d/framework/lessons/check.py" <<'PY'
import sys
with open(__file__ + ".args", "w") as out:
    out.write("\n".join([str(sys.flags.isolated)] + sys.argv[1:]) + "\n")
print("NEAR a line before the result")
print("RESULT project faults=7 files=1 entries=3")
sys.exit(1)
PY
  printf '%s' "$d"
}
PLUG="$(mkplug stand-in)"
STAND_IN_RESULT='RESULT project faults=7 files=1 entries=3'

p_no_checker() { # p_no_checker <script of a plugin folder that lacks only check.py>
  fix
  run_sc "$1"; not_checked
}
p_no_result() { # p_no_result <script of a plugin folder whose checker gives no result>
  fix
  run_sc "$1"; not_checked
}

# The call: python3 -I <plugin folder>/framework/lessons/check.py project <file>,
# the file taken whole from the third line of the brief file, without --root.
p_call() {
  local ok=0 kind path args
  for kind in default shared space; do
    fix
    path="$P/.wave/lessons.md"
    case "$kind" in
      shared)
        path="$P/docs/wave-lessons.md"
        plant_write docs/wave-lessons.md '# Project lessons
Next id: P-0001'
        brief 1 "" "$path" ;;
      space)
        mv "$P" "$P with a space"; P="$P with a space"
        path="$P/.wave/lessons.md"
        brief 1 ;;
    esac
    rm -f "$PLUG/framework/lessons/check.py.args"
    run_sc "$1"
    # Read before the printed command is run: that run records its own arguments.
    args="$(cat "$PLUG/framework/lessons/check.py.args" 2>/dev/null)"
    if read_section; then
      faults_line "$STAND_IN_RESULT" || { why "$kind"; ok=1; }
    else ok=1; fi
    [ "$args" = "1
project
$path" ] || { why "$kind: want the checker run with -I and the arguments 'project $path', got '$(printf '%s' "$args" | tr '\n' ' ')'"; ok=1; }
  done
  return $ok
}

# AC-L216: rows and topics come from the map of the copy.
PLUG_LESS="$(mkplug updated)"
sed -i 's/ES,SEA,BSEA/ES,BSEA/' "$PLUG_LESS/framework/lessons/topics.tsv"
command grep -q 'SEA,' "$PLUG_LESS/framework/lessons/topics.tsv" && command grep -q $'\tES,BSEA\t' "$PLUG_LESS/framework/lessons/topics.tsv" \
  || fail "not planted: the installed map of the updated plugin still has SEA"
PLUG_NOCHECK="$(mkplug no-checker)"
rm -f "$PLUG_NOCHECK/framework/lessons/check.py"
[ -f "$PLUG_NOCHECK/framework/lessons/topics.tsv" ] && [ ! -e "$PLUG_NOCHECK/framework/lessons/check.py" ] \
  || fail "not planted: the plugin folder must hold the map and no check.py"
PLUG_NONE="$(mkplug none)"
rm -rf "$PLUG_NONE/framework"
[ ! -e "$PLUG_NONE/framework" ] || fail "not planted: the plugin folder still has a catalogue"

p_map_updated() { # <script of the plugin whose installed map lost SEA>
  local ok=0
  fix; expect_body "$1" "$BASE" || { why "the plugin updated after the start changes the rows"; ok=1; }
  return $ok
}
p_map_of_copy() { # a code taken out of the copy takes its line away
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/lesson-catalogue/topics.tsv 's/ES,SEA,BSEA/ES,BSEA/'
  want="$BASE"; w '- SEA: block' ''
  expect_body "$1" "$want" || ok=1
  return $ok
}
p_no_installed() { # <script of a plugin folder without a catalogue>
  fix
  run_sc "$1"; not_checked
}

# ---- the fixes of the product scans (D-176) --------------------------------

# SE-03: stand-ins for date, each refusing one option that not every system has.
REAL_DATE="$(command -v date)"
mkdate() { # mkdate <name> <case pattern of the refused arguments> -> the folder
  local d="$WORK/date-$1"
  mkdir -p "$d"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'for a in "$@"; do case "$a" in %s) echo "date: invalid option" >&2; exit 1 ;; esac; done\n' "$2"
    printf 'exec %q "$@"\n' "$REAL_DATE"
  } > "$d/date"
  chmod +x "$d/date"
  printf '%s' "$d"
}
NO_D="$(mkdate no-d '-d*|-u*d*|--date*')"
NO_R="$(mkdate no-r '-r*|-u*r*|--reference*')"
( PATH="$NO_D:$PATH"; date -d @0 >/dev/null 2>&1 ) && fail "not planted: the stand-in date takes -d"
( PATH="$NO_R:$PATH"; date -r "$SC" >/dev/null 2>&1 ) && fail "not planted: the stand-in date takes -r"
( PATH="$NO_D:$PATH"; date +%s >/dev/null 2>&1 ) && ( PATH="$NO_R:$PATH"; date +%s >/dev/null 2>&1 ) \
  || fail "test error: a stand-in date does not run"
AGE_UNKNOWN='- lessons: age of the files not checked'

# Two old files and the rest fresh. With "may-not-tell", the script may instead
# say that it cannot tell an age, and then counts the files as they are.
p_age_tool() { # p_age_tool <script> <stand-in folder> <strict|may-not-tell>
  local ok=0
  ENVX=("PATH=$2:$PATH")
  fix; stamp "$P/.wave/ac.md" -1; stamp "$P/.wave/bf-BC.md" -1
  want="$BASE"; w '- AC: block' '- AC: no block'; w '- BF-BC: block' '- BF-BC: no block'; w "$MB" "$M_CL_ONLY"
  run_sc "$1"
  if read_section && body; then
    if [ "$3" = strict ] || ! command grep -qxF -- "$AGE_UNKNOWN" <<<"$BODY"; then
      same "$BODY" "$want" || { why "two files older than the start"; ok=1; }
    else
      same "$BODY" "$BASE
$AGE_UNKNOWN" || { why "age not told"; ok=1; }
    fi
  else ok=1; fi
  ENVX=()
  return $ok
}

# SE2-05: a state file that cannot be parsed. Nothing is scored and nothing is
# written.
p_bad_state() {
  local ok=0 kind earlier before
  for kind in cut-off empty; do
    for earlier in with without; do
      fix
      if [ "$earlier" = with ]; then
        run_sc "$1"
        [ -s "$P/.wave/scorecard.md" ] || { why "no earlier scorecard could be made"; return 1; }
        cp -p "$P/.wave/scorecard.md" "$WORK/scorecard.earlier"
      fi
      case "$kind" in
        cut-off) printf '{"wave": "1", "phases": {' > "$P/.wave/state.json" ;;
        empty)   : > "$P/.wave/state.json" ;;
      esac
      before="$(snapshot)"
      run_sc "$1"
      [ "$RC" != 0 ] || { why "$kind state: the script ended with 0"; ok=1; }
      case "$ERR" in
        *state.json*'not valid JSON'*) : ;;
        *) why "$kind state: standard error does not say that state.json is not valid JSON: '$ERR'"; ok=1 ;;
      esac
      if command grep -q '^# Wave ' <<<"$OUT"; then why "$kind state: a scorecard is printed"; ok=1; fi
      if [ "$earlier" = with ]; then
        cmp -s "$WORK/scorecard.earlier" "$P/.wave/scorecard.md" || { why "$kind state: the earlier scorecard was changed"; ok=1; }
      else
        [ ! -e "$P/.wave/scorecard.md" ] || { why "$kind state: a scorecard file was written"; ok=1; }
      fi
      [ "$(snapshot)" = "$before" ] || { why "$kind state: the script wrote something"; ok=1; }
    done
  done
  return $ok
}

# T3: a state file that is valid JSON but no object is no wave state.
p_no_object() {
  local ok=0 content earlier before
  for content in '[]' '5' 'null' '"x"'; do
    for earlier in with without; do
      fix
      if [ "$earlier" = with ]; then
        run_sc "$1"
        [ -s "$P/.wave/scorecard.md" ] || { why "no earlier scorecard could be made"; return 1; }
        cp -p "$P/.wave/scorecard.md" "$WORK/scorecard.earlier"
      fi
      plant_write .wave/state.json "$content"
      before="$(snapshot)"
      run_sc "$1"
      [ "$RC" != 0 ] || { why "state $content: the script ended with 0, standard error: '$ERR'"; ok=1; }
      case "$ERR" in
        *state.json*'not a valid wave state'*) : ;;
        *) why "state $content: standard error does not say that state.json is not a valid wave state: '$ERR'"; ok=1 ;;
      esac
      if command grep -q '^# Wave ' <<<"$OUT"; then why "state $content: a scorecard is printed"; ok=1; fi
      if [ "$earlier" = with ]; then
        cmp -s "$WORK/scorecard.earlier" "$P/.wave/scorecard.md" || { why "state $content: the earlier scorecard was changed"; ok=1; }
      else
        [ ! -e "$P/.wave/scorecard.md" ] || { why "state $content: a scorecard file was written"; ok=1; }
      fi
      [ "$(snapshot)" = "$before" ] || { why "state $content: the script wrote something"; ok=1; }
    done
  done
  return $ok
}

# The body is BASE and the last line is exactly "not checked (<reason>)".
not_checked_as() { # not_checked_as <script> <reason>
  local line="- project lessons: not checked ($2)"
  run_sc "$1"
  read_section || return 1
  body || return 1
  [ "$(project_line)" = "$line" ] || { why "section differs: want '$line' as the last line, got '$(project_line)'"; return 1; }
  same "$BODY" "$BASE"
}

# SE2-06, SE-14, ES-05: a result with files=0 is no result on the project file.
p_read_nothing() { # p_read_nothing <script of the plugin whose checker reads no file>
  fix; not_checked_as "$1" 'topics: no topic file'
}
# The same with the real checker and a project file that may not be read.
p_project_unreadable() {
  local ok=0 first
  fix; clean "$1" || ok=1
  chmod 000 "$P/.wave/lessons.md"
  if [ -r "$P/.wave/lessons.md" ]; then why "not planted: the file can still be read"; return 1; fi
  first="$(python3 -I "$CHECKER" project "$P/.wave/lessons.md" 2>/dev/null | sed -n 's/^FAULT [^ ]* \(.*\):[0-9][0-9]*: /\1: /p' | head -n 1)"
  [ -n "$first" ] || { why "the checker gives no fault for a file that cannot be read"; return 1; }
  not_checked_as "$1" "$first" || ok=1
  chmod 600 "$P/.wave/lessons.md"
  return $ok
}
# A plugin folder without its topic files: the reason names the path of the
# fault, so it is not taken for a fault of the project lessons file.
p_damaged_plugin() { # p_damaged_plugin: the real checker in a damaged plugin folder
  local ok=0 plug
  plug="$WORK/plug-no-topic-files"
  [ -d "$plug" ] || mkrealplug no-topic-files >/dev/null
  rm -rf "$plug/framework/lessons/topics"
  fix; not_checked_as "$plug/scripts/wave-scorecard.sh" 'framework/lessons/topics: no topic file' || ok=1
  return $ok
}
# SE2-08: something that is not a file stands where the file belongs.
p_project_folder() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_remove .wave/lessons.md; mkdir "$P/.wave/lessons.md"
  not_checked_as "$1" "not a regular file: $P/.wave/lessons.md" || ok=1
  return $ok
}
# SE2-14: an exit code above 1 is no result; a crash keeps its cause.
p_checker_exit() { # p_checker_exit <script of the plugin whose checker ends 3>
  fix; not_checked_as "$1" 'the checker gave no result'
}
p_checker_crash() { # p_checker_crash <script of the plugin whose checker raises>
  fix; not_checked_as "$1" 'the checker gave no result: ValueError: sample cause'
}

# SE-11, BS-8, ES-09: a cl.md that is there is never "no file".
p_cleanup_named() { # p_cleanup_named <script> <empty|unreadable>
  local ok=0 status line
  for status in done running; do
    fix; clean "$1" || ok=1
    [ "$status" = done ] || state_edit '.phases.CL = {status: "running"}'
    case "$2" in
      empty) : > "$P/.wave/cl.md"; stamp "$P/.wave/cl.md"; line='- CL: empty file' ;;
      unreadable)
        chmod 000 "$P/.wave/cl.md"
        if [ -r "$P/.wave/cl.md" ]; then why "not planted: cl.md can still be read"; return 1; fi
        line='- CL: file not readable' ;;
    esac
    want="$BASE"; w "$MB" "$M_BF_ONLY"
    if [ "$status" = done ]; then
      w '- CL: block' "$line"
      [ "$2" != unreadable ] || want="$want
- misses not readable: cl.md"
    else
      w '- CL: block' ''
    fi
    run_sc "$1"
    if read_section && body; then
      # Beside a report on a file that cannot be read the totals are not ruled.
      if [ "$status.$2" = done.unreadable ]; then
        same "$(reports | sed '/^- misses: total=/d')" "$(printf '%s\n' "$want" | sed '/^- misses: total=/d')" \
          || { why "$2 cl.md, CL $status"; ok=1; }
      else
        same "$BODY" "$want" || { why "$2 cl.md, CL $status"; ok=1; }
      fi
    else ok=1; fi
    chmod 600 "$P/.wave/cl.md"
  done
  return $ok
}

# SE-13: no row recorded a count, so no number is known.
p_findings_unknown() {
  local ok=0
  fix; clean "$1" || ok=1
  plant_edit .wave/bf-BC.md '/^MISSES: /d'; plant_edit .wave/cl.md '/^MISSES: /d'
  state_edit 'del(.phases[].findings)'
  want="$BASE"; w "$MB" '- misses: not recorded (findings: unknown)'
  expect_body "$1" "$want" || ok=1
  return $ok
}

# ---- changed copies --------------------------------------------------------

# mkwrap <name> <real script> <code before> <code after>: the same command line;
# "after" sees the output in $out and the exit code in $code and may change both.
mkwrap() {
  local f="$WORK/wrap-$1.sh"
  {
    printf 'set -u\n%s\n' "$3"
    printf 'out="$(bash %q "$@")"\ncode=$?\n' "$2"
    printf '%s\n' "$4"
    printf 'printf "%%s\\n" "$out"\nexit "$code"\n'
  } > "$f"
  bash -n "$f" || fail "test error: the changed copy $1 does not parse"
  printf '%s' "$f"
}
ARTIFACTS='.wave/*.md .wave/findings/*.md .wave/checkpoints/*.md'
N19="$(mkwrap n19 "$SC" "id=\"\$(jq -r .wave .wave/state.json)\"; sed -i \"s/^LESSONS: wave=[^ ]* /LESSONS: wave=\$id /\" $ARTIFACTS" '')"
N20="$(mkwrap n20 "$SC" "for f in $ARTIFACTS; do awk '/^LESSONS: / { if (seen++) next } { print }' \"\$f\" > \"\$f.cut\" && cat \"\$f.cut\" > \"\$f\"; rm -f \"\$f.cut\"; done" '')"
N73="$(mkwrap n73 "$SC" 'sed -i "s/^LESSONS: wave=1x2 /LESSONS: wave=1.2 /" .wave/ac.md' '')"
N74="$(mkwrap n74 "$SC" 'jq ".started = \"2026-09-09T00:00:00Z\"" .wave/state.json > .wave/state.n && cat .wave/state.n > .wave/state.json; rm -f .wave/state.n' '')"
N75="$(mkwrap n75 "$SC" '' 'printf "{\"agent\":\"a2\",\"phase\":\"AC\",\"role\":\"lead\",\"output\":0,\"note\":\"lessons\"}\n" >> .wave/ledger.jsonl')"
N81="$(mkwrap n81 "$SC" 'id="$(jq -r .wave .wave/state.json)"; [ -f .wave/lessons-brief.md ] && sed -i "s/^wave: .*/wave: $id/" .wave/lessons-brief.md' '')"
N82="$(mkwrap n82 "$SC" '' 'out="$(printf "%s\n" "$out" | sed "s/^- project lessons: not checked .*/- project lessons: RESULT project faults=0 files=1 entries=0/")"')"
N83="$(mkwrap n83 "$SC" '' 'case "$out" in *"- project lessons: RESULT project faults=1 "*) code=1 ;; esac')"
N84="$(mkwrap n84 "$PLUG_LESS/scripts/wave-scorecard.sh" "cp $(printf '%q' "$PLUG_LESS/framework/lessons/topics.tsv") .wave/lesson-catalogue/topics.tsv" '')"

# N17: the section printed above the rest.
N17="$(mkwrap n17 "$SC" '' 'out="$(printf "%s\n" "$out" | awk '\''$0 == "## Lessons" { on = 1 } on { moved = moved $0 "\n"; next } { rest = rest $0 "\n" } END { printf "%s%s", moved, rest }'\'')"')"

# The copies for the fixes of D-176.
N_AGE="$(mkwrap age "$SC" 'jq "del(.started)" .wave/state.json > .wave/state.n && cat .wave/state.n > .wave/state.json; rm -f .wave/state.n' '')"
N_STATE="$(mkwrap state "$SC" '' 'printf "x\n" >> .wave/scorecard.md')"
N_EMPTY="$(mkwrap empty-cl "$SC" '' 'out="$(printf "%s\n" "$out" | sed "s/^- CL: empty file$/- CL: no file/")"')"
N_UNKNOWN="$(mkwrap unknown "$SC" '' 'out="$(printf "%s\n" "$out" | sed "s/findings: unknown/findings: 0/")"')"
PLUG_SOLO="$(mkrealplug solo)"
N_SOLO="$(mkwrap solo "$PLUG_SOLO/scripts/wave-scorecard.sh" '' 'out="$(printf "%s\n" "$out" | sed "s/^- misses: not counted in solo mode$/- misses: not recorded (findings: unknown)/")"')"
N_MAP="$(mkwrap map "$SC" '' 'out="$(printf "%s\n" "$out" | sed "s/^- lessons: the topic map cannot be read: .*/- lessons: no topic map found/")"')"
N_ROWS="$(mkwrap rows "$SC" '' 'out="$(printf "%s\n" "$out" | sed "/^- lessons: rows not readable/d")"')"

# Stand-in checkers: one reads no file, one ends 3 after a result, one raises.
PLUG_BLIND="$(mkplug blind)"
cat > "$PLUG_BLIND/framework/lessons/check.py" <<'PY'
print("FAULT in-no-topics topics:0: no topic file")
print("FAULT in-no-entries topics:0: no entry in the catalogue")
print("RESULT project faults=2 files=0 entries=0")
raise SystemExit(1)
PY
N_PATH="$(mkwrap path "$PLUG_BLIND/scripts/wave-scorecard.sh" '' 'out="$(printf "%s\n" "$out" | sed "s/(topics: no topic file)/(no topic file)/")"')"
PLUG_EXIT3="$(mkplug exit3)"
printf 'print("RESULT project faults=0 files=1 entries=0")\nraise SystemExit(3)\n' > "$PLUG_EXIT3/framework/lessons/check.py"
PLUG_CRASH="$(mkplug crash)"
printf 'raise ValueError("sample cause")\n' > "$PLUG_CRASH/framework/lessons/check.py"

# ---- run -------------------------------------------------------------------

declare -A PASSED=()
prop() { # prop <label> <function> <script> [args]
  local label="$1" fn="$2"; shift 2
  WHY=""; ENVX=()
  if "$fn" "$@"; then PASSED["$label"]=1; else fail "$label: ${WHY:-failed}"; fi
}
spoiled() { # spoiled <label of the property> <copy> <expected reason> <function> [args after the script]
  local label="$1" copy="$2" reason="$3" fn="$4"; shift 4
  # Without a passing real script a rejection of the copy would prove nothing.
  [ -n "${PASSED[$label]:-}" ] || return 0
  WHY=""; ENVX=()
  if "$fn" "$copy" "$@"; then
    fail "$label: the changed copy ${copy##*/} passes, so the check cannot fail"
    return 0
  fi
  case "$WHY" in
    *"$reason"*) : ;;
    *) fail "$label: the changed copy ${copy##*/} was rejected for another reason: $WHY" ;;
  esac
}

command grep -qx 'wv_scorecard_lessons' "$SC" \
  || fail "scripts/wave-scorecard.sh has no line that is exactly wv_scorecard_lessons"

prop 'L106 place and modes' p_place "$SC"
prop 'S1 artifact without a block' p_no_block "$SC"
prop 'S9 artifact deleted' p_no_file "$SC"
prop 'S6 skipped row' p_skipped_row "$SC"
prop 'L108 running row' p_running_row "$SC"
prop 'S4 block of an earlier wave' p_earlier_block "$SC"
prop 'N18 whole wave id' p_whole_id "$SC"
prop 'N73 id is text, not a pattern' p_id_is_text "$SC"
prop 'L111 id in the CLEANUP line is text' p_id_text_cleanup "$SC"
prop 'L214 id in the brief file is text' p_id_text_brief "$SC"
prop 'L109 lines that are no block' p_not_a_block "$SC"
prop 'L112 several blocks' p_many_blocks "$SC"
prop 'S5 checkpoints' p_checkpoints "$SC"
prop 'S3 cl.md of another wave' p_cleanup_file "$SC"
prop 'L108 cl.md while CL is not done' p_cleanup_not_done "$SC"
prop 'L113 lines added up' p_adds_up "$SC"
prop 'S2 parts do not add up' p_bad_sum "$SC"
prop 'S10 line not readable' p_unreadable "$SC"
prop 'L113 no record' p_no_record "$SC"
prop 'DEP-3 long lines in a report' p_long_blank_lines "$SC"
prop 'S7 misses not recorded' p_not_recorded "$SC"
prop 'misses in a solo wave' p_solo_misses "$PLUG_SOLO/scripts/wave-scorecard.sh"
prop 'S13 block of another wave beside MISSES' p_block_decides_misses "$SC"
prop 'S8 S11 no topic map' p_no_map "$SC"
prop 'topic map not readable' p_map_unreadable "$SC"
prop 'rows of a wrong shape in the state' p_rows_state "$SC"
prop 'table of the rows not readable' p_rows_table
NP_KINDS='no-copy old-start';         prop 'S14 not prepared: no copy' p_not_prepared "$SC"
NP_KINDS='no-brief';                  prop 'S14 not prepared: no brief file' p_not_prepared "$SC"
NP_KINDS='other longer earlier-copy'; prop 'S14 not prepared: brief of another wave' p_not_prepared "$SC"
NP_KINDS='none failed';               prop 'S14 not prepared: topics none' p_not_prepared "$SC"
NP_KINDS='moved';                     prop 'S14 not prepared: brief folder missing' p_not_prepared "$SC"
prop 'T2 reason after a real start' p_real_start "$SC"
prop 'S12 file older than the wave' p_file_age "$SC"
prop 'N74 start read east of UTC' p_file_age_east "$SC"
prop 'L199 repeatable and read only' p_repeatable "$SC"
prop 'L215 clean project file' p_project_real "$SC" clean
prop 'S15 project file with a fault' p_project_real "$SC" fault
prop 'S16 no project file' p_no_project_file "$SC"
prop 'L215 no Python' p_no_python "$SC"
prop 'L215 no check.py' p_no_checker "$PLUG_NOCHECK/scripts/wave-scorecard.sh"
PLUG_MUTE="$(mkplug mute)"
printf 'print("stopped early, faults=0 so far")\nraise SystemExit(1)\n' > "$PLUG_MUTE/framework/lessons/check.py"
prop 'L215 checker without a result' p_no_result "$PLUG_MUTE/scripts/wave-scorecard.sh"
prop 'L215 call of the checker' p_call "$PLUG/scripts/wave-scorecard.sh"
prop 'L216 plugin updated after the start' p_map_updated "$PLUG_LESS/scripts/wave-scorecard.sh"
prop 'L216 map of the copy' p_map_of_copy "$SC"
prop 'L216 no installed catalogue' p_no_installed "$PLUG_NONE/scripts/wave-scorecard.sh"
prop 'D-176 age without date -d' p_age_tool "$SC" "$NO_D" strict
prop 'D-176 age without date -r' p_age_tool "$SC" "$NO_R" may-not-tell
prop 'D-176 state file not JSON' p_bad_state "$SC"
prop 'T3 state file no object' p_no_object "$SC"
prop 'D-176 checker read no file' p_read_nothing "$PLUG_BLIND/scripts/wave-scorecard.sh"
prop 'damaged plugin folder named' p_damaged_plugin
prop 'D-176 project file not readable' p_project_unreadable "$SC"
prop 'D-176 project path is a folder' p_project_folder "$SC"
prop 'D-176 checker ends 3' p_checker_exit "$PLUG_EXIT3/scripts/wave-scorecard.sh"
prop 'D-176 checker crashes' p_checker_crash "$PLUG_CRASH/scripts/wave-scorecard.sh"
prop 'D-176 cl.md empty' p_cleanup_named "$SC" empty
prop 'D-176 cl.md not readable' p_cleanup_named "$SC" unreadable
prop 'D-176 findings unknown' p_findings_unknown "$SC"

spoiled 'D-176 age without date -d' "$N_AGE" 'section differs' p_age_tool "$NO_D" strict
spoiled 'D-176 state file not JSON' "$N_STATE" 'scorecard' p_bad_state
spoiled 'T3 state file no object' "$N_STATE" 'scorecard' p_no_object
spoiled 'D-176 cl.md empty' "$N_EMPTY" 'section differs' p_cleanup_named empty
spoiled 'D-176 findings unknown' "$N_UNKNOWN" 'section differs' p_findings_unknown
spoiled 'misses in a solo wave' "$N_SOLO" 'section differs' p_solo_misses
spoiled 'topic map not readable' "$N_MAP" 'section differs' p_map_unreadable
spoiled 'rows of a wrong shape in the state' "$N_ROWS" 'section differs' p_rows_state
spoiled 'D-176 checker read no file' "$N_PATH" 'section differs' p_read_nothing
spoiled 'L106 place and modes' "$N17" 'does not stand below' p_place
spoiled 'S4 block of an earlier wave' "$N19" 'section differs' p_earlier_block
spoiled 'L112 several blocks' "$N20" 'section differs' p_many_blocks
spoiled 'N73 id is text, not a pattern' "$N73" 'section differs' p_id_is_text
spoiled 'N74 start read east of UTC' "$N74" 'section differs' p_file_age_east
spoiled 'L199 repeatable and read only' "$N75" 'wrote something besides' p_repeatable
NP_KINDS='earlier-copy'
spoiled 'S14 not prepared: brief of another wave' "$N81" 'section differs' p_not_prepared
spoiled 'L215 no Python' "$N82" 'section differs' p_no_python
spoiled 'S15 project file with a fault' "$N83" 'ended with 1' p_project_real fault
spoiled 'L216 plugin updated after the start' "$N84" 'section differs' p_map_updated

exit $rc
