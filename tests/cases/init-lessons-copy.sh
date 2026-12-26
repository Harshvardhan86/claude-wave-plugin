#!/usr/bin/env bash
# tests/cases/init-lessons-copy.sh -- what scripts/wave-init.sh leaves in
# .wave/lesson-catalogue/ at a wave start.
#
# The start script runs from a small stand-in plugin tree in the scratch folder
# (copies of scripts/ and hooks/, plus a hand-made framework/lessons/), so the
# case does not depend on the shipped catalogue.
#
# Criteria: AC-L78, AC-L180 (the start half), AC-L182, AC-L183, AC-L188,
# AC-L189 (folder, exit code, one line), AC-L190, AC-L192, AC-L206, AC-L207,
# AC-L208, AC-L210.
#
# EACH PROPERTY IS A "LEG": a function that takes a plugin tree and writes every
# problem it finds into $PROBLEMS. A leg is first run on the clean stand-in. Only
# a leg with no problem there judges its planted faults: each fault is a changed
# copy of the tree, shown to start a wave and end with 0, that the same leg must
# report with the words of that fault.
set -u

# shellcheck source=tests/lib/assert.sh
source "$(dirname "$0")/../lib/assert.sh"
# shellcheck source=tests/lib/lessons.sh
source "$(dirname "$0")/../lib/lessons.sh"

name="$(basename "$0" .sh)"
log="${WV_CASE_LOG:-$WV_RUN_TMP/logs/$name.log}"
mkdir -p "$(dirname "$log")"
rc=0
fail() { printf 'ASSERT FAIL: %s\n' "$*" >&2; rc=1; }

GIT_CONFIG_GLOBAL="$LESSONS_TMP/gitconfig"
: > "$GIT_CONFIG_GLOBAL"
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
unset GIT_DIR GIT_WORK_TREE CLAUDE_PROJECT_DIR WV_LOCK_TIMEOUT_OVERRIDE

WV_FAULT_TMP="$LESSONS_TMP/faults"
mkdir -p "$WV_FAULT_TMP"
export WV_FAULT_TMP

HOLDER=""
# shellcheck disable=SC2016
wv_on_exit '[ -n "$HOLDER" ] && kill "$HOLDER" 2>/dev/null'

COPY_TEXT='Copied from the plugin by wave-init.sh. This folder is replaced at every wave start. Write your own lessons to the project lessons file, never here.'

# ---- the stand-in plugin ------------------------------------------------------

sample_topic() {
  # sample_topic <file> <title> <id> <word>
  printf '# %s\nSearch this file for the lines that start with three hashes.\n\n### %s should When a %s list is sorted\n- Check: Read the first item of the %s list.\n- Why: The order can matter.\n' \
    "$2" "$3" "$4" "$4" > "$1"
}

TREE="$LESSONS_TMP/plugin"
mkdir -p "$TREE/framework/lessons/topics"
cp -R "$WV_REPO_ROOT/scripts" "$WV_REPO_ROOT/hooks" "$TREE/"
[ -d "$WV_REPO_ROOT/.claude-plugin" ] && cp -R "$WV_REPO_ROOT/.claude-plugin" "$TREE/"
sample_topic "$TREE/framework/lessons/topics/alpha.md" alpha L-0001 short
sample_topic "$TREE/framework/lessons/topics/beta.md" beta L-0002 long
sample_topic "$TREE/framework/lessons/topics/gamma.md" gamma L-0003 mixed
printf 'alpha\tsubject\tIs a short list sorted?\nbeta\tsubject\tIs a long list sorted?\ngamma\tsubject\tIs a mixed list sorted?\n' > "$TREE/framework/lessons/topics.tsv"
printf 'next\tL-0004\n' > "$TREE/framework/lessons/retired.tsv"
printf '# Project lessons\nNext id: P-0001\n' > "$TREE/framework/lessons/project-lessons-template.md"
printf 'print("sample checker")\n' > "$TREE/framework/lessons/check.py"
printf 'A folder of sample entries.\n' > "$TREE/framework/lessons/README.md"

dup() {
  # dup <tree> -> the path of a fresh copy of a plugin tree.
  local d
  d="$(mktemp -d "$LESSONS_TMP/tree.XXXXXX")"
  cp -R "$1/." "$d/"
  printf '%s' "$d"
}

script_of() {
  # The start script of a tree; for a wrapped tree, the script it wraps.
  if [ -f "$1/scripts/wave-init.real.sh" ]; then
    printf '%s' "$1/scripts/wave-init.real.sh"
  else
    printf '%s' "$1/scripts/wave-init.sh"
  fi
}

# ---- projects and starts ------------------------------------------------------

proj() {
  # proj [<last part of the path>] -> the real path of a new git project.
  local d
  d="$(realpath "$(mkproj)")"
  if [ -n "${1:-}" ]; then
    d="$d/$1"
    mkdir -p "$d"
    mv "$(dirname "$d")/.git" "$d/.git"
  fi
  printf '%s' "$d"
}

declare -a START_ENV=()
START_OUT="$LESSONS_TMP/start.out"
START_ERR="$LESSONS_TMP/start.err"
START_RC=""

start() {
  # start <tree> <project> <arguments of wave-init.sh...>
  local tree="$1" p="$2"
  shift 2
  ( cd "$p" && exec env CLAUDE_PROJECT_DIR="$p" "${START_ENV[@]}" bash "$tree/scripts/wave-init.sh" "$@" ) >"$START_OUT" 2>"$START_ERR"
  START_RC=$?
  printf 'RAN scripts/wave-init.sh %s exit=%s\n' "$name" "$START_RC" >> "$log"
}

