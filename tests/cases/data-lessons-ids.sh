#!/usr/bin/env bash
# tests/cases/data-lessons-ids.sh -- mode ids of framework/lessons/check.py
# (AC-L11 to AC-L14).
#
# First the real files must be clean, with files and entries above zero; a
# missing or empty catalogue fails there. Then every planted fault runs on a
# fresh copy that is cut down to an invented catalogue:
#
#   first-topic    L-0001 to L-0004, headings on lines 5, 9, 13 and 17
#   second-topic   L-0005 to L-0008, headings on lines 5, 9, 13 and 17
#   retired.tsv    the line with the next free id, L-0009, and nothing else
#   guidance       every file holds a title, an empty line and one plain line
#
# The row and rule tables are the real ones. The copy is checked clean before
# the plant, the plant proves that it changed its file, and the run must give
# exactly the FAULT lines named. The message of a failed expectation starts with
# the number of the planted fault.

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
LABEL=setup
ROOT=""
TOPICS=""
RETIRED=""
RETIRED_REL=framework/lessons/retired.tsv
fail() { printf 'planted fault %s: %s\n' "$LABEL" "$*" >&2; rc=1; }

# ---- step 1: the real files ------------------------------------------------
lessons_real_clean ids || {
  printf 'data-lessons-ids: the run on the real files is not clean (step 1)\n' >&2
  lessons_done 1
}

# ---- the invented catalogue --------------------------------------------------
SMALL_PY="$(cat <<'PY'
import glob, os, shutil, sys
root = sys.argv[1]
lessons = os.path.join(root, "framework", "lessons")
topics = os.path.join(lessons, "topics")
shutil.rmtree(topics)
os.mkdir(topics)

def put(path, text):
    with open(path, "wb") as handle:
        handle.write(text.encode("ascii"))

SEARCH = 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.'
words = ["one", "two", "three", "four", "five", "six", "seven", "eight"]
for name, first in (("first-topic", 0), ("second-topic", 4)):
    entries = ["### L-%04d should When sample %s is read\n- Check: Read the result before the next step.\n"
               "- Why: An unread result can hide a failure." % (n + 1, words[n]) for n in range(first, first + 4)]
    put(os.path.join(topics, name + ".md"),
        "# %s\nQuestion: Does the work touch a sample?\n%s\n\n%s\n" % (name, SEARCH, "\n\n".join(entries)))
put(os.path.join(lessons, "retired.tsv"), "next\tL-0009\n")
guidance = []
for pattern in ("skills/*/SKILL.md", "commands/*.md", "framework/SKILL.md", "framework/references/*.md",
                "README.md", "CONTRIBUTING.md"):
    found = glob.glob(os.path.join(root, pattern))
    assert found, "no guidance file for " + pattern
    guidance += found
for path in guidance:
    put(path, "# Sample\n\nPlain text.\n")
PY
)"

# fresh <label> -- a new clean copy holding the invented catalogue.
fresh() {
  LABEL="$1"
  ROOT="$(lessons_scratch framework/lessons hooks/phases.tsv hooks/reasons.tsv "${LESSONS_GUIDANCE[@]:-}")" ||
    { fail "no scratch copy"; return 1; }
  TOPICS="$ROOT/framework/lessons/topics"
  RETIRED="$ROOT/$RETIRED_REL"
  # the catalogue is invented before the copy can be shown clean
  lessons_copy_unchecked "$ROOT" || { fail "the copy cannot be planted"; return 1; }
  lessons_plant "$ROOT" <<<"$SMALL_PY" || { fail "the invented catalogue was not written"; return 1; }
  lessons_copy_clean "$ROOT" ids || { fail "the copy is not clean before the plant"; return 1; }
}

gone() { lessons_delete_entry "$ROOT" "$1" || { fail "could not delete $1"; return 1; }; }
retire() { lessons_retire "$ROOT" "$1" "$2" || { fail "could not retire $1"; return 1; }; }
add() {
  # add <topic> <id> <words for the trigger>
  lessons_append_entry "$ROOT" "$1" "$2" should "When $3" || { fail "could not add $2"; return 1; }
}

# tail_line <file> <text> -- add one line at the end.
tail_line() {
  WV_TEXT="$2" lessons_plant "$1" <<'PY' || { fail "the line was not added to $1"; return 1; }
import codecs, os, sys
text = codecs.decode(os.environ["WV_TEXT"], "unicode_escape")
with open(sys.argv[1], "ab") as handle:
    handle.write((text + "\n").encode("ascii"))
PY
}

# first_line <text> -- replace line 1 of retired.tsv.
first_line() {
  WV_TEXT="$1" lessons_plant "$RETIRED" <<'PY' || { fail "line 1 was not replaced"; return 1; }
import codecs, os, sys
path = sys.argv[1]
lines = open(path, "rb").read().split(b"\n")
lines[0] = codecs.decode(os.environ["WV_TEXT"], "unicode_escape").encode("ascii")
open(path, "wb").write(b"\n".join(lines))
PY
}

