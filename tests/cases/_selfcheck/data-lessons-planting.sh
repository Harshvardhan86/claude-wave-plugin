#!/usr/bin/env bash
# tests/cases/_selfcheck/data-lessons-planting.sh -- the self-check of
# tests/lib/lessons.sh (AC-L174 to AC-L176: N27, N28, N29).
#
# It needs neither the checker nor the catalogue: it builds a small invented
# tree and stand-in checkers, and points the helper at them by setting
# LESSONS_REPO and LESSONS_CHECK after sourcing it.
#
# Every leg runs in a subshell. A leg that must fail passes only when the call
# returns non-zero, records the failure for lessons_done and prints the text of
# the one reason it was built for. This case reports through its own rc, never
# through lessons_done, so a weakened helper cannot hide its own weakness.

set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../../lib/lessons.sh"

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
if [ -n "${WV_CASE_LOG:-}" ]; then
  printf 'RAN %s %s decision=silent\n' "${BASH_SOURCE[0]}" "$name" >> "$WV_CASE_LOG"
fi

rc=0
legs=0
fail() { printf 'ASSERT FAIL: planting: %s\n' "$*" >&2; rc=1; }

# ---- the invented tree -------------------------------------------------------
tree="$(mktemp -d "$WV_RUN_TMP/planting-tree.XXXXXX")"
bare="$(mktemp -d "$WV_RUN_TMP/planting-bare.XXXXXX")"
hollow="$(mktemp -d "$WV_RUN_TMP/planting-hollow.XXXXXX")"
stubs="$(mktemp -d "$WV_RUN_TMP/planting-stubs.XXXXXX")"
wv_on_exit '[ "${WV_KEEP_TMP:-}" = "1" ] || rm -rf "$tree" "$bare" "$hollow" "$stubs"'

mkdir -p "$tree/framework/lessons/topics" "$tree/hooks" "$tree/tests/generated" "$hollow/framework/lessons/topics"
printf '# sample-topic\nalpha line\nbeta line\n' > "$tree/framework/lessons/topics/sample-topic.md"
printf 'next\tL-0002\n' > "$tree/framework/lessons/retired.tsv"
printf 'invented\n' > "$tree/hooks/phases.tsv"
printf 'invented\n' > "$tree/hooks/reasons.tsv"
printf 'alpha\n' > "$tree/tests/generated/lesson-words.txt"

LESSONS_REPO="$tree"
TOPIC=framework/lessons/topics/sample-topic.md

# ---- the stand-in checkers ---------------------------------------------------
# The honest one reads the tree: every line that holds BROKEN is a fault.
cat > "$stubs/honest.py" <<'PY'
import os
import sys

root, mode = sys.argv[2], sys.argv[-1]
folder = os.path.join(root, "framework/lessons/topics")
faults, files = [], 0
for name in sorted(os.listdir(folder)):
    files += 1
    with open(os.path.join(folder, name)) as handle:
        for number, line in enumerate(handle, 1):
            if "BROKEN" in line:
                faults.append("FAULT fmt-weight framework/lessons/topics/%s:%d: broken line" % (name, number))
for one in faults:
    print(one)
print("RESULT %s faults=%d files=%d entries=1" % (mode, len(faults), files))
sys.exit(1 if faults else 0)
PY

# liar <name> <exit> <standard output> [standard error] -- says the same whatever
# the tree holds.
liar() {
  printf '%b' "$3" > "$stubs/$1.out"
  printf '%b' "${4-}" > "$stubs/$1.err"
  cat > "$stubs/$1.py" <<PY
import os
import sys

base = os.path.splitext(os.path.abspath(__file__))[0]
sys.stdout.write(open(base + ".out").read())
sys.stderr.write(open(base + ".err").read())
sys.exit($2)
PY
}

OK='RESULT format faults=0 files=1 entries=1\n'
ONE='RESULT format faults=1 files=1 entries=1\n'
RIGHT="FAULT fmt-weight $TOPIC:2: broken line\n"

liar silent 0 ''
liar no-files 0 'RESULT format faults=0 files=0 entries=1\n'
liar fault-but-zero 0 "$RIGHT$OK"
liar says-zero 1 "$RIGHT$OK"
liar two-lines 1 "$RIGHT$RIGHT$ONE"
liar wrong-code 1 "FAULT fmt-header $TOPIC:2: broken line\n$ONE"
liar wrong-file 1 "FAULT fmt-weight framework/lessons/topics/other-topic.md:2: broken line\n$ONE"
liar wrong-line 1 "FAULT fmt-weight $TOPIC:3: broken line\n$ONE"
liar noisy 1 "$RIGHT$ONE" 'a warning\n'
liar ends-zero 0 "$RIGHT$ONE"
liar right 1 "$RIGHT$ONE"

