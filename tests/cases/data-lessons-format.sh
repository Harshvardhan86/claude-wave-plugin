#!/usr/bin/env bash
# tests/cases/data-lessons-format.sh -- mode format of framework/lessons/check.py
# (AC-L01 to AC-L10).
#
# First the real files must be clean, with files and entries above zero; a
# missing or empty catalogue fails there. Then every planted fault runs on a
# fresh copy whose topics folder holds three invented topics:
#
#   other-topic    one entry (L-0006)
#   sample-topic   five entries (L-0001 to L-0005); entry k has its heading on
#                  line 4k+1, its check on 4k+2 and its reason on 4k+3
#   spare-topic    no entries
#
# The copy is checked clean before the plant, the plant proves that it changed
# its file, and the run must give exactly one FAULT line. The message of a
# failed expectation starts with the number of the planted fault.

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
fail() { printf 'planted fault %s: %s\n' "$LABEL" "$*" >&2; rc=1; }

# ---- step 1: the real files ------------------------------------------------
lessons_real_clean format || {
  printf 'data-lessons-format: the run on the real files is not clean (step 1)\n' >&2
  lessons_done 1
}

# ---- the invented topics -----------------------------------------------------
PRELUDE="$(cat <<'PY'
import codecs, os, sys
path = sys.argv[1]
SEARCH = 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.'
CHECK = "Read the result before the next step."
WHY = "An unread result can hide a failure."

def entry(number, weight, trigger, check=CHECK, why=WHY):
    return "### L-%04d %s %s\n- Check: %s\n- Why: %s" % (number, weight, trigger, check, why)

def topic(name, entries):
    body = "\n\n".join(entries) if entries else "No entries yet."
    return "# %s\nQuestion: Does the work touch a %s?\n%s\n\n%s\n" % (name, name, SEARCH, body)

def put(file, text):
    with open(file, "wb") as handle:
        handle.write(text.encode("utf-8"))

def get(file):
    with open(file, "rb") as handle:
        return handle.read().decode("utf-8")

def exact(start, length):
    text = (start + " and then more words" * 30)[:length]
    if text.endswith(" "):
        text = text[:-1] + "s"
    assert len(text) == length
    return text
PY
)"

# py <path> <program> -- plant with the shared prelude in front of the program.
py() {
  lessons_plant "$1" <<<"$PRELUDE"$'\n'"$2" || { fail "the plant did not apply"; return 1; }
}

BASE_PY="$(cat <<'PY'
import shutil
shutil.rmtree(path)
os.mkdir(path)
words = ["When", "Before", "After", "While", "If"]
tails = ["alpha is read", "beta is written", "gamma is moved", "delta is open", "epsilon is closed"]
sample = [entry(n + 1, "should", "%s a sample of kind %s" % (words[n], tails[n])) for n in range(5)]
put(os.path.join(path, "sample-topic.md"), topic("sample-topic", sample))
put(os.path.join(path, "other-topic.md"), topic("other-topic", [entry(6, "should", "When another note is filed")]))
put(os.path.join(path, "spare-topic.md"), topic("spare-topic", []))
PY
)"

# fresh <label> -- a new clean copy holding the three invented topics.
fresh() {
  LABEL="$1"
  ROOT="$(lessons_scratch framework/lessons)" || { fail "no scratch copy"; return 1; }
  TOPICS="$ROOT/framework/lessons/topics"
  # the catalogue is invented before the copy can be shown clean
  lessons_copy_unchecked "$ROOT" || { fail "the copy cannot be planted"; return 1; }
  py "$TOPICS" "$BASE_PY" || return 1
  lessons_copy_clean "$ROOT" format || { fail "the copy is not clean before the plant"; return 1; }
}

# fill <count> <musts> <trigger len> <check len> <why len> -- rewrite
# sample-topic with <count> entries; the first <musts> of them are must. A length
# of 0 keeps the short default text.
fill() {
  WV_N="$1" WV_M="$2" WV_T="$3" WV_C="$4" WV_W="$5" py "$TOPICS/sample-topic.md" "$(cat <<'PY'
n, musts, t, c, w = [int(os.environ[k]) for k in ("WV_N", "WV_M", "WV_T", "WV_C", "WV_W")]
out = []
for i in range(1, n + 1):
    trigger = "When sample number %d is read" % i
    out.append(entry(100 + i, "must" if i <= musts else "should",
                     exact(trigger, t) if t else trigger,
                     exact("Read it", c) if c else CHECK,
                     exact("It may hide a failure", w) if w else WHY))
put(path, topic("sample-topic", out))
PY
)"
}

