#!/usr/bin/env bash
# tests/cases/benefit-known-mistake-reaches-the-work.sh
#
# The benefit criterion: a user who hands over an ordinary feature finds the
# finished work already guarded against a costly mistake that was made before
# and that the user never mentioned. This case is its offline stand-in. For
# three such mistakes and for each mode it starts a wave in a scratch project
# with the real start script, takes the text an agent is really given, opens
# only the files which that text names INSIDE THE PROJECT, and asks two things:
# is there a warning about the mistake, and does the text say what to do with it?
#
#   full  the brief line of the orchestrator skill, filled from the brief file
#         that the start wrote and from the phase entries of [AC] and [ACB]
#   demo  the skill ac-writer, without a brief line
#   solo  the solo paragraph of the start command
#
# WHERE A SUBJECT TOPIC LIES is not written out for every agent. The reader takes
# the folder from a path of a topic file that the text names (full and demo); a
# text that names none (solo) must name the brief file, and the folder is then
# the one of its 'topics:' line. That an agent does read that line, when its
# text names the brief file for another line of it, is the reader's assumption:
# only a live solo run proves it.
#
# A name that leads into the plugin folder counts as not delivered: an agent may
# not be allowed to read there. One of the mistakes belongs to the topic of the
# phase, two belong to subjects that a reader of the task would choose. Solo
# reads only the topics it chooses, so it is asked about the two subjects: eight
# benefit checks in all.
#
# THE CONTROL: a mistake that the plugin warns of with or without lessons (a
# list that hides its last item) must be found by the same reader, in full and in
# demo. So a red benefit check means "nobody is told", not "the reader is
# broken". The solo text warns of no such mistake, so solo has no control.
#
# THE PLANTED FAULTS: each one breaks one link in a fresh copy and must turn
# exactly the checks red that depend on that link, no fewer and no more.
#
# THE WORDS of the three mistakes stand in the reader below. Whoever rewrites one
# of the three entries keeps its meaning and, if need be, changes the words here.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh" || exit 1

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"

rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

if ! command -v python3 >/dev/null 2>&1; then
  printf 'RAN %s python3=absent\n' "$name" >> "$log"
  fail "python3 is not on PATH; this case cannot run without it"
  exit 1
fi

work="$LESSONS_TMP/benefit"
mkdir -p "$work"
walker="$work/walk.py"

ALL_FULL="full-queue full-typing full-resume"
ALL_DEMO="demo-queue demo-typing demo-resume"
ALL_SOLO="solo-queue solo-typing"
CONTROLS="full-list demo-list"

cat > "$walker" <<'PY'
"""walk.py <plugin tree> <folder with the projects full, demo and solo>

Prints one line for each check: "ok <check>" or "FAIL <check>: <reason>".
Exit 0 when all are ok, 1 when one is not, 3 when the reader itself broke."""
import os
import pathlib
import re
import sys

tree = pathlib.Path(sys.argv[1]).resolve()
projects = pathlib.Path(sys.argv[2]).resolve()

# check -> what goes wrong, words that one warning must hold together, and the
# subject topic that a reader of the task would choose (None: topic of the phase)
MISTAKES = {
    "queue": ("failed background work is put back in the queue for ever",
              [r"\bqueue\b", r"\b(?:attempts?|retries)\b", r"\b(?:never succeed|permanent)\b"], "data-sync"),
    "typing": ("a late server reply wipes what the user is typing",
               [r"\b(?:typing|typed)\b", r"\b(?:reply|response)\b", r"\b(?:form|field)\b"], "ui-forms"),
    "resume": ("a run resumed in the middle lacks the result of an earlier step",
               [r"\bresumes?\b", r"\bearlier step\b", r"\b(?:refusal|refuse[sd]?|repeat)\b"], None),
}
CONTROL = ("a list with a limit hides its last item",
           [r"\b(?:list|picker)\b", r"\blimit", r"\bbeyond the limit\b"])
# what the text must say that a match becomes
DUTY = {
    "full": "Turn each matching check into a criterion or a negative case",
    "demo": "Turn each matching check into a criterion or a negative case",
    "solo": "Do each matching check before you report the task as done",
}
COPY = ".wave/lesson-catalogue"


