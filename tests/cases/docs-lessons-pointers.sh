#!/usr/bin/env bash
# tests/cases/docs-lessons-pointers.sh
#
# The mode "pointers" of framework/lessons/check.py: every phase entry of the
# pipeline reference, every phase skill and the orchestrator skill lead to the
# lessons of their topic. First the real files, then the inputs that must pass,
# then one planted fault for every property, each in a fresh scratch copy that
# was clean before the plant. A plant that does not find its anchor fails.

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
lessons_real_clean pointers || { fail "real files: mode pointers did not give a clean result (catalogue, checker or guidance text is missing)"; lessons_done "$rc"; }

# ---- the editor of the guidance copies, for this case only -------------------
cat > "$LESSONS_TMP/ptrtool.py" <<'PY'
import os
import re
import shutil
import sys

REF = 'framework/references/03-wave-pipeline.md'
ORCH = 'skills/wave-orchestrator/SKILL.md'
MAP = 'framework/lessons/topics.tsv'
TOPICS = 'framework/lessons/topics'
COPY = '.wave/lesson-catalogue/topics'
ENTRY = '\u251c\u2500 Phase '
BT = chr(96)


def need(condition, what):
    if not condition:
        sys.exit('anchor missing: ' + what)


def lines_of(root, rel):
    path = os.path.join(root, rel)
    need(os.path.isfile(path), 'file ' + rel)
    with open(path, encoding='utf-8', newline='') as handle:
        return handle.read().split('\n')


def put(root, rel, lines):
    path = os.path.join(root, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='') as handle:
        handle.write('\n'.join(lines))


def note(out, **values):
    """What the verdict of the case needs: one file per value."""
    for key, value in values.items():
        with open(os.path.join(out, key), 'w', encoding='utf-8') as handle:
            handle.write(str(value))


# -- the map ------------------------------------------------------------------
def map_rows(root):
    rows = [l.split('\t') for l in lines_of(root, MAP) if l and not l.startswith('#')]
    need(len(rows) > 1, 'data rows in ' + MAP)
    return rows[1:]


def topic_names(root):
    return [r[0] for r in map_rows(root) if r[0] != '-']


def topic_of_code(root, code):
    for row in map_rows(root):
        if code in row[2].split(','):
            return 'none' if row[1] == 'exempt' else row[0]
    need(False, 'a map row for code ' + code)


# -- the pipeline tree --------------------------------------------------------
def entries(lines):
    """(first index, index after the last, code) of every phase entry."""
    heads = [i for i, l in enumerate(lines) if l.startswith('## 3.1 ')]
    need(heads, 'the heading of section 3.1')
    fences = [i for i, l in enumerate(lines) if i > heads[0] and l.startswith(BT * 3)]
    need(len(fences) >= 2, 'the fenced tree of section 3.1')
    first, last = fences[0], fences[1]
    starts = [i for i in range(first, last) if lines[i].startswith(ENTRY)]
    need(len(starts) > 3, 'phase entries in the tree')
    found = []
    for n, start in enumerate(starts):
        end = starts[n + 1] if n + 1 < len(starts) else last
        text = lines[start].split(':', 1)[1].strip()
        bracket = re.match(r'\[([A-Z0-9-]+)\]', text)
        if bracket:
            code = bracket.group(1)
        elif text.startswith('Version Bump'):
            code = 'VB'
        else:
            need(text.startswith('Git Commit'), 'a code for the entry at line %d' % (start + 1))
            code = 'COMMIT'
        found.append((start, end, code))
    return found


def pointers(lines, start, end):
    return [i for i in range(start, end) if re.sub(r'^[\u2502 ]*', '', lines[i]).startswith('Lessons:')]


def named_pointer(lines, i):
    found = re.search('Lessons: ' + BT + r'([a-z0-9-]+)' + BT, lines[i])
    return found.group(1) if found else None


def entry_with_pointer(lines, want=None, not_code=()):
    for start, end, code in entries(lines):
        if want is not None and code != want:
            continue
        if code in not_code:
            continue
        at = pointers(lines, start, end)
        if len(at) == 1 and (want is not None or named_pointer(lines, at[0])):
            return start, end, code, at[0]
    need(False, 'a phase entry with exactly one Lessons pointer' + (' for ' + want if want else ''))


