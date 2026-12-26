#!/usr/bin/env bash
# tests/cases/lessons-check-tool.sh
#
# framework/lessons/check.py as a tool, whatever the mode: exit 0 only for a
# clean input and 1 with a message for a fault, a wrong call, a missing or
# unreadable input and a catalogue that is not there; one RESULT line with true
# figures and the same bytes for the same input; no file changed; the default
# root; the mode near; Windows line ends and another order; the grammar of
# Python 3.8 and the standard library only. Stand-in checkers, each of which
# runs the real one and spoils one thing, prove that these checks can fail.

set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
if [ -n "${WV_CASE_LOG:-}" ]; then
  printf 'RAN %s %s decision=silent\n' "${BASH_SOURCE[0]}" "$name" >> "$WV_CASE_LOG"
fi

rc=0
fail() { printf 'ASSERT FAIL: tool: %s\n' "$*" >&2; rc=1; }

repo="$(lessons_repo)"
TEMPLATE="$repo/framework/lessons/project-lessons-template.md"

[ -f "$LESSONS_CHECK" ] || fail 'framework/lessons/check.py is missing'
lessons_require_catalogue || fail 'the catalogue framework/lessons/topics is missing'
[ -f "$TEMPLATE" ] || fail 'framework/lessons/project-lessons-template.md is missing'
[ "$rc" = 0 ] || lessons_done 1

first_topic="$(lessons_first_topic_with_entries "$repo" 2)" || lessons_done 1
CAT="$(lessons_id_at "$repo" "$first_topic" 1)" || lessons_done 1

declare -a TOPIC_MODES=(format ids topics size words hygiene)
declare -a ALL_MODES=(format ids topics size words hygiene pointers block all)

# ---- files and copies ----------------------------------------------------------
dir=""
new_dir() { dir="$(mktemp -d "$LESSONS_TMP/t.XXXXXX")"; }

full() {
  # a copy with everything that any mode reads
  lessons_scratch "${LESSONS_DEFAULT[@]:-}" "${LESSONS_GUIDANCE[@]:-}"
}

project_text() {
  # project_text [next id] -- a whole project lessons file with one entry
  printf '# Project lessons\nNext id: P-%04d\n\n' "${1:-8}"
  printf '### P-0007 must When a list gains a state and an older screen filters by it\n'
  printf -- '- Check: Open every screen that filters on the state, with one record in it.\n'
  printf -- '- Why: The record is saved but appears on no screen.\n'
  printf -- '- Siblings: exports; planned reports\n'
  printf -- '- Seen: wave 12 SEA\n'
  printf -- '- Guard: none\n'
  printf '\n## Covered by the catalogue\n- %s: wave 9 BC\n' "$CAT"
}

SHAPES="$LESSONS_TMP/shapes.py"
cat > "$SHAPES" <<'PY'
import glob
import os
import re
import shutil

TOPICS = "framework/lessons/topics"


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


def write(path, data):
    with open(path, "wb") as handle:
        handle.write(data)


def topics(root):
    found = sorted(glob.glob(os.path.join(root, TOPICS, "*.md")))
    assert found, "no topic file"
    return found


def head_of(data):
    return b"\n".join(data.split(b"\n")[:4]) + b"\n"


def regions(data):
    return [p.rstrip(b"\n") for p in re.split(rb"(?m)^(?=### )", data)[1:]]


def emptied(path):
    write(path, head_of(read(path)) + b"No entries yet.\n")


def all_empty(root, keep_one):
    paths = topics(root)
    keeper = None
    for path in paths:
        data = read(path)
        if keep_one and keeper is None and regions(data):
            keeper = path
            write(path, head_of(data) + regions(data)[0] + b"\n")
        else:
            emptied(path)
    assert not keep_one or keeper


def crlf(root):
    paths = topics(root) + [os.path.join(root, "framework/lessons/topics.tsv"),
                            os.path.join(root, "framework/lessons/retired.tsv"),
                            os.path.join(root, "tests/generated/lesson-words.txt")]
    for path in paths:
        data = read(path)
        assert b"\r" not in data, path
        write(path, data.replace(b"\n", b"\r\n"))


def reversed_entries(path):
    data = read(path)
    found = regions(data)
    assert len(found) >= 2, path
    write(path, head_of(data) + b"\n\n".join(found[::-1]) + b"\n")


def recreated(root):
    paths = topics(root)
    kept = [(p, read(p)) for p in paths]
    shutil.rmtree(os.path.join(root, TOPICS))
    os.mkdir(os.path.join(root, TOPICS))
    for path, data in kept[::-1]:
        write(path, data)


def may(path, which):
    lines = read(path).split(b"\n")
    at = [i for i, line in enumerate(lines) if line.startswith(b"### ")][which]
    lines[at], count = re.subn(rb" (must|should) ", b" may ", lines[at], count=1)
    assert count == 1
    write(path, b"\n".join(lines))
PY
export SHAPES_DIR="$LESSONS_TMP"

shape() {
  # shape <path to plant> <python statements over shapes as s and that path p>
  export SHAPE="$2"
  lessons_plant "$1" <<'PY' || { fail "not planted: $2"; return 1; }
import os, sys
sys.path.insert(0, os.environ["SHAPES_DIR"])
import shapes as s
exec(os.environ["SHAPE"], {"s": s, "p": sys.argv[1], "os": os})
PY
}

counted_files() {
  local f n=0
  for f in "$1"/framework/lessons/topics/*.md; do [ -f "$f" ] && n=$((n + 1)); done
  printf '%s\n' "$n"
}
counted_entries() { cat "$1"/framework/lessons/topics/*.md | command grep -c '^### '; }

# ---- what every run must do ----------------------------------------------------
WHY=""
run_shape() {
  # run_shape -- the latest run: one RESULT line at the end, as many FAULT lines
  # as it says, exit 0 only without a fault, else 1, nothing on standard error.
  # Records no failure, so a stand-in can be judged with it too.
  local last re faults lines want
  WHY=""
  last="$(tail -n 1 "$LESSONS_OUT")"
  re='^RESULT [^ ]+ faults=([0-9]+) files=[0-9]+ entries=[0-9]+$'
  [[ "$last" =~ $re ]] || { WHY='no RESULT line at the end'; return 1; }
  faults="${BASH_REMATCH[1]}"
  [ "$(command grep -c '^RESULT ' "$LESSONS_OUT")" = 1 ] || { WHY='not exactly one RESULT line'; return 1; }
  lines="$(command grep -c '^FAULT ' "$LESSONS_OUT")"
  [ "$lines" = "$faults" ] || { WHY='the number of faults is not true'; return 1; }
  want=1
  [ "$faults" != 0 ] || want=0
  [ "$(lessons_exit_code)" = "$want" ] || { WHY='wrong exit code'; return 1; }
  [ ! -s "$LESSONS_ERR" ] || { WHY='standard error is not empty'; return 1; }
  return 0
}

fault_codes() { sed -n 's/^FAULT \([^ ]*\) .*/\1/p' "$LESSONS_OUT"; }

# ---- clean input ends with 0, a fault with 1 (F90) ------------------------------
lessons_real_clean all || { fail 'real files: mode all is not clean'; lessons_done "$rc"; }
run_shape || fail "real files, all: $WHY"
[ "$(lessons_result_field files)" = "$(counted_files "$repo")" ] || fail 'real files, all: files is not the true number'
[ "$(lessons_result_field entries)" = "$(counted_entries "$repo")" ] || fail 'real files, all: entries is not the true number'

new_dir
project_text > "$dir/project.md"
lessons_run "$repo" project "$dir/project.md"
lessons_expect_clean project || fail 'clean project file: not clean'
[ "$(lessons_result_field files)" = 1 ] && [ "$(lessons_result_field entries)" = 1 ] || fail 'clean project file: want files=1 entries=1'
if shape "$dir/project.md" 's.write(p, s.read(p).replace(b"- Siblings: exports; planned reports\n", b""))'; then
  lessons_run "$repo" project "$dir/project.md"
  lessons_expect_fault project prj-line-missing "$dir/project.md" || fail 'F90: a file with a fault'
fi

# ---- a wrong call (F93, C12) ----------------------------------------------------
wrong_mode() {
  # wrong_mode <label> [word] -- no mode, or one that does not exist
  lessons_run "$repo" "${@:2}"
  lessons_expect_fault - in-mode || fail "$1: want one in-mode"
  lessons_expect_names format ids topics size words hygiene pointers block project near all ||
    fail "$1: the message does not list the modes"
}
wrong_mode 'F93 unknown mode' bogusmode
lessons_expect_names bogusmode || fail 'F93 unknown mode: the word is not named'
wrong_mode 'F93 no mode'

usage() {
  # usage <label> <word the message must hold, or -> <arguments...>
  local label="$1" word="$2" line
  shift 2
  lessons_run "$repo" "$@"
  run_shape || fail "$label: $WHY"
  [ "$(lessons_exit_code)" = 1 ] || fail "$label: does not end with 1"
  [ "$(fault_codes)" = in-usage ] || fail "$label: want exactly one in-usage"
  line="$(command grep '^FAULT ' "$LESSONS_OUT")"
  case "$line" in 'FAULT in-usage -:0: '*) : ;; *) fail "$label: want file - and line 0" ;; esac
  [ "$word" = - ] || case "${line#*-:0: }" in *"$word"*) : ;; *) fail "$label: the message does not name $word" ;; esac
}
usage 'C12 unknown option' --frobnicate --frobnicate format
usage 'C12 one argument too many' surplusword format surplusword
usage 'C12 a missing argument of project' - project
usage 'C12 a missing argument of near' - near
usage 'C12 a bad value of --serves' nonsense --serves nonsense format
usage 'C12 --write after another mode' --write format --write