go() {
  # go <tree> <project> <wave id> [mode flags and more]; full mode by default.
  local tree="$1" p="$2" id="$3"
  shift 3
  [ $# -gt 0 ] || set -- --mode full
  start "$tree" "$p" --wave "$id" --feature sample "$@"
}

PROBLEMS=""
bad() { printf '%s\n' "$*" >> "$PROBLEMS"; }

started() {
  # started <label> <project> <wave id>
  [ "$START_RC" = "0" ] || bad "$1: the start ended with $START_RC, want 0"
  [ "$(jq -r '.wave + " " + .status' "$2/.wave/state.json" 2>/dev/null)" = "$3 active" ] \
    || bad "$1: the state does not name wave $3 as active"
}

err_lines() { wc -l < "$START_ERR" | tr -d ' '; }

# ---- looking at files ---------------------------------------------------------

LOOK="$LESSONS_TMP/look.py"
cat > "$LOOK" <<'PY'
"""copy <plugin> <project> <text of COPY>: one line per problem of the copy.
snap <root> times|bytes [<path left out>...]: one line per thing below root."""
import hashlib
import os
import stat
import sys


def body(path):
    with open(path, "rb") as handle:
        return handle.read()


def copy(plugin, project, text):
    source = os.path.join(plugin, "framework", "lessons")
    target = os.path.join(project, ".wave", "lesson-catalogue")
    if os.path.islink(target) or not os.path.isdir(target):
        print("there is no folder .wave/lesson-catalogue")
        return
    topics = sorted(n for n in os.listdir(os.path.join(source, "topics")) if n.endswith(".md"))
    if not topics:
        print("the stand-in plugin holds no topic file")
        return
    want = ["topics/" + n for n in topics]
    want += ["topics.tsv", "retired.tsv", "project-lessons-template.md"]
    have = []
    for folder, folders, files in os.walk(target):
        for one in folders + files:
            path = os.path.join(folder, one)
            rel = os.path.relpath(path, target)
            mode = os.lstat(path).st_mode
            if stat.S_ISLNK(mode):
                print("in the copy, is a link: " + rel)
            elif not mode & stat.S_IWUSR:
                print("in the copy, cannot be written by the user: " + rel)
            if stat.S_ISDIR(mode):
                if rel != "topics":
                    print("in the copy, a folder that is not wanted: " + rel)
            else:
                have.append(rel)
    if not os.stat(target).st_mode & stat.S_IWUSR:
        print("in the copy, cannot be written by the user: the folder itself")
    for rel in want:
        if rel not in have:
            print("missing from the copy: " + rel)
        elif body(os.path.join(target, rel)) != body(os.path.join(source, rel)):
            print("in the copy, differs from the plugin: " + rel)
    for rel in have:
        if rel not in want and rel != "COPY":
            print("in the copy and not wanted: " + rel)
    marker = os.path.join(target, "COPY")
    if not os.path.isfile(marker):
        print("missing from the copy: the file COPY")
    elif body(marker) not in (text.encode(), text.encode() + b"\n"):
        print("the file COPY does not hold its exact text")


def snap(root, how, *skip):
    for folder, folders, files in os.walk(root):
        keep = []
        for one in sorted(folders + files):
            path = os.path.join(folder, one)
            rel = os.path.relpath(path, root)
            if one == ".git" or rel in skip:
                continue
            info = os.lstat(path)
            if stat.S_ISLNK(info.st_mode):
                what = "link " + os.readlink(path)
            elif stat.S_ISDIR(info.st_mode):
                what = "folder"
                keep.append(one)
            elif stat.S_ISREG(info.st_mode):
                what = hashlib.sha256(body(path)).hexdigest()
                if how == "times":
                    what += " %d" % info.st_mtime_ns
            else:
                what = "other"
            print(rel + " | " + what)
        folders[:] = sorted(keep)


{"copy": copy, "snap": snap}[sys.argv[1]](*sys.argv[2:])
PY

same_copy() {
  # same_copy <label> <tree> <project>
  local label="$1" line out
  out="$(python3 -I "$LOOK" copy "$2" "$3" "$COPY_TEXT" 2>&1)" || bad "$label: the copy could not be compared: $out"
  [ -n "$out" ] || return 0
  while IFS= read -r line; do bad "$label: $line"; done <<<"$out"
}

snap() { python3 -I "$LOOK" snap "$@"; }

entries() { ls -A "$1/.wave" 2>/dev/null | LC_ALL=C sort; }

archived() {
  # The things in the archive whose name ends in the name of the copy folder.
  local f
  for f in "$1"/.wave/archive/*lesson-catalogue*; do
    if [ -e "$f" ] || [ -L "$f" ]; then printf '%s\n' "$f"; fi
  done
}

brief_value() {
  # brief_value <project> <key>
  [ -f "$1/.wave/lessons-brief.md" ] || return 0
  sed -n "s/^$2: //p" "$1/.wave/lessons-brief.md"
}

# ---- leg: a first start -------------------------------------------------------

leg_fresh() {
  local tree="$1" p q want off said unsaid
  p="$(proj 'two words')"
  go "$tree" "$p" 1
  started "first start" "$p" 1
  same_copy "first start" "$tree" "$p"
  want="wave-init.sh: wave 1 started in full mode at $p/.wave/state.json"
  [ "$(cat "$START_OUT")" = "$want" ] || bad "first start: standard output changed, got '$(cat "$START_OUT")'"
  [ -z "$(find "$p" -path "$p/.git" -prune -o -name check.py -print)" ] \
    || bad "first start: the checker was put into the project"
  # The same start with the lessons step taken out says the same on standard error.
  said="$(cat "$START_ERR")"
  said="${said//"$p"/@P}"
  said="${said//"$tree"/@T}"
  off="$(dup "$TREE")"
  command grep -qxF 'wv_prepare_lessons' "$TREE/scripts/wave-init.sh" \
    || bad "first start: setup: there is no line wv_prepare_lessons to take out"
  command grep -vxF 'wv_prepare_lessons' "$TREE/scripts/wave-init.sh" > "$off/scripts/wave-init.sh"
  q="$(proj 'two words')"
  go "$off" "$q" 1
  started "first start without the lessons step" "$q" 1
  unsaid="$(cat "$START_ERR")"
  unsaid="${unsaid//"$q"/@P}"
  unsaid="${unsaid//"$off"/@T}"
  [ "$said" = "$unsaid" ] \
    || bad "first start: standard error of a good start differs from a start without the lessons step: $(diff <(printf '%s\n' "$unsaid") <(printf '%s\n' "$said") | tr '\n' ' ')"
}

# ---- leg: every mode, a later wave, a start from a subfolder ------------------

leg_modes() {
  local tree="$1" p flag
  for flag in demo solo; do
    p="$(proj)"
    if [ "$flag" = "solo" ]; then go "$tree" "$p" 1 --solo; else go "$tree" "$p" 1 --mode demo; fi
    started "$flag mode" "$p" 1
    same_copy "$flag mode" "$tree" "$p"
  done
  # A wrapped tree reads the project folder from the environment and cannot run
  # this state, so it is a state of the unchanged tree only.
  [ -f "$tree/scripts/wave-init.real.sh" ] && return 0
  p="$(proj)"
  mkdir -p "$p/below/further"
  ( cd "$p/below/further" && exec env -u CLAUDE_PROJECT_DIR bash "$tree/scripts/wave-init.sh" --wave 1 --mode full --feature sample ) >"$START_OUT" 2>"$START_ERR"
  START_RC=$?
  started "start from a subfolder" "$p" 1
  same_copy "start from a subfolder" "$tree" "$p"
  [ ! -e "$p/below/further/.wave" ] || bad "start from a subfolder: a .wave/ folder was made in the subfolder"
}

# ---- leg: a later start renews the copy and nothing beside it -----------------

leg_renew() {
  local tree="$1" t p state before after
  for state in untouched filled; do
    t="$(dup "$tree")"
    p="$(proj)"
    go "$t" "$p" 1
    started "renewal ($state), first start" "$p" 1
    same_copy "renewal ($state), first start" "$t" "$p"
    mkdir -p "$p/.wave/lesson-catalogue-notes" "$p/.wave/reports" "$p/.wave/findings" "$p/.wave/checkpoints" "$p/docs" "$p/.wave/lesson-catalogue/topics"
    cp "$t/framework/lessons/project-lessons-template.md" "$p/.wave/lessons.md"
    [ "$state" = "filled" ] && printf '\n### P-0001 should When a sample is read\n' >> "$p/.wave/lessons.md"
    printf 'own notes\n' > "$p/.wave/lessons-notes.md"
    printf 'own notes\n' > "$p/.wave/lesson-catalogue-notes/one.md"
    printf 'report\n' > "$p/.wave/reports/AC-lead-x.md"
    printf 'finding\n' > "$p/.wave/findings/one.md"
    printf 'checkpoint\n' > "$p/.wave/checkpoints/one.md"
    printf '# Project lessons\n' > "$p/docs/wave-lessons.md"
    printf 'an edit made in the copy\n' >> "$p/.wave/lesson-catalogue/topics/gamma.md"
    printf 'a changed line\n' >> "$t/framework/lessons/topics/alpha.md"
    # A topic that the plugin no longer has leaves the map too: a row without a
    # file would make the installed catalogue incomplete.
    rm "$t/framework/lessons/topics/beta.md"
    sed -i '/^beta\t/d' "$t/framework/lessons/topics.tsv"
    sample_topic "$t/framework/lessons/topics/delta.md" delta L-0004 new
    printf 'delta\tsubject\tIs a new list sorted?\n' >> "$t/framework/lessons/topics.tsv"
    before="$(snap "$p" bytes .wave/lesson-catalogue .wave/lessons-brief.md .wave/state.json .wave/archive .wave/approvals .wave/lock)"
    go "$t" "$p" 2 --mode full --force
    started "renewal ($state), second start" "$p" 2
    same_copy "renewal ($state), second start" "$t" "$p"
    after="$(snap "$p" bytes .wave/lesson-catalogue .wave/lessons-brief.md .wave/state.json .wave/archive .wave/approvals .wave/lock)"
    [ "$before" = "$after" ] \
      || bad "renewal ($state): a file outside the copy changed: $(diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | tr '\n' ' ')"
    [ -z "$(archived "$p")" ] || bad "renewal ($state): the own copy of the last start went to the archive"
    command grep -qF 'lesson-catalogue' "$START_ERR" \
      && bad "renewal ($state): a line on standard error speaks of the replaced copy: $(cat "$START_ERR")"
    [ ! -e "$p/.wave/lesson-catalogue/topics/beta.md" ] \
      || bad "renewal ($state): a file that the plugin no longer has is still in the copy"
  done
}

# ---- leg: an update of the plugin during a wave -------------------------------

leg_update() {
  local tree="$1" t p topics template was_alpha was_template step
  t="$(dup "$tree")"
  p="$(proj)"
  go "$t" "$p" 1
  started "plugin update" "$p" 1
  topics="$(brief_value "$p" topics)"
  template="$(brief_value "$p" template)"
  if [ -z "$topics" ] || [ -z "$template" ]; then
    bad "plugin update: .wave/lessons-brief.md does not name the topics folder and the template"
    return
  fi
  was_alpha="$(cat "$t/framework/lessons/topics/alpha.md")"
  was_template="$(cat "$t/framework/lessons/project-lessons-template.md")"
  for step in replaced gone; do
    if [ "$step" = "replaced" ]; then
      printf 'other entries\n' > "$t/framework/lessons/topics/alpha.md"
      printf 'other template\n' > "$t/framework/lessons/project-lessons-template.md"
    else
      rm -rf "$t/framework/lessons"
    fi
    [ "$(cat "${topics%/}/alpha.md" 2>/dev/null)" = "$was_alpha" ] \
      || bad "after the installed folder was $step, the topics path of the brief file does not lead to the old bytes"
    [ "$(cat "$template" 2>/dev/null)" = "$was_template" ] \
      || bad "after the installed folder was $step, the template path of the brief file does not lead to the old bytes"
  done
}

# ---- leg: a refused start -----------------------------------------------------

leg_refused() {
  local tree="$1" t p what before after i
  t="$(dup "$tree")"
  p="$(proj)"
  go "$t" "$p" 1
  started "refusals, the wave before them" "$p" 1
  same_copy "refusals, the wave before them" "$t" "$p"
  printf 'a changed line\n' >> "$t/framework/lessons/topics/alpha.md"
  for what in active argument long-id no-json locked; do
    case "$what" in
      no-json) cp "$p/.wave/state.json" "$LESSONS_TMP/state.kept"; printf 'not json\n' > "$p/.wave/state.json" ;;
      locked)
        # A readable state again, so that only the lock can be the reason.
        cp "$LESSONS_TMP/state.kept" "$p/.wave/state.json"
        rm -f "$LESSONS_TMP/held"
        ( exec 9>>"$p/.wave/lock"; flock 9; printf '%s\n' "$BASHPID" > "$p/.wave/lock"; : > "$LESSONS_TMP/held"; exec sleep 60 ) &
        HOLDER=$!
        i=0
        while [ ! -e "$LESSONS_TMP/held" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
        [ -e "$LESSONS_TMP/held" ] || bad "refusal ($what): setup: the lock was not taken"
        ;;
    esac
    before="$(snap "$p" times .wave/lock)"
    case "$what" in
      active) go "$t" "$p" 2 ;;
      argument) go "$t" "$p" 2 --mode full --force --no-such-flag ;;
      long-id) go "$t" "$p" abcdefghijklmnopqrstuvwxy --mode full --force ;;
      no-json) go "$t" "$p" 2 --mode full --force ;;
      locked)
        START_ENV=(WV_LOCK_TIMEOUT_OVERRIDE=1)
        go "$t" "$p" 2 --mode full --force
        START_ENV=()
        kill "$HOLDER" 2>/dev/null
        wait "$HOLDER" 2>/dev/null
        HOLDER=""
        ;;
    esac
    [ "$START_RC" != "0" ] || bad "refusal ($what): the start was not refused"
    after="$(snap "$p" times .wave/lock)"
    [ "$before" = "$after" ] || bad "refusal ($what): a refused start changed the project"
  done
}

# ---- leg: the lessons cannot be prepared --------------------------------------

break_plugin() {
  case "$2" in
    no-catalogue) rm -rf "$1/framework/lessons" ;;
    retired-is-a-folder) rm "$1/framework/lessons/retired.tsv"; mkdir "$1/framework/lessons/retired.tsv" ;;
    no-topic-file) rm "$1"/framework/lessons/topics/*.md ;;
    no-map) rm "$1/framework/lessons/topics.tsv" ;;
  esac
}

leg_missing() {
  local tree="$1" good broken what when control p want_err want_entries id
  for what in no-catalogue retired-is-a-folder no-topic-file no-map; do
    for when in first-wave earlier-copy; do
      good="$(dup "$tree")"
      broken="$(dup "$tree")"
      break_plugin "$broken" "$what"
      control="$(proj)"
      p="$(proj)"
      id=1
      if [ "$when" = "earlier-copy" ]; then
        go "$good" "$control" 1
        go "$good" "$p" 1
        same_copy "$what, $when, the wave before" "$good" "$p"
        id=2
      fi
      go "$good" "$control" "$id" --mode full --force
      started "$what, $when, the good start beside it" "$control" "$id"
      same_copy "$what, $when, the good start beside it" "$good" "$control"
      want_err=$(( $(err_lines) + 1 ))
      go "$broken" "$p" "$id" --mode full --force
      started "$what, $when" "$p" "$id"
      if [ -e "$p/.wave/lesson-catalogue" ] || [ -L "$p/.wave/lesson-catalogue" ]; then
        bad "$what, $when: a folder .wave/lesson-catalogue is left"
      fi
      [ "$(err_lines)" = "$want_err" ] \
        || bad "$what, $when: standard error has $(err_lines) line(s), want $want_err (one more than the good start)"
      want_entries="$(entries "$control" | command grep -vxF 'lesson-catalogue')"
      [ "$(entries "$p" | command grep -vxF 'lesson-catalogue')" = "$want_entries" ] \
        || bad "$what, $when: below .wave/ there is $(entries "$p" | tr '\n' ' '), want $(printf '%s' "$want_entries" | tr '\n' ' ')"
    done
  done
}

# ---- leg: read-only files -----------------------------------------------------

leg_readonly() {
  local tree="$1" t p what probe
  probe="$LESSONS_TMP/probe-$RANDOM"
  mkdir -p "$probe"
  chmod a-w "$probe"
  if { : > "$probe/x"; } 2>/dev/null; then
    bad "read-only: not judged, this user may write a read-only folder; run the suite as an ordinary user"
    return
  fi
  for what in read-only-plugin read-only-copy; do
    t="$(dup "$tree")"
    p="$(proj)"
    [ "$what" = "read-only-plugin" ] && chmod -R a-w "$t/framework/lessons"
    go "$t" "$p" 1
    started "$what, first start" "$p" 1
    same_copy "$what, first start" "$t" "$p"
    [ "$what" = "read-only-copy" ] && [ -d "$p/.wave/lesson-catalogue" ] && chmod -R a-w "$p/.wave/lesson-catalogue"
    go "$t" "$p" 2 --mode full --force
    started "$what, second start" "$p" 2
    same_copy "$what, second start" "$t" "$p"
    [ -z "$(archived "$p")" ] || bad "$what: the own copy went to the archive"
    chmod -R u+w "$t" "$p/.wave" 2>/dev/null
  done
}

# ---- leg: something else at the path of the copy ------------------------------

FIXED_DATE_DIR="$LESSONS_TMP/fixed-date"
mkdir -p "$FIXED_DATE_DIR"
printf '#!/usr/bin/env bash\nexec %s "$@" -d @1000000000\n' "$(command -v date)" > "$FIXED_DATE_DIR/date"
chmod +x "$FIXED_DATE_DIR/date"

make_thing() {
  # make_thing <kind> <project> <folder elsewhere>
  local at="$2/.wave/lesson-catalogue"
  mkdir -p "$2/.wave" "$3/topics"
  printf 'kept elsewhere\n' > "$3/topics/shell.md"
  case "$1" in
    own-folder) mkdir -p "$at/topics"; printf 'my own entries\n' > "$at/topics/shell.md" ;;
    empty-folder) mkdir "$at" ;;
    file) printf 'a file of mine\n' > "$at" ;;
    link) ln -s "$3" "$at" ;;
    link-to-a-folder-with-COPY) printf '%s\n' "$COPY_TEXT" > "$3/COPY"; ln -s "$3" "$at" ;;
    dead-link) ln -s "$3/not-there" "$at" ;;
  esac
}

leg_other() {
  local tree="$1" kind control p far thing behind want_err got
  for kind in own-folder empty-folder file link link-to-a-folder-with-COPY dead-link; do
    control="$(proj)"
    p="$(proj)"
    far="$(mktemp -d "$LESSONS_TMP/far.XXXXXX")"
    go "$tree" "$control" 1
    want_err=$(( $(err_lines) + 1 ))
    make_thing "$kind" "$p" "$far"
    thing="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
    behind="$(lessons_tree_state "$far")"
    go "$tree" "$p" 1
    started "$kind" "$p" 1
    same_copy "$kind" "$tree" "$p"
    got="$(archived "$p")"
    if [ -z "$got" ] || [ "$(printf '%s\n' "$got" | wc -l | tr -d ' ')" != "1" ]; then
      bad "$kind: the thing did not arrive in the archive as one entry .wave/archive/<time>-lesson-catalogue"
    else
      [ "$(lessons_tree_state "$got")" = "$thing" ] || bad "$kind: the thing in the archive differs from what stood there"
      case "${got##*/}" in
        [0-9]*-lesson-catalogue) : ;;
        *) bad "$kind: the name in the archive is not <time>-lesson-catalogue: ${got##*/}" ;;
      esac
    fi
    [ "$(lessons_tree_state "$far")" = "$behind" ] || bad "$kind: the folder behind the link changed"
    [ "$(err_lines)" = "$want_err" ] \
      || bad "$kind: standard error has $(err_lines) line(s), want $want_err (one more than without the thing)"
  done

  # The name in the archive is already taken: two starts at one fixed time.
  local first second hits one
  p="$(proj)"
  START_ENV=("PATH=$FIXED_DATE_DIR:$PATH")
  mkdir -p "$p/.wave"
  printf 'the first file of mine\n' > "$p/.wave/lesson-catalogue"
  first="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
  go "$tree" "$p" 1
  started "name taken, first start" "$p" 1
  rm -rf "$p/.wave/lesson-catalogue"
  printf 'the second file of mine\n' > "$p/.wave/lesson-catalogue"
  second="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
  go "$tree" "$p" 2 --mode full --force
  started "name taken, second start" "$p" 2
  same_copy "name taken" "$tree" "$p"
  START_ENV=()
  hits=""
  while IFS= read -r one; do
    [ -n "$one" ] || continue
    hits="$hits $(find "$one" -type f -exec cat {} + 2>/dev/null | tr '\n' ';')"
  done <<<"$(archived "$p")"
  case "$hits" in
    *"the first file of mine;"*) : ;;
    *) bad "name taken: the first thing is no longer in the archive (first $first)" ;;
  esac
  case "$hits" in
    *"the second file of mine;"*) : ;;
    *) bad "name taken: the second thing did not arrive in the archive (second $second)" ;;
  esac
}