def rd(path):
    return path.read_text(encoding="utf-8") if path.is_file() else ""


def fold(text):
    return re.sub(r"\s+", " ", text).strip()


def passages(text):
    return [fold(p) for p in re.split(r"\n\s*\n|\n\s*(?:[-*]|\d+\.) ", text) if p.strip()]


def phase_entry(code):
    """One phase entry of the pipeline, without the margin of the tree."""
    text = rd(tree / "framework/references/03-wave-pipeline.md")
    found = re.search(r"^├─ Phase [\d.]+: +\[" + code + r"\].*?(?=^├─ Phase )", text, re.M | re.S)
    return re.sub(r"(?m)^[│├─]+ ?", "", found.group(0)) if found else ""


def given(mode, project, why):
    """The text the agent of this mode is handed; notes in why what it lacks."""
    if mode == "demo":
        return rd(tree / "skills/ac-writer/SKILL.md")
    if mode == "solo":
        text = rd(tree / "commands/wave-start.md")
        start = text.find("\x60solo\x60 mode is for")
        end = text.find("Begin now.", start)
        return text[start:end] if 0 <= start < end else ""
    entry, second = phase_entry("AC"), phase_entry("ACB")
    if not entry or not second:
        return ""
    # The 'Lessons:' line of an entry only reminds the orchestrator to fill the
    # brief line, so it is not counted among the duties it copies from the entry.
    duties = "\n\n".join(re.sub(r"\bLessons: \x60.*", "", e, flags=re.S) for e in (entry, second))
    line = re.search(r"^[> ]*(Lessons, first reader:.*)$", rd(tree / "skills/wave-orchestrator/SKILL.md"), re.M)
    if not line:
        why.append("the orchestrator skill has no brief line 'Lessons, first reader:', so no brief sends an agent anywhere")
        return duties
    pointer = re.search(r"\bLessons: \x60([a-z0-9-]+)\x60\.?(.*)", fold(entry))
    if not pointer:
        why.append("the phase entry [AC] has no 'Lessons:' line, so the brief line cannot be filled")
        return duties
    values = dict(re.findall(r"^([a-z ]+): (.+)$", rd(project / ".wave/lessons-brief.md"), re.M))
    if not values.get("topics", "").startswith("/") or not values.get("project lessons", "").startswith("/"):
        why.append("the start of the wave wrote no .wave/lessons-brief.md with absolute paths, so the brief line cannot be filled")
        return duties
    brief = line.group(1)
    for slot, value in (("<topic file>", os.path.join(values["topics"], pointer.group(1) + ".md")),
                        ("<project lessons file>", values["project lessons"]),
                        ("<Sentences of the phase entry.>", pointer.group(2).strip())):
        if slot not in brief:
            why.append("the brief line has no slot " + slot)
        brief = brief.replace(slot, value, 1)
    return duties + "\n\n" + brief


def named_files(text, project, why):
    """The files inside the project that the text names and that exist."""
    files, named = [], False
    for ref in re.findall(r"[\w./${}-]+\.(?:md|tsv)\b", text):
        about_lessons = "lesson" in ref
        path = pathlib.Path(os.path.normpath(project / ref))
        if ref.startswith("${CLAUDE_PLUGIN_ROOT}") or ref.startswith("../") or tree in path.parents or "framework/lessons/" in ref:
            if about_lessons:
                named = True
                why.append(ref + " leads into the plugin folder, where an agent may not be allowed to read")
            continue
        if COPY in ref:
            named = True
        if project not in path.parents:
            continue
        if path.is_file():
            files.append(path)
        elif COPY in ref:
            why.append(ref + " does not exist in the project")
    if not named and not why:
        why.append("the text names no file of a lesson catalogue")
    return files


def topic_folder(text, project, why):
    """Where the text says that the topic files lie, or None."""
    for ref in re.findall(r"[\w./${}-]+\.md\b", text):
        path = pathlib.Path(os.path.normpath(project / ref))
        if COPY in ref and project in path.parents and path.parent != project / COPY:
            return path.parent
    if ".wave/lessons-brief.md" not in text:
        why.append("the text names no topic file and no brief file, so it does not say where a subject topic lies")
        return None
    line = re.search(r"^topics: (/.+)$", rd(project / ".wave/lessons-brief.md"), re.M)
    folder = pathlib.Path(os.path.normpath(line.group(1))) if line else None
    if folder is None or project not in folder.parents or not folder.is_dir():
        why.append("the brief file has no topics line that names a folder of the project")
        return None
    return folder