# ---- input that is missing, unreadable or not a catalogue (F91, F92, C11, N48) ---
stops() {
  # stops <label> <code> <file, or empty> <line, or empty> <root> <mode> [args]
  local label="$1" code="$2" at="$3" line="$4" root="$5"
  shift 5
  lessons_run "$root" "$@"
  lessons_expect_fault "$1" "$code" "$at" "$line" || { fail "$label: want one $code"; return 1; }
  [ "$(lessons_result_field files)" = 0 ] && [ "$(lessons_result_field entries)" = 0 ] ||
    fail "$label: an input fault must give files=0 entries=0"
}

new_dir
stops 'F91 a path that does not exist' in-missing "$dir/none.md" 0 "$repo" project "$dir/none.md"
[ ! -e "$dir/none.md" ] || fail 'F91: the missing file was created'
mkdir "$dir/folder.md"
stops 'F92 a folder at the path of the file' in-unreadable "$dir/folder.md" '' "$repo" project "$dir/folder.md"
printf '# Project lessons\nNext id: P-0001\n\377\376\n' > "$dir/bytes.md"
stops 'F92 a project file that is not UTF-8' in-unreadable "$dir/bytes.md" '' "$repo" project "$dir/bytes.md"

RETIRED=framework/lessons/retired.tsv

broken() {
  # broken <label> <path below the copy> <statements> <code> <file> <mode> -- a
  # fresh clean copy, one change, one fault
  local label="$1" root
  root="$(full)" || { fail "$label: no copy"; return 1; }
  lessons_copy_clean "$root" "$6" || { fail "$label: the copy was not clean"; return 1; }
  shape "$root/$2" "$3" || return 1
  stops "$label" "$4" "$5" '' "$root" "$6"
}
broken 'F91 no retired.tsv' "$RETIRED" 'os.remove(p)' in-missing "$RETIRED" ids
broken 'F92 a folder where retired.tsv should be' "$RETIRED" 'os.remove(p); os.mkdir(p)' in-unreadable "$RETIRED" ids
broken 'F92 retired.tsv not UTF-8' "$RETIRED" 's.write(p, s.read(p) + b"\xff\xfe\n")' in-unreadable "$RETIRED" ids
broken 'F92 a topic file not UTF-8' "framework/lessons/topics/$first_topic.md" \
  's.write(p, s.read(p) + b"\xff\xfe\n")' in-unreadable "framework/lessons/topics/$first_topic.md" format

root="$(full)" || lessons_done 1
if lessons_copy_clean "$root" ids && shape "$root/$RETIRED" 's.write(p, b"")'; then
  lessons_run "$root" ids
  run_shape || fail "retired.tsv of 0 bytes: $WHY"
  [ "$(lessons_exit_code)" = 1 ] || fail 'retired.tsv of 0 bytes: does not end with 1'
  lessons_expect_has_fault ids-retired-form "$RETIRED" || fail 'retired.tsv of 0 bytes: want ids-retired-form'
fi

table() {
  # table <label> <table file> <statements> <mode> <word the message must hold>
  broken "$1" "$2" "$3" in-table "$2" "$4" || return 1
  lessons_expect_names "$5" || fail "$1: the message does not name $5"
}
RENAME='lines = s.read(p).split(b"\n")
at = [i for i, l in enumerate(lines) if l and not l.startswith(b"#")][0]
fields = lines[at].split(b"\t")
fields[fields.index(b"%s")] = b"renamed"
lines[at] = b"\t".join(fields)
s.write(p, b"\n".join(lines))'
HEADER_ONLY='data = s.read(p)
kept = [l for l in data.split(b"\n") if l and not l.startswith(b"#")]
assert len(kept) > 1
s.write(p, kept[0] + b"\n")'
table 'C11 a row table without the column code' hooks/phases.tsv "${RENAME/\%s/code}" topics code
table 'C11 a row table with a header line only' hooks/phases.tsv "$HEADER_ONLY" topics rows
table 'C11 a map with a header line only' framework/lessons/topics.tsv "$HEADER_ONLY" topics rows
table 'C11 a rule table without the column rule_id' hooks/reasons.tsv "${RENAME/\%s/rule_id}" ids rule_id

not_a_root() {
  # not_a_root <label> <root> <mode> [args] -- ends with 1, only in-missing or
  # in-no-topics, and read nothing
  local label="$1" root="$2" codes
  shift 2
  lessons_run "$root" "$@"
  run_shape || { fail "$label ($1): $WHY"; return 1; }
  codes="$(fault_codes)"
  [ -n "$codes" ] || { fail "$label ($1): no fault at all"; return 1; }
  if printf '%s\n' "$codes" | command grep -qvE '^(in-missing|in-no-topics)$'; then
    fail "$label ($1): another code than in-missing or in-no-topics"
  fi
  [ "$(lessons_result_field files)" = 0 ] && [ "$(lessons_result_field entries)" = 0 ] ||
    fail "$label ($1): want files=0 entries=0"
}
new_dir
printf 'a file\n' > "$dir/a-file"
mkdir "$dir/empty" "$dir/other"
printf '# Another project\n' > "$dir/other/README.md"
project_text > "$dir/project.md"
for root in "$dir/a-file" "$dir/empty" "$dir/other"; do
  for mode in "${ALL_MODES[@]}"; do
    not_a_root "N48 root ${root##*/}" "$root" "$mode"
  done
  not_a_root "N48 root ${root##*/}" "$root" project "$dir/project.md"
done

# ---- no topic file, no entry (F94, F95) ------------------------------------------
catalogue_gone() {
  # catalogue_gone <label> <code> <statements over the copy>
  local label="$1" code="$2" root mode
  root="$(full)" || { fail "$label: no copy"; return 1; }
  lessons_copy_clean "$root" all || { fail "$label: the copy was not clean"; return 1; }
  shape "$root" "$3" || return 1
  new_dir
  printf '# Project lessons\nNext id: P-0001\n' > "$dir/project.md"
  for mode in "${TOPIC_MODES[@]}"; do
    lessons_run "$root" "$mode"
    lessons_expect_fault "$mode" "$code" || fail "$label ($mode): want one $code"
  done
  lessons_run "$root" project "$dir/project.md"
  lessons_expect_fault project "$code" || fail "$label (project): want one $code"
  lessons_run "$root" all
  run_shape || fail "$label (all): $WHY"
  [ "$(lessons_exit_code)" = 1 ] || fail "$label (all): does not end with 1"
  lessons_expect_has_fault "$code" || fail "$label (all): want $code"
}
catalogue_gone 'F94 an empty topics folder' in-no-topics \
  'for f in s.topics(p): os.remove(f)'
catalogue_gone 'F94 no topics folder' in-no-topics \
  'import shutil; shutil.rmtree(os.path.join(p, s.TOPICS))'
catalogue_gone 'F95 no entry in the catalogue' in-no-entries 's.all_empty(p, False)'

root="$(full)" || lessons_done 1
if lessons_copy_clean "$root" format && shape "$root" 's.all_empty(p, True)'; then
  new_dir
  project_text | sed '/^## Covered/,$d' > "$dir/project.md"
  for mode in format topics size hygiene project; do
    declare -a args=("$mode")
    [ "$mode" != project ] || args+=("$dir/project.md")
    lessons_run "$root" "${args[@]}"
    lessons_expect_clean "$mode" || fail "one topic with one entry among empty ones ($mode): not clean"
  done
else
  fail 'one topic with one entry among empty ones: could not be set up'
fi