# ---- leg: a start that is stopped in the middle of the copy -------------------

# A cp that copies one file at a time and, after file number WV_CP_STOP that lands
# below the project's .wave/, stops the whole start (its own process group only).
STOP_DIR="$LESSONS_TMP/stopping-cp"
mkdir -p "$STOP_DIR"
cat > "$STOP_DIR/cp" <<'PY'
#!/usr/bin/env python3
import os
import shutil
import signal
import sys

args, sources, target, plain = sys.argv[1:], [], None, False
while args:
    one = args.pop(0)
    if not plain and one == "--":
        plain = True
    elif not plain and one == "-t":
        target = args.pop(0)
    elif not plain and one.startswith("--target-directory="):
        target = one.split("=", 1)[1]
    elif plain or not one.startswith("-"):
        sources.append(one)
if target is None:
    target = sources.pop()
pairs = []
for source in sources:
    if os.path.isdir(source):
        into = target
        if os.path.isdir(target) and not source.endswith("/."):
            into = os.path.join(target, os.path.basename(source.rstrip("/")))
        for folder, _, files in os.walk(source):
            rel = os.path.relpath(folder, source)
            for name in sorted(files):
                pairs.append((os.path.join(folder, name), os.path.normpath(os.path.join(into, rel, name))))
    else:
        dest = os.path.join(target, os.path.basename(source)) if os.path.isdir(target) else target
        pairs.append((source, dest))
below = os.path.realpath(os.environ["WV_CP_PROJECT"]) + "/.wave/"
counter = os.environ["WV_CP_COUNT"]
for source, dest in pairs:
    os.makedirs(os.path.dirname(os.path.abspath(dest)), exist_ok=True)
    shutil.copyfile(source, dest)
    if not os.path.abspath(dest).startswith(below):
        continue
    with open(counter, "a") as handle:
        handle.write("x")
    if os.path.getsize(counter) >= int(os.environ["WV_CP_STOP"]) and os.getpgrp() != int(os.environ["WV_CASE_PGRP"]):
        open(counter + ".stopped", "w").close()
        os.killpg(os.getpgrp(), signal.SIGKILL)
PY
chmod +x "$STOP_DIR/cp"
CASE_PGRP="$(ps -o pgid= -p $$ | tr -d ' ')"

