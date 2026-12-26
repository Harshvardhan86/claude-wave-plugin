#!/usr/bin/env bash
# tests/cases/data-lessons-words.sh -- the mode words of
# framework/lessons/check.py: the words of the catalogue are exactly the words of
# tests/generated/lesson-words.txt, and words --write brings that list up to date
# without touching anything else.
#
# Order: the real files; planted faults on copies of the real files; a small
# invented catalogue for the word rules; words --write, only ever on that small
# catalogue. words --write is never run on the repository.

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
fail() { printf 'ASSERT FAIL: words: %s\n' "$*" >&2; rc=1; }

LIST=tests/generated/lesson-words.txt

# ---- step 1: the real files ------------------------------------------------
lessons_real_clean words || { fail 'step 1: the run on the real files is not clean'; lessons_done 1; }

# ---- plants -----------------------------------------------------------------

add_to_check() {
  # add_to_check <file> <line> <sentence|inside> <word>
  # sentence: the word becomes a new last sentence. inside: it stands before the
  # closing mark, so it is not the first word of a sentence.
  LP_LINE="$2" LP_HOW="$3" LP_WORD="$4" lessons_plant "$1" <<'PY'
import os, re, sys
path = sys.argv[1]
lines = open(path, "rb").read().split(b"\n")
at = int(os.environ["LP_LINE"]) - 1
word = os.environ["LP_WORD"].encode()
line = lines[at]
assert line.startswith(b"- Check: ")
if os.environ["LP_HOW"] == "sentence":
    if not re.search(rb"[.?!][\"')\]]*$", line):
        line += b"."
    line += b" " + word + b"."
elif line[-1:] in (b".", b"?", b"!"):
    line = line[:-1] + b" " + word + line[-1:]
else:
    line += b" " + word
lines[at] = line
open(path, "wb").write(b"\n".join(lines))
PY
}

edit_list() {
  # edit_list <root> <append|remove|swap|double|blank|nonewline|empty> [word]
  LP_OP="$2" LP_WORD="${3:-}" lessons_plant "$1/$LIST" <<'PY'
import os, sys
path = sys.argv[1]
data = open(path, "rb").read()
assert data.endswith(b"\n")
words = data[:-1].split(b"\n")
assert len(words) >= 2
op = os.environ["LP_OP"]
word = os.environ["LP_WORD"].encode()
end = b"\n"
if op == "append":
    words.append(word)
elif op == "remove":
    words.remove(word)
elif op == "swap":
    words[0], words[1] = words[1], words[0]
elif op == "double":
    words.insert(1, words[0])
elif op == "blank":
    words.insert(1, b"")
elif op == "nonewline":
    end = b""
elif op == "empty":
    words, end = [], b""
else:
    raise SystemExit("unknown edit " + op)
open(path, "wb").write(b"\n".join(words) + end)
PY
}

change_text() {
  # change_text <file> <line> <old> <new> -- <old> stands once in that line
  LP_LINE="$2" LP_OLD="$3" LP_NEW="$4" lessons_plant "$1" <<'PY'
import os, sys
path = sys.argv[1]
lines = open(path, "rb").read().split(b"\n")
at = int(os.environ["LP_LINE"]) - 1
old = os.environ["LP_OLD"].encode()
assert lines[at].count(old) == 1
lines[at] = lines[at].replace(old, os.environ["LP_NEW"].encode())
open(path, "wb").write(b"\n".join(lines))
PY
}

remove_path() {
  # remove_path <file or folder of a scratch copy>
  lessons_plant "$1" <<'PY'
import os, shutil, sys
path = sys.argv[1]
if os.path.isdir(path):
    shutil.rmtree(path)
else:
    os.remove(path)
PY
}

# ---- faults on copies of the real files -------------------------------------

FRESH=""
TOPIC=""
FILE=""
REL=""
LINE=""
ID=""

fresh_real() {
  # fresh_real [at least n entries] -- a clean copy and a topic picked by position
  FRESH="$(lessons_scratch)" || return 1
  lessons_copy_clean "$FRESH" words || return 1
  TOPIC="$(lessons_first_topic_with_entries "$FRESH" "${1:-1}")" || return 1
  FILE="$(lessons_topic_path "$FRESH" "$TOPIC")"
  REL="$(lessons_topic_rel "$TOPIC")"
  LINE="$(lessons_line "$FILE" '- Check: ')" || return 1
  ID="$(lessons_id_at "$FRESH" "$TOPIC" 1)" || return 1
}