# ---- one RESULT line, true figures, the same bytes (N3, N49) ----------------------
two=""
two_faults() {
  # two_faults -- a copy with two faults in one topic file and one in another;
  # EXPECT holds "code file:line" in the order the checker must print. A
  # catalogue with entries in one topic only gets one invented entry in a second.
  local a="" b="" f la1 la2 lb
  two="$(full)" || return 1
  lessons_copy_clean "$two" format || return 1
  for f in "$two"/framework/lessons/topics/*.md; do
    [ "$(command grep -c '^### ' "$f")" -lt 2 ] || { a="$f"; break; }
  done
  [ -n "$a" ] || { fail 'two faults: no topic file with two entries'; return 1; }
  for f in "$two"/framework/lessons/topics/*.md; do
    [ "$f" != "$a" ] && [ "$(command grep -c '^### ' "$f")" -ge 1 ] && { b="$f"; break; }
  done
  if [ -z "$b" ]; then
    for f in "$two"/framework/lessons/topics/*.md; do
      [ "$f" = "$a" ] || { b="$f"; break; }
    done
    [ -n "$b" ] || { fail 'two faults: only one topic file'; return 1; }
    f="${b##*/}"
    lessons_append_entry "$two" "${f%.md}" "$(lessons_next_id "$two")" should \
      'When an invented sample waits for its second check' || return 1
  fi
  la1="$(lessons_line "$a" '### ' 1)"
  la2="$(lessons_line "$a" '### ' 2)"
  lb="$(lessons_line "$b" '### ' 1)"
  shape "$b" 's.may(p, 0)' && shape "$a" 's.may(p, 1)' && shape "$a" 's.may(p, 0)' || return 1
  EXPECT="$({ printf 'fmt-weight %s:%s\n' "${a#"$two"/}" "$la1" "${a#"$two"/}" "$la2" "${b#"$two"/}" "$lb"; } | LC_ALL=C sort -t: -k1,1 -k2,2n)"
}

same_order_holds() {
  # same_order_holds <checker> <copy with the three faults>
  local got
  lessons_run_at "$1" --root "$2" format
  run_shape || return 1
  got="$(sed -n 's/^FAULT \([^ ]*\) \(.*:[0-9]*\): .*/\1 \2/p' "$LESSONS_OUT")"
  [ "$got" = "$EXPECT" ] || { WHY='the faults are not these three in sorted order'; return 1; }
  return 0
}

EXPECT=""
if two_faults; then
  same_order_holds "$LESSONS_CHECK" "$two" || fail "two faults: $WHY"
  [ "$(lessons_result_field files)" = "$(counted_files "$two")" ] || fail 'two faults: files is not the true number'
  [ "$(lessons_result_field entries)" = "$(counted_entries "$two")" ] || fail 'two faults: entries is not the true number'
  new_dir
  first_out="$dir/first"
  cp "$LESSONS_OUT" "$first_out"
  for language in C C.UTF-8 C POSIX; do
    LC_ALL="$language" lessons_run "$two" format
    run_shape || fail "two faults with LC_ALL=$language: $WHY"
    cmp -s "$first_out" "$LESSONS_OUT" || fail "the same input gives other bytes with LC_ALL=$language"
  done
  if shape "$two" 'import shutil
s.recreated(p); open(os.path.join(p, "recreated"), "w").close()'; then
    lessons_run "$two" format
    cmp -s "$first_out" "$LESSONS_OUT" || fail 'files created in another order give other bytes'
  fi
else
  fail 'two faults: could not be set up'
fi

# The sample above is ASCII only. A weight outside ASCII must come out as a
# backslash escape, with the same bytes in every language (AC-L26).
new_dir
foreign_file="$dir/project.md"
project_text > "$foreign_file"
escaped_holds() {
  # escaped_holds <checker> <project file with the weight m, e acute>
  local language first="$LESSONS_TMP/first-escaped"
  for language in C C.UTF-8 POSIX; do
    LC_ALL="$language" lessons_run_at "$1" --root "$repo" project "$2"
    run_shape || return 1
    [ "$(fault_codes)" = prj-weight ] || { WHY='not the one fault prj-weight'; return 1; }
    ! LC_ALL=C command grep -q '[^ -~]' "$LESSONS_OUT" || { WHY="a byte outside ASCII with LC_ALL=$language"; return 1; }
    command grep -qF '`m\xe9`' "$LESSONS_OUT" || { WHY='the weight is not printed as an escape'; return 1; }
    if [ "$language" = C ]; then
      cp "$LESSONS_OUT" "$first"
    else
      cmp -s "$first" "$LESSONS_OUT" || { WHY="other bytes with LC_ALL=$language"; return 1; }
    fi
  done
}
if shape "$foreign_file" 's.write(p, s.read(p).replace(b" must When", b" m\xc3\xa9 When", 1))'; then
  escaped_holds "$LESSONS_CHECK" "$foreign_file" || fail "a character outside ASCII: $WHY"
fi

# ---- the default root (N4) --------------------------------------------------------
new_dir
start="$dir"
plug="$start/with space/plugin"
elsewhere="$start/elsewhere"
mkdir -p "$start/with space" "$elsewhere"
made="$(full)" || lessons_done 1
cp -R "$made" "$plug"
ln -s "$plug/framework/lessons/check.py" "$elsewhere/link-check.py"
lessons_copy_clean "$plug" format || fail 'default root: the copy was not clean'
shape "$plug/framework/lessons/topics/$first_topic.md" 's.may(p, 0)'
lessons_run "$plug" format
lessons_expect_fault format fmt-weight "$(lessons_topic_rel "$first_topic")" || fail 'default root: the copy does not hold its fault'
cp "$LESSONS_OUT" "$start/reference"

same_as_reference() {
  # same_as_reference <what> <folder to run from> <python arguments...>
  local what="$1" from="$2" got_rc
  shift 2
  ( cd "$from" && python3 -I "$@" > "$start/got" 2> "$start/got-err" < /dev/null )
  got_rc=$?
  if [ "$got_rc" != 1 ] || [ -s "$start/got-err" ] || ! cmp -s "$start/reference" "$start/got"; then
    WHY="$what"
    return 1
  fi
}
start_holds() {
  # the script of the copy, started from several places, reads the copy
  local script="$plug/framework/lessons/check.py"
  WHY=""
  same_as_reference 'from another folder' "$elsewhere" "$script" format || return 1
  same_as_reference 'through a link' "$elsewhere" link-check.py format || return 1
  same_as_reference 'by a relative path' "$start/with space" plugin/framework/lessons/check.py format || return 1
  same_as_reference 'from another folder with --root' "$elsewhere" "$script" --root "$plug" format || return 1
  same_as_reference 'through a link with --root' "$elsewhere" link-check.py --root "$plug" format || return 1
  same_as_reference 'with a relative --root' "$start/with space" "$LESSONS_CHECK" --root plugin format || return 1
}
start_holds || fail "default root: wrong result $WHY"

# ---- the mode near (AC-L28, N5) ---------------------------------------------------
near_copy() {
  # near_copy <rows of "id|trigger|check"...> -- a copy whose first topic holds them
  local root row text="" id trigger check
  root="$(full)" || return 1
  lessons_copy_clean "$root" format || return 1
  for row in "$@"; do
    IFS='|' read -r id trigger check <<< "$row"
    text+="$(printf '### %s should %s\n- Check: %s\n- Why: A sample.' "$id" "$trigger" "$check")"$'\n\n'
  done
  export BODY="${text%$'\n\n'}"
  shape "$root/framework/lessons/topics/$first_topic.md" \
    's.write(p, s.head_of(s.read(p)) + (os.environ["BODY"] or "No entries yet.").encode() + b"\n")' || return 1
  near_root="$root"
}

near_clean() {
  # near_clean <label> <entries of the topic> -- the latest near run ended well,
  # with the true figures: the one file and its entries
  run_shape || { fail "$1: $WHY"; return 1; }
  [ "$(lessons_exit_code)" = 0 ] || fail "$1: near does not end with 0"
  [ "$(tail -n 1 "$LESSONS_OUT")" = "RESULT near faults=0 files=1 entries=$2" ] ||
    fail "$1: want RESULT near faults=0 files=1 entries=$2, got: $(tail -n 1 "$LESSONS_OUT")"
}

declare -a PAIRS=(
  'L-9001|When the river gauge reads high|Close the upper gate first.'
  'L-9002|When the river gauge reads wrong|Replace that sensor today.'
  'L-9003|When amber violet cedar report arrives|Compare both copies before merging.'
  'L-9004|When amber violet cedar report arrives|Compare both copies before filing.'
)

pairs_hold() {
  # pairs_hold <checker> <copy with PAIRS>
  local first previous=101 score count=0
  lessons_run_at "$1" --root "$2" near "$first_topic"
  run_shape || return 1
  first="$(command grep -m1 '^NEAR ' "$LESSONS_OUT")"
  while read -r score; do
    [ "$score" -le "$previous" ] || { WHY='the pairs are not in falling order'; return 1; }
    previous="$score"
    count=$((count + 1))
  done < <(sed -n 's/^NEAR \([0-9]*\) .*/\1/p' "$LESSONS_OUT")
  case "$first" in 'NEAR 83 L-9003 L-9004: '*) : ;; *) WHY='the closest pair is not first'; return 1 ;; esac
  [ "$count" = 6 ] || { WHY='not all six pairs with a shared word are listed'; return 1; }
  return 0
}

near_root=""
if near_copy; then
  lessons_run "$near_root" near "$first_topic"
  near_clean 'near, an empty topic' 0
  [ "$(command grep -c '^NEAR ' "$LESSONS_OUT")" = 0 ] || fail 'near, an empty topic: lists a pair'