# The stop falls after the third file that lands below .wave/, then after the
# fourth, and so on until a start runs to its end: so it also falls while the new
# copy is put in place. At every stop the folder is absent, the old copy, or the
# whole new one.
leg_stopped() {
  local tree="$1" t when control p id old count stop whole seen
  for when in first-wave earlier-copy; do
    t="$(dup "$tree")"
    control="$(proj)"
    mkdir -p "$control/.wave/lesson-catalogue-notes"
    id=1
    if [ "$when" = "earlier-copy" ]; then
      go "$tree" "$control" 1
      printf 'a changed line\n' >> "$t/framework/lessons/topics/alpha.md"
      printf 'a changed line\n' >> "$t/framework/lessons/topics/beta.md"
      id=2
    fi
    go "$t" "$control" "$id" --mode full --force
    stop=3
    while :; do
      seen="$(wc -l < "$PROBLEMS")"
      p="$(proj)"
      mkdir -p "$p/.wave/lesson-catalogue-notes"
      printf 'own notes\n' > "$p/.wave/lesson-catalogue-notes/one.md"
      old=""
      if [ "$when" = "earlier-copy" ]; then
        go "$tree" "$p" 1
        same_copy "stopped, $when, the wave before" "$tree" "$p"
        old="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
      fi
      count="$(mktemp "$LESSONS_TMP/count.XXXXXX")"
      rm -f "$count.stopped"
      ( cd "$p" && exec setsid -w env CLAUDE_PROJECT_DIR="$p" PATH="$STOP_DIR:$PATH" WV_CP_PROJECT="$p" WV_CP_COUNT="$count" WV_CP_STOP="$stop" WV_CASE_PGRP="$CASE_PGRP" \
          timeout 300 bash "$t/scripts/wave-init.sh" --wave "$id" --mode full --force --feature sample ) >"$START_OUT" 2>"$START_ERR"
      if [ ! -e "$count.stopped" ]; then
        [ "$stop" -gt 3 ] || bad "stopped, $when: the copy was not stopped: no cp call brought three files below .wave/"
        break
      fi
      whole=""
      if [ -e "$p/.wave/lesson-catalogue" ] || [ -L "$p/.wave/lesson-catalogue" ]; then
        if [ -z "$(python3 -I "$LOOK" copy "$t" "$p" "$COPY_TEXT" 2>&1)" ]; then
          whole=1
        elif [ "$(lessons_tree_state "$p/.wave/lesson-catalogue")" != "$old" ]; then
          bad "stopped, $when, after file $stop: .wave/lesson-catalogue is half written or a mixture"
        fi
      fi
      if [ -z "$whole" ]; then
        [ -n "$(LC_ALL=C comm -23 <(entries "$p") <({ entries "$control"; printf 'lesson-catalogue\n'; } | LC_ALL=C sort -u))" ] \
          || bad "stopped, $when, after file $stop: the stopped copy left no new folder below .wave/, so the copy was not made there"
      fi
      go "$t" "$p" "$id" --mode full --force
      started "stopped, $when, the next start" "$p" "$id"
      same_copy "stopped, $when, the next start" "$t" "$p"
      [ "$(entries "$p")" = "$(entries "$control")" ] \
        || bad "stopped, $when, after file $stop: something of the stopped copy is still below .wave/: $(entries "$p" | tr '\n' ' ')"
      [ "$(cat "$p/.wave/lesson-catalogue-notes/one.md" 2>/dev/null)" = "own notes" ] \
        || bad "stopped, $when: the folder of the user beside the copy changed"
      # One stop with a problem is enough; the later ones would repeat it.
      [ "$(wc -l < "$PROBLEMS")" = "$seen" ] || break
      stop=$((stop + 1))
      if [ "$stop" -gt 40 ]; then
        bad "stopped, $when: the start was still stopped after 40 files"
        break
      fi
    done
  done
}

# ---- leg: the moment the lessons are prepared ---------------------------------

SEE_DIR="$LESSONS_TMP/watching-cp"
mkdir -p "$SEE_DIR"
cat > "$SEE_DIR/cp" <<EOF
#!/usr/bin/env bash
set -u
held=held
flock -n "\$WV_CP_PROJECT/.wave/lock" true && held=free
printf '%s %s\n' "\$(jq -r .wave "\$WV_CP_PROJECT/.wave/state.json" 2>/dev/null)" "\$held" >> "\$WV_CP_NOTES"
exec $(command -v cp) "\$@"
EOF
chmod +x "$SEE_DIR/cp"

line_of() {
  # line_of <file> <exact line> -> the number of the first such line, or nothing.
  command grep -nxF -- "$2" "$1" | head -n 1 | cut -d: -f1
}

leg_moment() {
  local tree="$1" t p notes id script at marks scope release a b pa pb
  script="$(script_of "$tree")"
  at="$(line_of "$script" 'wv_prepare_lessons')"
  marks="$(line_of "$script" 'rm -f "$wave_dir/.undelivered-warned" "$wave_dir/.scorecard-printed" "$wave_dir/.leftover-warned"')"
  scope="$(command grep -nF '>> "$wave_dir/approvals/scope.md"' "$script" | head -n 1 | cut -d: -f1)"
  [ -n "$marks" ] || bad "the line that removes the close-time markers is missing or changed"
  [ -n "$scope" ] || bad "the line that records the scope answers is missing"
  if [ -z "$at" ]; then
    bad "anchor missing: scripts/wave-init.sh has no line that is exactly wv_prepare_lessons"
  elif [ -n "$marks" ] && [ -n "$scope" ]; then
    release="$(awk -v from="$scope" 'NR > from && $0 == "wv_lock_release" { print NR; exit }' "$script")"
    if [ -z "$release" ]; then
      bad "no line that is exactly wv_lock_release after the scope answers"
    elif [ "$at" -le "$scope" ] || [ "$at" -le "$marks" ]; then
      bad "the call wv_prepare_lessons stands before the scope answers are recorded"
    fi
  fi

  t="$(dup "$tree")"
  p="$(proj)"
  for id in 1 2; do
    notes="$(mktemp "$LESSONS_TMP/notes.XXXXXX")"
    START_ENV=("PATH=$SEE_DIR:$PATH" "WV_CP_PROJECT=$p" "WV_CP_NOTES=$notes")
    go "$t" "$p" "$id" --mode full --force --no-ui
    START_ENV=()
    started "moment, wave $id" "$p" "$id"
    if [ ! -s "$notes" ]; then
      bad "moment, wave $id: no cp call was seen, so nothing was copied at this start"
    else
      command grep -qv " held\$" "$notes" && bad "moment, wave $id: the lock was not held while the copy was made"
      command grep -qv "^$id " "$notes" && bad "moment, wave $id: the copy was made before the state named the new wave"
    fi
  done

  # Two starts that wait for one lock: state, brief file and copy of one wave.
  t="$(dup "$tree")"
  p="$(proj)"
  mkdir -p "$p/.wave"
  rm -f "$LESSONS_TMP/held"
  ( exec 9>>"$p/.wave/lock"; flock 9; printf '%s\n' "$BASHPID" > "$p/.wave/lock"; : > "$LESSONS_TMP/held"; exec sleep 2 ) &
  HOLDER=$!
  a=0
  while [ ! -e "$LESSONS_TMP/held" ] && [ "$a" -lt 100 ]; do sleep 0.1; a=$((a + 1)); done
  ( cd "$p" && exec env CLAUDE_PROJECT_DIR="$p" bash "$t/scripts/wave-init.sh" --wave a --mode full --force --feature sample ) >/dev/null 2>&1 &
  pa=$!
  ( cd "$p" && exec env CLAUDE_PROJECT_DIR="$p" bash "$t/scripts/wave-init.sh" --wave b --mode full --force --feature sample ) >/dev/null 2>&1 &
  pb=$!
  wait "$pa"; a=$?
  wait "$pb"; b=$?
  wait "$HOLDER" 2>/dev/null
  HOLDER=""
  [ "$a $b" = "0 0" ] || bad "two waiting starts: exit codes $a and $b, want 0 and 0"
  id="$(jq -r .wave "$p/.wave/state.json" 2>/dev/null)"
  [ "$(brief_value "$p" wave)" = "$id" ] \
    || bad "two waiting starts: the state names wave $id and the brief file '$(brief_value "$p" wave)'"
  same_copy "two waiting starts" "$t" "$p"
}

# ---- leg: a machine without Python --------------------------------------------

NOPY="$LESSONS_TMP/no-python"
mkdir -p "$NOPY"
ln -s /usr/bin/* "$NOPY/" 2>/dev/null
rm -f "$NOPY"/python* "$NOPY"/pypy*
for tool in bash jq git flock; do
  [ -e "$NOPY/$tool" ] || ln -s "$(command -v "$tool")" "$NOPY/$tool"
done

leg_no_python() {
  local tree="$1" p id
  if PATH="$NOPY" command -v python3 >/dev/null 2>&1; then
    bad "without Python: setup: python3 is still found"
    return
  fi
  p="$(proj)"
  for id in 1 2; do
    START_ENV=("PATH=$NOPY")
    go "$tree" "$p" "$id" --mode full --force
    START_ENV=()
    started "without Python, wave $id" "$p" "$id"
    same_copy "without Python, wave $id" "$tree" "$p"
  done
}

# ---- what a start says on standard error --------------------------------------

# The start without the lessons step. What it prints is what every start prints,
# so what a start prints beyond that is what the lessons step said.
OFF="$(dup "$TREE")"
command grep -vxF 'wv_prepare_lessons' "$TREE/scripts/wave-init.sh" > "$OFF/scripts/wave-init.sh"

norm_err() {
  # norm_err <project> <tree> -> standard error of the last start without what
  # differs from run to run.
  local s
  s="$(cat "$START_ERR")"
  s="${s//"$1"/@P}"
  s="${s//"$2"/@T}"
  printf '%s\n' "$s" | sed -e 's#/scripts/\.\./#/#g' \
    -e 's/[0-9]\{4\}-[0-9][0-9]-[0-9][0-9]T[0-9:]*Z/@time/g' \
    -e 's/unknown-[0-9]\{8\}T[0-9]\{6\}Z/unknown-@time/g' \
    -e 's/\.lesson-catalogue\.[A-Za-z0-9]\{6\}/.lesson-catalogue.@rand/g'
}

said_is() {
  # said_is <label> <project> <tree> <standard error of the control> [<line>...]
  # Standard error is the control's lines and these lines, no more and no less.
  local label="$1" p="$2" tree="$3" control="$4" got want line
  shift 4
  got="$(norm_err "$p" "$tree" | sed '/^$/d' | LC_ALL=C sort)"
  want="$({ printf '%s\n' "$control"; for line in "$@"; do printf 'wave-init.sh: %s\n' "$line"; done; } | sed '/^$/d' | LC_ALL=C sort)"
  [ "$got" = "$want" ] \
    || bad "$label: standard error differs (< wanted, > printed): $(diff <(printf '%s\n' "$want") <(printf '%s\n' "$got") | command grep '^[<>]' | tr '\n' ' ')"
}

# Stand-ins that fail in one chosen way (WV_FAIL, WV_FAIL_AT), or note every cp
# into a folder (WV_SEE_BELOW). Without those variables they are the real tools.
STAND_DIR="$LESSONS_TMP/stand-ins"
mkdir -p "$STAND_DIR"
cat > "$STAND_DIR/body" <<'SH'
tool="${0##*/}"
last=""
[ $# -gt 0 ] && last="${!#}"
hit=""
if [ "$tool" = cp ] && [ -n "${WV_SEE_BELOW:-}" ]; then
  case "$last" in "$WV_SEE_BELOW"*) printf '%s\n' "$last" >> "$WV_SEE_NOTES" ;; esac
