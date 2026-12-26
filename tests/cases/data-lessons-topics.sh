#!/usr/bin/env bash
# tests/cases/data-lessons-topics.sh
#
# The mode "topics" of framework/lessons/check.py: the map, the row table and
# the topic files agree. First the real files, then the inputs that must pass,
# then one planted fault for every property, each in a fresh scratch copy that
# was clean before the plant. No plant names a real topic, code or question:
# rows are picked by kind and position.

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

# ---- step 1: the real files -------------------------------------------------
lessons_real_clean topics || { fail "real files: mode topics did not give a clean result"; lessons_done "$rc"; }

# ---- the reader and editor of the map, for this case only -------------------
cat > "$LESSONS_TMP/maptool.py" <<'PY'
import os
import sys

MAP = "framework/lessons/topics.tsv"
TOPICS = "framework/lessons/topics"
TABLE = "hooks/phases.tsv"
SEARCH = 'Search this file for lines that start with "### ". Read only the entries whose trigger matches your work.'


def lines_of(path):
    with open(path, "rb") as handle:
        return handle.read().decode("utf-8").replace("\r\n", "\n").rstrip("\n").split("\n")


def put(path, lines):
    with open(path, "wb") as handle:
        handle.write(("\n".join(lines) + "\n").encode("utf-8"))


def rows(root):
    """(line number, four cells) of every data row of the map."""
    found = []
    header_seen = False
    for number, line in enumerate(lines_of(os.path.join(root, MAP)), 1):
        if not line or line.startswith("#"):
            continue
        if not header_seen:
            header_seen = True
            continue
        cells = line.split("\t")
        assert len(cells) == 4, "map line %d has no four columns" % number
        found.append((number, cells))
    return found


def pick(root, kind, position, least_codes=0):
    """The row of that kind at that position (from 1), among those with enough codes."""
    found = [r for r in rows(root) if r[1][1] == kind
             and (not least_codes or len(r[1][2].split(",")) >= least_codes)]
    assert len(found) >= position, "no %s row number %d" % (kind, position)
    return found[position - 1]


def set_cells(root, number, cells):
    path = os.path.join(root, MAP)
    lines = lines_of(path)
    assert lines[number - 1] != "\t".join(cells), "row unchanged"
    lines[number - 1] = "\t".join(cells)
    put(path, lines)


def add_row(root, cells):
    path = os.path.join(root, MAP)
    put(path, lines_of(path) + ["\t".join(cells)])


def delete_row(root, number):
    path = os.path.join(root, MAP)
    lines = lines_of(path)
    del lines[number - 1]
    put(path, lines)


def topic_file(root, topic):
    return os.path.join(root, TOPICS, topic + ".md")


def set_second_line(root, topic, text):
    path = topic_file(root, topic)
    lines = lines_of(path)
    assert lines[1] != text, "line 2 unchanged"
    lines[1] = text
    put(path, lines)


def phase_question(codes):
    return "Question: none; phase topic of " + codes


def new_topic(root, topic, second_line):
    path = topic_file(root, topic)
    assert not os.path.exists(path), "topic exists: " + topic
    put(path, ["# " + topic, second_line, SEARCH, "", "No entries yet."])


def add_code_row(root, code):
    """A new row of the row table: the last row again, with another code."""
    path = os.path.join(root, TABLE)
    lines = lines_of(path)
    data = [l for l in lines if l and not l.startswith("#")]
    at = data[0].split("\t").index("code")
    cells = data[-1].split("\t")
    assert code not in [l.split("\t")[at] for l in data[1:]], "code exists: " + code
    cells[at] = code
    put(path, lines + ["\t".join(cells)])


def drop_code_rows(root, codes):
    path = os.path.join(root, TABLE)
    lines = lines_of(path)
    header = [l for l in lines if l and not l.startswith("#")][0]
    at = header.split("\t").index("code")
    kept = [l for l in lines
            if l.startswith("#") or l == header or len(l.split("\t")) <= at or l.split("\t")[at] not in codes]
    assert len(lines) - len(kept) == len(codes), "not every code had one row"
    put(path, kept)