LESSONS_CHECK="$stubs/honest.py"

# ---- how a leg is judged -----------------------------------------------------
forget() { rm -f "$LESSONS_TMP/failures" "$LESSONS_TMP/passed"; }

# good <label> <function> [args...] -- the call succeeds and records nothing.
good() {
  local label="$1" out r
  shift
  legs=$((legs + 1))
  forget
  out="$( "$@" 2>&1 )"
  r=$?
  [ "$r" = "0" ] || fail "$label: want success, got $r: $out"
  [ ! -s "$LESSONS_TMP/failures" ] || fail "$label: a failure was recorded: $out"
}

# bad <label> <text> <function> [args...] -- the call fails, records it and says
# <text>.
bad() {
  local label="$1" want="$2" out r
  shift 2
  legs=$((legs + 1))
  forget
  out="$( "$@" 2>&1 )"
  r=$?
  [ "$r" != "0" ] || fail "$label: the helper accepted it: $out"
  [ -s "$LESSONS_TMP/failures" ] || fail "$label: no failure was recorded for lessons_done"
  case "$out" in *"$want"*) : ;; *) fail "$label: want the text '$want', got: $out" ;; esac
}

# ---- lessons_expect_clean and lessons_expect_fault ---------------------------
clean_against() {
  LESSONS_CHECK="$stubs/$1.py"
  lessons_run "$tree" format
  lessons_expect_clean format
}
fault_against() {
  LESSONS_CHECK="$stubs/$1.py"
  lessons_run "$tree" format
  lessons_expect_fault format fmt-weight "$TOPIC" 2
}

good 'clean, honest' clean_against honest
bad 'clean, prints nothing' 'leg result:' clean_against silent
bad 'clean, files=0' 'leg counts:' clean_against no-files
bad 'clean, a FAULT line and exit 0' 'leg fault:' clean_against fault-but-zero

good 'fault, right answer' fault_against right
bad 'fault, faults=0' 'leg result:' fault_against says-zero
bad 'fault, two FAULT lines' 'leg fault: want 1 FAULT' fault_against two-lines
bad 'fault, wrong code' 'leg fault: the FAULT line is not' fault_against wrong-code
bad 'fault, wrong file' 'leg fault: the FAULT line is not' fault_against wrong-file
bad 'fault, wrong line' 'leg fault: the FAULT line is not' fault_against wrong-line
bad 'fault, standard error' 'leg stderr:' fault_against noisy
bad 'fault, the right line and exit 0' 'leg exit:' fault_against ends-zero

# ---- lessons_scratch ---------------------------------------------------------
# scratch_from <repository> [path...] -- also fails loudly if a failed call
# printed a path.
scratch_from() {
  local got r
  LESSONS_REPO="$1"
  shift
  got="$(lessons_scratch "$@")"
  r=$?
  if [ "$r" != "0" ] && [ -n "$got" ]; then printf 'a failed lessons_scratch printed %s\n' "$got"; return 0; fi
  [ "$r" != "0" ] || [ -f "$got/$TOPIC" ] || { printf 'the copy lacks %s\n' "$TOPIC"; return 3; }
  return "$r"
}
good 'scratch, honest' scratch_from "$tree"
bad 'scratch, no catalogue folder' 'framework/lessons/topics is missing' scratch_from "$bare"
bad 'scratch, empty catalogue folder' 'holds no .md file' scratch_from "$hollow"
bad 'scratch, a named path that does not exist' 'no such path in the repository: framework/absent' \
  scratch_from "$tree" framework/lessons framework/absent

# ---- lessons_plant -----------------------------------------------------------
# new_copy -- sets ROOT and FILE to a fresh copy; shown -- the same, shown clean.
new_copy() { ROOT="$(lessons_scratch)" && FILE="$ROOT/$TOPIC"; }
shown() { new_copy && lessons_copy_clean "$ROOT" format; }