fi
case "$tool:${WV_FAIL:-}" in
  cp:cp) case "$last" in "$WV_FAIL_AT"*) hit=1 ;; esac ;;
  mv:mv-into) [ "$last" = "$WV_FAIL_AT" ] && hit=1 ;;
  mv:mv-aside) for a in "$@"; do [ "$a" = "$WV_FAIL_AT" ] && [ "$a" != "$last" ] && hit=1; done ;;
  mv:stuck-copy) for a in "$@"; do [ "$a" = "$WV_FAIL_AT" ] && [ "$a" != "$last" ] && hit=1; done ;;
  rm:stuck-copy) for a in "$@"; do [ "$a" = "$WV_FAIL_AT" ] && hit=1; done ;;
  rm:rm-scratch) for a in "$@"; do case "$a" in "$WV_FAIL_AT"/.lesson-catalogue.*) hit=1 ;; esac; done ;;
  rm:rm-blocks) for a in "$@"; do case "$a" in "$WV_FAIL_AT"/reports/*-lessons.md) hit=1 ;; esac; done ;;
  mktemp:mktemp-once)
    case " $* " in
      *" -d $WV_FAIL_AT/"*) if [ ! -e "$WV_HIT" ]; then : > "$WV_HIT"; exit 1; fi ;;
    esac ;;
  mktemp:mktemp)
    case " $* " in
      *" -d "*) for a in "$@"; do case "$a" in "$WV_FAIL_AT"*) hit=1 ;; esac; done ;;
    esac ;;
esac
if [ -n "$hit" ]; then
  : > "$WV_HIT"
  [ -z "${WV_WARN:-}" ] || printf 'loader: a harmless warning\n' >&2
  printf '%s: simulated failure\n' "$tool" >&2
  exit 1
fi
exec "$real" "$@"
SH
for tool in cp mv mktemp rm; do
  { printf '#!/usr/bin/env bash\nset -u\nreal=%q\n' "$(command -v "$tool")"; cat "$STAND_DIR/body"; } > "$STAND_DIR/$tool"
  chmod +x "$STAND_DIR/$tool"
done

# ---- leg: an incomplete installed catalogue -----------------------------------

# The map as the plugin ships it: a header line, and a row "-" that has no topic.
full_map() {
  # full_map <tree>
  local map="$1/framework/lessons/topics.tsv"
  { printf 'topic\tkind\tphases\tquestion\n'; cat "$map"; printf -- '-\texempt\t-\t-\n'; } > "$map.new"
  mv "$map.new" "$map"
}

leg_incomplete() {
  local tree="$1" good broken what when p c id ctl src missing notes
  good="$(dup "$tree")"
  full_map "$good"
  p="$(proj)"
  c="$(proj)"
  go "$OFF" "$c" 1
  ctl="$(norm_err "$c" "$OFF")"
  go "$good" "$p" 1
  started "complete catalogue with a header and an exempt row" "$p" 1
  same_copy "complete catalogue with a header and an exempt row" "$good" "$p"
  said_is "complete catalogue with a header and an exempt row" "$p" "$good" "$ctl"
  for what in missing-file empty-file row-without-file two-missing empty-map no-row; do
    for when in first-wave earlier-copy; do
      broken="$(dup "$good")"
      src="$broken/framework/lessons"
      case "$what" in
        missing-file) rm "$src/topics/beta.md"; missing='@T/framework/lessons/topics/beta.md is missing' ;;
        empty-file) : > "$src/topics/beta.md"; missing='@T/framework/lessons/topics/beta.md is empty' ;;
        row-without-file) printf 'delta\tsubject\t-\tIs a new list sorted?\n' >> "$src/topics.tsv"; missing='@T/framework/lessons/topics/delta.md is missing' ;;
        two-missing) rm "$src/topics/beta.md" "$src/topics/gamma.md"; missing='@T/framework/lessons/topics/beta.md is missing' ;;
        empty-map) : > "$src/topics.tsv"; missing='@T/framework/lessons/topics.tsv names no topic' ;;
        no-row) printf 'topic\tkind\tphases\tquestion\n-\texempt\t-\t-\n' > "$src/topics.tsv"; missing='@T/framework/lessons/topics.tsv names no topic' ;;
      esac
      p="$(proj)"
      c="$(proj)"
      id=1
      if [ "$when" = "earlier-copy" ]; then
        go "$OFF" "$c" 1
        go "$good" "$p" 1
        same_copy "incomplete ($what, $when), the wave before" "$good" "$p"
        id=2
      fi
      go "$OFF" "$c" "$id" --mode full --force
      ctl="$(norm_err "$c" "$OFF")"
      notes="$(mktemp "$LESSONS_TMP/seen.XXXXXX")"
      START_ENV=("PATH=$STAND_DIR:$PATH" "WV_SEE_BELOW=$p/.wave/" "WV_SEE_NOTES=$notes")
      go "$broken" "$p" "$id" --mode full --force
      START_ENV=()
      started "incomplete ($what, $when)" "$p" "$id"
      [ "$(brief_value "$p" topics)" = 'none (the installed catalogue is incomplete)' ] \
        || bad "incomplete ($what, $when): the topics: line reads '$(brief_value "$p" topics)'"
      [ "$(brief_value "$p" template)" = 'none' ] \
        || bad "incomplete ($what, $when): the template: line reads '$(brief_value "$p" template)'"
      if [ -e "$p/.wave/lesson-catalogue" ] || [ -L "$p/.wave/lesson-catalogue" ]; then
        bad "incomplete ($what, $when): a folder .wave/lesson-catalogue is left"
      fi
      [ ! -s "$notes" ] || bad "incomplete ($what, $when): something was copied before the catalogue was found to be incomplete"
      said_is "incomplete ($what, $when)" "$p" "$broken" "$ctl" \
        "no lesson catalogue for this wave: the installed catalogue is incomplete: $missing"
    done
  done
}

# ---- leg: every failure line names the path and the cause ---------------------

leg_causes() {
  local tree="$1" t what p c ctl src line hit own
  local -a how
  for what in retired-missing retired-folder template-missing topic-unreadable cp-fails move-into-place own-folder-stuck brief-is-a-folder; do
    t="$(dup "$tree")"
    src="$t/framework/lessons"
    p="$(proj)"
    c="$(proj)"
    hit="$LESSONS_TMP/hit.$what.$RANDOM"
    how=()
    own=""
    case "$what" in
      retired-missing) rm "$src/retired.tsv"; line='@T/framework/lessons/retired.tsv is missing' ;;
      retired-folder) rm "$src/retired.tsv"; mkdir "$src/retired.tsv"; line='@T/framework/lessons/retired.tsv is not a regular file' ;;
      template-missing) rm "$src/project-lessons-template.md"; line='@T/framework/lessons/project-lessons-template.md is missing' ;;
      topic-unreadable)
        chmod 000 "$src/topics/beta.md"
        if { : < "$src/topics/beta.md"; } 2>/dev/null; then
          bad "causes ($what): not judged, this user may read a file without permission; run the suite as an ordinary user"
          continue
        fi
        line='@T/framework/lessons/topics/beta.md cannot be read' ;;
      cp-fails)
        how=("WV_FAIL=cp" "WV_FAIL_AT=$p/.wave/")
        line='could not copy @T/framework/lessons to @P/.wave/lesson-catalogue: cp: simulated failure' ;;
      move-into-place)
        how=("WV_FAIL=mv-into" "WV_FAIL_AT=$p/.wave/lesson-catalogue")
        line='could not move the new copy to @P/.wave/lesson-catalogue: mv: simulated failure' ;;
      own-folder-stuck)
        mkdir -p "$p/.wave/lesson-catalogue"
        printf 'my own notes\n' > "$p/.wave/lesson-catalogue/notes.md"
        own="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
        how=("WV_FAIL=mv-aside" "WV_FAIL_AT=$p/.wave/lesson-catalogue")
        line='@P/.wave/lesson-catalogue is not a copy made by this script and could not be moved to @P/.wave/archive: mv: simulated failure' ;;
      brief-is-a-folder) mkdir -p "$p/.wave/lessons-brief.md" ;;
    esac
    go "$OFF" "$c" 1
    ctl="$(norm_err "$c" "$OFF")"
    if [ "${#how[@]}" -gt 0 ]; then START_ENV=("PATH=$STAND_DIR:$PATH" "WV_HIT=$hit" "${how[@]}"); fi
    go "$t" "$p" 1
    START_ENV=()
    [ "$what" = "topic-unreadable" ] && chmod u+r "$src/topics/beta.md"
    started "causes ($what)" "$p" 1
    [ "${#how[@]}" -eq 0 ] || [ -e "$hit" ] || bad "causes ($what): setup: the failing stand-in was not called"
    if [ "$what" = "brief-is-a-folder" ]; then
      same_copy "causes ($what)" "$t" "$p"
      said_is "causes ($what)" "$p" "$t" "$ctl" "could not write @P/.wave/lessons-brief.md: it is not a regular file"
      continue
    fi
    [ "$(brief_value "$p" topics)" = 'none (the copy failed)' ] \
      || bad "causes ($what): the topics: line reads '$(brief_value "$p" topics)'"
    if [ -n "$own" ]; then
      [ "$(lessons_tree_state "$p/.wave/lesson-catalogue")" = "$own" ] || bad "causes ($what): the folder of the user changed"
    elif [ -e "$p/.wave/lesson-catalogue" ] || [ -L "$p/.wave/lesson-catalogue" ]; then
      bad "causes ($what): a folder .wave/lesson-catalogue is left"
    fi
    said_is "causes ($what)" "$p" "$t" "$ctl" "no lesson catalogue for this wave: the copy failed: $line"
  done
}

# ---- leg: an installed topics folder that is closed ---------------------------

leg_closed_source() {
  local tree="$1" mode t p c ctl
  for mode in 000 600; do
    t="$(dup "$tree")"
    p="$(proj)"
    c="$(proj)"
    chmod "$mode" "$t/framework/lessons/topics"
    if { : < "$t/framework/lessons/topics/alpha.md"; } 2>/dev/null; then
      bad "closed topics folder ($mode): not judged, run the suite as an ordinary user"
      chmod 755 "$t/framework/lessons/topics"
      continue
    fi
    go "$OFF" "$c" 1
    ctl="$(norm_err "$c" "$OFF")"
    go "$t" "$p" 1
    chmod 755 "$t/framework/lessons/topics"
    started "closed topics folder ($mode)" "$p" 1
    [ "$(brief_value "$p" topics)" = 'none (the copy failed)' ] \
      || bad "closed topics folder ($mode): the topics: line reads '$(brief_value "$p" topics)'"
    said_is "closed topics folder ($mode)" "$p" "$t" "$ctl" \
      'no lesson catalogue for this wave: the copy failed: @T/framework/lessons/topics cannot be read'
  done
}

# ---- leg: the earlier copy cannot be entered ----------------------------------

leg_closed_copy() {
  local tree="$1" mode p c ctl before
  for mode in 000 600; do
    p="$(proj)"
    c="$(proj)"
    go "$OFF" "$c" 1
    go "$tree" "$p" 1
    same_copy "closed earlier copy ($mode), the wave before" "$tree" "$p"
    before="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
    chmod "$mode" "$p/.wave/lesson-catalogue"
    if { : < "$p/.wave/lesson-catalogue/COPY"; } 2>/dev/null; then
      bad "closed earlier copy ($mode): not judged, run the suite as an ordinary user"
      chmod 755 "$p/.wave/lesson-catalogue"
      continue
    fi
    go "$OFF" "$c" 2 --mode full --force
    ctl="$(norm_err "$c" "$OFF")"
    go "$tree" "$p" 2 --mode full --force
    chmod 755 "$p/.wave/lesson-catalogue" 2>/dev/null
    started "closed earlier copy ($mode)" "$p" 2
    said_is "closed earlier copy ($mode)" "$p" "$tree" "$ctl" \
      'no lesson catalogue for this wave: the copy failed: @P/.wave/lesson-catalogue cannot be entered; make it accessible or remove it'
    [ "$(lessons_tree_state "$p/.wave/lesson-catalogue")" = "$before" ] \
      || bad "closed earlier copy ($mode): the closed folder was changed or moved"
    # The remedy of the line works.
    go "$tree" "$p" 3 --mode full --force
    same_copy "closed earlier copy ($mode), after it was made accessible" "$tree" "$p"
  done
}

# ---- leg: the new folder cannot be made ---------------------------------------

leg_no_folder() {
  local tree="$1" kind p c ctl hit own
  for kind in first-wave earlier-copy own-folder; do
    p="$(proj)"
    c="$(proj)"
    hit="$LESSONS_TMP/hit.no-folder.$kind.$RANDOM"
    own=""
    go "$OFF" "$c" 1
    if [ "$kind" = "first-wave" ]; then
      go "$OFF" "$p" 1
    else
      go "$tree" "$p" 1
      same_copy "no new folder ($kind), the wave before" "$tree" "$p"
    fi
    if [ "$kind" = "own-folder" ]; then
      rm -f "$p/.wave/lesson-catalogue/COPY"
      own="$(lessons_tree_state "$p/.wave/lesson-catalogue")"
    fi
    go "$OFF" "$c" 2 --mode full --force
    ctl="$(norm_err "$c" "$OFF")"
    START_ENV=("PATH=$STAND_DIR:$PATH" "WV_HIT=$hit" "WV_FAIL=mktemp" "WV_FAIL_AT=$p/.wave/")
    go "$tree" "$p" 2 --mode full --force
    START_ENV=()
    started "no new folder ($kind)" "$p" 2
    [ -e "$hit" ] || bad "no new folder ($kind): setup: the failing stand-in was not called"
    if [ -n "$own" ]; then
      [ "$(lessons_tree_state "$p/.wave/lesson-catalogue")" = "$own" ] \
        || bad "no new folder ($kind): a folder that is not the script's copy was changed or removed"
    elif [ -e "$p/.wave/lesson-catalogue" ] || [ -L "$p/.wave/lesson-catalogue" ]; then
      bad "no new folder ($kind): an earlier copy is left behind"
    fi
    [ ! -e "$p/.wave/lessons-brief.md" ] || bad "no new folder ($kind): a brief file is left"
    said_is "no new folder ($kind)" "$p" "$tree" "$ctl" \
      "no lessons were prepared: cannot create a folder in @P/.wave: mktemp: simulated failure"
  done
}

# ---- leg: a warning beside a good result --------------------------------------

# A mktemp that prints one line on standard error, as a program loader does for
# every program, notes the call, and then does what the real one does.
WARN_DIR="$LESSONS_TMP/warning"
mkdir -p "$WARN_DIR"
{
  printf '#!/usr/bin/env bash\nset -u\nreal=%q\n' "$(command -v mktemp)"
  printf '%s\n' 'printf "%s\n" "$*" >> "$WV_WARNED"' 'echo "loader: a harmless warning" >&2' 'exec "$real" "$@"'
} > "$WARN_DIR/mktemp"
chmod +x "$WARN_DIR/mktemp"

own_lines() {
  # The lines that the script itself wrote, of the text on standard input.
  command grep '^wave-init\.sh: ' | LC_ALL=C sort
}

leg_warning() {
  local tree="$1" p c warned ctl said left key want
  p="$(proj)"
  c="$(proj)"
  warned="$(mktemp "$LESSONS_TMP/warned.XXXXXX")"
  START_ENV=("PATH=$WARN_DIR:$PATH" "WV_WARNED=$LESSONS_TMP/warned.control")
  go "$OFF" "$c" 1
  ctl="$(norm_err "$c" "$OFF" | own_lines)"
  START_ENV=("PATH=$WARN_DIR:$PATH" "WV_WARNED=$warned")
  go "$tree" "$p" 1
  START_ENV=()
  started "warning beside a good result" "$p" 1
  command grep -qF -- "-d $p/.wave/" "$warned" \
    || bad "warning beside a good result: setup: the stand-in was not asked for a folder below the wave folder"
  same_copy "warning beside a good result" "$tree" "$p"
  for key in wave topics "project lessons" template; do
    case "$key" in
      wave) want=1 ;;
      topics) want="$p/.wave/lesson-catalogue/topics/" ;;
      "project lessons") want="$p/.wave/lessons.md" ;;
      template) want="$p/.wave/lesson-catalogue/project-lessons-template.md" ;;
    esac
    [ "$(brief_value "$p" "$key")" = "$want" ] \
      || bad "warning beside a good result: the $key: line of the brief file reads '$(brief_value "$p" "$key")'"
  done
  said="$(norm_err "$p" "$tree" | own_lines)"
  [ "$said" = "$ctl" ] \
    || bad "warning beside a good result: the script says of the lessons: $(diff <(printf '%s\n' "$ctl") <(printf '%s\n' "$said") | command grep '^[<>]' | tr '\n' ' ')"
  left="$(find "$p/.wave" -name '.lesson-catalogue.*')"
  [ -z "$left" ] || bad "warning beside a good result: a temporary folder is left: $left"
}

# ---- leg: a start stopped before its temporary folder is marked ---------------

# A mktemp that makes the folder and then stops the whole start (its own process
# group only), before the script can put its mark into the folder.
KILL_DIR="$LESSONS_TMP/stopping-mktemp"
mkdir -p "$KILL_DIR"
{
  printf '#!/usr/bin/env bash\nset -u\nreal=%q\n' "$(command -v mktemp)"
  cat <<'SH'
made="$("$real" "$@")" || exit 1
case " $* " in
  *" -d $WV_KILL_AT/"*)
    if [ "$(ps -o pgid= -p $$ | tr -d ' ')" != "$WV_CASE_PGRP" ]; then
      : > "$WV_HIT"
      kill -KILL 0
    fi ;;
esac
printf '%s\n' "$made"
SH
} > "$KILL_DIR/mktemp"
chmod +x "$KILL_DIR/mktemp"

leg_unmarked() {
  local tree="$1" p hit left
  p="$(proj)"
  go "$tree" "$p" 1
  started "stopped before the mark, the wave before" "$p" 1
  # What a user keeps under such names stays: a folder with something in it, an
  # empty one whose name mktemp would not give, and a link to an empty folder.
  mkdir -p "$p/.wave/.lesson-catalogue.mine01" "$p/.wave/.lesson-catalogue.kept-by-me" "$p/elsewhere"
  printf 'own\n' > "$p/.wave/.lesson-catalogue.mine01/notes"
  ln -s "$p/elsewhere" "$p/.wave/.lesson-catalogue.link01"
  hit="$LESSONS_TMP/hit.unmarked.$RANDOM"
  ( cd "$p" && exec setsid -w env CLAUDE_PROJECT_DIR="$p" PATH="$KILL_DIR:$PATH" WV_KILL_AT="$p/.wave" WV_HIT="$hit" WV_CASE_PGRP="$CASE_PGRP" \
      timeout 300 bash "$tree/scripts/wave-init.sh" --wave 2 --mode full --force --feature sample ) >"$START_OUT" 2>"$START_ERR"
  [ -e "$hit" ] || bad "stopped before the mark: setup: the start was not stopped"
  left="$(find "$p/.wave" -maxdepth 1 -type d -name '.lesson-catalogue.??????' -empty)"
  [ -n "$left" ] || bad "stopped before the mark: setup: the stopped start left no empty folder"
  go "$tree" "$p" 3 --mode full --force
  started "stopped before the mark, the next start" "$p" 3
  [ -z "$left" ] || [ ! -e "$left" ] \
    || bad "stopped before the mark: the empty folder of the stopped start is still there: ${left##*/}"
  [ "$(cat "$p/.wave/.lesson-catalogue.mine01/notes" 2>/dev/null)" = "own" ] \
    || bad "stopped before the mark: a folder of the user with something in it was removed"
  [ -d "$p/.wave/.lesson-catalogue.kept-by-me" ] \
    || bad "stopped before the mark: an empty folder of the user with another name was removed"
  [ -L "$p/.wave/.lesson-catalogue.link01" ] && [ -d "$p/elsewhere" ] \
    || bad "stopped before the mark: a link of the user was removed"
}