# 39: an invented name at the start of a sentence; named in lower case
if fresh_real && add_to_check "$FILE" "$LINE" sentence Quorvyn; then
  lessons_run "$FRESH" words
  lessons_expect_fault words wrd-new "$REL" "$LINE" || fail 'fault 39: an invented name is not one wrd-new at its place'
  lessons_expect_names quorvyn "$ID" || fail 'fault 39: the message does not name the word in lower case and its entry'
else
  fail 'fault 39: could not be planted'
fi

# 40: an invented lower-case tool name inside a sentence
if fresh_real && add_to_check "$FILE" "$LINE" inside zorbuild; then
  lessons_run "$FRESH" words
  lessons_expect_fault words wrd-new "$REL" "$LINE" || fail 'fault 40: an invented tool name is not one wrd-new at its place'
  lessons_expect_names zorbuild "$ID" || fail 'fault 40: the message does not name the word and its entry'
else
  fail 'fault 40: could not be planted'
fi

# E1: a new word used twice is one fault, at its first place
if fresh_real 2 && last="$(lessons_line "$FILE" '- Check: ' last)" \
    && add_to_check "$FILE" "$LINE" inside zorbuild && add_to_check "$FILE" "$last" inside zorbuild; then
  lessons_run "$FRESH" words
  lessons_expect_fault words wrd-new "$REL" "$LINE" || fail 'fault E1: a new word used twice is not one fault at its first place'
else
  fail 'fault E1: could not be planted'
fi

# 41: a listed word that nobody uses, as the last line
if fresh_real; then
  count="$(wc -l < "$FRESH/$LIST")"
  if edit_list "$FRESH" append zzzzword; then
    lessons_run "$FRESH" words
    lessons_expect_fault words wrd-unused "$LIST" "$((count + 1))" || fail 'fault 41: an unused listed word is not one wrd-unused at its line'
    lessons_expect_names zzzzword || fail 'fault 41: the message does not name the word'
  else
    fail 'fault 41: could not be planted'
  fi
else
  fail 'fault 41: no clean copy'
fi

# C10, N45 and the other two properties of the form of the list
list_form() {
  # list_form <number> <edit> <line or nothing> <what is wrong>
  if fresh_real && edit_list "$FRESH" "$2"; then
    lessons_run "$FRESH" words
    lessons_expect_fault words wrd-list-form "$LIST" "$3" || fail "fault $1: $4 is not one wrd-list-form at the first wrong line"
  else
    fail "fault $1: could not be planted"
  fi
}
list_form C10 swap 2 'two words in the wrong order'
list_form N45 double 2 'a word listed twice'
list_form E2 blank 2 'an empty line in the list'
list_form E3 nonewline '' 'a list without its last newline'

# E4: a list of 0 bytes gives one wrd-new for each word and never passes
if fresh_real; then
  count="$(wc -l < "$FRESH/$LIST")"
  if [ "$count" -gt 0 ] && edit_list "$FRESH" empty; then
    lessons_run "$FRESH" words
    lessons_expect_faults words "$count" wrd-new || fail "fault E4: an empty list does not give one wrd-new for each of the $count words"
  else
    fail 'fault E4: could not be planted'
  fi
else
  fail 'fault E4: no clean copy'
fi

# E5: a list that is missing is an input fault
if fresh_real && remove_path "$FRESH/$LIST"; then
  lessons_run "$FRESH" words
  lessons_expect_fault words in-missing "$LIST" 0 || fail 'fault E5: a missing list is not one in-missing'
  [ "$(lessons_result_field files) $(lessons_result_field entries)" = '0 0' ] || fail 'fault E5: an input fault must report files=0 entries=0'
else
  fail 'fault E5: could not be planted'
fi

# ---- a small invented catalogue: the word rules -----------------------------
#
# alpha is a phase topic with four entries, whose checks are the four sample
# texts of the word rules. beta has no entry, and its question counts. The list
# is written here by hand; this case never generates the list it judges.

HAND=""
ALPHA=framework/lessons/topics/alpha.md
BETA=framework/lessons/topics/beta.md