fi
if near_copy "${PAIRS[0]}"; then
  lessons_run "$near_root" near "$first_topic"
  near_clean 'near, one entry' 1
  [ "$(command grep -c '^NEAR ' "$LESSONS_OUT")" = 0 ] || fail 'near, one entry: lists a pair'
fi
pairs_root=""
if near_copy "${PAIRS[@]}"; then
  pairs_root="$near_root"
  pairs_hold "$LESSONS_CHECK" "$pairs_root" || fail "near: $WHY"
  near_clean 'near, two almost equal entries' 4
else
  fail 'near: the pairs could not be set up'
fi
declare -a FULL_TOPIC=()
for ((n = 1; n <= 60; n++)); do
  FULL_TOPIC+=("$(printf 'L-%04d|When sample %d is read|Read it.' "$n" "$n")")
done
if near_copy "${FULL_TOPIC[@]}"; then
  lessons_run "$near_root" near "$first_topic"
  near_clean 'near, a full topic of equal entries' 60
  [ "$(command grep -c '^NEAR ' "$LESSONS_OUT")" = 10 ] || fail 'near, a full topic: want the ten highest pairs'
  case "$(command grep -m1 '^NEAR ' "$LESSONS_OUT")" in
    'NEAR 100 L-0001 L-0002: '*) : ;;
    *) fail 'near, a full topic: equal scores are not ordered by id' ;;
  esac
fi
# a trigger over the field limit takes no part in the score and is not printed
long_trigger="When $(printf 'cedar %.0s' {1..200})ends"
if near_copy "L-9001|$long_trigger|Compare both copies before merging." \
  'L-9002|When amber violet report arrives|Compare both copies before filing.'; then
  lessons_run "$near_root" near "$first_topic"
  near_clean 'near, an over-long trigger' 2
  command grep -q '^NEAR [0-9]* L-9001 L-9002: ' "$LESSONS_OUT" || fail 'near, an over-long trigger: the pair is not listed'
  longest="$(command grep '^NEAR ' "$LESSONS_OUT" | awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')"
  [ "$longest" -le 300 ] || fail "near, an over-long trigger: it is printed, in a line of $longest characters"
else
  fail 'near, an over-long trigger: could not be set up'
fi
stops 'near, a topic without a file' in-missing '' '' "$repo" near no-such-topic

# ---- nothing is written (AC-L101, N14) --------------------------------------------
unchanged() {
  # unchanged <label> <checker> <plugin copy> <project folder> <mode> [args] --
  # neither folder changes; a mode that reads the project file must be run with it
  local label="$1" script="$2" root="$3" proj="$4" before_root before_proj
  shift 4
  before_root="$(lessons_tree_state "$root")"
  before_proj="$(lessons_tree_state "$proj")"
  lessons_run_at "$script" --root "$root" "$@"
  run_shape || { fail "$label: $WHY"; return 1; }
  [ "$(lessons_tree_state "$root")" = "$before_root" ] || { WHY='the plugin folder changed'; return 1; }
  [ "$(lessons_tree_state "$proj")" = "$before_proj" ] || { WHY='the project folder changed'; return 1; }
}
quiet() {
  # quiet <codes, sorted, or nothing for clean> <arguments of unchanged...> --
  # nothing is written, and the run says what it must: a run that stops early
  # writes nothing either
  local want="$1" got
  shift
  WHY=""
  unchanged "$@" || { fail "$1: $WHY"; return 1; }
  got="$(fault_codes | LC_ALL=C sort | tr '\n' ' ')"
  [ "${got% }" = "$want" ] || fail "$1: want the faults [$want], got [${got% }]"
}
wrong_next() {
  # wrong_next <project lessons file> -- plants a next id that is in use
  shape "$1" 's.write(p, s.read(p).replace(b"Next id: P-0008", b"Next id: P-0007"))'
}

new_dir
proj="$dir/project"
mkdir -p "$proj/.wave" "$proj/docs"
clean_root="$(full)" || lessons_done 1
stale_root="$(full)" || lessons_done 1
lessons_copy_clean "$clean_root" all || fail 'writes nothing: the clean copy was not clean'
lessons_copy_clean "$stale_root" words || fail 'writes nothing: the second copy was not clean'
shape "$stale_root/tests/generated/lesson-words.txt" \
  'lines = s.read(p).split(b"\n"); del lines[0]; s.write(p, b"\n".join(lines))'

quiet in-missing 'project file absent' "$LESSONS_CHECK" "$clean_root" "$proj" project "$proj/.wave/lessons.md"
cp "$TEMPLATE" "$proj/.wave/lessons.md"
quiet '' 'project file untouched' "$LESSONS_CHECK" "$clean_root" "$proj" project "$proj/.wave/lessons.md"
project_text > "$proj/.wave/lessons.md"
quiet '' 'project file filled' "$LESSONS_CHECK" "$clean_root" "$proj" project "$proj/.wave/lessons.md"
for root in "$clean_root" "$stale_root"; do
  for mode in "${ALL_MODES[@]}"; do
    want=''
    if [ "$root" = "$stale_root" ]; then
      case "$mode" in words|all) want=wrd-new ;; esac
    fi
    quiet "$want" "writes nothing, $mode" "$LESSONS_CHECK" "$root" "$proj" "$mode"
  done
  quiet '' 'writes nothing, near' "$LESSONS_CHECK" "$root" "$proj" near "$first_topic"
  quiet in-mode 'writes nothing, unknown mode' "$LESSONS_CHECK" "$root" "$proj" bogusmode
  quiet in-mode 'writes nothing, no mode' "$LESSONS_CHECK" "$root" "$proj"
done
if wrong_next "$proj/.wave/lessons.md" &&
  shape "$proj/docs" 's.write(os.path.join(p, "wave-lessons.md"), s.read(os.path.join(os.path.dirname(p), ".wave", "lessons.md")))'; then
  quiet 'prj-next-wrong prj-second-file' 'project files in both places, a wrong next id' \
    "$LESSONS_CHECK" "$clean_root" "$proj" project "$proj/.wave/lessons.md"
fi

# ---- a run from the plugin folder leaves a project alone (AC-L180, N53) -------------
new_dir
own="$dir/own"
plain="$dir/plain"
mkdir -p "$own/.wave" "$own/hooks" "$own/tests/generated" "$plain/.wave"
printf 'code\nXX\n' > "$own/hooks/phases.tsv"
printf 'word\n' > "$own/tests/generated/lesson-words.txt"
printf '# Another project\n' > "$own/README.md"
project_text > "$own/.wave/lessons.md"
project_text > "$plain/.wave/lessons.md"
from_plugin="$(full)" || lessons_done 1

from_plugin_holds() {
  # from_plugin_holds <checker inside a plugin copy> -- no --root; absolute and
  # relative path; clean, and the project folder as before
  local script="$1" proj before path
  WHY=""
  for proj in "$own" "$plain"; do
    before="$(lessons_tree_state "$proj")"
    for path in "$proj/.wave/lessons.md" .wave/lessons.md; do
      cd "$proj" || { WHY='cannot enter the project'; return 1; }
      lessons_run_at "$script" project "$path"
      cd "$repo" || return 1
      run_shape || return 1
      [ "$(lessons_exit_code)" = 0 ] || { WHY='the clean project file is not clean'; return 1; }
    done
    [ "$(lessons_tree_state "$proj")" = "$before" ] || { WHY='the project folder changed'; return 1; }
  done
}
from_plugin_holds "$from_plugin/framework/lessons/check.py" || fail "run from the plugin folder: $WHY"

# ---- Windows line ends and another order change nothing (AC-L178) ---------------------
line_ends_hold() {
  # line_ends_hold <checker> <copy with Windows line ends> <project file with them>
  WHY=""
  lessons_run_at "$1" --root "$2" format
  run_shape || return 1
  [ "$(lessons_exit_code)" = 0 ] || { WHY='Windows line ends in topic files give a fault'; return 1; }
  lessons_run_at "$1" --root "$2" project "$3"
  run_shape || return 1
  [ "$(lessons_exit_code)" = 0 ] || { WHY='Windows line ends in a project file give a fault'; return 1; }
}

windows="$(full)" || lessons_done 1
new_dir
windows_file="$dir/project.md"
project_text > "$windows_file"
lessons_copy_clean "$windows" all || fail 'Windows line ends: the copy was not clean'
if shape "$windows" 's.crlf(p)' && shape "$windows_file" 's.write(p, s.read(p).replace(b"\n", b"\r\n"))'; then
  lessons_run "$windows" all
  lessons_expect_clean all || fail 'Windows line ends: all is not clean'
  line_ends_hold "$LESSONS_CHECK" "$windows" "$windows_file" || fail "Windows line ends: $WHY"
fi