def pointer_removed(root, out, want=''):
    lines = lines_of(root, REF)
    start, _, code, at = entry_with_pointer(lines, want or None)
    del lines[at]
    put(root, REF, lines)
    note(out, line=start + 1, code=code)


def pointer_other_topic(root, out):
    lines = lines_of(root, REF)
    _, _, code, at = entry_with_pointer(lines)
    old = named_pointer(lines, at)
    new = [t for t in topic_names(root) if t != old][0]
    lines[at] = lines[at].replace(BT + old + BT, BT + new + BT, 1)
    put(root, REF, lines)
    note(out, line=at + 1, old=old, new=new)


def pointer_exempt_given_topic(root, out):
    lines = lines_of(root, REF)
    _, _, code, at = entry_with_pointer(lines, 'CR')
    need(topic_of_code(root, code) == 'none', 'CR as an exempt code of the map')
    need('Lessons: none' in lines[at], 'the pointer none of the CR entry')
    new = topic_names(root)[0]
    lines[at] = lines[at].replace('Lessons: none', 'Lessons: ' + BT + new + BT, 1)
    put(root, REF, lines)
    note(out, line=at + 1, new=new)


def entry_without_code(root, out):
    lines = lines_of(root, REF)
    start = entries(lines)[1][0]
    lines[start:start] = [ENTRY + '18:   Sample step', '\u2502  A step that has no code.', '\u2502']
    put(root, REF, lines)
    note(out, line=start + 1)


def pointer_twice(root, out):
    lines = lines_of(root, REF)
    _, _, code, at = entry_with_pointer(lines)
    lines.insert(at + 1, lines[at])
    put(root, REF, lines)
    note(out, line=at + 2, code=code)


def entry_twice(root, out):
    lines = lines_of(root, REF)
    start, end, code, _ = entry_with_pointer(lines)
    lines[end:end] = lines[start:end]
    put(root, REF, lines)
    note(out, code=code)


def entry_removed(root, out):
    lines = lines_of(root, REF)
    start, end, code, _ = entry_with_pointer(lines, not_code=('UIA', 'VB', 'COMMIT'))
    del lines[start:end]
    put(root, REF, lines)
    note(out, code=code)


# -- the phase skills ---------------------------------------------------------
def skill_rel(skill):
    return 'skills/%s/SKILL.md' % skill


def paragraph(lines, rel):
    """(first index, index after the last) of the lessons paragraph and its table."""
    starts = [i for i, l in enumerate(lines) if re.match(r'\s*(?:- |\d+\. )?\*\*Lessons\.\*\*', l)]
    need(starts, 'the lessons paragraph of ' + rel)
    start = starts[0]
    end = start
    while end < len(lines) and lines[end].strip():
        end += 1
    after = end
    while after < len(lines) and not lines[after].strip():
        after += 1
    if after < len(lines) and lines[after].startswith('|'):
        end = after
        while end < len(lines) and lines[end].startswith('|'):
            end += 1
    return start, end


def named_topic(root, skill):
    """The one topic the paragraph of a skill names by its path."""
    lines = lines_of(root, skill_rel(skill))
    start, end = paragraph(lines, skill_rel(skill))
    names = re.findall(re.escape(COPY) + r'/([a-z0-9-]+)\.md', '\n'.join(lines[start:end]))
    need(names, 'a path below %s in the paragraph of %s' % (COPY, skill))
    return names[0]


def paragraph_removed(root, out, skill):
    rel = skill_rel(skill)
    lines = lines_of(root, rel)
    start, end = paragraph(lines, rel)
    del lines[start:end]
    put(root, rel, lines)


def skill_added_unlisted(root, out):
    need(not os.path.exists(os.path.join(root, 'skills/zz-sample')), 'a free folder name')
    paragraph(lines_of(root, skill_rel('red-tests')), skill_rel('red-tests'))
    shutil.copytree(os.path.join(root, 'skills/red-tests'), os.path.join(root, 'skills/zz-sample'))