hand_new() {
  HAND="$(mktemp -d "$LESSONS_TMP/hand.XXXXXX")" || return 1
  mkdir -p "$HAND/framework/lessons/topics" "$HAND/tests/generated" || return 1
  cat > "$HAND/$ALPHA" <<'EOF'
# alpha
Question: none; phase topic of TDE-RED
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

### L-0001 should When zorvex keeps it
- Check: Zorvex keeps it. Quillon does.
- Why: Wexlet does.

### L-0002 should Before quillon does it
- Check: See "It is. Brimstar" and zorvextool.
- Why: It does.

### L-0003 should After it keeps calls
- Check: API calls use UTC.
- Why: It does.

### L-0004 should If zorvex does it
- Check: Re-run it on/off with 2.5 or v2, it's x_y.
- Why: It does.
EOF
  cat > "$HAND/$BETA" <<'EOF'
# beta
Question: Is vellum kept on quillon?
Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.

No entries yet.
EOF
  cat > "$HAND/$LIST" <<'EOF'
It
UTC
after
and
api
before
brimstar
calls
does
if
is
it
it's
keeps
kept
off
on
or
quillon
re
run
see
use
v2
vellum
wexlet
when
with
x
y
zorvex
zorvextool
EOF
}

# must pass: the four sample texts with exactly these words, and the question of
# a topic without entries
if hand_new; then
  lessons_run "$HAND" words
  lessons_expect_clean words || fail 'must-pass 1: the hand-written list of the four sample texts and the question is refused'
  [ "$(lessons_result_field files) $(lessons_result_field entries)" = '2 4' ] || fail 'must-pass 1: want files=2 entries=4'
else
  fail 'must-pass 1: the small catalogue could not be built'
fi

# E6: the question of a topic without entries is read
if hand_new && lessons_copy_clean "$HAND" words && change_text "$HAND/$BETA" 2 'on quillon' 'on marblet quillon'; then
  lessons_run "$HAND" words
  lessons_expect_fault words wrd-new "$BETA" 2 || fail 'fault E6: a new word in a question is not one wrd-new at line 2'
  lessons_expect_names marblet question || fail 'fault E6: the message does not name the word and the entry question'
else
  fail 'fault E6: could not be planted'
fi

# must pass: a full topic of 60 entries, whose last entry is read
full_topic() {
  local i check
  {
    printf '# gamma\n'
    printf 'Question: none; phase topic of TDE-GREEN\n'
    printf 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.\n'
    for i in $(seq 1 60); do
      check='Quillon does it.'
      [ "$i" = 60 ] && check='Quillon does mirelight.'
      printf '\n### L-%04d should When zorvex keeps it\n- Check: %s\n- Why: It does.\n' "$((i + 4))" "$check"
    done
  } > "$HAND/framework/lessons/topics/gamma.md"
  printf 'mirelight\n' >> "$HAND/$LIST"
  LC_ALL=C sort -o "$HAND/$LIST" "$HAND/$LIST"
}
if hand_new && full_topic; then
  lessons_run "$HAND" words
  lessons_expect_clean words || fail 'must-pass 2: a full topic whose words are all listed is refused'
  [ "$(lessons_result_field files) $(lessons_result_field entries)" = '3 64' ] || fail 'must-pass 2: want files=3 entries=64'
  # E7: a new word in the last entry of the full topic
  gamma="$HAND/framework/lessons/topics/gamma.md"
  if last="$(lessons_line "$gamma" '- Check: ' last)" && add_to_check "$gamma" "$last" inside zorbuild; then
    lessons_run "$HAND" words
    lessons_expect_fault words wrd-new framework/lessons/topics/gamma.md "$last" || fail 'fault E7: a new word in the 60th entry is not found'
  else
    fail 'fault E7: could not be planted'
  fi
else
  fail 'must-pass 2: the full topic could not be built'
fi

# ---- words --write ----------------------------------------------------------

EXPECT_NEW="$LESSONS_TMP/expect-new"
EXPECT_LIST="$LESSONS_TMP/expect-list"