# near, on a topic that has close pairs: two runs that fail alike would be equal
near_ends() {
  # near_ends <label> -- the latest near run ended well and lists a pair
  near_clean "$1" 4
  [ "$(command grep -c '^NEAR ' "$LESSONS_OUT")" != 0 ] || fail "$1: lists no pair"
}
if near_copy "${PAIRS[@]}"; then
  lessons_run "$near_root" near "$first_topic"
  near_ends 'near before Windows line ends'
  cp "$LESSONS_OUT" "$dir/near-before"
  if shape "$near_root" 's.crlf(p)'; then
    lessons_run "$near_root" near "$first_topic"
    near_ends 'near after Windows line ends'
    cmp -s "$dir/near-before" "$LESSONS_OUT" || fail 'Windows line ends change the result of near'
  fi
else
  fail 'near with Windows line ends: could not be set up'
fi

order="$(full)" || lessons_done 1
if lessons_copy_clean "$order" all &&
  shape "$order/framework/lessons/topics/$first_topic.md" 's.reversed_entries(p)'; then
  lessons_run "$order" all
  lessons_expect_clean all || fail 'entries in another order: all is not clean'
fi
if shape "$order" 's.recreated(p); open(os.path.join(p, "recreated"), "w").close()'; then
  lessons_run "$order" all
  lessons_expect_clean all || fail 'topics created in another order: all is not clean'
fi
unended="$(full)" || lessons_done 1
if lessons_copy_clean "$unended" all &&
  shape "$unended/framework/lessons/topics/$first_topic.md" 's.write(p, s.read(p).rstrip(b"\n"))'; then
  lessons_run "$unended" all
  lessons_expect_fault all fmt-blank "$(lessons_topic_rel "$first_topic")" || fail 'a topic without a final newline: want exactly one fmt-blank'
fi

# ---- Python 3.8 and its standard library only (AC-L179, N51, N52) ----------------------
cat > "$LESSONS_TMP/grammar.py" <<'PY'
import ast
import sys

STANDARD = set("""__future__ abc argparse ast bisect codecs collections contextlib copy csv
dataclasses difflib enum errno fnmatch functools glob hashlib heapq io itertools json locale
math operator os pathlib posixpath re shlex shutil signal stat string struct subprocess sys
tempfile textwrap traceback types typing unicodedata warnings""".split())

source = open(sys.argv[1], "rb").read()
try:
    tree = ast.parse(source, feature_version=(3, 8))
except SyntaxError:
    print("not the grammar of 3.8")
    sys.exit(1)
names = []
for node in ast.walk(tree):
    if isinstance(node, ast.Import):
        names += [alias.name for alias in node.names]
    elif isinstance(node, ast.ImportFrom):
        names.append("." if node.level else node.module)
if not names:
    print("no import found")
    sys.exit(1)
foreign = sorted(n for n in names if n.split(".")[0] not in STANDARD)
if foreign:
    print("not in the standard library: " + " ".join(foreign))
    sys.exit(1)
PY
# feature_version does not reject all that 3.8 rejects, and no grammar sees a name
# that is newer than 3.8. Where a python3.8 exists it compiles the source and runs
# mode all on the real files; elsewhere the leg says "grammar only".
old_python="$(command -v python3.8)" || old_python=""
grammar() {
  if [ -n "$old_python" ]; then
    "$old_python" -I -c 'import sys; compile(open(sys.argv[1], "rb").read(), sys.argv[1], "exec")' \
      "$1" > /dev/null 2>&1 || { printf 'not the grammar of 3.8\n'; return 1; }
  fi
  python3 -I "$LESSONS_TMP/grammar.py" "$1" 2>&1
}
runs_on_old() {
  # runs_on_old <script> <mode> -- under 3.8 the mode is clean on the real files
  local last
  "$old_python" -I "$1" --root "$repo" "$2" > "$LESSONS_TMP/old-out" 2>&1 < /dev/null || return 1
  last="$(tail -n 1 "$LESSONS_TMP/old-out")"
  case "$last" in "RESULT $2 faults=0 "*) : ;; *) return 1 ;; esac
}

said="$(grammar "$LESSONS_CHECK")" || fail "check.py: $said"
new_dir
planted_source() {
  # planted_source <label> <statements> <what the check must say>
  local copy="$dir/check.py" out
  cp "$LESSONS_CHECK" "$copy"
  shape "$copy" "$2" || return 1
  if out="$(grammar "$copy")"; then
    fail "$1: the changed copy passes"
  else
    [ "$out" = "$3" ] || fail "$1: went red for: $out"
  fi
}
planted_source 'N51 a match statement' \
  's.write(p, s.read(p) + b"\nmatch 1:\n    case 1:\n        pass\n")' 'not the grammar of 3.8'
planted_source 'N52 a module of nobody' \
  's.write(p, s.read(p) + b"\nimport sample_extra_module\n")' 'not in the standard library: sample_extra_module'
if [ -n "$old_python" ]; then
  planted_source 'N51 a quote inside the same quotes of an f-string' \
    's.write(p, s.read(p) + b"""\nX = f"{"a"}"\n""")' 'not the grammar of 3.8'
  runs_on_old "$LESSONS_CHECK" all ||
    fail "check.py: mode all is not clean under 3.8: $(tail -n 3 "$LESSONS_TMP/old-out")"
  cp "$LESSONS_CHECK" "$dir/check.py"
  if shape "$dir/check.py" 's.write(p, s.read(p).replace(b"\ndef ", b"\n_newer = \"ab\".removeprefix(\"a\")\ndef ", 1))'; then
    if runs_on_old "$dir/check.py" format; then
      fail 'a name newer than 3.8: the changed copy runs under 3.8'
    else
      command grep -q 'removeprefix' "$LESSONS_TMP/old-out" || fail 'a name newer than 3.8: went red for another reason'
    fi
  fi
else
  printf 'tool: no python3.8 here: grammar only\n'
fi

# ---- stand-ins: the checks above can fail (N3, N49, N4, N5, N14, N50, N53) -----------------
#
# Each stand-in runs the real checker and spoils one thing. The pass-through
# control shows that standing in between is not what turns a check red.
cat > "$LESSONS_TMP/stand-in.py" <<'PY'
import os
import subprocess
import sys
import tempfile
import shutil

me = os.path.realpath(__file__)
kind = open(me + ".kind").read()
real = open(me + ".real").read()
args = sys.argv[1:]

if kind == "no-result":
    sys.exit(0)
if kind in ("current-folder", "root-of-file") and "--root" not in args:
    if kind == "current-folder":
        args = ["--root", os.getcwd()] + args
    elif "project" in args:
        judged = os.path.abspath(args[-1])
        args = ["--root", os.path.dirname(os.path.dirname(judged))] + args
if kind == "cr-stays":
    scratch = tempfile.mkdtemp(dir=os.path.dirname(me))
    at = args.index("--root") + 1
    shutil.copytree(args[at], os.path.join(scratch, "root"))
    args[at] = os.path.join(scratch, "root")
    files = []
    for folder, _, names in os.walk(os.path.join(args[at], "framework", "lessons", "topics")):
        files += [os.path.join(folder, n) for n in names]
    if "project" in args:
        copy = os.path.join(scratch, "judged.md")
        shutil.copyfile(args[-1], copy)
        args[-1] = copy
        files = [copy]
    for path in files:
        data = open(path, "rb").read()
        open(path, "wb").write(data.replace(b"\r\n", b"\r\r\n"))

