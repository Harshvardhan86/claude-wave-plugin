#!/usr/bin/env bash
# tests/cases/docs-lessons-block.sh
#
# The mode "block" of framework/lessons/check.py: the lines with fields, the two
# copies of the brief lines, the sentence about hooks, and no marker of the row
# table that matches one of the new line forms. First the real files, then the
# inputs that must pass, then one planted fault for every property, each in a
# fresh scratch copy that was clean before the plant. A plant that does not find
# its anchor fails.

set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"
# what this mode reads besides the guidance: the catalogue folder and the row table
declare -a COPIED=(framework/lessons hooks/phases.tsv)
# declared by the helper; named again here, where it is read
declare -a LESSONS_GUIDANCE

name="${WV_CASE_NAME:-$(basename "$0" .sh)}"
if [ -n "${WV_CASE_LOG:-}" ]; then
  printf 'RAN %s %s decision=silent\n' "${BASH_SOURCE[0]}" "$name" >> "$WV_CASE_LOG"
fi

rc=0
fail() { printf '%s\n' "$*" >&2; rc=1; }

# ---- step 1: the real files -------------------------------------------------
lessons_real_clean block || { fail "real files: mode block did not give a clean result (catalogue, checker or guidance text is missing)"; lessons_done "$rc"; }

# ---- the editor of the guidance copies, for this case only -------------------
cat > "$LESSONS_TMP/blktool.py" <<'PY'
import glob
import os
import re
import sys

REF = 'framework/references/03-wave-pipeline.md'
ORCH = 'skills/wave-orchestrator/SKILL.md'
PHASES = 'hooks/phases.tsv'
FIRST = 'Lessons, first reader:'
LATER = 'Lessons, later role:'
BT = chr(96)
TRUE_SENTENCE = r'No\s+hook\s+checks\s+the\s+LESSONS\s+block\.[ \t]*'
GUIDANCE = ['skills/*/SKILL.md', 'commands/*.md', 'framework/SKILL.md', 'framework/references/*.md',
            'README.md', 'CONTRIBUTING.md']


def need(condition, what):
    if not condition:
        sys.exit('anchor missing: ' + what)


def lines_of(root, rel):
    path = os.path.join(root, rel)
    need(os.path.isfile(path), 'file ' + rel)
    with open(path, encoding='utf-8', newline='') as handle:
        return handle.read().split('\n')


def put(root, rel, lines):
    with open(os.path.join(root, rel), 'w', encoding='utf-8', newline='') as handle:
        handle.write('\n'.join(lines))


def note(out, **values):
    for key, value in values.items():
        with open(os.path.join(out, key), 'w', encoding='utf-8') as handle:
            handle.write(str(value))


def section(lines, rel):
    """(heading index, index after the section Lessons)."""
    heading = r'## Lessons$' if rel == ORCH else r'## \d+\.\d+ Lessons$'
    starts = [i for i, l in enumerate(lines) if re.match(heading, l.rstrip())]
    need(starts, 'the section Lessons of ' + rel)
    start, fenced = starts[0], False
    end = start + 1
    while end < len(lines):
        if lines[end].lstrip().startswith(BT * 3):
            fenced = not fenced
        elif not fenced and re.match(r'##? ', lines[end]):
            break
        end += 1
    return start, end


def span(lines, rel):
    """The section of a reference or of the orchestrator skill, else the whole file."""
    if rel in (REF, ORCH):
        return section(lines, rel)
    return 0, len(lines)


def brief(lines, rel, head):
    """(first index, index after the last) of one copy of a brief line."""
    start, end = section(lines, rel)
    found = [i for i in range(start, end) if lines[i].lstrip().startswith(head)]
    need(len(found) == 1, 'one line "%s" in the section of %s' % (head, rel))
    first = found[0]
    after = first + 1
    while (after < end and lines[after].strip() and not lines[after].lstrip().startswith('Lessons, ')
           and not lines[after].lstrip().startswith(BT * 3)):
        after += 1
    return first, after