cat > "$EXPECT_NEW" <<'EOF'
NEW It framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
NEW UTC framework/lessons/topics/alpha.md:14: L-0003: API calls use UTC.
NEW after framework/lessons/topics/alpha.md:13: L-0003: After it keeps calls
NEW and framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
NEW api framework/lessons/topics/alpha.md:14: L-0003: API calls use UTC.
NEW before framework/lessons/topics/alpha.md:9: L-0002: Before quillon does it
NEW brimstar framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
NEW calls framework/lessons/topics/alpha.md:13: L-0003: After it keeps calls
NEW does framework/lessons/topics/alpha.md:6: L-0001: Zorvex keeps it. Quillon does.
NEW if framework/lessons/topics/alpha.md:17: L-0004: If zorvex does it
NEW is framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
NEW it framework/lessons/topics/alpha.md:5: L-0001: When zorvex keeps it
NEW it's framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW keeps framework/lessons/topics/alpha.md:5: L-0001: When zorvex keeps it
NEW kept framework/lessons/topics/beta.md:2: question: Is vellum kept on quillon?
NEW off framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW on framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW or framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW quillon framework/lessons/topics/alpha.md:6: L-0001: Zorvex keeps it. Quillon does.
NEW re framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW run framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW see framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
NEW use framework/lessons/topics/alpha.md:14: L-0003: API calls use UTC.
NEW v2 framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW vellum framework/lessons/topics/beta.md:2: question: Is vellum kept on quillon?
NEW wexlet framework/lessons/topics/alpha.md:7: L-0001: Wexlet does.
NEW when framework/lessons/topics/alpha.md:5: L-0001: When zorvex keeps it
NEW with framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW x framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW y framework/lessons/topics/alpha.md:18: L-0004: Re-run it on/off with 2.5 or v2, it's x_y.
NEW zorvex framework/lessons/topics/alpha.md:5: L-0001: When zorvex keeps it
NEW zorvextool framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.
EOF
hand_new && cp "$HAND/$LIST" "$EXPECT_LIST" || fail 'words --write: the expected list could not be kept'

others() {
  # others <root> -- names and checksums of everything but the list itself; the
  # two folders above the list may be created, a file left in them is listed
  (
    cd "$1" || exit 1
    find . ! -path "./$LIST" ! -path ./tests ! -path ./tests/generated | LC_ALL=C sort
    find . -type f ! -path "./$LIST" -exec sha256sum {} + | LC_ALL=C sort
  )
}

list_stamp() { stat -c '%y %s %i' "$1/$LIST" && sha256sum < "$1/$LIST"; }

change_lines() { command grep -E '^(NEW|GONE) ' "$LESSONS_OUT"; }

last_is_clean_result() {
  local re='^RESULT words faults=0 files=2 entries=4$'
  [[ "$(tail -n 1 "$LESSONS_OUT")" =~ $re ]]
}

WHY=""
write_holds() {
  # write_holds <checker> <root without a list> -- 0 when the first run writes
  # the list and prints every new word, and the second run changes nothing.
  # It records no failure itself, so a stand-in can be judged with it too.
  local script="$1" root="$2" before stamp
  WHY=""
  before="$(others "$root")"
  lessons_run_at "$script" --root "$root" words --write
  [ "$(lessons_exit_code)" = 0 ] || { WHY='the first run does not end with 0'; return 1; }
  [ ! -s "$LESSONS_ERR" ] || { WHY='the first run writes to standard error'; return 1; }
  last_is_clean_result || { WHY='the first run has no clean RESULT line'; return 1; }
  [ "$(change_lines)" = "$(cat "$EXPECT_NEW")" ] || { WHY='the NEW lines are not the new words with their entries'; return 1; }
  cmp -s "$root/$LIST" "$EXPECT_LIST" || { WHY='the written list differs from the expected list'; return 1; }
  [ "$(others "$root")" = "$before" ] || { WHY='another file changed, appeared or was left behind'; return 1; }
  touch -t 200001010000 "$root/$LIST"
  stamp="$(list_stamp "$root")"
  lessons_run_at "$script" --root "$root" words --write
  [ "$(lessons_exit_code)" = 0 ] || { WHY='the second run does not end with 0'; return 1; }
  last_is_clean_result || { WHY='the second run has no clean RESULT line'; return 1; }
  [ -z "$(change_lines)" ] || { WHY='the second run prints NEW or GONE lines'; return 1; }
  [ "$(list_stamp "$root")" = "$stamp" ] || { WHY='an up-to-date list was rewritten'; return 1; }
  [ "$(others "$root")" = "$before" ] || { WHY='the second run changed another file'; return 1; }
  return 0
}