done = subprocess.run([sys.executable, "-I", real] + args, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
lines = done.stdout.splitlines(True)
for start, spoiled in ((b"FAULT ", "unsorted"), (b"NEAR ", "rising")):
    if kind == spoiled:
        at = [i for i, l in enumerate(lines) if l.startswith(start)]
        for i, line in zip(at, [lines[i] for i in at][::-1]):
            lines[i] = line
if kind == "mends" and any(l.startswith(b"FAULT prj-next-wrong ") for l in lines):
    data = open(args[-1], "rb").read().split(b"\n")
    data[1] = b"Next id: P-9999"
    open(args[-1], "wb").write(b"\n".join(data))
sys.stdout.buffer.write(b"".join(lines))
sys.stderr.buffer.write(done.stderr)
sys.exit(done.returncode)
PY
stand_in() {
  # stand_in <file to write> <kind> <real checker>
  cp "$LESSONS_TMP/stand-in.py" "$1" && printf '%s' "$2" > "$1.kind" && printf '%s' "$3" > "$1.real"
}

judged() {
  # judged <label> <reason it must give, or nothing for "holds"> <check...>
  local label="$1" reason="$2"
  shift 2
  WHY=""
  if "$@"; then
    [ -z "$reason" ] || fail "$label: the stand-in passes the check"
  else
    [ "$WHY" = "$reason" ] || fail "$label: the check went red for: $WHY"
  fi
}

new_dir
stands="$dir"
for kind in pass-through no-result unsorted rising mends cr-stays; do
  stand_in "$stands/$kind.py" "$kind" "$LESSONS_CHECK"
done

if [ -n "$EXPECT" ]; then
  judged 'control, order' '' same_order_holds "$stands/pass-through.py" "$two"
  judged 'fault N3' 'no RESULT line at the end' same_order_holds "$stands/no-result.py" "$two"
  judged 'fault N49' 'the faults are not these three in sorted order' same_order_holds "$stands/unsorted.py" "$two"
else
  fail 'faults N3 and N49: could not be set up'
fi

if [ -n "$pairs_root" ]; then
  judged 'control, near' '' pairs_hold "$stands/pass-through.py" "$pairs_root"
  judged 'fault N5' 'the pairs are not in falling order' pairs_hold "$stands/rising.py" "$pairs_root"
else
  fail 'fault N5: could not be set up'
fi

project_text > "$proj/.wave/lessons.md"
rm -f "$proj/docs/wave-lessons.md"
wrong_next "$proj/.wave/lessons.md"
judged 'control, writes nothing' '' unchanged 'control' "$stands/pass-through.py" "$clean_root" "$proj" project "$proj/.wave/lessons.md"
judged 'fault N14' 'the project folder changed' unchanged 'N14' "$stands/mends.py" "$clean_root" "$proj" project "$proj/.wave/lessons.md"

judged 'control, line ends' '' line_ends_hold "$stands/pass-through.py" "$windows" "$windows_file"
judged 'fault N50' 'Windows line ends in topic files give a fault' line_ends_hold "$stands/cr-stays.py" "$windows" "$windows_file"

# N4 and N53 live inside a plugin copy, where the default root counts
inside() {
  # inside <plugin copy> <kind> -- the stand-in takes the place of check.py
  mv "$1/framework/lessons/check.py" "$1/framework/lessons/check_real.py" &&
    stand_in "$1/framework/lessons/check.py" "$2" "$1/framework/lessons/check_real.py"
}
if inside "$plug" pass-through; then
  judged 'control, default root' '' start_holds
  stand_in "$plug/framework/lessons/check.py" current-folder "$plug/framework/lessons/check_real.py"
  judged 'fault N4' 'from another folder' start_holds
else
  fail 'fault N4: could not be set up'
fi
if inside "$from_plugin" pass-through; then
  judged 'control, plugin folder' '' from_plugin_holds "$from_plugin/framework/lessons/check.py"
  stand_in "$from_plugin/framework/lessons/check.py" root-of-file "$from_plugin/framework/lessons/check_real.py"
  judged 'fault N53' 'the clean project file is not clean' from_plugin_holds "$from_plugin/framework/lessons/check.py"
else
  fail 'fault N53: could not be set up'
fi

# ---- a reader that closes early: exit 1, no traceback (CHK-02) -----------------------
#
# The read end of the pipe is closed before the checker starts, so every write
# fails in the same way, whatever the size of the output and the load.
cat > "$LESSONS_TMP/closed-reader.py" <<'PY'
import os
import subprocess
import sys

read_end, write_end = os.pipe()
os.close(read_end)
with open(sys.argv[1], "wb") as err:
    done = subprocess.run([sys.executable, "-I"] + sys.argv[2:], stdin=subprocess.DEVNULL,
                          stdout=write_end, stderr=err, timeout=300)
print(done.returncode)
PY
lost_reader() {
  # lost_reader <label> <arguments of the checker...> -- ends with 1, and
  # standard error holds no traceback
  local label="$1" got
  shift
  got="$(python3 -I "$LESSONS_TMP/closed-reader.py" "$LESSONS_TMP/lost-err" "$LESSONS_CHECK" "$@")"
  [ "$got" = 1 ] || fail "$label: a reader that closed early: want exit 1, got ${got:-none}"
  ! command grep -q 'Traceback' "$LESSONS_TMP/lost-err" || fail "$label: a reader that closed early: a traceback"
}
# Both outputs lost (SC2-01, ruling T5): the exit code is the only thing left, and
# it is 1, not 120.
cat > "$LESSONS_TMP/both-closed.py" <<'PY'
import os
import subprocess
import sys

read_end, write_end = os.pipe()
os.close(read_end)
done = subprocess.run([sys.executable, "-I"] + sys.argv[1:], stdin=subprocess.DEVNULL,
                      stdout=write_end, stderr=write_end, timeout=300)
print(done.returncode)
PY
both_on_closed_pipe() {
  # both_on_closed_pipe <label> <arguments of the checker...> -- ends with 1
  local label="$1" got
  shift
  got="$(python3 -I "$LESSONS_TMP/both-closed.py" "$LESSONS_CHECK" "$@")"
  [ "$got" = 1 ] || fail "$label: both outputs on a pipe whose reader has ended: want exit 1, got ${got:-none}"
}
both_on_full_device() {
  # both_on_full_device <label> <arguments of the checker...> -- ends with 1
  local label="$1" got
  shift
  if [ ! -c /dev/full ]; then
    printf 'tool: no /dev/full here: skipped: %s, both outputs on a full device\n' "$label"
    return 0
  fi
  python3 -I "$LESSONS_CHECK" "$@" > /dev/full 2> /dev/full < /dev/null
  got=$?
  [ "$got" = 1 ] || fail "$label: both outputs on a full device: want exit 1, got $got"
}
both_on_full_device 'SC2-01 format' --root "$repo" format
both_on_closed_pipe 'SC2-01 format' --root "$repo" format
new_dir
lost_reader 'CHK-02 format, a clean run' --root "$repo" format
lost_reader 'CHK-02 a run with a fault' --root "$repo" project "$dir/none.md"
lost_reader 'CHK-02 a wrong call' --root "$repo" bogusmode
lessons_run "$repo" format
lessons_expect_clean format || fail 'CHK-02 control: with a reader the run is not clean'

# ---- words --write keeps the list when printing fails (CHK-03) ---------------------------
root="$(full)" || lessons_done 1
list="$root/tests/generated/lesson-words.txt"
if lessons_copy_clean "$root" words &&
  shape "$list" 'lines = s.read(p).split(b"\n"); del lines[0]; s.write(p, b"\n".join(lines))'; then
  new_dir
  cp "$list" "$dir/list-before"
  lost_reader 'CHK-03 words --write' --root "$root" words --write
  cmp -s "$dir/list-before" "$list" || fail 'CHK-03: the reader closed early and the word list was replaced'
  if [ -c /dev/full ]; then
    cp "$dir/list-before" "$list"
    python3 -I "$LESSONS_CHECK" --root "$root" words --write > /dev/full 2> "$dir/full-err" < /dev/null
    got=$?
    [ "$got" = 1 ] || fail "CHK-03: output to a full device: want exit 1, got $got"
    ! command grep -q 'Traceback' "$dir/full-err" || fail 'CHK-03: output to a full device: a traceback'
    cmp -s "$dir/list-before" "$list" || fail 'CHK-03: output to a full device and the word list was replaced'
  fi
  cp "$dir/list-before" "$list"
  both_on_full_device 'SC2-01 words --write' --root "$root" words --write
  cmp -s "$dir/list-before" "$list" || fail 'SC2-01: both outputs on a full device and the word list was replaced'
  cp "$dir/list-before" "$list"
  both_on_closed_pipe 'SC2-01 words --write' --root "$root" words --write
  cmp -s "$dir/list-before" "$list" || fail 'SC2-01: both outputs on a closed pipe and the word list was replaced'
  cp "$dir/list-before" "$list"
  lessons_run "$root" words --write
  run_shape || fail "CHK-03 control: $WHY"
  [ "$(command grep -c '^NEW ' "$LESSONS_OUT")" != 0 ] || fail 'CHK-03 control: with a reader no NEW line'
  ! cmp -s "$dir/list-before" "$list" || fail 'CHK-03 control: with a reader the list was not written'
else
  fail 'CHK-03: could not be set up'
fi

# ---- words --write says what became of the list when its output is lost --------------------
#
# The first leg loses the NEW lines: nothing is replaced. The stand-in loads the
# real checker and lets the first write through, so only the RESULT line is lost:
# by then the list is replaced.
cat > "$LESSONS_TMP/second-write-lost.py" <<'PY'
import errno
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("checker", sys.argv[1])
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)


class Stream:
    """Standard output that takes one write and is full from then on."""

    def __init__(self):
        self.buffer = self
        self.writes = 0
        self.sink = os.open(os.devnull, os.O_WRONLY)

    def write(self, data):
        self.writes += 1
        if self.writes > 1:
            raise OSError(errno.ENOSPC, os.strerror(errno.ENOSPC))

    def flush(self):
        pass

    def fileno(self):
        return self.sink