# edit <topic> <operation> <line> [text] -- one change of one line. The text may
# hold the escapes \t, \n and \uXXXX.
#   set      replace the line       ins     put a new line before it
#   del      remove the line        swap    swap it with the next line
edit() {
  WV_OP="$2" WV_AT="$3" WV_TEXT="${4-}" py "$TOPICS/$1.md" "$(cat <<'PY'
op, at = os.environ["WV_OP"], int(os.environ["WV_AT"]) - 1
text = codecs.decode(os.environ["WV_TEXT"], "unicode_escape")
lines = get(path).split("\n")
assert 0 <= at < len(lines) - 1, "no such line"
if op == "set":
    lines[at] = text
elif op == "ins":
    lines.insert(at, text)
elif op == "del":
    del lines[at]
elif op == "swap":
    lines[at], lines[at + 1] = lines[at + 1], lines[at]
else:
    raise SystemExit("unknown operation " + op)
put(path, "\n".join(lines))
PY
)"
}

# expect <code> <topic> <line> [words the message names...]
expect() {
  local code="$1" topic="$2" line="$3"
  shift 3
  lessons_run "$ROOT" format
  lessons_expect_fault format "$code" "$(lessons_topic_rel "$topic")" "$line" ||
    { fail "want exactly one $code at $topic line $line"; return 1; }
  [ "$#" -eq 0 ] || lessons_expect_names "$@" || fail "$code must name: $*"
}

passes() {
  lessons_run "$ROOT" format
  lessons_expect_clean format || fail "$1"
}

CHECK_LINE='- Check: Read the result before the next step.'

# ---- AC-L01: the header and the body of a topic ------------------------------
fault_header() {
  fresh C1 && edit sample-topic set 3 'Search this file for headings. Read only the entries that match.' &&
    expect fmt-header sample-topic 3
  fresh N31 && edit sample-topic set 1 '# other-topic' && expect fmt-header sample-topic 1
  fresh N32 && edit sample-topic set 2 'Does the work touch a sample?' && expect fmt-header sample-topic 2
  fresh N33 && edit sample-topic set 4 'Some words.' && expect fmt-header sample-topic 4
}

fault_empty() {
  fresh C2 && py "$TOPICS/spare-topic.md" 'put(path, topic("spare-topic", []).replace("No entries yet.\n", ""))' &&
    expect fmt-empty spare-topic 1
  fresh N34 && py "$TOPICS/sample-topic.md" 'put(path, get(path) + "\nNo entries yet.\n")' &&
    expect fmt-stray sample-topic 25
  # A file of 0 bytes must fail; the number of its faults is not pinned.
  fresh Z0 && py "$TOPICS/spare-topic.md" 'put(path, "")' && {
    local faults last
    lessons_run "$ROOT" format
    last="$(lessons_stdout | tail -n 1)"
    [ "$(lessons_exit_code)" = "1" ] || fail "a file of 0 bytes must give exit 1, got $(lessons_exit_code)"
    faults="$(lessons_result_field faults)" || faults=0
    case "$last" in "RESULT format "*) : ;; *) fail "no RESULT format line: $last" ;; esac
    [ "${faults:-0}" -ge 1 ] || fail "a file of 0 bytes must give a fault"
    lessons_stdout | command grep -q '^FAULT fmt-[a-z-]* framework/lessons/topics/spare-topic\.md:' ||
      fail "no FAULT line names the file of 0 bytes"
    [ -z "$(lessons_stderr)" ] || fail "standard error is not empty"
  }
}

# ---- AC-L02: the three lines of an entry -------------------------------------
fault_why_missing() {
  local k line id
  local -a places=("1a 1 5 L-0101" "1b 30 121 L-0130" "1c 60 241 L-0160")
  for k in "${places[@]}"; do
    set -- $k
    line="$3" id="$4"
    fresh "$1" && fill 60 10 100 240 160 && edit sample-topic del $((line + 2)) &&
      expect fmt-why-missing sample-topic "$line" "$id"
  done
}

fault_order_and_check() {
  fresh 2 && edit sample-topic swap 10 && expect fmt-order sample-topic 10 L-0002
  fresh C3 && edit sample-topic del 10 && expect fmt-check-missing sample-topic 9 L-0002
  # the same two in the first, a middle and the last entry of a full topic
  local k line id
  local -a places=("a 5 L-0101" "b 121 L-0130" "c 241 L-0160")
  for k in "${places[@]}"; do
    set -- $k
    line="$2" id="$3"
    fresh "2$1" && fill 60 10 100 240 160 && edit sample-topic swap $((line + 1)) &&
      expect fmt-order sample-topic $((line + 1)) "$id"
    fresh "C3$1" && fill 60 10 100 240 160 && edit sample-topic del $((line + 1)) &&
      expect fmt-check-missing sample-topic "$line" "$id"
  done
}