def reached(files, subject, folder, why):
    """The passages an agent finds in those files, and in the topic it chooses."""
    files = list(dict.fromkeys(files))
    if subject:
        for table in [f for f in files if f.name == "topics.tsv"]:
            rows = [r.split("\t") for r in rd(table).splitlines()]
            if not any(len(r) == 4 and r[0] == subject and r[3].endswith("?") for r in rows):
                why.append("topics.tsv asks no question that leads to the topic " + subject)
            elif folder and (folder / (subject + ".md")).is_file():
                files.append(folder / (subject + ".md"))
            elif folder:
                why.append(str(folder / (subject + ".md")) + " does not exist")
    out = []
    for path in files:
        if path.parent.name == "topics" and path.suffix == ".md":
            # An agent searches a topic file for headings and reads those entries.
            entries = re.findall(r"^### .*(?:\n- .*)+", rd(path), re.M)
            out += [fold(e) for e in entries if "\n- Check: " in e]
            if not entries:
                why.append("a search for '### ' finds nothing in " + path.name)
        elif path.name != "topics.tsv":
            out += passages(rd(path))
    return out


def holds(words, texts):
    return any(all(re.search(w, t, re.I) for w in words) for t in texts)


def judge(mode, key):
    why = []
    project = projects / mode
    if not (project / ".wave/state.json").is_file():
        return "no wave was started in " + str(project)
    text = given(mode, project, why)
    if not text.strip():
        return "the text that a " + mode + " agent starts from was not found"
    what, words, subject = CONTROL + (None,) if key == "list" else MISTAKES[key]
    if holds(words, passages(text)):
        return "" if key == "list" or DUTY[mode] in fold(text) else what + ": told, but not what to do with it"
    files = named_files(text, project, why)
    folder = topic_folder(text, project, why) if subject else None
    if not holds(words, reached(files, subject, folder, why)):
        return what + ": nobody is told (" + ("; ".join(dict.fromkeys(why)) or "no file that the text names warns of it") + ")"
    if key != "list" and DUTY[mode] not in fold(text):
        return what + ": told, but not what to do with it"
    return ""


def main():
    red = 0
    for key in ("list", "queue", "typing", "resume"):
        for mode in ("full", "demo", "solo"):
            if mode == "solo" and key in ("list", "resume"):
                continue
            reason = judge(mode, key)
            red += bool(reason)
            print("FAIL %s-%s: %s" % (mode, key, reason) if reason else "ok %s-%s" % (mode, key))
    return 1 if red else 0


try:
    code = main()
except Exception as problem:
    print("BROKEN %s: %s" % (type(problem).__name__, problem))
    code = 3
sys.exit(code)
PY

start_waves() {
  # start_waves <start script> <folder> — one new project for each mode, with a
  # wave started in it by <start script>.
  local init="$1" into="$2" mode code
  local -a flags
  mkdir -p "$into"
  for mode in full demo solo; do
    WV_PROJECT="$(mkproj)"
    mv "$WV_PROJECT" "$into/$mode"
    WV_PROJECT="$into/$mode"
    flags=(--mode "$mode")
    [ "$mode" = solo ] && flags=(--solo)
    ( cd "$WV_PROJECT" && bash "$init" --wave 1 "${flags[@]}" --no-ui --no-cr --no-behaviour-change \
        --no-vocabulary --feature "sample feature" ) > "$into/$mode.log" 2>&1
    code=$?
    printf 'RAN scripts/wave-init.sh %s mode=%s exit=%s\n' "$name" "$mode" "$code" >> "$log"
    if [ "$code" != 0 ] || [ ! -f "$WV_PROJECT/.wave/state.json" ]; then
      fail "the start of a $mode wave ended with $code: $(tail -n 3 "$into/$mode.log")"
      return 1
    fi
  done
}