sys.stdout = Stream()
sys.exit(checker.main(sys.argv[2:]))
PY
second_write_lost() {
  # second_write_lost <root> -- words --write; sets got, standard error in lost-err
  python3 -I "$LESSONS_TMP/second-write-lost.py" "$LESSONS_CHECK" --root "$1" words --write \
    2> "$LESSONS_TMP/lost-err" < /dev/null
  got=$?
}
says() { command grep -qF "$1" "$LESSONS_TMP/lost-err"; }
root="$(full)" || lessons_done 1
list="$root/tests/generated/lesson-words.txt"
if lessons_copy_clean "$root" words; then
  new_dir
  cp "$list" "$dir/list-whole"
  if shape "$list" 'lines = s.read(p).split(b"\n"); del lines[0]; s.write(p, b"\n".join(lines))'; then
    cp "$list" "$dir/list-before"
    lost_reader 'SC2-02 words --write, the NEW lines are lost' --root "$root" words --write
    says 'the word list was not changed' ||
      fail "SC2-02: the NEW lines are lost and the message does not say that the word list was not changed: $(cat "$LESSONS_TMP/lost-err")"
    cmp -s "$dir/list-before" "$list" || fail 'SC2-02: the NEW lines are lost and the word list was replaced'
    second_write_lost "$root"
    [ "$got" = 1 ] || fail "SC2-02: only the RESULT line is lost: want exit 1, got $got"
    cmp -s "$dir/list-whole" "$list" || fail 'SC2-02: only the RESULT line is lost: the list was not replaced, so the leg proves nothing'
    says 'the word list was written' ||
      fail "SC2-02: only the RESULT line is lost and the message does not say that the word list was written: $(cat "$LESSONS_TMP/lost-err")"
    second_write_lost "$root"
    [ "$got" = 1 ] || fail "SC2-02 control, a list that is up to date: want exit 1, got $got"
    ! says 'the word list was written' || fail 'SC2-02 control: nothing was written and the message says so'
  fi
else
  fail 'SC2-02: could not be set up'
fi

# ---- a file that may not be read is in-unreadable, never absent (CHK-07, SE2-17) ----------
locked_run() {
  # locked_run <label> <path to lock> <root> <mode> [args] -- with that path
  # closed to everybody: exit 1, at least one fault, every fault in-unreadable
  local label="$1" locked="$2" root="$3" got was
  shift 3
  was="$(stat -c %a "$locked")" || { fail "$label: no such path"; return 1; }
  chmod 000 "$locked"
  lessons_run "$root" "$@"
  chmod "$was" "$locked"
  run_shape || { fail "$label: $WHY"; return 1; }
  [ "$(lessons_exit_code)" = 1 ] || fail "$label: does not end with 1"
  got="$(fault_codes | LC_ALL=C sort -u | tr '\n' ' ')"
  [ "${got% }" = in-unreadable ] || fail "$label: want only in-unreadable, got [${got% }]"
  ! command grep -q 'file not found' "$LESSONS_OUT" || fail "$label: a file that is there is called not found"
}
new_dir
mkdir "$dir/shut"
printf 'x\n' > "$dir/shut/file"
chmod 000 "$dir/shut/file"
if [ -r "$dir/shut/file" ]; then
  chmod 644 "$dir/shut/file"
  printf 'tool: this user can read every file: the unreadable legs are skipped\n'
else
  chmod 644 "$dir/shut/file"
  root="$(full)" || lessons_done 1
  lessons_copy_clean "$root" all || fail 'CHK-07: the copy was not clean'
  locked_run 'CHK-07 control, a file of mode 000' "$root/framework/lessons/retired.tsv" "$root" ids
  for mode in format ids topics size words hygiene pointers all; do
    locked_run "CHK-07 topics folder shut, $mode" "$root/framework/lessons/topics" "$root" "$mode"
  done
  locked_run 'CHK-07 topics folder shut, near' "$root/framework/lessons/topics" "$root" near "$first_topic"
  project_text > "$dir/shut/project.md"
  locked_run 'CHK-07 topics folder shut, project' "$root/framework/lessons/topics" "$root" project "$dir/shut/project.md"
  locked_run 'CHK-07 project file in a shut folder' "$dir/shut" "$root" project "$dir/shut/project.md"
  for mode in ids size pointers; do
    locked_run "CHK-07 lessons folder shut, $mode" "$root/framework/lessons" "$root" "$mode"
  done
  for mode in ids topics pointers block; do
    locked_run "CHK-07 hooks folder shut, $mode" "$root/hooks" "$root" "$mode"
  done
  for mode in ids pointers block; do
    locked_run "CHK-07 references folder shut, $mode" "$root/framework/references" "$root" "$mode"
    locked_run "CHK-07 skills folder shut, $mode" "$root/skills" "$root" "$mode"
  done
  locked_run 'CHK-07 word list folder shut, words' "$root/tests/generated" "$root" words
  mkdir -p "$dir/work/docs" "$dir/work/.wave"
  project_text > "$dir/work/docs/wave-lessons.md"
  project_text > "$dir/work/.wave/lessons.md"
  locked_run 'CHK-07 the other place of the project file shut' "$dir/work/.wave" "$root" project "$dir/work/docs/wave-lessons.md"
  # a skill folder behind a shut folder is said to be there, not left out
  root="$(full)" || lessons_done 1
  mkdir -p "$dir/vault/inner"
  if lessons_copy_clean "$root" pointers && ln -s "$dir/vault/inner" "$root/skills/zz-sample"; then
    lessons_run "$root" pointers
    lessons_expect_fault pointers ptr-skill-unlisted skills/zz-sample 0 ||
      fail 'SC2-07 control, a linked skill folder that can be reached: want one ptr-skill-unlisted'
    chmod 000 "$dir/vault"
    lessons_run "$root" pointers
    chmod 755 "$dir/vault"
    run_shape || fail "SC2-07 a skill folder behind a shut folder: $WHY"
    lessons_expect_has_fault in-unreadable skills/zz-sample 0 ||
      fail 'SC2-07 a skill folder behind a shut folder is left out without a word'
  else
    fail 'SC2-07 a skill folder behind a shut folder: could not be set up'
  fi
fi

# ---- a path that is there and leads nowhere, or is a file, is not passed over ----------------
root="$(full)" || lessons_done 1
if lessons_copy_clean "$root" ids && mkdir "$root/skills/zz-sample"; then
  lessons_run "$root" ids
  lessons_expect_clean ids || fail 'SC2-06 control, a skill folder without SKILL.md: not clean'
  ln -s no-such-file "$root/skills/zz-sample/SKILL.md"
  lessons_run "$root" ids
  lessons_expect_fault ids in-missing skills/zz-sample/SKILL.md 0 ||
    fail 'SC2-06 a SKILL.md that is a link to nowhere is left out without a word'
else
  fail 'SC2-06: could not be set up'
fi
root="$(full)" || lessons_done 1
if lessons_copy_clean "$root" pointers && rm -rf "$root/skills" && printf 'a file\n' > "$root/skills"; then
  lessons_run "$root" pointers
  run_shape || fail "SC2-07 a file in place of skills: $WHY"
  lessons_expect_has_fault in-unreadable skills 0 || fail 'SC2-07 a file in place of skills: want in-unreadable for skills'
  ! command grep -q '^FAULT in-missing skills:0:' "$LESSONS_OUT" ||
    fail 'SC2-07 a file in place of skills is called not found'
else
  fail 'SC2-07 a file in place of skills: could not be set up'
fi

# ---- a byte order mark is named (CHK-08) ---------------------------------------------------
marked() {
  # marked <path below the copy> <mode> -- the mark at the start of that file:
  # every fault that names the file says "byte order mark", and one does
  local rel="$1" mode="$2" root lines
  root="$(full)" || { fail "CHK-08 $rel: no copy"; return 1; }
  lessons_copy_clean "$root" "$mode" || { fail "CHK-08 $rel: the copy was not clean"; return 1; }
  shape "$root/$rel" 's.write(p, b"\xef\xbb\xbf" + s.read(p))' || return 1
  lessons_run "$root" "$mode"
  run_shape || { fail "CHK-08 $rel: $WHY"; return 1; }
  lines="$(command grep '^FAULT ' "$LESSONS_OUT" | command grep -F " $rel:")"
  [ -n "$lines" ] || { fail "CHK-08 $rel: no fault names the file"; return 1; }
  if printf '%s\n' "$lines" | command grep -qvF 'byte order mark'; then
    fail "CHK-08 $rel: the fault does not name the byte order mark: $(printf '%s\n' "$lines" | head -n 1)"
  fi
}
marked "framework/lessons/topics/$first_topic.md" format
marked framework/lessons/topics.tsv topics
marked framework/lessons/retired.tsv ids
marked hooks/phases.tsv topics
marked tests/generated/lesson-words.txt words

# ---- L-0000 is not an id (CHK-11) ------------------------------------------------------------
root="$(full)" || lessons_done 1
if lessons_copy_clean "$root" ids &&
  lessons_append_entry "$root" "$first_topic" L-0000 should 'When an invented sample is numbered zero'; then
  lessons_run "$root" ids
  rel="$(lessons_topic_rel "$first_topic")"
  lessons_expect_fault ids ids-zero "$rel" "$(lessons_line "$root/$rel" '### L-0000 ')" ||
    fail 'CHK-11: an entry L-0000: want exactly one ids-zero'
  lessons_expect_names L-0000 || fail 'CHK-11: the message does not name L-0000'
else
  fail 'CHK-11: an entry L-0000 could not be set up'