# ---- AC-L03, AC-L04: the heading ---------------------------------------------
fault_first_word() {
  fresh 3 && edit sample-topic set 13 '### L-0003 should The sample of kind gamma is moved' &&
    expect fmt-trigger-first sample-topic 13 The
  fresh N35 && edit sample-topic set 13 '### L-0003 should Whenever a sample of kind gamma is moved' &&
    expect fmt-trigger-first sample-topic 13 Whenever
  fresh N36 && edit sample-topic set 13 '### L-0003 should when a sample of kind gamma is moved' &&
    expect fmt-trigger-first sample-topic 13 when
}

fault_heading() {
  fresh 4 && edit sample-topic set 13 '### L-0003 may After a sample of kind gamma is moved' &&
    expect fmt-weight sample-topic 13 may
  # a word that no message holds unless it names the weight
  fresh 4b && edit sample-topic set 13 '### L-0003 usually After a sample of kind gamma is moved' &&
    expect fmt-weight sample-topic 13 usually
  fresh C4 && edit sample-topic set 13 '### L-0003  should After a sample of kind gamma is moved' &&
    expect fmt-heading sample-topic 13
  fresh C5 && edit sample-topic set 13 '### L-003 should After a sample of kind gamma is moved' &&
    expect fmt-id sample-topic 13 L-003
  fresh C5b && edit sample-topic set 13 '### L-00003 should After a sample of kind gamma is moved' &&
    expect fmt-id sample-topic 13 L-00003
}

# ---- AC-L05: the lengths -----------------------------------------------------
# long_line <line> <prefix of the line> <start of the text> <length>
long_line() {
  WV_AT="$1" WV_HEAD="$2" WV_START="$3" WV_LEN="$4" py "$TOPICS/sample-topic.md" "$(cat <<'PY'
lines = get(path).split("\n")
at = int(os.environ["WV_AT"]) - 1
head = os.environ["WV_HEAD"]
assert lines[at].startswith(head), "unexpected line"
lines[at] = head + exact(os.environ["WV_START"], int(os.environ["WV_LEN"]))
put(path, "\n".join(lines))
PY
)"
}

fault_lengths() {
  fresh 5 && long_line 13 '### L-0003 should ' 'After a sample of kind gamma is moved' 101 &&
    expect fmt-trigger-long sample-topic 13 101 100
  fresh 6 && long_line 14 '- Check: ' 'Read it' 241 && expect fmt-check-long sample-topic 14 241 240
  fresh 7 && long_line 15 '- Why: ' 'It may hide a failure' 161 && expect fmt-why-long sample-topic 15 161 160
}

# ---- AC-L06, AC-L07: characters, spaces, digits -------------------------------
fault_characters() {
  fresh 8 && edit sample-topic set 14 '- Check: Read the r\u00e9sult before the next step.' &&
    expect fmt-ascii sample-topic 14
  fresh 8b && edit spare-topic set 2 'Question: Does the work touch a sp\u00e9re?' &&
    expect fmt-ascii spare-topic 2
  fresh 8c && edit sample-topic set 14 '- Check: R\u00e9ad the r\u00e9sult before the next step.' &&
    expect fmt-ascii sample-topic 14
  fresh N37 && edit sample-topic set 14 '- Check: Read the\tresult before the next step.' &&
    expect fmt-ascii sample-topic 14
  fresh C6 && edit sample-topic set 14 "$CHECK_LINE " && expect fmt-space sample-topic 14
  fresh N38 && edit sample-topic set 14 '- Check: ' && expect fmt-space sample-topic 14
  fresh S1 && edit sample-topic set 14 '- Check:  Read the result before the next step.' &&
    expect fmt-space sample-topic 14
  fresh 9 && edit sample-topic set 15 '- Why: An unread result can hide 2 failures.' &&
    expect fmt-why-digit sample-topic 15 L-0003
}

# ---- AC-L08: at most ten must -------------------------------------------------
fault_must() {
  # Entry 3 stays should, so the eleventh must is entry 12, on line 49.
  fresh 10 && fill 12 0 0 0 0 && py "$TOPICS/sample-topic.md" "$(cat <<'PY'
lines = get(path).split("\n")
for k in (1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12):
    at = 4 * k
    assert " should " in lines[at], "no should on that heading"
    lines[at] = lines[at].replace(" should ", " must ", 1)
put(path, "\n".join(lines))
PY
)" && expect fmt-must-many sample-topic 49 11 10
}

# ---- AC-L09: empty lines and stray text ---------------------------------------
fault_stray() {
  fresh 11 && edit sample-topic ins 12 'Stray words.' && expect fmt-stray sample-topic 12 Stray
  fresh 11b && edit sample-topic ins 11 '- Check: Second words here.' && expect fmt-stray sample-topic 11
  fresh 11c && edit sample-topic ins 12 '- Why: Second words here.' && expect fmt-stray sample-topic 12
  fresh 11d && edit sample-topic ins 5 'Stray words.' && expect fmt-stray sample-topic 5 Stray
  fresh 11e && py "$TOPICS/spare-topic.md" 'put(path, get(path) + "Stray words.\n")' &&
    expect fmt-stray spare-topic 6 Stray
}