# ---- leg: failure lines that no other leg pins --------------------------------

leg_unpinned() {
  local tree="$1" what p c ctl hit line
  local -a how
  for what in copy-not-removed scratch-not-removed brief-not-written blocks-not-removed no-cause; do
    p="$(proj)"
    c="$(proj)"
    hit="$LESSONS_TMP/hit.unpinned.$what.$RANDOM"
    go "$OFF" "$c" 1
    go "$tree" "$p" 1
    case "$what" in
      copy-not-removed)
        how=("WV_FAIL=stuck-copy" "WV_FAIL_AT=$p/.wave/lesson-catalogue")
        line='no lesson catalogue for this wave: the copy failed: could not remove the earlier copy @P/.wave/lesson-catalogue: mv: simulated failure' ;;
      scratch-not-removed)
        how=("WV_FAIL=rm-scratch" "WV_FAIL_AT=$p/.wave")
        line='could not remove the temporary folder @P/.wave/.lesson-catalogue.@rand: rm: simulated failure' ;;
      brief-not-written)
        how=("WV_FAIL=mv-into" "WV_FAIL_AT=$p/.wave/lessons-brief.md")
        line='could not write @P/.wave/lessons-brief.md: mv: simulated failure' ;;
      blocks-not-removed)
        printf 'LESSONS: wave=1 applied=none\n' > "$p/.wave/reports/AC-lessons.md"
        how=("WV_FAIL=rm-blocks" "WV_FAIL_AT=$p/.wave")
        line='the saved blocks are in @P/.wave/archive/@time-lessons.md but could not all be removed from @P/.wave/reports: rm: simulated failure' ;;
      no-cause)
        how=("WV_FAIL=mktemp-once" "WV_FAIL_AT=$p/.wave")
        line='no lessons were prepared: cannot create a folder in @P/.wave: the first try failed and gave no cause' ;;
    esac
    go "$OFF" "$c" 2 --mode full --force
    ctl="$(norm_err "$c" "$OFF")"
    START_ENV=("PATH=$STAND_DIR:$PATH" "WV_HIT=$hit" "${how[@]}")
    go "$tree" "$p" 2 --mode full --force
    START_ENV=()
    started "unpinned line ($what)" "$p" 2
    [ -e "$hit" ] || bad "unpinned line ($what): setup: the failing stand-in was not called"
    said_is "unpinned line ($what)" "$p" "$tree" "$ctl" "$line"
    if [ "$what" = no-cause ]; then
      [ -z "$(find "$p/.wave" -maxdepth 1 -name '.lesson-catalogue.*')" ] \
        || bad "unpinned line ($what): the folder of the second try stays"
    fi
    if [ "$what" = brief-not-written ] && [ -e "$p/.wave/lessons-brief.md" ]; then
      bad "unpinned line ($what): the brief file of the earlier wave stays"
    fi
  done
}

