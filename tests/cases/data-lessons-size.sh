#!/usr/bin/env bash
# tests/cases/data-lessons-size.sh
#
# The mode "size" of framework/lessons/check.py: the limits of the catalogue and
# the information line. First the real files, then every limit one under and at
# the limit (which pass), then one planted fault for every limit, each in a
# fresh scratch copy that was clean before the plant. After every run the five
# figures of the information line are compared with a count made here, so that
# fixed figures cannot pass.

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
fail() { printf '%s\n' "$*" >&2; rc=1; }

root=""
label=""

check_info() {
  # check_info <root> -- the latest run printed one information line, and its
  # figures are those of the files below <root>.
  local dir="$1/framework/lessons/topics" f count size files=0 entries=0 bytes=0 big=0 line re
  for f in "$dir"/*.md; do
    [ -f "$f" ] || continue
    count="$(command grep -c '^### ' "$f")"
    size="$(wc -c < "$f")"
    files=$((files + 1))
    entries=$((entries + count))
    bytes=$((bytes + size))
    [ "$size" -le "$big" ] || big="$size"
  done
  line="$(command grep '^INFO size ' "$LESSONS_OUT")"
  re='^INFO size files=([0-9]+) entries=([0-9]+) bytes=([0-9]+) largest=([^ ]+) largest-bytes=([0-9]+)$'
  if ! [[ "$line" =~ $re ]]; then
    fail "$label: want exactly one line INFO size with its five fields, got: ${line:-none}"
    return 1
  fi
  local got_files="${BASH_REMATCH[1]}" got_entries="${BASH_REMATCH[2]}" got_bytes="${BASH_REMATCH[3]}"
  local got_name="${BASH_REMATCH[4]}" got_big="${BASH_REMATCH[5]}"
  [ "$got_files" = "$files" ] || fail "$label: INFO files=$got_files, counted $files"
  [ "$got_entries" = "$entries" ] || fail "$label: INFO entries=$got_entries, counted $entries"
  [ "$got_bytes" = "$bytes" ] || fail "$label: INFO bytes=$got_bytes, counted $bytes"
  [ "$got_big" = "$big" ] || fail "$label: INFO largest-bytes=$got_big, counted $big"
  if [ ! -f "$dir/$got_name" ] || [ "$(wc -c < "$dir/$got_name")" != "$big" ]; then
    fail "$label: INFO largest=$got_name is not a largest topic file"
  fi
  [ "$(lessons_result_field files)" = "$files" ] || fail "$label: RESULT files differs from the $files counted"
  [ "$(lessons_result_field entries)" = "$entries" ] || fail "$label: RESULT entries differs from the $entries counted"
}

# ---- step 1: the real files -------------------------------------------------
label="real files"
lessons_real_clean size || { fail "real files: mode size did not give a clean result"; lessons_done "$rc"; }
check_info "$LESSONS_REPO"

# ---- the shapes of this case ------------------------------------------------
cat > "$LESSONS_TMP/shapes.py" <<'PY'
import glob
import os

TOPICS = "framework/lessons/topics"
SEARCH = 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.'


def topic_files(root):
    return sorted(glob.glob(os.path.join(root, TOPICS, "*.md")))


def read(path):
    with open(path, "rb") as handle:
        return handle.read()


def write(path, data):
    with open(path, "wb") as handle:
        handle.write(data)


def topic_with(path, count):
    """A whole topic file with that many short entries."""
    name = os.path.basename(path)[:-3]
    head = ["# " + name, "Question: Is this a sample?", SEARCH, ""]
    if count:
        body = "\n\n".join("### L-%04d should When sample %d is read\n- Check: Read it.\n- Why: A sample." % (n, n)
                           for n in range(1, count + 1))
    else:
        body = "No entries yet."
    write(path, ("\n".join(head) + "\n" + body + "\n").encode("ascii"))


def file_count(root, wanted):
    """Exactly that many topic files. New names sort before the others."""
    have = topic_files(root)
    for number in range(wanted - len(have)):
        path = os.path.join(root, TOPICS, "00-gen-%02d.md" % number)
        assert not os.path.exists(path), path
        topic_with(path, 0)
    for path in have[wanted:]:
        os.remove(path)
    assert len(topic_files(root)) == wanted


def total_entries(root, wanted):
    """50 files, at most 60 entries each, that many entries in all."""
    file_count(root, 50)
    paths = topic_files(root)
    base, extra = divmod(wanted, len(paths))
    assert base + 1 <= 60
    for number, path in enumerate(paths):
        topic_with(path, base + (1 if number < extra else 0))


def exact_size(path, wanted, wide=False):
    """Exactly that many bytes, ending in one newline. With wide, half of the
    padding is two-byte characters, so bytes and characters differ."""
    data = read(path)
    keep = data[:min(len(data), wanted - 40)].rstrip(b"\n") + b"\n# "
    room = wanted - len(keep) - 1
    pad = b"\xc3\xa9" * (room // 4) if wide else b""
    pad += b"x" * (room - len(pad))
    write(path, keep + pad + b"\n")
    assert os.path.getsize(path) == wanted
PY
export SHAPES_DIR="$LESSONS_TMP"

begin() {
  # begin <label> -- a fresh copy, shown clean.
  label="$1"
  root="$(lessons_scratch)" || { fail "$label: no scratch copy"; return 1; }
  lessons_copy_clean "$root" size || { fail "$label: the copy was not clean before the change"; return 1; }
}

shape() {
  # shape <python statements over shapes as s and the root r> -- changes the copy
  # and proves that it changed.
  export SHAPE="$1"
  lessons_plant "$root" <<'PY' || { fail "$label: not planted"; return 1; }
import os, sys
sys.path.insert(0, os.environ["SHAPES_DIR"])
import shapes as s
exec(os.environ["SHAPE"], {"s": s, "r": sys.argv[1], "os": os})
PY
}

passes() {
  lessons_run "$root" size
  lessons_expect_clean size || fail "$label: not clean"
  check_info "$root"
}

number_in_message() {
  # the number stands whole in the message, with or without thousands commas
  local message
  message="$(sed -n 's/^FAULT [^ ]* [^ ]*:[0-9]*: //p' "$LESSONS_OUT" | sed 's/\([0-9]\),\([0-9]\)/\1\2/g')"
  [[ "$message" =~ (^|[^0-9])$1($|[^0-9]) ]] || fail "$label: the message does not give $1"
}

verdict() {
  # verdict <code> <file> <line> <value> <limit>
  lessons_run "$root" size
  lessons_expect_fault size "$1" "$2" "$3" || fail "$label: want one $1 at $2:$3"
  number_in_message "$4"
  number_in_message "$5"
  check_info "$root"
}

first_topic() {
  # first_topic <root> -- the path below the root of the first topic file by name
  # in code point order, as the checker sorts
  local LC_ALL=C
  local f
  for f in "$1"/framework/lessons/topics/*.md; do
    printf '%s\n' "${f#"$1"/}"
    return 0
  done
}

# ---- one under and at every limit: these pass --------------------------------
pass_entries_file() {
  local n
  for n in 59 60; do
    begin "must pass: $n entries in a file" || continue
    shape "s.topic_with(s.topic_files(r)[0], $n)" || continue
    passes
  done
}

pass_bytes_file() {
  # one under on the last file by name, at the limit on the first
  local n at
  for n in 32999 33000; do
    at=0
    [ "$n" = "33000" ] || at=-1
    begin "must pass: a topic file of $n bytes" || continue
    shape "s.exact_size(s.topic_files(r)[$at], $n)" || continue
    passes
  done
}

pass_topics() {
  local n
  for n in 49 50; do
    begin "must pass: $n topic files" || continue
    shape "s.file_count(r, $n); s.write(os.path.join(r, s.TOPICS, 'zz-notes.txt'), b'sample')" || continue
    passes
  done
}

pass_entries_all() {
  local n
  for n in 2399 2400; do
    begin "must pass: $n entries in all" || continue
    shape "s.total_entries(r, $n)" || continue
    passes
  done
}

pass_other_file() {
  # pass_other_file <file below framework/lessons> <limit>
  local n
  for n in $(($2 - 1)) "$2"; do
    begin "must pass: $1 of $n bytes" || continue
    shape "s.exact_size(os.path.join(r, 'framework/lessons/$1'), $n)" || continue
    passes
  done
}

# ---- planted faults of the interface, section 6, case 4 ------------------------
plant_32_entries_file() {
  begin "planted fault 32" || return
  shape "s.topic_with(s.topic_files(r)[0], 61)" || return
  rel="$(first_topic "$root")"
  line="$(lessons_line "$root/$rel" '### ' 61)"
  verdict siz-entries-file "$rel" "$line" 61 60
}

plant_33_bytes_file() {
  begin "planted fault 33" || return
  shape "s.exact_size(s.topic_files(r)[0], 33001)" || return
  verdict siz-bytes-file "$(first_topic "$root")" 0 33001 33000
}

plant_33_bytes_not_characters() {
  begin "planted fault 33 (bytes, not characters)" || return
  shape "s.exact_size(s.topic_files(r)[0], 33001, True)" || return
  verdict siz-bytes-file "$(first_topic "$root")" 0 33001 33000
}

plant_34_topics() {
  # plant_34_topics <count> -- one fault, at the fifty-first name
  local LC_ALL=C
  local f rel=""
  local -a all=()
  begin "planted fault 34 ($1 topic files)" || return
  shape "s.file_count(r, $1)" || return
  for f in "$root"/framework/lessons/topics/*.md; do all+=("$f"); done
  rel="${all[50]:-}"
  rel="${rel#"$root"/}"
  [ -n "$rel" ] || { fail "$label: there is no fifty-first file"; return; }
  verdict siz-topics "$rel" 0 "$1" 50
}

plant_35_entries_all() {
  begin "planted fault 35" || return
  shape "s.total_entries(r, 2401)" || return
  verdict siz-entries-all framework/lessons/topics 0 2401 2400
}

plant_other_file() {
  # plant_other_file <number> <code> <file below framework/lessons> <limit>
  begin "planted fault $1" || return
  shape "s.exact_size(os.path.join(r, 'framework/lessons/$3'), $(($4 + 1)))" || return
  verdict "$2" "framework/lessons/$3" 0 "$(($4 + 1))" "$4"
}

pass_entries_file
pass_bytes_file
pass_topics
pass_entries_all
pass_other_file topics.tsv 8000
pass_other_file project-lessons-template.md 2500
pass_other_file README.md 6000

plant_32_entries_file
plant_33_bytes_file
plant_33_bytes_not_characters
plant_34_topics 51
plant_34_topics 52
plant_35_entries_all
plant_other_file 36 siz-map topics.tsv 8000
plant_other_file 37 siz-template project-lessons-template.md 2500
plant_other_file 38 siz-readme README.md 6000

lessons_done "$rc"