# -- the row table ------------------------------------------------------------
def marker_replaced(root, out, marker, position):
    lines = lines_of(root, PHASES)
    data = [i for i, l in enumerate(lines) if l and not l.startswith('#')]
    header = lines[data[0]].split('\t')
    need('marker' in header and 'code' in header, 'the columns code and marker of ' + PHASES)
    at, code_at = header.index('marker'), header.index('code')
    rows = [i for i in data[1:] if lines[i].split('\t')[at] not in ('-', 'exists')]
    need(rows, 'rows with a marker')
    row = rows[-1] if position == 'last' else rows[int(position)]
    cells = lines[row].split('\t')
    need(cells[at] != marker, 'a marker that differs')
    cells[at] = marker
    lines[row] = '\t'.join(cells)
    put(root, PHASES, lines)
    note(out, line=row + 1, code=cells[code_at])


# -- lines with fields --------------------------------------------------------
# A template may be wrapped over several lines, so these search the whole text.
def flex(piece):
    # that text, any run of white space matching any other
    return ''.join(r'\s+' if p.isspace() else re.escape(p) for p in re.split(r'(\s+)', piece) if p)


def field_matches(text, rel, kind):
    lines = text.split('\n')
    start, end = span(lines, rel)
    pattern = r'\b' + kind + r':(?:\s+[a-z-]+=[^\s' + BT + r']+)+'
    found = [m for m in re.finditer(pattern, text) if start <= text.count('\n', 0, m.start()) < end]
    need(found, 'a %s line with fields in %s' % (kind, rel))
    return found


def field_edit(root, out, rel, kind, old, new='', which='0', alone=''):
    # In one line with fields, replace a piece of the fields.
    text = '\n'.join(lines_of(root, rel))
    found = field_matches(text, rel, kind)
    if alone:
        found = [m for m in found if not text[text.rfind('\n', 0, m.start()) + 1:m.start()].strip()]
        need(found, 'a %s line on its own in %s' % (kind, rel))
    need(int(which) < len(found), '%s line number %s in %s' % (kind, which, rel))
    match = found[int(which)]
    body, count = re.subn(flex(old), lambda _: new, match.group(0), count=1)
    need(count == 1, 'the text "%s" in the %s line of %s' % (old, kind, rel))
    put(root, rel, (text[:match.start()] + body + text[match.end():]).split('\n'))
    note(out, line=text.count('\n', 0, match.start()) + 1)


def field_count(root, out, rel, kind):
    note(out, count=len(field_matches('\n'.join(lines_of(root, rel)), rel, kind)))


def fields_removed(root, out, kind, *rels):
    # Every line with fields of that kind keeps only the bare word.
    for rel in rels:
        text = '\n'.join(lines_of(root, rel))
        for match in reversed(field_matches(text, rel, kind)):
            text = text[:match.start()] + kind + ':' + text[match.end():]
        put(root, rel, text.split('\n'))


def same_first_line_edit(root, out, old, new=''):
    for rel in (REF, ORCH):
        lines = lines_of(root, rel)
        start, end = brief(lines, rel, FIRST)
        block, count = re.subn(flex(old), lambda _: new, '\n'.join(lines[start:end]), count=1)
        need(count == 1, 'the text "%s" in the first brief line of %s' % (old, rel))
        lines[start:end] = block.split('\n')
        put(root, rel, lines)


# -- the two copies of the brief lines ----------------------------------------
def brief_word(root, out, which, old, new, both=''):
    head = FIRST if which == 'first' else LATER
    pattern = r'\s+'.join(re.escape(w) for w in old.split())
    for rel in ((ORCH, REF) if both else (ORCH,)):
        lines = lines_of(root, rel)
        start, end = brief(lines, rel, head)
        block, count = re.subn(pattern, new, '\n'.join(lines[start:end]))
        need(count == 1, 'the words "%s" once in the %s brief line of %s' % (old, which, rel))
        lines[start:end] = block.split('\n')
        put(root, rel, lines)
        if rel == ORCH:
            note(out, line=start + 1)