walk() {
  # walk <walker> <tree> <projects> <output file> — 1 when the reader broke or
  # did not report every check exactly once.
  local code lines check
  python3 -I "$1" "$2" "$3" > "$4" 2>&1
  code=$?
  lines="$(command grep -cE '^(ok|FAIL) ' "$4")"
  if [ "$code" -gt 1 ] || [ "$lines" != 10 ]; then
    fail "the reader broke (exit $code, $lines of 10 checks): $(tail -n 3 "$4")"
    return 1
  fi
  for check in $CONTROLS $ALL_FULL $ALL_DEMO $ALL_SOLO; do
    [ "$(command grep -cE "^(ok|FAIL) $check(:|\$)" "$4")" = 1 ] || { fail "the reader did not report $check once"; return 1; }
  done
  return 0
}

reds() {
  # reds <output file> — the red checks, sorted, on one line
  sed -n 's/^FAIL \([a-z-]*\):.*/\1/p' "$1" | sort | tr '\n' ' '
}

sorted() { printf '%s\n' "$@" | sort | tr '\n' ' '; }

# ---- the tree under test --------------------------------------------------

start_waves "$WV_REPO_ROOT/scripts/wave-init.sh" "$work/real" || exit 1
walk "$walker" "$WV_REPO_ROOT" "$work/real" "$work/real.txt" || exit 1
for check in $CONTROLS; do
  line="$(command grep -E "^FAIL $check:" "$work/real.txt")"
  [ -z "$line" ] || fail "control ${line#FAIL }: this warning does not depend on lessons, so the reader or the text it starts from is broken"
done
for check in $ALL_FULL $ALL_DEMO $ALL_SOLO; do
  line="$(command grep -E "^FAIL $check:" "$work/real.txt")"
  [ -z "$line" ] || fail "benefit ${line#FAIL }"
done

# ---- a reader that opens nothing must turn the control red -----------------

blind="$work/walk-blind.py"
cp "$walker" "$blind"
if lessons_plant "$blind" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
old = 'return path.read_text(encoding="utf-8") if path.is_file() else ""'
assert text.count(old) == 1
open(path, "w", encoding="utf-8").write(text.replace(old, 'return ""'))
PY
then
  if walk "$blind" "$WV_REPO_ROOT" "$work/real" "$work/blind.txt"; then
    for check in $CONTROLS; do
      command grep -qE "^FAIL $check:" "$work/blind.txt" \
        || fail "planted fault 'a reader that opens no file': the control $check stays green"
    done
  fi
else
  fail "planted fault 'a reader that opens no file' could not be planted"
fi

# ---- the planted faults ----------------------------------------------------
# They need a tree in which every check is green: a link that is not there yet
# cannot be broken.

if [ "$rc" != 0 ]; then
  fail "the planted faults B1 to B14 were not run, because the checks above are not all green"
  exit 1
fi

new_tree() {
  # new_tree <folder> — a copy of everything that is installed
  mkdir -p "$1"
  cp -R "$WV_REPO_ROOT/.claude-plugin" "$WV_REPO_ROOT/commands" "$WV_REPO_ROOT/framework" \
    "$WV_REPO_ROOT/hooks" "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/skills" "$1/"
}

expect_reds() {
  # expect_reds <what was planted> <tree> <projects> <check...>
  local what="$1" tree="$2" projects="$3" out want got
  shift 3
  out="$tree.txt"
  walk "$walker" "$tree" "$projects" "$out" || { fail "planted fault '$what': see the line above"; return 1; }
  want="$(sorted "$@")"
  got="$(reds "$out")"
  [ "$got" = "$want" ] || fail "planted fault '$what': must turn exactly [${want% }] red, got [${got% }]: $(command grep '^FAIL' "$out" | head -n 2)"
}

planted() {
  # planted <id> <what> <file in the tree> <again|same> <check...> — plants the
  # program from standard input in a new tree. "again" starts new waves from that
  # tree, for a fault in what a start copies; "same" uses the waves of above.
  local id="$1" what="$1: $2" file="$3" start="$4" tree projects
  shift 4
  tree="$work/$id"
  projects="$work/real"
  new_tree "$tree" || { fail "planted fault '$what': the tree could not be copied"; return 1; }
  lessons_plant "$tree/$file" || { fail "planted fault '$what' could not be planted in $file"; return 1; }
  if [ "$start" = again ]; then
    projects="$work/$id-projects"
    start_waves "$tree/scripts/wave-init.sh" "$projects" || { fail "planted fault '$what': no wave"; return 1; }
  fi
  expect_reds "$what" "$tree" "$projects" "$@"
  chmod -R u+rwX "$tree" "$projects" 2>/dev/null
  rm -rf "$tree"
  [ "$start" = same ] || rm -rf "$projects"
}

