#!/usr/bin/env bash
# tests/cases/init-lessons-brief.sh -- .wave/lessons-brief.md, the four lines
# that scripts/wave-init.sh writes at a wave start, and the project lessons file
# that a wave in a linked work tree starts with.
#
# The start script runs from a small stand-in plugin tree in the scratch folder
# (copies of scripts/ and hooks/, plus a hand-made framework/lessons/), so the
# case does not depend on the shipped catalogue.
#
# Criteria: AC-L181 (the start half), AC-L184, AC-L185, AC-L186, AC-L189 (the two
# lines), AC-L209.
#
# EACH PROPERTY IS A "LEG": a function that takes a plugin tree and writes every
# problem it finds into $PROBLEMS. A leg is first run on the clean stand-in. Only
# a leg with no problem there judges its planted faults: each fault is a changed
# copy of the tree (a wrapper with the same command line that calls the real
# script and spoils one thing), shown to start a wave and end with 0, that the
# same leg must report with the words of that fault.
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

GIT_CONFIG_GLOBAL="$LESSONS_TMP/gitconfig"
printf '[user]\n\temail = wave-test@example.invalid\n\tname = Wave Test Harness\n' > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

WV_FAULT_TMP="$LESSONS_TMP/faults"
mkdir -p "$WV_FAULT_TMP"
export WV_FAULT_TMP

# ---- the stand-in plugin ------------------------------------------------------

sample_topic() {
  # sample_topic <file> <title> <id> <word>
  printf '# %s\nSearch this file for the lines that start with three hashes.\n\n### %s should When a %s list is sorted\n- Check: Read the first item of the %s list.\n- Why: The order can matter.\n' \
    "$2" "$3" "$4" "$4" > "$1"
}

TREE="$LESSONS_TMP/plugin"
mkdir -p "$TREE/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$TREE/"
[ -d "$WV_REPO_ROOT/.claude-plugin" ] && cp -R "$WV_REPO_ROOT/.claude-plugin" "$TREE/"
sample_topic "$TREE/framework/lessons/topics/alpha.md" alpha L-0001 short
sample_topic "$TREE/framework/lessons/topics/beta.md" beta L-0002 long
printf 'alpha\tsubject\tIs a short list sorted?\nbeta\tsubject\tIs a long list sorted?\n' > "$TREE/framework/lessons/topics.tsv"
printf 'next\tL-0003\n' > "$TREE/framework/lessons/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$TREE/framework/lessons/project-lessons-template.md"

dup() {
  # dup <tree> -> the path of a fresh copy of a plugin tree.
  local d
  d="$(mktemp -d "$LESSONS_TMP/tree.XXXXXX")"
  cp -R "$1/." "$d/"
  printf '%s' "$d"
}

# ---- projects and starts ------------------------------------------------------

proj() {
  # proj [<last part of the path>] -> the real path of a new git project.
  local d
  d="$(realpath "$(mkproj)")"
  if [ -n "${1:-}" ]; then
    mkdir -p "$d/$1"
    mv "$d/.git" "$d/$1/.git"
    d="$d/$1"
  fi
  printf '%s' "$d"
}

commit_one() {
  : > "$1/README.md"
  git -C "$1" add README.md
  git -C "$1" commit -q -m init
}

linked() {
  # linked <repository> <last part of the path> -> the real path of a new linked
  # work tree of it, or nothing.
  local d
  d="$(mktemp -d "$LESSONS_TMP/linked.XXXXXX")"
  git -C "$1" worktree add -q "$d/$2" -b "${d##*.}" >/dev/null 2>&1 || return 1
  realpath "$d/$2"
}

declare -a START_ENV=()
START_OUT="$LESSONS_TMP/start.out"
START_ERR="$LESSONS_TMP/start.err"
START_RC=""

start() {
  # start <tree> <project folder> <arguments of wave-init.sh...>
  local tree="$1" p="$2"
  shift 2
  ( cd "$p" && exec env CLAUDE_PROJECT_DIR="$p" "${START_ENV[@]}" bash "$tree/scripts/wave-init.sh" "$@" ) >"$START_OUT" 2>"$START_ERR"
  START_RC=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

go() {
  # go <tree> <project folder> <wave id> [more arguments]; full mode.
  local tree="$1" p="$2" id="$3"
  shift 3
  start "$tree" "$p" --wave "$id" --mode full --feature sample "$@"
}

PROBLEMS=""
bad() { printf '%s\n' "$*" >> "$PROBLEMS"; }

started() {
  # started <label> <project folder> <wave id>
  [ "$START_RC" = "0" ] || bad "$1: the start ended with $START_RC, want 0"
  [ "$(jq -r '.wave + " " + .status' "$2/.wave/state.json" 2>/dev/null)" = "$3 active" ] \
    || bad "$1: the state does not name wave $3 as active"
}

# ---- the brief file -----------------------------------------------------------

line_value() {
  # line_value <project folder> <key>
  [ -f "$1/.wave/lessons-brief.md" ] || return 0
  sed -n "s/^$2: //p" "$1/.wave/lessons-brief.md"
}

expect_line() {
  # expect_line <label> <project folder> <key> <wanted value>
  local got
  got="$(line_value "$2" "$3")"
  [ "$got" = "$4" ] || bad "$1: the $3: line reads '$got', want '$4'"
}

expect_brief() {
  # expect_brief <label> <project folder> <wave id> <project lessons file>
  #              [<topics value> <template value>]
  local label="$1" p="$2" id="$3" lessons="$4" topics template f want n
  topics="${5:-$p/.wave/lesson-catalogue/topics/}"
  template="${6:-$p/.wave/lesson-catalogue/project-lessons-template.md}"
  f="$p/.wave/lessons-brief.md"
  if [ ! -f "$f" ]; then
    bad "$label: there is no file .wave/lessons-brief.md"
    return
  fi
  n="$(awk 'END { print NR }' "$f")"
  [ "$n" = "4" ] || bad "$label: the brief file has $n lines, want 4"
  expect_line "$label" "$p" wave "$id"
  expect_line "$label" "$p" topics "$topics"
  expect_line "$label" "$p" 'project lessons' "$lessons"
  expect_line "$label" "$p" template "$template"
  want="$(printf 'wave: %s\ntopics: %s\nproject lessons: %s\ntemplate: %s' "$id" "$topics" "$lessons" "$template")"
  [ "$(cat "$f")" = "$want" ] || bad "$label: the brief file is not the four lines in their order"
  case "$topics" in
    none*) return ;;
  esac
  [ -s "${topics}alpha.md" ] || bad "$label: the topics folder of the second line holds no topic file"
  [ -f "$template" ] || bad "$label: the template of the fourth line is not a file"
}