edit_plant() { lessons_plant "$FILE" <<'PY'
import sys
path = sys.argv[1]
text = open(path).read()
new = text.replace("alpha", "BROKEN", 1)
assert new != text
open(path, "w").write(new)
PY
}
no_match_plant() { lessons_plant "$FILE" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
open(path, "w").write(re.sub("no such words", "BROKEN", text))
PY
}
# changes the file first, so the exit code is the only thing wrong with it
dying_plant() { lessons_plant "$FILE" <<'PY'
import sys
open(sys.argv[1], "a").write("more\n")
sys.exit(1)
PY
}

whole_plant() {
  shown && edit_plant && lessons_run "$ROOT" format &&
    lessons_expect_fault format fmt-weight "$TOPIC" 2
}
unchanged() { shown || return 0; no_match_plant; }
dying() { shown || return 0; dying_plant; }
good 'plant, honest, then the fault is seen' whole_plant
bad 'plant, the program changes nothing' 'not planted: ' unchanged
bad 'plant, the program changes nothing (why)' 'is unchanged' unchanged
bad 'plant, the program exits non-zero' 'exited 1' dying

# ---- a copy that was never shown clean ---------------------------------------
# untouched <function> -- runs it and fails loudly if the copy changed.
untouched() {
  local before after r
  before="$(lessons_tree_state "$ROOT")"
  "$@"
  r=$?
  after="$(lessons_tree_state "$ROOT")"
  [ "$before" = "$after" ] || { printf 'a refused plant changed the copy\n'; return 0; }
  return "$r"
}
unproven() { new_copy || return 0; untouched edit_plant; }
unproven_append() {
  new_copy || return 0
  untouched lessons_append_entry "$ROOT" sample-topic L-0002 should 'When a sample is read'
}
other_copy() {
  local first
  shown || return 0
  first="$ROOT"
  new_copy && [ "$ROOT" != "$first" ] || return 0
  untouched edit_plant
}
dirty() {
  new_copy && lessons_copy_unchecked "$ROOT" && edit_plant || return 0
  lessons_copy_clean "$ROOT" format
}
after_dirty() {
  new_copy && lessons_copy_unchecked "$ROOT" && edit_plant || return 0
  lessons_copy_clean "$ROOT" format && return 0
  untouched edit_plant
}
opted_out() { new_copy && lessons_copy_unchecked "$ROOT" && edit_plant; }
opted_out_other() {
  local first
  new_copy && lessons_copy_unchecked "$ROOT" || return 0
  first="$ROOT"
  new_copy && [ "$ROOT" != "$first" ] || return 0
  untouched edit_plant
}
opt_out_elsewhere() { lessons_copy_unchecked "$bare"; }

bad 'unproven copy' 'was never shown clean' unproven
bad 'unproven copy, lessons_append_entry' 'was never shown clean' unproven_append
bad 'one clean copy does not prove another' 'was never shown clean' other_copy
bad 'a copy that holds another fault' 'copy not clean' dirty
bad 'no plant after copy not clean' 'was never shown clean' after_dirty
good 'the named opt-out' opted_out
bad 'the opt-out is for one copy' 'was never shown clean' opted_out_other
bad 'the opt-out wants a scratch copy' 'not a copy of lessons_scratch' opt_out_elsewhere

# ---- lessons_done ------------------------------------------------------------
# done_leg <label> <want exit> <text or empty> <function>
done_leg() {
  local label="$1" want="$2" text="$3" out r
  legs=$((legs + 1))
  forget
  out="$( "$4" 2>&1 )"
  r=$?
  [ "$r" = "$want" ] || fail "$label: want exit $want, got $r: $out"
  case "$out" in *"$text"*) : ;; *) fail "$label: want the text '$text', got: $out" ;; esac
}
done_clean() { clean_against honest; lessons_done; }
# one assertion passes, so the recorded failure is the only reason left; the
# return value of the failing one is not looked at
done_forgotten() { clean_against honest; fault_against says-zero; lessons_done; }
done_nothing() { lessons_done; }
done_rc() { clean_against honest; lessons_done 1; }
done_leg 'done, honest' 0 '' done_clean
done_leg 'done, a forgotten failure' 1 'failure(s) recorded' done_forgotten
done_leg 'done, nothing asserted' 1 'no assertion passed' done_nothing
done_leg 'done, rc of the case' 1 '' done_rc

forget
# a leg that is skipped or lost must not pass unnoticed
[ "$legs" = "32" ] || fail "want 32 legs, ran $legs"
exit "$rc"