def skill_other_topic(root, out):
    rel = skill_rel('red-tests')
    old = named_topic(root, 'red-tests')
    new = named_topic(root, 'green-impl')
    need(old != new, 'two skills with different topics')
    need(os.path.isfile(os.path.join(root, TOPICS, new + '.md')), 'the file of topic ' + new)
    lines = lines_of(root, rel)
    start, end = paragraph(lines, rel)
    block = '\n'.join(lines[start:end])
    block = block.replace('topics/%s.md' % old, 'topics/%s.md' % new)
    block = block.replace(BT + old + BT, BT + new + BT)
    lines[start:end] = block.split('\n')
    put(root, rel, lines)
    note(out, line=start + 1, old=old, new=new)


def topic_file_renamed(root, out, project_copy=''):
    topic = named_topic(root, 'design-reviewer')
    path = os.path.join(root, TOPICS, topic + '.md')
    need(os.path.isfile(path), 'the file of topic ' + topic)
    if project_copy:
        os.makedirs(os.path.join(root, COPY))
        shutil.copy(path, os.path.join(root, COPY, topic + '.md'))
    os.rename(path, os.path.join(root, TOPICS, topic + '-renamed.md'))
    rel = skill_rel('design-reviewer')
    lines = lines_of(root, rel)
    wanted = '%s/%s.md' % (COPY, topic)
    line = [i for i, l in enumerate(lines, 1) if wanted in l][0]
    note(out, line=line, topic=topic)


def topic_other_state(root, out):
    # A topic with entries is emptied, an empty one gets an entry: the real files
    # cover the state it has now, the copy covers the other one.
    topic = named_topic(root, 'red-tests')
    rel = '%s/%s.md' % (TOPICS, topic)
    lines = lines_of(root, rel)
    need(len(lines) > 4, 'the header of topic ' + topic)
    if any(l.startswith('### ') for l in lines):
        body = ['No entries yet.']
    else:
        need('No entries yet.' in lines, 'the empty line of topic ' + topic)
        body = ['### L-9000 must When a sample holds', '- Check: Read the result.',
                '- Why: An unread result can hide a failure.']
    put(root, rel, lines[:4] + body + [''])


def skill_folder_removed(root, out, skill):
    path = os.path.join(root, 'skills', skill)
    need(os.path.isdir(path), 'the folder of skill ' + skill)
    shutil.rmtree(path)


def skill_file_removed(root, out, skill):
    path = os.path.join(root, skill_rel(skill))
    need(os.path.isfile(path), 'the SKILL.md of ' + skill)
    os.rename(path, os.path.join(os.path.dirname(path), 'notes.txt'))


def skill_of_two_rows(root, out, rows='2'):
    """A skill that serves the rows BC and DS, with a table of one or two rows."""
    text = [
        '---',
        'name: deploy-verify',
        'description: A sample skill that serves two rows.',
        '---',
        '',
        '# Sample',
        '',
        '**Lessons.** Follow the ' + BT + 'Lessons' + BT + ' line of your brief. If there is none, search the '
        'topic of your row in ' + BT + '.wave/lesson-catalogue/topics/' + BT + ' and read only the entries '
        'whose trigger matches.',
        '',
        '| Row | Topic |',
        '|---|---|',
    ]
    for code in ['BC', 'DS'][:int(rows)]:
        text.append('| %s%s%s | %s%s%s |' % (BT, code, BT, BT, topic_of_code(root, code), BT))
    need(topic_of_code(root, 'BC') != topic_of_code(root, 'DS'), 'two rows with different topics')
    put(root, skill_rel('deploy-verify'), text + [''])


# -- the orchestrator skill ---------------------------------------------------
def section(lines):
    starts = [i for i, l in enumerate(lines) if l.rstrip() == '## Lessons']
    need(starts, 'the section Lessons of ' + ORCH)
    start, fenced = starts[0], False
    end = start + 1
    while end < len(lines):
        if lines[end].lstrip().startswith(BT * 3):
            fenced = not fenced
        elif not fenced and re.match(r'##? ', lines[end]):
            break
        end += 1
    return start, end