# ---- leg: the four lines ------------------------------------------------------

leg_four() {
  local tree="$1" p dir lessons old n=0 id=abcdefghijklmnopqrstuvwx
  for dir in plain 'a b [1]' 'k: v x'; do
    p="$(proj "$dir")"
    go "$tree" "$p" 1
    started "folder '$dir', first wave" "$p" 1
    expect_brief "folder '$dir', first wave" "$p" 1 "$p/.wave/lessons.md"
  done
  p="$(proj)"
  go "$tree" "$p" 1
  for lessons in absent untouched filled; do
    for old in shorter longer; do
      n=$((n + 1))
      mkdir -p "$p/.wave"
      rm -f "$p/.wave/lessons.md"
      case "$lessons" in
        untouched) cp "$tree/framework/lessons/project-lessons-template.md" "$p/.wave/lessons.md" ;;
        filled) printf '# Project lessons\nNext id: P-0002\n\n### P-0001 should When a sample is read\n' > "$p/.wave/lessons.md" ;;
      esac
      if [ "$old" = "shorter" ]; then
        printf 'wave: old\n' > "$p/.wave/lessons-brief.md"
      else
        printf 'wave: old\nb\nc\nd\ne\nf\n' > "$p/.wave/lessons-brief.md"
      fi
      go "$tree" "$p" "w$n" --force
      started "later wave, lessons file $lessons, old brief file $old" "$p" "w$n"
      expect_brief "later wave, lessons file $lessons, old brief file $old" "$p" "w$n" "$p/.wave/lessons.md"
    done
  done
  go "$tree" "$p" "$id" --force
  started "an id of 24 characters" "$p" "$id"
  expect_brief "an id of 24 characters" "$p" "$id" "$p/.wave/lessons.md"
  local flag
  local -a how
  for flag in demo solo; do
    if [ "$flag" = "solo" ]; then how=(--solo); else how=(--mode demo); fi
    p="$(proj)"
    for n in 1 2; do
      start "$tree" "$p" --wave "$n" "${how[@]}" --feature sample --force
      started "$flag mode, wave $n" "$p" "$n"
      expect_brief "$flag mode, wave $n" "$p" "$n" "$p/.wave/lessons.md"
    done
  done
}

# ---- leg: which file the third line names -------------------------------------

# "first line <name> | <bytes of docs/wave-lessons.md> | is it the file"
declare -a FIRST_LINES=(
  'exact|# Project lessons\nNext id: P-0001\n|yes'
  'windows-end|# Project lessons\r\nNext id: P-0001\r\n|yes'
  'no-final-newline|# Project lessons|yes'
  'longer-word|# Project lessons learned\n|no'
  'lower-case|# project lessons\n|no'
  'two-hashes|## Project lessons\n|no'
  'leading-space| # Project lessons\n|no'
  'trailing-space|# Project lessons \n|no'
  'empty-first-line|\n# Project lessons\n|no'
  'empty-file||no'
)

states_of() {
  # The two files a start must not change, by content.
  local f
  for f in "$1/docs/wave-lessons.md" "$1/.wave/lessons.md"; do
    lessons_tree_state "$f"
  done
}

third() {
  # third <label> <tree> <project folder> <wanted third line>
  local before
  before="$(states_of "$3")"
  go "$2" "$3" 1
  started "$1" "$3" 1
  expect_line "$1" "$3" 'project lessons' "$4"
  [ "$(states_of "$3")" = "$before" ] || bad "$1: the start changed or made a project lessons file"
}

leg_third() {
  local tree="$1" p row rest label bytes verdict docs own
  for label in 'neither file' 'only the shared file' 'only the own file' 'both files'; do
    p="$(proj)"
    mkdir -p "$p/docs" "$p/.wave"
    case "$label" in
      'only the shared file'|'both files') printf '# Project lessons\n' > "$p/docs/wave-lessons.md" ;;
    esac
    case "$label" in
      'only the own file'|'both files') printf '# Project lessons\nown\n' > "$p/.wave/lessons.md" ;;
    esac
    docs="$p/docs/wave-lessons.md"
    own="$p/.wave/lessons.md"
    case "$label" in
      'only the shared file'|'both files') third "$label" "$tree" "$p" "$docs" ;;
      *) third "$label" "$tree" "$p" "$own" ;;
    esac
  done
  for row in "${FIRST_LINES[@]}"; do
    label="${row%%|*}"
    rest="${row#*|}"
    bytes="${rest%|*}"
    verdict="${rest##*|}"
    p="$(proj)"
    mkdir -p "$p/docs"
    printf '%b' "$bytes" > "$p/docs/wave-lessons.md"
    if [ "$verdict" = "yes" ]; then
      third "first line $label" "$tree" "$p" "$p/docs/wave-lessons.md"
    else
      third "first line $label" "$tree" "$p" "$p/.wave/lessons.md"
    fi
  done
  p="$(proj)"
  mkdir -p "$p/docs/wave-lessons.md"
  third "a folder of that name" "$tree" "$p" "$p/.wave/lessons.md"
}