fault_blank() {
  fresh 12 && edit sample-topic ins 8 '' && expect fmt-blank sample-topic 9
  fresh 12b && edit sample-topic ins 8 '\n' && expect fmt-blank sample-topic 9
  fresh N39 && edit sample-topic del 8 && expect fmt-blank sample-topic 8
  fresh N40 && py "$TOPICS/sample-topic.md" 'put(path, get(path).rstrip("\n"))' &&
    expect fmt-blank sample-topic 23
  fresh N41 && py "$TOPICS/sample-topic.md" 'put(path, get(path) + "\n")' &&
    expect fmt-blank sample-topic 24
  fresh 12c && edit other-topic ins 5 '' && expect fmt-blank other-topic 5
  fresh 12d && fill 60 10 100 240 160 && edit sample-topic ins 240 '' &&
    expect fmt-blank sample-topic 241
}

# ---- AC-L10: one trigger once -------------------------------------------------
fault_twice() {
  # other capitals and an added comma, in the same file and in another one. The
  # file other-topic.md is read before sample-topic.md, so the heading of
  # sample-topic is the later one in both.
  fresh 13a && edit sample-topic set 13 '### L-0003 should When a Sample, of KIND alpha is read' &&
    expect fmt-trigger-twice sample-topic 13 L-0001
  fresh 13b && edit sample-topic set 13 '### L-0003 should When another NOTE, is Filed' &&
    expect fmt-trigger-twice sample-topic 13 L-0006
  fresh 13c && fill 60 0 0 0 0 && edit sample-topic set 241 '### L-0160 should When SAMPLE number 1, is read' &&
    expect fmt-trigger-twice sample-topic 241 L-0101
  # two topics with one entry each
  fresh 13d && fill 1 0 0 0 0 && edit sample-topic set 5 '### L-0101 should When another NOTE, is Filed' &&
    expect fmt-trigger-twice sample-topic 5 L-0006
}

# ---- what must pass ------------------------------------------------------------
must_pass() {
  # fresh itself asserts: the five first words, one entry, a topic whose fifth
  # and last line is No entries yet.
  fresh pass-base || return 0
  [ "$(wc -l < "$TOPICS/spare-topic.md")" = "5" ] || fail "the topic without entries must have five lines"

  local lengths
  local -a triples=("99 239 159" "100 240 160")
  for lengths in "${triples[@]}"; do
    set -- $lengths
    fresh "pass-lengths-$1" && long_line 13 '### L-0003 should ' 'After a sample of kind gamma is moved' "$1" &&
      long_line 14 '- Check: ' 'Read it' "$2" && long_line 15 '- Why: ' 'It may hide a failure' "$3" &&
      passes "a trigger of $1, a check of $2 and a reason of $3 characters must pass"
  done

  fresh pass-full && fill 60 10 100 240 160 && {
    local bytes
    bytes="$(wc -c < "$TOPICS/sample-topic.md")"
    [ "$bytes" -le 33000 ] || fail "the full topic has $bytes bytes, more than 33000"
    passes "a full topic of 60 entries at every limit, ten of them must, must pass"
  }
  fresh pass-must-9 && fill 12 9 0 0 0 && passes "nine must must pass"
  fresh pass-must-10 && fill 12 10 0 0 0 && passes "exactly ten must must pass"
  fresh pass-must-two-files && fill 12 10 0 0 0 &&
    edit other-topic set 5 '### L-0006 must When another note is filed' &&
    passes "eleven must spread over two topics must pass"
  fresh pass-sentences && edit sample-topic set 14 '- Check: Read it. Wait 300 seconds. Then go on.' &&
    passes "a check of three short sentences with a number must pass"
  fresh pass-printable && edit sample-topic set 14 '- Check: Keep ! and { and } and ~ as they are.' &&
    passes "every character from space to tilde must pass"
  fresh pass-phase-question && edit sample-topic set 2 'Question: none; phase topic of AC' &&
    passes "the question line of a phase topic must pass"
  fresh pass-crlf && py "$TOPICS/sample-topic.md" 'put(path, get(path).replace("\n", "\r\n"))' &&
    passes "Windows line ends must pass"
}

fault_header
fault_empty
fault_why_missing
fault_order_and_check
fault_first_word
fault_heading
fault_lengths
fault_characters
fault_must
fault_stray
fault_blank
fault_twice
must_pass

lessons_done "$rc"