# W1: the list is missing
if hand_new && lessons_copy_clean "$HAND" words && remove_path "$HAND/$LIST"; then
  write_holds "$LESSONS_CHECK" "$HAND" || fail "write W1 (list missing): $WHY"
else
  fail 'write W1: could not be set up'
fi

# W2: the folder of the list is missing
if hand_new && lessons_copy_clean "$HAND" words && remove_path "$HAND/tests"; then
  write_holds "$LESSONS_CHECK" "$HAND" || fail "write W2 (folder missing): $WHY"
else
  fail 'write W2: could not be set up'
fi

stale() {
  # stale <label> <expected NEW or GONE line> -- words --write on the stale list
  # of $HAND prints that line only and restores the list
  local before
  before="$(others "$HAND")"
  lessons_run "$HAND" words --write
  [ "$(lessons_exit_code)" = 0 ] || fail "write $1: does not end with 0"
  last_is_clean_result || fail "write $1: no clean RESULT line"
  [ "$(change_lines)" = "$2" ] || fail "write $1: want exactly the line: $2"
  cmp -s "$HAND/$LIST" "$EXPECT_LIST" || fail "write $1: the list was not brought up to date"
  [ "$(others "$HAND")" = "$before" ] || fail "write $1: another file changed, appeared or was left behind"
}

# W3: one word too few
if hand_new && lessons_copy_clean "$HAND" words && edit_list "$HAND" remove brimstar; then
  stale 'W3 (one word too few)' 'NEW brimstar framework/lessons/topics/alpha.md:10: L-0002: See "It is. Brimstar" and zorvextool.'
else
  fail 'write W3: could not be set up'
fi

# W4: one word too many
if hand_new && lessons_copy_clean "$HAND" words && edit_list "$HAND" append zzzzword; then
  stale 'W4 (one word too many)' 'GONE zzzzword'
else
  fail 'write W4: could not be set up'
fi

# W5: after an input fault nothing is written
if hand_new && lessons_copy_clean "$HAND" words && edit_list "$HAND" remove brimstar && remove_path "$HAND/$ALPHA" && remove_path "$HAND/$BETA"; then
  touch -t 200001010000 "$HAND/$LIST"
  stamp="$(list_stamp "$HAND")"
  lessons_run "$HAND" words --write
  lessons_expect_fault words in-no-topics || fail 'write W5: a topics folder without files is not one in-no-topics'
  [ "$(list_stamp "$HAND")" = "$stamp" ] || fail 'write W5: the old list changed after an input fault'
else
  fail 'write W5: could not be set up'
fi

# W6: without --write nothing is written, also when the list is stale
if hand_new && lessons_copy_clean "$HAND" words && edit_list "$HAND" remove brimstar; then
  touch -t 200001010000 "$HAND/$LIST"
  stamp="$(list_stamp "$HAND")"
  before="$(others "$HAND")"
  lessons_run "$HAND" words
  lessons_expect_fault words wrd-new "$ALPHA" 10 || fail 'write W6: a stale list is not one wrd-new'
  [ "$(list_stamp "$HAND")" = "$stamp" ] && [ "$(others "$HAND")" = "$before" ] || fail 'write W6: a run without --write changed a file'
else
  fail 'write W6: could not be set up'
fi

# ---- a field over the limit: nothing is called unused, nothing is rewritten ---
#
# mirelight stands only in the over-long check of line 6 and is listed.
long_only() {
  local filler
  filler="$(printf 'and %.0s' {1..260})"
  hand_new && lessons_copy_clean "$HAND" words &&
    change_text "$HAND/$ALPHA" 6 'Quillon does.' "Quillon does mirelight $filler." &&
    lessons_plant "$HAND/$LIST" <<'PY'
import sys
path = sys.argv[1]
words = open(path, "rb").read().split()
open(path, "wb").write(b"".join(w + b"\n" for w in sorted(words + [b"mirelight"])))
PY
}
if long_only; then
  lessons_run "$HAND" words
  lessons_expect_fault words wrd-field-long "$ALPHA" 6 ||
    fail 'SC2-03: a word that stands only in an over-long field: want the one fault wrd-field-long'