PY
export MAPTOOL_DIR="$LESSONS_TMP"

q() {
  # q <root> <python expression over maptool as m and the root r> -- prints it.
  python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import maptool as m; r = sys.argv[2]; print(eval(sys.argv[3]))' \
    "$LESSONS_TMP" "$1" "$2"
}

edit() {
  # edit <python statements over maptool as m and the root r> -- plants them.
  export EDIT="$1"
  lessons_plant "$root" <<'PY'
import os, sys
sys.path.insert(0, os.environ["MAPTOOL_DIR"])
import maptool as m
exec(os.environ["EDIT"], {"m": m, "r": sys.argv[1], "os": os})
PY
}

map_rel=framework/lessons/topics.tsv
root=""
label=""

begin() {
  # begin <label> -- a fresh copy, shown clean.
  label="$1"
  root="$(lessons_scratch)" || { fail "planted fault $label: no scratch copy"; return 1; }
  lessons_copy_clean "$root" topics || { fail "planted fault $label: the copy was not clean before the plant"; return 1; }
}

plant() {
  edit "$1" || { fail "planted fault $label: not planted"; return 1; }
}

verdict() {
  # verdict <code> <file> [<line>]
  lessons_run "$root" topics
  lessons_expect_fault topics "$1" "$2" "${3:-}" || fail "planted fault $label: want one $1 at $2:${3:-any}"
}

names() {
  lessons_expect_names "$@" || fail "planted fault $label: the message does not name $*"
}

passes() {
  lessons_run "$root" topics
  lessons_expect_clean topics || fail "must pass $label: not clean"
}

# ---- positions, read once from a clean copy ----------------------------------
base="$(lessons_scratch)" || { fail "no scratch copy"; lessons_done "$rc"; }

row_field() {
  # row_field <kind> <position> <line|0|1|2|3> [<least codes>]
  if [ "$3" = "line" ]; then
    q "$base" "m.pick(r, '$1', $2, ${4:-0})[0]"
  else
    q "$base" "m.pick(r, '$1', $2, ${4:-0})[1][$3]"
  fi
}

subj="$(row_field subject 1 0)"
subj_line="$(row_field subject 1 line)"
orch="$(row_field orchestrator 1 0)"
orch_line="$(row_field orchestrator 1 line)"
ph1="$(row_field phase 1 0)"
ph1_line="$(row_field phase 1 line)"
ph1_codes="$(row_field phase 1 2)"
ph2="$(row_field phase 2 0)"
ph2_line="$(row_field phase 2 line)"
ph2_codes="$(row_field phase 2 2)"
multi="$(row_field phase 1 0 2)"
multi_codes="$(row_field phase 1 2 2)"
if [ -z "$subj" ] || [ -z "$orch" ] || [ -z "$ph1" ] || [ -z "$ph2" ] || [ -z "$multi" ]; then
  fail "the map lacks a subject row, an orchestrator row, two phase rows or a phase row with two codes"
  lessons_done "$rc"
fi

# ---- inputs that must pass ----------------------------------------------------
pass_one_more_row() {
  begin "one more row in the row table" || return
  plant "m.add_code_row(r, 'ZZ-NEW'); n, c = m.pick(r, 'phase', 1); c[2] += ',ZZ-NEW'; m.set_cells(r, n, c); m.set_second_line(r, c[0], m.phase_question(c[2]))" || return
  passes
}

pass_empty_phase_topic() {
  begin "a new empty phase topic with one code" || return
  plant "m.add_code_row(r, 'ZZ-NEW'); m.add_row(r, ['zz-extra', 'phase', 'ZZ-NEW', '-']); m.new_topic(r, 'zz-extra', m.phase_question('ZZ-NEW'))" || return
  passes
}

pass_empty_subject_topic() {
  begin "a new empty subject topic" || return
  plant "m.add_row(r, ['zz-extra', 'subject', '-', 'Is this a sample?']); m.new_topic(r, 'zz-extra', 'Question: Is this a sample?')" || return
  passes
}