# expect <code> <file> <line> [words the message names...]
expect() {
  local code="$1" file="$2" line="$3"
  shift 3
  lessons_run "$ROOT" ids
  lessons_expect_fault ids "$code" "$file" "$line" ||
    { fail "want exactly one $code at $file line $line"; return 1; }
  [ "$#" -eq 0 ] || lessons_expect_names "$@" || fail "$code must name: $*"
}

passes() {
  lessons_run "$ROOT" ids
  lessons_expect_clean ids || fail "$1"
}

SECOND="$(lessons_topic_rel second-topic)"

# The first row code and the first rule id of the real tables.
column_value() {
  awk -F'\t' -v col="$2" '
    /^#/ || /^$/ { next }
    !at { for (i = 1; i <= NF; i++) if ($i == col) at = i; next }
    { print $at; exit }
  ' "$1"
}
ROW_CODE="$(column_value "$(lessons_repo)/hooks/phases.tsv" code)"
RULE_ID="$(column_value "$(lessons_repo)/hooks/reasons.tsv" rule_id)"
LABEL=setup
[ -n "$ROW_CODE" ] && [ -n "$RULE_ID" ] || fail "no row code or rule id found in the real tables"

# ---- AC-L11: no number is lost, none is at or above the next free id -----------
fault_lost() {
  fresh 14 && gone L-0002 && expect ids-lost "$RETIRED_REL" 1 L-0002
  fresh 15 && gone L-0008 && expect ids-lost "$RETIRED_REL" 1 L-0008
  fresh N42 && gone L-0001 && expect ids-lost "$RETIRED_REL" 1 L-0001
  # three numbers in one run, across both topics: one fault, first and last named
  fresh R1 && gone L-0003 && gone L-0004 && gone L-0005 &&
    expect ids-lost "$RETIRED_REL" 1 L-0003 L-0005
  # two numbers that do not stand side by side: two faults and no more
  fresh N43 && gone L-0002 && gone L-0006 && {
    lessons_run "$ROOT" ids
    { lessons_expect_faults ids 2 ids-lost && lessons_expect_has_fault ids-lost "$RETIRED_REL" 1 &&
      lessons_expect_names L-0002 L-0006; } || fail "want two ids-lost faults, naming L-0002 and L-0006"
  }
}

fault_next() {
  fresh 17 && add second-topic L-0009 'a new sample is read' &&
    expect ids-not-below-next "$SECOND" 21 L-0009
  fresh A1 && add second-topic L-0012 'a new sample is read' &&
    expect ids-not-below-next "$SECOND" 21 L-0012 L-0009
  fresh A2 && retire L-0009 dropped && expect ids-not-below-next "$RETIRED_REL" 2 L-0009
}

# ---- AC-L12: one place for one id ---------------------------------------------
fault_twice() {
  fresh 16 && add second-topic L-0002 'another sample is read' &&
    expect ids-twice "$SECOND" 21 L-0002 first-topic
  fresh 16b && add second-topic L-0006 'another sample is read' &&
    expect ids-twice "$SECOND" 21 L-0006
  fresh 18 && retire L-0002 dropped && expect ids-live-and-retired "$RETIRED_REL" 2 L-0002
  fresh C7 && gone L-0002 && retire L-0002 dropped && retire L-0002 dropped &&
    expect ids-retired-twice "$RETIRED_REL" 3 L-0002
}

# ---- AC-L13: the form of retired.tsv and what a line leads to -----------------
fault_form() {
  fresh C8 && first_line 'nxt\tL-0009' && expect ids-retired-form "$RETIRED_REL" 1
  fresh A3 && first_line 'next\tL-9' && expect ids-retired-form "$RETIRED_REL" 1
  # with a wrong line 1 the two tests that need the next free id are not made
  fresh A4 && first_line 'nxt\tL-0009' && gone L-0008 && expect ids-retired-form "$RETIRED_REL" 1
  fresh A5 && tail_line "$RETIRED" 'note\tr1\tdropped' && expect ids-retired-form "$RETIRED_REL" 2
  fresh A6 && tail_line "$RETIRED" 'L-0002\tr1' && expect ids-retired-form "$RETIRED_REL" 2
  fresh A7 && tail_line "$RETIRED" 'L-0002\tr1\t' && expect ids-retired-form "$RETIRED_REL" 2
  fresh C9 && gone L-0002 && retire L-0002 gone && expect ids-became-form "$RETIRED_REL" 2 gone
  fresh A8 && gone L-0002 && retire L-0002 'row:' && expect ids-became-form "$RETIRED_REL" 2
}

# target <label> <code> <became> <word the message names>
target() {
  fresh "$1" && gone L-0002 && retire L-0002 "$3" && expect "$2" "$RETIRED_REL" 2 "$4"
}