# ---- leg: a warning before the cause of a failure -----------------------------

# The failing program prints a loader's warning first and its own error second.
# The line of the script has to hold the error, not only the warning.
leg_warned_cause() {
  local tree="$1" what p c hit cause said
  local -a how
  for what in copy move-aside no-folder blocks; do
    p="$(proj)"
    c="$(proj)"
    hit="$LESSONS_TMP/hit.warned.$what.$RANDOM"
    go "$OFF" "$c" 1
    go "$tree" "$p" 1
    cause='cp: simulated failure'
    case "$what" in
      copy) how=("WV_FAIL=cp" "WV_FAIL_AT=$p/.wave/") ;;
      move-aside)
        rm -f -- "${p:?}/.wave/lesson-catalogue/COPY"
        how=("WV_FAIL=mv-aside" "WV_FAIL_AT=$p/.wave/lesson-catalogue")
        cause='mv: simulated failure' ;;
      no-folder) how=("WV_FAIL=mktemp" "WV_FAIL_AT=$p/.wave/"); cause='mktemp: simulated failure' ;;
      blocks)
        printf 'LESSONS: wave=1 applied=none\n' > "$p/.wave/reports/AC-lessons.md"
        how=("WV_FAIL=rm-blocks" "WV_FAIL_AT=$p/.wave")
        cause='rm: simulated failure' ;;
    esac
    START_ENV=("PATH=$STAND_DIR:$PATH" "WV_HIT=$hit" "WV_WARN=1" "${how[@]}")
    go "$tree" "$p" 2 --mode full --force
    START_ENV=()
    started "warning before the cause ($what)" "$p" 2
    [ -e "$hit" ] || bad "warning before the cause ($what): setup: the failing stand-in was not called"
    said="$(norm_err "$p" "$tree" | own_lines)"
    case "$said" in
      *"$cause"*) : ;;
      *) bad "warning before the cause ($what): the line does not hold the cause '$cause': $(printf '%s' "$said" | tr '\n' ' ')" ;;
    esac
  done
}

# ---- running the legs and the planted faults ----------------------------------

declare -A CLEAN=()
declare -a UNJUDGED=()
PLANTED=0

real() {
  # real <leg>
  PROBLEMS="$(mktemp "$LESSONS_TMP/problems.XXXXXX")"
  "$1" "$TREE"
  if [ -s "$PROBLEMS" ]; then
    while IFS= read -r line; do fail "$line"; done < "$PROBLEMS"
  else
    CLEAN[$1]=1
  fi
}

judge() {
  # judge <id> <what> <leg> <words the leg must report> <changed tree>
  local id="$1" what="$2" leg="$3" want="$4" t="$5" p
  PROBLEMS="$(mktemp "$LESSONS_TMP/problems.XXXXXX")"
  p="$(proj)"
  go "$t" "$p" smoke
  if [ "$START_RC" != "0" ] || [ "$(jq -r .status "$p/.wave/state.json" 2>/dev/null)" != "active" ]; then
    fail "$id ($what): not planted: the changed copy does not start a wave and end with 0"
    return
  fi
  : > "$PROBLEMS"
  "$leg" "$t"
  if command grep -qF -- "$want" "$PROBLEMS"; then
    PLANTED=$((PLANTED + 1))
  else
    fail "$id ($what): the planted fault was not noticed; want a problem with '$want', got: $(tr '\n' ';' < "$PROBLEMS")"
  fi
}

wrap() {
  # wrap <id> <what> <leg> <words> <before the real call> <after it>
  # The changed copy is a wrapper with the same command line. In its two parts
  # W is the .wave folder, P the plugin tree and S a private folder.
  local t
  if [ "${CLEAN[$3]:-0}" != "1" ]; then UNJUDGED+=("$1"); return; fi
  t="$(dup "$TREE")"
  cp "$t/scripts/wave-init.sh" "$t/scripts/wave-init.real.sh"
  BEFORE="$5" AFTER="$6" lessons_plant "$t/scripts/wave-init.sh" <<'PY' || { fail "$1 ($2): not planted"; return; }
import os, sys
head = ('#!/usr/bin/env bash\nset -u\nW="$CLAUDE_PROJECT_DIR/.wave"\n'
        'P="$(cd "$(dirname "$0")/.." && pwd)"\nS="$(mktemp -d "$WV_FAULT_TMP/s.XXXXXX")"\n'
        'C="$W/lesson-catalogue"\nrealcp="$(PATH=/usr/bin:/bin command -v cp)"\n')
call = 'bash "$P/scripts/wave-init.real.sh" "$@"\nrc=$?\n'
text = head + os.environ["BEFORE"] + "\n" + call + os.environ["AFTER"] + "\nexit $rc\n"
open(sys.argv[1], "w").write(text)
PY
  judge "$1" "$2" "$3" "$4" "$t"
}