pass_one_entry_topic() {
  begin "a new orchestrator topic with one entry" || return
  plant "m.add_row(r, ['zz-extra', 'orchestrator', '-', 'Is this a sample?']); m.new_topic(r, 'zz-extra', 'Question: Is this a sample?')" || return
  lessons_append_entry "$root" zz-extra L-9001 should "When a sample is read" || { fail "must pass $label: entry not added"; return; }
  passes
}

pass_comments_in_map() {
  begin "comment lines and empty lines in the map" || return
  plant "p = os.path.join(r, m.MAP); m.put(p, ['# a note', ''] + m.lines_of(p) + ['', '# another note'])" || return
  passes
}

pass_dot_file() {
  begin "a file whose name starts with a dot in the topics folder" || return
  plant "m.put(os.path.join(r, m.TOPICS, '.keep'), ['sample'])" || return
  passes
}

# ---- planted faults of the interface, section 6, case 3 ------------------------
plant_25_row_without_topic() {
  begin 25 || return
  plant "m.add_code_row(r, 'ZZ-NEW')" || return
  line="$(lessons_line "$root/hooks/phases.tsv" "$(printf 'ZZ-NEW\t')")"
  verdict top-code-missing hooks/phases.tsv "$line"
  names ZZ-NEW
}

plant_26_row_in_two_topics() {
  begin 26 || return
  code="${ph1_codes%%,*}"
  plant "n, c = m.pick(r, 'phase', 2); c[2] += ',$code'; m.set_cells(r, n, c); m.set_second_line(r, c[0], m.phase_question(c[2]))" || return
  verdict top-code-twice "$map_rel" "$ph2_line"
  names "$code" "$ph1" "$ph2"
}

plant_26_code_in_exempt_row_too() {
  begin "26 (a phase code in the exempt row too)" || return
  code="${ph1_codes%%,*}"
  plant "n, c = m.pick(r, 'exempt', 1); c[2] += ',$code'; m.set_cells(r, n, c)" || return
  # the fault stands at the later of the two rows
  line="$(q "$base" "max(m.pick(r, 'exempt', 1)[0], m.pick(r, 'phase', 1)[0])")"
  verdict top-code-twice "$map_rel" "$line"
  names "$code" "$ph1" exempt
}

plant_26_code_twice_in_one_row() {
  begin "26 (a code twice in one row)" || return
  code="${ph1_codes%%,*}"
  plant "n, c = m.pick(r, 'phase', 1); c[2] += ',$code'; m.set_cells(r, n, c); m.set_second_line(r, c[0], m.phase_question(c[2]))" || return
  verdict top-code-twice "$map_rel" "$ph1_line"
  names "$code" "$ph1"
}

plant_27_file_without_row() {
  begin 27 || return
  plant "m.new_topic(r, 'zz-extra', 'Question: Is this a sample?')" || return
  verdict top-file-unmapped "$(lessons_topic_rel zz-extra)" 0
  names zz-extra
}

plant_27b_other_file_without_row() {
  begin "27 (a file that is not .md)" || return
  plant "m.put(os.path.join(r, m.TOPICS, 'zz-notes.txt'), ['sample'])" || return
  verdict top-file-unmapped framework/lessons/topics/zz-notes.txt 0
}

plant_28_row_without_file() {
  begin 28 || return
  plant "os.remove(m.topic_file(r, m.pick(r, 'subject', 1)[1][0]))" || return
  verdict top-file-missing "$map_rel" "$subj_line"
  names "$subj"
}

plant_29_empty_question() {
  begin "29 (empty, subject)" || return
  plant "n, c = m.pick(r, 'subject', 1); c[3] = ''; m.set_cells(r, n, c)" || return
  verdict top-question-empty "$map_rel" "$subj_line"
  names "$subj"
}

plant_29_dash_question() {
  begin "29 (dash, orchestrator)" || return
  plant "n, c = m.pick(r, 'orchestrator', 1); c[3] = '-'; m.set_cells(r, n, c)" || return
  verdict top-question-empty "$map_rel" "$orch_line"
  names "$orch"
}