def section_word_replaced(root, out, pattern, new, keep=''):
    lines = lines_of(root, ORCH)
    start, end = section(lines)
    block, count = re.subn(pattern, new, '\n'.join(lines[start:end]), flags=re.I)
    need(count >= 1, 'the words %s in the section Lessons' % pattern)
    need(not keep or keep in block, keep + ' still in the section')
    lines[start:end] = block.split('\n')
    put(root, ORCH, lines)
    note(out, line=start + 1)


def map_name_removed(root, out):
    section_word_replaced(root, out, r'topics\.tsv', 'the map')


def kind_word_removed(root, out):
    section_word_replaced(root, out, r'\borchestrator\b', 'other', 'topics.tsv')


def section_removed(root, out):
    lines = lines_of(root, ORCH)
    start, end = section(lines)
    del lines[start:end]
    put(root, ORCH, lines)


if __name__ == '__main__':
    globals()[sys.argv[1]](sys.argv[2], sys.argv[3], *sys.argv[4:])
PY
export PTRTOOL="$LESSONS_TMP/ptrtool.py"
NOTES="$LESSONS_TMP/notes"
mkdir -p "$NOTES"

REF=framework/references/03-wave-pipeline.md
ORCH=skills/wave-orchestrator/SKILL.md

root=""
label=""