planted B1 "the brief line is gone" skills/wave-orchestrator/SKILL.md same $ALL_FULL <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text, n = re.subn(r"(?m)^[> ]*Lessons, first reader:.*\n", "", text)
assert n == 1
open(sys.argv[1], "w", encoding="utf-8").write(text)
PY

planted B2 "the pointer of the phase entry is gone" framework/references/03-wave-pipeline.md same $ALL_FULL <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text, n = re.subn(r"(?ms)(^├─ Phase 1: +\[AC\].*?)^│ +Lessons: \x60.*?(?=^├─ Phase )", r"\1", text)
assert n == 1
open(sys.argv[1], "w", encoding="utf-8").write(text)
PY

planted B3 "the pointer names another topic" framework/references/03-wave-pipeline.md same full-resume <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text, n = re.subn(r"(?ms)(^├─ Phase 1: +\[AC\].*?^│ +Lessons: \x60)criteria\x60", r"\1design\x60".replace(r"\x60", "\x60"), text)
assert n == 1
open(sys.argv[1], "w", encoding="utf-8").write(text)
PY

planted B4 "the lessons paragraph of the skill is gone" skills/ac-writer/SKILL.md same $ALL_DEMO <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
parts = re.split(r"(\n\s*\n)", text)
kept = [p for p in parts if ".wave/lesson-catalogue/" not in p]
assert len(parts) - len(kept) >= 1, "no paragraph of the skill names the copy"
open(sys.argv[1], "w", encoding="utf-8").write("".join(kept))
PY

planted B5 "the lessons text of solo is gone" commands/wave-start.md same $ALL_SOLO <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
start = text.index("\x60solo\x60 mode is for")
end = text.index("Begin now.", start)
parts = re.split(r"(\n\s*\n)", text[start:end])
kept = [p for p in parts if ".wave/lesson-catalogue/" not in p]
assert len(kept) < len(parts), "no solo paragraph names the copy"
open(sys.argv[1], "w", encoding="utf-8").write(text[:start] + "".join(kept) + text[end:])
PY

planted B6 "the skill misspells its topic" skills/ac-writer/SKILL.md same demo-resume <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
assert text.count(".wave/lesson-catalogue/topics/criteria.md") >= 1
open(sys.argv[1], "w", encoding="utf-8").write(text.replace("/topics/criteria.md", "/topics/critera.md"))
PY

planted B7 "a topic is emptied" framework/lessons/topics/data-sync.md again full-queue demo-queue solo-queue <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
head = text[:text.index("### L-")]
open(sys.argv[1], "w", encoding="utf-8").write(head + "No entries yet.\n")
PY

planted B8 "a search does not find the headings" framework/lessons/topics/ui-forms.md again full-typing demo-typing solo-typing <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text, n = re.subn(r"(?m)^### ", "#### ", text)
assert n > 0
open(sys.argv[1], "w", encoding="utf-8").write(text)
PY

planted B9 "the question of a topic is blank" framework/lessons/topics.tsv again full-queue demo-queue solo-queue <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text, n = re.subn(r"(?m)^(data-sync\t[^\t]*\t[^\t]*\t).+$", r"\1-", text)
assert n == 1
open(sys.argv[1], "w", encoding="utf-8").write(text)
PY

no_duty="$work/no-duty.py"
cat > "$no_duty" <<'PY'
import re, sys
path, sentence = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
gap = r"(?:\s|│)+"
text, n = re.subn(gap.join(re.escape(w) for w in sentence.split()), "Read it", text)
assert n >= 1, "the sentence is not there"
open(path, "w", encoding="utf-8").write(text)
PY