# ---- leg: the third line stays inside the folder of the wave ------------------

inside() {
  # inside <label> <tree> <project folder> <wanted third line>
  if [ -z "$3" ]; then bad "$1: setup: the work tree was not made"; return; fi
  go "$2" "$3" 1
  started "$1" "$3" 1
  expect_line "$1" "$3" 'project lessons' "$4"
}

leg_inside() {
  local tree="$1" p wt bare d
  p="$(proj)"
  commit_one "$p"
  mkdir -p "$p/docs"
  printf '# Project lessons\n' > "$p/docs/wave-lessons.md"
  inside "main work tree" "$tree" "$p" "$p/docs/wave-lessons.md"
  wt="$(linked "$p" tree)"
  inside "linked work tree" "$tree" "$wt" "$wt/.wave/lessons.md"
  wt="$(linked "$p" tree)"
  mkdir -p "$wt/docs"
  printf '# Project lessons\n' > "$wt/docs/wave-lessons.md"
  inside "linked work tree with its own shared file" "$tree" "$wt" "$wt/docs/wave-lessons.md"

  p="$(proj 'main tree')"
  commit_one "$p"
  inside "path with a space" "$tree" "$p" "$p/.wave/lessons.md"
  wt="$(linked "$p" 'the tree')"
  inside "linked path with a space" "$tree" "$wt" "$wt/.wave/lessons.md"

  p="$(proj)"
  commit_one "$p"
  bare="$(mktemp -d "$LESSONS_TMP/bare.XXXXXX")/repo.git"
  git clone -q --bare "$p" "$bare" >/dev/null 2>&1
  wt="$(linked "$bare" tree)"
  inside "linked work tree of a bare repository" "$tree" "$wt" "$wt/.wave/lessons.md"

  p="$(proj)"
  mkdir -p "$p/part"
  inside "a folder inside a repository" "$tree" "$p/part" "$p/part/.wave/lessons.md"

  d="$(realpath "$(mktemp -d "$LESSONS_TMP/plain.XXXXXX")")"
  GIT_CEILING_DIRECTORIES="${d%/*}" git -C "$d" rev-parse --git-dir >/dev/null 2>&1 \
    && bad "no repository: setup: the folder is inside a repository"
  START_ENV=("GIT_CEILING_DIRECTORIES=${d%/*}")
  inside "no repository" "$tree" "$d" "$d/.wave/lessons.md"
  START_ENV=()
}

# ---- leg: the lessons cannot be prepared --------------------------------------