begin() {
  label="$1"
  rm -f "$NOTES"/* 2>/dev/null
  root="$(lessons_scratch "${COPIED[@]}" "${LESSONS_GUIDANCE[@]}")" || { fail "planted fault $label: no scratch copy"; return 1; }
  lessons_copy_clean "$root" pointers || { fail "planted fault $label: copy not clean"; return 1; }
}

plant() {
  # plant <function of ptrtool> [arguments] -- edits the scratch copy.
  PTR_ARGS="$(printf '%s\n' "$@")" PTR_NOTES="$NOTES" lessons_plant "$root" <<'PY' || { fail "planted fault $label: not planted"; return 1; }
import os, subprocess, sys
args = os.environ["PTR_ARGS"].split("\n")
sys.exit(subprocess.call([sys.executable, "-I", os.environ["PTRTOOL"], args[0], sys.argv[1], os.environ["PTR_NOTES"]] + args[1:]))
PY
}

noted() { cat "$NOTES/$1" 2>/dev/null || { fail "planted fault $label: the plant did not note $1"; return 1; }; }

verdict() {
  # verdict <code> <file> [<line>]
  lessons_run "$root" pointers
  lessons_expect_fault pointers "$@" || fail "planted fault $label: want exactly one $*"
}

names() { lessons_expect_names "$@" || fail "planted fault $label: the message does not name $*"; }

clean() {
  # clean [options...] -- the run on the scratch copy must report nothing.
  lessons_run "$root" "$@" pointers
  lessons_expect_clean pointers || fail "input that must pass, $label: mode pointers is not clean"
}

# ---- inputs that must pass ---------------------------------------------------
pass_skill_of_two_rows() {
  begin "a skill that serves two rows" || return
  plant skill_of_two_rows || return
  clean --serves deploy-verify=BC,DS
}

pass_named_topic_empty_and_full() {
  begin "a skill whose topic is in the other state, empty or full" || return
  plant topic_other_state || return
  clean
}

# ---- the phase entries of the pipeline reference -------------------------------
plant_57_pointer_removed() {
  begin "F57 one pointer removed" || return
  plant pointer_removed || return
  verdict ptr-missing "$REF" "$(noted line)"
  names "$(noted code)"
}

plant_57_pointer_removed_from_a_title_entry() {
  begin "F57 pointer removed from the entry without a bracketed code" || return
  plant pointer_removed VB || return
  verdict ptr-missing "$REF" "$(noted line)"
  names VB
}

plant_58_other_topic() {
  begin "F58 one pointer with another topic" || return
  plant pointer_other_topic || return
  verdict ptr-topic "$REF" "$(noted line)"
  names "$(noted old)" "$(noted new)"
}

plant_58_topic_for_an_exempt_row() {
  begin "F58 a topic on the pointer of an exempt row" || return
  plant pointer_exempt_given_topic || return
  verdict ptr-topic "$REF" "$(noted line)"
  names "$(noted new)" none
}

plant_65_entry_without_code() {
  begin "F65 an entry that cannot be tied to a row" || return
  plant entry_without_code || return
  verdict ptr-entry-unknown "$REF" "$(noted line)"
  names "Sample step"
}

plant_C16_two_pointers() {
  begin "C16 two pointers in one entry" || return
  plant pointer_twice || return
  verdict ptr-twice "$REF" "$(noted line)"
  names "$(noted code)"
}

plant_C16_two_entries() {
  begin "C16 two entries for one code" || return
  plant entry_twice || return
  # which line of the later entry is named is not fixed, so only the file is
  verdict ptr-twice "$REF"
  names "$(noted code)"
}

plant_C17_entry_removed() {
  begin "C17 a row without a phase entry" || return
  plant entry_removed || return
  verdict ptr-row-no-entry "$REF" 0
  names "$(noted code)"
}

# ---- the phase skills ----------------------------------------------------------
plant_59_no_paragraph() {
  begin "F59 a skill without the paragraph" || return
  plant paragraph_removed red-tests || return
  verdict ptr-skill-paragraph skills/red-tests/SKILL.md 0
  names red-tests
}

plant_60_unlisted_skill() {
  begin "F60 a skill folder that is not in the list" || return
  plant skill_added_unlisted || return
  verdict ptr-skill-unlisted skills/zz-sample 0
  names zz-sample
}

plant_61_other_skills_topic() {
  begin "F61 a skill with the topic of another skill" || return
  plant skill_other_topic || return
  verdict ptr-skill-topic skills/red-tests/SKILL.md "$(noted line)"
  names "$(noted old)" "$(noted new)"
}

plant_61_second_row_left_out() {
  begin "F61 a skill of two rows that names one topic" || return
  plant skill_of_two_rows 1 || return
  lessons_run "$root" --serves deploy-verify=BC,DS pointers
  lessons_expect_fault pointers ptr-skill-topic skills/deploy-verify/SKILL.md || fail "planted fault $label: want exactly one ptr-skill-topic"
}

plant_62_renamed_topic_file() {
  begin "F62 a renamed topic file" || return
  plant topic_file_renamed || return
  verdict ptr-skill-path skills/design-reviewer/SKILL.md "$(noted line)"
  names "$(noted topic).md"
}

plant_62_project_copy_does_not_count() {
  begin "F62 a renamed topic file that a project copy still holds" || return
  plant topic_file_renamed copy || return
  verdict ptr-skill-path skills/design-reviewer/SKILL.md "$(noted line)"
}

plant_C18_folder_removed() {
  begin "C18 a listed skill without its folder" || return
  plant skill_folder_removed benefit-contract || return
  verdict ptr-skill-missing skills/benefit-contract 0
  names benefit-contract
}

plant_C18_file_removed() {
  begin "C18 a listed skill without its SKILL.md" || return
  plant skill_file_removed benefit-contract || return
  verdict ptr-skill-missing skills/benefit-contract 0
  names benefit-contract
}

# ---- the orchestrator skill ----------------------------------------------------
plant_63_map_not_named() {
  begin "F63 topics.tsv removed from the section" || return
  plant map_name_removed || return
  verdict ptr-orch-map "$ORCH" "$(noted line)"
}

plant_64_kind_word_removed() {
  begin "F64 the word orchestrator removed" || return
  plant kind_word_removed || return
  verdict ptr-orch-kind "$ORCH" "$(noted line)"
}

plant_C19_section_removed() {
  begin "C19 the section Lessons removed" || return
  plant section_removed || return
  verdict ptr-orch-section "$ORCH" 0
}

pass_skill_of_two_rows
pass_named_topic_empty_and_full

plant_57_pointer_removed
plant_57_pointer_removed_from_a_title_entry
plant_58_other_topic
plant_58_topic_for_an_exempt_row
plant_65_entry_without_code
plant_C16_two_pointers
plant_C16_two_entries
plant_C17_entry_removed
plant_59_no_paragraph
plant_60_unlisted_skill
plant_61_other_skills_topic
plant_61_second_row_left_out
plant_62_renamed_topic_file
plant_62_project_copy_does_not_count
plant_C18_folder_removed
plant_C18_file_removed
plant_63_map_not_named
plant_64_kind_word_removed
plant_C19_section_removed

lessons_done "$rc"