planted_no_duty() {
  # planted_no_duty <id> <file> <sentence> <check...> — takes out the words that
  # say what a match becomes
  local id="$1" file="$2" sentence="$3" tree="$work/$1"
  shift 3
  new_tree "$tree" || { fail "planted fault '$id': the tree could not be copied"; return 1; }
  _lessons_proven "$tree/$file" python3 -I "$no_duty" "$tree/$file" "$sentence" \
    || { fail "planted fault '$id: no word on what a match becomes' could not be planted in $file"; return 1; }
  expect_reds "$id: no word on what a match becomes, in $file" "$tree" "$work/real" "$@"
  command grep -q 'told, but not what to do with it' "$tree.txt" \
    || fail "planted fault '$id': the reason must be that nothing says what to do with it: $(command grep '^FAIL' "$tree.txt" | head -n 1)"
  rm -rf "$tree"
}
becomes='Turn each matching check into a criterion or a negative case'
planted_no_duty B10-full framework/references/03-wave-pipeline.md "$becomes" $ALL_FULL
planted_no_duty B10-demo skills/ac-writer/SKILL.md "$becomes" $ALL_DEMO
planted_no_duty B10-solo commands/wave-start.md 'Do each matching check before you report the task as done' $ALL_SOLO

# B11: a start that makes no copy. A wrapper with the same command line calls
# the real script and then takes the copy away.
no_copy="$work/wave-init-no-copy.sh"
{
  printf '#!/usr/bin/env bash\nset -u\n'
  printf 'bash %q "$@"\nrc=$?\nrm -rf .wave/lesson-catalogue\nexit "$rc"\n' "$WV_REPO_ROOT/scripts/wave-init.sh"
} > "$no_copy"
if start_waves "$no_copy" "$work/no-copy"; then
  for mode in full demo solo; do
    if [ ! -d "$work/real/$mode/.wave/lesson-catalogue" ] || [ -e "$work/no-copy/$mode/.wave/lesson-catalogue" ]; then
      fail "planted fault 'B11: the start makes no copy' was not planted in $mode mode"
    fi
  done
  mkdir -p "$work/B11"
  new_tree "$work/B11"
  expect_reds "B11: the start makes no copy" "$work/B11" "$work/no-copy" $ALL_FULL $ALL_DEMO $ALL_SOLO
else
  fail "planted fault 'B11: the start makes no copy': no wave"
fi

# B13: a start whose brief file names a wrong topics folder. Solo has no other
# word on where a subject topic lies; full fills the brief line from that line.
wrong_line="$work/wave-init-wrong-topics.sh"
{
  printf '#!/usr/bin/env bash\nset -u\n'
  printf 'bash %q "$@"\nrc=$?\n' "$WV_REPO_ROOT/scripts/wave-init.sh"
  printf '%s\n' "sed -i 's|^\\(topics: .*\\)/topics/\$|\\1/topic/|' .wave/lessons-brief.md"
  printf 'exit "$rc"\n'
} > "$wrong_line"
if start_waves "$wrong_line" "$work/wrong-line"; then
  for mode in full demo solo; do
    command grep -q '^topics: .*/topic/$' "$work/wrong-line/$mode/.wave/lessons-brief.md" \
      || fail "planted fault 'B13: a wrong topics line' was not planted in $mode mode"
  done
  mkdir -p "$work/B13"
  new_tree "$work/B13"
  expect_reds "B13: the brief file names a wrong topics folder" "$work/B13" "$work/wrong-line" $ALL_FULL $ALL_SOLO
else
  fail "planted fault 'B13: a wrong topics line': no wave"
fi

planted B14 "the skill misspells the folder of the topics" skills/ac-writer/SKILL.md same $ALL_DEMO <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
assert text.count(".wave/lesson-catalogue/topics/") > 0
open(sys.argv[1], "w", encoding="utf-8").write(text.replace(".wave/lesson-catalogue/topics/", ".wave/lesson-catalogue/topic/"))
PY

planted B12 "the skill names the installed catalogue" skills/ac-writer/SKILL.md same $ALL_DEMO <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
assert text.count(".wave/lesson-catalogue/") > 0
open(sys.argv[1], "w", encoding="utf-8").write(text.replace(".wave/lesson-catalogue/", "../../framework/lessons/"))
PY

exit $rc