def brief_wrapped(root, out, which):
    head = FIRST if which == 'first' else LATER
    lines = lines_of(root, ORCH)
    start, end = brief(lines, ORCH, head)
    cut = lines[start].find(' ', len(head) + 10)
    need(cut > 0, 'a place to wrap the brief line')
    lines[start:start + 1] = [lines[start][:cut], '   ' + lines[start][cut + 1:]]
    put(root, ORCH, lines)


def brief_removed(root, out, which, *rels):
    head = FIRST if which == 'first' else LATER
    for rel in rels:
        lines = lines_of(root, rel)
        start, end = brief(lines, rel, head)
        del lines[start:end]
        put(root, rel, lines)


def heading_renamed(root, out, rel):
    lines = lines_of(root, rel)
    start = section(lines, rel)[0]
    lines[start] = lines[start].replace('Lessons', 'Notes')
    put(root, rel, lines)


# -- the sentence about hooks -------------------------------------------------
def guidance(root):
    found = []
    for pattern in GUIDANCE:
        found += sorted(glob.glob(os.path.join(root, pattern)))
    return [os.path.relpath(p, root) for p in found]


def paragraph_added(root, out, rel, sentence):
    lines = lines_of(root, rel)
    while lines and not lines[-1]:
        lines.pop()
    lines += ['', sentence, '']
    put(root, rel, lines)
    note(out, line=len(lines) - 1)


def true_sentence_removed(root, out):
    total = 0
    for rel in guidance(root):
        lines = lines_of(root, rel)
        text, count = re.subn(TRUE_SENTENCE, '', '\n'.join(lines))
        if count:
            total += count
            put(root, rel, text.split('\n'))
    need(total >= 1, 'the sentence that no hook checks the block')


def filled_and_bare_lines(root, out):
    rel = 'skills/red-tests/SKILL.md'
    paragraph_added(root, out, rel, 'LESSONS: wave=w12 topics=design applied=none set-aside=none unread=0')
    paragraph_added(root, out, rel, 'Search the report for ' + BT + 'LESSONS:' + BT + ' and ' + BT + 'MISSES:' + BT + '.')


if __name__ == '__main__':
    globals()[sys.argv[1]](sys.argv[2], sys.argv[3], *sys.argv[4:])
PY
export BLKTOOL="$LESSONS_TMP/blktool.py"
NOTES="$LESSONS_TMP/notes"
mkdir -p "$NOTES"

REF=framework/references/03-wave-pipeline.md
ORCH=skills/wave-orchestrator/SKILL.md
TEET=skills/teet-verify/SKILL.md
declare -a SKILLS=(ac-writer design-reviewer red-tests green-impl teet-verify benefit-contract)

root=""
label=""