plant_30_header_question_subject() {
  begin "30 (subject)" || return
  plant "c = m.pick(r, 'subject', 1)[1]; m.set_second_line(r, c[0], 'Question: ' + c[3] + ' Or not?')" || return
  verdict top-header-question "$(lessons_topic_rel "$subj")" 2
  names "$subj"
}

plant_30_header_question_orchestrator() {
  begin "30 (orchestrator)" || return
  plant "c = m.pick(r, 'orchestrator', 1)[1]; m.set_second_line(r, c[0], 'Question: ' + c[3] + ' Or not?')" || return
  verdict top-header-question "$(lessons_topic_rel "$orch")" 2
  names "$orch"
}

plant_31_header_wrong_code() {
  begin 31 || return
  plant "c = m.pick(r, 'phase', 1)[1]; m.set_second_line(r, c[0], m.phase_question(','.join(c[2].split(',')[:-1] + ['ZZ-GONE'])))" || return
  verdict top-header-codes "$(lessons_topic_rel "$ph1")" 2
  local -a codes=()
  IFS=, read -r -a codes <<< "$ph1_codes"
  names "${codes[@]}"
}

# ---- faults the criteria add ---------------------------------------------------
plant_N59_codes_in_another_order() {
  begin N59 || return
  plant "c = m.pick(r, 'phase', 1, 2)[1]; m.set_second_line(r, c[0], m.phase_question(','.join(reversed(c[2].split(',')))))" || return
  verdict top-header-codes "$(lessons_topic_rel "$multi")" 2
  local -a codes=()
  IFS=, read -r -a codes <<< "$multi_codes"
  names "${codes[@]}"
}

plant_N60_last_code_left_out() {
  begin N60 || return
  plant "c = m.pick(r, 'phase', 1, 2)[1]; m.set_second_line(r, c[0], m.phase_question(','.join(c[2].split(',')[:-1])))" || return
  verdict top-header-codes "$(lessons_topic_rel "$multi")" 2
  names "${multi_codes##*,}"
}

plant_C13_code_no_row_has() {
  begin C13 || return
  plant "n, c = m.pick(r, 'phase', 1); c[2] += ',ZZ-GONE'; m.set_cells(r, n, c); m.set_second_line(r, c[0], m.phase_question(c[2]))" || return
  verdict top-code-unknown "$map_rel" "$ph1_line"
  names ZZ-GONE
}

plant_C13_unknown_code_in_exempt_row() {
  begin "C13 (exempt row)" || return
  plant "n, c = m.pick(r, 'exempt', 1); c[2] += ',ZZ-GONE'; m.set_cells(r, n, c)" || return
  verdict top-code-unknown "$map_rel" "$(q "$base" "m.pick(r, 'exempt', 1)[0]")"
  names ZZ-GONE
}

plant_C14_two_rows_for_a_topic() {
  begin C14 || return
  plant "m.add_row(r, m.pick(r, 'subject', 1)[1])" || return
  line="$(q "$root" "m.rows(r)[-1][0]")"
  verdict top-map-twice "$map_rel" "$line"
  names "$subj"
}

plant_C15_unknown_kind() {
  begin C15 || return
  plant "n, c = m.pick(r, 'subject', 1); c[1] = 'topic'; m.set_cells(r, n, c)" || return
  verdict top-map-form "$map_rel" "$subj_line"
}

# ---- every other rule of top-map-form ------------------------------------------
plant_form_header() {
  begin "map-form (header line)" || return
  plant "p = os.path.join(r, m.MAP); l = m.lines_of(p); i = l.index('topic\tkind\tphases\tquestion'); l[i] = 'topic\tkind\tphases\tasks'; m.put(p, l)" || return
  verdict top-map-form "$map_rel" "$(lessons_line "$base/$map_rel" "$(printf 'topic\tkind\t')")"
}