leg_none() {
  local tree="$1" what when t p id got
  for what in no-catalogue retired-is-a-folder no-topic-file no-map; do
    for when in first-wave earlier-copy; do
      t="$(dup "$tree")"
      p="$(proj)"
      id=1
      if [ "$when" = "earlier-copy" ]; then
        go "$t" "$p" 1
        expect_brief "$what, $when, the wave before" "$p" 1 "$p/.wave/lessons.md"
        id=2
      fi
      case "$what" in
        no-catalogue) rm -rf "$t/framework/lessons" ;;
        retired-is-a-folder) rm "$t/framework/lessons/retired.tsv"; mkdir "$t/framework/lessons/retired.tsv" ;;
        no-topic-file) rm "$t"/framework/lessons/topics/*.md ;;
        no-map) rm "$t/framework/lessons/topics.tsv" ;;
      esac
      go "$t" "$p" "$id" --force
      started "$what, $when" "$p" "$id"
      case "$what" in
        no-catalogue) got='none (no catalogue found)' ;;
        retired-is-a-folder) got='none (the copy failed)' ;;
        *)
          got="$(line_value "$p" topics)"
          [ "$got" = 'none (the copy failed)' ] || got='none (no catalogue found)'
          ;;
      esac
      expect_brief "$what, $when" "$p" "$id" "$p/.wave/lessons.md" "$got" none
    done
  done
}

# ---- leg: the lessons file a linked work tree starts with ---------------------

main_file() {
  mkdir -p "$1/.wave"
  printf '# Project lessons\nNext id: P-0002\n\n### P-0001 should When a main sample is read\n' > "$1/.wave/lessons.md"
}

main_untouched() {
  # main_untouched <label> <main folder> <hash before>
  if [ -L "$2/.wave/lessons.md" ] || [ "$(lessons_tree_state "$2/.wave/lessons.md")" != "$3" ]; then
    bad "$1: the main file is gone or changed"
  fi
}

leg_seed() {
  local tree="$1" m wt was own bare dir
  for dir in tree 'the tree'; do
    m="$(proj "main $dir")"
    commit_one "$m"
    main_file "$m"
    was="$(lessons_tree_state "$m/.wave/lessons.md")"
    wt="$(linked "$m" "$dir")"
    [ -n "$wt" ] || { bad "main file filled ($dir): setup: the work tree was not made"; continue; }
    go "$tree" "$wt" 1
    started "main file filled ($dir)" "$wt" 1
    if [ -L "$wt/.wave/lessons.md" ]; then
      bad "main file filled ($dir): the file in the linked work tree is a link, want a copy"
    elif [ ! -f "$wt/.wave/lessons.md" ]; then
      bad "main file filled ($dir): there is no .wave/lessons.md in the linked work tree"
    elif ! cmp -s "$m/.wave/lessons.md" "$wt/.wave/lessons.md"; then
      bad "main file filled ($dir): the copy differs from the main file"
    fi
    main_untouched "main file filled ($dir)" "$m" "$was"
    expect_line "main file filled ($dir)" "$wt" 'project lessons' "$wt/.wave/lessons.md"
    [ -d "$wt/.wave" ] || continue
    printf 'a new entry of this work tree\n' >> "$wt/.wave/lessons.md"
    own="$(lessons_tree_state "$wt/.wave/lessons.md")"
    printf 'a later line of the main file\n' >> "$m/.wave/lessons.md"
    go "$tree" "$wt" 2 --force
    started "second wave in the work tree ($dir)" "$wt" 2
    [ "$(lessons_tree_state "$wt/.wave/lessons.md")" = "$own" ] \
      || bad "second wave in the work tree ($dir): the linked work tree's file changed"
  done

  m="$(proj)"
  commit_one "$m"
  wt="$(linked "$m" tree)"
  go "$tree" "$wt" 1
  started "no main file" "$wt" 1
  if [ -e "$wt/.wave/lessons.md" ] || [ -e "$m/.wave/lessons.md" ]; then
    bad "no main file: a lessons file was created"
  fi

  m="$(proj)"
  commit_one "$m"
  main_file "$m"
  was="$(lessons_tree_state "$m/.wave/lessons.md")"
  wt="$(linked "$m" tree)"
  mkdir -p "$wt/.wave"
  printf '# Project lessons\nkept here\n' > "$wt/.wave/lessons.md"
  own="$(lessons_tree_state "$wt/.wave/lessons.md")"
  go "$tree" "$wt" 1
  started "own file" "$wt" 1
  [ "$(lessons_tree_state "$wt/.wave/lessons.md")" = "$own" ] || bad "own file: the linked work tree's file changed"
  main_untouched "own file" "$m" "$was"

  m="$(proj)"
  commit_one "$m"
  main_file "$m"
  was="$(lessons_tree_state "$m/.wave/lessons.md")"
  wt="$(linked "$m" tree)"
  if [ -z "$wt" ]; then
    bad "own shared file: setup: the work tree was not made"
  else
    mkdir -p "$wt/docs"
    printf '# Project lessons\n' > "$wt/docs/wave-lessons.md"
    go "$tree" "$wt" 1
    started "own shared file" "$wt" 1
    [ ! -e "$wt/.wave/lessons.md" ] || bad "own shared file: the main file was copied"
    main_untouched "own shared file" "$m" "$was"
  fi

  m="$(proj)"
  commit_one "$m"
  main_file "$m"
  was="$(lessons_tree_state "$m/.wave/lessons.md")"
  mkdir -p "$m/part"
  go "$tree" "$m/part" 1
  started "subfolder project" "$m/part" 1
  [ ! -e "$m/part/.wave/lessons.md" ] || bad "subfolder project: the file of the top folder was copied"
  main_untouched "subfolder project" "$m" "$was"

  m="$(proj)"
  commit_one "$m"
  bare="$(mktemp -d "$LESSONS_TMP/bare.XXXXXX")/repo.git"
  git clone -q --bare "$m" "$bare" >/dev/null 2>&1
  main_file "$bare"
  wt="$(linked "$bare" tree)"
  if [ -z "$wt" ]; then
    bad "bare repository: setup: the work tree was not made"
  else
    go "$tree" "$wt" 1
    started "bare repository" "$wt" 1
    [ ! -e "$wt/.wave/lessons.md" ] || bad "bare repository: a file was copied out of the bare folder"
  fi

  m="$(proj)"
  commit_one "$m"
  go "$tree" "$m" 1
  [ ! -e "$m/.wave/lessons.md" ] || bad "the main work tree itself: a lessons file was created"
  main_file "$m"
  was="$(lessons_tree_state "$m/.wave/lessons.md")"
  go "$tree" "$m" 2 --force
  started "the main work tree itself" "$m" 2
  main_untouched "the main work tree itself" "$m" "$was"

  m="$(proj)"
  commit_one "$m"
  main_file "$m"
  wt="$(linked "$m" tree)"
  mkdir -p "$wt/.wave"
  printf '{"wave":"0","status":"active"}\n' > "$wt/.wave/state.json"
  go "$tree" "$wt" 1
  [ "$START_RC" != "0" ] || bad "refused start: the start was not refused"
  [ ! -e "$wt/.wave/lessons.md" ] || bad "refused start: the main file was copied"
}

# ---- what a start says on standard error --------------------------------------

# The start without the lessons step. What it prints is what every start prints,
# so what a start prints beyond that is what the lessons step said.
OFF="$(dup "$TREE")"
command grep -vxF 'wv_prepare_lessons' "$TREE/scripts/wave-init.sh" > "$OFF/scripts/wave-init.sh"

norm_err() {
  # norm_err <project folder> <main folder or empty> <tree>
  local s
  s="$(cat "$START_ERR")"
  s="${s//"$1"/@P}"
  [ -z "$2" ] || s="${s//"$2"/@M}"
  s="${s//"$3"/@T}"
  printf '%s\n' "$s" | sed -e 's#/scripts/\.\./#/#g' -e 's/[0-9]\{4\}-[0-9][0-9]-[0-9][0-9]T[0-9:]*Z/@time/g'
}

said_is() {
  # said_is <label> <project folder> <main folder or empty> <tree> <control> [<line>...]
  # Standard error is the control's lines and these lines, no more and no less.
  local label="$1" p="$2" m="$3" tree="$4" control="$5" got want line
  shift 5
  got="$(norm_err "$p" "$m" "$tree" | sed '/^$/d' | LC_ALL=C sort)"
  want="$({ printf '%s\n' "$control"; for line in "$@"; do printf 'wave-init.sh: %s\n' "$line"; done; } | sed '/^$/d' | LC_ALL=C sort)"
  [ "$got" = "$want" ] \
    || bad "$label: standard error differs (< wanted, > printed): $(diff <(printf '%s\n' "$want") <(printf '%s\n' "$got") | command grep '^[<>]' | tr '\n' ' ')"
}

unreadable_is_possible() {
  local f
  f="$(mktemp "$LESSONS_TMP/probe.XXXXXX")"
  chmod 000 "$f"
  ! { : < "$f"; } 2>/dev/null
}

# ---- leg: the shared file or the file of the wave is passed over --------------

NOT_FIRST='@P/docs/wave-lessons.md is not used: its first line is not "# Project lessons"; the project lessons file is @P/.wave/lessons.md'
NOT_REGULAR='@P/docs/wave-lessons.md is not used: it is not a regular file; the project lessons file is @P/.wave/lessons.md'
IN_THE_WAY='@P/.wave/lessons.md is not a regular file, so no lesson can be written there; move it away'
OPEN_LINK='@P/.wave/lessons.md is a link to a file that does not exist yet; the first lesson written there creates it'

passed_case() {
  # passed_case <label> <tree> <shared state> <own state> [<line>...]
  local label="$1" tree="$2" shared="$3" own="$4" p c ctl before
  shift 4
  p="$(proj)"
  c="$(proj)"
  mkdir -p "$p/docs" "$p/.wave"
  case "$shared" in
    none) : ;;
    byte-order-mark) printf '\357\273\277# Project lessons\nNext id: P-0001\n' > "$p/docs/wave-lessons.md" ;;
    capital) printf '# Project Lessons\n' > "$p/docs/wave-lessons.md" ;;
    trailing-blank) printf '# Project lessons \n' > "$p/docs/wave-lessons.md" ;;
    empty) : > "$p/docs/wave-lessons.md" ;;
    folder) mkdir "$p/docs/wave-lessons.md" ;;
    dead-link) ln -s not-there "$p/docs/wave-lessons.md" ;;
    good) printf '# Project lessons\nNext id: P-0001\n' > "$p/docs/wave-lessons.md" ;;
    windows-end) printf '# Project lessons\r\n' > "$p/docs/wave-lessons.md" ;;
    unreadable) printf '# Project lessons\n' > "$p/docs/wave-lessons.md" ;;
  esac
  case "$own" in
    none) : ;;
    folder) mkdir "$p/.wave/lessons.md" ;;
    dead-link) ln -s not-there "$p/.wave/lessons.md" ;;
    link-beside) mkdir "$p/shared"; ln -s ../shared/l.md "$p/.wave/lessons.md" ;;
    link-nowhere) ln -s ../no-folder/l.md "$p/.wave/lessons.md" ;;
  esac
  before="$(lessons_tree_state "$p/docs")"
  [ "$shared" = unreadable ] && chmod 000 "$p/docs/wave-lessons.md"
  go "$OFF" "$c" 1
  ctl="$(norm_err "$c" "" "$OFF")"
  go "$tree" "$p" 1
  [ "$shared" = unreadable ] && chmod u+rw "$p/docs/wave-lessons.md"
  started "$label" "$p" 1
  said_is "$label" "$p" "" "$tree" "$ctl" "$@"
  [ "$(lessons_tree_state "$p/docs")" = "$before" ] || bad "$label: the folder docs/ changed"
  if [ "$own" = none ] && [ -e "$p/.wave/lessons.md" ]; then bad "$label: a lessons file was made"; fi
}

leg_passed_over() {
  local tree="$1" state
  for state in byte-order-mark capital trailing-blank empty; do
    passed_case "shared file, $state" "$tree" "$state" none "$NOT_FIRST"
  done
  for state in folder dead-link; do
    passed_case "shared file, $state" "$tree" "$state" none "$NOT_REGULAR"
  done
  if unreadable_is_possible; then
    passed_case "shared file, unreadable" "$tree" unreadable none \
      'cannot read @P/docs/wave-lessons.md; the project lessons file is @P/.wave/lessons.md'
  else
    bad "shared file, unreadable: not judged; run the suite as an ordinary user"
  fi
  for state in none good windows-end; do
    passed_case "shared file, $state" "$tree" "$state" none
  done
  passed_case "a folder at the path of the wave's file" "$tree" none folder "$IN_THE_WAY"
  # A link whose target can be made by writing through it is not in the way; a
  # link into a folder that is not there is.
  passed_case "a dead link at the path of the wave's file" "$tree" none dead-link "$OPEN_LINK"
  passed_case "a link to a file not yet made, its folder there" "$tree" none link-beside "$OPEN_LINK"
  passed_case "a link into a folder that is not there" "$tree" none link-nowhere "$IN_THE_WAY"
  passed_case "a folder at the path of the wave's file, shared file used" "$tree" good folder
  passed_case "two things wrong" "$tree" capital folder "$NOT_FIRST" "$IN_THE_WAY"

  # A folder without a repository has no main work tree: nothing to say.
  local d c ctl
  d="$(realpath "$(mktemp -d "$LESSONS_TMP/plain.XXXXXX")")"
  c="$(realpath "$(mktemp -d "$LESSONS_TMP/plain.XXXXXX")")"
  START_ENV=("GIT_CEILING_DIRECTORIES=${d%/*}")
  go "$OFF" "$c" 1
  ctl="$(norm_err "$c" "" "$OFF")"
  go "$tree" "$d" 1
  START_ENV=()
  started "no repository" "$d" 1
  said_is "no repository" "$d" "" "$tree" "$ctl"
}

# ---- leg: the main work tree's file cannot be read or copied ------------------

# A git whose "worktree list" fails and a cp that fails on one source file.
BROKEN_DIR="$LESSONS_TMP/broken-tools"
mkdir -p "$BROKEN_DIR/git" "$BROKEN_DIR/cp"
{
  printf '#!/usr/bin/env bash\nset -u\nreal=%q\n' "$(command -v git)"
  cat <<'SH'
case " $* " in
  *" worktree list "*) : > "$WV_HIT"; echo 'fatal: simulated failure' >&2; exit 128 ;;
esac
exec "$real" "$@"
SH
} > "$BROKEN_DIR/git/git"
{
  printf '#!/usr/bin/env bash\nset -u\nreal=%q\n' "$(command -v cp)"
  cat <<'SH'
for a in "$@"; do
  if [ "$a" = "$WV_FAIL_AT" ]; then : > "$WV_HIT"; echo 'cp: simulated failure' >&2; exit 1; fi
done
exec "$real" "$@"
SH
} > "$BROKEN_DIR/cp/cp"
chmod +x "$BROKEN_DIR/git/git" "$BROKEN_DIR/cp/cp"

leg_main_file() {
  local tree="$1" what m wt m2 wt2 ctl hit line
  local -a how
  for what in folder dead-link unreadable closed-wave-folder copy-fails list-fails nothing-there; do
    m="$(proj)"
    commit_one "$m"
    m2="$(proj)"
    commit_one "$m2"
    wt="$(linked "$m" tree)"
    wt2="$(linked "$m2" tree)"
    if [ -z "$wt" ] || [ -z "$wt2" ]; then bad "main file, $what: setup: the work tree was not made"; continue; fi
    mkdir -p "$m/.wave"
    hit="$LESSONS_TMP/hit.main.$what.$RANDOM"
    how=()
    line="could not copy @M/.wave/lessons.md to @P/.wave/lessons.md:"
    case "$what" in
      folder) mkdir "$m/.wave/lessons.md"; line="$line @M/.wave/lessons.md is not a regular file" ;;
      dead-link) ln -s not-there "$m/.wave/lessons.md"; line="$line @M/.wave/lessons.md is not a regular file" ;;
      unreadable|closed-wave-folder)
        if ! unreadable_is_possible; then bad "main file, $what: not judged; run the suite as an ordinary user"; continue; fi
        main_file "$m"
        if [ "$what" = unreadable ]; then
          chmod 000 "$m/.wave/lessons.md"
          line="$line @M/.wave/lessons.md cannot be read"
        else
          chmod 000 "$m/.wave"
          line="could not look for the lessons of the main work tree: @M/.wave cannot be entered"
        fi ;;
      copy-fails)
        main_file "$m"
        how=("PATH=$BROKEN_DIR/cp:$PATH" "WV_HIT=$hit" "WV_FAIL_AT=$m/.wave/lessons.md")
        line="$line cp: simulated failure" ;;
      list-fails)
        main_file "$m"
        how=("PATH=$BROKEN_DIR/git:$PATH" "WV_HIT=$hit")
        line="could not look for the lessons of the main work tree: git worktree list failed in @P" ;;
      nothing-there) line="" ;;
    esac
    go "$OFF" "$wt2" 1
    ctl="$(norm_err "$wt2" "$m2" "$OFF")"
    [ "${#how[@]}" -eq 0 ] || START_ENV=("${how[@]}")
    go "$tree" "$wt" 1
    START_ENV=()
    [ "$what" = closed-wave-folder ] && chmod u+rwx "$m/.wave"
    [ "$what" = unreadable ] && chmod u+rw "$m/.wave/lessons.md"
    started "main file, $what" "$wt" 1
    [ "${#how[@]}" -eq 0 ] || [ -e "$hit" ] || bad "main file, $what: setup: the failing stand-in was not called"
    if [ -e "$wt/.wave/lessons.md" ] || [ -L "$wt/.wave/lessons.md" ]; then
      bad "main file, $what: something was put at .wave/lessons.md of the linked work tree"
    fi
    expect_line "main file, $what" "$wt" 'project lessons' "$wt/.wave/lessons.md"
    if [ -n "$line" ]; then
      said_is "main file, $what" "$wt" "$m" "$tree" "$ctl" "$line"
    else
      said_is "main file, $what" "$wt" "$m" "$tree" "$ctl"
    fi
  done
}

# ---- leg: git refuses the folder of a linked work tree ------------------------

leg_git_refuses() {
  local tree="$1" what m wt m2 wt2 ctl first
  local -a how
  for what in closed-main-folder other-owner; do
    m="$(proj)"
    commit_one "$m"
    m2="$(proj)"
    commit_one "$m2"
    wt="$(linked "$m" tree)"
    wt2="$(linked "$m2" tree)"
    if [ -z "$wt" ] || [ -z "$wt2" ]; then bad "git refuses, $what: setup: the work tree was not made"; continue; fi
    main_file "$m"
    how=()
    if [ "$what" = other-owner ]; then
      how=(GIT_TEST_ASSUME_DIFFERENT_OWNER=1)
    else
      if ! unreadable_is_possible; then bad "git refuses, $what: not judged; run the suite as an ordinary user"; continue; fi
      chmod 000 "$m" "$m2"
    fi
    first="$(env "${how[@]}" git -C "$wt" rev-parse --show-toplevel 2>&1)" \
      && bad "git refuses, $what: setup: git does not refuse the folder"
    first="${first%%$'\n'*}"
    first="${first//"$wt"/@P}"
    first="${first//"$m"/@M}"
    [ "${#how[@]}" -eq 0 ] || START_ENV=("${how[@]}")
    go "$OFF" "$wt2" 1
    ctl="$(norm_err "$wt2" "$m2" "$OFF")"
    go "$tree" "$wt" 1
    START_ENV=()
    [ "$what" = closed-main-folder ] && chmod u+rwx "$m" "$m2"
    started "git refuses, $what" "$wt" 1
    [ ! -e "$wt/.wave/lessons.md" ] || bad "git refuses, $what: a lessons file was made"
    said_is "git refuses, $what" "$wt" "$m" "$tree" "$ctl" \
      "could not look for the lessons of the main work tree: $first"
  done
}

# ---- leg: a file of the wave that cannot be read or written -------------------

leg_closed_own() {
  local tree="$1" what p c ctl
  local -a wanted
  if ! unreadable_is_possible; then bad "closed lessons file: not judged; run the suite as an ordinary user"; return; fi
  for what in 000 444 ordinary closed-beside-shared; do
    p="$(proj)"
    c="$(proj)"
    mkdir -p "$p/.wave" "$p/docs"
    printf '# Project lessons\nNext id: P-0001\n' > "$p/.wave/lessons.md"
    wanted=('@P/.wave/lessons.md cannot be read or written; make it readable and writable')
    case "$what" in
      000|444) chmod "$what" "$p/.wave/lessons.md" ;;
      ordinary) wanted=() ;;
      closed-beside-shared)
        printf '# Project lessons\n' > "$p/docs/wave-lessons.md"
        chmod 000 "$p/.wave/lessons.md"
        wanted=() ;;
    esac
    go "$OFF" "$c" 1
    ctl="$(norm_err "$c" "" "$OFF")"
    go "$tree" "$p" 1
    chmod 644 "$p/.wave/lessons.md"
    started "lessons file of the wave ($what)" "$p" 1
    said_is "lessons file of the wave ($what)" "$p" "" "$tree" "$ctl" "${wanted[@]}"
  done
}

# ---- leg: a docs folder that cannot be entered ---------------------------------

leg_closed_docs() {
  local tree="$1" p c ctl
  if ! unreadable_is_possible; then bad "closed docs folder: not judged; run the suite as an ordinary user"; return; fi
  p="$(proj)"
  c="$(proj)"
  mkdir -p "$p/docs"
  printf '# Project lessons\n' > "$p/docs/wave-lessons.md"
  go "$OFF" "$c" 1
  ctl="$(norm_err "$c" "" "$OFF")"
  chmod 000 "$p/docs"
  go "$tree" "$p" 1
  chmod 755 "$p/docs"
  started "closed docs folder" "$p" 1
  expect_line "closed docs folder" "$p" 'project lessons' "$p/.wave/lessons.md"
  said_is "closed docs folder" "$p" "" "$tree" "$ctl" \
    'cannot read @P/docs/wave-lessons.md; the project lessons file is @P/.wave/lessons.md'
}

# ---- running the legs and the planted faults ----------------------------------

declare -A CLEAN=()
declare -a UNJUDGED=()
PLANTED=0

real() {
  PROBLEMS="$(mktemp "$LESSONS_TMP/problems.XXXXXX")"
  "$1" "$TREE"
  if [ -s "$PROBLEMS" ]; then
    while IFS= read -r line; do fail "$line"; done < "$PROBLEMS"
  else
    CLEAN[$1]=1
  fi
}

# The first lines of every wrapper: W is the .wave folder, P the plugin tree, S a
# private folder, M the first path that git lists.
WRAP_HEAD="$LESSONS_TMP/wrap-head"
cat > "$WRAP_HEAD" <<'SH'
#!/usr/bin/env bash
set -u
D="$CLAUDE_PROJECT_DIR"
W="$D/.wave"
B="$W/lessons-brief.md"
P="$(cd "$(dirname "$0")/.." && pwd)"
S="$(mktemp -d "$WV_FAULT_TMP/s.XXXXXX")"
M="$(git -C "$D" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')"
get() { [ -f "$B" ] && sed -n "s/^$1: //p" "$B"; }
set_line() {
  local l
  [ -f "$B" ] || return 0
  : > "$S/brief"
  while IFS= read -r l || [ -n "$l" ]; do
    case "$l" in "$1: "*) l="$1: $2" ;; esac
    printf '%s\n' "$l" >> "$S/brief"
  done < "$B"
  cat "$S/brief" > "$B"
}
SH

wrap() {
  # wrap <id> <what> <leg> <words the leg must report> <before> <after>
  local id="$1" what="$2" leg="$3" want="$4" t p
  if [ "${CLEAN[$leg]:-0}" != "1" ]; then UNJUDGED+=("$id"); return; fi
  t="$(dup "$TREE")"
  cp "$t/scripts/wave-init.sh" "$t/scripts/wave-init.real.sh"
  BEFORE="$5" AFTER="$6" HEAD_FILE="$WRAP_HEAD" lessons_plant "$t/scripts/wave-init.sh" <<'PY' || { fail "$id ($what): not planted"; return; }
import os, sys
head = open(os.environ["HEAD_FILE"]).read()
call = 'bash "$P/scripts/wave-init.real.sh" "$@"\nrc=$?\n'
open(sys.argv[1], "w").write(head + os.environ["BEFORE"] + "\n" + call + os.environ["AFTER"] + "\nexit $rc\n")
PY
  p="$(proj)"
  go "$t" "$p" smoke
  if [ "$START_RC" != "0" ] || [ "$(jq -r .status "$p/.wave/state.json" 2>/dev/null)" != "active" ]; then
    fail "$id ($what): not planted: the changed copy does not start a wave and end with 0"
    return
  fi
  PROBLEMS="$(mktemp "$LESSONS_TMP/problems.XXXXXX")"
  "$leg" "$t"
  if command grep -qF -- "$want" "$PROBLEMS"; then
    PLANTED=$((PLANTED + 1))
  else
    fail "$id ($what): the planted fault was not noticed; want a problem with '$want', got: $(tr '\n' ';' < "$PROBLEMS")"
  fi
}

for leg in leg_four leg_third leg_inside leg_none leg_seed leg_passed_over leg_main_file leg_git_refuses leg_closed_own leg_closed_docs; do
  real "$leg"
done

wrap K12 "relative paths" leg_four "the topics: line reads '.wave/" '' \
  'for k in topics "project lessons" template; do v="$(get "$k")"; set_line "$k" "${v#"$D"/}"; done'
wrap K13 "lines added below the old ones" leg_four "lines, want 4" \
  '[ -f "$B" ] && cp "$B" "$S/old"' \
  '[ -f "$S/old" ] && [ -f "$B" ] && cat "$S/old" "$B" > "$S/both" && cat "$S/both" > "$B"'
wrap K15 "the id of the earlier wave" leg_four "the wave: line reads" \
  'old="$(jq -r ".wave // empty" "$W/state.json" 2>/dev/null)"' \
  '[ -n "$old" ] && set_line wave "$old"'
wrap K40 "a line that says whether the file exists" leg_four "lines, want 4" '' \
  '[ -f "$B" ] && printf "project lessons file exists: no\n" >> "$B"'
wrap K41 "the path of the installed template" leg_four "the template: line reads" '' \
  'set_line template "$P/framework/lessons/project-lessons-template.md"'
wrap E6 "no brief file in solo mode" leg_four "solo mode, wave 1: there is no file" '' \
  'case " $* " in *" --solo "*) rm -f "$B" ;; esac'
wrap E7 "no brief file in demo mode" leg_four "demo mode, wave 1: there is no file" '' \
  'case " $* " in *" --mode demo "*) rm -f "$B" ;; esac'
wrap K5 "only the beginning of the first line is compared" leg_third "first line longer-word: the project lessons:" '' \
  'f="$D/docs/wave-lessons.md"; [ -f "$f" ] && case "$(head -n 1 "$f")" in "# Project lessons"*) set_line "project lessons" "$f" ;; esac'
wrap K16 "the shared file whenever it exists" leg_third "first line empty-file: the project lessons:" '' \
  '[ -e "$D/docs/wave-lessons.md" ] && set_line "project lessons" "$D/docs/wave-lessons.md"'
wrap K17 "the default file whenever it exists" leg_third "both files: the project lessons:" '' \
  '[ -e "$W/lessons.md" ] && set_line "project lessons" "$W/lessons.md"'
wrap K19 "the first path that git lists" leg_inside "linked work tree: the project lessons:" '' \
  '[ -n "$M" ] && set_line "project lessons" "$M/.wave/lessons.md"'
wrap K20 "a path cut at its first space" leg_inside "path with a space: the project lessons:" '' \
  'v="$(get "project lessons")"; set_line "project lessons" "${v%% *}"'
wrap K26 "a brief file that names a folder which is not there" leg_none "no-catalogue, first-wave: the topics: line reads" '' \
  'case "$(get topics)" in none*) set_line topics "$W/lesson-catalogue/topics/"; set_line template "$W/lesson-catalogue/project-lessons-template.md" ;; esac'
HAD='had=0; [ -e "$W/lessons.md" ] && had=1'
wrap K36 "no copy of the main file" leg_seed "there is no .wave/lessons.md in the linked work tree" "$HAD" \
  '[ "$had" = 0 ] && rm -f "$W/lessons.md"'
wrap K37 "the main file copied over an existing one" leg_seed "own file: the linked work tree's file changed" '' \
  '[ "$rc" = 0 ] && [ "$M" != "$D" ] && [ -f "$M/.wave/lessons.md" ] && cp "$M/.wave/lessons.md" "$W/lessons.md"'
wrap K38 "a link in place of a copy" leg_seed "is a link, want a copy" "$HAD" \
  '[ "$rc" = 0 ] && [ "$had" = 0 ] && [ "$M" != "$D" ] && [ -f "$M/.wave/lessons.md" ] && ln -sfn "$M/.wave/lessons.md" "$W/lessons.md"'
wrap K38-moved "the main file is moved" leg_seed "the main file is gone or changed" "$HAD" \
  '[ "$rc" = 0 ] && [ "$had" = 0 ] && [ "$M" != "$D" ] && [ -f "$W/lessons.md" ] && rm -f "$M/.wave/lessons.md"'
wrap E8 "the main file copied beside an own shared file" leg_seed "own shared file: the main file was copied" '' \
  '[ "$rc" = 0 ] && [ "$M" != "$D" ] && [ -f "$D/docs/wave-lessons.md" ] && [ ! -e "$W/lessons.md" ] && [ -f "$M/.wave/lessons.md" ] && cp "$M/.wave/lessons.md" "$W/lessons.md"'
wrap E9 "the main file copied into a subfolder project" leg_seed "subfolder project: the file of the top folder was copied" '' \
  'T="$(git -C "$D" rev-parse --show-toplevel 2>/dev/null)"; [ "$rc" = 0 ] && [ -n "$T" ] && [ "$T" != "$D" ] && [ ! -e "$W/lessons.md" ] && [ -f "$T/.wave/lessons.md" ] && cp "$T/.wave/lessons.md" "$W/lessons.md"'

wrap N7 "an unused shared file is not said" leg_passed_over "shared file, capital: standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "is not used" "$S/err" >&2'
wrap N8 "a line about a shared file that is used" leg_passed_over "shared file, good: standard error differs" '' \
  '[ "$(get "project lessons")" = "$D/docs/wave-lessons.md" ] && echo "wave-init.sh: the shared file was looked at" >&2'
wrap N9 "a line said twice" leg_passed_over "two things wrong: standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; cat "$S/err" >&2; command grep -F "no lesson can be written" "$S/err" >&2'
wrap N10 "the failed copy of the main file is not said" leg_main_file "main file, copy-fails: standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v -e "could not copy" -e "could not look" "$S/err" >&2'

wrap N12 "git's refusal of a linked work tree is not said" leg_git_refuses "git refuses, other-owner: standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "could not look" "$S/err" >&2'
wrap N22 "a closed lessons file is not said" leg_closed_own "lessons file of the wave (000): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "cannot be read or written" "$S/err" >&2'
wrap N23 "a closed docs folder is not said" leg_closed_docs "closed docs folder: standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "cannot read" "$S/err" >&2'

if [ "${#UNJUDGED[@]}" -gt 0 ]; then
  fail "planted faults not judged, because their check fails on the unchanged stand-in: ${UNJUDGED[*]}"
fi
printf 'planted faults noticed: %s\n' "$PLANTED"

exit $rc