fault_targets() {
  target 19 ids-became-rule rule:W-NO-SUCH-RULE W-NO-SUCH-RULE
  target 20 ids-became-row row:ZZZ ZZZ
  target 21 ids-became-lesson lesson:L-0099 L-0099
  target 22 ids-became-text text:docs/no-such-file.md docs/no-such-file.md
  # an absolute path, a path with .. and a folder, each of which exists
  fresh A9 && gone L-0002 && retire L-0002 "text:$ROOT/README.md" && expect ids-became-text "$RETIRED_REL" 2
  target A10 ids-became-text text:framework/../README.md framework/../README.md
  target A11 ids-became-text text:framework framework
}

fault_circle() {
  # The higher id is retired first, so the line of the lowest id is line 3.
  fresh 23 && gone L-0002 && gone L-0005 && retire L-0005 lesson:L-0002 && retire L-0002 lesson:L-0005 && {
    expect ids-became-circle "$RETIRED_REL" 3 L-0002 L-0005 &&
      { lessons_stdout | command grep -q '^FAULT ids-became-circle .*L-0002.*L-0005' ||
        fail "the ids of the circle must be named in order, L-0002 first"; }
  }
  # a lesson retired to itself
  fresh 23b && gone L-0002 && retire L-0002 lesson:L-0002 &&
    expect ids-became-circle "$RETIRED_REL" 2 L-0002
  # a ring of three; along the targets it is L-0002, L-0005, L-0003, and the
  # lowest id is retired last, on line 4
  fresh 23c && gone L-0002 && gone L-0003 && gone L-0005 && retire L-0005 lesson:L-0003 &&
    retire L-0003 lesson:L-0002 && retire L-0002 lesson:L-0005 && {
    expect ids-became-circle "$RETIRED_REL" 4 L-0002 L-0003 L-0005 &&
      { lessons_stdout | command grep -q '^FAULT ids-became-circle .*L-0002.*L-0005.*L-0003' ||
        fail "the ids of the ring must be named along the targets, L-0002 first"; }
  }
}

# ---- AC-L14: the ids named in guidance ----------------------------------------
fault_guidance() {
  local spec label pattern path
  local -a kinds=(
    "24 README.md"
    "24b skills/*/SKILL.md"
    "24c commands/*.md"
    "24d framework/SKILL.md"
    "24e framework/references/*.md"
    "24f CONTRIBUTING.md"
  )
  for spec in "${kinds[@]}"; do
    label="${spec%% *}"
    pattern="${spec#* }"
    fresh "$label" || continue
    path="$(cd "$ROOT" && compgen -G "$pattern" | LC_ALL=C sort | head -n 1)"
    [ -n "$path" ] || { fail "no guidance file for $pattern"; continue; }
    tail_line "$ROOT/$path" 'See L-9999 for it.' && expect ids-guidance-unknown "$path" 4 L-9999
  done
}

# ---- what must pass ------------------------------------------------------------
must_pass() {
  # fresh itself asserts: no retired id, the first and the highest id live, and
  # guidance that names no id.
  fresh pass-base || return 0

  # one retired id for each target, a chain of two that ends in dropped, the
  # first and the highest id retired; L-0002 stays live
  fresh pass-retired &&
    gone L-0001 && retire L-0001 lesson:L-0002 &&
    gone L-0003 && retire L-0003 lesson:L-0004 &&
    gone L-0004 && retire L-0004 dropped &&
    gone L-0005 && retire L-0005 "row:$ROW_CODE" &&
    gone L-0006 && retire L-0006 "rule:$RULE_ID" &&
    gone L-0007 && retire L-0007 text:framework/SKILL.md &&
    gone L-0008 && retire L-0008 dropped &&
    passes "every retired id leads to a lesson, a row, a rule, a file or dropped"

  fresh pass-order && lessons_plant "$TOPICS/first-topic.md" <<'PY' &&
import re, sys
path = sys.argv[1]
data = open(path, "rb").read()
head, body = data.split(b"\n\n", 1)
regions = body.rstrip(b"\n").split(b"\n\n")
assert len(regions) == 4
open(path, "wb").write(head + b"\n\n" + b"\n\n".join(reversed(regions)) + b"\n")
PY
    passes "entries in another order inside a file must pass"

  fresh pass-moved && gone L-0002 && add second-topic L-0002 'sample two is read' &&
    passes "an entry moved to another topic must pass"

  fresh pass-guidance && gone L-0002 && retire L-0002 dropped &&
    tail_line "$ROOT/README.md" 'See L-0001, then L-0002.' &&
    tail_line "$ROOT/README.md" 'Write L-<id>, not L-12345, XL-9999 or L-9999-x.' &&
    passes "a live id, a retired id and words that are no ids must pass in guidance"
}

fault_lost
fault_next
fault_twice
fault_form
fault_targets
fault_circle
fault_guidance
must_pass

lessons_done "$rc"