else
  fail 'SC2-03: could not be set up'
fi
if long_only && edit_list "$HAND" remove brimstar; then
  stamp="$(list_stamp "$HAND")"
  lessons_run "$HAND" words --write
  lessons_expect_has_fault wrd-field-long "$ALPHA" 6 || fail 'write, an over-long field: want wrd-field-long'
  [ "$(lessons_exit_code)" = 1 ] || fail 'write, an over-long field: does not end with 1'
  [ "$(list_stamp "$HAND")" = "$stamp" ] || fail 'write, an over-long field: the word list was rewritten without the words of that field'
  ! command grep -q '^GONE ' "$LESSONS_OUT" || fail 'write, an over-long field: a word of that field is printed as GONE'
else
  fail 'write, an over-long field: could not be set up'
fi

# ---- a byte order mark before the first listed word ---------------------------
marked_list() {
  hand_new && lessons_copy_clean "$HAND" words && lessons_plant "$HAND/$LIST" <<'PY'
import sys
path = sys.argv[1]
data = open(path, "rb").read()
open(path, "wb").write(b"\xef\xbb\xbf" + data)
PY
}
if marked_list; then
  lessons_run "$HAND" words
  lessons_expect_fault words wrd-list-form "$LIST" 1 || fail 'SC2-04: a mark before the first listed word: want the one fault wrd-list-form'
  stale 'SC2-04 (a byte order mark, no new word)' ''
else
  fail 'SC2-04: could not be set up'
fi

# ---- a list that is a link stays one ------------------------------------------
if hand_new && lessons_copy_clean "$HAND" words && edit_list "$HAND" remove brimstar &&
  mv "$HAND/$LIST" "$HAND/linked-words.txt" && ln -s ../../linked-words.txt "$HAND/$LIST"; then
  lessons_run "$HAND" words --write
  [ "$(lessons_exit_code)" = 0 ] || fail 'write, a linked list: does not end with 0'
  [ -L "$HAND/$LIST" ] || fail 'write, a linked list: the link was replaced by a file'
  cmp -s "$HAND/linked-words.txt" "$EXPECT_LIST" || fail 'write, a linked list: the file it points to was not brought up to date'
else
  fail 'write, a linked list: could not be set up'
fi

# ---- N1, N46: the write checks can fail --------------------------------------
#
# Each stand-in runs the real checker and then spoils one thing. The pass-through
# control shows that standing in between is not what turns a check red.

printf '%s' "$LESSONS_CHECK" > "$LESSONS_TMP/real-path"
cat > "$LESSONS_TMP/stand-in.py" <<'PY'
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
real = open(os.path.join(here, "real-path")).read()
kind = os.path.basename(__file__)
args = sys.argv[1:]
done = subprocess.run([sys.executable, "-I", real] + args, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
out = done.stdout
if kind == "silent-new.py":
    out = b"".join(l for l in out.splitlines(True) if not l.startswith(b"NEW "))
if kind == "writes-always.py" and "--write" in args:
    path = os.path.join(args[args.index("--root") + 1], "tests", "generated", "lesson-words.txt")
    data = open(path, "rb").read()
    with open(path + ".new", "wb") as handle:
        handle.write(data)
    os.replace(path + ".new", path)
sys.stdout.buffer.write(out)
sys.stderr.buffer.write(done.stderr)
sys.exit(done.returncode)
PY
for stand in pass-through silent-new writes-always; do
  cp "$LESSONS_TMP/stand-in.py" "$LESSONS_TMP/$stand.py"
done

judge() {
  # judge <label> <stand-in> <reason it must give, or nothing for "holds">
  if hand_new && remove_path "$HAND/$LIST"; then
    if write_holds "$LESSONS_TMP/$2.py" "$HAND"; then
      [ -z "$3" ] || fail "$1: a checker that $2 passes the write checks"
    else
      [ "$WHY" = "$3" ] || fail "$1: the write checks of $2 went red for: $WHY"
    fi
  else
    fail "$1: could not be set up"
  fi
}
judge 'control' pass-through ''
judge 'fault N1' silent-new 'the NEW lines are not the new words with their entries'
judge 'fault N46' writes-always 'an up-to-date list was rewritten'

lessons_done "$rc"