edit() {
  # edit <id> <what> <leg> <words> move-after-release|needs-python
  # A change that can be made only inside the script, at the anchor of the call.
  local t
  if [ "${CLEAN[$3]:-0}" != "1" ]; then UNJUDGED+=("$1"); return; fi
  t="$(dup "$TREE")"
  HOW="$5" lessons_plant "$t/scripts/wave-init.sh" <<'PY' || { fail "$1 ($2): not planted"; return; }
import os, sys
path = sys.argv[1]
lines = open(path).read().split("\n")
assert lines.count("wv_prepare_lessons") == 1, "anchor missing"
at = lines.index("wv_prepare_lessons")
if os.environ["HOW"] == "needs-python":
    lines.insert(at, "python3 -c pass || exit 1")
else:
    del lines[at]
    release = lines.index("wv_lock_release", at)
    lines.insert(release + 1, "wv_prepare_lessons")
open(path, "w").write("\n".join(lines))
PY
  judge "$1" "$2" "$3" "$4" "$t"
}

for leg in leg_fresh leg_modes leg_renew leg_update leg_refused leg_missing leg_readonly leg_other leg_stopped leg_moment leg_no_python leg_incomplete leg_causes leg_closed_source leg_closed_copy leg_no_folder leg_unmarked leg_warning leg_unpinned leg_warned_cause; do
  real "$leg"
done

SAVE='[ -d "$C" ] && [ ! -L "$C" ] && "$realcp" -R "$C" "$S/old"'

wrap K4 "links in place of copies" leg_update "after the installed folder was" '' \
  'for f in "$C"/topics/*.md "$C/project-lessons-template.md"; do ln -sfn "$P/framework/lessons/${f#"$C"/}" "$f"; done'
wrap K6 "no copy in solo mode" leg_modes "solo mode: there is no folder" '' \
  'case " $* " in *" --solo "*) rm -rf "$C" ;; esac'
wrap K7 "retired.tsv left out" leg_fresh "missing from the copy: retired.tsv" '' \
  'rm -f "$C/retired.tsv"'
wrap K8 "no topics folder" leg_fresh "missing from the copy: topics/alpha.md" '' \
  'if [ -d "$C/topics" ]; then mv "$C"/topics/*.md "$C"/; rmdir "$C/topics"; fi'
wrap K9 "only new files are copied" leg_renew "differs from the plugin: topics/alpha.md" "$SAVE" \
  '[ -d "$S/old" ] && "$realcp" -R "$S/old/." "$C/"'
wrap K10 "the old file stays" leg_renew "a file that the plugin no longer has" "$SAVE" \
  '[ -f "$S/old/topics/beta.md" ] && [ ! -e "$C/topics/beta.md" ] && "$realcp" "$S/old/topics/beta.md" "$C/topics/beta.md"'
wrap K11 "everything named lesson* is removed first" leg_renew "a file outside the copy changed" \
  'rm -rf "$W"/lesson*' ''
wrap K24 "lessons prepared before the decision" leg_refused "a refused start changed the project" \
  'if [ -d "$C" ]; then rm -rf "$C"; mkdir -p "$C"; "$realcp" -R "$P/framework/lessons/topics" "$C/"; printf "wave: early\n" > "$W/lessons-brief.md"; fi' ''
wrap K25 "the exit code of the failed copy is passed on" leg_missing "the start ended with 1" '' \
  '[ -d "$C" ] || rc=1'
# K26 and K25 look at the same legs; the wrapper of K26 drops standard error of a
# start that left no copy.
wrap K26 "a silent failure" leg_missing "standard error has 0 line(s)" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; [ -d "$C" ] && cat "$S/err" >&2'
wrap K49 "the earlier copy is left in place" leg_missing "a folder .wave/lesson-catalogue is left" "$SAVE" \
  '[ -d "$S/old" ] && [ ! -e "$C" ] && "$realcp" -R "$S/old" "$C"'
wrap K27 "the copy keeps read-only modes" leg_readonly "cannot be written by the user" \
  '[ -d "$C" ] && chmod -R u+w "$C"' '[ -d "$C" ] && chmod -R a-w "$C"'
wrap K28 "the folder behind a link is cleared" leg_other "the folder behind the link changed" \
  '[ -L "$C" ] && [ -d "$C" ] && rm -rf "$C"/*' ''
wrap K30 "a new line on standard output" leg_fresh "standard output changed" '' \
  'echo "lessons copied"'
wrap K31 "the checker is copied too" leg_fresh "in the copy and not wanted: check.py" '' \
  '[ -d "$C" ] && "$realcp" "$P/framework/lessons/check.py" "$C/"'
wrap K32 "no file COPY" leg_renew "went to the archive" '' \
  'rm -f "$C/COPY"'
wrap K33 "whatever stands there is replaced" leg_other "own-folder: the thing did not arrive in the archive" \
  'rm -rf "$C"' ''
wrap K34 "COPY is looked for through a link" leg_other "link-to-a-folder-with-COPY: the thing did not arrive" \
  '[ -L "$C" ] && [ -e "$C/COPY" ] && rm "$C"' ''
wrap E1 "a taken archive name is overwritten" leg_other "name taken: the first thing is no longer" \
  'rm -rf "$W"/archive/*lesson-catalogue*' ''
wrap K35 "copied file by file into the folder itself" leg_stopped "half written or a mixture" \
  'if [ -n "${WV_CP_COUNT:-}" ]; then mkdir -p "$C/topics"; for f in "$P"/framework/lessons/topics/*.md; do cp "$f" "$C/topics/"; done; fi' ''
wrap K50 "the folder of a stopped copy stays" leg_stopped "something of the stopped copy is still below" \
  'if [ -d "$W" ] && [ -z "${WV_CP_COUNT:-}" ]; then "$realcp" -R "$W/." "$S/old"; fi' \
  'if [ -d "$S/old" ]; then for f in "$S"/old/* "$S"/old/.[!.]*; do [ -e "$f" ] && [ ! -e "$W/${f##*/}" ] && "$realcp" -R "$f" "$W/"; done; fi'
wrap E3 "installed by a second copy" leg_stopped "half written or a mixture" \
  'if [ -n "${WV_CP_COUNT:-}" ]; then N="$S/stage"; mkdir -p "$N"; cp "$P/framework/lessons/topics.tsv" "$P/framework/lessons/retired.tsv" "$P/framework/lessons/project-lessons-template.md" "$N/"; cp -R "$P/framework/lessons/topics" "$N/"; rm -rf "$C"; cp -R "$N" "$C"; fi' ''
wrap E4 "a new line on standard error" leg_fresh "standard error of a good start differs" '' \
  'echo "lessons copied" >&2'
wrap E5 "a fixed name in the archive" leg_other "own-folder: the name in the archive is not" '' \
  'for f in "$W"/archive/[0-9]*-lesson-catalogue; do if [ -e "$f" ] || [ -L "$f" ]; then mv "$f" "$W/archive/old-lesson-catalogue"; fi; done'
wrap N1 "a folder is left for an incomplete catalogue" leg_incomplete "a folder .wave/lesson-catalogue is left" '' \
  'command grep -qF "is incomplete" "$W/lessons-brief.md" 2>/dev/null && mkdir -p "$C"'
wrap N2 "copied first, looked at afterwards" leg_incomplete "something was copied before" \
  'if [ -n "${WV_SEE_BELOW:-}" ]; then mkdir -p "$W/.stage"; cp "$P/framework/lessons/retired.tsv" "$W/.stage/x"; rm -rf "$W/.stage"; fi' ''
wrap N3 "the failure is not said" leg_incomplete "standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "no lesson catalogue" "$S/err" >&2'
wrap N4 "the cause is cut off" leg_causes "standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; sed "s/the copy failed: .*/the copy failed/" "$S/err" >&2'
wrap N13 "the closed topics folder is not said" leg_closed_source "standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "no lesson catalogue" "$S/err" >&2'
wrap N14 "the closed earlier copy is not said" leg_closed_copy "standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "cannot be entered" "$S/err" >&2'
wrap N5 "the earlier copy stays" leg_no_folder "an earlier copy is left behind" "$SAVE" \
  '[ -d "$S/old" ] && [ ! -e "$C" ] && "$realcp" -R "$S/old" "$C"'
wrap N6 "a second line for one failure" leg_no_folder "standard error differs" '' \
  '[ -f "$W/lessons-brief.md" ] || echo "wave-init.sh: and no brief file" >&2'
wrap N11 "a temporary folder stays" leg_warning "a temporary folder is left" '' \
  'mkdir -p "$W/.lesson-catalogue.left"'
wrap N15 "every folder of such a name is removed" leg_unmarked "was removed" \
  'if [ -d "$W/.lesson-catalogue.kept-by-me" ]; then rm -rf -- "${W:?}"/.lesson-catalogue.*; fi' ''
wrap N16 "an earlier copy that stays is not said" leg_unpinned "unpinned line (copy-not-removed): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "could not remove the earlier copy" "$S/err" >&2'
wrap N17 "a temporary folder that stays is not said" leg_unpinned "unpinned line (scratch-not-removed): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "could not remove the temporary folder" "$S/err" >&2'
wrap N18 "a brief file that is not written is not said" leg_unpinned "unpinned line (brief-not-written): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "could not write" "$S/err" >&2'
wrap N19 "blocks that stay are not said" leg_unpinned "unpinned line (blocks-not-removed): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; command grep -v "could not all be removed" "$S/err" >&2'
wrap N20 "the missing cause is not said" leg_unpinned "unpinned line (no-cause): standard error differs" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; sed "s/: the first try failed and gave no cause//" "$S/err" >&2'
wrap N21 "the warning stands in place of the cause" leg_warned_cause "does not hold the cause" 'exec 3>&2 2>"$S/err"' \
  'exec 2>&3; sed "s/[a-z]*: simulated failure/loader: a harmless warning/" "$S/err" >&2'
edit K39 "lessons prepared after the lock is released" leg_moment "the lock was not held" move-after-release
edit E2 "the start needs Python" leg_no_python "without Python, wave 1: the start ended with 1" needs-python

if [ "${#UNJUDGED[@]}" -gt 0 ]; then
  fail "planted faults not judged, because their check fails on the unchanged stand-in: ${UNJUDGED[*]}"
fi
printf 'planted faults noticed: %s\n' "$PLANTED"

exit $rc