begin() {
  label="$1"
  rm -f "$NOTES"/* 2>/dev/null
  root="$(lessons_scratch "${COPIED[@]}" "${LESSONS_GUIDANCE[@]}")" || { fail "planted fault $label: no scratch copy"; return 1; }
  lessons_copy_clean "$root" block || { fail "planted fault $label: copy not clean"; return 1; }
}

plant() {
  # plant <function of blktool> [arguments] -- edits the scratch copy.
  BLK_ARGS="$(printf '%s\n' "$@")" BLK_NOTES="$NOTES" lessons_plant "$root" <<'PY' || { fail "planted fault $label: not planted"; return 1; }
import os, subprocess, sys
args = os.environ["BLK_ARGS"].split("\n")
sys.exit(subprocess.call([sys.executable, "-I", os.environ["BLKTOOL"], args[0], sys.argv[1], os.environ["BLK_NOTES"]] + args[1:]))
PY
}

noted() { cat "$NOTES/$1" 2>/dev/null || { fail "planted fault $label: the plant did not note $1"; return 1; }; }

verdict() {
  # verdict <code> <file> [<line>]
  lessons_run "$root" block
  lessons_expect_fault block "$@" || fail "planted fault $label: want exactly one $*"
}

two_faults() {
  # two_faults <code> <file> <file>
  lessons_run "$root" block
  lessons_expect_faults block 2 "$1" || { fail "planted fault $label: want two lines of $1"; return; }
  lessons_expect_has_fault "$1" "$2" || fail "planted fault $label: no $1 for $2"
  lessons_expect_has_fault "$1" "$3" || fail "planted fault $label: no $1 for $3"
}

names() { lessons_expect_names "$@" || fail "planted fault $label: the message does not name $*"; }

clean() {
  lessons_run "$root" block
  lessons_expect_clean block || fail "input that must pass, $label: mode block is not clean"
}

# ---- inputs that must pass ---------------------------------------------------
pass_wrapped_copy() {
  local which
  for which in first later; do
    begin "one copy of the $which brief line wrapped" || return
    plant brief_wrapped "$which" || return
    clean
  done
}

pass_same_word_in_both_copies() {
  # the text itself is pinned by the contract table; this mode compares only
  begin "the same word changed in both copies" || return
  plant brief_word later "against each applied entry" "against every applied entry" both || return
  clean
}

pass_filled_and_bare_lines() {
  begin "a filled line with none and a bare mention" || return
  plant filled_and_bare_lines || return
  clean
}

# ---- markers of the row table ------------------------------------------------
marker_fault() {
  # marker_fault <label> <marker> <row position> <form>
  begin "$1" || return
  plant marker_replaced "$2" "$3" || return
  verdict blk-marker hooks/phases.tsv "$(noted line)"
  names "$(noted code)" "$4"
}

unread_fault() {
  # unread_fault <label> <marker> <row position>
  begin "$1" || return
  plant marker_replaced "$2" "$3" || return
  verdict blk-marker-unread hooks/phases.tsv "$(noted line)"
  names "$(noted code)"
}

# ---- lines with fields -------------------------------------------------------
plant_72_skill_field() {
  begin "F72 a skill with a missing field" || return
  plant field_edit skills/red-tests/SKILL.md LESSONS " unread=<n>" "" || return
  verdict blk-fields skills/red-tests/SKILL.md "$(noted line)"
}

plant_72_field_order() {
  begin "F72 the fields in another order" || return
  plant field_edit skills/green-impl/SKILL.md LESSONS "applied=<ids> set-aside=<ids>" "set-aside=<ids> applied=<ids>" || return
  verdict blk-fields skills/green-impl/SKILL.md "$(noted line)"
}

plant_72_reference_field() {
  begin "F72 a missing field in the block of the reference" || return
  plant field_edit "$REF" LESSONS " unread=<n>" "" 0 alone || return
  verdict blk-fields "$REF" "$(noted line)"
}

plant_72_orchestrator_field() {
  begin "F72 a missing field in both copies of the first brief line" || return
  plant same_first_line_edit " unread=<n>" "" || return
  two_faults blk-fields "$REF" "$ORCH"
}

plant_73_no_wave() {
  begin "F73 a skill line without wave=" || return
  plant field_edit skills/green-impl/SKILL.md LESSONS "wave=<id> " "" || return
  verdict blk-wave skills/green-impl/SKILL.md "$(noted line)"
}

plant_C20_skill_without_line() {
  local skill
  for skill in "${SKILLS[@]}"; do
    begin "C20 $skill without the LESSONS line" || return
    plant fields_removed LESSONS "skills/$skill/SKILL.md" || return
    verdict blk-line-missing "skills/$skill/SKILL.md" 0
    names LESSONS
  done
}

plant_C20_sections_without_line() {
  begin "C20 both sections without a LESSONS line" || return
  plant fields_removed LESSONS "$REF" "$ORCH" || return
  two_faults blk-line-missing "$REF" "$ORCH"
}

plant_C20_no_misses_line() {
  local file
  for file in "$REF" "$TEET"; do
    begin "C20 $file without a MISSES line" || return
    plant fields_removed MISSES "$file" || return
    verdict blk-line-missing "$file" 0
    names MISSES
  done
}

plant_75_misses_in_the_reference() {
  local total i
  begin "F75 count the MISSES lines of the reference" || return
  python3 -I "$BLKTOOL" field_count "$root" "$NOTES" "$REF" MISSES || { fail "planted fault F75: no MISSES line in the reference"; return; }
  total="$(noted count)" || return
  # the line of the recorder and the line of the cleanup agent at the least
  [ "$total" -ge 2 ] || { fail "planted fault F75: want two or more MISSES lines in the reference, found $total"; return; }
  for ((i = 0; i < total; i++)); do
    begin "F75 a missing field in MISSES line $i of the reference" || return
    plant field_edit "$REF" MISSES " single=<n>" "" "$i" || return
    verdict blk-misses "$REF" "$(noted line)"
  done
}

plant_75_misses_in_teet() {
  begin "F75 a missing field in the MISSES line of teet-verify" || return
  plant field_edit "$TEET" MISSES " single=<n>" "" || return
  verdict blk-misses "$TEET" "$(noted line)"
}

plant_75_misses_order() {
  begin "F75 the MISSES fields in another order" || return
  plant field_edit "$TEET" MISSES "new=<n> known=<n>" "known=<n> new=<n>" || return
  verdict blk-misses "$TEET" "$(noted line)"
}

# ---- the two copies of the brief lines ----------------------------------------
plant_74_first_line_differs() {
  begin "F74 one word of the first brief line" || return
  plant brief_word first "trigger matches this work" "trigger matches this task" || return
  verdict blk-brief-differs "$ORCH" "$(noted line)"
  names work task
}

plant_74_later_line_differs() {
  begin "F74 one word of the later brief line" || return
  plant brief_word later "Check the work against" "Check the change against" || return
  verdict blk-brief-differs "$ORCH" "$(noted line)"
  names work change
}

plant_C21_one_copy_removed() {
  local file
  for file in "$ORCH" "$REF"; do
    begin "C21 the later brief line removed from $file" || return
    plant brief_removed later "$file" || return
    verdict blk-brief-missing "$file" 0
  done
  # the reference has a LESSONS line beside this one, so only one rule can fail
  begin "C21 the first brief line removed from the reference" || return
  plant brief_removed first "$REF" || return
  verdict blk-brief-missing "$REF" 0
}

plant_C21_both_copies_removed() {
  begin "C21 both copies removed" || return
  plant brief_removed later "$REF" "$ORCH" || return
  two_faults blk-brief-missing "$REF" "$ORCH"
}

plant_C22_section_missing() {
  local file
  for file in "$REF" "$ORCH"; do
    begin "C22 the section Lessons of $file under another heading" || return
    plant heading_renamed "$file" || return
    verdict blk-section "$file" 0
  done
}

# ---- the sentence about hooks ---------------------------------------------------
plant_76_hook_claim() {
  begin "F76 a sentence that claims a hook" || return
  plant paragraph_added README.md "A hook checks the LESSONS block." || return
  verdict blk-hook-claim README.md "$(noted line)"
}

plant_76_hook_claim_other_form() {
  begin "F76 a claim with a capital and a longer word" || return
  plant paragraph_added commands/wave-start.md "Hooks check the LESSONS block." || return
  verdict blk-hook-claim commands/wave-start.md "$(noted line)"
}

plant_77_true_sentence_removed() {
  begin "F77 the sentence that no hook checks the block removed" || return
  plant true_sentence_removed || return
  verdict blk-hook-missing "$REF" 0
}

pass_wrapped_copy
pass_same_word_in_both_copies
pass_filled_and_bare_lines

# each of the six line forms, and both ways of writing the four that have two
marker_fault "F66 marker on a LESSONS line" '^LESSONS:' 0 LESSONS
marker_fault "F66 marker on a filled LESSONS line" '^LESSONS: wave=w[0-9]' 1 LESSONS
marker_fault "F66 marker on a LESSONS template" '^LESSONS: wave=<' 2 LESSONS
marker_fault "F67 marker on an L- id line" '^L-[0-9]+' 3 "L- id"
marker_fault "F68 marker on a P- id line" '^P-[0-9]+' 4 "P- id"
marker_fault "F69 marker on a MISSES line" '^MISSES:' 5 MISSES
marker_fault "F69 marker on a filled MISSES line" '^MISSES: total=[0-9]' 6 MISSES
marker_fault "F69 marker on a MISSES template" '^MISSES: total=<' 7 MISSES
marker_fault "F70 marker on a Subjects line" '^Subjects:' 8 Subjects
marker_fault "F70 marker on a filled Subjects line" '^Subjects: data-sync' 9 Subjects
marker_fault "F70 marker on a Subjects template" '^Subjects: <' 10 Subjects
marker_fault "F71 marker on a CLEANUP line" '^CLEANUP' 11 CLEANUP
marker_fault "F71 marker on a filled CLEANUP line" '^CLEANUP wave=w[0-9]' 12 CLEANUP
marker_fault "F71 marker on a CLEANUP template in the last row" '^CLEANUP wave=<' last CLEANUP
unread_fault "C23 a marker with a named class" '^[[:digit:]]+' 0
unread_fault "C23 a marker that does not compile" '^(' last
# A marker that the pattern engine cannot take, or takes with a warning, is
# unread; so is one that the hooks' engine reads as something else.
unread_fault "a marker with a repetition that is too large" 'a{99999999999}' 0
unread_fault "a marker that compiles with a warning" '[[(]x' 0
unread_fault "a marker with a word start of the other engine" '\<LESSONS:' 0
unread_fault "a marker with a word end of the other engine" 'CLEANUP\>' 0
unread_fault "a marker with a text start of the other engine" '\`LESSONS:' 0
unread_fault "a marker with a text end of the other engine" "unread=<n>\\'" 0
# An inline flag in the middle is an error from 3.11 on and only a warning
# before; a python3.8, where there is one, shows the older behaviour.
old_python="$(command -v python3.8)" || old_python=""
if [ -z "$old_python" ]; then
  printf 'block: no python3.8 here: skipped: a marker with a flag in the middle\n'
else
  begin 'a marker with a flag in the middle, under 3.8' && plant marker_replaced 'x(?i)y' 0 && {
    "$old_python" -I "$LESSONS_CHECK" --root "$root" block > "$LESSONS_TMP/old-out" 2> "$LESSONS_TMP/old-err" < /dev/null
    command grep -q '^FAULT blk-marker-unread hooks/phases.tsv:' "$LESSONS_TMP/old-out" ||
      fail "planted fault $label: not blk-marker-unread: $(tail -n 1 "$LESSONS_TMP/old-out")"
    [ ! -s "$LESSONS_TMP/old-err" ] || fail "planted fault $label: standard error is not empty"
  }
fi
# The control: an escaped backslash before the same sign is the same to both.
begin 'control, an escaped backslash before an angle bracket' && plant marker_replaced 'a\\<never' 0 && {
  lessons_run "$root" block
  lessons_expect_clean block || fail 'control, an escaped backslash before an angle bracket: the marker is refused'
}

plant_72_skill_field
plant_72_field_order
plant_72_reference_field
plant_72_orchestrator_field
plant_73_no_wave
plant_C20_skill_without_line
plant_C20_sections_without_line
plant_C20_no_misses_line
plant_75_misses_in_the_reference
plant_75_misses_in_teet
plant_75_misses_order
plant_74_first_line_differs
plant_74_later_line_differs
plant_C21_one_copy_removed
plant_C21_both_copies_removed
plant_C22_section_missing
plant_76_hook_claim
plant_76_hook_claim_other_form
plant_77_true_sentence_removed

lessons_done "$rc"