fi
zero_in_retired() {
  # zero_in_retired <label> <statements> <line, or last>
  local root at="$3"
  root="$(full)" || { fail "$1: no copy"; return 1; }
  lessons_copy_clean "$root" ids || { fail "$1: the copy was not clean"; return 1; }
  shape "$root/$RETIRED" "$2" || return 1
  [ "$at" != last ] || at="$(($(wc -l < "$root/$RETIRED")))"
  lessons_run "$root" ids
  lessons_expect_fault ids ids-retired-form "$RETIRED" "$at" || fail "$1: want exactly one ids-retired-form at line $at"
}
zero_in_retired 'CHK-11 the next free id L-0000' \
  'lines = s.read(p).split(b"\n"); lines[0] = b"next\tL-0000"; s.write(p, b"\n".join(lines))' 1
lessons_expect_names L-0000 || fail 'SC2-08 the next free id L-0000: the message does not name L-0000 as the cause'
zero_in_retired 'CHK-11 a retired id L-0000' \
  's.write(p, s.read(p).rstrip(b"\n") + b"\nL-0000\tv0.0.0\tdropped\n")' last
lessons_expect_names L-0000 || fail 'SC2-08 a retired id L-0000: the message does not name L-0000 as the cause'
zero_in_retired 'SC2-08 control, a retired line with two columns' \
  's.write(p, s.read(p).rstrip(b"\n") + b"\nL-0000\tdropped\n")' last
! command grep -q '^FAULT .*L-0000' "$LESSONS_OUT" || fail 'SC2-08 control: a line that has not the form is blamed on L-0000'

# ---- the catalogue changes during a run (CHK-12) ----------------------------------------------
#
# The stand-in loads the real checker into its own process and removes a file or
# the folder when the checker opens a given file. Nothing in the tool is needed.
cat > "$LESSONS_TMP/changes.py" <<'PY'
import importlib.util
import os
import shutil
import sys

sys.dont_write_bytecode = True
me = os.path.realpath(__file__)
spec = importlib.util.spec_from_file_location("checker", open(me + ".real").read())
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)
args = sys.argv[1:]
root = os.path.realpath(args[args.index("--root") + 1])
topics = os.path.join(root, "framework", "lessons", "topics")
kind = open(me + ".kind").read()
done = []


def opening(path, *rest, **more):
    full = os.path.realpath(path) if isinstance(path, str) else ""
    if not done and kind == "file" and os.path.dirname(full) == topics:
        names = sorted(n for n in os.listdir(topics) if n.endswith(".md"))
        os.remove(os.path.join(topics, names[-1]))
        done.append(names[-1])
    if not done and kind == "folder" and full == os.path.join(root, "hooks", "phases.tsv"):
        shutil.rmtree(topics)
        done.append("topics")
    return open(path, *rest, **more)


checker.open = opening
code = checker.main(args)
if not done:
    sys.stderr.write("the stand-in changed nothing\n")
sys.exit(code)
PY
changed_during() {
  # changed_during <kind> -- sets $root, a clean copy, and runs mode topics on
  # it while the stand-in changes it
  root="$(full)" || return 1
  lessons_copy_clean "$root" topics || return 1
  cp "$LESSONS_TMP/changes.py" "$LESSONS_TMP/changes-$1.py" &&
    printf '%s' "$1" > "$LESSONS_TMP/changes-$1.py.kind" &&
    printf '%s' "$LESSONS_CHECK" > "$LESSONS_TMP/changes-$1.py.real" || return 1
  lessons_run_at "$LESSONS_TMP/changes-$1.py" --root "$root" topics
}
if changed_during file; then
  last_topic=""
  for f in "$repo"/framework/lessons/topics/*.md; do last_topic="${f##*/}"; done
  run_shape || fail "CHK-12 a listed file removed before it was read: $WHY"
  lessons_expect_fault topics in-missing "framework/lessons/topics/$last_topic" 0 ||
    fail 'CHK-12 a listed file removed before it was read: want one in-missing'
else
  fail 'CHK-12 a removed file: could not be set up'
fi
if changed_during folder; then
  [ ! -e "$root/framework/lessons/topics" ] || fail 'CHK-12: the stand-in did not remove the folder'
  ! command grep -q 'Traceback' "$LESSONS_ERR" || fail 'CHK-12 the folder removed during the run: a traceback'
  run_shape || fail "CHK-12 the folder removed during the run: $WHY"
  [ "$(lessons_exit_code)" = 1 ] || fail 'CHK-12 the folder removed during the run: does not end with 1'
  lessons_expect_has_fault in-missing framework/lessons/topics 0 ||
    fail 'CHK-12 the folder removed during the run: want in-missing for the folder'
else
  fail 'CHK-12 a removed folder: could not be set up'
fi

# ---- a field over 1,000 characters is a fault of its own, and no pattern sees it (CHK-04) ------
long_entry() {
  # long_entry <unit> <times> <tail> -- a clean copy with one more entry at the
  # end of the first topic: the trigger and the reason of its first entry, and a
  # check of the unit that many times and the tail. Sets long_root, long_rel
  # and long_line.
  long_root="$(full)" || return 1
  lessons_copy_clean "$long_root" hygiene || return 1
  lessons_copy_clean "$long_root" words || return 1
  long_rel="$(lessons_topic_rel "$first_topic")"
  LONG_UNIT="$1" LONG_TIMES="$2" LONG_TAIL="$3" shape "$long_root/$long_rel" 'r = s.regions(s.read(p))[0].split(b"\n")
text = os.environ["LONG_UNIT"] * int(os.environ["LONG_TIMES"]) + os.environ["LONG_TAIL"]
r[1] = b"- Check: " + text.encode()
s.write(p, s.read(p) + b"\n" + b"\n".join(r) + b"\n")' || return 1
  long_line="$(lessons_line "$long_root/$long_rel" '- Check: ' last)"
}
export LONG_UNIT LONG_TIMES LONG_TAIL
long_fault() {
  # long_fault <label> <mode> <code> <length> -- exactly that one fault
  lessons_run "$long_root" "$2"
  lessons_expect_fault "$2" "$3" "$long_rel" "$long_line" || { fail "$1: want exactly one $3"; return 1; }
  lessons_expect_names "$4" 1000 || fail "$1: the message does not name $4 and 1000"
}
if long_entry 'the ' 249 'the.'; then
  for mode in hygiene words; do
    lessons_run "$long_root" "$mode"
    lessons_expect_clean "$mode" || fail "CHK-04 a field of exactly 1000 characters ($mode): not clean"
  done
else
  fail 'CHK-04 1000 characters: could not be set up'
fi
if long_entry 'the ' 250 '.'; then
  long_fault 'CHK-04 a field of 1001 characters, hygiene' hygiene hyg-field-long 1001
  long_fault 'CHK-04 a field of 1001 characters, words' words wrd-field-long 1001
else
  fail 'CHK-04 1001 characters: could not be set up'
fi
root="$(full)" || lessons_done 1
rel="$(lessons_topic_rel "$first_topic")"
if lessons_copy_clean "$root" hygiene &&
  shape "$root/$rel" 'lines = s.read(p).split(b"\n"); lines[1] = b"Question: " + b"a" * 1001; s.write(p, b"\n".join(lines))'; then
  lessons_run "$root" hygiene
  lessons_expect_fault hygiene hyg-field-long "$rel" 2 || fail 'CHK-04 a question of 1001 characters: want one hyg-field-long'
else
  fail 'CHK-04 a long question: could not be set up'
fi

# A line of 200,000 characters. The stand-in only ends a run after 30 seconds,
# so that a slow pattern fails this leg and does not hang the case.
cat > "$LESSONS_TMP/limited.py" <<'PY'
import subprocess
import sys

try:
    done = subprocess.run([sys.executable, "-I", "@REAL@"] + sys.argv[1:], timeout=30)
except subprocess.TimeoutExpired:
    sys.stderr.write("stopped after 30 seconds\n")
    sys.exit(124)
sys.exit(done.returncode)
PY
limited="$LESSONS_TMP/limited-run.py"
LIMITED_REAL="$LESSONS_CHECK" python3 -I -c 'import os, sys
data = open(sys.argv[1]).read().replace("\"@REAL@\"", repr(os.environ["LIMITED_REAL"]))
open(sys.argv[2], "w").write(data)' "$LESSONS_TMP/limited.py" "$limited"
hostile() {
  # hostile <label> <unit> <times> <mode> <code> -- answered in under 10 seconds
  local label="$1" began took
  long_entry "$2" "$3" '' || { fail "$label: could not be set up"; return 1; }
  began=$SECONDS
  lessons_run_at "$limited" --root "$long_root" "$4"
  took=$((SECONDS - began))
  [ "$took" -lt 10 ] || fail "$label: took $took seconds or more, want under 10"
  lessons_expect_fault "$4" "$5" "$long_rel" "$long_line" || fail "$label: want exactly one $5"
}
hostile 'CHK-04 200,000 characters of open quotes, hygiene' '"A ' 66667 hygiene hyg-field-long
hostile 'CHK-04 200,000 digits, hygiene' '1' 200000 hygiene hyg-field-long
hostile 'CHK-04 200,000 characters of open quotes, words' '"A ' 66667 words wrd-field-long

lessons_done "$rc"