plant_form_three_columns() {
  begin "map-form (three columns)" || return
  plant "m.add_row(r, ['zz-extra', 'subject', '-'])" || return
  line="$(lessons_line "$root/$map_rel" "$(printf 'zz-extra\t')")"
  verdict top-map-form "$map_rel" "$line"
}

plant_form_topic_name() {
  begin "map-form (topic name)" || return
  plant "n, c = m.pick(r, 'subject', 1); os.rename(m.topic_file(r, c[0]), m.topic_file(r, c[0] + '_x')); c[0] += '_x'; m.set_cells(r, n, c)" || return
  verdict top-map-form "$map_rel" "$subj_line"
}

plant_form_phase_without_codes() {
  begin "map-form (phase row without codes)" || return
  plant "m.add_row(r, ['zz-extra', 'phase', '-', '-']); m.new_topic(r, 'zz-extra', m.phase_question('-'))" || return
  line="$(lessons_line "$root/$map_rel" "$(printf 'zz-extra\t')")"
  verdict top-map-form "$map_rel" "$line"
}

plant_form_phase_with_question() {
  begin "map-form (phase row with a question)" || return
  plant "n, c = m.pick(r, 'phase', 1); c[3] = 'Is this a sample?'; m.set_cells(r, n, c)" || return
  verdict top-map-form "$map_rel" "$ph1_line"
}

plant_form_codes_on_subject_row() {
  begin "map-form (codes on a subject row)" || return
  plant "n, c = m.pick(r, 'subject', 1); c[2] = '${ph2_codes%%,*}'; m.set_cells(r, n, c)" || return
  verdict top-map-form "$map_rel" "$subj_line"
}

plant_form_no_exempt_row() {
  begin "map-form (no exempt row)" || return
  # the codes of that row leave the row table too, so that none is missing
  plant "n, c = m.pick(r, 'exempt', 1); m.delete_row(r, n); m.drop_code_rows(r, c[2].split(','))" || return
  verdict top-map-form "$map_rel" 1
}

plant_form_two_exempt_rows() {
  begin "map-form (two exempt rows)" || return
  plant "m.add_row(r, ['-', 'exempt', '-', '-'])" || return
  line="$(q "$root" "m.rows(r)[-1][0]")"
  # the interface gives "map line, or 1" and the fault is about the whole map
  lessons_run "$root" topics
  if command grep -q "^FAULT top-map-form $map_rel:1: " "$LESSONS_OUT"; then line=1; fi
  lessons_expect_fault topics top-map-form "$map_rel" "$line" || fail "planted fault $label: want one top-map-form at $map_rel, the added row or line 1"
}

plant_form_named_exempt_row() {
  begin "map-form (exempt row with a topic name)" || return
  plant "n, c = m.pick(r, 'exempt', 1); c[0] = 'zz-extra'; m.set_cells(r, n, c)" || return
  verdict top-map-form "$map_rel" "$(q "$base" "m.pick(r, 'exempt', 1)[0]")"
}

pass_one_more_row
pass_empty_phase_topic
pass_empty_subject_topic
pass_one_entry_topic
pass_comments_in_map
pass_dot_file

plant_25_row_without_topic
plant_26_row_in_two_topics
plant_26_code_in_exempt_row_too
plant_26_code_twice_in_one_row
plant_27_file_without_row
plant_27b_other_file_without_row
plant_28_row_without_file
plant_29_empty_question
plant_29_dash_question
plant_30_header_question_subject
plant_30_header_question_orchestrator
plant_31_header_wrong_code
plant_N59_codes_in_another_order
plant_N60_last_code_left_out
plant_C13_code_no_row_has
plant_C13_unknown_code_in_exempt_row
plant_C14_two_rows_for_a_topic
plant_C15_unknown_kind
plant_form_header
plant_form_three_columns
plant_form_topic_name
plant_form_phase_without_codes
plant_form_phase_with_question
plant_form_codes_on_subject_row
plant_form_no_exempt_row
plant_form_two_exempt_rows
plant_form_named_exempt_row

lessons_done "$rc"
